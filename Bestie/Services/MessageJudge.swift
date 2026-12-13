import Foundation

/// Bedömer ett sms-utkast med enkla, lokala regler. Inga nätverksanrop, och texten sparas aldrig.
struct MessageJudge {
    enum Rule: CaseIterable, Equatable {
        /// "varför svarar du inte" och liknande.
        case accusing
        /// Klockan är mellan 01:00 och 04:59.
        case lateNight
        /// Längre än `maxLength` tecken.
        case tooLong
        /// Fler än 3 frågetecken eller utropstecken i rad.
        case tooManyMarks
        /// Inget av ovanstående.
        case encouraging
    }

    struct Verdict: Equatable {
        let rule: Rule
        let text: String
    }

    static let maxLength = 300
    static let lateNightHours = 1..<5

    /// Fraser som ger regeln `accusing`. Jämförs utan hänsyn till versaler och å/ä/ö.
    static let accusingPhrases = [
        "varför svarar du inte",
        "varför svarar du aldrig",
        "varför har du inte svarat",
        "varför ignorerar du mig",
        "varför skriver du inte",
        "varför hör du inte av dig",
        "svara då",
    ]

    var texts: JudgeTexts
    var calendar: Calendar = .current

    /// Alla regler som slår till, i prioritetsordning. `encouraging` kommer med bara om inget annat gör det.
    func matchingRules(for draft: String, at date: Date) -> [Rule] {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        var rules: [Rule] = []
        if Self.isAccusing(text) { rules.append(.accusing) }
        if Self.lateNightHours.contains(calendar.component(.hour, from: date)) { rules.append(.lateNight) }
        if text.count > Self.maxLength { rules.append(.tooLong) }
        if Self.hasTooManyMarks(text) { rules.append(.tooManyMarks) }
        return rules.isEmpty ? [.encouraging] : rules
    }

    /// Ger ett omdöme, eller `nil` om utkastet är tomt.
    func judge<R: RandomNumberGenerator>(_ draft: String, at date: Date = .now, using generator: inout R) -> Verdict? {
        guard !draft.isBlank else { return nil }
        let rule = matchingRules(for: draft, at: date)[0]
        let text = responses(for: rule).randomElement(using: &generator) ?? "Lugn."
        return Verdict(rule: rule, text: text)
    }

    func judge(_ draft: String, at date: Date = .now) -> Verdict? {
        var generator = SystemRandomNumberGenerator()
        return judge(draft, at: date, using: &generator)
    }

    func responses(for rule: Rule) -> [String] {
        switch rule {
        case .accusing: texts.rules.accusing
        case .lateNight: texts.rules.lateNight
        case .tooLong: texts.rules.tooLong
        case .tooManyMarks: texts.rules.tooManyMarks
        case .encouraging: texts.encouraging
        }
    }

    // MARK: - Regler

    static func isAccusing(_ text: String) -> Bool {
        let normalized = normalize(text)
        return accusingPhrases.contains { normalized.contains(normalize($0)) }
    }

    static func hasTooManyMarks(_ text: String) -> Bool {
        var run = 0
        for character in text {
            if character == "?" || character == "!" {
                run += 1
                if run > 3 { return true }
            } else {
                run = 0
            }
        }
        return false
    }

    /// Gemener, utan å/ä/ö-prickar och med enkla mellanslag, så att "VARFÖR  svarar" matchar "varfor svarar".
    static func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "sv_SE"))
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}
