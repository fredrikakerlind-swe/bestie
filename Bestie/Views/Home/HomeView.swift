import SwiftUI

struct HomeView: View {
    @Environment(ContentStore.self) private var content
    @Environment(FavoritesStore.self) private var favorites
    @Environment(AgeStore.self) private var age: AgeStore?
    @State private var showSettings = false

    private var favoriteScenarios: [Scenario] { content.scenarios.filter { favorites.contains($0.id) } }
    private var favoriteTranslations: [Translation] { content.translations.filter { favorites.contains($0.id) } }
    private var favoriteTips: [Tip] { content.tips.filter { favorites.contains($0.id) } }

    private var hasFavorites: Bool {
        !favoriteScenarios.isEmpty || !favoriteTranslations.isEmpty || !favoriteTips.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(greeting)
                            .font(.largeTitle.bold())
                        Text("Innan du skriver något: andas.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    if let tip = DailyPicker.pick(from: content.tips) {
                        DailyTipCard(tip: tip)
                    }

                    if age?.group?.allowsTrainingChat ?? true {
                        NavigationLink {
                            PersonaPickerView()
                        } label: {
                            TrainChatCard()
                        }
                        .buttonStyle(.plain)
                    }

                    NavigationLink {
                        FeelingBadView()
                    } label: {
                        FeelingBadCard()
                    }
                    .buttonStyle(.plain)

                    favoritesSection
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Läst 23:47")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Inställningar")
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .navigationDestination(for: Scenario.self) { ScenarioDetailView(scenario: $0) }
        }
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<10: "God morgon, bästis."
        case 10..<18: "Hej bästis."
        case 18..<23: "God kväll, bästis."
        default: "Bästis. Det är sent."
        }
    }

    @ViewBuilder
    private var favoritesSection: some View {
        Text("Mina favoriter")
            .font(.title2.bold())
            .padding(.top, 8)

        if !hasFavorites {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "star")
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                Text("Tryck på stjärnan vid ett scenario, en översättning eller ett råd så hamnar det här.")
                    .foregroundStyle(.secondary)
            }
            .card()
        }

        ForEach(favoriteScenarios) { scenario in
            NavigationLink(value: scenario) {
                HStack {
                    Image(systemName: scenario.isSerious ? "heart.text.square.fill" : "questionmark.bubble.fill")
                        .foregroundStyle(scenario.isSerious ? Theme.calmInk : Theme.accent)
                    Text(scenario.title)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .card(scenario.isSerious ? Theme.calm : Theme.card)
            }
            .buttonStyle(.plain)
        }

        ForEach(favoriteTranslations) { translation in
            TranslationCard(translation: translation)
        }

        ForEach(favoriteTips) { tip in
            HStack(alignment: .top) {
                Text(tip.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                FavoriteButton(id: tip.id)
            }
            .card(Theme.lavender)
        }
    }
}

struct TrainChatCard: View {
    var body: some View {
        HStack(spacing: 14) {
            Text("💬")
                .font(.system(size: 40))
            VStack(alignment: .leading, spacing: 4) {
                Text("Träna chatt")
                    .font(.title3.weight(.bold))
                Text("Öva på att stå på dig mot en dryg kille. Bästisen hejar på.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .card(Theme.peach)
    }
}

struct DailyTipCard: View {
    let tip: Tip

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("DAGENS BÄSTISRÅD", systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
                Spacer()
                FavoriteButton(id: tip.id)
            }
            Text(tip.text)
                .font(.title2.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Text("Nytt råd imorgon.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
                ShareLink(item: "\(tip.text)\n\n– Läst 23:47") {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
        .card(Theme.lavender)
    }
}

#Preview {
    HomeView()
        .environment(ContentStore())
        .environment(FavoritesStore())
        .environment(AgeStore())
        .environment(ContextStore())
}
