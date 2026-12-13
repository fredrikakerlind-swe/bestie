import XCTest
@testable import Bestie

/// Kontrollerar att alla JSON-filer i appen går att läsa och hänger ihop.
/// Om det här testet fäller är det nästan alltid ett skrivfel i Content/.
final class ContentTests: XCTestCase {
    func testAllContentFilesLoadWithoutProblems() {
        let store = ContentStore(loader: ContentLoader(bundle: .main))
        XCTAssertEqual(store.problems, [], store.problems.joined(separator: "\n"))
        XCTAssertFalse(store.categories.isEmpty)
        XCTAssertFalse(store.scenarios.isEmpty)
        XCTAssertFalse(store.translations.isEmpty)
        XCTAssertFalse(store.flagCards.isEmpty)
        XCTAssertFalse(store.tips.isEmpty)
    }

    func testSeriousNoteDefaultsToUMO() throws {
        let json = #"{"text": "Hej"}"#.data(using: .utf8)!
        let note = try JSONDecoder().decode(SeriousNote.self, from: json)
        XCTAssertEqual(note.link.host, "www.umo.se")
    }

    func testMissingFieldGivesSwedishMessage() {
        let json = #"{"rad": [{"id": "tips-x"}]}"#.data(using: .utf8)!
        XCTAssertThrowsError(try ContentLoader.decode(TipFile.self, from: json, file: "tips")) { error in
            let message = error.localizedDescription
            XCTAssertTrue(message.contains("tips.json"), message)
            XCTAssertTrue(message.contains("\"text\" saknas"), message)
            XCTAssertTrue(message.contains("post nr 1"), message)
        }
    }

    func testValidatorFindsDuplicateIDsAndUnknownCategory() {
        let scenario = Scenario(
            id: "scen-a", category: "finns-inte", title: "T", meaning: "M",
            doThis: ["a"], dontDo: ["b"], verdict: "V", serious: nil
        )
        let problems = ContentValidator.validate(
            categories: [],
            scenarios: [scenario],
            translations: [],
            flagCards: [],
            tips: [Tip(id: "scen-a", text: "dubblett")],
            judgeTexts: JudgeTexts(
                rules: .init(accusing: ["x"], lateNight: ["x"], tooLong: ["x"], tooManyMarks: ["x"]),
                encouraging: ["x"]
            )
        )
        XCTAssertTrue(problems.contains { $0.contains("mer än en gång") }, "\(problems)")
        XCTAssertTrue(problems.contains { $0.contains("finns-inte") }, "\(problems)")
    }

    func testTranslationSearchIgnoresCaseAndDiacritics() {
        let t = Translation(id: "ov-x", phrase: "Vi får se", meaning: "Nej.", kind: .classic)
        XCTAssertTrue(t.matches("FAR SE"))
        XCTAssertTrue(t.matches("nej"))
        XCTAssertTrue(t.matches("  "))
        XCTAssertFalse(t.matches("lördag"))
    }

    func testDailyPickerIsStableWithinADayAndChangesNextDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        let items = Array(0..<50)
        let morning = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 7))!
        let evening = calendar.date(from: DateComponents(year: 2026, month: 3, day: 10, hour: 23, minute: 59))!
        let nextDay = calendar.date(from: DateComponents(year: 2026, month: 3, day: 11, hour: 7))!
        XCTAssertEqual(DailyPicker.pick(from: items, on: morning, calendar: calendar),
                       DailyPicker.pick(from: items, on: evening, calendar: calendar))
        XCTAssertNotEqual(DailyPicker.pick(from: items, on: morning, calendar: calendar),
                          DailyPicker.pick(from: items, on: nextDay, calendar: calendar))
        XCTAssertNil(DailyPicker.pick(from: [Int](), on: morning))
    }

    func testFavoritesPersist() {
        let defaults = UserDefaults(suiteName: "favorites-test-\(UUID().uuidString)")!
        let store = FavoritesStore(defaults: defaults)
        store.toggle("scen-a")
        store.toggle("tips-b")
        store.toggle("tips-b")
        let reloaded = FavoritesStore(defaults: defaults)
        XCTAssertEqual(reloaded.ids, ["scen-a"])
    }
}
