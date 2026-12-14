import XCTest
@testable import Bestie

final class AgeGroupTests: XCTestCase {
    private func date(_ year: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = 6
        components.day = 1
        return Calendar(identifier: .gregorian).date(from: components)!
    }

    func testBirthYearUsesYoungestPossibleAge() {
        let now = date(2026)
        let calendar = Calendar(identifier: .gregorian)
        // Född 2008: 17 eller 18 år, räknas som 17.
        XCTAssertEqual(AgeGroup.from(birthYear: 2008, now: now, calendar: calendar), .teen)
        XCTAssertEqual(AgeGroup.from(birthYear: 2007, now: now, calendar: calendar), .adult)
        XCTAssertEqual(AgeGroup.from(birthYear: 2010, now: now, calendar: calendar), .teen)
        XCTAssertEqual(AgeGroup.from(birthYear: 2011, now: now, calendar: calendar), .early)
        XCTAssertEqual(AgeGroup.from(birthYear: 2012, now: now, calendar: calendar), .early)
        XCTAssertEqual(AgeGroup.from(birthYear: 2013, now: now, calendar: calendar), .under13)
    }

    func testAppleAgeRange() {
        XCTAssertEqual(AgeGroup.from(lowerBound: nil, upperBound: 12), .under13)
        XCTAssertEqual(AgeGroup.from(lowerBound: 13, upperBound: 14), .early)
        XCTAssertEqual(AgeGroup.from(lowerBound: 15, upperBound: 17), .teen)
        XCTAssertEqual(AgeGroup.from(lowerBound: 18, upperBound: nil), .adult)
        XCTAssertNil(AgeGroup.from(lowerBound: nil, upperBound: nil))
    }

    func testPermissions() {
        XCTAssertFalse(AgeGroup.under13.canUseApp)
        XCTAssertTrue(AgeGroup.early.allowsAskBestie)
        XCTAssertFalse(AgeGroup.early.allowsTrainingChat)
        XCTAssertTrue(AgeGroup.teen.allowsTrainingChat)
        XCTAssertTrue(AgeGroup.adult.allowsTrainingChat)
    }

    func testCodesMatchServer() {
        XCTAssertEqual(AgeGroup.allCases.map(\.rawValue), ["under13", "13-14", "15-17", "18+"])
    }

    func testAgeStoreSavesOnlyTheGroup() {
        let defaults = UserDefaults(suiteName: "AgeGroupTests")!
        defaults.removePersistentDomain(forName: "AgeGroupTests")
        let store = AgeStore(defaults: defaults)
        XCTAssertNil(store.group)
        store.set(.teen)
        XCTAssertEqual(defaults.string(forKey: AgeStore.storageKey), "15-17")
        XCTAssertEqual(AgeStore(defaults: defaults).group, .teen)
        store.reset()
        XCTAssertNil(AgeStore(defaults: defaults).group)
    }

    func testContentIsFilteredByAge() {
        let store = ContentStore()
        store.ageGroup = .adult
        let adultIDs = Set(store.scenarios.map(\.id))
        store.ageGroup = .teen
        let teenIDs = Set(store.scenarios.map(\.id))

        XCTAssertTrue(adultIDs.contains("scen-bara-sent"))
        XCTAssertFalse(teenIDs.contains("scen-bara-sent"))
        XCTAssertTrue(teenIDs.contains("scen-unga-mycket-aldre"))
        XCTAssertFalse(adultIDs.contains("scen-unga-mycket-aldre"))
        XCTAssertFalse(store.tips.contains { $0.id == "tips-010" })
        XCTAssertFalse(store.flagCards.contains { $0.id == "flagga-dricker-for-mycket" })
        XCTAssertGreaterThanOrEqual(store.flagCards.count, FlagGame.roundSize)
    }

    func testUnreviewedScenariosCanBeHidden() {
        let store = ContentStore()
        store.ageGroup = .teen
        store.showsUnreviewedContent = false
        XCTAssertFalse(store.scenarios.contains { $0.awaitsExpertReview })
        store.showsUnreviewedContent = true
        XCTAssertTrue(store.scenarios.contains { $0.awaitsExpertReview })
    }

    func testBrisIsFirstForMinorsAndHiddenForAdults() {
        let minor = SupportContacts.contacts(for: [.violence, .youth], ageGroup: .teen)
        XCTAssertEqual(minor.first?.id, "bris")
        let adult = SupportContacts.contacts(for: [.violence, .youth], ageGroup: .adult)
        XCTAssertFalse(adult.contains { $0.id == "bris" })
        XCTAssertTrue(adult.contains { $0.id == "kvinnofridslinjen" })
    }

    func testFeelingBadIsOfferedForHeavyPatterns() {
        XCTAssertFalse(FeelingBadContent.shouldOffer(for: nil))
        let calm = DraftPattern(last24h: 1, last7d: 2, lateNight7d: 0, dontSend7d: 0, adjust7d: 0, send7d: 1, hoursSincePrevious: 30)
        XCTAssertFalse(FeelingBadContent.shouldOffer(for: calm))
        var nights = calm
        nights.lateNight7d = 3
        XCTAssertTrue(FeelingBadContent.shouldOffer(for: nights))
        var many = calm
        many.last24h = 6
        XCTAssertTrue(FeelingBadContent.shouldOffer(for: many))
    }

    func testFeelingBadContentLoads() {
        let store = ContentStore()
        XCTAssertNotEqual(store.feelingBad, FeelingBadContent.fallback)
        XCTAssertFalse(store.feelingBad.doNow.isEmpty)
    }

    func testAgeHeaderIsSentAsCode() throws {
        let config = ChatConfig(serverURL: URL(string: "https://x.workers.dev")!, appToken: "t")
        let request = try ChatService(config: config, ageGroup: .teen).makeRequest(path: "chat", payload: ["a": "b"])
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-age-group"), "15-17")
        let none = try ChatService(config: config).makeRequest(path: "chat", payload: ["a": "b"])
        XCTAssertNil(none.value(forHTTPHeaderField: "x-age-group"))
    }

    func testReportContainsOnlyTheAIReply() throws {
        let url = try XCTUnwrap(AIReport.mailURL(place: "Fråga bästisen", reply: "Skicka inte & vänta", ageGroup: .teen, appVersion: "1.0 (7)"))
        XCTAssertEqual(url.scheme, "mailto")
        let components = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let body = try XCTUnwrap(components.queryItems?.first { $0.name == "body" }?.value)
        XCTAssertTrue(body.contains("Skicka inte & vänta"))
        XCTAssertTrue(body.contains("15-17"))
        XCTAssertEqual(components.path, AIReport.email)
    }
}
