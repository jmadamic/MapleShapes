import SwiftUI

/// End of a round: every picture was found, so it's always a win. Stars mark first-tap finds.
struct ResultsView: View {
    let session: RoundSession
    let player: Player?
    let playAgain: () -> Void
    let goHome: () -> Void

    @Environment(Speaker.self) private var speaker
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var revealed = false

    private var isWide: Bool { sizeClass == .regular }

    private var headline: String {
        if session.stars == session.total { return "Every one first time!" }
        return "You found them all!"
    }

    private var spokenSummary: String {
        let name = player.map { ", \($0.name)" } ?? ""
        let stars = session.stars == 1 ? "1 star" : "\(session.stars) stars"
        if session.stars == session.total { return "Wow\(name)! You found every one on the first try. \(stars)!" }
        return "Well done\(name)! You found them all. You got \(stars)!"
    }

    var body: some View {
        GeometryReader { proxy in
        ScrollView {
            VStack(spacing: isWide ? 32 : 24) {
                if let player {
                    AvatarView(player: player, size: isWide ? 120 : 96)
                }
                Text(headline)
                    .font(Theme.rounded(isWide ? .largeTitle : .title, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                starRow
                    .scaleEffect(revealed || reduceMotion ? 1 : 0.6)
                    .opacity(revealed || reduceMotion ? 1 : 0)

                Text(session.stars == 1 ? "1 star" : "\(session.stars) stars")
                    .font(Theme.rounded(.title2, weight: .bold))
                    .foregroundStyle(Theme.syrup)

                if player == nil {
                    Text("Add a player on the home screen to keep stars and progress.")
                        .font(Theme.rounded(.body))
                        .foregroundStyle(Theme.inkSoft)
                        .multilineTextAlignment(.center)
                } else if session.lastLevelChange > 0 || session.choiceCount > 2 {
                    Text("Ready for \(session.choiceCount) pictures next time.")
                        .font(Theme.rounded(.body, weight: .medium))
                        .foregroundStyle(Theme.inkSoft)
                        .opacity(session.grows ? 1 : 0)
                }

                buttons
            }
            .padding(isWide ? 40 : 24)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity, minHeight: proxy.size.height)
        }
        }
        .onAppear {
            speaker.say(spokenSummary)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.15)) { revealed = true }
        }
    }

    private var starRow: some View {
        let size: CGFloat = isWide ? (session.total > 10 ? 44 : 60) : (session.total > 10 ? 28 : 34)
        // Fixed columns so the row is centred; long rounds wrap onto a second row.
        let wraps = session.total > (isWide ? 10 : 5)
        let perRow = wraps ? Int(ceil(Double(session.total) / 2)) : session.total
        let columns = Array(repeating: GridItem(.fixed(size + 6), spacing: 6), count: max(perRow, 1))
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(Array(session.firstTries.enumerated()), id: \.offset) { _, firstTry in
                Image(systemName: firstTry ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(firstTry ? Theme.syrup : Theme.inkSoft.opacity(0.5))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(session.stars) of \(session.total) found on the first try")
    }

    private var buttons: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 14))
            : AnyLayout(HStackLayout(spacing: 16))
        return layout {
            Button(action: playAgain) {
                Label("Play again", systemImage: "arrow.clockwise")
            }
            .buttonStyle(ChunkyButtonStyle())
            .keyboardShortcut(.defaultAction)

            Button(action: goHome) {
                Label("Home", systemImage: "house.fill")
            }
            .buttonStyle(ChunkyButtonStyle(fill: Theme.card, foreground: Theme.ink))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.cardBorder))
        }
        .frame(maxWidth: 560)
    }
}
