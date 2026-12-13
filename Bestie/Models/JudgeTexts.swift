import Foundation

/// Texterna som "Ska jag skicka det?" svarar med. Reglerna finns i MessageJudge.
struct JudgeTexts: Codable, Hashable {
    struct RuleTexts: Codable, Hashable {
        let accusing: [String]
        let lateNight: [String]
        let tooLong: [String]
        let tooManyMarks: [String]

        enum CodingKeys: String, CodingKey {
            case accusing = "anklagande"
            case lateNight = "sent"
            case tooLong = "for_langt"
            case tooManyMarks = "for_mycket_tecken"
        }
    }

    let rules: RuleTexts
    let encouraging: [String]

    enum CodingKeys: String, CodingKey {
        case rules = "regler"
        case encouraging = "uppmuntrande"
    }
}
