import Foundation

/// En kill-typ i "Träna chatt". Beteendet finns på servern (server/src/personas.ts), samma id här.
struct ChatPersona: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String
    let description: String
    let opening: String

    enum CodingKeys: String, CodingKey {
        case id
        case name = "namn"
        case emoji
        case description = "beskrivning"
        case opening = "oppning"
    }
}

struct PersonaFile: Codable {
    let personas: [ChatPersona]

    enum CodingKeys: String, CodingKey {
        case personas = "killar"
    }
}

/// Bästisens bedömning av hennes senaste meddelande.
struct CoachNote: Codable, Hashable {
    enum Grade: String, Codable {
        case green = "gron"
        case yellow = "gul"
        case red = "rod"
    }

    let grade: Grade
    let comment: String

    enum CodingKeys: String, CodingKey {
        case grade = "betyg"
        case comment = "kommentar"
    }
}

/// Svaret från servern på ett meddelande.
struct ChatTurn: Codable, Hashable {
    let replies: [String]
    let coach: CoachNote
    let serious: Bool
    let ended: Bool

    enum CodingKeys: String, CodingKey {
        case replies = "svar"
        case coach
        case serious = "allvar"
        case ended = "slut"
    }
}

/// Sammanfattning efter ett träningspass.
struct ChatSummary: Codable, Hashable {
    let score: Int
    let good: [String]
    let practice: [String]
    let verdict: String

    enum CodingKeys: String, CodingKey {
        case score = "poang"
        case good = "bra"
        case practice = "trana"
        case verdict = "dom"
    }
}

/// En rad i chatten som den visas i appen.
struct ChatMessage: Identifiable, Hashable {
    enum Kind: Hashable {
        case her
        case him
        case coach(CoachNote)
        case serious(String)
    }

    let id = UUID()
    let kind: Kind
    let text: String
    var isRead = false

    /// Det som skickas till servern. Bästisens kommentarer skickas inte.
    var line: ChatService.Line? {
        switch kind {
        case .her: return ChatService.Line(role: "user", text: text)
        case .him: return ChatService.Line(role: "assistant", text: text)
        case .coach, .serious: return nil
        }
    }
}

/// Bästisens AI-bedömning av ett sms-utkast i "Ska jag skicka det?".
struct DraftReview: Codable, Hashable {
    enum Tone: String, Codable {
        case send = "skicka"
        case adjust = "justera"
        case dontSend = "skicka_inte"
    }

    let tone: Tone
    let verdict: String
    let suggestion: String?
    let serious: Bool

    enum CodingKeys: String, CodingKey {
        case tone = "ton"
        case verdict = "dom"
        case suggestion = "forslag"
        case serious = "allvar"
    }
}
