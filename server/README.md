# Bestie chat-server (Cloudflare Worker)

Liten mellanserver för "Träna chatt". Den håller Anthropic-nyckeln, sparar och loggar ingenting och släpper bara in appen (header `x-app-token`).

- `POST /chat`: `{ "persona": "dryg", "messages": [{ "role": "user", "text": "hej" }] }` ger killens svar och bästisens kommentar.
- `POST /summary`: samma indata, ger en sammanfattning av passet.
- Kill-typernas beteende finns i `src/personas.ts`.

Installation: se guiden i appens README eller i chatten där servern skapades.
