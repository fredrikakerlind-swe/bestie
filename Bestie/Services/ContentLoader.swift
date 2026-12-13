import Foundation

/// Fel när en innehållsfil inte går att läsa. Meddelandena är skrivna så att
/// den som redigerat JSON-filerna ska kunna hitta felet utan att kunna Swift.
enum ContentError: LocalizedError, Equatable {
    case missingFile(String)
    case invalidJSON(file: String, detail: String)

    var errorDescription: String? {
        switch self {
        case .missingFile(let file):
            return "Hittar inte filen \(file).json i appen."
        case .invalidJSON(let file, let detail):
            return "Fel i \(file).json: \(detail)"
        }
    }
}

/// Läser JSON-filerna i Content/ från appens bundle.
struct ContentLoader {
    var bundle: Bundle = .main

    func load<T: Decodable>(_ type: T.Type, from file: String) throws -> T {
        guard let url = bundle.url(forResource: file, withExtension: "json") else {
            throw ContentError.missingFile(file)
        }
        let data = try Data(contentsOf: url)
        return try Self.decode(type, from: data, file: file)
    }

    static func decode<T: Decodable>(_ type: T.Type, from data: Data, file: String) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch let error as DecodingError {
            throw ContentError.invalidJSON(file: file, detail: describe(error))
        }
    }

    /// Gör om Swifts avkodningsfel till begriplig svenska.
    static func describe(_ error: DecodingError) -> String {
        func path(_ keys: [CodingKey]) -> String {
            let parts = keys.map { key -> String in
                if let index = key.intValue { return "post nr \(index + 1)" }
                return "\"\(key.stringValue)\""
            }
            return parts.isEmpty ? "filens början" : parts.joined(separator: " → ")
        }
        switch error {
        case .keyNotFound(let key, let context):
            return "fältet \"\(key.stringValue)\" saknas i \(path(context.codingPath))."
        case .valueNotFound(_, let context):
            return "ett värde saknas vid \(path(context.codingPath))."
        case .typeMismatch(_, let context):
            return "fel sorts värde vid \(path(context.codingPath)). Kolla citattecken och [ ]."
        case .dataCorrupted(let context):
            if context.codingPath.isEmpty {
                return "filen är inte giltig JSON. Ofta beror det på ett saknat eller extra kommatecken, eller ett citattecken som inte stängts."
            }
            return "ogiltigt värde vid \(path(context.codingPath)). Kolla stavningen (t.ex. \"rod\"/\"gron\")."
        @unknown default:
            return error.localizedDescription
        }
    }
}
