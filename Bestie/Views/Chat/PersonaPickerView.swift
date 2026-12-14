import SwiftUI

/// Välj vilken typ av kille du vill träna på.
struct PersonaPickerView: View {
    @Environment(ContentStore.self) private var content
    @Environment(AgeStore.self) private var age: AgeStore?
    @AppStorage("chatConsent") private var hasConsented = false
    @State private var showConsent = false
    @State private var selected: ChatPersona?

    private let config = ChatConfig.load()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Öva på att stå på dig mot en påhittad kille. Bästisen kommenterar dina svar under tiden.")
                    .foregroundStyle(.secondary)

                AIDisclosureLabel(text: "Killarna och bästisen här är en AI, inte riktiga personer")

                if age?.group?.allowsTrainingChat == false {
                    Text("Träna chatt finns från 15 år.")
                        .card(Theme.peach)
                } else if config == nil {
                    notConfigured
                } else {
                    ForEach(content.personas) { persona in
                        Button {
                            if hasConsented {
                                selected = persona
                            } else {
                                showConsent = true
                            }
                        } label: {
                            PersonaCard(persona: persona)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Label("Killarna är påhittade. Skriv inga riktiga namn eller personuppgifter.", systemImage: "theatermasks")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle("Träna chatt")
        .navigationDestination(item: $selected) { persona in
            if let config {
                ChatView(session: ChatSession(persona: persona, service: ChatService(config: config, ageGroup: age?.group)))
            }
        }
        .sheet(isPresented: $showConsent) {
            ChatConsentView {
                hasConsented = true
                showConsent = false
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var notConfigured: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Chatten är inte inställd än", systemImage: "wrench.and.screwdriver")
                .font(.headline)
            Text("Filen Config/ChatConfig.plist saknas eller är inte ifylld. Se steg 8 i guiden i server/README.md och bygg om appen.")
                .font(.subheadline)
        }
        .card(Theme.peach)
    }
}

struct PersonaCard: View {
    let persona: ChatPersona

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Text(persona.emoji)
                .font(.system(size: 40))
            VStack(alignment: .leading, spacing: 4) {
                Text(persona.name)
                    .font(.headline)
                Text(persona.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .card(persona.id == "schysst" ? Theme.mint : Theme.card)
    }
}

/// Visas första gången: förklarar att det man skriver skickas till en AI-tjänst.
struct ChatConsentView: View {
    let accept: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Innan du börjar")
                    .font(.title.bold())
                Label {
                    Text("Killen du chattar med är en AI, inte en riktig person. Det du skriver skickas till en AI (Claude från Anthropic) som spelar killen och bästisen.")
                } icon: {
                    Image(systemName: "network")
                }
                Label {
                    Text("Chatten sparas inte i appen, och servern sparar ingenting. När du stänger chatten är den borta.")
                } icon: {
                    Image(systemName: "lock")
                }
                Label {
                    Text("Skriv inga riktiga namn, adresser eller andra personuppgifter. Killen är påhittad, håll det så.")
                } icon: {
                    Image(systemName: "person.crop.circle.badge.xmark")
                }
                Label {
                    Text("Det är träning, inte terapi. Händer något på riktigt som inte känns okej: prata med någon du litar på, eller gå till umo.se.")
                } icon: {
                    Image(systemName: "heart.text.square")
                }
                Button(action: accept) {
                    Text("Jag fattar, kör!")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .padding(.top, 8)
            }
            .padding(24)
        }
    }
}
