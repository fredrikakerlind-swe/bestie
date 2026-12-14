import Foundation

/// Pratar med chat-servern. Inget sparas: konversationen finns bara i minnet medan chatten är öppen.
struct ChatService {
    struct Line: Codable, Hashable {
        let role: String
        let text: String
    }

    struct Payload: Codable {
        let persona: String
        let messages: [Line]
    }

    struct JudgePayload: Codable {
        let utkast: String
        let klockan: String
    }

    static let maxDraftLength = 1000

    enum ChatError: LocalizedError, Equatable {
        case notConfigured
        case server(String)
        case network

        var errorDescription: String? {
            switch self {
            case .notConfigured: "Chatten är inte inställd än. Se server/README.md."
            case .server(let message): message
            case .network: "Ingen kontakt med servern. Kolla att du har internet och testa igen."
            }
        }
    }

    private struct ErrorBody: Decodable {
        let fel: String
    }

    let config: ChatConfig
    var session: URLSession = .shared

    func send(persona: ChatPersona, lines: [Line]) async throws -> ChatTurn {
        try await post(path: "chat", payload: Payload(persona: persona.id, messages: lines))
    }

    func summary(persona: ChatPersona, lines: [Line]) async throws -> ChatSummary {
        try await post(path: "summary", payload: Payload(persona: persona.id, messages: lines))
    }

    /// Skickar ett utkast för bedömning. Utkastet skickas en gång och sparas ingenstans.
    func review(draft: String, at date: Date = .now) async throws -> DraftReview {
        try await post(path: "judge", payload: Self.judgePayload(draft: draft, at: date))
    }

    static func judgePayload(draft: String, at date: Date, calendar: Calendar = .current) -> JudgePayload {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let clock = String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
        let text = String(draft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxDraftLength))
        return JudgePayload(utkast: text, klockan: clock)
    }

    func makeRequest<P: Encodable>(path: String, payload: P) throws -> URLRequest {
        var request = URLRequest(url: config.serverURL.appendingPathComponent(path))
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(config.appToken, forHTTPHeaderField: "x-app-token")
        request.httpBody = try JSONEncoder().encode(payload)
        return request
    }

    private func post<T: Decodable, P: Encodable>(path: String, payload: P) async throws -> T {
        let request = try makeRequest(path: path, payload: payload)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw ChatError.network
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.fel
            throw ChatError.server(message ?? "Något gick fel (\(status)). Testa igen.")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw ChatError.server("Konstigt svar från servern. Testa igen.")
        }
    }
}
