import SwiftUI
import UIKit

/// Fliken "Ska jag skicka det?". Utkastet finns bara i minnet, sparas aldrig och töms när man lämnar fliken.
struct SendCheckView: View {
    @Environment(ContentStore.self) private var content
    @Environment(ContextStore.self) private var memory
    @Environment(AgeStore.self) private var age: AgeStore?
    @Environment(\.scenePhase) private var scenePhase
    @State private var draft = ""
    @State private var verdict: MessageJudge.Verdict?
    @State private var review: DraftReview?
    @State private var isReviewing = false
    @State private var reviewError: String?
    @State private var showJudgeConsent = false
    @State private var showContextEditor = false
    @State private var currentLogID: UUID?
    @AppStorage("judgeConsent") private var hasJudgeConsent = false
    @FocusState private var editorFocused: Bool

    private let config = ChatConfig.load()

    private var judge: MessageJudge { MessageJudge(texts: content.judgeTexts) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Klistra in eller skriv ditt utkast. Bästisen säger vad hon tycker innan du gör något du ångrar.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if config != nil {
                        ContextCard { showContextEditor = true }
                    }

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

                        if config != nil, age?.group?.allowsAskBestie ?? true {
                            aiSection
                        }

                        if FeelingBadContent.shouldOffer(for: memory.pattern()) {
                            FeelingBadOffer()
                        }
                    }

                    VStack(spacing: 6) {
                        Label("Texten sparas aldrig. Snabbdomen ovan görs helt på telefonen.", systemImage: "lock.fill")
                        if config != nil {
                            Text("\"Fråga bästisen på riktigt\" skickar utkastet en gång till en AI (Claude). Det sparas ingenstans.")
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .padding()
                .animation(.spring(duration: 0.35), value: verdict)
                .animation(.spring(duration: 0.35), value: review)
                .animation(.spring(duration: 0.35), value: isReviewing)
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
        .onChange(of: draft) { _, _ in
            verdict = nil
            review = nil
            reviewError = nil
        }
        .sheet(isPresented: $showContextEditor) {
            ContextEditorView()
        }
        .sheet(isPresented: $showJudgeConsent) {
            JudgeConsentView {
                hasJudgeConsent = true
                showJudgeConsent = false
                askBestie()
            }
            .presentationDetents([.medium, .large])
        }
    }

    @ViewBuilder
    private var aiSection: some View {
        if let review {
            if review.serious {
                SeriousBox(text: review.verdict, topics: [.emergency, .violence, .suicide, .youth])
            } else {
                ReviewCard(review: review, heCanReply: memory.context.lastWriter != .him) { suggestion in
                    draft = suggestion
                } heReplied: {
                    memory.heReplied()
                    self.review = nil
                    askBestie()
                }
                .transition(.scale(scale: 0.9).combined(with: .opacity))
            }
        } else if isReviewing {
            HStack(spacing: 10) {
                ProgressView()
                Text("Bästisen läser…")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        } else {
            VStack(spacing: 6) {
                Button {
                    if hasJudgeConsent {
                        askBestie()
                    } else {
                        showJudgeConsent = true
                    }
                } label: {
                    Label("Fråga bästisen på riktigt", systemImage: "sparkles")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.large)

                if let reviewError {
                    Text(reviewError)
                        .font(.footnote)
                        .foregroundStyle(Theme.redFlag)
                        .multilineTextAlignment(.center)
                }
            }
        }
    }

    private func askBestie() {
        guard let config, !draft.isBlank, !isReviewing else { return }
        let text = draft
        editorFocused = false
        reviewError = nil
        isReviewing = true
        Task {
            defer { isReviewing = false }
            do {
                let logID = currentLogID
                let result = try await ChatService(config: config, ageGroup: age?.group).review(
                    draft: text,
                    context: memory.context,
                    pattern: memory.pattern(excluding: logID)
                )
                if let logID { memory.setAITone(result.tone, for: logID) }
                // Har hon hunnit ändra texten under tiden gäller svaret inte längre.
                if draft == text { review = result }
            } catch {
                if draft == text { reviewError = error.localizedDescription }
            }
        }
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
        let isNewDraft = verdict == nil
        verdict = judge.judge(draft)
        // Bästisens minne: bara tid och dom loggas, aldrig texten.
        if isNewDraft, let verdict {
            currentLogID = memory.logDraft(rule: verdict.rule)
        }
    }

    private func clear() {
        draft = ""
        verdict = nil
        review = nil
        reviewError = nil
    }
}

/// Bästisens AI-svar, med förslag på bättre formulering.
struct ReviewCard: View {
    let review: DraftReview
    var heCanReply = false
    let useSuggestion: (String) -> Void
    var heReplied: (() -> Void)? = nil
    @State private var copied = false

    private var heading: (String, Color, Color) {
        switch review.tone {
        case .send: ("💚 Skicka!", Theme.greenFlag, Theme.mint)
        case .adjust: ("✏️ Justera lite", Theme.accent, Theme.lavender)
        case .dontSend: ("✋ Skicka inte", Theme.redFlag, Theme.peach)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("BÄSTISEN PÅ RIKTIGT")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Spacer()
                Label("Svar från AI", systemImage: "sparkles")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
            }
            Text(heading.0)
                .font(.title3.weight(.heavy))
                .foregroundStyle(heading.1)
            Text(review.verdict)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            if let suggestion = review.suggestion, !suggestion.isBlank {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Testa hellre:")
                        .font(.subheadline.weight(.semibold))
                    Text(suggestion)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .textSelection(.enabled)
                    HStack {
                        Button(copied ? "Kopierat!" : "Kopiera", systemImage: copied ? "checkmark" : "doc.on.doc") {
                            UIPasteboard.general.string = suggestion
                            copied = true
                        }
                        Spacer()
                        Button("Använd förslaget", systemImage: "arrow.uturn.up") {
                            useSuggestion(suggestion)
                        }
                    }
                    .font(.footnote.weight(.semibold))
                    .sensoryFeedback(.success, trigger: copied)
                }
            }

            if heCanReply, review.tone != .send, let heReplied {
                Button(action: heReplied) {
                    Label("Han har svarat nu! Fråga igen", systemImage: "bubble.left.and.text.bubble.right")
                        .font(.footnote.weight(.semibold))
                }
                .padding(.top, 2)
            }

            ReportButton(
                place: "Fråga bästisen",
                reply: [review.verdict, review.suggestion].compactMap { $0 }.joined(separator: "\n\nFörslag: "),
                compact: true
            )
            .font(.caption)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .card(heading.2)
    }
}

/// Visas första gången man frågar bästisen på riktigt.
struct JudgeConsentView: View {
    let accept: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Fråga bästisen på riktigt")
                    .font(.title.bold())
                Label {
                    Text("Ditt utkast skickas en gång till en AI (Claude från Anthropic) som läser det och svarar som din bästis.")
                } icon: {
                    Image(systemName: "network")
                }
                Label {
                    Text("Varken appen eller servern sparar utkastet.")
                } icon: {
                    Image(systemName: "lock")
                }
                Label {
                    Text("Tips: byt ut hans namn och andra personliga detaljer innan du frågar. \"Hej X\" funkar lika bra.")
                } icon: {
                    Image(systemName: "person.crop.circle.badge.xmark")
                }
                Button(action: accept) {
                    Text("Okej, fråga henne!")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .padding(.top, 8)
            }
            .padding(24)
        }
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
        .environment(ContextStore())
        .environment(AgeStore())
}
