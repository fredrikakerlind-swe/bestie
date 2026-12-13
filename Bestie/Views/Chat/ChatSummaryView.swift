import SwiftUI

/// Bästisens sammanfattning efter ett pass.
struct ChatSummaryView: View {
    let session: ChatSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let summary = session.summary {
                        content(summary)
                    } else if session.isSummarizing {
                        ProgressView("Bästisen tänker…")
                            .padding(.top, 80)
                    } else {
                        ContentUnavailableView {
                            Label("Ingen dom än", systemImage: "sparkles")
                        } description: {
                            Text(session.errorMessage ?? "Något gick fel.")
                        } actions: {
                            Button("Försök igen") { Task { await session.loadSummary() } }
                        }
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Bästisens dom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Klar") { dismiss() }
                }
            }
        }
        .task { await session.loadSummary() }
    }

    @ViewBuilder
    private func content(_ summary: ChatSummary) -> some View {
        VStack(spacing: 4) {
            Text("\(summary.score)/10")
                .font(.system(size: 72, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.accent)
            Text("Självrespekt-mätaren")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 12)

        Text(summary.verdict)
            .font(.title3.weight(.bold))
            .multilineTextAlignment(.center)

        if !summary.good.isEmpty {
            list("Det här gjorde du bra", icon: "checkmark", tint: Theme.greenFlag, items: summary.good, color: Theme.mint)
        }
        if !summary.practice.isEmpty {
            list("Det här kan du träna på", icon: "arrow.up.right", tint: Theme.accent, items: summary.practice, color: Theme.peach)
        }
    }

    private func list(_ title: String, icon: String, tint: Color, items: [String], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: icon)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(tint)
                    Text(item)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .card(color)
    }
}
