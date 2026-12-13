import Foundation

/// Ett kort bästisråd (Dagens bästisråd på startsidan).
struct Tip: Codable, Identifiable, Hashable {
    let id: String
    let text: String
}

struct TipFile: Codable {
    let tips: [Tip]

    enum CodingKeys: String, CodingKey {
        case tips = "rad"
    }
}
