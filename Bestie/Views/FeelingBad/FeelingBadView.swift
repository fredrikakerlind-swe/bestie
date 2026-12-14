import SwiftUI

/// "Jag mår skit": lugn, varm och helt utan skämt. Fast innehåll som fungerar utan internet.
struct FeelingBadView: View {
    @Environment(ContentStore.self) private var content

    private var text: FeelingBadContent { content.feelingBad }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(text.intro)
                    .font(.title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)

                section("Gör det här nu", icon: "hand.raised", items: text.doNow, color: Theme.mint)
                section("Kom ihåg", icon: "heart", items: text.remember, color: Theme.lavender)

                VStack(alignment: .leading, spacing: 12) {
                    Label("Om det är riktigt tungt", systemImage: "heart.text.square")
                        .font(.headline)
                        .foregroundStyle(Theme.calmInk)
                    Text(text.urgent)
                        .fixedSize(horizontal: false, vertical: true)
                    SupportContactsView(topics: [.emergency, .suicide, .youth, .health])
                }
                .card(Theme.calm)

                Label("Inget av det du gör här sparas eller skickas någonstans.", systemImage: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(text.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, icon: String, items: [String], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•")
                    Text(item)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(color)
    }
}

/// Kortet på startsidan.
struct FeelingBadCard: View {
    var body: some View {
        HStack(spacing: 14) {
            Text("🫂")
                .font(.system(size: 40))
            VStack(alignment: .leading, spacing: 4) {
                Text("Jag mår skit")
                    .font(.title3.weight(.bold))
                Text("När det känns tungt. Inga skämt, bara det som hjälper.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .card(Theme.calm)
    }
}

/// Erbjuds i "Ska jag skicka?" när utkastmönstret ser tungt ut.
struct FeelingBadOffer: View {
    var body: some View {
        NavigationLink {
            FeelingBadView()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text("Hur mår du egentligen?")
                    .font(.headline)
                Text("Du har skrivit många utkast på sistone, en del mitt i natten. Det är helt okej, men det kan vara värt att ta hand om dig själv en stund i stället för honom.")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                Label("Till \"Jag mår skit\"", systemImage: "arrow.right.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.calmInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card(Theme.calm)
        }
        .buttonStyle(.plain)
    }
}
