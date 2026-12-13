import Foundation

/// En runda i flaggspelet. Ren logik utan UI, så att den går att testa.
struct FlagGame {
    struct Answer: Equatable {
        let card: FlagCard
        let guess: FlagCard.Flag
        var isCorrect: Bool { guess == card.flag }
    }

    static let roundSize = 10

    private(set) var cards: [FlagCard]
    private(set) var answers: [Answer] = []

    var current: FlagCard? { answers.count < cards.count ? cards[answers.count] : nil }
    var isFinished: Bool { current == nil }
    var score: Int { answers.filter(\.isCorrect).count }
    var position: Int { min(answers.count + 1, cards.count) }

    init(cards: [FlagCard]) {
        self.cards = cards
    }

    /// Slumpar fram en ny runda ur hela högen.
    static func newRound<R: RandomNumberGenerator>(
        from deck: [FlagCard], size: Int = FlagGame.roundSize, using generator: inout R
    ) -> FlagGame {
        FlagGame(cards: Array(deck.shuffled(using: &generator).prefix(size)))
    }

    static func newRound(from deck: [FlagCard], size: Int = FlagGame.roundSize) -> FlagGame {
        var generator = SystemRandomNumberGenerator()
        return newRound(from: deck, size: size, using: &generator)
    }

    @discardableResult
    mutating func answer(_ guess: FlagCard.Flag) -> Answer? {
        guard let card = current else { return nil }
        let answer = Answer(card: card, guess: guess)
        answers.append(answer)
        return answer
    }

    /// Omdöme efter en runda.
    static func summary(score: Int, of total: Int) -> String {
        guard total > 0 else { return "" }
        let ratio = Double(score) / Double(total)
        switch ratio {
        case 1: return "Full pott. Du ser flaggor på flera kilometers avstånd."
        case 0.7...: return "Skarpt! Din radar funkar."
        case 0.4...: return "Helt okej. Men lyssna lite mer på magkänslan."
        default: return "Bästis… vi måste prata. Spela en runda till."
        }
    }
}
