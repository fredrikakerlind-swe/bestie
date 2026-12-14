import SwiftUI

/// Om appen: åldersgrupp, hur AI används, stödkontakter och "Återställ appen".
struct SettingsView: View {
    @Environment(AgeStore.self) private var age
    @Environment(FavoritesStore.self) private var favorites
    @Environment(ContextStore.self) private var memory
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Åldersgrupp", value: age.group?.label ?? "Inte vald")
                } footer: {
                    Text("Appen sparar bara åldersgruppen på telefonen, aldrig ditt födelseår. Gruppen skickas som en kod (till exempel \"15-17\") när du använder AI-delarna, så att svaren passar din ålder.")
                }

                Section("AI i appen") {
                    Text("\"Träna chatt\" och \"Fråga bästisen på riktigt\" använder en AI (Claude från Anthropic). Killarna och bästisen där är inte riktiga personer.")
                    Text("Det du skriver skickas till AI:n när du trycker på skicka, och sparas varken i appen eller på servern.")
                    Text("Allt annat i appen fungerar utan internet.")
                }
                .font(.subheadline)

                Section("Rapportera") {
                    Text("Var ett AI-svar olämpligt? Håll inne på svaret i chatten, eller tryck på \"Rapportera\" under bästisens svar. Då öppnas ett mejl med bara AI-svaret, som du själv väljer att skicka.")
                        .font(.subheadline)
                }

                Section("Stöd") {
                    SupportContactsView(topics: [.emergency, .suicide, .violence, .youth, .health])
                        .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                }

                Section {
                    Button("Återställ appen", role: .destructive) {
                        confirmReset = true
                    }
                } footer: {
                    Text("Raderar åldersgrupp, favoriter, \"Läget med honom\" och allt annat appen sparat. Du får välja ålder igen.")
                }
            }
            .navigationTitle("Om appen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Klar") { dismiss() }
                }
            }
            .confirmationDialog("Återställa appen?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Radera allt och börja om", role: .destructive) {
                    AppReset.resetAll(age: age, favorites: favorites, memory: memory)
                    dismiss()
                }
            } message: {
                Text("Det går inte att ångra.")
            }
        }
    }
}

enum AppReset {
    /// Raderar allt appen sparat lokalt. Används från inställningarna och från skärmen för under 13.
    static func resetAll(age: AgeStore, favorites: FavoritesStore, memory: ContextStore) {
        memory.forgetAll()
        favorites.removeAll()
        if let domain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }
        age.reset()
    }
}
