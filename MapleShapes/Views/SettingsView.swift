import SwiftUI

/// Grown-up settings: players and a handful of game options. Deliberately short.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Player?
    @State private var adding = false

    var body: some View {
        @Bindable var settings = settings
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
                    Picker("Pictures to choose from", selection: $settings.choiceSetting) {
                        ForEach(AppSettings.choiceOptions, id: \.self) { value in
                            Text(AppSettings.choiceLabel(value)).tag(value)
                        }
                    }
                    Picker("Pictures in a round", selection: $settings.roundLength) {
                        ForEach(AppSettings.roundLengthOptions, id: \.self) { Text("\($0)").tag($0) }
                    }
                } header: {
                    Text("Game")
                } footer: {
                    Text("“Grow with my child” starts with 2 pictures, adds one after 3 first-tap finds in a row, and takes one away if they need help twice in a row.")
                }

                Section {
                    Toggle("Slower voice", isOn: $settings.slowVoice)
                    Toggle("Show words", isOn: $settings.showWords)
                } header: {
                    Text("Voice and words")
                } footer: {
                    Text("Show words puts the question and each picture's name on screen, for early readers. For a more natural voice, download an enhanced English voice in Settings › Accessibility › Spoken Content › Voices.")
                }

                Section {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                } footer: {
                    Text("Players and progress stay on this device. The banner on the home and progress screens is a child-safe, non-personalised ad; ads never appear during a round.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(item: $editing) { PlayerEditor(existing: $0) }
            .sheet(isPresented: $adding) { PlayerEditor(existing: nil) }
        }
    }
}
