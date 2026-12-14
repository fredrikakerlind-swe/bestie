// Liten mellanserver för "Träna chatt" i Läst 23:47.
//
// - Håller Anthropic-nyckeln, så att den aldrig ligger i appen.
// - Sparar och loggar ingenting. Konversationen skickas vidare till Claude och svaret tillbaka.
// - Bara appar med rätt APP_TOKEN släpps in.

import Anthropic from "@anthropic-ai/sdk";
import { JUDGE_PROMPT, PERSONAS, SUMMARY_PROMPT, systemPrompt, type Persona } from "./personas";

export interface Env {
  ANTHROPIC_API_KEY: string;
  APP_TOKEN: string;
}

const MODEL = "claude-opus-5-5";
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

    const client = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY });

    try {
      if (url.pathname === "/judge") {
        const judgeRequest = validateJudge(body);
        if (!judgeRequest) return json({ fel: "Ogiltig förfrågan." }, 400);
        return json(await judge(client, judgeRequest));
      }

      const chatRequest = body as ChatRequest;
      const persona = PERSONAS[chatRequest?.persona];
      const lines = validate(chatRequest?.messages);
      if (!persona || !lines) {
        return json({ fel: "Ogiltig förfrågan." }, 400);
      }
      if (url.pathname === "/chat") {
        return json(await chatTurn(client, persona, lines));
      }
      return json(await summary(client, persona, lines));
    } catch (error) {
      if (error instanceof Anthropic.RateLimitError) {
        return json({ fel: "Bästisen är upptagen just nu. Testa igen om en stund." }, 429);
      }
      if (error instanceof Anthropic.APIError) {
        // Logga bara statuskoden, aldrig innehållet.
        console.error("Anthropic API-fel", error.status);
        return json({ fel: "Något gick fel. Testa igen." }, 502);
      }
      console.error("Okänt fel");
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

async function ask<T>(
  client: Anthropic,
  system: string,
  messages: Anthropic.MessageParam[],
  schema: object,
): Promise<T | null> {
  const response = await client.beta.messages.create({
    model: MODEL,
    max_tokens: 4000,
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    system,
    output_config: {
      effort: "low",
      format: { type: "json_schema", schema: schema as Record<string, unknown> },
    },
    messages: messages as Anthropic.Beta.BetaMessageParam[],
  });

  if (response.stop_reason === "refusal" || response.stop_reason === "max_tokens") {
    return null;
  }
  const text = response.content
    .map((block) => (block.type === "text" ? block.text : ""))
    .join("");
  try {
    return JSON.parse(text) as T;
  } catch {
    return null;
  }
}

interface Turn {
  svar: string[];
  coach: { betyg: "gron" | "gul" | "rod"; kommentar: string };
  allvar: boolean;
  slut: boolean;
}

async function chatTurn(client: Anthropic, persona: Persona, lines: ChatLine[]): Promise<Turn> {
  let messages: Anthropic.MessageParam[];
  try {
    messages = toApiMessages(lines);
  } catch {
    return fallbackTurn();
  }
  const turn = await ask<Turn>(client, systemPrompt(persona), messages, TURN_SCHEMA);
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

async function summary(client: Anthropic, persona: Persona, lines: ChatLine[]): Promise<Summary> {
  const transcript = lines
    .filter((l) => l.text.trim())
    .map((l) => `${l.role === "user" ? "Hon" : "Han"}: ${l.text.trim()}`)
    .join("\n");
  const result = await ask<Summary>(
    client,
    SUMMARY_PROMPT,
    [{ role: "user", content: `Killens typ: ${persona.name}\n\nChatten:\n${transcript}` }],
    SUMMARY_SCHEMA,
  );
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

async function judge(client: Anthropic, request: JudgeRequest): Promise<Judgement> {
  const result = await ask<Judgement>(
    client,
    JUDGE_PROMPT,
    [{ role: "user", content: judgeMessage(request) }],
    JUDGE_SCHEMA,
  );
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

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}
