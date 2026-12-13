import XCTest
@testable import Bestie

final class FlagGameTests: XCTestCase {
    private func deck(_ count: Int) -> [FlagCard] {
        (0..<count).map { i in
            FlagCard(id: "f\(i)", behavior: "b\(i)", flag: i.isMultiple(of: 2) ? .red : .green, explanation: "e")
        }
    }

    func testRoundHasTenUniqueCards() {
        var generator = SeededGenerator(seed: 9)
        let game = FlagGame.newRound(from: deck(40), using: &generator)
        XCTAssertEqual(game.cards.count, 10)
        XCTAssertEqual(Set(game.cards.map(\.id)).count, 10)
    }

    func testSmallDeckUsesAllCards() {
        let game = FlagGame.newRound(from: deck(3))
        XCTAssertEqual(game.cards.count, 3)
    }

    func testScoringAndFinish() {
        var game = FlagGame(cards: deck(3)) // röd, grön, röd
        XCTAssertEqual(game.answer(.red)?.isCorrect, true)
        XCTAssertEqual(game.answer(.red)?.isCorrect, false)
        XCTAssertFalse(game.isFinished)
        XCTAssertEqual(game.answer(.red)?.isCorrect, true)
        XCTAssertTrue(game.isFinished)
        XCTAssertEqual(game.score, 2)
        XCTAssertNil(game.answer(.green))
        XCTAssertEqual(game.answers.count, 3)
    }

    func testSummaryCoversAllScores() {
        for score in 0...10 {
            XCTAssertFalse(FlagGame.summary(score: score, of: 10).isEmpty)
        }
        XCTAssertTrue(FlagGame.summary(score: 10, of: 10).contains("Full pott"))
    }

    func testBundledDeckHasAboutFortyCardsAndBothColors() {
        let cards = ContentStore().flagCards
        XCTAssertGreaterThanOrEqual(cards.count, 40)
        XCTAssertTrue(cards.contains { $0.flag == .red })
        XCTAssertTrue(cards.contains { $0.flag == .green })
        XCTAssertTrue(cards.filter(\.isSerious).allSatisfy { $0.flag == .red })
    }
}
