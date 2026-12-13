import SwiftUI

/// Fliken "Flaggor": svep vänster för röd flagga, höger för grön.
struct FlagsView: View {
    @Environment(ContentStore.self) private var content
    @State private var game = FlagGame(cards: [])
    @State private var reveal: FlagGame.Answer?
    @State private var swipeCount = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if game.cards.isEmpty {
                    ContentUnavailableView("Inga kort", systemImage: "flag.slash")
                } else if let answer = reveal {
                    RevealView(answer: answer, isLast: game.isFinished) {
                        withAnimation(.spring(duration: 0.35)) { reveal = nil }
                    }
                    .transition(.asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity), removal: .opacity))
                } else if let card = game.current {
                    progress
                    SwipeCard(card: card) { guess in
                        swipeCount += 1
                        withAnimation(.spring(duration: 0.35)) {
                            reveal = game.answer(guess)
                        }
                    }
                    .id(card.id)
                    .transition(.asymmetric(insertion: .scale(scale: 0.85).combined(with: .opacity), removal: .identity))
                    hint
                } else {
                    RoundSummaryView(score: game.score, total: game.cards.count, restart: newRound)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle("Red flag / Green flag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ny runda", systemImage: "arrow.clockwise", action: newRound)
                }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: swipeCount)
            .sensoryFeedback(trigger: reveal) { _, new in
                guard let new else { return nil }
                return new.isCorrect ? .success : .error
            }
        }
        .onAppear {
            if game.cards.isEmpty { newRound() }
        }
    }

    private var progress: some View {
        HStack {
            Text("Kort \(game.position) av \(game.cards.count)")
            Spacer()
            Label("\(game.score)", systemImage: "star.fill")
                .foregroundStyle(Theme.accent)
        }
        .font(.subheadline.weight(.semibold))
    }

    private var hint: some View {
        HStack {
            Label("Röd", systemImage: "arrow.left")
                .foregroundStyle(Theme.redFlag)
            Spacer()
            Text("Svep kortet").foregroundStyle(.secondary)
            Spacer()
            Label("Grön", systemImage: "arrow.right")
                .labelStyle(TrailingIconLabelStyle())
                .foregroundStyle(Theme.greenFlag)
        }
        .font(.footnote.weight(.semibold))
    }

    private func newRound() {
        withAnimation {
            reveal = nil
            game = FlagGame.newRound(from: content.flagCards)
        }
    }
}

/// Kortet som sveps.
struct SwipeCard: View {
    let card: FlagCard
    let onAnswer: (FlagCard.Flag) -> Void

    @State private var offset: CGSize = .zero
    private let threshold: CGFloat = 110

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            Text(card.behavior)
                .font(.title.weight(.bold))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            HStack(spacing: 16) {
                answerButton(.red)
                answerButton(.green)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: 460)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .overlay(alignment: .topLeading) { stamp("RÖD FLAGGA 🚩", color: Theme.redFlag, angle: -12, visible: offset.width < -20) }
        .overlay(alignment: .topTrailing) { stamp("GRÖN FLAGGA 💚", color: Theme.greenFlag, angle: 12, visible: offset.width > 20) }
        .overlay {
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .strokeBorder(borderColor, lineWidth: 4)
        }
        .shadow(color: .black.opacity(0.1), radius: 16, y: 6)
        .offset(x: offset.width, y: offset.height * 0.2)
        .rotationEffect(.degrees(Double(offset.width) / 20))
        .gesture(
            DragGesture()
                .onChanged { offset = $0.translation }
                .onEnded { value in
                    if value.translation.width < -threshold {
                        fling(.red)
                    } else if value.translation.width > threshold {
                        fling(.green)
                    } else {
                        withAnimation(.spring) { offset = .zero }
                    }
                }
        )
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: "Röd flagga") { onAnswer(.red) }
        .accessibilityAction(named: "Grön flagga") { onAnswer(.green) }
    }

    private var borderColor: Color {
        let strength = min(abs(offset.width) / threshold, 1)
        let base = offset.width < 0 ? Theme.redFlag : Theme.greenFlag
        return base.opacity(strength)
    }

    private func stamp(_ text: String, color: Color, angle: Double, visible: Bool) -> some View {
        Text(text)
            .font(.headline.weight(.heavy))
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .foregroundStyle(color)
            .overlay(Capsule().strokeBorder(color, lineWidth: 3))
            .rotationEffect(.degrees(angle))
            .padding(20)
            .opacity(visible ? min(abs(offset.width) / threshold, 1) : 0)
    }

    private func answerButton(_ flag: FlagCard.Flag) -> some View {
        let isRed = flag == .red
        return Button {
            fling(flag)
        } label: {
            Text(isRed ? "🚩 Röd" : "💚 Grön")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background((isRed ? Theme.redFlag : Theme.greenFlag).opacity(0.15), in: Capsule())
                .foregroundStyle(isRed ? Theme.redFlag : Theme.greenFlag)
        }
        .buttonStyle(.plain)
    }

    private func fling(_ flag: FlagCard.Flag) {
        withAnimation(.easeIn(duration: 0.2)) {
            offset = CGSize(width: flag == .red ? -600 : 600, height: 40)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            onAnswer(flag)
        }
    }
}

/// Förklaringen efter ett svep.
struct RevealView: View {
    let answer: FlagGame.Answer
    let isLast: Bool
    let next: () -> Void

    private var card: FlagCard { answer.card }
    private var flagColor: Color { card.flag == .red ? Theme.redFlag : Theme.greenFlag }

    private var heading: String {
        if card.isSerious {
            return answer.isCorrect ? "Precis. Röd flagga." : "Det här är en röd flagga."
        }
        if answer.isCorrect {
            let options = ["Rätt!", "Snyggt!", "Exakt.", "Bästis-radarn funkar!"]
            return options[card.id.utf8.reduce(0) { $0 + Int($1) } % options.count]
        }
        return card.flag == .red ? "Nja… det där är rött." : "Nja… det där är faktiskt grönt!"
    }

    var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 0)
            Text(card.flag == .red ? "🚩" : "💚")
                .font(.system(size: 64))
            Text(heading)
                .font(.title.weight(.heavy))
                .foregroundStyle(card.isSerious ? Theme.calmInk : flagColor)
                .multilineTextAlignment(.center)
            Text(card.behavior)
                .font(.headline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if card.isSerious {
                SeriousBox(text: card.explanation)
            } else {
                Text(card.explanation)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .card()
            }
            Spacer(minLength: 0)
            Button(action: next) {
                Text(isLast ? "Se resultat" : "Nästa kort")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
    }
}

struct RoundSummaryView: View {
    let score: Int
    let total: Int
    let restart: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            Text("\(score)/\(total)")
                .font(.system(size: 80, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.accent)
                .contentTransition(.numericText())
            Text(FlagGame.summary(score: score, of: total))
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Spacer()
            Button(action: restart) {
                Label("Spela igen", systemImage: "arrow.clockwise")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
    }
}

struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon
        }
    }
}

#Preview {
    FlagsView()
        .environment(ContentStore())
        .environment(FavoritesStore())
}
