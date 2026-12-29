// A Cloudflare Worker that holds the OpenRouter keys, so nobody has to paste one into the game.
// The game sends its requests here with a password, and this passes them on to OpenRouter with
// the right key. README.md says how to set it up.
//
// The keys and the password are secrets in the Worker's settings. They never go in this file:
//   PASSWORD_...   what the game sends, one for each person, like PASSWORD_ANNA. At least 16
//                  characters. Deleting it locks out only that person. PASSWORD alone works too
//   LLM_KEY        for checking and writing sentences
//   STT_KEY        for speech to text
//   TTS_KEY        for text to speech. Without it the game has no voice

const OPENROUTER = "https://openrouter.ai/api/v1";
const PAGES = "https://daveedlernen.github.io";
const GAME = PAGES + "/schlangenfalke/";

// Which key each request uses. Nothing else gets passed on.
const KEYS = {
	"/chat/completions": "LLM_KEY",
	"/audio/transcriptions": "STT_KEY",
	"/audio/speech": "TTS_KEY",
};
const CAN_BE_MISSING = ["TTS_KEY"];
const SHORTEST_PASSWORD = 16;

export default {
	async fetch(request, env) {
		const { pathname } = new URL(request.url);
		if (pathname === "/" && request.method === "GET") {
			return new Response(PAGE, { headers: {
				"Content-Type": "text/html; charset=utf-8",
				"Referrer-Policy": "no-referrer",
				"X-Frame-Options": "DENY",
			} });
		}

		const reply = request.method === "OPTIONS" ? new Response(null, { status: 204 }) : await answer(pathname, request, env);
		// Browsers only let the game read the answer when this names the page it's on.
		const origin = request.headers.get("Origin") ?? "";
		if (origin === PAGES || /^http:\/\/localhost(:\d+)?$/.test(origin)) {
			reply.headers.set("Access-Control-Allow-Origin", origin);
			reply.headers.set("Access-Control-Allow-Headers", "Authorization, Content-Type");
			reply.headers.set("Access-Control-Max-Age", "86400");
		}
		reply.headers.set("Vary", "Origin");
		return reply;
	},
};

async function answer(pathname, request, env) {
	const refused = await checkPassword((request.headers.get("Authorization") ?? "").replace(/^Bearer /, ""), env);
	if (refused) {
		return refused;
	}

	if (pathname === "/key" && request.method === "GET") {
		return Response.json({ keys: await Promise.all(Object.values(KEYS).map((name) => checkKey(name, env))) });
	}
	const name = Object.hasOwn(KEYS, pathname) ? KEYS[pathname] : "";
	if (!name || request.method !== "POST") {
		return problem(404, "The Worker doesn't know this request.");
	}
	const key = (env[name] ?? "").trim();
	if (!key) {
		return problem(500, `${name} is missing in the Worker.`);
	}

	const reply = await fetch(OPENROUTER + pathname, {
		method: "POST",
		headers: { "Authorization": "Bearer " + key, "Content-Type": "application/json" },
		body: request.body,
	});
	if (reply.ok) {
		return pass(reply, reply.body);
	}
	const text = await reply.text();
	// With little credit, OpenRouter also sends a 402 when two requests overlap. The key is fine
	// then, so the game gets the status for "busy".
	if (text.includes("in_flight_budget_exhausted")) {
		return pass(new Response(null, { status: 429 }), text);
	}
	const wrong = whatsWrong(name, reply.status, text);
	return wrong ? problem(502, wrong) : pass(reply, text);
}

// Returns null when it's somebody's password, and otherwise the answer that says what's wrong.
async function checkPassword(sent, env) {
	const names = Object.keys(env).filter((name) => /^PASSWORD(_|$)/.test(name) && env[name].trim());
	if (!names.length) {
		return problem(500, "The Worker has no password yet.");
	}
	const matches = await Promise.all(names.map((name) => same(sent, env[name].trim())));
	const name = names[matches.indexOf(true)];
	if (!name) {
		return problem(401, "The Worker doesn't accept this password.");
	}
	if (env[name].trim().length < SHORTEST_PASSWORD) {
		return problem(500, `${name} is shorter than ${SHORTEST_PASSWORD} characters, so the Worker doesn't accept it.`);
	}
	return null;
}

function pass(reply, body) {
	return new Response(body, {
		status: reply.status,
		headers: { "Content-Type": reply.headers.get("Content-Type") ?? "application/json" },
	});
}

// The game shows what's in "worker" as it is.
function problem(status, text) {
	return Response.json({ worker: text }, { status });
}

// Returns "" when it isn't about the key.
function whatsWrong(name, status, text) {
	if (status === 401) {
		return `OpenRouter doesn't accept ${name}.`;
	}
	if (status === 402 || (status === 403 && /limit/i.test(text))) {
		return `${name} is out of credits, or has reached its limit.`;
	}
	return "";
}

// "today", "month" and "left" are in dollars. "left" is null when the key has no limit.
async function checkKey(name, env) {
	const key = (env[name] ?? "").trim();
	if (!key) {
		return { name, missing: true, problem: CAN_BE_MISSING.includes(name) ? "" : `${name} is missing in the Worker.` };
	}
	const reply = await fetch(OPENROUTER + "/key", { headers: { "Authorization": "Bearer " + key } });
	const text = await reply.text();
	if (!reply.ok) {
		return { name, problem: whatsWrong(name, reply.status, text) || `OpenRouter sent back error ${reply.status} for ${name}.` };
	}
	const { data } = JSON.parse(text);
	return { name, problem: "", today: data.usage_daily, month: data.usage_monthly, left: data.limit_remaining };
}

// Takes equally long wherever the first difference is, so nobody can guess it letter by letter.
async function same(a, b) {
	const [x, y] = await Promise.all([a, b].map(async (text) =>
		new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)))));
	return x.reduce((difference, byte, i) => difference | (byte ^ y[i]), 0) === 0;
}

// The Worker's own page. You enter the password once in each browser. It shows what each key has
// used, and its link opens the game with the password, which the game then remembers.
// "?branch=ui" at the end of the address opens the game of that branch, and otherwise it's dev.
const PAGE = `<!DOCTYPE html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Schlangenfalke keys</title>
<style>
	body { font: 18px/1.5 system-ui, sans-serif; max-width: 460px; margin: 40px auto; padding: 0 16px; background: #0c0c12; color: #eceef2; }
	input, button, #open { box-sizing: border-box; width: 100%; font: inherit; padding: 12px; margin-top: 12px; border-radius: 6px; border: 1px solid #5a5d6b; }
	input { background: #1b1c26; color: inherit; }
	button, #open { display: block; background: #eceef2; color: #0c0c12; text-align: center; text-decoration: none; font-weight: 600; }
	table { width: 100%; border-collapse: collapse; margin-top: 12px; }
	th, td { text-align: left; padding: 8px 0; border-bottom: 1px solid #33343f; }
	#message { color: #ff9d94; }
</style>
<h1>Schlangenfalke</h1>
<form id="form">
	<input type="text" name="username" value="schlangenfalke" autocomplete="username" hidden>
	<label for="password">Password</label>
	<input id="password" type="password" autocomplete="current-password" required autofocus>
	<button>Continue</button>
</form>
<p id="message" role="alert"></p>
<div id="result" hidden>
	<a id="open">Open the game</a>
	<table>
		<thead><tr><th>Key</th><th>Today</th><th>This month</th><th>Left</th></tr></thead>
		<tbody id="keys"></tbody>
	</table>
</div>
<script>
	const get = (id) => document.getElementById(id);
	const dollars = (amount) => typeof amount === "number" ? "$" + amount.toFixed(4) : "no limit";
	get("form").addEventListener("submit", async (event) => {
		event.preventDefault();
		const password = get("password").value.trim();
		get("message").textContent = "";
		let reply;
		try {
			reply = await (await fetch("/key", { headers: { "Authorization": "Bearer " + password } })).json();
		} catch {
			get("message").textContent = "That didn't work. Try again.";
			return;
		}
		if (!reply.keys) {
			get("message").textContent = reply.worker;
			return;
		}
		get("message").textContent = reply.keys.map((key) => key.problem).filter(Boolean).join(" ");
		get("keys").replaceChildren(...reply.keys.map((key) => {
			const row = document.createElement("tr");
			const cells = key.missing ? [key.name, "not set", "", ""]
				: key.problem ? [key.name, "problem", "", ""]
				: [key.name, dollars(key.today), dollars(key.month), dollars(key.left)];
			row.append(...cells.map((text) => Object.assign(document.createElement("td"), { textContent: text })));
			return row;
		}));
		const branch = new URLSearchParams(location.search).get("branch") || "dev";
		get("open").href = "${GAME}" + branch.split("/").map(encodeURIComponent).join("/") + "/#worker="
			+ encodeURIComponent(location.origin) + "&password=" + encodeURIComponent(password);
		get("form").hidden = true;
		get("result").hidden = false;
	});
</script>
</html>`;
