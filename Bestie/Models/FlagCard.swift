import Foundation

/// Ett kort i flaggspelet.
struct FlagCard: Codable, Identifiable, Hashable {
    enum Flag: String, Codable {
        case red = "rod"
        case green = "gron"
    }

    let id: String
    let behavior: String
    let flag: Flag
    let explanation: String
    private let rawSerious: Bool?
    /// Vem kortet är skrivet för. nil = alla.
    let audience: ContentAudience?

    /// Allvarliga kort visas med lugnare ton och umo-länk.
    var isSerious: Bool { rawSerious ?? false }

    init(
        id: String, behavior: String, flag: Flag, explanation: String,
        serious: Bool = false, audience: ContentAudience? = nil
    ) {
        self.id = id
        self.behavior = behavior
        self.flag = flag
        self.explanation = explanation
        self.rawSerious = serious
        self.audience = audience
    }

    enum CodingKeys: String, CodingKey {
        case id
        case behavior = "beteende"
        case flag = "flagga"
        case explanation = "forklaring"
        case rawSerious = "allvar"
        case audience = "malgrupp"
    }
}

struct FlagFile: Codable {
    let cards: [FlagCard]

    enum CodingKeys: String, CodingKey {
        case cards = "kort"
    }
}
