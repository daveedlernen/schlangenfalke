extends Node
# Records the mic until you stop it, or until you've been silent for a while. It
# only works in a browser, which asks for permission the first time.

signal listening
# The recording, as a WAV file in base64.
signal recorded(wav: String)
signal failed(problem: String)
# While it's listening: how loud each of six pitches is, from the highest to the lowest, like
# "001232". 0 is no louder than the room, and 3 is loud for that pitch.
signal pitches_changed(pitches: String)

# A browser needs a moment to open the mic, and what you say until then is lost. That's why
# voice mode keeps it open, see keep_open(). Between recordings, nothing of it is kept.
#
# The recording becomes a 16 kHz mono WAV, which speech-to-text models take. "report" gets
# "listening", then "recorded" with the WAV, or "failed" with the name of the browser's error,
# or with "Silence" if you haven't said anything. In between it gets "pitches", see
# pitches_changed.
const SCRIPT: String = """
	window.simulatorMic = {
		// Goes up with every start and cancel, so an old recording can tell it's old.
		run: 0,
		// The open mic: its stream, its audio context, and the source in it.
		// "hear" gets the samples while you record, and is null otherwise.
		mic: null,
		opening: null,      // the promise, while it's opening
		staysOpen: false,
		starting: 0,        // how many recordings are waiting for it to open
		finish: null,       // ends the recording

		// Where the six pitches start and end, in Hz. A vowel is mostly in the low ones, and
		// an "s" is in the high ones.
		edges: [100, 250, 500, 1000, 2000, 4000, 8000],
		// How many decibels quieter than the loudest one each of them is in a voice.
		quieter: [1, 0, 2, 8, 12, 14],
		// How loud each of them was without a voice in the last recording, in decibels. This is
		// a guess for the first one.
		room: [-60, -60, -60, -60, -60, -60],

		// "silence" is how many seconds you have to be silent until it stops by itself.
		async start(report, silence) {
			const run = ++this.run;
			const tell = (what, value) => {
				if (run === this.run) {
					report(what, value);
				}
			};
			const wasOpen = this.isOpen();
			if (!wasOpen) {
				this.starting++;
				try {
					await this.open();
				} catch (error) {
					tell("failed", error.name);
					return;
				} finally {
					this.starting--;
					if (run !== this.run) {
						this.tidy();
					}
				}
				if (run !== this.run) {
					return;
				}
			}
			const mic = this.mic;
			const chunks = [];
			mic.hear = (samples) => chunks.push(samples);
			mic.context.resume();
			const stopWatching = this.watchForSilence(mic.source, silence, () => this.stop());
			const stopPitches = this.watchPitches(mic.source, wasOpen, (pitches) => tell("pitches", pitches));
			let isEnding = false;
			this.finish = async () => {
				// Until it's over, you're still silent and can still tap the button, and each of these
				// would send the same recording again.
				if (isEnding) {
					return;
				}
				isEnding = true;
				if (run === this.run) {   // the end of what you said is still on its way
					await new Promise((resolve) => setTimeout(resolve, 100));
				}
				mic.hear = null;
				const heardVoice = stopWatching();
				stopPitches();
				this.finish = null;
				this.tidy();
				if (!heardVoice) {
					tell("failed", "Silence");
					return;
				}
				try {
					tell("recorded", await this.toWav(chunks, mic.context.sampleRate));
				} catch (error) {
					tell("failed", error.name);
				}
			};
			tell("listening", "");
		},

		stop() {
			// It has already stopped if the browser took the mic away.
			if (this.finish !== null) {
				this.finish();
			}
		},

		cancel() {
			this.run++;
			this.stop();
		},

		// Whether the mic stays open between recordings. This never asks for permission: if you
		// haven't given it yet, the mic opens with your first recording and stays open after it.
		async keepOpen(stays) {
			this.staysOpen = stays;
			this.tidy();
			if (!this.isNeeded() || this.isOpen()) {
				return;
			}
			try {
				const permission = await navigator.permissions.query({ name: "microphone" });
				if (permission.state === "granted" && this.isNeeded()) {
					await this.open();
				}
			} catch {
				// Then it opens with your first recording.
			}
			this.tidy();
		},

		// It closes while you're on another tab, or while your phone is locked.
		isNeeded() {
			return this.starting > 0 || this.finish !== null || (this.staysOpen && !document.hidden);
		},

		// Closes the mic if nothing needs it anymore.
		tidy() {
			if (this.mic !== null && !this.isNeeded()) {
				this.mic.stream.getTracks().forEach((track) => track.stop());
				this.mic.context.close();
				this.mic = null;
			}
		},

		isOpen() {
			return this.mic !== null && this.mic.stream.getTracks()[0].readyState === "live";
		},

		open() {
			this.opening ??= this.openMic().finally(() => {
				this.opening = null;
			});
			return this.opening;
		},

		async openMic() {
			const context = new AudioContext();
			const worklet = URL.createObjectURL(new Blob([this.worklet], { type: "text/javascript" }));
			let stream = null;
			try {
				[stream] = await Promise.all([
					navigator.mediaDevices.getUserMedia({ audio: true }),
					context.audioWorklet.addModule(worklet),
				]);
			} catch (error) {
				context.close();
				throw error;
			} finally {
				URL.revokeObjectURL(worklet);
			}
			const source = context.createMediaStreamSource(stream);
			const mic = { stream, context, source, hear: null };
			const samples = new AudioWorkletNode(context, "simulator-mic");
			samples.port.onmessage = (event) => mic.hear?.(event.data);
			// It's silent, but some browsers only run what's connected to the speakers.
			source.connect(samples).connect(context.destination);
			// The browser took the mic away, for example because you unplugged it.
			stream.getTracks()[0].onended = () => {
				if (mic === this.mic) {
					this.stop();
					this.keepOpen(this.staysOpen);
				}
			};
			this.mic = mic;
		},

		// Sends the samples here, as mono, about 50 times a second.
		worklet: `
			registerProcessor("simulator-mic", class extends AudioWorkletProcessor {
				samples = new Float32Array(1024);
				size = 0;
				process([input]) {
					if (input.length > 0) {
						for (let i = 0; i < input[0].length; i++) {
							this.samples[this.size + i] = input.reduce((sum, channel) => sum + channel[i], 0) / input.length;
						}
						this.size += input[0].length;
						if (this.size >= this.samples.length) {
							this.port.postMessage(this.samples);
							this.size = 0;
						}
					}
					return true;
				}
			});
		`,

		// Calls "done" once you've talked and then been silent for this many seconds. The
		// function it returns stops watching, and tells whether there was a voice.
		watchForSilence(source, silence, done) {
			// Leaves out the rumble below a voice and the hiss above it.
			const context = source.context;
			const low = new BiquadFilterNode(context, { type: "highpass", frequency: 200 });
			const high = new BiquadFilterNode(context, { type: "lowpass", frequency: 4000 });
			const analyser = context.createAnalyser();
			source.connect(low).connect(high).connect(analyser);

			const samples = new Float32Array(analyser.fftSize);
			const last = [];     // the last 5 values
			const steady = [];   // the middle one of those 5 each time, which skips clicks
			let lastVoice = performance.now();
			const timer = setInterval(() => {
				analyser.getFloatTimeDomainData(samples);
				last.push(this.loudness(samples));
				if (last.length > 5) {
					last.shift();
				}
				steady.push(this.percentile(last, 0.5));
				if (this.isVoice(steady)) {
					lastVoice = performance.now();
				} else if (performance.now() - lastVoice > silence * 1000) {
					done();
				}
			}, 50);
			return () => {
				clearInterval(timer);
				return this.hasVoice(steady);
			};
		},

		// Calls "show" with the pitches every time they change, until you call the function
		// it returns. A mic that's only just coming on makes noises at first, so it waits then.
		watchPitches(source, wasOpen, show) {
			const analyser = new AnalyserNode(source.context, { fftSize: 2048, smoothingTimeConstant: 0.4 });
			source.connect(analyser);
			const bins = new Float32Array(analyser.frequencyBinCount);
			const width = source.context.sampleRate / analyser.fftSize;   // of a bin, in Hz
			const last = this.quieter.map(() => []);   // the last 3 seconds of each pitch
			let loudest = -40;
			let ticks = 0;
			let shown = "";
			const timer = setInterval(() => {
				analyser.getFloatFrequencyData(bins);
				ticks++;
				if (ticks < 4 && !wasOpen) {
					return;
				}
				const levels = this.quieter.map((_, i) => {
					const part = bins.subarray(Math.ceil(this.edges[i] / width), Math.ceil(this.edges[i + 1] / width));
					return 10 * Math.log10(part.reduce((sum, decibels) => sum + 10 ** (decibels / 10), 1e-12));
				});
				// Your voice sets how loud "loud" is, so it doesn't matter how far away the mic is.
				loudest = Math.max(loudest - 0.1, -50, ...levels.map((level, i) => level + this.quieter[i]));
				const now = levels.map((level, i) => {
					last[i].push(level);
					if (last[i].length > 60) {
						last[i].shift();
					}
					// In the first 3 seconds, the last recording helps if you talk right away. The
					// limit is there so that a long vowel isn't taken for the room.
					const before = last[i].length < 60 ? this.room[i] : 0;
					const room = Math.min(this.percentile(last[i], 0.2), before, -46 - this.quieter[i]);
					const below = loudest - level - this.quieter[i];
					return level < room + 10 ? 0 : below < 8 ? 3 : below < 17 ? 2 : below < 26 ? 1 : 0;
				});
				const pitches = now.reverse().join("");
				if (pitches !== shown) {
					shown = pitches;
					show(pitches);
				}
			}, 50);
			return () => {
				clearInterval(timer);
				if (last[0].length > 20) {   // a second
					this.room = last.map((levels) => this.percentile(levels, 0.2));
				}
			};
		},

		// Whether the newest value is a voice. A room is never completely silent, so
		// this compares it with your voice so far and with the last 3 seconds.
		// Until you've talked, "voice" is only the noise in the room, so everything
		// counts as a voice and it keeps listening.
		isVoice(steady) {
			// As loud as the loudest 0.3 seconds.
			const voice = [...steady].sort((a, b) => b - a)[Math.min(5, steady.length - 1)];
			const recent = this.percentile(steady.slice(-60), 0.5);
			const quiet = Math.max(voice * 0.15, Math.min(recent * 1.6, voice * 0.35));
			return voice < 0.004 || steady.at(-1) > quiet;
		},

		// Whether there's a voice anywhere in the recording. Without one, speech-to-text models
		// make something up, like "Vielen Dank". A voice is loud, or at least a lot louder than
		// the noise in the room.
		hasVoice(steady) {
			if (steady.length === 0) {
				return false;
			}
			// As loud as the loudest 0.15 seconds.
			const voice = [...steady].sort((a, b) => b - a)[Math.min(2, steady.length - 1)];
			return voice > 0.02 || (voice > 0.004 && voice > this.percentile(steady, 0.25) * 3);
		},

		percentile(values, part) {
			return [...values].sort((a, b) => a - b)[Math.floor(values.length * part)];
		},

		loudness(samples) {
			return Math.sqrt(samples.reduce((sum, sample) => sum + sample * sample, 0) / samples.length);
		},

		// Someone who's still looking for the next word leaves long pauses, and
		// speech-to-text models write those as "..." or break the sentence up.
		// This leaves at most 0.4 seconds of every pause.
		shortenPauses(samples, rate) {
			const size = rate / 50;   // 0.02 seconds
			const loudness = [];
			for (let at = 0; at < samples.length; at += size) {
				loudness.push(this.loudness(samples.subarray(at, at + size)));
			}
			// What counts as quiet depends on the noise in the room and how loud the voice is.
			const noise = this.percentile(loudness, 0.1);
			const voice = this.percentile(loudness, 0.98);
			const quiet = Math.min(Math.max(noise * 3, voice * 0.05), voice * 0.3);

			// Everything within 0.2 seconds of a sound stays.
			const near = 10;
			const keep = loudness.map((_, i) => loudness.slice(Math.max(0, i - near), i + near + 1).some((value) => value > quiet));
			return samples.filter((_, i) => keep[Math.floor(i / size)]);
		},

		async toWav(chunks, micRate) {
			const all = new Float32Array(chunks.reduce((sum, chunk) => sum + chunk.length, 0));
			chunks.forEach((chunk, i) => all.set(chunk, i * chunk.length));
			// Decoding also converts the audio to this context's sample rate.
			const rate = 16000;
			const context = new OfflineAudioContext(1, 1, rate);
			const audio = await context.decodeAudioData(this.wavFile(all, micRate));
			const samples = this.shortenPauses(audio.getChannelData(0), rate);
			return new Promise((resolve, reject) => {
				const reader = new FileReader();
				reader.onload = () => resolve(reader.result.split(",")[1]);
				reader.onerror = () => reject(reader.error);
				reader.readAsDataURL(new Blob([this.wavFile(samples, rate)]));
			});
		},

		wavFile(samples, rate) {
			const size = samples.length * 2;
			const view = new DataView(new ArrayBuffer(44 + size));
			const text = (at, value) => [...value].forEach((c, i) => view.setUint8(at + i, c.charCodeAt(0)));
			text(0, "RIFF");
			view.setUint32(4, 36 + size, true);
			text(8, "WAVEfmt ");
			view.setUint32(16, 16, true);
			view.setUint16(20, 1, true);          // PCM
			view.setUint16(22, 1, true);          // mono
			view.setUint32(24, rate, true);
			view.setUint32(28, rate * 2, true);   // bytes per second
			view.setUint16(32, 2, true);          // bytes per sample
			view.setUint16(34, 16, true);         // bits per sample
			text(36, "data");
			view.setUint32(40, size, true);
			samples.forEach((sample, i) => {
				view.setInt16(44 + i * 2, Math.max(-1, Math.min(1, sample)) * 32767, true);
			});
			return view.buffer;
		},
	};

	document.addEventListener("visibilitychange", () => simulatorMic.keepOpen(simulatorMic.staysOpen));
"""

# Fades the game's own sounds to a volume from 0 to 1. The curve is squared, so a sound ends
# softly. The browser does it, because Godot only changes the volume once per frame, and a
# tone crackles at every step. This uses what's inside Godot's own script, and if that ever
# has other names, the sounds just stay on.
const FADE_SCRIPT: String = """{
	const { gain } = GodotAudio.buses[0]._gainNode;
	const now = GodotAudio.ctx.currentTime;
	const from = gain.value;
	const curve = Array.from({ length: 65 }, (_, i) => %f + (from - %f) * (1 - i / 64) ** 2);
	gain.cancelScheduledValues(now);
	gain.setValueCurveAtTime(curve, now, %f);
	// Chrome forgets where a curve ended if nothing was playing at the time.
	gain.setValueAtTime(%f, now + %f);
}"""
# In seconds, when you start talking and after it.
const FADE_OUT: float = 0.08
const FADE_IN: float = 0.05

var stays_open: bool = false
# Has to stay in a variable, or the browser loses the callback.
var _callback: JavaScriptObject


func _ready() -> void:
	if Web.in_browser:
		JavaScriptBridge.eval(SCRIPT, true)
		_callback = JavaScriptBridge.create_callback(_on_report)


# With INF seconds of silence, it only stops when you stop it.
func start(silence: float = Settings.silence) -> void:
	if Web.in_browser:
		_fade_sounds_to(0, FADE_OUT)
		JavaScriptBridge.get_interface("simulatorMic").start(_callback, silence)
	else:
		failed.emit("Talking only works in a browser.")


# Keeps the mic open, so that a recording starts right when you press the button.
func keep_open(stays: bool) -> void:
	if Web.in_browser and stays != stays_open:
		stays_open = stays
		JavaScriptBridge.get_interface("simulatorMic").keepOpen(stays)


# "recorded" comes shortly after this.
func stop() -> void:
	JavaScriptBridge.get_interface("simulatorMic").stop()


# Throws the recording away, if there is one.
func cancel() -> void:
	if Web.in_browser:
		JavaScriptBridge.get_interface("simulatorMic").cancel()
		_fade_sounds_to(1, FADE_IN)


# Without this, the mic hears the game's own sounds through your speakers, like the bell when
# a customer comes in.
func _fade_sounds_to(volume: float, seconds: float) -> void:
	JavaScriptBridge.eval(FADE_SCRIPT % [volume, volume, seconds, volume, seconds])


func _on_report(args: Array) -> void:
	if args[0] in ["recorded", "failed"]:
		_fade_sounds_to(1, FADE_IN)
	match args[0]:
		"listening":
			listening.emit()
		"pitches":
			pitches_changed.emit(args[1])
		"recorded":
			recorded.emit(args[1])
		"failed":
			failed.emit(_problem(args[1]))


func _problem(error_name: String) -> String:
	match error_name:
		"NotAllowedError":
			return "The browser didn't allow the mic."
		"NotFoundError":
			return "No mic found."
		"Silence":
			return "Didn't hear any words."
		"EncodingError":
			return "Nothing was recorded."
	return "The mic didn't work (%s)." % error_name
