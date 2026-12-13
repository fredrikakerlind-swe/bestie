import Foundation
import Observation

/// Ett träningspass i "Träna chatt". Allt finns bara i minnet och försvinner när chatten stängs.
@Observable
@MainActor
final class ChatSession {
    typealias Sender = (ChatPersona, [ChatService.Line]) async throws -> ChatTurn
    typealias Summarizer = (ChatPersona, [ChatService.Line]) async throws -> ChatSummary

    /// Högst så här många meddelanden från henne per pass.
    static let maxMessages = 15

    let persona: ChatPersona
    private(set) var messages: [ChatMessage] = []
    private(set) var isWaiting = false
    private(set) var isSummarizing = false
    private(set) var hasEnded = false
    private(set) var summary: ChatSummary?
    var errorMessage: String?

    private let sender: Sender
    private let summarizer: Summarizer
    private let replyDelay: Duration

    init(persona: ChatPersona, sender: @escaping Sender, summarizer: @escaping Summarizer, replyDelay: Duration = .milliseconds(900)) {
        self.persona = persona
        self.sender = sender
        self.summarizer = summarizer
        self.replyDelay = replyDelay
    }

    convenience init(persona: ChatPersona, service: ChatService) {
        self.init(
            persona: persona,
            sender: { try await service.send(persona: $0, lines: $1) },
            summarizer: { try await service.summary(persona: $0, lines: $1) }
        )
    }

    var sentCount: Int { messages.filter { $0.kind == .her }.count }
    var remaining: Int { max(0, Self.maxMessages - sentCount) }
    var canSend: Bool { !isWaiting && !hasEnded && remaining > 0 }
    var lines: [ChatService.Line] { messages.compactMap(\.line) }

    /// Skickar hennes meddelande. Returnerar false om det inte gick, så att vyn kan lägga tillbaka texten.
    @discardableResult
    func send(_ rawText: String) async -> Bool {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, canSend else { return false }

        errorMessage = nil
        let mine = ChatMessage(kind: .her, text: text)
        messages.append(mine)
        isWaiting = true
        defer { isWaiting = false }

        let turn: ChatTurn
        do {
            turn = try await sender(persona, lines)
        } catch {
            messages.removeAll { $0.id == mine.id }
            errorMessage = error.localizedDescription
            return false
        }

        if turn.serious {
            messages.append(ChatMessage(kind: .serious(turn.coach.comment), text: turn.coach.comment))
            hasEnded = true
            return true
        }

        messages.append(ChatMessage(kind: .coach(turn.coach), text: turn.coach.comment))

        let replies = turn.replies.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if replies.isEmpty {
            markRead(mine.id)
        }
        for (index, reply) in replies.enumerated() {
            if index == 0 { markRead(mine.id) }
            try? await Task.sleep(for: replyDelay)
            messages.append(ChatMessage(kind: .him, text: reply))
        }

        if turn.ended || remaining == 0 {
            hasEnded = true
        }
        return true
    }

    func end() {
        hasEnded = true
    }

    func loadSummary() async {
        guard summary == nil, !isSummarizing, sentCount > 0 else { return }
        isSummarizing = true
        defer { isSummarizing = false }
        do {
            summary = try await summarizer(persona, lines)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func markRead(_ id: UUID) {
        if let index = messages.firstIndex(where: { $0.id == id }) {
            messages[index].isRead = true
        }
    }
}
