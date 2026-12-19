// Offline demo coach.
// Used only when no Claude credentials are configured, so the app can still be
// shown end to end. It knows a handful of common learner mistakes and nothing more.

const RULES = [
  [/\b(he|she|it) (don'?t)\b/i, (m, s) => `${s} doesn't`, 'With "he", "she" or "it", use "doesn\'t", not "don\'t".'],
  [/\b(he|she|it) (go|want|like|need|have|work|live|play|eat)\b/i,
    (m, s, v) => `${s} ${v === "have" ? "has" : v === "go" ? "goes" : v + "s"}`,
    'With "he", "she" or "it", the verb takes an "s" in the present tense.'],
  [/\bi (is|are)\b/i, () => "I am", 'With "I", always use "am".'],
  [/\b(you|we|they) (is|was)\b/i, (m, s, v) => `${s} ${v === "is" ? "are" : "were"}`, 'With "you", "we" and "they", use "are" or "were".'],
  [/\bi am agree\b/i, () => "I agree", '"Agree" is a verb on its own, so you don\'t need "am".'],
  [/\b(yesterday|last (?:night|week|year|month)) i go\b/i, (m, t) => `${t} I went`, 'For something that already happened, use the past form "went".'],
  [/\bi go (.*?)(yesterday|last (?:night|week|year|month))\b/i, (m, mid, t) => `I went ${mid}${t}`, 'For something that already happened, use the past form "went".'],
  [/\bdid(n't)? (\w+?)ed\b/i, (m, n, v) => `did${n ?? ""} ${v}`, 'After "did" or "didn\'t", use the basic form of the verb.'],
  [/\bmore (better|easier|bigger|faster|cheaper)\b/i, (m, w) => w, `Words like "better" already mean "more", so you don't need both.`],
  [/\bmany (money|water|time|information|homework)\b/i, (m, n) => `much ${n}`, 'Use "much" for things you cannot count.'],
  [/\bmuch (people|friends|books|cars|things)\b/i, (m, n) => `many ${n}`, 'Use "many" for things you can count.'],
  [/\ban? (informations|advices|furnitures|homeworks)\b/i, (m, n) => `some ${n.slice(0, -1)}`, "This word has no plural form in English."],
  [/\b(informations|advices|furnitures|homeworks)\b/i, (m, n) => n.slice(0, -1), "This word has no plural form in English."],
  [/\bpeoples\b/i, () => "people", '"People" is already plural.'],
  [/\bi have (\d+) years?\b/i, (m, n) => `I am ${n} years old`, 'In English we say how old we "are", not how many years we "have".'],
  [/\b(discuss) about\b/i, (m, v) => v, 'You "discuss something" — no "about" is needed.'],
  [/\b(married|marry) with\b/i, (m, v) => `${v} to`, 'In English you are "married to" someone.'],
  [/\b(listen|listening) (music|songs|him|her|me)\b/i, (m, v, o) => `${v} to ${o}`, 'After "listen", add "to".'],
  [/\b(?:i'm|i am) (?:work|live|study) (?:here|there|in \w+) since\b/i, (m) => m.replace(/(?:i'm|i am) (\w+)/i, "I have been $1ing"), 'For something that started in the past and continues, use "have been …ing".'],
];

const FOLLOW_UPS = [
  "That's interesting. Can you tell me a little more about that?",
  "I see. How did that make you feel?",
  "Nice. What do you usually do after that?",
  "Good to know. Why do you think that is?",
  "Thanks for sharing. What would you like to do next time?",
];

function tidy(text) {
  let s = text.trim().replace(/\s+/g, " ").replace(/\bi\b/g, "I");
  s = s.charAt(0).toUpperCase() + s.slice(1);
  return /[.!?]$/.test(s) ? s : s + ".";
}

export function demoReply({ messages, scenario }) {
  const said = messages.at(-1).content;
  let corrected = said;
  const mistakes = [];

  for (const [pattern, fix, explanation] of RULES) {
    const match = corrected.match(pattern);
    if (!match) continue;
    const right = fix(...match);
    mistakes.push({ wrong: match[0], right, explanation });
    corrected = corrected.replace(pattern, right);
    if (mistakes.length === 3) break;
  }

  const turn = messages.filter((m) => m.role === "user").length;
  const reply = scenario
    ? `Okay, I understand. ${FOLLOW_UPS[turn % FOLLOW_UPS.length]}`
    : FOLLOW_UPS[turn % FOLLOW_UPS.length];

  return {
    reply,
    is_correct: mistakes.length === 0,
    corrected: tidy(corrected),
    mistakes,
    tip: mistakes.length
      ? "Say the corrected sentence out loud once — it helps it stick."
      : "Demo mode found nothing to fix. Connect Claude for a full grammar review.",
  };
}
