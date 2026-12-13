import SwiftUI

/// Stjärna som markerar en post som favorit.
struct FavoriteButton: View {
    @Environment(FavoritesStore.self) private var favorites
    let id: String

    var body: some View {
        let isFavorite = favorites.contains(id)
        Button {
            favorites.toggle(id)
        } label: {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .font(.title3)
                .foregroundStyle(isFavorite ? Color.yellow : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isFavorite)
        .accessibilityLabel(isFavorite ? "Ta bort från favoriter" : "Lägg till i favoriter")
    }
}
