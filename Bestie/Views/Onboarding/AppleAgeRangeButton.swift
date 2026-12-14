import SwiftUI
#if canImport(DeclaredAgeRange)
import DeclaredAgeRange
#endif

/// Apples åldersintyg (Declared Age Range, iOS 26+). För barn i Familjedelning är åldern bekräftad
/// av en förälder. Appen får bara ett intervall (gränser vid 13, 15 och 18), aldrig födelsedatum.
///
/// Kräver att funktionen "Declared Age Range" är tillagd under Signing & Capabilities i Xcode.
/// Utan den misslyckas frågan och användaren väljer födelseår i stället.
@available(iOS 26.0, *)
struct AppleAgeRangeButton: View {
    let onResult: (AgeGroup) -> Void
    @State private var message: String?
    @State private var isAsking = false

    #if canImport(DeclaredAgeRange)
    @Environment(\.requestAgeRange) private var requestAgeRange
    #endif

    var body: some View {
        #if canImport(DeclaredAgeRange)
        VStack(alignment: .leading, spacing: 6) {
            Button {
                Task { await ask() }
            } label: {
                Label("Använd åldern från Apple", systemImage: "apple.logo")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(isAsking)

            if let message {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        #else
        EmptyView()
        #endif
    }

    #if canImport(DeclaredAgeRange)
    private func ask() async {
        isAsking = true
        defer { isAsking = false }
        do {
            let response = try await requestAgeRange(ageGates: 13, 15, 18)
            switch response {
            case .sharing(let range):
                if let group = AgeGroup.from(lowerBound: range.lowerBound, upperBound: range.upperBound) {
                    onResult(group)
                } else {
                    message = "Apple kunde inte säga din ålder. Välj födelseår i stället."
                }
            case .declinedSharing:
                message = "Okej! Välj födelseår i stället."
            @unknown default:
                message = "Välj födelseår i stället."
            }
        } catch {
            message = "Det gick inte att fråga Apple. Välj födelseår i stället."
        }
    }
    #endif
}
