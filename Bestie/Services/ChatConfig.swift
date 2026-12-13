import Foundation

/// Serveradress och app-token för "Träna chatt".
/// Läses från Config/ChatConfig.plist, som skapas lokalt och aldrig checkas in (se server/README.md).
struct ChatConfig: Equatable {
    let serverURL: URL
    let appToken: String

    static let fileName = "ChatConfig"

    static func load(from bundle: Bundle = .main) -> ChatConfig? {
        guard let url = bundle.url(forResource: fileName, withExtension: "plist"),
              let data = try? Data(contentsOf: url) else { return nil }
        return parse(data)
    }

    static func parse(_ data: Data) -> ChatConfig? {
        guard let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let urlString = (plist["ServerURL"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              let token = (plist["AppToken"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !token.isEmpty, !token.contains("DIN-TOKEN"), !urlString.contains("DIN-ADRESS"),
              let url = URL(string: urlString), url.scheme == "https", url.host != nil
        else { return nil }
        return ChatConfig(serverURL: url, appToken: token)
    }
}
