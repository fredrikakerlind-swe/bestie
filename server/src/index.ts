// Liten mellanserver för "Träna chatt" i Läst 23:47.
//
// - Håller Anthropic-nyckeln, så att den aldrig ligger i appen.
// - Sparar ingenting och loggar aldrig text. Konversationen skickas vidare till Claude och svaret tillbaka.
//   Per anrop loggas bara: funktion, modell, antal tokens, cachade tokens, tidsåtgång och kostnad.
// - Bara appar med rätt APP_TOKEN släpps in.
// - Vilken modell varje funktion använder styrs av variabler i wrangler.toml (se README).

import Anthropic from "@anthropic-ai/sdk";
import { PERSONAS, judgePrompt, safetyPrompt, summaryPrompt, systemPrompt, type Persona } from "./personas";

export interface Env {
  ANTHROPIC_API_KEY: string;
  APP_TOKEN: string;
  // Modell per funktion. Saknas en variabel används DEFAULT_MODEL.
  MODEL_TRAINING_CHAT?: string;
  MODEL_TRAINING_SUMMARY?: string;
  MODEL_ASK_BESTIE?: string;
  MODEL_MEMORY_ADVICE?: string;
  MODEL_SAFETY_CHECK?: string;
}

// Modell-ID:n kontrollerade mot Anthropics modellöversikt (december 2026).
const OPUS = "claude-opus-5-5";
const HAIKU = "claude-haiku-5-5";
const DEFAULT_MODEL = OPUS;
/** Reserv när en modell utan server-side fallback (Haiku 5.5) vägrar svara. */
const BACKUP_MODEL = OPUS;

type Fn = "training_chat" | "training_summary" | "ask_bestie" | "memory_advice" | "safety_check";

function modelFor(fn: Fn, env: Env): string {
  const chosen = {
    training_chat: env.MODEL_TRAINING_CHAT,
    training_summary: env.MODEL_TRAINING_SUMMARY,
    ask_bestie: env.MODEL_ASK_BESTIE,
    memory_advice: env.MODEL_MEMORY_ADVICE,
    safety_check: env.MODEL_SAFETY_CHECK,
  }[fn];
  // Säkerhetskontrollen är en enkel ja/nej-fråga: Haiku räcker om inget annat sagts.
  return chosen?.trim() || (fn === "safety_check" ? HAIKU : DEFAULT_MODEL);
}
const MAX_MESSAGES = 40;
const MAX_CHARS = 1000;

interface ChatLine {
  role: "user" | "assistant";
  text: string;
}

interface ChatRequest {
  persona: string;
  messages: ChatLine[];
}

const TURN_SCHEMA = {
  type: "object",
  properties: {
    svar: {
      type: "array",
      items: { type: "string" },
      description: "Killens sms-bubblor, 0–3 stycken.",
    },
    coach: {
      type: "object",
      properties: {
        betyg: { type: "string", enum: ["gron", "gul", "rod"] },
        kommentar: { type: "string" },
      },
      required: ["betyg", "kommentar"],
      additionalProperties: false,
    },
    allvar: { type: "boolean" },
    slut: { type: "boolean" },
  },
  required: ["svar", "coach", "allvar", "slut"],
  additionalProperties: false,
} as const;

const SUMMARY_SCHEMA = {
  type: "object",
  properties: {
    poang: { type: "integer" },
    bra: { type: "array", items: { type: "string" } },
    trana: { type: "array", items: { type: "string" } },
    dom: { type: "string" },
  },
  required: ["poang", "bra", "trana", "dom"],
  additionalProperties: false,
} as const;

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/") {
      return json({ ok: true });
    }
    if (request.method !== "POST" || !["/chat", "/summary", "/judge"].includes(url.pathname)) {
      return json({ fel: "Finns inte." }, 404);
    }
    if (!env.APP_TOKEN || request.headers.get("x-app-token") !== env.APP_TOKEN) {
      return json({ fel: "Ej behörig." }, 401);
    }

    let body: unknown;
    try {
      body = await request.json();
    } catch {
      return json({ fel: "Ogiltig förfrågan." }, 400);
    }

    // Åldersgruppen kommer som en kod, aldrig som födelseår. Appar utan kod (äldre versioner)
    // behandlas som 15–17: det säkraste läget som fortfarande fungerar.
    const age = parseAge(request.headers.get("x-age-group"));
    if (age === "under13") {
      return json({ fel: "AI-delarna finns inte för din ålder." }, 403);
    }
    if (age === "13-14" && url.pathname !== "/judge") {
      return json({ fel: "Träna chatt finns från 15 år." }, 403);
    }
    const youth = age !== "18+";

    const client = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY });

    try {
      if (url.pathname === "/judge") {
        const judgeRequest = validateJudge(body);
        if (!judgeRequest) return json({ fel: "Ogiltig förfrågan." }, 400);
        return json(await judge(client, env, judgeRequest, youth));
      }

      const chatRequest = body as ChatRequest;
      const persona = PERSONAS[chatRequest?.persona];
      const lines = validate(chatRequest?.messages);
      if (!persona || !lines) {
        return json({ fel: "Ogiltig förfrågan." }, 400);
      }
      if (url.pathname === "/chat") {
        return json(await chatTurn(client, env, persona, lines, youth));
      }
      return json(await summary(client, env, persona, lines, youth));
    } catch (error) {
      if (error instanceof Anthropic.RateLimitError) {
        return json({ fel: "Bästisen är upptagen just nu. Testa igen om en stund." }, 429);
      }
      if (error instanceof Anthropic.APIError) {
        // Logga bara statuskoden, aldrig innehållet.
        console.error("Anthropic API-fel", error.status);
        return json({ fel: "Något gick fel. Testa igen." }, 502);
      }
      console.error("Okänt fel", error instanceof Error ? error.name : typeof error);
      return json({ fel: "Något gick fel. Testa igen." }, 500);
    }
  },
};

function validate(messages: unknown): ChatLine[] | null {
  if (!Array.isArray(messages) || messages.length === 0 || messages.length > MAX_MESSAGES) {
    return null;
  }
  const lines: ChatLine[] = [];
  for (const m of messages) {
    if (!m || (m.role !== "user" && m.role !== "assistant") || typeof m.text !== "string") {
      return null;
    }
    if (m.text.length > MAX_CHARS) return null;
    lines.push({ role: m.role, text: m.text });
  }
  return lines;
}

/** Slår ihop meddelanden i rad från samma avsändare och ser till att första och sista är hennes. */
function toApiMessages(lines: ChatLine[]): Anthropic.MessageParam[] {
  const merged: Anthropic.MessageParam[] = [];
  for (const line of lines) {
    const text = line.text.trim();
    if (!text) continue;
    const last = merged[merged.length - 1];
    if (last && last.role === line.role) {
      last.content = `${last.content as string}\n${text}`;
    } else {
      merged.push({ role: line.role, content: text });
    }
  }
  while (merged.length && merged[0].role !== "user") merged.shift();
  if (!merged.length || merged[merged.length - 1].role !== "user") {
    throw new Error("Sista meddelandet måste vara användarens.");
  }
  return merged;
}

interface AskOptions {
  fn: Fn;
  env: Env;
  system: string;
  messages: Anthropic.MessageParam[];
  schema: object;
  /** "conversation": cacha systemprompten + hela chatten hittills. "system": bara systemprompten. "none": ingen cache. */
  cache: "conversation" | "system" | "none";
}

async function ask<T>(client: Anthropic, options: AskOptions): Promise<T | null> {
  const model = modelFor(options.fn, options.env);
  const first = await askOnce<T>(client, options, model);
  if (first.refused && model !== BACKUP_MODEL && !supportsServerFallback(model)) {
    // Haiku 5.5 har ingen server-side fallback: prova en gång till med reservmodellen.
    return (await askOnce<T>(client, options, BACKUP_MODEL, true)).value;
  }
  return first.value;
}

function supportsServerFallback(model: string): boolean {
  return !model.startsWith("claude-haiku");
}

async function askOnce<T>(
  client: Anthropic,
  options: AskOptions,
  model: string,
  isRetry = false,
): Promise<{ value: T | null; refused: boolean }> {
  const started = Date.now();
  const system: Anthropic.Beta.BetaTextBlockParam[] = [
    {
      type: "text",
      text: options.system,
      ...(options.cache === "system" ? { cache_control: { type: "ephemeral" as const } } : {}),
    },
  ];

  const response = await client.beta.messages.create({
    model,
    max_tokens: 4000,
    ...(supportsServerFallback(model)
      ? { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" as const }
      : {}),
    // Automatisk cache: lägger brytpunkten på sista blocket, så att nästa tur i chatten läser allt före.
    ...(options.cache === "conversation" ? { cache_control: { type: "ephemeral" as const } } : {}),
    system,
    output_config: {
      effort: "low",
      format: { type: "json_schema", schema: options.schema as Record<string, unknown> },
    },
    messages: options.messages as Anthropic.Beta.BetaMessageParam[],
  });

  logUsage(options.fn, response, Date.now() - started, isRetry);

  if (response.stop_reason === "refusal") return { value: null, refused: true };
  if (response.stop_reason === "max_tokens") return { value: null, refused: false };
  const text = response.content
    .map((block) => (block.type === "text" ? block.text : ""))
    .join("");
  try {
    return { value: JSON.parse(text) as T, refused: false };
  } catch {
    return { value: null, refused: false };
  }
}

// MARK: - Kostnadslogg (aldrig text)

const SEK_PER_USD = 10.5;

/** USD per miljon tokens: in, ut, cache-läsning, cache-skrivning (5 min). */
const PRICES: Record<string, { input: number; output: number; cacheRead: number; cacheWrite: number }> = {
  [OPUS]: { input: 4, output: 20, cacheRead: 0.2, cacheWrite: 5 },
  [HAIKU]: { input: 0.1, output: 0.5, cacheRead: 0.01, cacheWrite: 0.125 },
};

function logUsage(fn: Fn, response: Anthropic.Beta.BetaMessage, ms: number, isRetry: boolean): void {
  const usage = response.usage;
  const input = usage.input_tokens ?? 0;
  const output = usage.output_tokens ?? 0;
  const cacheRead = usage.cache_read_input_tokens ?? 0;
  const cacheWrite = usage.cache_creation_input_tokens ?? 0;
  const price = PRICES[response.model];
  const kr = price
    ? ((input * price.input + output * price.output + cacheRead * price.cacheRead + cacheWrite * price.cacheWrite) /
        1_000_000) *
      SEK_PER_USD
    : null;
  console.log(
    JSON.stringify({
      fn,
      model: response.model,
      in: input,
      out: output,
      cache_read: cacheRead,
      cache_write: cacheWrite,
      ms,
      kr: kr === null ? null : Math.round(kr * 10000) / 10000,
      stop: response.stop_reason,
      ...(isRetry ? { reserv: true } : {}),
    }),
  );
}

interface Turn {
  svar: string[];
  coach: { betyg: "gron" | "gul" | "rod"; kommentar: string };
  allvar: boolean;
  slut: boolean;
}

async function chatTurn(client: Anthropic, env: Env, persona: Persona, lines: ChatLine[], youth: boolean): Promise<Turn> {
  let messages: Anthropic.MessageParam[];
  try {
    messages = toApiMessages(lines);
  } catch {
    return fallbackTurn();
  }
  const lastText = messages[messages.length - 1].content as string;
  const [turn, flagged] = await Promise.all([
    ask<Turn>(client, {
      fn: "training_chat",
      env,
      system: systemPrompt(persona, youth),
      messages,
      schema: TURN_SCHEMA,
      cache: "conversation",
    }),
    safetyCheck(client, env, lastText, youth),
  ]);
  if (flagged && !turn?.allvar) {
    return {
      svar: [],
      coach: { betyg: "gul", kommentar: SAFETY_COMMENT },
      allvar: true,
      slut: false,
    };
  }
  if (!turn) return fallbackTurn();
  return {
    svar: turn.svar.slice(0, 3).map((s) => s.slice(0, 500)),
    coach: { betyg: turn.coach.betyg, kommentar: turn.coach.kommentar.slice(0, 300) },
    allvar: turn.allvar,
    slut: turn.slut,
  };
}

function fallbackTurn(): Turn {
  return {
    svar: [],
    coach: { betyg: "gul", kommentar: "Bästisen tappade tråden lite. Testa att skriva på ett annat sätt." },
    allvar: false,
    slut: false,
  };
}

interface Summary {
  poang: number;
  bra: string[];
  trana: string[];
  dom: string;
}

async function summary(client: Anthropic, env: Env, persona: Persona, lines: ChatLine[], youth: boolean): Promise<Summary> {
  const transcript = lines
    .filter((l) => l.text.trim())
    .map((l) => `${l.role === "user" ? "Hon" : "Han"}: ${l.text.trim()}`)
    .join("\n");
  // Ingen cache: prompten är under minimigränsen och sammanfattningen görs en gång per chatt.
  const result = await ask<Summary>(client, {
    fn: "training_summary",
    env,
    system: summaryPrompt(youth),
    messages: [{ role: "user", content: `Killens typ: ${persona.name}\n\nChatten:\n${transcript}` }],
    schema: SUMMARY_SCHEMA,
    cache: "none",
  });
  if (!result) {
    return { poang: 5, bra: ["Du tränade. Det är redan mer än de flesta gör."], trana: [], dom: "Snyggt jobbat, bästis." };
  }
  return { ...result, poang: Math.max(0, Math.min(10, Math.round(result.poang))) };
}

// MARK: - "Ska jag skicka det?"

const JUDGE_SCHEMA = {
  type: "object",
  properties: {
    ton: { type: "string", enum: ["skicka", "justera", "skicka_inte"] },
    dom: { type: "string" },
    forslag: { anyOf: [{ type: "string" }, { type: "null" }] },
    allvar: { type: "boolean" },
  },
  required: ["ton", "dom", "forslag", "allvar"],
  additionalProperties: false,
} as const;

interface JudgeRequest {
  utkast: string;
  klockan: string;
  lage: Record<string, string | number> | null;
  monster: Record<string, number> | null;
}

const LAGE_KEYS = ["pratat", "skrev_senast", "har_han_svarat", "initiativ", "setts_irl", "anteckning", "uppdaterat_for_timmar_sedan"];
const MONSTER_KEYS = [
  "utkast_senaste_dygnet",
  "utkast_senaste_veckan",
  "utkast_mellan_01_och_05_senaste_veckan",
  "dom_skicka_inte_senaste_veckan",
  "dom_justera_senaste_veckan",
  "dom_skicka_senaste_veckan",
  "timmar_sedan_forra_utkastet",
];

/** Tar bara med kända fält, med rimliga längder och värden. */
function pick(
  source: unknown,
  keys: string[],
  allowString: boolean,
): Record<string, string | number> | null {
  if (!source || typeof source !== "object") return null;
  const out: Record<string, string | number> = {};
  for (const key of keys) {
    const value = (source as Record<string, unknown>)[key];
    if (typeof value === "number" && Number.isFinite(value) && value >= 0 && value < 100000) {
      out[key] = Math.round(value);
    } else if (allowString && typeof value === "string" && value.trim()) {
      out[key] = value.trim().slice(0, 300);
    }
  }
  return Object.keys(out).length ? out : null;
}

function describe(record: Record<string, string | number>): string {
  return Object.entries(record)
    .map(([key, value]) => `- ${key.replace(/_/g, " ")}: ${value}`)
    .join("\n");
}

interface Judgement {
  ton: "skicka" | "justera" | "skicka_inte";
  dom: string;
  forslag: string | null;
  allvar: boolean;
}

function validateJudge(body: unknown): JudgeRequest | null {
  const b = body as { utkast?: unknown; klockan?: unknown; lage?: unknown; monster?: unknown } | null;
  if (!b || typeof b.utkast !== "string") return null;
  const utkast = b.utkast.trim();
  if (!utkast || utkast.length > MAX_CHARS) return null;
  const klockan = typeof b.klockan === "string" && /^\d{2}:\d{2}$/.test(b.klockan) ? b.klockan : "okänd";
  return {
    utkast,
    klockan,
    lage: pick(b.lage, LAGE_KEYS, true),
    monster: pick(b.monster, MONSTER_KEYS, false) as Record<string, number> | null,
  };
}

function judgeMessage(request: JudgeRequest): string {
  const parts = [`Klockan: ${request.klockan}`];
  if (request.lage) parts.push(`Läget (ifyllt av henne):\n${describe(request.lage)}`);
  if (request.monster) parts.push(`Mönstret (från hennes tidigare frågor):\n${describe(request.monster)}`);
  parts.push(`Utkast:\n${request.utkast}`);
  return parts.join("\n\n");
}

async function judge(client: Anthropic, env: Env, request: JudgeRequest, youth: boolean): Promise<Judgement> {
  // Med läge eller mönster är det "bästisens minne"; annars en vanlig fråga.
  const [result, flagged] = await Promise.all([
    ask<Judgement>(client, {
      fn: request.lage || request.monster ? "memory_advice" : "ask_bestie",
      env,
      system: judgePrompt(youth),
      messages: [{ role: "user", content: judgeMessage(request) }],
      schema: JUDGE_SCHEMA,
      cache: "system",
    }),
    safetyCheck(client, env, request.utkast, youth),
  ]);
  if (flagged && !result?.allvar) {
    return { ton: "skicka_inte", dom: SAFETY_COMMENT, forslag: null, allvar: true };
  }
  if (!result) {
    return {
      ton: "justera",
      dom: "Bästisen fick hjärnsläpp. Läs det högt för dig själv: låter det som du? Då kör du.",
      forslag: null,
      allvar: false,
    };
  }
  return {
    ton: result.ton,
    dom: result.dom.slice(0, 400),
    forslag: result.forslag ? result.forslag.slice(0, 600) : null,
    allvar: result.allvar,
  };
}

// MARK: - Separat säkerhetskontroll

const SAFETY_SCHEMA = {
  type: "object",
  properties: { allvar: { type: "boolean" } },
  required: ["allvar"],
  additionalProperties: false,
} as const;

const SAFETY_COMMENT =
  "Det du skriver låter tungt, och du förtjänar att må bra och vara trygg. Prata gärna med någon du litar på, eller med någon av dem som finns här nedanför.";

/** true om säkerhetskontrollen tycker att texten tyder på något allvarligt. Fel räknas som false: huvudsvaret har egna säkerhetsregler. */
async function safetyCheck(client: Anthropic, env: Env, text: string, youth: boolean): Promise<boolean> {
  try {
    const result = await ask<{ allvar: boolean }>(client, {
      fn: "safety_check",
      env,
      system: safetyPrompt(youth),
      messages: [{ role: "user", content: text }],
      schema: SAFETY_SCHEMA,
      cache: "system", // Ca 760 tokens med schemat: över minimigränsen 512, så den cachas.
    });
    return result?.allvar === true;
  } catch {
    return false;
  }
}

// MARK: - Åldersgrupp

type AgeGroup = "under13" | "13-14" | "15-17" | "18+";
const AGE_GROUPS: AgeGroup[] = ["under13", "13-14", "15-17", "18+"];

function parseAge(header: string | null): AgeGroup {
  return AGE_GROUPS.find((group) => group === header?.trim()) ?? "15-17";
}

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}
