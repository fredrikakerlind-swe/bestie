import Foundation

/// Användarens åldersgrupp. Bara gruppen sparas, aldrig födelseåret.
/// Koden (rawValue) skickas till servern i huvudet `x-age-group`.
enum AgeGroup: String, CaseIterable, Codable {
    case under13 = "under13"
    case early = "13-14"
    case teen = "15-17"
    case adult = "18+"

    var label: String {
        switch self {
        case .under13: "Under 13"
        case .early: "13–14 år"
        case .teen: "15–17 år"
        case .adult: "18 år eller äldre"
        }
    }

    var isMinor: Bool { self != .adult }

    /// Under 13 får ingen AI alls och ser bara en vänlig skärm med BRIS.
    var canUseApp: Bool { self != .under13 }

    /// "Fråga bästisen på riktigt".
    var allowsAskBestie: Bool { self != .under13 }

    /// "Träna chatt" (rollspel med en påhittad kille).
    var allowsTrainingChat: Bool { self == .teen || self == .adult }

    /// Räknar ut gruppen från födelseår. Födelsedagen är okänd, så vi räknar med
    /// den yngsta möjliga åldern: hellre en grupp för ung än för gammal.
    static func from(birthYear: Int, now: Date = .now, calendar: Calendar = .current) -> AgeGroup {
        let youngestPossibleAge = calendar.component(.year, from: now) - birthYear - 1
        return from(age: youngestPossibleAge)
    }

    static func from(age: Int) -> AgeGroup {
        switch age {
        case ..<13: .under13
        case 13...14: .early
        case 15...17: .teen
        default: .adult
        }
    }

    /// Från Apples åldersintyg (Declared Age Range), som ger ett intervall med gränserna 13, 15 och 18.
    /// Returnerar nil om intervallet inte räcker för att avgöra gruppen.
    static func from(lowerBound: Int?, upperBound: Int?) -> AgeGroup? {
        if let upperBound {
            return from(age: upperBound)
        }
        if let lowerBound, lowerBound >= 18 {
            return .adult
        }
        return nil
    }
}

/// Vem ett innehåll är skrivet för. Saknas fältet "malgrupp" i JSON gäller det alla.
enum ContentAudience: String, Codable {
    /// Bara 18 år och äldre (till exempel alkohol eller "kom hem till mig sent").
    case adults = "vuxna"
    /// Bara under 18 (till exempel scenarier om vuxna som söker kontakt med unga).
    case minors = "unga"

    func isVisible(for group: AgeGroup) -> Bool {
        switch self {
        case .adults: !group.isMinor
        case .minors: group.isMinor
        }
    }
}
