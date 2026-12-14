# Innehållet i Läst 23:47

All text i appen ligger i de här fem filerna. Du kan ändra och lägga till innehåll utan att röra någon kod.

| Fil | Vad den innehåller | Var det syns |
|---|---|---|
| `scenarios.json` | Kategorier och scenarier | Fliken **Scenarier** |
| `translations.json` | Fraser och översättningar | Fliken **Översättaren** |
| `flags.json` | Korten i flaggspelet | Fliken **Flaggor** |
| `tips.json` | Korta bästisråd | **Dagens bästisråd** på Hem |
| `judge.json` | Svaren i "Ska jag skicka det?" | Fliken **Ska jag skicka?** |
| `personas.json` | Kill-typerna i "Träna chatt" | **Träna chatt** på Hem |

## Så här funkar JSON (det viktigaste)

- Text står alltid inom raka citattecken: `"så här"`.
- Mellan poster i en lista står det ett **kommatecken**. Efter den **sista** posten står det **inget** kommatecken.
- `[ ]` är en lista och `{ }` är en post.
- Vill du ha ett citattecken inuti en text skriver du `\"`, till exempel `"Han sa \"vi får se\""`. Du kan också använda enkla citattecken: `'vi får se'`.
- Vill du kolla att filen är giltig kan du klistra in den på en sida som jsonlint.com.

Om något blir fel visar appen en orange ruta överst som berättar vilken fil och vilken post det gäller.

## Om id

Varje post har ett `id`, till exempel `"scen-inte-hort-av-sig"`.

- Id:t måste vara **unikt i hela appen**.
- **Ändra aldrig id på en post som redan finns.** Favoriterna sparas med hjälp av id:t, så om det ändras försvinner posten ur folks favoriter. Texten kan du däremot ändra fritt.
- Använd små bokstäver, siffror och bindestreck, och skriv a/o i stället för å/ä/ö.
- Börja med rätt prefix: `scen-`, `ov-`, `flagga-` eller `tips-`. (Undantag: killarna i `personas.json`, se nedan.)

---

## scenarios.json

```json
{
  "kategorier": [
    { "id": "tystnad", "namn": "Tystnad & svar", "ikon": "🦗" }
  ],
  "scenarier": [
    {
      "id": "scen-inte-hort-av-sig",
      "kategori": "tystnad",
      "titel": "Han har inte hört av sig på 3 dagar",
      "betyder": "Rolig men rimlig tolkning.",
      "gor_sa_har": ["Råd 1", "Råd 2"],
      "gor_inte_sa_har": ["Det man frestas att göra"],
      "dom": "Bästisens punchline.",
      "allvar": null
    }
  ]
}
```

| Fält | Betyder |
|---|---|
| `kategori` | Id:t på en kategori i listan `kategorier`. Kategorin måste finnas. |
| `titel` | Situationen. |
| `betyder` | "Vad det troligen betyder". |
| `gor_sa_har` | 1 till 3 råd. |
| `gor_inte_sa_har` | Minst ett "gör inte". |
| `dom` | "Bästisens dom", en kort punchline. |
| `allvar` | `null` för vanliga scenarier. Se nedan för allvarliga ämnen. |

**Allvarliga ämnen** (kontroll, tjat, press, svartsjuka, hot) får ingen skämtton. Fyll då i `allvar`:

```json
"allvar": {
  "text": "Ett kort, rakt och lugnt råd.",
  "lank": "https://www.umo.se/"
}
```

Om du utelämnar `lank` används umo.se automatiskt. Skriv även de andra fälten i scenariot sakligt, utan skämt.

Två valfria fält finns för scenarier:

| Fält | Betydelse |
|---|---|
| `malgrupp` | Se "Målgrupp" nedan. |
| `needs_expert_review` | `true` för texter som en expert (till exempel UMO, BRIS eller en kurator) ska läsa innan de släpps. De syns i Xcode och TestFlight med en märkning, men inte i App Store-versionen. Ta bort fältet, eller sätt det till `false`, när texten är granskad. |

## translations.json

```json
{
  "oversattningar": [
    {
      "id": "ov-vi-far-se",
      "fras": "Vi får se",
      "betyder": "Nej, men jag orkar inte säga nej.",
      "typ": "klassiker"
    }
  ]
}
```

`typ` är antingen `"klassiker"` (en rolig, avslöjande översättning) eller `"gron"` (något som faktiskt betyder något bra). De gröna visas under rubriken **Gröna översättningar**.

## flags.json

```json
{
  "kort": [
    {
      "id": "flagga-planerar-dejt",
      "beteende": "Han föreslår en dag, tid och plats för en dejt",
      "flagga": "gron",
      "forklaring": "Förklaringen som visas efter svepet."
    }
  ]
}
```

`flagga` är antingen `"rod"` eller `"gron"`. Lägg till `"allvar": true` på kort som handlar om kontroll, press eller hot. Förklaringen visas då i lugn ton, tillsammans med en länk till UMO.

## tips.json

```json
{
  "rad": [
    { "id": "tips-001", "text": "Ett kort, roligt råd." }
  ]
}
```

Appen visar ett nytt råd varje dag och går igenom listan i tur och ordning.

## judge.json

```json
{
  "regler": {
    "anklagande": ["Nej."],
    "sent": ["Ingenting bra har skickats efter kl 01. Sov på saken."],
    "for_langt": ["Det här är en novell. Korta ner."],
    "for_mycket_tecken": ["Lugn."]
  },
  "uppmuntrande": ["Kort, tydligt, självsäkert. Skicka."]
}
```

Varje lista kan innehålla flera svar, och appen slumpar mellan dem. Själva reglerna (när varje lista används) finns i koden:

| Lista | När den används |
|---|---|
| `anklagande` | Utkastet innehåller t.ex. "varför svarar du inte". |
| `sent` | Klockan är mellan 01:00 och 04:59. |
| `for_langt` | Utkastet är längre än 300 tecken. |
| `for_mycket_tecken` | Fler än 3 `?` eller `!` i rad. |
| `uppmuntrande` | Inget av ovanstående. |

Om flera regler gäller samtidigt används den som står högst upp i tabellen.

## personas.json

```json
{
  "killar": [
    {
      "id": "dryg",
      "namn": "Den dryge",
      "emoji": "😒",
      "beskrivning": "Visas på kortet där man väljer kille.",
      "oppning": "Visas överst i chatten."
    }
  ]
}
```

Här styr du bara hur killen **presenteras** i appen. Hur han **beter sig** i chatten beskrivs på servern, i `server/src/personas.ts`, med samma `id`.

- Vill du lägga till en ny kille måste du lägga in honom på båda ställena och sedan köra `npx wrangler deploy` i mappen `server`.
- Vill du bara ändra hur en kille beter sig räcker det att ändra i `personas.ts` och köra `npx wrangler deploy`. Då behöver du inte bygga om appen.

## Målgrupp (`malgrupp`)

Scenarier, översättningar, flaggkort och råd kan ha fältet `malgrupp`:

| Värde | Visas för |
|---|---|
| (utelämnat) | Alla |
| `"vuxna"` | Bara 18 år och äldre. Använd för alkohol, "kom hem till mig sent" och liknande. |
| `"unga"` | Bara under 18. Använd för till exempel vuxna som söker kontakt med unga. |

```json
{ "id": "tips-010", "text": "Drick vatten. ...", "malgrupp": "vuxna" }
```

Fundera vid varje ny text: passar det här en 15-åring? Om inte, sätt `"malgrupp": "vuxna"`.

## feelingbad.json

Innehållet i "Jag mår skit". Ingen humor här.

| Fält | Betydelse |
|---|---|
| `rubrik` | Rubriken. |
| `intro` | Första, lugna stycket. |
| `gor_nu` | Konkreta saker att göra just nu. |
| `kom_ihag` | Korta påminnelser. |
| `akut` | Texten ovanför stödkontakterna. |

Stödkontakterna (telefonnummer och webbadresser) ligger inte i JSON, utan i `Bestie/Services/SupportContacts.swift`, så att de bara finns på ett ställe.
