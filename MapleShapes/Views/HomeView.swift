import SwiftUI

struct RoundLaunch: Identifiable {
    let id = UUID()
    let activity: Activity
}

struct HomeView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(ProgressStore.self) private var store
    @Environment(Speaker.self) private var speaker
    @Environment(Unlock.self) private var unlock
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var launch: RoundLaunch?
    @State private var addingPlayer = false
    @State private var showingSettings = false
    @State private var showingUpgrade = false
    @ScaledMetric(relativeTo: .largeTitle) private var logoSize: CGFloat = 48

    private var isWide: Bool { sizeClass == .regular }
    private var current: Player? { store.player(settings.currentPlayerID) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: isWide ? 36 : 28) {
                    header
                    playerSection
                    playSection
                    learnSection
                }
                .padding(.horizontal, isWide ? 40 : 20)
                .padding(.vertical, isWide ? 32 : 20)
                .frame(maxWidth: 1100)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        ProgressBoardView()
                    } label: {
                        Label("Progress", systemImage: "star.square.on.square")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HoldButton(accessibilityLabel: "Grown-up settings", holdHint: "Hold for settings") {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Theme.maple)
                    }
                }
            }
            .fullScreenCover(item: $launch) { launch in
                GameView(activity: launch.activity)
            }
            .sheet(isPresented: $addingPlayer) { PlayerEditor(existing: nil) }
            .sheet(isPresented: $showingSettings) { SettingsView() }
            .sheet(isPresented: $showingUpgrade) { UpgradeView() }
            .onAppear(perform: fixCurrentPlayer)
        }
    }

    private func fixCurrentPlayer() {
        if current == nil { settings.currentPlayerID = store.players.first?.id }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image("Logo")
                .resizable()
                .interpolation(.high)
                .frame(width: logoSize, height: logoSize)
                .clipShape(RoundedRectangle(cornerRadius: logoSize * 0.225, style: .continuous))
                .accessibilityHidden(true)
            Text("Shapes & Colours")
                .font(Theme.rounded(.largeTitle, weight: .heavy))
                .foregroundStyle(Theme.ink)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Maple Shapes and Colours")
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: Players

    private var playerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Who's playing?")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: isWide ? 20 : 14) {
                    ForEach(store.players) { player in
                        Button {
                            settings.currentPlayerID = player.id
                            speaker.say("Hi \(player.name)!")
                        } label: {
                            VStack(spacing: 6) {
                                AvatarView(player: player, size: isWide ? 104 : 84, isSelected: player.id == current?.id)
                                Text(player.name)
                                    .font(Theme.rounded(.headline, weight: .semibold))
                                    .foregroundStyle(Theme.ink)
                                    .lineLimit(1)
                            }
                            .frame(minWidth: isWide ? 112 : 90)
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityLabel(player.accessibilityName)
                        .accessibilityAddTraits(player.id == current?.id ? .isSelected : [])
                    }
                    Button {
                        addingPlayer = true
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: isWide ? 36 : 30, weight: .bold))
                                .foregroundStyle(Theme.maple)
                                .frame(width: isWide ? 104 : 84, height: isWide ? 104 : 84)
                                .background(Theme.maple.opacity(0.1), in: Circle())
                                .overlay(Circle().strokeBorder(Theme.maple.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
                            Text(store.players.isEmpty ? "Add player" : "Add")
                                .font(Theme.rounded(.headline, weight: .semibold))
                                .foregroundStyle(Theme.inkSoft)
                        }
                        .frame(minWidth: isWide ? 112 : 90)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Add a player")
                }
                .padding(.vertical, 4)
            }
            if store.players.isEmpty {
                Text("Add each child so their stars and progress are kept.")
                    .font(Theme.rounded(.subheadline))
                    .foregroundStyle(Theme.inkSoft)
            }
        }
    }

    // MARK: Activities

    private var gridColumns: [GridItem] {
        let minimum: CGFloat = dynamicTypeSize.isAccessibilitySize ? 420 : (isWide ? 280 : 300)
        return [GridItem(.adaptive(minimum: minimum), spacing: 16)]
    }

    private var playSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Play")
            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach(Activity.allCases) { activity in
                    let locked = !unlock.isAvailable(activity)
                    Button {
                        if locked { askGrownUp(activity) } else { launch = RoundLaunch(activity: activity) }
                    } label: {
                        ActivityCard(activity: activity, footnote: footnote(for: activity), isWide: isWide, locked: locked)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel("Play \(activity.title)")
                    .accessibilityValue(locked ? "Locked" : (footnote(for: activity) ?? ""))
                    .accessibilityHint(locked ? "Opens the unlock screen for grown-ups" : "")
                }
            }
        }
    }

    /// A locked activity says why out loud (the child may not read) and opens the grown-up sheet,
    /// which starts with the parental gate.
    private func askGrownUp(_ activity: Activity) {
        speaker.say("Ask a grown-up to unlock \(activity.title).")
        showingUpgrade = true
    }

    private func footnote(for activity: Activity) -> String? {
        guard let current else { return nil }
        let stars = store.rounds(for: current.id).filter { $0.activity == activity }.reduce(0) { $0 + $1.stars }
        return stars == 0 ? nil : "\(stars) stars"
    }

    private var learnSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Learn")
            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach([Activity.colours, .shapes]) { activity in
                    if unlock.isAvailable(activity) {
                        NavigationLink {
                            LearnView(activity: activity)
                        } label: {
                            LearnCard(activity: activity, isWide: isWide, locked: false)
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityLabel("Learn \(activity.title)")
                        .accessibilityHint("Tap any picture to hear its name")
                    } else {
                        Button {
                            askGrownUp(activity)
                        } label: {
                            LearnCard(activity: activity, isWide: isWide, locked: true)
                        }
                        .buttonStyle(PressableStyle())
                        .accessibilityLabel("Learn \(activity.title)")
                        .accessibilityValue("Locked")
                        .accessibilityHint("Opens the unlock screen for grown-ups")
                    }
                }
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

/// The three sample pictures on each activity card show what the round asks for.
private func samples(for activity: Activity) -> [Card] {
    switch activity {
    case .colours: [Card(colour: .red, shape: .circle), Card(colour: .yellow, shape: .circle), Card(colour: .blue, shape: .circle)]
    case .shapes: [Card(colour: .green, shape: .triangle), Card(colour: .green, shape: .square), Card(colour: .green, shape: .star)]
    case .both: [Card(colour: .purple, shape: .heart), Card(colour: .orange, shape: .diamond), Card(colour: .blue, shape: .oval)]
    }
}

private struct ActivityCard: View {
    let activity: Activity
    let footnote: String?
    let isWide: Bool
    let locked: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: isWide ? 14 : 10) {
                ForEach(samples(for: activity)) { card in
                    CardArt(card: card).frame(maxWidth: isWide ? 84 : 64)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Theme.paper, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

            HStack(alignment: .firstTextBaseline) {
                Text(activity.title)
                    .font(Theme.rounded(.title2, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Image(systemName: locked ? "lock.circle.fill" : "play.circle.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Theme.onMaple, locked ? Theme.inkSoft : Theme.maple)
                    .accessibilityHidden(true)
            }
            if let footnote {
                Label(footnote, systemImage: "star.fill")
                    .font(Theme.rounded(.subheadline, weight: .semibold))
                    .foregroundStyle(Theme.syrup)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(radius: 26)
        .contentShape(Rectangle())
    }
}

private struct LearnCard: View {
    let activity: Activity
    let isWide: Bool
    let locked: Bool

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "ear.fill")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Theme.pine)
                .frame(width: 60, height: 60)
                .background(Theme.pine.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(activity.title)
                    .font(Theme.rounded(.title3, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text("Tap to hear the names")
                    .font(Theme.rounded(.subheadline))
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer(minLength: 8)
            if locked {
                Image(systemName: "lock.circle.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.onMaple, Theme.inkSoft)
                    .accessibilityHidden(true)
            }
            CardArt(card: samples(for: activity)[0]).frame(width: 48)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(radius: 22)
        .contentShape(Rectangle())
    }
}
