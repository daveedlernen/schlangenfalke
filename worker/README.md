# The Worker with the keys

`worker.js` is a Cloudflare Worker that holds the OpenRouter keys, so the game works without
pasting one. Each kind of request has its own key, so OpenRouter shows what each one costs.
It fits in Cloudflare's free plan.

| Secret | What it's for |
| --- | --- |
| `PASSWORD_...` | Lets one person use the Worker, like `PASSWORD_ANNA`. At least 10 characters. `PASSWORD` alone works too |
| `LLM_KEY` | Checking and writing sentences |
| `STT_KEY` | Speech to text |
| `TTS_KEY` | Text to speech. Without it only the phrases with a recording have a voice |

The keys and the passwords are only in Cloudflare, never in this repository. The game's page is
public, and so is the Worker's address. The passwords keep strangers out, and a credit limit on
each key caps the damage if it ever leaks.

## Setup

1. On [OpenRouter](https://openrouter.ai/settings/keys), a key each for the LLM, STT and TTS, with a credit limit.
2. In the [Cloudflare dashboard](https://dash.cloudflare.com), Compute > Workers & Pages > Create application > Start with Hello World! > Deploy.
3. In that Worker, Edit code: all of `worker.js` in place of what's there, then Deploy.
4. Settings > Variables and Secrets > Add: the secrets from the table, each with the type Secret, then Deploy.
5. The Worker's address (`https://….workers.dev`, without a slash at the end) as `WORKER` in `2D-simulator/shared/settings.gd`. The game ignores every other address, so a new Worker only works on the branches that have its address.

## In each browser, once

The Worker's own address (`https://….workers.dev`) asks for the password and then opens the
branch picked under it. If something's wrong with a key, it says so and stays open. The game
remembers the password for all the branches that have this code. The list has every branch with a
published page and starts on dev. `?branch=ui` at the end of the address starts it on another branch.

Deleting or changing somebody's password locks out only that person. The keys are shared, so
OpenRouter shows what everybody used together.
A change to `worker.js` only counts after step 3 again.
