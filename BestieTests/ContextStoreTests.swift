import XCTest
@testable import Bestie

final class ContextStoreTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        return calendar
    }()

    private func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: "context-test-\(UUID().uuidString)")!
    }

    private func date(_ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    func testContextPersistsAndForgetAllClears() {
        let defaults = freshDefaults()
        let store = ContextStore(defaults: defaults, calendar: calendar, now: date(10, 12))
        XCTAssertTrue(store.context.isEmpty)
        store.update({
            $0.lastWriter = .me
            $0.initiative = .mostlyMe
            $0.note = "han ställde in i fredags"
        }, now: date(10, 12))
        store.logDraft(rule: .encouraging, at: date(10, 12))

        let reloaded = ContextStore(defaults: defaults, calendar: calendar, now: date(10, 13))
        XCTAssertEqual(reloaded.context.lastWriter, .me)
        XCTAssertEqual(reloaded.context.note, "han ställde in i fredags")
        XCTAssertEqual(reloaded.log.count, 1)

        reloaded.forgetAll()
        let afterForget = ContextStore(defaults: defaults, calendar: calendar, now: date(10, 14))
        XCTAssertTrue(afterForget.context.isEmpty)
        XCTAssertTrue(afterForget.log.isEmpty)
    }

    func testNoteIsCapped() {
        let store = ContextStore(defaults: freshDefaults(), calendar: calendar)
        store.update { $0.note = String(repeating: "x", count: 1000) }
        XCTAssertEqual(store.context.note.count, DatingContext.maxNoteLength)
    }

    func testHeRepliedUpdatesContext() {
        let store = ContextStore(defaults: freshDefaults(), calendar: calendar)
        store.update {
            $0.lastWriter = .me
            $0.replyStatus = .days
        }
        store.heReplied()
        XCTAssertEqual(store.context.lastWriter, .him)
        XCTAssertEqual(store.context.replyStatus, .yes)
    }

    func testLogIsPrunedAfterRetention() {
        let defaults = freshDefaults()
        let store = ContextStore(defaults: defaults, calendar: calendar, now: date(1, 12))
        store.logDraft(rule: .encouraging, at: date(1, 12))
        store.logDraft(rule: .encouraging, at: date(10, 12))
        let later = ContextStore(defaults: defaults, calendar: calendar, now: date(16, 12))
        XCTAssertEqual(later.log.count, 1, "Utkastet från den 1:a är äldre än 14 dagar")
    }

    func testPatternCountsRecentDraftsAndTones() {
        let store = ContextStore(defaults: freshDefaults(), calendar: calendar, now: date(10, 0))
        let a = store.logDraft(rule: .lateNight, at: date(10, 2))
        store.setAITone(.dontSend, for: a)
        let b = store.logDraft(rule: .encouraging, at: date(10, 20))
        store.setAITone(.adjust, for: b)
        store.logDraft(rule: .encouraging, at: date(5, 12))
        let current = store.logDraft(rule: .encouraging, at: date(10, 22))

        let pattern = store.pattern(now: date(10, 22), excluding: current)!
        XCTAssertEqual(pattern.last24h, 2)
        XCTAssertEqual(pattern.last7d, 3)
        XCTAssertEqual(pattern.lateNight7d, 1)
        XCTAssertEqual(pattern.dontSend7d, 1)
        XCTAssertEqual(pattern.adjust7d, 1)
        XCTAssertEqual(pattern.hoursSincePrevious, 2)
    }

    func testNoPatternWithoutHistory() {
        let store = ContextStore(defaults: freshDefaults(), calendar: calendar)
        let only = store.logDraft(rule: .encouraging)
        XCTAssertNil(store.pattern(excluding: only))
    }

    func testJudgePayloadIncludesContextAndPatternButNoNames() throws {
        var context = DatingContext()
        context.lastWriter = .me
        context.replyStatus = .days
        context.updatedAt = date(10, 10)
        let pattern = DraftPattern(last24h: 3, last7d: 5, lateNight7d: 1, dontSend7d: 2, adjust7d: 1, send7d: 0, hoursSincePrevious: 1)

        let payload = ChatService.judgePayload(draft: "hej", at: date(10, 22), calendar: calendar, context: context, pattern: pattern)
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as! [String: Any]
        let lage = json["lage"] as! [String: Any]
        XCTAssertEqual(lage["skrev_senast"] as? String, "hon")
        XCTAssertEqual(lage["har_han_svarat"] as? String, "nej, inget svar på flera dagar")
        XCTAssertEqual(lage["uppdaterat_for_timmar_sedan"] as? Int, 12)
        XCTAssertNil(lage["pratat"], "Tomma fält skickas inte")
        let monster = json["monster"] as! [String: Any]
        XCTAssertEqual(monster["utkast_senaste_dygnet"] as? Int, 3)
    }

    func testEmptyContextIsNotSent() throws {
        let payload = ChatService.judgePayload(draft: "hej", at: .now, context: DatingContext(), pattern: nil)
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as! [String: Any]
        XCTAssertNil(json["lage"])
        XCTAssertNil(json["monster"])
    }
}
