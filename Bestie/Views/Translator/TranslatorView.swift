import SwiftUI

/// Fliken "Översättaren": "När han säger ... menar han ...".
struct TranslatorView: View {
    @Environment(ContentStore.self) private var content
    @State private var search = ""

    private var classics: [Translation] {
        content.translations.filter { $0.kind == .classic && $0.matches(search) }
    }

    private var greens: [Translation] {
        content.translations.filter { $0.kind == .green && $0.matches(search) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    if !classics.isEmpty {
                        sectionHeader("När han säger…", subtitle: "…menar han egentligen:")
                        ForEach(classics) { translation in
                            TranslationCard(translation: translation)
                        }
                    }
                    if !greens.isEmpty {
                        sectionHeader("Gröna översättningar 💚", subtitle: "Saker som faktiskt betyder något bra.")
                            .padding(.top, classics.isEmpty ? 0 : 16)
                        ForEach(greens) { translation in
                            TranslationCard(translation: translation)
                        }
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Översättaren")
            .searchable(text: $search, prompt: "Vad sa han?")
            .overlay {
                if classics.isEmpty && greens.isEmpty {
                    ContentUnavailableView(
                        "Ingen översättning",
                        systemImage: "character.book.closed",
                        description: Text("Den frasen har vi inte översatt än. Men om du måste googla vad han menar är svaret oftast \"nej\".")
                    )
                }
            }
        }
    }

    private func sectionHeader(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.title2.bold())
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

struct TranslationCard: View {
    let translation: Translation

    private var isGreen: Bool { translation.kind == .green }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text("”\(translation.phrase)”")
                    .font(.title3.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                FavoriteButton(id: translation.id)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "arrow.turn.down.right")
                    .foregroundStyle(isGreen ? Theme.greenFlag : Theme.accent)
                Text(translation.meaning)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                ShareLink(item: translation.shareText) {
                    Label("Dela", systemImage: "square.and.arrow.up")
                        .font(.footnote.weight(.semibold))
                }
            }
        }
        .card(isGreen ? Theme.mint : Theme.card)
    }
}

#Preview {
    TranslatorView()
        .environment(ContentStore())
        .environment(FavoritesStore())
}
