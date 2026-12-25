extends Node
# Records the mic. It only works in a browser, which asks for permission the first time.

signal listening
# The recording, as a WAV file in base64.
signal recorded(wav: String)
signal failed(problem: String)

# Every browser records in its own format, so this turns the recording into a
# 16 kHz mono WAV, which speech-to-text models take. "report" gets "listening",
# then "recorded" with the WAV, or "failed" with the name of the browser's error.
const SCRIPT: String = """
	window.simulatorMic = {
		// Goes up with every start and cancel, so an old recording can tell it's old.
		run: 0,
		recorder: null,

		async start(report) {
			const run = ++this.run;
			const tell = (what, value) => {
				if (run === this.run) {
					report(what, value);
				}
			};
			try {
				const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
				const release = () => stream.getTracks().forEach((track) => track.stop());
				if (run !== this.run) {
					release();
					return;
				}
				const chunks = [];
				const recorder = new MediaRecorder(stream);
				recorder.ondataavailable = (event) => chunks.push(event.data);
				recorder.onstop = async () => {
					release();
					try {
						tell("recorded", await this.toWav(new Blob(chunks)));
					} catch (error) {
						tell("failed", error.name);
					}
				};
				recorder.start();
				this.recorder = recorder;
				tell("listening", "");
			} catch (error) {
				tell("failed", error.name);
			}
		},

		stop() {
			// It has already stopped if the browser took the mic away.
			if (this.recorder !== null && this.recorder.state !== "inactive") {
				this.recorder.stop();
			}
		},

		cancel() {
			this.run++;
			this.stop();
		},

		// Someone who's still looking for the next word leaves long pauses, and
		// speech-to-text models write those as "..." or break the sentence up.
		// This leaves at most 0.4 seconds of every pause.
		shortenPauses(samples, rate) {
			const size = rate / 50;   // 0.02 seconds
			const loudness = [];
			for (let at = 0; at < samples.length; at += size) {
				const part = samples.subarray(at, at + size);
				loudness.push(Math.sqrt(part.reduce((sum, sample) => sum + sample * sample, 0) / part.length));
			}
			// What counts as quiet depends on the noise in the room and how loud the voice is.
			const sorted = [...loudness].sort((a, b) => a - b);
			const noise = sorted[Math.floor(sorted.length * 0.1)];
			const voice = sorted[Math.floor(sorted.length * 0.98)];
			const quiet = Math.min(Math.max(noise * 3, voice * 0.05), voice * 0.3);

			// Everything within 0.2 seconds of a sound stays.
			const near = 10;
			const keep = loudness.map((_, i) => loudness.slice(Math.max(0, i - near), i + near + 1).some((value) => value > quiet));
			return samples.filter((_, i) => keep[Math.floor(i / size)]);
		},

		async toWav(blob) {
			const rate = 16000;
			// Decoding also converts the audio to this context's sample rate.
			const context = new OfflineAudioContext(1, 1, rate);
			const audio = await context.decodeAudioData(await blob.arrayBuffer());
			const mono = new Float32Array(audio.length);
			for (let channel = 0; channel < audio.numberOfChannels; channel++) {
				audio.getChannelData(channel).forEach((sample, i) => {
					mono[i] += sample / audio.numberOfChannels;
				});
			}
			const samples = this.shortenPauses(mono, rate);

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

			return new Promise((resolve, reject) => {
				const reader = new FileReader();
				reader.onload = () => resolve(reader.result.split(",")[1]);
				reader.onerror = () => reject(reader.error);
				reader.readAsDataURL(new Blob([view]));
			});
		},
	};
"""

# Has to stay in a variable, or the browser loses the callback.
var _callback: JavaScriptObject


func _ready() -> void:
	if Web.in_browser:
		JavaScriptBridge.eval(SCRIPT, true)
		_callback = JavaScriptBridge.create_callback(_on_report)


func start() -> void:
	if Web.in_browser:
		JavaScriptBridge.get_interface("simulatorMic").start(_callback)
	else:
		failed.emit("Talking only works in a browser.")


# "recorded" comes shortly after this.
func stop() -> void:
	JavaScriptBridge.get_interface("simulatorMic").stop()


# Throws the recording away, if there is one.
func cancel() -> void:
	if Web.in_browser:
		JavaScriptBridge.get_interface("simulatorMic").cancel()


func _on_report(args: Array) -> void:
	match args[0]:
		"listening":
			listening.emit()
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
		"EncodingError":
			return "Nothing was recorded."
	return "The mic didn't work (%s)." % error_name
