import SwiftUI

/// Grown-up settings: players and a handful of game options. Deliberately short.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(ProgressStore.self) private var store
    @Environment(Unlock.self) private var unlock
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Player?
    @State private var adding = false
    @State private var showingUpgrade = false

    /// Game options are part of the full version: locked, they show the free defaults, greyed out.
    private var locked: Bool { !unlock.isUnlocked }

    private func option<T>(_ keyPath: ReferenceWritableKeyPath<AppSettings, T>, free: T) -> Binding<T> {
        Binding(
            get: { locked ? free : settings[keyPath: keyPath] },
            set: { if !locked { settings[keyPath: keyPath] = $0 } }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Players") {
                    ForEach(store.players) { player in
                        Button {
                            editing = player
                        } label: {
                            HStack(spacing: 12) {
                                AvatarView(player: player, size: 44)
                                Text(player.name)
                                    .font(Theme.rounded(.body, weight: .semibold))
                                    .foregroundStyle(Theme.ink)
                                Spacer()
                                Text("Edit")
                                    .foregroundStyle(Theme.maple)
                            }
                        }
                        .accessibilityLabel("Edit \(player.accessibilityName)")
                    }
                    Button("Add a player", systemImage: "plus.circle.fill") { adding = true }
                }

                Section {
                    if locked {
                        Button("Unlock to change these", systemImage: "lock.fill") { showingUpgrade = true }
                    }
                    Picker("Pictures to choose from", selection: option(\.choiceSetting, free: AppSettings.GameOptions.free.choiceSetting)) {
                        ForEach(AppSettings.choiceOptions, id: \.self) { value in
                            Text(AppSettings.choiceLabel(value)).tag(value)
                        }
                    }
                    .disabled(locked)
                    Picker("Pictures in a round", selection: option(\.roundLength, free: AppSettings.GameOptions.free.roundLength)) {
                        ForEach(AppSettings.roundLengthOptions, id: \.self) { Text("\($0)").tag($0) }
                    }
                    .disabled(locked)
                } header: {
                    Text("Game")
                } footer: {
                    Text("“Grow with my child” starts with 2 pictures, adds one after 3 first-tap finds in a row, and takes one away if they need help twice in a row." + (locked ? " Changing the game and voice settings is part of the full version." : ""))
                }

                Section {
                    Toggle("Slower voice", isOn: option(\.slowVoice, free: AppSettings.GameOptions.free.slowVoice))
                        .disabled(locked)
                    Toggle("Show words", isOn: option(\.showWords, free: AppSettings.GameOptions.free.showWords))
                        .disabled(locked)
                } header: {
                    Text("Voice and words")
                } footer: {
                    Text("Show words puts the question and each picture's name on screen, for early readers. For the most natural voice, download a Premium or Enhanced English voice in iOS Settings › Accessibility › Spoken Content › Voices › English. The app uses it automatically.")
                }

                Section("Full version") {
                    if unlock.isUnlocked {
                        Label("Everything is unlocked", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(Theme.correct)
                    } else {
                        Button("Unlock everything\(unlock.price.map { " (\($0))" } ?? "")", systemImage: "lock.open.fill") {
                            showingUpgrade = true
                        }
                        Button("Restore purchases", systemImage: "arrow.clockwise") { showingUpgrade = true }
                    }
                }

                Section {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                } footer: {
                    Text("Players and progress stay on this device. No ads, no accounts, no tracking. Colours is free; one purchase unlocks the rest.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(item: $editing) { PlayerEditor(existing: $0) }
            .sheet(isPresented: $showingUpgrade) { UpgradeView() }
            .sheet(isPresented: $adding) { PlayerEditor(existing: nil) }
        }
    }
}
