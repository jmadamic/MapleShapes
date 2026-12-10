import Foundation
import Observation

/// One round: a fixed number of pictures to find, no clock.
/// A wrong tap never moves on: that picture is set aside, the child hears what they
/// tapped, and tries again. After two wrong taps the right picture is highlighted.
@MainActor @Observable
final class RoundSession {
    enum Phase: Equatable {
        /// Waiting for a tap.
        case asking
        /// The right picture was found; showing it off before the next question.
        case found
        /// Every picture in the round was found.
        case finished
    }

    enum TapResult: Equatable {
        case correct(firstTry: Bool)
        case wrong
        case ignored
    }

    let activity: Activity
    let total: Int
    /// Pictures on screen grow and shrink with how it's going.
    let grows: Bool
    private(set) var choiceCount: Int
    private(set) var prompt: Prompt
    /// 0-based number of the current question.
    private(set) var index = 0
    private(set) var phase: Phase = .asking
    /// Pictures tapped by mistake on this question (faded and set aside).
    private(set) var ruledOut: Set<UUID> = []
    /// True once the child needs help: the right picture is highlighted.
    private(set) var showHint = false
    /// First-tap result for each finished question.
    private(set) var firstTries: [Bool] = []
    /// +1 when the round just added a picture, -1 when it took one away; 0 otherwise.
    private(set) var lastLevelChange = 0

    var stars: Int { firstTries.filter { $0 }.count }
    var questionNumber: Int { min(index + 1, total) }

    /// Wrong taps before the hint appears.
    static let tapsBeforeHint = 2
    /// First-tap finds in a row before another picture is added.
    static let streakToGrow = 3
    /// Questions in a row that needed the hint before a picture is taken away.
    static let strugglesToShrink = 2

    private let store: ProgressStore?
    private let playerID: UUID?
    private var wrongTaps = 0
    private var firstTryStreak = 0
    private var struggleStreak = 0
    private var rng = SystemRandomNumberGenerator()

    init(activity: Activity, total: Int, choiceCount: Int, grows: Bool, store: ProgressStore?, playerID: UUID?) {
        self.activity = activity
        self.total = max(total, 1)
        self.choiceCount = choiceCount
        self.grows = grows
        self.store = store
        self.playerID = playerID
        var rng = SystemRandomNumberGenerator()
        prompt = PromptGenerator.make(
            activity: activity,
            choiceCount: choiceCount,
            weight: { [store, playerID] key in store?.practiceWeight(player: playerID, item: key) ?? 1 },
            using: &rng
        )
    }

    /// Handles a tap on one picture.
    func tap(_ card: Card) -> TapResult {
        guard phase == .asking, !ruledOut.contains(card.id) else { return .ignored }
        if card.id == prompt.target.id {
            let firstTry = wrongTaps == 0
            firstTries.append(firstTry)
            if let key = prompt.itemKey, let playerID {
                store?.recordAnswer(player: playerID, item: key, firstTry: firstTry)
            }
            adjustLevel(firstTry: firstTry, neededHint: showHint)
            phase = .found
            return .correct(firstTry: firstTry)
        }
        wrongTaps += 1
        ruledOut.insert(card.id)
        // With every other picture set aside, the answer is obvious anyway.
        if wrongTaps >= Self.tapsBeforeHint || ruledOut.count == prompt.choices.count - 1 {
            showHint = true
        }
        return .wrong
    }

    /// Moves to the next question, or finishes the round.
    func advance() {
        guard phase == .found else { return }
        index += 1
        if index >= total {
            phase = .finished
            saveRound()
            return
        }
        prompt = PromptGenerator.make(
            activity: activity,
            choiceCount: choiceCount,
            weight: { [store, playerID] key in store?.practiceWeight(player: playerID, item: key) ?? 1 },
            previous: prompt.target,
            using: &rng
        )
        ruledOut = []
        wrongTaps = 0
        showHint = false
        phase = .asking
    }

    private func adjustLevel(firstTry: Bool, neededHint: Bool) {
        lastLevelChange = 0
        if firstTry {
            firstTryStreak += 1
            struggleStreak = 0
        } else {
            firstTryStreak = 0
            struggleStreak = neededHint ? struggleStreak + 1 : 0
        }
        guard grows else { return }
        let steps = ProgressStore.choiceSteps
        let i = steps.firstIndex(of: choiceCount) ?? 0
        if firstTryStreak >= Self.streakToGrow, i < steps.count - 1 {
            choiceCount = steps[i + 1]
            firstTryStreak = 0
            lastLevelChange = 1
        } else if struggleStreak >= Self.strugglesToShrink, i > 0 {
            choiceCount = steps[i - 1]
            struggleStreak = 0
            lastLevelChange = -1
        }
        if lastLevelChange != 0, let playerID {
            store?.setLevel(choiceCount, player: playerID, activity: activity)
        }
    }

    private func saveRound() {
        guard let playerID, let store else { return }
        store.record(RoundRecord(playerID: playerID, activity: activity, total: total, stars: stars, choices: choiceCount))
    }
}
