import SwiftUI

/// The grown-up purchase sheet. A parental gate (a written sum to type the answer to)
/// comes first, so a child can't reach the purchase or the App Store on their own.
struct UpgradeView: View {
    @Environment(Unlock.self) private var unlock
    @Environment(\.dismiss) private var dismiss
    @State private var passedGate = false

    var body: some View {
        NavigationStack {
            Group {
                if passedGate {
                    offer
                } else {
                    ParentalGate { passedGate = true }
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Not now") { dismiss() } }
            }
        }
        .onChange(of: unlock.isUnlocked) { _, unlocked in
            if unlocked { dismiss() }
        }
        .onDisappear { unlock.clearStatus() }
    }

    private var offer: some View {
        ScrollView {
            VStack(spacing: 24) {
                HStack(spacing: 10) {
                    CardArt(card: Card(colour: .green, shape: .triangle)).frame(width: 56)
                    CardArt(card: Card(colour: .blue, shape: .square)).frame(width: 56)
                    CardArt(card: Card(colour: .purple, shape: .heart)).frame(width: 56)
                }
                .accessibilityHidden(true)

                VStack(spacing: 8) {
                    Text("Unlock everything")
                        .font(Theme.rounded(.largeTitle, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                    Text("Colours is free to try. One payment unlocks the rest, and the settings, for every child on this device.")
                        .font(Theme.rounded(.body))
                        .foregroundStyle(Theme.inkSoft)
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 14) {
                    feature("Shapes", detail: "8 shapes: circle, square, triangle, star, heart and more")
                    feature("Colours & Shapes", detail: "\u{201C}Can you find the blue square?\u{201D}")
                    feature("Learn shapes", detail: "Tap a shape to hear its name and a fact")
                    feature("Your settings", detail: "Choose how many pictures, round length, voice speed and words on screen")
                    feature("No ads, no subscription", detail: "Pay once. Shared with your family through Family Sharing")
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()

                statusMessage

                VStack(spacing: 12) {
                    Button {
                        Task { await unlock.purchase() }
                    } label: {
                        if unlock.status == .working {
                            ProgressView().tint(Theme.onMaple)
                        } else {
                            Text(unlock.price.map { "Unlock for \($0)" } ?? "Unlock everything")
                        }
                    }
                    .buttonStyle(ChunkyButtonStyle())
                    .disabled(unlock.status == .working)

                    Button("Restore purchases") {
                        Task { await unlock.restore() }
                    }
                    .font(Theme.rounded(.headline, weight: .semibold))
                    .foregroundStyle(Theme.maple)
                    .frame(minHeight: 44)
                    .disabled(unlock.status == .working)
                }
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .task { await unlock.loadProduct() }
    }

    @ViewBuilder private var statusMessage: some View {
        switch unlock.status {
        case .pending:
            Label("Waiting for approval. Everything unlocks as soon as it's approved.", systemImage: "hourglass")
                .font(Theme.rounded(.subheadline, weight: .semibold))
                .foregroundStyle(Theme.syrup)
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.circle")
                .font(Theme.rounded(.subheadline, weight: .semibold))
                .foregroundStyle(Theme.wrong)
        default:
            EmptyView()
        }
    }

    private func feature(_ title: String, detail: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.correct)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.rounded(.headline, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(Theme.rounded(.subheadline))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Apple's Kids Category asks for a gate before purchases and links out of the app:
/// a task a young child can't do. Here, a written multiplication typed as a number.
struct ParentalGate: View {
    let passed: () -> Void

    @State private var question = ParentalGate.makeQuestion()
    @State private var answer = ""
    @State private var wrong = false
    @FocusState private var focused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 44, weight: .bold))
                    .foregroundStyle(Theme.maple)
                    .accessibilityHidden(true)
                Text("For grown-ups")
                    .font(Theme.rounded(.largeTitle, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                Text("To continue, type the answer.")
                    .font(Theme.rounded(.body))
                    .foregroundStyle(Theme.inkSoft)
                Text("\(question.a) × \(question.b) = ?")
                    .font(Theme.rounded(.largeTitle, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityLabel("\(question.a) times \(question.b)")
                TextField("Answer", text: $answer)
                    .keyboardType(.numberPad)
                    .font(Theme.rounded(.title, weight: .bold))
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 12)
                    .frame(maxWidth: 220)
                    .card(radius: 16)
                    .focused($focused)
                    .onSubmit(check)
                    .accessibilityLabel("Answer")
                if wrong {
                    Text("Not quite. Here's a new one.")
                        .font(Theme.rounded(.subheadline, weight: .semibold))
                        .foregroundStyle(Theme.wrong)
                }
                Button("Continue", action: check)
                    .buttonStyle(ChunkyButtonStyle())
                    .frame(maxWidth: 320)
                    .disabled(answer.isEmpty)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .onAppear { focused = true }
    }

    private func check() {
        if Int(answer) == question.a * question.b {
            passed()
        } else {
            wrong = true
            answer = ""
            question = Self.makeQuestion()
        }
    }

    static func makeQuestion() -> (a: Int, b: Int) {
        (Int.random(in: 12...19), Int.random(in: 3...9))
    }
}
