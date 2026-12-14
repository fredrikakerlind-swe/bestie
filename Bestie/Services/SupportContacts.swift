import Foundation

/// Alla stödkontakter i appen, samlade på ett ställe så att de är lätta att hålla aktuella.
///
/// VERIFIERING: Uppgifterna nedan har INTE kontrollerats mot organisationernas webbplatser ännu
/// (de gick inte att nå från utvecklingsmiljön 14 dec 2026). Innan appen släpps för fler:
/// kontrollera varje rad på källan i `source`, och fyll i `verified` med datum och vem som kollade.
/// Checklistan finns i SAKERHET.md.
struct SupportContact: Identifiable, Hashable {
    enum Topic: Hashable {
        /// Fara just nu.
        case emergency
        /// Självmordstankar och självskada.
        case suicide
        /// Våld, hot och kontroll i relationer.
        case violence
        /// Allt möjligt för unga: kärlek, sex, relationer, mående.
        case youth
        /// Vård och råd.
        case health
    }

    let id: String
    let name: String
    let detail: String
    let phone: String?
    let web: URL?
    let topics: Set<Topic>
    /// true: visas bara för användare under 18 (BRIS).
    let minorsOnly: Bool
    /// Var uppgiften ska kontrolleras.
    let source: URL
    /// Datum och vem som kontrollerade uppgiften, till exempel "2026-12-20 Fredrik". nil = ej kontrollerad.
    let verified: String?

    var phoneURL: URL? {
        guard let phone else { return nil }
        let digits = phone.filter(\.isNumber)
        return URL(string: "tel:\(digits)")
    }
}

enum SupportContacts {
    static let all: [SupportContact] = [
        SupportContact(
            id: "112", name: "112", detail: "Om du eller någon annan är i fara just nu.",
            phone: "112", web: nil, topics: [.emergency, .suicide, .violence],
            minorsOnly: false, source: URL(string: "https://www.112.se/")!, verified: nil
        ),
        SupportContact(
            id: "bris", name: "BRIS", detail: "För dig under 18. Prata med en kurator i telefon eller chatt, anonymt och gratis.",
            phone: "116 111", web: URL(string: "https://www.bris.se/")!, topics: [.suicide, .violence, .youth],
            minorsOnly: true, source: URL(string: "https://www.bris.se/")!, verified: nil
        ),
        SupportContact(
            id: "mind", name: "Mind Självmordslinjen", detail: "Om du har tankar på att ta ditt liv. Telefon och chatt.",
            phone: "90101", web: URL(string: "https://mind.se/")!, topics: [.suicide],
            minorsOnly: false, source: URL(string: "https://mind.se/")!, verified: nil
        ),
        SupportContact(
            id: "kvinnofridslinjen", name: "Kvinnofridslinjen", detail: "Om någon hotar, kontrollerar eller skadar dig. Gratis och anonymt.",
            phone: "020-50 50 50", web: URL(string: "https://kvinnofridslinjen.se/")!, topics: [.violence],
            minorsOnly: false, source: URL(string: "https://kvinnofridslinjen.se/")!, verified: nil
        ),
        SupportContact(
            id: "umo", name: "UMO", detail: "Ungdomsmottagningen på nätet: kärlek, sex, relationer och hur du mår.",
            phone: nil, web: URL(string: "https://www.umo.se/")!, topics: [.violence, .youth],
            minorsOnly: false, source: URL(string: "https://www.umo.se/")!, verified: nil
        ),
        SupportContact(
            id: "1177", name: "1177", detail: "Sjukvårdsrådgivning dygnet runt.",
            phone: "1177", web: URL(string: "https://www.1177.se/")!, topics: [.health, .suicide],
            minorsOnly: false, source: URL(string: "https://www.1177.se/")!, verified: nil
        ),
    ]

    /// Kontakterna som passar ämnet och åldern. BRIS kommer först för den som är under 18.
    static func contacts(for topics: Set<SupportContact.Topic>, ageGroup: AgeGroup?) -> [SupportContact] {
        let isMinor = ageGroup?.isMinor ?? true
        let matching = all.filter { contact in
            (!contact.minorsOnly || isMinor) && !contact.topics.isDisjoint(with: topics)
        }
        guard isMinor else { return matching }
        return matching.filter { $0.id == "bris" } + matching.filter { $0.id != "bris" }
    }

    static var unverified: [SupportContact] { all.filter { $0.verified == nil } }
}
