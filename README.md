# Läst 23:47 (Bestie)

En humoristisk "bästis i fickan" för unga som dejtar. SwiftUI, iOS 17+, helt offline och utan externa beroenden.

- Kräver **Xcode 16 eller senare**. Öppna `Bestie.xcodeproj`.
- Allt innehåll ligger i `Bestie/Content/`. Se [Bestie/Content/README.md](Bestie/Content/README.md) för hur man redigerar det.
- Appen samlar inte in någon data. Det enda som sparas är favoriter, och de ligger lokalt på telefonen.
- **Undantag: Träna chatt och "Fråga bästisen på riktigt"** (i Ska jag skicka?). Där skickas det man skriver, via en egen liten server (`server/`), till Claude (Anthropic), som spelar killen och bästisen. Varken appen eller servern sparar konversationen. Användaren får en förklaring första gången.
- **Bästisens minne ("Läget med honom")** sparas bara på telefonen: det hon fyller i själv, plus tid och dom för tidigare utkast (aldrig texterna). Utkastloggen rensas efter 14 dagar och "Glöm allt om honom" nollställer allt. Det skickas bara med när hon trycker "Fråga bästisen på riktigt".
- **Ålder:** vid första start väljer man födelseår (eller använder Apples åldersintyg på iOS 26+). Bara åldersgruppen sparas, och den skickas som en kod till servern. Se [SAKERHET.md](SAKERHET.md).
- Träna chatt kräver filen `Bestie/Config/ChatConfig.plist` med serveradress och app-token. Filen checkas aldrig in, se `server/README.md`.

## Struktur

```
Bestie/
  App/        BestieApp, RootView (TabView)
  Models/     Scenario, Translation, FlagCard, Tip, JudgeTexts, AgeGroup, FeelingBad
  Content/    JSON-filer + README
  Services/   ContentLoader, ContentStore, ContentValidator, MessageJudge, FavoritesStore, DailyPicker,
              AgeStore, SupportContacts, ChatService, ContextStore
  Theme/      Färger och kortstil
  Views/      En mapp per flik + Shared
BestieTests/  Enhetstester
```

## CI

Skärmdumpar och tester förbi åldersfrågan: starta med argumentet `-aldersgrupp 18+` (eller `15-17`).

`.github/workflows/ios.yml` bygger appen, kör testerna i en iPhone-simulator och tar skärmdumpar av varje flik i ljust och mörkt läge. Resultatet pushas till branchen `ci-results`.
