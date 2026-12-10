import SwiftUI

/// Progress boards: everyone's stars side by side, then one child's sticker chart
/// showing which colours and shapes they know. About growth, not beating each other.
struct ProgressBoardView: View {
    @Environment(ProgressStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedID: UUID?

    private var isWide: Bool { sizeClass == .regular }
    private var selected: Player? { store.player(selectedID) ?? store.player(settings.currentPlayerID) ?? store.players.first }

    private static let colourKeys = ColourName.allCases.map(\.itemKey)
    private static let shapeKeys = ShapeName.allCases.map(\.itemKey)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if store.players.isEmpty {
                    ContentUnavailableView(
                        "No players yet",
                        systemImage: "person.crop.circle.badge.plus",
                        description: Text("Add a player on the home screen. Their stars and the colours and shapes they know will show here.")
                    )
                    .padding(.top, 60)
                } else {
                    familyBoard
                    if let selected { chart(for: selected) }
                }
            }
            .padding(.horizontal, isWide ? 40 : 20)
            .padding(.vertical, 24)
            .frame(maxWidth: 1100)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { AdBanner() }
        .navigationTitle("Progress")
    }

    // MARK: Family board

    private var familyBoard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Family stars")
            LazyVGrid(columns: [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 420 : 300), spacing: 14)], spacing: 14) {
                ForEach(store.players) { player in
                    Button {
                        selectedID = player.id
                    } label: {
                        familyCard(player)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(player.accessibilityName)
                    .accessibilityValue(familySummary(player))
                    .accessibilityHint("Show their sticker chart")
                    .accessibilityAddTraits(player.id == selected?.id ? .isSelected : [])
                }
            }
        }
    }

    private func weekStart() -> Date {
        Calendar.current.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
    }

    private func familySummary(_ player: Player) -> String {
        let total = store.totalStars(for: player.id)
        let week = store.stars(for: player.id, since: weekStart())
        let colours = store.masteredCount(player: player.id, keys: Self.colourKeys)
        let shapes = store.masteredCount(player: player.id, keys: Self.shapeKeys)
        return "\(total) stars, \(week) this week. Knows \(colours) of \(Self.colourKeys.count) colours and \(shapes) of \(Self.shapeKeys.count) shapes."
    }

    private func familyCard(_ player: Player) -> some View {
        let isSelected = player.id == selected?.id
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                AvatarView(player: player, size: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(player.name)
                        .font(Theme.rounded(.title3, weight: .bold))
                        .foregroundStyle(Theme.ink)
                    Label("\(store.totalStars(for: player.id)) stars", systemImage: "star.fill")
                        .font(Theme.rounded(.headline, weight: .semibold))
                        .foregroundStyle(Theme.syrup)
                    Text("\(store.stars(for: player.id, since: weekStart())) this week")
                        .font(Theme.rounded(.subheadline))
                        .foregroundStyle(Theme.inkSoft)
                }
                Spacer(minLength: 0)
            }
            knownBar("Colours", known: store.masteredCount(player: player.id, keys: Self.colourKeys), of: Self.colourKeys.count)
            knownBar("Shapes", known: store.masteredCount(player: player.id, keys: Self.shapeKeys), of: Self.shapeKeys.count)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(isSelected ? Theme.maple : Theme.cardBorder, lineWidth: isSelected ? 3 : 1)
        )
    }

    private func knownBar(_ title: String, known: Int, of total: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(known) of \(total) known")
            }
            .font(Theme.rounded(.subheadline, weight: .medium))
            .foregroundStyle(Theme.inkSoft)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.cardBorder)
                    Capsule().fill(Theme.pine)
                        .frame(width: total == 0 ? 0 : proxy.size.width * CGFloat(known) / CGFloat(total))
                }
            }
            .frame(height: 10)
        }
    }

    // MARK: Sticker chart

    private func chart(for player: Player) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            sectionTitle("\(player.name)'s sticker chart")
            Text("Three stars means they found it first time in at least 4 of their last 5 tries.")
                .font(Theme.rounded(.subheadline))
                .foregroundStyle(Theme.inkSoft)
            stickerGrid(title: "Colours", cards: ColourName.allCases.map { Card(colour: $0, shape: .circle) }, activity: .colours, player: player)
            stickerGrid(title: "Shapes", cards: ShapeName.allCases.map { Card(colour: .blue, shape: $0) }, activity: .shapes, player: player)
            recentRounds(player)
        }
    }

    private func stickerGrid(title: String, cards: [Card], activity: Activity, player: Player) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(Theme.rounded(.headline, weight: .bold))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: isWide ? 110 : 92), spacing: 12)], spacing: 12) {
                ForEach(cards) { card in
                    let key = activity == .colours ? card.colour.itemKey : card.shape.itemKey
                    let stars = store.mastery(player: player.id, item: key)
                    VStack(spacing: 6) {
                        CardArt(card: card)
                            .frame(width: isWide ? 56 : 48)
                            .opacity(store.outcomes(player: player.id, item: key).isEmpty ? 0.4 : 1)
                        Text(card.name(for: activity))
                            .font(Theme.rounded(.subheadline, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        MasteryStars(stars: stars)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity)
                    .card(radius: 18)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(card.name(for: activity))
                    .accessibilityValue("\(stars) of 3 stars, \(MasteryStars.describe(stars))")
                }
            }
        }
    }

    private func recentRounds(_ player: Player) -> some View {
        let rounds = Array(store.rounds(for: player.id).prefix(10))
        return VStack(alignment: .leading, spacing: 10) {
            Text("Recent rounds")
                .font(Theme.rounded(.headline, weight: .bold))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            if rounds.isEmpty {
                Text("No rounds yet.")
                    .font(Theme.rounded(.body))
                    .foregroundStyle(Theme.inkSoft)
            } else {
                VStack(spacing: 0) {
                    ForEach(rounds) { round in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(round.activity.title)
                                    .font(Theme.rounded(.body, weight: .semibold))
                                    .foregroundStyle(Theme.ink)
                                Text("\(round.date.formatted(date: .abbreviated, time: .shortened)) · \(round.choices) pictures")
                                    .font(Theme.rounded(.footnote))
                                    .foregroundStyle(Theme.inkSoft)
                            }
                            Spacer(minLength: 8)
                            Label("\(round.stars)/\(round.total)", systemImage: "star.fill")
                                .font(Theme.rounded(.headline, weight: .bold))
                                .foregroundStyle(Theme.syrup)
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(round.activity.title), \(round.date.formatted(date: .abbreviated, time: .shortened))")
                        .accessibilityValue("\(round.stars) of \(round.total) stars, \(round.choices) pictures")
                        if round.id != rounds.last?.id { Divider().padding(.leading, 16) }
                    }
                }
                .card(radius: 18)
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(Theme.rounded(.title2, weight: .bold))
            .foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }
}
