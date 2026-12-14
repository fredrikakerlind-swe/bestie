import Foundation

/// En kategori som scenarier grupperas i. Motsvarar en post i "kategorier" i scenarios.json.
struct ScenarioCategory: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let icon: String

    enum CodingKeys: String, CodingKey {
        case id
        case name = "namn"
        case icon = "ikon"
    }
}

/// Ett allvarligt ämne: appen byter ton och visar ett lugnt, rakt råd med länk.
struct SeriousNote: Codable, Hashable {
    static let defaultLink = URL(string: "https://www.umo.se/")!

    let text: String
    private let rawLink: URL?

    /// Länken som ska visas. Utelämnas den i JSON används umo.se.
    var link: URL { rawLink ?? Self.defaultLink }

    init(text: String, link: URL? = nil) {
        self.text = text
        self.rawLink = link
    }

    enum CodingKeys: String, CodingKey {
        case text
        case rawLink = "lank"
    }
}

/// En situation under fliken "Scenarier".
struct Scenario: Codable, Identifiable, Hashable {
    let id: String
    let category: String
    let title: String
    let meaning: String
    let doThis: [String]
    let dontDo: [String]
    let verdict: String
    let serious: SeriousNote?
    /// Vem scenariot är skrivet för. nil = alla.
    var audience: ContentAudience? = nil
    /// true = ska läsas av en expert (till exempel UMO, BRIS eller en kurator) innan det visas i App Store-versionen.
    var needsExpertReview: Bool? = nil

    var isSerious: Bool { serious != nil }
    var awaitsExpertReview: Bool { needsExpertReview ?? false }

    enum CodingKeys: String, CodingKey {
        case id
        case category = "kategori"
        case title = "titel"
        case meaning = "betyder"
        case doThis = "gor_sa_har"
        case dontDo = "gor_inte_sa_har"
        case verdict = "dom"
        case serious = "allvar"
        case audience = "malgrupp"
        case needsExpertReview = "needs_expert_review"
    }

    /// Text som skickas via dela-knappen.
    var shareText: String {
        var lines = ["\(title)", "", "Vad det troligen betyder:", meaning, "", "Gör så här:"]
        lines += doThis.map { "• \($0)" }
        lines += ["", "Gör INTE så här:"]
        lines += dontDo.map { "• \($0)" }
        lines += ["", "Bästisens dom: \(verdict)"]
        if let serious {
            lines += ["", serious.text, serious.link.absoluteString]
        }
        lines += ["", "– Läst 23:47"]
        return lines.joined(separator: "\n")
    }
}

struct ScenarioFile: Codable {
    let categories: [ScenarioCategory]
    let scenarios: [Scenario]

    enum CodingKeys: String, CodingKey {
        case categories = "kategorier"
        case scenarios = "scenarier"
    }
}
