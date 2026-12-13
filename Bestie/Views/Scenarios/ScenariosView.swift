import SwiftUI

/// Fliken "Scenarier": situationer grupperade i kategorier.
struct ScenariosView: View {
    @Environment(ContentStore.self) private var content
    @State private var search = ""
    @State private var path: [Scenario] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(content.categories) { category in
                    let items = filtered(content.scenarios(in: category))
                    if !items.isEmpty {
                        Section {
                            ForEach(items) { scenario in
                                NavigationLink(value: scenario) {
                                    ScenarioRow(scenario: scenario)
                                }
                                .listRowBackground(scenario.isSerious ? Theme.calm : Theme.card)
                            }
                        } header: {
                            Text("\(category.icon)  \(category.name)")
                                .font(.headline)
                                .textCase(nil)
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Vad gör jag nu?")
            .searchable(text: $search, prompt: "Sök situation")
            .navigationDestination(for: Scenario.self) { scenario in
                ScenarioDetailView(scenario: scenario)
            }
            .onAppear(perform: openFromLaunchArgument)
            .overlay {
                if !search.isEmpty && content.scenarios.allSatisfy({ !matches($0) }) {
                    ContentUnavailableView.search(text: search)
                }
            }
        }
    }

    /// Startargumentet `-openScenario <id>` öppnar ett scenario direkt (används för skärmdumpar i CI).
    private func openFromLaunchArgument() {
        guard path.isEmpty,
              let id = UserDefaults.standard.string(forKey: "openScenario"),
              let scenario = content.scenario(id: id) else { return }
        path = [scenario]
    }

    private func filtered(_ scenarios: [Scenario]) -> [Scenario] {
        scenarios.filter(matches)
    }

    private func matches(_ scenario: Scenario) -> Bool {
        let q = search.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return true }
        return scenario.title.range(of: q, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }
}

struct ScenarioRow: View {
    @Environment(FavoritesStore.self) private var favorites
    let scenario: Scenario

    var body: some View {
        HStack(spacing: 10) {
            if scenario.isSerious {
                Image(systemName: "heart.text.square.fill")
                    .foregroundStyle(Theme.calmInk)
            }
            Text(scenario.title)
                .font(.body)
                .padding(.vertical, 4)
            Spacer(minLength: 0)
            if favorites.contains(scenario.id) {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
            }
        }
    }
}

#Preview {
    ScenariosView()
        .environment(ContentStore())
        .environment(FavoritesStore())
}
