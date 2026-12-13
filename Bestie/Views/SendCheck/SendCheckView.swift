import SwiftUI

/// Fliken "Ska jag skicka det?". Utkastet finns bara i minnet, sparas aldrig och töms när man lämnar fliken.
struct SendCheckView: View {
    @Environment(ContentStore.self) private var content
    @Environment(\.scenePhase) private var scenePhase
    @State private var draft = ""
    @State private var verdict: MessageJudge.Verdict?
    @FocusState private var editorFocused: Bool

    private var judge: MessageJudge { MessageJudge(texts: content.judgeTexts) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Klistra in eller skriv ditt utkast. Bästisen säger vad hon tycker innan du gör något du ångrar.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    editor

                    Button(action: evaluate) {
                        Label("Ska jag skicka det?", systemImage: "sparkles")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .controlSize(.large)
                    .disabled(draft.isBlank)

                    if let verdict {
                        VerdictCard(verdict: verdict)
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }

                    Label("Texten sparas aldrig och lämnar aldrig din telefon.", systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
                .padding()
                .animation(.spring(duration: 0.35), value: verdict)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle("Ska jag skicka?")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Klar") { editorFocused = false }
                }
            }
            .sensoryFeedback(trigger: verdict) { _, new in
                guard let new else { return nil }
                return new.rule == .encouraging ? .success : .warning
            }
        }
        .onDisappear(perform: clear)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { clear() }
        }
        .onChange(of: draft) { _, _ in verdict = nil }
    }

    private var editor: some View {
        VStack(alignment: .trailing, spacing: 6) {
            ZStack(alignment: .topLeading) {
                if draft.isEmpty {
                    Text("Hej! Jag tänkte bara...")
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8)
                        .padding(.leading, 5)
                }
                TextEditor(text: $draft)
                    .focused($editorFocused)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 140)
                    .autocorrectionDisabled(false)
            }
            HStack {
                if !draft.isEmpty {
                    Button("Rensa", role: .destructive, action: clear)
                        .font(.footnote)
                }
                Spacer()
                Text("\(draft.trimmingCharacters(in: .whitespacesAndNewlines).count)/\(MessageJudge.maxLength)")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(
                        draft.trimmingCharacters(in: .whitespacesAndNewlines).count > MessageJudge.maxLength
                            ? Theme.redFlag : .secondary
                    )
            }
        }
        .card()
    }

    private func evaluate() {
        editorFocused = false
        verdict = judge.judge(draft)
    }

    private func clear() {
        draft = ""
        verdict = nil
    }
}

struct VerdictCard: View {
    let verdict: MessageJudge.Verdict

    private var isGo: Bool { verdict.rule == .encouraging }

    private var heading: String {
        switch verdict.rule {
        case .accusing: "Stopp."
        case .lateNight: "Klockan, bästis."
        case .tooLong: "Hmm."
        case .tooManyMarks: "Oj."
        case .encouraging: "Kör!"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(heading, systemImage: isGo ? "checkmark.seal.fill" : "hand.raised.fill")
                .font(.headline)
                .foregroundStyle(isGo ? Theme.greenFlag : Theme.redFlag)
            Text(verdict.text)
                .font(.title2.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .card(isGo ? Theme.mint : Theme.peach)
    }
}

#Preview {
    SendCheckView()
        .environment(ContentStore())
}
