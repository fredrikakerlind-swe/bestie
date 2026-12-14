# Bestie chat-server (Cloudflare Worker)

Liten mellanserver för "Träna chatt". Den håller Anthropic-nyckeln, sparar och loggar ingenting och släpper bara in appen (header `x-app-token`).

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
