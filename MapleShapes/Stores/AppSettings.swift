import Foundation
import Observation

/// The few grown-up settings, saved in UserDefaults on this device.
@MainActor @Observable
final class AppSettings {
    /// The player whose stars are being collected. nil = nobody added yet (plays as a guest).
    var currentPlayerID: UUID? {
        didSet { defaults.set(currentPlayerID?.uuidString, forKey: Keys.currentPlayer) }
    }
    /// Pictures on screen: 0 = grow with the child (2 → 3 → 4 → 6), otherwise fixed.
    var choiceSetting: Int { didSet { defaults.set(choiceSetting, forKey: Keys.choices) } }
    /// Pictures asked for in one round.
    var roundLength: Int { didSet { defaults.set(roundLength, forKey: Keys.roundLength) } }
    /// Speak a little slower than normal.
    var slowVoice: Bool { didSet { defaults.set(slowVoice, forKey: Keys.slowVoice) } }
    /// Show the word under each picture and the question as text (for early readers).
    var showWords: Bool { didSet { defaults.set(showWords, forKey: Keys.showWords) } }

    static let choiceOptions = [0, 2, 3, 4, 6]
    static let roundLengthOptions = [5, 10, 15]

    private let defaults: UserDefaults

    private enum Keys {
        static let currentPlayer = "currentPlayer"
        static let choices = "choices"
        static let roundLength = "roundLength"
        static let slowVoice = "slowVoice"
        static let showWords = "showWords"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        currentPlayerID = defaults.string(forKey: Keys.currentPlayer).flatMap(UUID.init(uuidString:))
        let choices = defaults.integer(forKey: Keys.choices)
        choiceSetting = Self.choiceOptions.contains(choices) ? choices : 0
        let length = defaults.integer(forKey: Keys.roundLength)
        roundLength = Self.roundLengthOptions.contains(length) ? length : 10
        slowVoice = defaults.object(forKey: Keys.slowVoice) as? Bool ?? true
        showWords = defaults.bool(forKey: Keys.showWords)
    }

    var growsAutomatically: Bool { choiceSetting == 0 }

    /// The options a round actually uses. Changing them is part of the unlock: the free
    /// version always plays with the defaults, whatever was saved before.
    struct GameOptions: Equatable {
        var choiceSetting = 0
        var roundLength = 10
        var slowVoice = true
        var showWords = false
        var growsAutomatically: Bool { choiceSetting == 0 }
        static let free = GameOptions()
    }

    func options(unlocked: Bool) -> GameOptions {
        guard unlocked else { return .free }
        return GameOptions(choiceSetting: choiceSetting, roundLength: roundLength, slowVoice: slowVoice, showWords: showWords)
    }

    static func choiceLabel(_ value: Int) -> String {
        value == 0 ? "Grow with my child" : "\(value) pictures"
    }
}
