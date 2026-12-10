import SwiftUI

/// Free exploring, no questions: tap any colour or shape to see it big and hear its name.
struct LearnView: View {
    let activity: Activity

    @Environment(Speaker.self) private var speaker
    @Environment(AppSettings.self) private var settings
    @Environment(Unlock.self) private var unlock
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selected: Card?

    private var isWide: Bool { sizeClass == .regular }

    /// Colours shown as circles; shapes cycle through colours so shape, not colour, is the point.
    private let cards: [Card]

    init(activity: Activity) {
        self.activity = activity
        if activity == .shapes {
            let palette: [ColourName] = [.red, .blue, .green, .orange, .purple, .yellow, .pink, .brown]
            cards = ShapeName.allCases.enumerated().map { Card(colour: palette[$0.offset % palette.count], shape: $0.element) }
        } else {
            cards = ColourName.allCases.map { Card(colour: $0, shape: .circle) }
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let landscape = proxy.size.width > proxy.size.height
            let layout = landscape ? AnyLayout(HStackLayout(spacing: 28)) : AnyLayout(VStackLayout(spacing: 20))
            layout {
                feature
                    .frame(maxWidth: landscape ? proxy.size.width * 0.42 : .infinity,
                           maxHeight: landscape ? .infinity : proxy.size.height * 0.36)
                ScrollView {
                    LazyVGrid(columns: columns(landscape: landscape), spacing: 16) {
                        ForEach(cards) { card in
                            tile(card)
                        }
                    }
                    .padding(4)
                }
            }
            .padding(isWide ? 32 : 16)
        }
        .background(Theme.paper.ignoresSafeArea())
        .navigationTitle("Learn \(activity.title.lowercased())")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { speaker.slow = settings.options(unlocked: unlock.isUnlocked).slowVoice }
        .onDisappear { speaker.stop() }
    }

    /// Four across in a wide landscape window so every picture fits without scrolling.
    private func columns(landscape: Bool) -> [GridItem] {
        if landscape && isWide { return Array(repeating: GridItem(.flexible(), spacing: 16), count: 4) }
        return [GridItem(.adaptive(minimum: isWide ? 150 : 96), spacing: 16)]
    }

    private func name(_ card: Card) -> String { card.name(for: activity) }

    private func line(for card: Card) -> String {
        switch activity {
        case .shapes: "\(card.shape.word.capitalized). \(card.shape.fact)"
        default: "\(card.colour.word.capitalized), \(card.colour.example)."
        }
    }

    private var feature: some View {
        VStack(spacing: 12) {
            if let selected {
                CardArt(card: selected)
                    .padding(12)
                    .id(selected.id)
                    .transition(reduceMotion ? .opacity : .scale.combined(with: .opacity))
                Text(name(selected))
                    .font(Theme.rounded(isWide ? .largeTitle : .title, weight: .heavy))
                    .foregroundStyle(Theme.ink)
            } else {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: isWide ? 72 : 52, weight: .bold))
                    .foregroundStyle(Theme.maple)
                    .accessibilityHidden(true)
                Text("Tap a picture to hear its name")
                    .font(Theme.rounded(.title3, weight: .semibold))
                    .foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(16)
        .card(radius: 28)
        .accessibilityElement(children: .combine)
    }

    private func tile(_ card: Card) -> some View {
        Button {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : .spring(response: 0.35, dampingFraction: 0.65)) {
                selected = card
            }
            speaker.say(line(for: card))
        } label: {
            VStack(spacing: 6) {
                CardArt(card: card)
                    .padding(isWide ? 18 : 12)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(selected?.id == card.id ? Theme.maple : Theme.cardBorder,
                                          lineWidth: selected?.id == card.id ? 4 : 1.5)
                    )
                Text(name(card))
                    .font(Theme.rounded(.headline, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(name(card))
        .accessibilityHint("Hear about \(name(card))")
        .accessibilityAddTraits(selected?.id == card.id ? .isSelected : [])
    }
}
