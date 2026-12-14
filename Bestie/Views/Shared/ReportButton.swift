import SwiftUI
import UIKit

/// Rapportering av olämpliga AI-svar. Användaren skickar själv ett förifyllt mejl:
/// bara AI-svaret följer med, aldrig det hon själv skrivit, och inget sparas eller skickas automatiskt.
enum AIReport {
    /// Byts till en egen adress för appen innan den släpps för fler.
    static let email = "f.akerlind@gmail.com"

    static func body(place: String, reply: String, ageGroup: AgeGroup?, appVersion: String) -> String {
        """
        Jag vill rapportera ett AI-svar i Läst 23:47 som var olämpligt.

        Var: \(place)
        AI-svaret:
        \(reply)

        Åldersgrupp: \(ageGroup?.rawValue ?? "okänd")
        Appversion: \(appVersion)

        Vad var fel? (skriv gärna några ord)

        """
    }

    static func mailURL(place: String, reply: String, ageGroup: AgeGroup?, appVersion: String = currentVersion) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = email
        components.queryItems = [
            URLQueryItem(name: "subject", value: "Rapport: olämpligt AI-svar"),
            URLQueryItem(name: "body", value: body(place: place, reply: reply, ageGroup: ageGroup, appVersion: appVersion)),
        ]
        return components.url
    }

    static var currentVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}

/// "Det här var olämpligt": öppnar ett förifyllt mejl. Finns ingen mejlapp kopieras rapporten i stället.
struct ReportButton: View {
    let place: String
    let reply: String
    var compact = false
    @Environment(AgeStore.self) private var age: AgeStore?
    @Environment(\.openURL) private var openURL
    @State private var showCopied = false

    var body: some View {
        Button(role: .destructive) {
            report()
        } label: {
            if compact {
                Label("Rapportera", systemImage: "flag")
            } else {
                Label("Det här var olämpligt", systemImage: "flag")
            }
        }
        .alert("Rapporten är kopierad", isPresented: $showCopied) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Det finns ingen mejlapp. Klistra in texten i ett mejl till \(AIReport.email).")
        }
    }

    private func report() {
        guard let url = AIReport.mailURL(place: place, reply: reply, ageGroup: age?.group) else { return }
        openURL(url) { accepted in
            if !accepted {
                UIPasteboard.general.string = AIReport.body(
                    place: place, reply: reply, ageGroup: age?.group, appVersion: AIReport.currentVersion
                )
                showCopied = true
            }
        }
    }
}

/// Fast etikett som visar att det är en AI. Krävs av Anthropic för appar med AI-chatt.
struct AIDisclosureLabel: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "sparkles")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.calmInk)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.calm, in: Capsule())
    }
}
