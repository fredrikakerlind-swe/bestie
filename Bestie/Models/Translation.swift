import Foundation

/// En fras och vad den egentligen betyder.
struct Translation: Codable, Identifiable, Hashable {
    enum Kind: String, Codable {
        /// Den klassiska, avslöjande översättningen.
        case classic = "klassiker"
        /// Något som faktiskt betyder något bra.
        case green = "gron"
    }

    let id: String
    let phrase: String
    let meaning: String
    let kind: Kind
    /// Vem översättningen är skriven för. nil = alla.
    var audience: ContentAudience? = nil

    enum CodingKeys: String, CodingKey {
        case id
        case phrase = "fras"
        case meaning = "betyder"
        case kind = "typ"
        case audience = "malgrupp"
    }

    var shareText: String {
        "När han säger: \"\(phrase)\"\nMenar han: \(meaning)\n\n– Läst 23:47"
    }

    /// Matchar sökordet mot både fras och betydelse, utan hänsyn till versaler eller å/ä/ö.
    func matches(_ query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return true }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        return phrase.range(of: q, options: options) != nil
            || meaning.range(of: q, options: options) != nil
    }
}

struct TranslationFile: Codable {
    let translations: [Translation]

    enum CodingKeys: String, CodingKey {
        case translations = "oversattningar"
    }
}
