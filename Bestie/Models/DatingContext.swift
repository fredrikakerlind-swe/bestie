import Foundation

/// "Läget med honom": det hon själv fyller i. Sparas bara på telefonen, utan namn.
struct DatingContext: Codable, Equatable {
    enum TalkingFor: String, Codable, CaseIterable {
        case new = "helt nytt"
        case weeks = "några veckor"
        case months = "månader"

        var label: String {
            switch self {
            case .new: "Nytt"
            case .weeks: "Veckor"
            case .months: "Månader"
            }
        }
    }

    enum LastWriter: String, Codable, CaseIterable {
        case me = "hon"
        case him = "han"

        var label: String {
            switch self {
            case .me: "Jag"
            case .him: "Han"
            }
        }
    }

    enum ReplyStatus: String, Codable, CaseIterable {
        case yes = "ja, han har svarat på hennes senaste"
        case sinceYesterday = "nej, inget svar sedan i går ungefär"
        case days = "nej, inget svar på flera dagar"

        var label: String {
            switch self {
            case .yes: "Ja"
            case .sinceYesterday: "Nej, sen i går"
            case .days: "Nej, flera dagar"
            }
        }
    }

    enum Initiative: String, Codable, CaseIterable {
        case mostlyMe = "mest hon"
        case equal = "ungefär lika"
        case mostlyHim = "mest han"

        var label: String {
            switch self {
            case .mostlyMe: "Mest jag"
            case .equal: "Lika"
            case .mostlyHim: "Mest han"
            }
        }
    }

    enum MetIRL: String, Codable, CaseIterable {
        case never = "nej, aldrig"
        case once = "en gång"
        case several = "flera gånger"

        var label: String {
            switch self {
            case .never: "Nej"
            case .once: "En gång"
            case .several: "Flera"
            }
        }
    }

    static let maxNoteLength = 300

    var talkingFor: TalkingFor?
    var lastWriter: LastWriter?
    var replyStatus: ReplyStatus?
    var initiative: Initiative?
    var metIRL: MetIRL?
    var note: String = ""
    var updatedAt: Date?

    var isEmpty: Bool {
        talkingFor == nil && lastWriter == nil && replyStatus == nil && initiative == nil
            && metIRL == nil && note.isBlank
    }

    /// Kort sammanfattning för kortet i appen.
    var summary: String {
        var parts: [String] = []
        if let talkingFor { parts.append("Pratat: \(talkingFor.label.lowercased())") }
        if let lastWriter { parts.append("\(lastWriter.label) skrev senast") }
        if let replyStatus, replyStatus != .yes { parts.append("inget svar") }
        if let initiative { parts.append("initiativ: \(initiative.label.lowercased())") }
        if let metIRL { parts.append("setts: \(metIRL.label.lowercased())") }
        return parts.joined(separator: " · ")
    }
}

/// En rad i utkastloggen. Bara tid och dom, aldrig själva texten.
struct DraftLogEntry: Codable, Equatable, Identifiable {
    let id: UUID
    let date: Date
    var localRule: String
    var aiTone: DraftReview.Tone?

    init(id: UUID = UUID(), date: Date, localRule: String, aiTone: DraftReview.Tone? = nil) {
        self.id = id
        self.date = date
        self.localRule = localRule
        self.aiTone = aiTone
    }
}

/// Hennes mönster de senaste dagarna, räknat från loggen.
struct DraftPattern: Codable, Equatable {
    var last24h: Int
    var last7d: Int
    var lateNight7d: Int
    var dontSend7d: Int
    var adjust7d: Int
    var send7d: Int
    var hoursSincePrevious: Int?

    enum CodingKeys: String, CodingKey {
        case last24h = "utkast_senaste_dygnet"
        case last7d = "utkast_senaste_veckan"
        case lateNight7d = "utkast_mellan_01_och_05_senaste_veckan"
        case dontSend7d = "dom_skicka_inte_senaste_veckan"
        case adjust7d = "dom_justera_senaste_veckan"
        case send7d = "dom_skicka_senaste_veckan"
        case hoursSincePrevious = "timmar_sedan_forra_utkastet"
    }
}
