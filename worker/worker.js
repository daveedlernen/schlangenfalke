// A Cloudflare Worker that holds the OpenRouter keys, so nobody has to paste one into the game.
// The game sends its requests here with a password, and this passes them on to OpenRouter with
// the right key. README.md says how to set it up.
//
// The keys and the password are secrets in the Worker's settings. They never go in this file:
//   PASSWORD_...   what the game sends, one for each person, like PASSWORD_ANNA. At least 10
//                  characters. Deleting it locks out only that person. PASSWORD alone works too
//   LLM_KEY        for checking and writing sentences
//   STT_KEY        for speech to text
//   TTS_KEY        for text to speech. Without it the game has no voice

const OPENROUTER = "https://openrouter.ai/api/v1";
const PAGES = "https://daveedlernen.github.io";
const GAME = PAGES + "/schlangenfalke/";
// Everything that's published, with a folder for each branch.
const PUBLISHED = "https://api.github.com/repos/daveedlernen/schlangenfalke/git/trees/gh-pages?recursive=1";

// Which key each request uses. Nothing else gets passed on.
const KEYS = {
	"/chat/completions": "LLM_KEY",
	"/audio/transcriptions": "STT_KEY",
	"/audio/speech": "TTS_KEY",
};
const CAN_BE_MISSING = ["TTS_KEY"];
const SHORTEST_PASSWORD = 10;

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

// "problem" is "" when the key works.
async function checkKey(name, env) {
	const key = (env[name] ?? "").trim();
	if (!key) {
		return { name, problem: CAN_BE_MISSING.includes(name) ? "" : `${name} is missing in the Worker.` };
	}
	const reply = await fetch(OPENROUTER + "/key", { headers: { "Authorization": "Bearer " + key } });
	if (!reply.ok) {
		return { name, problem: whatsWrong(name, reply.status, await reply.text()) || `OpenRouter sent back error ${reply.status} for ${name}.` };
	}
	return { name, problem: "" };
}

// Takes equally long wherever the first difference is, so nobody can guess it letter by letter.
async function same(a, b) {
	const [x, y] = await Promise.all([a, b].map(async (text) =>
		new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)))));
	return x.reduce((difference, byte, i) => difference | (byte ^ y[i]), 0) === 0;
}

// The Worker's own page. You enter the password once in each browser. Then it opens the
// game with the password, which the game remembers. If something's wrong with a key, it says so and
// stays open.
// The branch list is every branch with a published page, asked from GitHub each time the page opens.
// It starts on dev, or with "?branch=ui" at the end of the address on that branch.
const PAGE = `<!DOCTYPE html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Schlangenfalke keys</title>
<style>
	body { font: 18px/1.5 system-ui, sans-serif; max-width: 460px; margin: 40px auto; padding: 0 16px; background: #0c0c12; color: #eceef2; }
	input, select, button { box-sizing: border-box; width: 100%; font: inherit; padding: 12px; margin-top: 12px; border-radius: 6px; border: 1px solid #5a5d6b; }
	input, select { background: #1b1c26; color: inherit; }
	button { background: #eceef2; color: #0c0c12; font-weight: 600; }
	#message { color: #ff9d94; }
</style>
<h1>Schlangenfalke</h1>
<form id="form">
	<input type="text" name="username" value="schlangenfalke" autocomplete="username" hidden>
	<label for="password">Password</label>
	<input id="password" type="password" autocomplete="current-password" required autofocus>
	<label for="branch" style="display: block; margin-top: 12px">Branch</label>
	<select id="branch"></select>
	<button>Continue</button>
</form>
<p id="message" role="alert"></p>
<script>
	const get = (id) => document.getElementById(id);
	const first = new URLSearchParams(location.search).get("branch") || "dev";
	get("branch").add(new Option(first));
	// If GitHub doesn't answer, the list only has the first branch.
	fetch("${PUBLISHED}").then((reply) => reply.json()).then(({ tree }) => {
		const branches = tree.map((file) => file.path).filter((path) => path.endsWith("/index.html"))
			.map((path) => path.slice(0, -"/index.html".length));
		const chosen = get("branch").value;
		get("branch").replaceChildren(...[...new Set([first, ...branches])].sort().map((name) => new Option(name)));
		get("branch").value = chosen;
	}).catch(() => {});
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
		const problems = reply.keys.map((key) => key.problem).filter(Boolean);
		if (problems.length) {
			get("message").textContent = problems.join(" ");
			return;
		}
		location.href = "${GAME}" + get("branch").value.split("/").map(encodeURIComponent).join("/") + "/#worker="
			+ encodeURIComponent(location.origin) + "&password=" + encodeURIComponent(password);
	});
</script>
</html>`;
