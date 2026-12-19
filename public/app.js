// SpeakSmart AI — client
"use strict";

const $ = (sel) => document.querySelector(sel);
const $$ = (sel) => [...document.querySelectorAll(sel)];

function el(tag, className, text) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text != null) node.textContent = text;
  return node;
}
function icon(name) {
  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  const use = document.createElementNS("http://www.w3.org/2000/svg", "use");
  use.setAttribute("href", `#i-${name}`);
  svg.append(use);
  return svg;
}

// ---------- Content ----------

const TOPICS = [
  { emoji: "👋", title: "Introduce Yourself", desc: "Name, home town, what you do", opener: "Hi there! I'd love to get to know you. Can you tell me a little about yourself?" },
  { emoji: "⏰", title: "My Daily Routine", desc: "Mornings, work, evenings", opener: "Let's talk about your day. What does a normal morning look like for you?" },
  { emoji: "🎨", title: "Hobbies & Free Time", desc: "What you enjoy doing", opener: "What do you like to do in your free time?" },
  { emoji: "🍜", title: "Food & Cooking", desc: "Favourite dishes and meals", opener: "I'm getting hungry! What is your favourite food, and why do you like it?" },
  { emoji: "✈️", title: "Travel & Places", desc: "Trips you took or dream of", opener: "Tell me about a place you have visited, or a place you would love to visit." },
  { emoji: "🎉", title: "Weekend Plans", desc: "Past and future weekends", opener: "What did you do last weekend? Or what are your plans for the next one?" },
];

const SCENARIOS = [
  { emoji: "💼", title: "Job Interview", desc: "Answer common interview questions",
    aiRole: "a friendly but professional hiring manager", userRole: "a candidate applying for a job",
    situation: "A first-round job interview. Ask one typical interview question at a time.",
    opener: "Good morning, and thank you for coming in today. To begin, could you tell me a little about yourself?" },
  { emoji: "🍽️", title: "At a Restaurant", desc: "Order food and ask questions",
    aiRole: "a waiter at a casual restaurant", userRole: "a customer",
    situation: "The customer has just sat down. Take their order, suggest dishes, and handle requests.",
    opener: "Good evening, and welcome! Here is the menu. Can I get you something to drink while you decide?" },
  { emoji: "🛫", title: "At the Airport", desc: "Check in for your flight",
    aiRole: "an airline check-in agent", userRole: "a passenger checking in for an international flight",
    situation: "Check in the passenger: passport, destination, bags, seat preference, gate information.",
    opener: "Hello! Welcome to check-in. May I see your passport, and where are you flying to today?" },
  { emoji: "🩺", title: "Doctor's Visit", desc: "Describe how you feel",
    aiRole: "a kind family doctor", userRole: "a patient who is not feeling well",
    situation: "A routine appointment. Ask about symptoms and give simple, general advice.",
    opener: "Hello, please have a seat. What brings you in today?" },
  { emoji: "🛍️", title: "Shopping for Clothes", desc: "Sizes, prices and returns",
    aiRole: "a helpful shop assistant in a clothing store", userRole: "a customer looking for something to buy",
    situation: "Help the customer find an item, discuss size, colour, price, and payment.",
    opener: "Hi, welcome in! Are you looking for anything in particular today?" },
  { emoji: "🏨", title: "Hotel Check-in", desc: "Arrive and ask about your room",
    aiRole: "a hotel receptionist", userRole: "a guest arriving at the hotel",
    situation: "Check the guest in: reservation name, length of stay, breakfast, Wi-Fi, any requests.",
    opener: "Good afternoon, and welcome to the Grand Park Hotel. Do you have a reservation with us?" },
];

// ---------- Saved state ----------

const STORE_KEY = "speaksmart.v1";
const defaults = {
  name: "", level: "intermediate", autoSpeak: true, rate: 0.95, voice: "",
  stats: { sentences: 0, correct: 0, sessions: 0, streak: 0, lastDay: "" },
  reviews: [],
};
const state = load();

function load() {
  try {
    const saved = JSON.parse(localStorage.getItem(STORE_KEY)) || {};
    return { ...defaults, ...saved, stats: { ...defaults.stats, ...saved.stats } };
  } catch {
    return structuredClone(defaults);
  }
}
function save() {
  localStorage.setItem(STORE_KEY, JSON.stringify(state));
}

const dayKey = (d = new Date()) => `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`;

function currentStreak() {
  const { streak, lastDay } = state.stats;
  const yesterday = new Date();
  yesterday.setDate(yesterday.getDate() - 1);
  return lastDay === dayKey() || lastDay === dayKey(yesterday) ? streak : 0;
}
function recordSentence(isCorrect) {
  const s = state.stats;
  if (s.lastDay !== dayKey()) {
    s.streak = currentStreak() + 1;
    s.lastDay = dayKey();
  }
  s.sentences += 1;
  if (isCorrect) s.correct += 1;
  save();
}

// ---------- Navigation ----------

const TAB_SCREENS = ["home", "roleplay", "progress", "profile"];
let currentScreen = "home";
let previousScreen = "home";

function go(name) {
  if (name === currentScreen) return;
  if (currentScreen === "chat") endConversation();
  previousScreen = currentScreen;
  currentScreen = name;
  $$(".screen").forEach((s) => s.classList.toggle("is-active", s.dataset.screen === name));
  $("#app").classList.toggle("in-chat", name === "chat");
  const tab = TAB_SCREENS.includes(name) ? name : "home";
  $$("#tabbar button").forEach((b) => b.classList.toggle("is-active", b.dataset.go === tab));
  if (name !== "chat") renderAll();
}

document.addEventListener("click", (e) => {
  const target = e.target.closest("[data-go]");
  if (target) go(target.dataset.go);
});

let toastTimer;
function toast(message) {
  const t = $("#toast");
  t.textContent = message;
  t.classList.add("is-visible");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.classList.remove("is-visible"), 3600);
}

// ---------- Rendering ----------

function renderAll() {
  const name = state.name || "Friend";
  const hour = new Date().getHours();
  $("#greeting").textContent = hour < 12 ? "Good morning," : hour < 18 ? "Good afternoon," : "Good evening,";
  $("#homeName").textContent = name;
  $("#avatarInitial").textContent = name[0].toUpperCase();

  const { sentences, correct, sessions } = state.stats;
  const accuracy = sentences ? `${Math.round((correct / sentences) * 100)}%` : "–";
  $("#homeStreak").textContent = $("#statStreak").textContent = currentStreak();
  $("#homeSentences").textContent = $("#statSentences").textContent = sentences;
  $("#homeAccuracy").textContent = $("#statAccuracy").textContent = accuracy;
  $("#statSessions").textContent = sessions;

  const list = $("#reviewList");
  list.replaceChildren();
  if (!state.reviews.length) {
    list.append(el("div", "empty", "No corrections yet. Start a conversation and your fixes will appear here to review."));
  }
  for (const r of state.reviews) {
    const card = el("div", "review");
    card.append(el("div", "was", r.said), el("div", "now", r.corrected));
    if (r.note) card.append(el("small", "", r.note));
    list.append(card);
  }

  $("#nameInput").value = state.name;
  $("#autoSpeak").checked = state.autoSpeak;
  $("#rateInput").value = state.rate;
  $("#rateLabel").textContent = state.rate < 0.88 ? "Slow" : state.rate > 1.05 ? "Fast" : "Normal";
  $$("#levelPicker button").forEach((b) => b.classList.toggle("is-active", b.dataset.level === state.level));
  updateMuteButton();
}

function renderPicker(container, items, onPick) {
  for (const item of items) {
    const card = el("button", "list-card");
    const text = el("span", "mode-text");
    text.append(el("strong", "", item.title), el("small", "", item.desc));
    card.append(el("span", "mode-icon teal", item.emoji), text, icon("chevron"));
    card.lastChild.classList.add("chev");
    card.addEventListener("click", () => onPick(item));
    container.append(card);
  }
}

// ---------- Profile ----------

$("#nameInput").addEventListener("input", (e) => { state.name = e.target.value.trim(); save(); });
$("#autoSpeak").addEventListener("change", (e) => { state.autoSpeak = e.target.checked; save(); updateMuteButton(); });
$("#rateInput").addEventListener("input", (e) => { state.rate = Number(e.target.value); save(); renderAll(); });
$("#rateInput").addEventListener("change", () => speak("This is how fast I will speak."));
$("#voiceSelect").addEventListener("change", (e) => { state.voice = e.target.value; save(); speak("Hello! This is my voice."); });
$("#levelPicker").addEventListener("click", (e) => {
  const level = e.target.dataset.level;
  if (level) { state.level = level; save(); renderAll(); }
});
$("#resetBtn").addEventListener("click", () => {
  if (!confirm("Reset your stats and saved corrections? This can't be undone.")) return;
  state.stats = { ...defaults.stats };
  state.reviews = [];
  save();
  renderAll();
  toast("Progress reset.");
});

$("#welcomeForm").addEventListener("submit", (e) => {
  e.preventDefault();
  state.name = $("#welcomeName").value.trim() || "Friend";
  save();
  $("#welcome").hidden = true;
  renderAll();
});

// ---------- Text to speech ----------

const synth = window.speechSynthesis;
let voices = [];

function loadVoices() {
  if (!synth) return;
  voices = synth.getVoices().filter((v) => v.lang.startsWith("en"));
  const select = $("#voiceSelect");
  select.replaceChildren(new Option("Automatic", ""));
  for (const v of voices) select.append(new Option(`${v.name} (${v.lang})`, v.name));
  select.value = voices.some((v) => v.name === state.voice) ? state.voice : "";
}
if (synth) {
  loadVoices();
  synth.addEventListener?.("voiceschanged", loadVoices);
}

function pickVoice() {
  return (
    voices.find((v) => v.name === state.voice) ||
    voices.find((v) => /Samantha|Google US English|Microsoft (Aria|Jenny)/.test(v.name)) ||
    voices.find((v) => v.lang === "en-US") ||
    voices[0]
  );
}

function speak(text, { onStart, onEnd } = {}) {
  if (!synth) { onEnd?.(); return; }
  synth.cancel();
  const utter = new SpeechSynthesisUtterance(text);
  const voice = pickVoice();
  if (voice) utter.voice = voice;
  utter.lang = voice?.lang || "en-US";
  utter.rate = state.rate;
  utter.onstart = () => onStart?.();
  utter.onend = utter.onerror = () => onEnd?.();
  synth.speak(utter);
}
function stopSpeaking() {
  synth?.cancel();
  $$(".msg.is-speaking").forEach((m) => m.classList.remove("is-speaking"));
}

function updateMuteButton() {
  const btn = $("#muteBtn");
  btn.classList.toggle("is-off", !state.autoSpeak);
  btn.replaceChildren(icon(state.autoSpeak ? "sound" : "mute"));
}
$("#muteBtn").addEventListener("click", () => {
  state.autoSpeak = !state.autoSpeak;
  save();
  updateMuteButton();
  if (!state.autoSpeak) stopSpeaking();
  toast(state.autoSpeak ? "AI voice on" : "AI voice off");
});

// ---------- Speech to text ----------

const Recognition = window.SpeechRecognition || window.webkitSpeechRecognition;
let recognition = null;
let listening = false;
let heard = "";

if (Recognition) {
  recognition = new Recognition();
  recognition.lang = "en-US";
  recognition.interimResults = true;
  recognition.continuous = false;

  recognition.onstart = () => { listening = true; heard = ""; setMicUi(); setLive("Listening…", true); };
  recognition.onresult = (e) => {
    heard = [...e.results].map((r) => r[0].transcript).join(" ").trim();
    setLive(heard, true);
  };
  recognition.onerror = (e) => {
    const messages = {
      "not-allowed": "Microphone access is blocked. Allow it in your browser's site settings.",
      "service-not-allowed": "Microphone access is blocked. Allow it in your browser's site settings.",
      "no-speech": "I didn't hear anything. Tap the mic and try again.",
      "audio-capture": "No microphone was found on this device.",
      network: "Speech recognition needs an internet connection.",
    };
    if (e.error !== "aborted") toast(messages[e.error] || "Speech recognition failed. Please try again.");
  };
  recognition.onend = () => {
    listening = false;
    setMicUi();
    const text = heard.trim();
    heard = "";
    if (text && currentScreen === "chat") sendMessage(text);
    else setLive("Tap the microphone and speak");
  };
} else {
  const pill = $("#micStatus");
  pill.classList.add("warn");
  pill.lastElementChild.textContent = "Voice input needs Chrome, Edge or Safari";
}

function startListening() {
  if (!recognition) {
    showKeyboard(true);
    toast("Voice input isn't supported in this browser — you can type instead.");
    return;
  }
  if (listening || convo.busy) return;
  stopSpeaking();
  try { recognition.start(); } catch { /* already starting */ }
}
function stopListening() {
  if (listening) recognition.stop();
}
function setMicUi() {
  const mic = $("#chatMic");
  mic.classList.toggle("is-listening", listening);
  mic.replaceChildren(icon(listening ? "stop" : "mic"));
  mic.setAttribute("aria-label", listening ? "Stop and send" : "Start speaking");
  mic.disabled = convo.busy;
}
function setLive(text, hearing = false) {
  const live = $("#liveText");
  live.textContent = text;
  live.classList.toggle("is-hearing", hearing);
}

$("#chatMic").addEventListener("click", () => (listening ? stopListening() : startListening()));

function showKeyboard(show) {
  $("#typeForm").hidden = !show;
  $("#keyboardBtn").classList.toggle("is-active", show);
  if (show) $("#typeInput").focus();
}
$("#keyboardBtn").addEventListener("click", () => showKeyboard($("#typeForm").hidden));
$("#typeForm").addEventListener("submit", (e) => {
  e.preventDefault();
  const input = $("#typeInput");
  const text = input.value.trim();
  if (!text || convo.busy) return;
  input.value = "";
  sendMessage(text);
});

// ---------- Conversation ----------

const convo = { history: [], scenario: null, busy: false, counted: false, id: 0 };

function startConversation({ title, subtitle, opener, scenario = null, autoListen = false }) {
  convo.history = [];
  convo.scenario = scenario;
  convo.busy = false;
  convo.counted = false;
  convo.id += 1;

  $("#chatTitle").textContent = title;
  $("#chatSub").textContent = subtitle;
  $("#messages").replaceChildren();
  showKeyboard(false);
  setMicUi();
  setLive("Tap the microphone and speak");
  go("chat");

  convo.history.push({ role: "assistant", content: opener });
  const bubble = addAiMessage(opener);
  if (state.autoSpeak && synth) {
    sayAloud(bubble, opener, () => autoListen && currentScreen === "chat" && startListening());
  } else if (autoListen) {
    startListening();
  }
}

function endConversation() {
  convo.id += 1; // ignore any reply still in flight
  convo.busy = false;
  if (listening) recognition.abort();
  stopSpeaking();
}

$("#chatBack").addEventListener("click", () => go(previousScreen === "chat" ? "home" : previousScreen));

$("#homeMic").addEventListener("click", () => {
  const name = state.name && state.name !== "Friend" ? `, ${state.name}` : "";
  startConversation({
    title: "Free conversation",
    subtitle: "Talk about anything",
    opener: `Hi${name}! I'm your English speaking partner. How is your day going so far?`,
    autoListen: true,
  });
});

function scrollDown() {
  const box = $("#messages");
  requestAnimationFrame(() => (box.scrollTop = box.scrollHeight));
}

function sayAloud(msgNode, text, onEnd) {
  speak(text, {
    onStart: () => msgNode.classList.add("is-speaking"),
    onEnd: () => { msgNode.classList.remove("is-speaking"); onEnd?.(); },
  });
}

function addAiMessage(text) {
  const msg = el("div", "msg ai");
  msg.append(el("div", "bubble", text));
  if (synth) {
    const replay = el("button", "replay");
    replay.append(icon("sound"), "Listen");
    replay.addEventListener("click", () => sayAloud(msg, text));
    msg.append(replay);
  }
  $("#messages").append(msg);
  scrollDown();
  return msg;
}

function addFeedback(said, result) {
  let card;
  if (result.is_correct) {
    card = el("div", "feedback good");
    card.append(icon("check"), el("span", "", result.tip || "Great sentence!"));
  } else {
    card = el("div", "feedback fix");
    const head = el("div", "fb-head");
    head.append(icon("pencil"), "Better way to say it");

    const corrected = el("div", "fb-corrected");
    corrected.append(el("span", "", result.corrected));
    if (synth) {
      const listen = el("button");
      listen.setAttribute("aria-label", "Listen to the corrected sentence");
      listen.append(icon("sound"));
      listen.addEventListener("click", () => speak(result.corrected));
      corrected.append(listen);
    }
    card.append(head, corrected);

    if (result.mistakes?.length) {
      const list = el("ul", "fb-list");
      for (const m of result.mistakes) {
        const item = el("li");
        const swap = el("div", "swap");
        swap.append(el("span", "wrong", m.wrong), " → ", el("span", "right", m.right));
        item.append(swap, el("p", "", m.explanation));
        list.append(item);
      }
      card.append(list);
    }
    if (result.tip) card.append(el("div", "fb-tip", `💡 ${result.tip}`));

    state.reviews.unshift({ said, corrected: result.corrected, note: result.mistakes?.[0]?.explanation || "" });
    state.reviews = state.reviews.slice(0, 20);
  }
  $("#messages").append(card);
  scrollDown();
}

async function sendMessage(text) {
  if (convo.busy) return;
  const id = convo.id;
  convo.busy = true;
  setMicUi();
  stopSpeaking();
  setLive("Thinking…");

  const userMsg = el("div", "msg user");
  userMsg.append(el("div", "bubble", text));
  $("#messages").append(userMsg);

  const typing = el("div", "msg ai");
  const dots = el("div", "bubble");
  const anim = el("span", "typing");
  anim.append(el("i"), el("i"), el("i"));
  dots.append(anim);
  typing.append(dots);
  $("#messages").append(typing);
  scrollDown();

  convo.history.push({ role: "user", content: text });

  try {
    const res = await fetch("/api/chat", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        messages: convo.history,
        scenario: convo.scenario,
        level: state.level,
        userName: state.name,
      }),
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) throw new Error(data.error || "Something went wrong. Please try again.");
    if (id !== convo.id) return; // the user left this conversation

    typing.remove();
    $("#demoBanner").hidden = !data.demo;
    convo.history.push({ role: "assistant", content: data.reply });

    addFeedback(text, data);
    recordSentence(data.is_correct);
    if (!convo.counted) { convo.counted = true; state.stats.sessions += 1; }
    save();

    const bubble = addAiMessage(data.reply);
    if (state.autoSpeak) sayAloud(bubble, data.reply);
  } catch (error) {
    if (id !== convo.id) return;
    typing.remove();
    userMsg.remove();
    convo.history.pop();
    toast(error instanceof TypeError ? "Can't reach the server. Is it still running?" : error.message);
  } finally {
    if (id === convo.id) {
      convo.busy = false;
      setMicUi();
      setLive("Tap the microphone and speak");
    }
  }
}

// ---------- Start ----------

renderPicker($("#topicList"), TOPICS, (t) =>
  startConversation({ title: t.title, subtitle: "Daily conversation", opener: t.opener }));
renderPicker($("#scenarioList"), SCENARIOS, (s) =>
  startConversation({
    title: s.title,
    subtitle: `You are ${s.userRole}`,
    opener: s.opener,
    scenario: { aiRole: s.aiRole, userRole: s.userRole, situation: s.situation },
  }));

renderAll();
if (!state.name) $("#welcome").hidden = false;

fetch("/api/status")
  .then((r) => r.json())
  .then((s) => { $("#demoBanner").hidden = s.ai; })
  .catch(() => {});
