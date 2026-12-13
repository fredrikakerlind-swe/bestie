import SwiftUI

@main
struct BestieApp: App {
    @State private var content = ContentStore()
    @State private var favorites = FavoritesStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(content)
                .environment(favorites)
                .fontDesign(.rounded)
                .tint(Theme.accent)
        }
    }
}
