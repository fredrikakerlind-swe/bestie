import XCTest
@testable import Bestie

@MainActor
final class ChatSessionTests: XCTestCase {
    private let persona = ChatPersona(id: "dryg", name: "Den dryge", emoji: "😒", description: "d", opening: "o")

    private func turn(_ replies: [String], grade: CoachNote.Grade = .green, serious: Bool = false, ended: Bool = false) -> ChatTurn {
        ChatTurn(replies: replies, coach: CoachNote(grade: grade, comment: "kommentar"), serious: serious, ended: ended)
    }

    private func session(
        sender: @escaping ChatSession.Sender,
        summarizer: @escaping ChatSession.Summarizer = { _, _ in ChatSummary(score: 7, good: ["a"], practice: [], verdict: "v") }
    ) -> ChatSession {
        ChatSession(persona: persona, sender: sender, summarizer: summarizer, replyDelay: .zero)
    }

    func testSendAddsHerMessageCoachAndReplies() async {
        var received: [ChatService.Line] = []
        let chat = session { _, lines in
            received = lines
            return self.turn(["haha", "ok"])
        }
        let ok = await chat.send("  hej!  ")
        XCTAssertTrue(ok)
        XCTAssertEqual(received, [ChatService.Line(role: "user", text: "hej!")])
        XCTAssertEqual(chat.messages.map(\.text), ["hej!", "kommentar", "haha", "ok"])
        XCTAssertTrue(chat.messages[0].isRead)
        XCTAssertEqual(chat.sentCount, 1)
        XCTAssertFalse(chat.isWaiting)
    }

    func testCoachCommentsAreNotSentToServer() async {
        var received: [ChatService.Line] = []
        let chat = session { _, lines in
            received = lines
            return self.turn(["svar"])
        }
        await chat.send("ett")
        await chat.send("två")
        XCTAssertEqual(received.map(\.role), ["user", "assistant", "user"])
        XCTAssertEqual(received.map(\.text), ["ett", "svar", "två"])
    }

    func testEmptyRepliesMeansLeftOnRead() async {
        let chat = session { _, _ in self.turn([]) }
        await chat.send("hallå")
        XCTAssertEqual(chat.messages.count, 2)
        XCTAssertTrue(chat.messages[0].isRead)
    }

    func testFailureRemovesMessageAndShowsError() async {
        let chat = session { _, _ in throw ChatService.ChatError.network }
        let ok = await chat.send("hej")
        XCTAssertFalse(ok)
        XCTAssertTrue(chat.messages.isEmpty)
        XCTAssertNotNil(chat.errorMessage)
    }

    func testSeriousEndsChatWithoutReplies() async {
        let chat = session { _, _ in self.turn(["ska inte synas"], serious: true) }
        await chat.send("något allvarligt")
        XCTAssertTrue(chat.hasEnded)
        XCTAssertFalse(chat.canSend)
        XCTAssertFalse(chat.messages.contains { $0.kind == .him })
        if case .serious = chat.messages.last?.kind {} else { XCTFail("Ska sluta med allvarsrutan") }
    }

    func testEndedFlagEndsChat() async {
        let chat = session { _, _ in self.turn(["hej då"], ended: true) }
        await chat.send("hej då")
        XCTAssertTrue(chat.hasEnded)
    }

    func testMessageLimit() async {
        let chat = session { _, _ in self.turn(["ok"]) }
        for i in 0..<ChatSession.maxMessages {
            let ok = await chat.send("meddelande \(i)")
            XCTAssertTrue(ok)
        }
        XCTAssertEqual(chat.remaining, 0)
        XCTAssertTrue(chat.hasEnded)
        let extra = await chat.send("ett till")
        XCTAssertFalse(extra)
    }

    func testBlankMessageIsIgnored() async {
        let chat = session { _, _ in XCTFail("Ska inte anropas"); return self.turn([]) }
        let ok = await chat.send("   \n")
        XCTAssertFalse(ok)
        XCTAssertTrue(chat.messages.isEmpty)
    }

    func testSummaryLoadsOnce() async {
        var calls = 0
        let chat = session(sender: { _, _ in self.turn(["ok"]) }, summarizer: { _, _ in
            calls += 1
            return ChatSummary(score: 8, good: ["rak"], practice: [], verdict: "Snyggt")
        })
        await chat.loadSummary()
        XCTAssertNil(chat.summary, "Ingen sammanfattning innan hon skrivit något")
        await chat.send("hej")
        await chat.loadSummary()
        await chat.loadSummary()
        XCTAssertEqual(chat.summary?.score, 8)
        XCTAssertEqual(calls, 1)
    }
}

final class ChatServiceTests: XCTestCase {
    private func plist(_ url: String, _ token: String) -> Data {
        try! PropertyListSerialization.data(
            fromPropertyList: ["ServerURL": url, "AppToken": token], format: .xml, options: 0
        )
    }

    func testConfigParsing() {
        let config = ChatConfig.parse(plist("https://bestie-chat.example.workers.dev", " abc123 \n"))
        XCTAssertEqual(config?.serverURL.host, "bestie-chat.example.workers.dev")
        XCTAssertEqual(config?.appToken, "abc123")
    }

    func testConfigRejectsPlaceholdersAndHttp() {
        XCTAssertNil(ChatConfig.parse(plist("https://x.workers.dev", "DIN-TOKEN")))
        XCTAssertNil(ChatConfig.parse(plist("https://x.workers.dev", "")))
        XCTAssertNil(ChatConfig.parse(plist("http://x.workers.dev", "abc")))
        XCTAssertNil(ChatConfig.parse(plist("https://DIN-ADRESS", "abc")))
        XCTAssertNil(ChatConfig.parse(Data("inte en plist".utf8)))
    }

    func testRequestHasTokenAndJSONBody() throws {
        let service = ChatService(config: ChatConfig(serverURL: URL(string: "https://x.workers.dev")!, appToken: "hemlig"))
        let payload = ChatService.Payload(persona: "dryg", messages: [.init(role: "user", text: "hej")])
        let request = try service.makeRequest(path: "chat", payload: payload)
        XCTAssertEqual(request.url?.absoluteString, "https://x.workers.dev/chat")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-app-token"), "hemlig")
        let body = try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: Any]
        XCTAssertEqual(body["persona"] as? String, "dryg")
        let messages = body["messages"] as! [[String: String]]
        XCTAssertEqual(messages, [["role": "user", "text": "hej"]])
    }

    func testDecodesServerResponses() throws {
        let turnJSON = #"{"svar":["inget speciellt","kanske gamear"],"coach":{"betyg":"gron","kommentar":"Snyggt!"},"allvar":false,"slut":false}"#
        let turn = try JSONDecoder().decode(ChatTurn.self, from: Data(turnJSON.utf8))
        XCTAssertEqual(turn.replies, ["inget speciellt", "kanske gamear"])
        XCTAssertEqual(turn.coach.grade, .green)

        let summaryJSON = #"{"poang":8,"bra":["rak"],"trana":[],"dom":"Snyggt"}"#
        let summary = try JSONDecoder().decode(ChatSummary.self, from: Data(summaryJSON.utf8))
        XCTAssertEqual(summary.score, 8)
    }

    func testBundledPersonasMatchServer() {
        // Måste matcha nycklarna i server/src/personas.ts.
        let serverIDs: Set = ["dryg", "upptagen", "spoket", "sent", "bergochdal", "schysst"]
        XCTAssertEqual(Set(ContentStore().personas.map(\.id)), serverIDs)
    }

    func testJudgePayloadHasClockAndTrimmedDraft() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Stockholm")!
        let date = calendar.date(from: DateComponents(year: 2026, month: 5, day: 16, hour: 1, minute: 7))!
        let payload = ChatService.judgePayload(draft: "  varför svarar du inte  \n", at: date, calendar: calendar)
        XCTAssertEqual(payload.klockan, "01:07")
        XCTAssertEqual(payload.utkast, "varför svarar du inte")
    }

    func testJudgePayloadIsCappedAtServerLimit() {
        let long = String(repeating: "å", count: 1500)
        let payload = ChatService.judgePayload(draft: long, at: .now)
        XCTAssertEqual(payload.utkast.count, ChatService.maxDraftLength)
    }

    func testDecodesDraftReview() throws {
        let withSuggestion = #"{"ton":"skicka_inte","dom":"Nej.","forslag":"hej! ses vi på lördag?","allvar":false}"#
        let review = try JSONDecoder().decode(DraftReview.self, from: Data(withSuggestion.utf8))
        XCTAssertEqual(review.tone, .dontSend)
        XCTAssertEqual(review.suggestion, "hej! ses vi på lördag?")

        let noSuggestion = #"{"ton":"skicka","dom":"Kör!","forslag":null,"allvar":false}"#
        XCTAssertNil(try JSONDecoder().decode(DraftReview.self, from: Data(noSuggestion.utf8)).suggestion)
    }

    func testJudgeRequestGoesToJudgePath() throws {
        let service = ChatService(config: ChatConfig(serverURL: URL(string: "https://x.workers.dev")!, appToken: "t"))
        let request = try service.makeRequest(path: "judge", payload: ChatService.JudgePayload(utkast: "hej", klockan: "12:00"))
        XCTAssertEqual(request.url?.path, "/judge")
        let body = try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: String]
        XCTAssertEqual(body, ["utkast": "hej", "klockan": "12:00"])
    }
}
