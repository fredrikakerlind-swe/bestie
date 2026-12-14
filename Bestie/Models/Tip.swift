import Foundation

/// Ett kort bästisråd (Dagens bästisråd på startsidan).
struct Tip: Codable, Identifiable, Hashable {
    let id: String
    let text: String
    /// Vem rådet är skrivet för. nil = alla.
    var audience: ContentAudience? = nil

    enum CodingKeys: String, CodingKey {
        case id
        case text
        case audience = "malgrupp"
    }
}

struct TipFile: Codable {
    let tips: [Tip]

    enum CodingKeys: String, CodingKey {
        case tips = "rad"
    }
}
