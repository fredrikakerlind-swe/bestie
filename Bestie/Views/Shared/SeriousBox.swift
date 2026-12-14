import SwiftUI

/// Lugn ruta för allvarliga ämnen: inga skämt, ett rakt råd, en länk och stödkontakter.
struct SeriousBox: View {
    let text: String
    var link: URL = SeriousNote.defaultLink
    var topics: Set<SupportContact.Topic> = [.emergency, .violence, .youth]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Det här är på riktigt", systemImage: "heart.text.square")
                .font(.headline)
                .foregroundStyle(Theme.calmInk)
            Text(text)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            Link(destination: link) {
                Label("Läs mer och få stöd", systemImage: "arrow.up.right.square")
                    .font(.subheadline.weight(.semibold))
            }
            .tint(Theme.calmInk)
            SupportContactsView(topics: topics)
        }
        .card(Theme.calm)
    }
}
