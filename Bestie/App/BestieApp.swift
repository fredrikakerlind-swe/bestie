import SwiftUI

@main
struct BestieApp: App {
    @State private var content = ContentStore()
    @State private var favorites = FavoritesStore()
    @State private var memory = ContextStore()
    @State private var age = AgeStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(content)
                .environment(favorites)
                .environment(memory)
                .environment(age)
                .fontDesign(.rounded)
                .tint(Theme.accent)
        }
    }
}
