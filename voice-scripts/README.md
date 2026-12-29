# Voice scripts

`record.py` makes the recordings for the phrase menu, once with a man and once with a woman. It was made with Python 3.13, and it needs Godot 4.7 and ffmpeg.

```
KEY=... python3 record.py
```

| In the environment | What it is |
|---|---|
| `KEY` | an OpenRouter key |
| `GODOT` | where Godot is, if it isn't `godot` |
| `SERVICE` | the address of the Worker, to use it instead of OpenRouter. `KEY` is a password for it then |

It asks the game for every phrase there is (`phrases.gd`) and only records the ones that don't have a recording in `2D-simulator/heimatlos/voices/` yet. To get another take of one, delete its file and run it again. After that, open the project in Godot once, so that it imports the new files.

A new phrase gets its voices by chance, and they're saved in `voices.txt`:

```
Hendrik, Birgit, man: Ich warte.
```

That's the man, the woman, and which of the two nonbinary Heimatlos hears. The voices are dealt like cards, so all of them get the same number of phrases. The phrases you see together in a list have different ones.

Every recording gets the same loudness, and a speech model listens to it. If it doesn't understand the phrase, the script records it again, up to five times. It prints which ones that was, and a voice that can't say a phrase needs another one in `voices.txt`.

`unused/` has recordings that the game doesn't play anymore. They aren't part of what players download.
