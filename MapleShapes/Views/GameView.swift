import SwiftUI
import UIKit

/// A round: the voice asks for a picture, the child taps it. No clock, no score on screen,
/// and a wrong tap only sets that picture aside and asks again.
struct GameView: View {
    let activity: Activity

    @Environment(AppSettings.self) private var settings
    @Environment(ProgressStore.self) private var store
    @Environment(Speaker.self) private var speaker
    @Environment(Unlock.self) private var unlock
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @State private var session: RoundSession?
    @State private var foundID: UUID?
    @State private var advanceTask: Task<Void, Never>?
    @State private var praiseVariant = 0

    private var player: Player? { store.player(settings.currentPlayerID) }
    private var isWide: Bool { sizeClass == .regular }
    private var options: AppSettings.GameOptions { settings.options(unlocked: unlock.isUnlocked) }
    /// Words show when a grown-up turns them on (full version), or always when the device
    /// asks not to rely on colour alone, free or not.
    private var showWords: Bool { options.showWords || differentiateWithoutColor }

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            if let session {
                if session.phase == .finished {
                    ResultsView(session: session, player: player, playAgain: startRound, goHome: leave)
                        .transition(.opacity)
                } else {
                    playing(session)
                }
            }
        }
        .onAppear { if session == nil { startRound() } }
        .onDisappear {
            advanceTask?.cancel()
            speaker.stop()
        }
    }

    private func startRound() {
        advanceTask?.cancel()
        foundID = nil
        let id = player?.id
        let options = self.options
        let grows = options.growsAutomatically
        let choices = grows ? (id.map { store.level(player: $0, activity: activity) } ?? 2) : options.choiceSetting
        let new = RoundSession(activity: activity, total: options.roundLength, choiceCount: choices,
                               grows: grows, store: id == nil ? nil : store, playerID: id)
        session = new
        speaker.slow = options.slowVoice
        ask(new.prompt, after: 0.4)
    }

    private func leave() {
        advanceTask?.cancel()
        speaker.stop()
        dismiss()
    }

    private func ask(_ prompt: Prompt, after delay: Double = 0) {
        let text = prompt.question
        Task {
            if delay > 0 { try? await Task.sleep(for: .seconds(delay)) }
            speaker.say(text)
        }
    }

    // MARK: Playing

    private func playing(_ session: RoundSession) -> some View {
        VStack(spacing: isWide ? 20 : 12) {
            topBar(session)
            promptBar(session)
            ChoiceGrid(
                session: session,
                foundID: foundID,
                showWords: showWords,
                isWide: isWide,
                onTap: { handleTap($0, in: session) }
            )
        }
        .padding(.horizontal, isWide ? 32 : 16)
        .padding(.vertical, isWide ? 20 : 12)
    }

    private func topBar(_ session: RoundSession) -> some View {
        HStack(spacing: isWide ? 12 : 8) {
            HoldButton(accessibilityLabel: "Leave round", holdHint: "Hold to leave", action: leave) {
                Image(systemName: "xmark")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.inkSoft)
                    .frame(width: 48, height: 48)
                    .background(Theme.card, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.cardBorder))
            }
            Spacer(minLength: 0)
            ProgressTrail(total: session.total, firstTries: session.firstTries, current: session.index, isWide: isWide)
                .layoutPriority(1)
            Spacer(minLength: 0)
            if let player {
                AvatarView(player: player, size: 52)
                    .frame(width: 56, height: 56)
            } else {
                Color.clear.frame(width: 56, height: 56)
            }
        }
    }

    private func promptBar(_ session: RoundSession) -> some View {
        Button {
            speaker.say(session.prompt.question)
        } label: {
            HStack(spacing: 16) {
                Image(systemName: speaker.isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                    .font(.system(size: isWide ? 36 : 28, weight: .bold))
                    .foregroundStyle(Theme.onMaple)
                    .frame(width: isWide ? 84 : 64, height: isWide ? 84 : 64)
                    .background(Theme.maple, in: Circle())
                    .symbolEffect(.variableColor.iterative, isActive: speaker.isSpeaking && !reduceMotion)
                if showWords {
                    Text(session.prompt.question)
                        .font(Theme.rounded(isWide ? .largeTitle : .title2, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .minimumScaleFactor(0.6)
                }
            }
            .frame(minHeight: 64)
        }
        .buttonStyle(PressableStyle())
        .keyboardShortcut(.space, modifiers: [])
        .accessibilityLabel("Hear it again")
        .accessibilityValue(session.prompt.question)
    }

    private func handleTap(_ card: Card, in session: RoundSession) {
        let prompt = session.prompt
        switch session.tap(card) {
        case .correct:
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            praiseVariant += 1
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.55)) {
                foundID = card.id
            }
            let praise = prompt.praise(variant: praiseVariant)
            speaker.say(praise)
            advanceTask = Task {
                // Let the praise finish, then a pause, before the next pictures and question.
                await speaker.finished(minimum: 1.4, text: praise)
                try? await Task.sleep(for: .seconds(0.8))
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 0.25)) {
                    foundID = nil
                    session.advance()
                }
                if session.phase == .asking { ask(session.prompt, after: 0.6) }
            }
        case .wrong:
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            speaker.say(prompt.gentleRetry(picked: card))
        case .ignored:
            break
        }
    }
}

/// One dot per picture in the round: a star for found first time, a filled dot otherwise.
private struct ProgressTrail: View {
    let total: Int
    let firstTries: [Bool]
    let current: Int
    let isWide: Bool

    var body: some View {
        // Shrinks the dots until the trail fits beside the close button and avatar
        // (15 dots on a small iPhone would otherwise push the whole screen wider).
        let preferred: CGFloat = isWide ? (total > 10 ? 22 : 26) : 16
        ViewThatFits(in: .horizontal) {
            trail(size: preferred, spacing: isWide ? 8 : 3)
            trail(size: preferred * 0.75, spacing: 2)
            trail(size: preferred * 0.55, spacing: 1)
            trail(size: preferred * 0.4, spacing: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Picture \(min(current + 1, total)) of \(total)")
        .accessibilityValue("\(firstTries.filter { $0 }.count) stars so far")
    }

    private func trail(size: CGFloat, spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            ForEach(0..<total, id: \.self) { i in
                Group {
                    if i < firstTries.count {
                        Image(systemName: firstTries[i] ? "star.fill" : "circle.fill")
                            .foregroundStyle(firstTries[i] ? Theme.syrup : Theme.pine)
                    } else if i == current {
                        Image(systemName: "circle.circle")
                            .foregroundStyle(Theme.maple)
                    } else {
                        Image(systemName: "circle")
                            .foregroundStyle(Theme.cardBorder)
                    }
                }
                .font(.system(size: size, weight: .bold))
            }
        }
    }
}

/// The pictures, laid out as large as the space allows.
private struct ChoiceGrid: View {
    let session: RoundSession
    let foundID: UUID?
    let showWords: Bool
    let isWide: Bool
    let onTap: (Card) -> Void

    var body: some View {
        GeometryReader { proxy in
            let cards = session.prompt.choices
            let spacing: CGFloat = isWide ? 24 : 14
            let layout = Self.bestLayout(count: cards.count, in: proxy.size, spacing: spacing, labelHeight: showWords ? 44 : 0)
            let rows = stride(from: 0, to: cards.count, by: layout.columns).map { Array(cards[$0..<min($0 + layout.columns, cards.count)]) }
            VStack(spacing: spacing) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: spacing) {
                        ForEach(row) { card in
                            let number = (cards.firstIndex(of: card) ?? 0) + 1
                            ChoiceTile(
                                card: card,
                                name: card.name(for: session.activity),
                                number: number,
                                state: state(of: card),
                                showWord: showWords,
                                side: layout.side
                            ) { onTap(card) }
                        }
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .id(session.index)
        // The old pictures leave at once and the new ones fade in, so the two sets never overlap.
        .transition(.asymmetric(insertion: .opacity, removal: .identity))
    }

    private func state(of card: Card) -> ChoiceTile.TileState {
        if foundID == card.id { return .found }
        if foundID != nil { return .resting }
        if session.ruledOut.contains(card.id) { return .ruledOut }
        if session.showHint && card.id == session.prompt.target.id { return .hint }
        return .normal
    }

    /// Picks the column count that gives the biggest square tiles.
    static func bestLayout(count: Int, in size: CGSize, spacing: CGFloat, labelHeight: CGFloat) -> (columns: Int, side: CGFloat) {
        var best = (columns: 1, side: CGFloat(0))
        for columns in 1...max(count, 1) {
            let rows = Int(ceil(Double(count) / Double(columns)))
            let w = (size.width - spacing * CGFloat(columns - 1)) / CGFloat(columns)
            let h = (size.height - spacing * CGFloat(rows - 1)) / CGFloat(rows) - labelHeight
            let side = min(w, h, 460)
            // On a tie, prefer more columns: pictures side by side are easier to compare.
            if side >= best.side { best = (columns, side) }
        }
        return (best.columns, max(best.side, 60))
    }
}

private struct ChoiceTile: View {
    enum TileState { case normal, ruledOut, hint, found, resting }

    let card: Card
    let name: String
    let number: Int
    let state: TileState
    let showWord: Bool
    let side: CGFloat
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                CardArt(card: card)
                    .padding(side * 0.14)
                    .frame(width: side, height: side)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: side * 0.16, style: .continuous))
                    .overlay(border)
                    .overlay(alignment: .topTrailing) {
                        if state == .found {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: max(28, side * 0.2), weight: .bold))
                                .foregroundStyle(.white, Theme.correct)
                                .padding(side * 0.04)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                if showWord {
                    Text(name)
                        .font(Theme.rounded(.title2, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(height: 38)
                }
            }
            .opacity(state == .ruledOut ? 0.28 : (state == .resting ? 0.35 : 1))
            .scaleEffect(state == .found && !reduceMotion ? 1.06 : 1)
        }
        .buttonStyle(PressableStyle())
        .disabled(state == .ruledOut)
        .optionalShortcut(number <= 9 ? KeyEquivalent(Character("\(number)")) : nil)
        .accessibilityLabel(name)
        .accessibilityHint(state == .hint ? "This is the one" : "")
        .accessibilityValue(state == .ruledOut ? "Not this one" : (state == .found ? "Found it" : ""))
        .onChange(of: state, initial: true) { _, new in
            pulse = false
            if new == .hint && !reduceMotion {
                withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { pulse = true }
            }
        }
    }

    @ViewBuilder private var border: some View {
        let shape = RoundedRectangle(cornerRadius: side * 0.16, style: .continuous)
        switch state {
        case .found:
            shape.strokeBorder(Theme.correct, lineWidth: max(5, side * 0.035))
        case .hint:
            shape.strokeBorder(Theme.syrup, lineWidth: reduceMotion ? max(7, side * 0.045) : (pulse ? max(9, side * 0.055) : max(4, side * 0.025)))
                .overlay(alignment: .topLeading) {
                    Image(systemName: "sparkles")
                        .font(.system(size: max(22, side * 0.14), weight: .bold))
                        .foregroundStyle(Theme.syrup)
                        .padding(side * 0.05)
                }
        default:
            shape.strokeBorder(Theme.cardBorder, lineWidth: 1.5)
        }
    }
}

private extension View {
    @ViewBuilder func optionalShortcut(_ key: KeyEquivalent?) -> some View {
        if let key { keyboardShortcut(key, modifiers: []) } else { self }
    }
}
