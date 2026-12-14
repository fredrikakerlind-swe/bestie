import SwiftUI

/// Lista med stödkontakter för ett ämne. BRIS visas först för den som är under 18.
struct SupportContactsView: View {
    let topics: Set<SupportContact.Topic>
    @Environment(AgeStore.self) private var age: AgeStore?

    private var contacts: [SupportContact] {
        SupportContacts.contacts(for: topics, ageGroup: age?.group)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(contacts) { contact in
                VStack(alignment: .leading, spacing: 4) {
                    Text(contact.name)
                        .font(.subheadline.weight(.bold))
                    Text(contact.detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 16) {
                        if let phone = contact.phone, let url = contact.phoneURL {
                            Link(destination: url) {
                                Label("Ring \(phone)", systemImage: "phone.fill")
                            }
                        }
                        if let web = contact.web {
                            Link(destination: web) {
                                Label(web.host() ?? "Webb", systemImage: "safari")
                            }
                        }
                    }
                    .font(.footnote.weight(.semibold))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color(.systemBackground).opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .tint(Theme.calmInk)
    }
}
