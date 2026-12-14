import SwiftUI

struct ScenarioDetailView: View {
    let scenario: Scenario

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(scenario.title)
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)

                if scenario.awaitsExpertReview {
                    Label("Utkast: texten granskas av en expert innan den släpps i App Store.", systemImage: "checkmark.shield")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.calmInk)
                }

                if let serious = scenario.serious {
                    SeriousBox(text: serious.text, link: serious.link)
                }

                section(
                    title: "Vad det troligen betyder",
                    icon: "brain.head.profile",
                    color: scenario.isSerious ? Theme.card : Theme.lavender
                ) {
                    Text(scenario.meaning)
                }

                section(title: "Gör så här", icon: "checkmark.circle.fill", color: scenario.isSerious ? Theme.card : Theme.mint) {
                    bulletList(scenario.doThis, symbol: "checkmark", tint: Theme.greenFlag)
                }

                section(title: "Gör INTE så här", icon: "xmark.circle.fill", color: scenario.isSerious ? Theme.card : Theme.peach) {
                    bulletList(scenario.dontDo, symbol: "xmark", tint: Theme.redFlag)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(scenario.isSerious ? "KOM IHÅG" : "BÄSTISENS DOM")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.85))
                    Text(scenario.verdict)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .card(scenario.isSerious ? Theme.calmInk : Theme.accent)
            }
            .padding()
        }
        .background(Theme.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                FavoriteButton(id: scenario.id)
                ShareLink(item: scenario.shareText) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
    }

    private func section<Content: View>(
        title: String, icon: String, color: Color, @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
            content()
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card(color)
    }

    private func bulletList(_ items: [String], symbol: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: symbol)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(tint)
                    Text(item)
                }
            }
        }
    }
}
