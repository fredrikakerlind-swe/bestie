import SwiftUI

/// Visas bara om något är fel i JSON-filerna, så att den som redigerat dem ser vad som behöver rättas.
struct ContentProblemsBanner: View {
    let problems: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Fel i innehållsfilerna", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
            ForEach(problems, id: \.self) { problem in
                Text("• \(problem)").font(.footnote)
            }
        }
        .foregroundStyle(.white)
        .card(Color.orange)
    }
}
