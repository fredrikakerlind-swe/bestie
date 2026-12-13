import SwiftUI

enum AppTab: Int, CaseIterable, Hashable {
    case home, scenarios, translator, flags, sendCheck

    var title: String {
        switch self {
        case .home: "Hem"
        case .scenarios: "Scenarier"
        case .translator: "Översättaren"
        case .flags: "Flaggor"
        case .sendCheck: "Ska jag skicka?"
        }
    }

    var icon: String {
        switch self {
        case .home: "heart.fill"
        case .scenarios: "questionmark.bubble.fill"
        case .translator: "character.book.closed.fill"
        case .flags: "flag.2.crossed.fill"
        case .sendCheck: "paperplane.fill"
        }
    }
}

struct RootView: View {
    @Environment(ContentStore.self) private var content

    /// Starttab kan styras med startargumentet `-startTab N` (används för skärmdumpar i CI).
    @State private var selection: AppTab = AppTab(rawValue: UserDefaults.standard.integer(forKey: "startTab")) ?? .home

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                tabContent(tab)
                    .tabItem { Label(tab.title, systemImage: tab.icon) }
                    .tag(tab)
            }
        }
        .safeAreaInset(edge: .top) {
            if !content.problems.isEmpty {
                ContentProblemsBanner(problems: content.problems)
                    .padding(.horizontal)
            }
        }
    }

    @ViewBuilder
    private func tabContent(_ tab: AppTab) -> some View {
        switch tab {
        case .home: HomeView()
        case .scenarios: ComingSoonView(title: tab.title, icon: tab.icon)
        case .translator: ComingSoonView(title: tab.title, icon: tab.icon)
        case .flags: ComingSoonView(title: tab.title, icon: tab.icon)
        case .sendCheck: ComingSoonView(title: tab.title, icon: tab.icon)
        }
    }
}

#Preview {
    RootView()
        .environment(ContentStore())
        .environment(FavoritesStore())
}
