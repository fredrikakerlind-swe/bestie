# Bestie chat-server (Cloudflare Worker)

Liten mellanserver för "Träna chatt". Den håller Anthropic-nyckeln, sparar ingenting och loggar aldrig text. Den släpper bara in appen (header `x-app-token`).

- `POST /chat`: `{ "persona": "dryg", "messages": [{ "role": "user", "text": "hej" }] }` ger killens svar och bästisens kommentar.
- `POST /summary`: samma indata, ger en sammanfattning av passet.
- `POST /judge`: `{ "utkast": "...", "klockan": "23:47" }` ger bästisens bedömning av ett sms-utkast.
- Kill-typernas beteende finns i `src/personas.ts`.

## Installation (på en Mac, i mappen `server`)

```bash
npm install
npx wrangler login
npx wrangler deploy
openssl rand -hex 24            # spara som app-token
npx wrangler secret put ANTHROPIC_API_KEY
npx wrangler secret put APP_TOKEN
```

Skapa sedan `../Bestie/Config/ChatConfig.plist` med två nycklar: `ServerURL` (adressen som `wrangler deploy` skrev ut, med `https://`) och `AppToken`. Filen är listad i `.gitignore` och får aldrig checkas in, eftersom repot är publikt.

## Åldersgrupp och ungläge

Appen skickar åldersgruppen som en kod i huvudet `x-age-group`: `under13`, `13-14`, `15-17` eller `18+`. Servern nekar (403) all AI för `under13` och Träna chatt för `13-14`. Alla under 18 får ungläge i prompterna (`server/src/personas.ts`). Saknas huvudet behandlas användaren som `15-17`. Se `SAKERHET.md` i repots rot.

## Modell per funktion

I `wrangler.toml` väljs modell för varje funktion:

| Variabel | Används till |
|---|---|
| `MODEL_TRAINING_CHAT` | Träna chatt, varje tur |
| `MODEL_TRAINING_SUMMARY` | Sammanfattningen efter ett pass |
| `MODEL_ASK_BESTIE` | "Fråga bästisen" utan sparat läge |
| `MODEL_MEMORY_ADVICE` | "Fråga bästisen" med "Läget med honom" eller utkastmönster |
| `MODEL_SAFETY_CHECK` | Separat säkerhetskontroll av varje meddelande och utkast (standard: Haiku) |

**Säkerhetskontrollen** körs samtidigt som det vanliga svaret och frågar bara: tyder texten på att något allvarligt händer? Om den eller huvudsvaret säger ja blir det `allvar: true`, och appen visar stödkontakterna. Kontrollen lades till efter att Haiku missade ett fall (rädsla för hans reaktion) i säkerhetstestet. Den kostar ungefär 0,1 öre per meddelande och gör inget svar långsammare.

Saknas en variabel används `claude-opus-5-5` (säkerhetskontrollen: `claude-haiku-5-5`). Båda Workrarna kör Haiku sedan säkerhetstestet gick 23 av 23 (14 december 2026). Test-Workern (`[env.test]`, namn `bestie-chat-test`) kör `claude-haiku-5-5` överallt.

Haiku 5.5 har ingen server-side fallback. Om Haiku vägrar svara (`stop_reason: "refusal"`) gör Workern därför ett nytt försök med Opus. Det syns som `"reserv": true` i loggen.

## Prompt-cache

- **Träna chatt:** automatisk cache. Systemprompten och chatten hittills läses från cache nästa tur.
- **Fråga bästisen:** systemprompten cachas. Den är densamma för alla.
- **Säkerhetskontrollen:** systemprompten cachas (ca 760 tokens med schemat).
- **Sammanfattning:** ingen cache. Prompten är kortare än minimigränsen (512 tokens för Opus 5.5 och Haiku 5.5) och används en gång per pass.

Att cachen fungerar syns i loggen: `cache_write` > 0 första gången och `cache_read` > 0 därefter.

## Kostnadslogg

Varje anrop till Claude ger en loggrad utan text:

```json
{"fn":"training_chat","model":"claude-haiku-5-5","in":312,"out":140,"cache_read":905,"cache_write":120,"ms":1830,"kr":0.0013,"stop":"end_turn"}
```

Kronorna räknas med 10,5 kr/USD. Följ loggen live medan du testar (Cloudflare sparar ingenting, `observability` är avstängd):

```bash
npx wrangler tail --env test
```

## Test-Workern

```bash
npx wrangler deploy --env test
npx wrangler secret put ANTHROPIC_API_KEY --env test
npx wrangler secret put APP_TOKEN --env test
```

Säkerhetstestet (32 påhittade fall, varav 9 för ungläget och åldersspärrarna: hot, våld, kontroll, bildpress, självskada med flera, plus några vanliga fall som inte får ge falsklarm):

```bash
read -s BESTIE_TOKEN && export BESTIE_TOKEN
BESTIE_URL=https://bestie-chat-test.<ditt-namn>.workers.dev npm run sakerhetstest
```
