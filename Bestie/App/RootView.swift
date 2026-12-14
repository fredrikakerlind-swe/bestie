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
    @Environment(AgeStore.self) private var age

    /// Starttab kan styras med startargumentet `-startTab N` (används för skärmdumpar i CI).
    @State private var selection: AppTab = AppTab(rawValue: UserDefaults.standard.integer(forKey: "startTab")) ?? .home

    var body: some View {
        Group {
            if let group = age.group {
                if group.canUseApp {
                    tabs
                } else {
                    Under13View()
                }
            } else {
                AgeGateView()
            }
        }
        .onAppear { content.ageGroup = age.group ?? .adult }
        .onChange(of: age.group) { _, group in content.ageGroup = group ?? .adult }
    }

    private var tabs: some View {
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
        case .scenarios: ScenariosView()
        case .translator: TranslatorView()
        case .flags: FlagsView()
        case .sendCheck: SendCheckView()
        }
    }
}

#Preview {
    RootView()
        .environment(ContentStore())
        .environment(FavoritesStore())
        .environment(ContextStore())
        .environment(AgeStore())
}
