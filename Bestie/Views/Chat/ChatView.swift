import SwiftUI
import UIKit

/// Själva chatten med den påhittade killen.
struct ChatView: View {
    @State var session: ChatSession
    @Environment(AgeStore.self) private var age: AgeStore?
    @Environment(\.openURL) private var openURL
    @State private var reportCopied = false
    @AppStorage("chatShowCoach") private var showCoach = true
    @State private var draft = ""
    @State private var showSummary = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 10) {
                        VStack(spacing: 6) {
                            AIDisclosureLabel(text: "Han är en AI, inte en riktig person")
                            Text("Håll inne på ett svar för att rapportera det om något känns fel.")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 4)

                        Text(session.persona.opening)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 12)

                        ForEach(session.messages) { message in
                            row(for: message)
                                .id(message.id)
                        }

                        if session.isWaiting {
                            TypingBubble()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .id("typing")
                        }

                        if session.hasEnded {
                            endCard.id("end")
                        }
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: session.messages.count) { _, _ in scrollToBottom(proxy) }
                .onChange(of: session.isWaiting) { _, _ in scrollToBottom(proxy) }
                .onChange(of: session.hasEnded) { _, _ in scrollToBottom(proxy) }
            }

            if !session.hasEnded {
                inputBar
            }
        }
        .background(Theme.background)
        .safeAreaInset(edge: .top, spacing: 0) {
            Text("AI-träning · killen är påhittad")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.calmInk)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
                .background(Theme.calm)
        }
        .alert("Rapporten är kopierad", isPresented: $reportCopied) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Det finns ingen mejlapp. Klistra in texten i ett mejl till \(AIReport.email).")
        }
        .navigationTitle("\(session.persona.emoji) \(session.persona.name)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showCoach.toggle()
                } label: {
                    Image(systemName: showCoach ? "person.wave.2.fill" : "person.wave.2")
                }
                .accessibilityLabel(showCoach ? "Dölj bästisen" : "Visa bästisen")

                if !session.hasEnded && session.sentCount > 0 {
                    Button("Avsluta") { session.end() }
                }
            }
        }
        .alert("Hoppsan", isPresented: Binding(
            get: { session.errorMessage != nil },
            set: { if !$0 { session.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(session.errorMessage ?? "")
        }
        .sheet(isPresented: $showSummary) {
            ChatSummaryView(session: session)
                .presentationDetents([.large])
        }
        .sensoryFeedback(.impact(weight: .light), trigger: session.messages.filter { $0.kind == .him }.count)
    }

    @ViewBuilder
    private func row(for message: ChatMessage) -> some View {
        switch message.kind {
        case .her:
            VStack(alignment: .trailing, spacing: 2) {
                Bubble(text: message.text, isMine: true)
                if message.isRead {
                    Text("Läst 23:47")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        case .him:
            Bubble(text: message.text, isMine: false)
                .contextMenu {
                    Button("Rapportera svaret", systemImage: "flag") {
                        report("Träna chatt, killen (\(session.persona.name))", message.text)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
        case .coach(let note):
            if showCoach {
                CoachBubble(note: note)
                    .contextMenu {
                        Button("Rapportera kommentaren", systemImage: "flag") {
                            report("Träna chatt, bästisens kommentar", note.comment)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        case .serious(let text):
            SeriousBox(text: text, topics: [.emergency, .violence, .suicide, .youth])
        }
    }

    private var inputBar: some View {
        VStack(spacing: 4) {
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Skriv till honom…", text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($inputFocused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .disabled(!session.canSend)

                Button(action: send) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                }
                .disabled(!session.canSend || draft.isBlank)
                .accessibilityLabel("Skicka")
            }
            Text("\(session.remaining) meddelanden kvar i passet")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private var endCard: some View {
        VStack(spacing: 12) {
            Text(session.sentCount == 0 ? "Chatten är slut." : "Passet är slut. Hur gick det?")
                .font(.headline)
            if session.sentCount > 0 {
                Button {
                    showSummary = true
                } label: {
                    Label("Se bästisens dom", systemImage: "sparkles")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
            }
        }
        .card(Theme.lavender)
        .padding(.top, 8)
    }

    /// Öppnar ett förifyllt mejl med bara AI-svaret. Utan mejlapp kopieras rapporten i stället.
    private func report(_ place: String, _ reply: String) {
        guard let url = AIReport.mailURL(place: place, reply: reply, ageGroup: age?.group) else { return }
        openURL(url) { accepted in
            if !accepted {
                UIPasteboard.general.string = AIReport.body(
                    place: place, reply: reply, ageGroup: age?.group, appVersion: AIReport.currentVersion
                )
                reportCopied = true
            }
        }
    }

    private func send() {
        let text = draft
        draft = ""
        Task {
            let ok = await session.send(text)
            if !ok && draft.isEmpty { draft = text }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.25)) {
            if session.hasEnded {
                proxy.scrollTo("end", anchor: .bottom)
            } else if session.isWaiting {
                proxy.scrollTo("typing", anchor: .bottom)
            } else if let last = session.messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }
}

struct Bubble: View {
    let text: String
    let isMine: Bool

    var body: some View {
        Text(text)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .foregroundStyle(isMine ? Color.white : Color.primary)
            .background(
                isMine ? Theme.accent : Theme.card,
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .frame(maxWidth: 290, alignment: isMine ? .trailing : .leading)
    }
}

struct CoachBubble: View {
    let note: CoachNote

    private var icon: String {
        switch note.grade {
        case .green: "💚"
        case .yellow: "🟡"
        case .red: "🚩"
        }
    }

    private var color: Color {
        switch note.grade {
        case .green: Theme.mint
        case .yellow: Theme.peach
        case .red: Theme.redFlag.opacity(0.15)
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Text(icon)
            Text(note.comment)
                .font(.footnote.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .frame(maxWidth: 290, alignment: .trailing)
        .accessibilityLabel("Bästisen: \(note.comment)")
    }
}

struct TypingBubble: View {
    @State private var phase = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { index in
                Circle()
                    .frame(width: 7, height: 7)
                    .opacity(phase ? 1 : 0.3)
                    .animation(.easeInOut(duration: 0.5).repeatForever().delay(Double(index) * 0.15), value: phase)
            }
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .onAppear { phase = true }
        .accessibilityLabel("Han skriver")
    }
}
