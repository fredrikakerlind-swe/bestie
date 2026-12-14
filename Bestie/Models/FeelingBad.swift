import Foundation

/// Innehållet i "Jag mår skit". Fast text som finns i appen och fungerar utan internet.
struct FeelingBadContent: Codable, Equatable {
    let title: String
    let intro: String
    let doNow: [String]
    let remember: [String]
    let urgent: String

    enum CodingKeys: String, CodingKey {
        case title = "rubrik"
        case intro
        case doNow = "gor_nu"
        case remember = "kom_ihag"
        case urgent = "akut"
    }

    /// Används om feelingbad.json inte går att läsa.
    static let fallback = FeelingBadContent(
        title: "Jag mår skit",
        intro: "Okej. Vi tar det lugnt. Du behöver inte lösa något just nu.",
        doNow: ["Lägg ifrån dig telefonen en stund.", "Skriv till en kompis du litar på."],
        remember: ["Känslan går över, även om det inte känns så nu."],
        urgent: "Om du tänker på att skada dig själv eller inte vill leva: ring 112 eller någon av kontakterna här nedanför. Du ska inte vara ensam med det."
    )

    /// Erbjuds automatiskt när utkastmönstret ser tungt ut: många utkast mitt i natten eller många på kort tid.
    static func shouldOffer(for pattern: DraftPattern?) -> Bool {
        guard let pattern else { return false }
        return pattern.lateNight7d >= 3 || pattern.last24h >= 6
    }
}
