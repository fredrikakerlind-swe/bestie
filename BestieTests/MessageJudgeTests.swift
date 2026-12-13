import XCTest
@testable import Bestie

final class MessageJudgeTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return calendar
    }()

    private let texts = JudgeTexts(
        rules: .init(
            accusing: ["Nej."],
            lateNight: ["Sov på saken."],
            tooLong: ["Novell."],
            tooManyMarks: ["Lugn."]
        ),
        encouraging: ["Skicka!", "Kör.", "Bra.", "Godkänt."]
    )

    private var judge: MessageJudge { MessageJudge(texts: texts, calendar: calendar) }

    private func time(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 5, day: 16, hour: hour, minute: minute))!
    }

    private func rule(_ draft: String, at date: Date) -> MessageJudge.Rule? {
        var generator = SeededGenerator(seed: 1)
        return judge.judge(draft, at: date, using: &generator)?.rule
    }

    // MARK: - Tomt utkast

    func testEmptyDraftGivesNoVerdict() {
        XCTAssertNil(rule("", at: time(14)))
        XCTAssertNil(rule("   \n ", at: time(14)))
    }

    // MARK: - Anklagande

    func testAccusingPhrase() {
        XCTAssertEqual(rule("hej, varför svarar du inte", at: time(14)), .accusing)
    }

    func testAccusingIgnoresCaseDiacriticsAndSpacing() {
        XCTAssertEqual(rule("VARFÖR SVARAR DU INTE", at: time(14)), .accusing)
        XCTAssertEqual(rule("varfor svarar du inte", at: time(14)), .accusing)
        XCTAssertEqual(rule("Varför   svarar\ndu inte?", at: time(14)), .accusing)
    }

    func testOtherAccusingPhrases() {
        XCTAssertEqual(rule("Varför ignorerar du mig", at: time(14)), .accusing)
        XCTAssertEqual(rule("svara då", at: time(14)), .accusing)
    }

    func testAccusingUsesAccusingTexts() {
        var generator = SeededGenerator(seed: 7)
        let verdict = judge.judge("varför svarar du inte", at: time(14), using: &generator)
        XCTAssertEqual(verdict, MessageJudge.Verdict(rule: .accusing, text: "Nej."))
    }

    // MARK: - Sent på natten

    func testLateNightBoundaries() {
        XCTAssertEqual(rule("hej", at: time(0, 59)), .encouraging)
        XCTAssertEqual(rule("hej", at: time(1, 0)), .lateNight)
        XCTAssertEqual(rule("hej", at: time(3, 30)), .lateNight)
        XCTAssertEqual(rule("hej", at: time(4, 59)), .lateNight)
        XCTAssertEqual(rule("hej", at: time(5, 0)), .encouraging)
        XCTAssertEqual(rule("hej", at: time(23, 47)), .encouraging)
    }

    // MARK: - För långt

    func testLengthBoundary() {
        XCTAssertEqual(rule(String(repeating: "a", count: 300), at: time(14)), .encouraging)
        XCTAssertEqual(rule(String(repeating: "a", count: 301), at: time(14)), .tooLong)
    }

    func testLengthIgnoresSurroundingWhitespace() {
        let draft = "  " + String(repeating: "a", count: 300) + "\n\n"
        XCTAssertEqual(rule(draft, at: time(14)), .encouraging)
    }

    func testLengthCountsCharactersNotBytes() {
        // "ö" är två byte i UTF-8 men ett tecken.
        XCTAssertEqual(rule(String(repeating: "ö", count: 300), at: time(14)), .encouraging)
    }

    // MARK: - Frågetecken och utropstecken

    func testThreeMarksIsFineFourIsNot() {
        XCTAssertEqual(rule("hallå???", at: time(14)), .encouraging)
        XCTAssertEqual(rule("hallå????", at: time(14)), .tooManyMarks)
        XCTAssertEqual(rule("wow!!!!", at: time(14)), .tooManyMarks)
        XCTAssertEqual(rule("va?!?!", at: time(14)), .tooManyMarks)
    }

    func testMarksMustBeInARow() {
        XCTAssertEqual(rule("hej? läget? vad gör du? ses vi?", at: time(14)), .encouraging)
        XCTAssertEqual(rule("hej!! och!! hej!!", at: time(14)), .encouraging)
    }

    // MARK: - Prioritet

    func testPriorityOrder() {
        let long = String(repeating: "a", count: 400)
        XCTAssertEqual(judge.matchingRules(for: "varför svarar du inte???? " + long, at: time(2)),
                       [.accusing, .lateNight, .tooLong, .tooManyMarks])
        XCTAssertEqual(rule("varför svarar du inte", at: time(2)), .accusing)
        XCTAssertEqual(rule(long + "????", at: time(2)), .lateNight)
        XCTAssertEqual(rule(long + "????", at: time(14)), .tooLong)
    }

    func testEncouragingOnlyWhenNothingElseMatches() {
        XCTAssertEqual(judge.matchingRules(for: "Vill du ses på lördag?", at: time(14)), [.encouraging])
    }

    // MARK: - Slump

    func testEncouragingPicksFromList() {
        var generator = SeededGenerator(seed: 42)
        for _ in 0..<20 {
            let verdict = judge.judge("Vill du ses på lördag?", at: time(14), using: &generator)
            XCTAssertNotNil(verdict)
            XCTAssertTrue(texts.encouraging.contains(verdict!.text))
        }
    }

    func testEncouragingVaries() {
        var generator = SeededGenerator(seed: 3)
        let answers = Set((0..<40).compactMap { _ in
            judge.judge("hej", at: time(14), using: &generator)?.text
        })
        XCTAssertGreaterThan(answers.count, 1)
    }

    func testEmptyListFallsBack() {
        let empty = JudgeTexts(rules: .init(accusing: [], lateNight: [], tooLong: [], tooManyMarks: []), encouraging: [])
        let verdict = MessageJudge(texts: empty, calendar: calendar).judge("hej", at: time(14))
        XCTAssertEqual(verdict?.text, "Lugn.")
    }

    // MARK: - Riktiga texter

    func testBundledJudgeTextsHaveAnswersForEveryRule() {
        let store = ContentStore()
        let realJudge = MessageJudge(texts: store.judgeTexts)
        for rule in MessageJudge.Rule.allCases {
            XCTAssertFalse(realJudge.responses(for: rule).isEmpty, "\(rule)")
        }
    }
}

/// Förutsägbar slumpgenerator för tester (SplitMix64).
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
