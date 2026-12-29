#!/usr/bin/env python3
# Records the phrases in the phrase menu that don't have a recording yet, see README.md.
#
#   KEY=... python3 record.py
import array, base64, json, math, os, random, re, subprocess, threading, time, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parent / "2D-simulator"
VOICES = GAME / "heimatlos" / "voices"
LIST = VOICES / "voices.txt"

GODOT = os.environ.get("GODOT", "godot")
KEY = os.environ.get("KEY", "")
# The Worker's address works here too, with a password for it as the key.
SERVICE = os.environ.get("SERVICE", "https://openrouter.ai/api/v1")

# The German voices of the voice model in shared/llm.gd.
POOL = {
    "man": ["Bastian", "Fabian", "Florian", "Hendrik", "Jannik", "Josef", "Kilian", "Matthias", "Reinhard", "Tobias"],
    "woman": ["Annika", "Birgit", "Carina", "Franziska", "Heidi", "Heike", "Johanna", "Miriam", "Sabine", "Steffi"],
}
# Listens to every recording. If it doesn't understand one, that's recorded again.
LISTENER = "mistralai/voxtral-small-transcribe-3-1"
TAKES = 5
# When a key has little credit left, OpenRouter refuses it more than one of these at a time.
LISTENING = threading.Lock()

RATE = 44100
LOUDNESS = 3200    # the average of the parts with a voice, out of 32767
LOUDEST = 30000


def phrases():
    out = subprocess.run([GODOT, "--headless", "--path", str(GAME), "-s", str(HERE / "phrases.gd")],
                         capture_output=True, text=True).stdout
    return json.loads(next(line for line in out.splitlines() if line.startswith("{")))


# The voices are dealt like cards, so all of them get the same number of phrases. The phrases
# you see together in a list have different ones.
def deal(names, dealt, in_list):
    left = [name for name in names if name not in in_list[1 - len(names):]]
    fewest = min(dealt.count(name) for name in left)
    return random.choice([name for name in left if dealt.count(name) == fewest])


def pick_voices(lists):
    picked = {}
    if LIST.exists():
        for line in LIST.read_text("utf8").splitlines():
            voices, says = line.split(": ", 1)
            picked[says] = voices.split(", ")
    for files in lists.values():
        for says in files:
            if says not in picked:
                voices = []
                for i, who in enumerate(POOL):
                    in_list = [picked[other][i] for other in files if other in picked]
                    voices.append(deal(POOL[who], [dealt[i] for dealt in picked.values()], in_list))
                picked[says] = voices + [random.choice(list(POOL))]
    LIST.write_text("".join(f"{', '.join(voices)}: {says}\n" for says, voices in picked.items()), "utf8")
    return picked


def ask(path, body):
    request = urllib.request.Request(SERVICE + path, json.dumps(body).encode(), {
        "Authorization": "Bearer " + KEY, "Content-Type": "application/json",
        "Origin": "http://localhost:8100", "User-Agent": "record.py"})   # the Worker only answers the game's pages
    for wait in (1, 2, 4, 8, 15, None):
        try:
            with urllib.request.urlopen(request, timeout=30) as reply:
                return reply.read()
        except (urllib.error.URLError, TimeoutError) as error:
            if wait is None or getattr(error, "code", 500) in (400, 401, 403, 404):
                raise
            time.sleep(wait)


def ffmpeg(sound, *arguments):
    return subprocess.run(["ffmpeg", "-v", "error", *arguments], input=sound, capture_output=True, check=True).stdout


# Without the silence around it, and as loud as all the others.
def even_out(mp3):
    sound = array.array("h", ffmpeg(mp3, "-i", "-", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-"))
    step = RATE // 50
    parts = [sum(x * x for x in sound[i:i + step]) / step for i in range(0, len(sound) - step, step)]
    loud = [i for i, part in enumerate(parts) if part > max(parts) * 0.0025]
    # Some end with a click, long after the last word.
    for i in range(len(loud) - 1, 0, -1):
        if loud[-1] - loud[i] > 10:
            break
        if loud[i] - loud[i - 1] > 20:
            loud = loud[:i]
            break
    voice = [part for part in parts[loud[0]:loud[-1] + 1] if part > max(parts) * 0.01]
    sound = sound[max(0, loud[0] * step - RATE // 25):(loud[-1] + 1) * step + RATE // 8]
    factor = min(LOUDNESS / math.sqrt(sum(voice) / len(voice)), LOUDEST / max(map(abs, sound)))
    return array.array("h", (int(x * factor) for x in sound)).tobytes()


def letters(text):
    return re.sub("[^a-zäöüß]", "", text.lower())


def is_understood(raw, says):
    wav = ffmpeg(raw, "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-f", "wav", "-ar", "16000", "-")
    body = {"model": LISTENER, "language": "de", "input_audio": {"format": "wav", "data": base64.b64encode(wav).decode()}}
    with LISTENING:
        heard = json.loads(ask("/audio/transcriptions", body)).get("text", "")
    return letters(heard) == letters(says), heard


def record(model, says, voice, file):
    heard = []
    for _ in range(TAKES):
        raw = even_out(ask("/audio/speech", {"model": model, "voice": voice, "input": says, "response_format": "mp3"}))
        understood, text = is_understood(raw, says)
        heard.append(text)
        if understood:
            break
    file.parent.mkdir(exist_ok=True)
    ffmpeg(raw, "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-b:a", "64k", str(file))
    return "" if len(heard) == 1 else "%s, %s: %s after %s" % (says, voice,
        "understood" if understood else "NEVER UNDERSTOOD", heard)


# One that fails doesn't stop the others. It's still missing the next time.
def try_to_record(job):
    try:
        return record(*job)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        return "%s, %s: FAILED, %s" % (job[1], job[2], error)


def main():
    menu = phrases()
    picked = pick_voices(menu["lists"])
    jobs = []
    for files in menu["lists"].values():
        for says, file in files.items():
            for voice in picked[says][:2]:
                path = VOICES / voice / (file + ".mp3")
                if not path.exists():
                    jobs.append((menu["model"], says, voice, path))
    print(len(jobs), "recordings to make", flush=True)
    with ThreadPoolExecutor(4) as pool:
        for i, note in enumerate(pool.map(try_to_record, jobs), 1):
            if note or i % 50 == 0:
                print(i, note, flush=True)
    print("done")


if __name__ == "__main__":
    main()
