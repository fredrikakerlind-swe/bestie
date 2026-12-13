import SwiftUI

struct HomeView: View {
    @Environment(ContentStore.self) private var content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Hej bästis.")
                        .font(.largeTitle.bold())
                    Text("Innan du skriver något: andas.")
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    if let tip = DailyPicker.pick(from: content.tips) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("DAGENS BÄSTISRÅD")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.accent)
                                Spacer()
                                FavoriteButton(id: tip.id)
                            }
                            Text(tip.text)
                                .font(.title2.weight(.semibold))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .card(Theme.lavender)
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Läst 23:47")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
