// SpeakSmart AI — server
// Serves the web app and exposes POST /api/chat, which asks Claude for a
// conversational reply plus a grammar review of the learner's last sentence.

import http from "node:http";
import path from "node:path";
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import Anthropic from "@anthropic-ai/sdk";
import { demoReply } from "./demo.js";

const PORT = Number(process.env.PORT) || 3000;
const MODEL = process.env.SPEAKSMART_MODEL || "claude-haiku-5-5";
// Server-side refusal fallbacks exist for the larger models only.
const FALLBACK = MODEL.includes("haiku")
  ? {}
  : { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" };
const PUBLIC_DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), "public");

// The SDK reads ANTHROPIC_API_KEY (or an `ant auth login` profile) on its own.
const client = new Anthropic();
// Flips to true when no working credentials are found; the built-in demo coach
// answers instead, so the app can still be shown.
let demoMode = false;

function answerInDemoMode(res, body, why) {
  if (!demoMode) console.warn(`${why} — answering in demo mode (see README).`);
  demoMode = true;
  sendJson(res, 200, { ...demoReply(body), demo: true });
}

// ---------- Prompt ----------

const LEVELS = {
  beginner: "a beginner. Use short, simple sentences and common words.",
  intermediate: "an intermediate learner. Use natural everyday English.",
  advanced: "an advanced learner. Use rich, natural English with idioms where they fit.",
};

function buildSystemPrompt({ userName, level, scenario }) {
  const who = userName ? `The learner's name is ${userName}.` : "";
  const setting = scenario
    ? `This is a role-play. You play: ${scenario.aiRole}. The learner plays: ${scenario.userRole}. ` +
      `Situation: ${scenario.situation} Stay in character in "reply" and keep the scene moving.`
    : "This is a free, friendly conversation. Follow the learner's interests and ask follow-up questions.";

  return `You are SpeakSmart, a warm and encouraging English speaking partner. ${who}
The learner is ${LEVELS[level] ?? LEVELS.intermediate}

${setting}

The learner speaks out loud and their speech is transcribed, so their messages have no reliable punctuation or capitalisation. Never treat missing punctuation, capitalisation, or likely transcription slips as mistakes. Judge only what they actually said: grammar, word choice, and unnatural phrasing.

For every learner message, return:
- "reply": your spoken response. It is read aloud by text-to-speech, so write 1-3 short conversational sentences with no markdown, lists, or emoji, and usually end with a question to keep them talking. Do not mention their mistakes here; the app shows corrections separately.
- "is_correct": true when the learner's last message has no real grammar or word-choice mistake.
- "corrected": the learner's last message rewritten in correct, natural English with proper punctuation. Keep their meaning and their own words wherever those were fine.
- "mistakes": one entry per real mistake, most important first, at most three. "wrong" is the exact phrase they said, "right" is the fix, and "explanation" is one plain sentence a learner can understand, without grammar jargon where possible. Empty when is_correct is true.
- "tip": one short, encouraging line. Praise something specific when they were correct; otherwise give the one thing to remember.`;
}

const OUTPUT_SCHEMA = {
  type: "object",
  properties: {
    reply: { type: "string" },
    is_correct: { type: "boolean" },
    corrected: { type: "string" },
    mistakes: {
      type: "array",
      items: {
        type: "object",
        properties: {
          wrong: { type: "string" },
          right: { type: "string" },
          explanation: { type: "string" },
        },
        required: ["wrong", "right", "explanation"],
        additionalProperties: false,
      },
    },
    tip: { type: "string" },
  },
  required: ["reply", "is_correct", "corrected", "mistakes", "tip"],
  additionalProperties: false,
};

// ---------- Claude call ----------

async function askClaude(body) {
  const response = await client.beta.messages.create({
    model: MODEL,
    max_tokens: 4000,
    // Where supported: if the model declines, the API retries on a fallback model.
    ...FALLBACK,
    system: buildSystemPrompt(body),
    messages: body.messages,
    // Low effort keeps a spoken conversation feeling quick.
    output_config: {
      effort: "low",
      format: { type: "json_schema", schema: OUTPUT_SCHEMA },
    },
  });

  if (response.stop_reason === "refusal") {
    throw new HttpError(422, "The assistant couldn't respond to that. Try saying something else.");
  }
  if (response.stop_reason === "max_tokens") {
    throw new HttpError(502, "The response was cut off. Please try again.");
  }
  const text = response.content.find((b) => b.type === "text")?.text;
  if (!text) throw new HttpError(502, "The assistant returned an empty response.");
  return JSON.parse(text);
}

// ---------- Request handling ----------

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

function validate(body) {
  if (!body || !Array.isArray(body.messages) || body.messages.length === 0) {
    throw new HttpError(400, "messages must be a non-empty array.");
  }
  const messages = body.messages.map((m) => {
    if ((m?.role !== "user" && m?.role !== "assistant") || typeof m.content !== "string" || !m.content.trim()) {
      throw new HttpError(400, "Each message needs a role (user/assistant) and text content.");
    }
    return { role: m.role, content: m.content.slice(0, 4000) };
  });
  if (messages.at(-1).role !== "user") {
    throw new HttpError(400, "The last message must come from the user.");
  }
  // The app opens each conversation with a line from the AI, but the API
  // expects the learner to speak first.
  if (messages[0].role === "assistant") {
    messages.unshift({ role: "user", content: "(The conversation begins. Greet me.)" });
  }
  let scenario = null;
  if (body.scenario && typeof body.scenario === "object") {
    const s = body.scenario;
    scenario = {
      aiRole: String(s.aiRole ?? "").slice(0, 200),
      userRole: String(s.userRole ?? "").slice(0, 200),
      situation: String(s.situation ?? "").slice(0, 500),
    };
  }
  return {
    messages,
    scenario,
    userName: String(body.userName ?? "").slice(0, 60),
    level: body.level in LEVELS ? body.level : "intermediate",
  };
}

async function readJson(req) {
  let raw = "";
  for await (const chunk of req) {
    raw += chunk;
    if (raw.length > 200_000) throw new HttpError(413, "Request too large.");
  }
  try {
    return JSON.parse(raw);
  } catch {
    throw new HttpError(400, "Invalid JSON.");
  }
}

function sendJson(res, status, data) {
  res.writeHead(status, { "Content-Type": "application/json; charset=utf-8" });
  res.end(JSON.stringify(data));
}

async function handleChat(req, res) {
  const body = validate(await readJson(req));

  try {
    const result = await askClaude(body);
    demoMode = false;
    sendJson(res, 200, { ...result, demo: false });
  } catch (error) {
    if (error instanceof HttpError) throw error;
    if (error instanceof Anthropic.CredentialsError) {
      return answerInDemoMode(res, body, "No Claude credentials found");
    }
    if (error instanceof Anthropic.AuthenticationError || error instanceof Anthropic.PermissionDeniedError) {
      return answerInDemoMode(res, body, "Claude rejected the credentials");
    }
    if (error instanceof Anthropic.RateLimitError) {
      throw new HttpError(429, "Too many requests right now. Wait a moment and try again.");
    }
    if (error instanceof Anthropic.APIConnectionError) {
      throw new HttpError(503, "Couldn't reach the AI service. Check your internet connection.");
    }
    if (error instanceof Anthropic.APIError) {
      console.error(`Claude API error ${error.status}: ${error.message}`);
      throw new HttpError(502, "The AI service had a problem. Please try again.");
    }
    throw error;
  }
}

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".json": "application/json",
};

async function serveStatic(req, res) {
  const url = new URL(req.url, "http://localhost");
  const rel = url.pathname === "/" ? "index.html" : decodeURIComponent(url.pathname).replace(/^\/+/, "");
  const file = path.join(PUBLIC_DIR, rel);
  if (!file.startsWith(PUBLIC_DIR + path.sep)) throw new HttpError(403, "Forbidden");
  try {
    const data = await readFile(file);
    res.writeHead(200, { "Content-Type": MIME[path.extname(file)] ?? "application/octet-stream" });
    res.end(data);
  } catch {
    if (url.pathname === "/") {
      res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
      return res.end(
        `SpeakSmart AI server is running.\n\n` +
          `It is used by the SpeakSmart AI mobile app; there is no web page here.\n` +
          `Status: /api/status\n`,
      );
    }
    throw new HttpError(404, "Not found");
  }
}

const server = http.createServer(async (req, res) => {
  // The mobile app calls this API from another origin (emulator, phone, browser).
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type");
  if (req.method === "OPTIONS") return res.writeHead(204).end();
  try {
    if (req.method === "POST" && req.url === "/api/chat") await handleChat(req, res);
    else if (req.method === "GET" && req.url === "/api/status") sendJson(res, 200, { ai: !demoMode, model: MODEL });
    else if (req.method === "GET") await serveStatic(req, res);
    else throw new HttpError(405, "Method not allowed");
  } catch (error) {
    const status = error instanceof HttpError ? error.status : 500;
    if (status === 500) console.error(error);
    if (!res.headersSent) sendJson(res, status, { error: status === 500 ? "Something went wrong." : error.message });
  }
});

// Check the credentials once at start-up (looking up the model costs nothing),
// so /api/status is right before the first message is sent.
async function checkCredentials() {
  try {
    await client.models.retrieve(MODEL);
    console.log(`AI connected (${MODEL}).`);
  } catch (error) {
    if (
      error instanceof Anthropic.CredentialsError ||
      error instanceof Anthropic.AuthenticationError ||
      error instanceof Anthropic.PermissionDeniedError
    ) {
      demoMode = true;
      console.warn("No working API key — answering in demo mode (see README).");
    } else {
      console.warn(`Could not check the API key yet: ${error.message}`);
    }
  }
}

server.listen(PORT, () => {
  console.log(`SpeakSmart AI running at http://localhost:${PORT}`);
  checkCredentials();
});
