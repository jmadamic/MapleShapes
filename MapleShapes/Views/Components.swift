import SwiftUI

/// A player's animal in a circle: how pre-readers find themselves.
struct AvatarView: View {
    let player: Player
    var size: CGFloat = 88
    var isSelected = false

    var body: some View {
        Text(player.animal)
            .font(.system(size: size * 0.55))
            .frame(width: size, height: size)
            .background(Theme.card, in: Circle())
            .overlay(
                Circle().strokeBorder(isSelected ? Theme.maple : Theme.cardBorder, lineWidth: isSelected ? max(3, size * 0.05) : 1.5)
            )
            .overlay(alignment: .bottomTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: size * 0.28, weight: .bold))
                        .foregroundStyle(Theme.onMaple, Theme.maple)
                        .background(Theme.onMaple, in: Circle().inset(by: size * 0.03))
                }
            }
            .accessibilityHidden(true)
    }
}

/// A grown-up control: it acts only after being held for a moment, so small fingers
/// don't leave a round or open settings by accident. A quick tap shows a reminder.
/// VoiceOver and Switch Control users get it straight away through the default action.
struct HoldButton<Label: View>: View {
    let accessibilityLabel: String
    var holdHint = "Hold to leave"
    var duration: Double = 0.8
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    @State private var progress: CGFloat = 0
    @State private var showHint = false
    @State private var hintTask: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        label()
            .frame(minWidth: 56, minHeight: 56)
            .contentShape(Circle())
            .overlay {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Theme.maple, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 56, height: 56)
                    .allowsHitTesting(false)
            }
            .overlay(alignment: .bottom) {
                if showHint {
                    Text(holdHint)
                        .font(Theme.rounded(.footnote, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .fixedSize()
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Theme.card, in: Capsule())
                        .overlay(Capsule().strokeBorder(Theme.cardBorder))
                        .offset(y: 40)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }
            }
            .onLongPressGesture(minimumDuration: duration) {
                progress = 0
                action()
            } onPressingChanged: { pressing in
                if pressing {
                    withAnimation(.linear(duration: duration)) { progress = 1 }
                } else {
                    withAnimation(.easeOut(duration: 0.2)) { progress = 0 }
                    flashHint()
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }

    private func flashHint() {
        hintTask?.cancel()
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { showHint = true }
        hintTask = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.3)) { showHint = false }
        }
    }
}

/// 0–3 little stars for how well a colour or shape is known.
struct MasteryStars: View {
    let stars: Int
    var size: CGFloat = 14

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < stars ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < stars ? Theme.syrup : Theme.inkSoft.opacity(0.6))
            }
        }
        .accessibilityHidden(true)
    }

    static func describe(_ stars: Int) -> String {
        switch stars {
        case 3: "knows it"
        case 2: "nearly there"
        case 1: "learning"
        default: "just starting"
        }
    }
}

/// Lets a grown-up add or edit a player: a name, and an animal the child can recognise.
struct PlayerEditor: View {
    @Environment(ProgressStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    /// nil adds a new player.
    let existing: Player?

    @State private var name = ""
    @State private var animal = Player.animals[0]
    @State private var confirmingReset = false
    @State private var confirmingDelete = false
    @FocusState private var nameFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                        .focused($nameFocused)
                        .submitLabel(.done)
                        .font(Theme.rounded(.title3, weight: .semibold))
                }
                Section {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 12) {
                        ForEach(Player.animals, id: \.self) { a in
                            Button {
                                animal = a
                            } label: {
                                Text(a)
                                    .font(.system(size: 40))
                                    .frame(width: 72, height: 72)
                                    .background(animal == a ? Theme.maple.opacity(0.14) : Theme.card, in: Circle())
                                    .overlay(Circle().strokeBorder(animal == a ? Theme.maple : Theme.cardBorder, lineWidth: animal == a ? 3 : 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Player.animalNames[a] ?? "animal")
                            .accessibilityAddTraits(animal == a ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 6)
                } header: {
                    Text("Animal")
                } footer: {
                    Text("Little ones find themselves by their animal, so pick one they'll remember.")
                }
                if let existing {
                    Section {
                        Button("Reset stars and progress", role: .destructive) { confirmingReset = true }
                        Button("Remove player", role: .destructive) { confirmingDelete = true }
                    }
                    .confirmationDialog("Reset \(existing.name)'s progress?", isPresented: $confirmingReset, titleVisibility: .visible) {
                        Button("Reset progress", role: .destructive) { store.resetProgress(for: existing.id) }
                    } message: {
                        Text("Stars, rounds and what they know start again. This can't be undone.")
                    }
                    .confirmationDialog("Remove \(existing.name)?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                        Button("Remove player", role: .destructive) {
                            store.deletePlayer(existing.id)
                            if settings.currentPlayerID == existing.id { settings.currentPlayerID = store.players.first?.id }
                            dismiss()
                        }
                    } message: {
                        Text("Their stars and progress are deleted from this device. This can't be undone.")
                    }
                }
            }
            .navigationTitle(existing == nil ? "Add a player" : "Edit player")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(existing == nil ? "Add" : "Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    animal = existing.animal
                } else {
                    // Suggest an animal nobody has yet.
                    let used = Set(store.players.map(\.animal))
                    animal = Player.animals.first { !used.contains($0) } ?? Player.animals[0]
                    nameFocused = true
                }
            }
        }
    }

    private func save() {
        if var player = existing {
            player.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            player.animal = animal
            store.updatePlayer(player)
        } else {
            let player = store.addPlayer(name: name, animal: animal)
            settings.currentPlayerID = player.id
        }
        dismiss()
    }
}

/// Shrinks a touch when pressed, unless Reduce Motion is on.
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}
