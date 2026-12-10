import XCTest
@testable import MapleShapes

/// Deterministic generator so prompt tests repeat exactly.
struct SeededRNG: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

final class PromptGeneratorTests: XCTestCase {
    func testColourPromptsVaryOnlyColour() {
        var rng = SeededRNG(state: 1)
        for count in [2, 3, 4, 6] {
            for _ in 0..<50 {
                let p = PromptGenerator.make(activity: .colours, choiceCount: count, using: &rng)
                XCTAssertEqual(p.choices.count, count)
                XCTAssertTrue(p.choices.contains(p.target))
                XCTAssertEqual(Set(p.choices.map(\.colour)).count, count, "colours must be distinct")
                XCTAssertEqual(Set(p.choices.map(\.shape)).count, 1, "one shape for every colour choice")
            }
        }
    }

    func testShapePromptsVaryOnlyShape() {
        var rng = SeededRNG(state: 2)
        for count in [2, 3, 4, 6] {
            for _ in 0..<50 {
                let p = PromptGenerator.make(activity: .shapes, choiceCount: count, using: &rng)
                XCTAssertEqual(p.choices.count, count)
                XCTAssertEqual(Set(p.choices.map(\.shape)).count, count)
                XCTAssertEqual(Set(p.choices.map(\.colour)).count, 1)
                XCTAssertNotEqual(p.target.colour, .white)
            }
        }
    }

    func testMixedPromptsHaveOneMatchAndNearMisses() {
        var rng = SeededRNG(state: 3)
        for count in [2, 3, 4, 6] {
            for _ in 0..<50 {
                let p = PromptGenerator.make(activity: .both, choiceCount: count, using: &rng)
                XCTAssertEqual(p.choices.count, count)
                XCTAssertEqual(p.choices.filter { $0.sameLook(as: p.target) }.count, 1, "exactly one right answer")
                let looks = Set(p.choices.map { "\($0.colour)-\($0.shape)" })
                XCTAssertEqual(looks.count, count, "no duplicate pictures")
                if count >= 3 {
                    XCTAssertTrue(p.choices.contains { $0.colour == p.target.colour && $0.shape != p.target.shape })
                    XCTAssertTrue(p.choices.contains { $0.shape == p.target.shape && $0.colour != p.target.colour })
                }
            }
        }
    }

    func testNeverRepeatsPreviousTarget() {
        var rng = SeededRNG(state: 4)
        var previous: Card?
        for _ in 0..<200 {
            let p = PromptGenerator.make(activity: .colours, choiceCount: 3, previous: previous, using: &rng)
            if let previous { XCTAssertNotEqual(p.target.colour, previous.colour) }
            previous = p.target
        }
    }

    func testWeightingFavoursItemsThatNeedPractice() {
        var rng = SeededRNG(state: 5)
        var redCount = 0
        for _ in 0..<1000 {
            let p = PromptGenerator.make(activity: .colours, choiceCount: 2,
                                         weight: { $0 == "colour.red" ? 20 : 1 }, using: &rng)
            if p.target.colour == .red { redCount += 1 }
        }
        // Red has 20 of 29 weight units: expect ~690.
        XCTAssertGreaterThan(redCount, 550)
    }

    func testSpeechWording() {
        let target = Card(colour: .blue, shape: .oval)
        let other = Card(colour: .red, shape: .oval)
        let colourPrompt = Prompt(activity: .colours, target: target, choices: [target, other])
        XCTAssertEqual(colourPrompt.question, "Can you find blue?")
        XCTAssertEqual(colourPrompt.gentleRetry(picked: other), "That's red. Can you find blue?")
        XCTAssertEqual(colourPrompt.praise(variant: 0), "Yes, that's blue!")

        let shapePrompt = Prompt(activity: .shapes, target: Card(colour: .red, shape: .star), choices: [])
        XCTAssertEqual(shapePrompt.question, "Can you find the star?")
        XCTAssertEqual(shapePrompt.gentleRetry(picked: other), "That's an oval. Can you find the star?")

        let both = Prompt(activity: .both, target: target, choices: [])
        XCTAssertEqual(both.question, "Can you find the blue oval?")
        XCTAssertEqual(both.gentleRetry(picked: other), "That's a red oval. Can you find the blue oval?")
        XCTAssertNil(both.itemKey)
        // No question ever tells the child what to do ("Tap…").
        XCTAssertFalse([colourPrompt, shapePrompt, both].contains { $0.question.hasPrefix("Tap") })
    }
}

@MainActor
final class ProgressStoreTests: XCTestCase {
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("progress-\(UUID().uuidString).json")
    }

    func testMasteryLevels() {
        XCTAssertEqual(ProgressStore.mastery(of: []), 0)
        XCTAssertEqual(ProgressStore.mastery(of: [true]), 0, "needs two tries before any stars")
        XCTAssertEqual(ProgressStore.mastery(of: [false, false]), 0)
        XCTAssertEqual(ProgressStore.mastery(of: [true, false]), 1)
        XCTAssertEqual(ProgressStore.mastery(of: [true, true]), 2)
        XCTAssertEqual(ProgressStore.mastery(of: [true, true, true]), 2, "three stars needs at least four right")
        XCTAssertEqual(ProgressStore.mastery(of: [true, true, true, true]), 3)
        XCTAssertEqual(ProgressStore.mastery(of: [false, true, true, true, true]), 3)
        XCTAssertEqual(ProgressStore.mastery(of: [false, false, true, true, true]), 2)
    }

    func testHistoryKeepsLastFive() {
        let store = ProgressStore(fileURL: tempURL())
        let p = store.addPlayer(name: "Sam", animal: "🦊")
        for _ in 0..<5 { store.recordAnswer(player: p.id, item: "colour.red", firstTry: false) }
        for _ in 0..<5 { store.recordAnswer(player: p.id, item: "colour.red", firstTry: true) }
        XCTAssertEqual(store.outcomes(player: p.id, item: "colour.red"), [true, true, true, true, true])
        XCTAssertEqual(store.mastery(player: p.id, item: "colour.red"), 3)
    }

    func testSavesAndReloads() {
        let url = tempURL()
        let store = ProgressStore(fileURL: url)
        let p = store.addPlayer(name: "Sam", animal: "🐻")
        store.recordAnswer(player: p.id, item: "shape.star", firstTry: true)
        store.setLevel(4, player: p.id, activity: .shapes)
        store.record(RoundRecord(playerID: p.id, activity: .shapes, total: 10, stars: 7, choices: 4))

        let reloaded = ProgressStore(fileURL: url)
        XCTAssertEqual(reloaded.players.map(\.name), ["Sam"])
        XCTAssertEqual(reloaded.outcomes(player: p.id, item: "shape.star"), [true])
        XCTAssertEqual(reloaded.level(player: p.id, activity: .shapes), 4)
        XCTAssertEqual(reloaded.level(player: p.id, activity: .colours), 2)
        XCTAssertEqual(reloaded.totalStars(for: p.id), 7)
    }

    func testOldOrPartialFilesStillLoad() throws {
        let url = tempURL()
        let id = UUID()
        let json = """
        {"players":[{"id":"\(id.uuidString)","name":"Ada"}],
         "rounds":[{"playerID":"\(id.uuidString)","stars":3}]}
        """
        try Data(json.utf8).write(to: url)
        let store = ProgressStore(fileURL: url)
        XCTAssertEqual(store.players.first?.animal, "🦊")
        XCTAssertEqual(store.totalStars(for: id), 3)
        XCTAssertTrue(store.history.isEmpty)
    }

    func testUnreadableFileIsBackedUpNotLost() throws {
        let url = tempURL()
        try Data("not json".utf8).write(to: url)
        let store = ProgressStore(fileURL: url)
        XCTAssertTrue(store.players.isEmpty)
        let backup = url.deletingPathExtension().appendingPathExtension("unreadable.json")
        XCTAssertTrue(FileManager.default.fileExists(atPath: backup.path))
    }

    func testDeletePlayerRemovesTheirData() {
        let store = ProgressStore(fileURL: tempURL())
        let a = store.addPlayer(name: "A", animal: "🦊")
        let b = store.addPlayer(name: "B", animal: "🐻")
        store.recordAnswer(player: a.id, item: "colour.red", firstTry: true)
        store.record(RoundRecord(playerID: a.id, activity: .colours, total: 5, stars: 5, choices: 2))
        store.record(RoundRecord(playerID: b.id, activity: .colours, total: 5, stars: 2, choices: 2))
        store.deletePlayer(a.id)
        XCTAssertEqual(store.players.map(\.name), ["B"])
        XCTAssertTrue(store.outcomes(player: a.id, item: "colour.red").isEmpty)
        XCTAssertEqual(store.rounds.count, 1)
    }
}

@MainActor
final class RoundSessionTests: XCTestCase {
    private func wrongCard(_ s: RoundSession) -> Card {
        s.prompt.choices.first { $0.id != s.prompt.target.id && !s.ruledOut.contains($0.id) }!
    }

    func testWrongTapKeepsTheQuestionAndHintsAfterTwo() {
        let s = RoundSession(activity: .colours, total: 3, choiceCount: 4, grows: false, store: nil, playerID: nil)
        let target = s.prompt.target
        XCTAssertEqual(s.tap(wrongCard(s)), .wrong)
        XCTAssertFalse(s.showHint)
        XCTAssertEqual(s.prompt.target, target, "a wrong tap never moves on")
        XCTAssertEqual(s.tap(wrongCard(s)), .wrong)
        XCTAssertTrue(s.showHint)
        XCTAssertEqual(s.tap(target), .correct(firstTry: false))
        XCTAssertEqual(s.phase, .found)
    }

    func testRuledOutCardsCantBeTappedAgain() {
        let s = RoundSession(activity: .shapes, total: 2, choiceCount: 3, grows: false, store: nil, playerID: nil)
        let wrong = wrongCard(s)
        XCTAssertEqual(s.tap(wrong), .wrong)
        XCTAssertEqual(s.tap(wrong), .ignored)
    }

    func testRoundFinishesAndRecords() {
        let store = ProgressStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("r-\(UUID()).json"))
        let p = store.addPlayer(name: "Sam", animal: "🦊")
        let s = RoundSession(activity: .colours, total: 3, choiceCount: 2, grows: false, store: store, playerID: p.id)
        for _ in 0..<3 {
            XCTAssertEqual(s.tap(s.prompt.target), .correct(firstTry: true))
            s.advance()
        }
        XCTAssertEqual(s.phase, .finished)
        XCTAssertEqual(s.stars, 3)
        XCTAssertEqual(store.rounds(for: p.id).first?.stars, 3)
        XCTAssertEqual(store.history[p.id.uuidString]?.values.reduce(0) { $0 + $1.count }, 3)
    }

    func testChoicesGrowAfterAStreakAndShrinkAfterStruggles() {
        let store = ProgressStore(fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("g-\(UUID()).json"))
        let p = store.addPlayer(name: "Sam", animal: "🦊")
        let s = RoundSession(activity: .shapes, total: 20, choiceCount: 2, grows: true, store: store, playerID: p.id)
        for _ in 0..<3 {
            _ = s.tap(s.prompt.target)
            s.advance()
        }
        XCTAssertEqual(s.choiceCount, 3)
        XCTAssertEqual(s.prompt.choices.count, 3)
        XCTAssertEqual(store.level(player: p.id, activity: .shapes), 3)

        for _ in 0..<2 {
            _ = s.tap(wrongCard(s))
            _ = s.tap(wrongCard(s))
            XCTAssertTrue(s.showHint)
            _ = s.tap(s.prompt.target)
            s.advance()
        }
        XCTAssertEqual(s.choiceCount, 2)
        XCTAssertEqual(store.level(player: p.id, activity: .shapes), 2)
    }
}

// MARK: - Unlock (StoreKit test session)

import StoreKitTest

@MainActor
final class UnlockTests: XCTestCase {
    private var session: SKTestSession!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "MapleShapes")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        defaults = UserDefaults(suiteName: "UnlockTests")!
        defaults.removePersistentDomain(forName: "UnlockTests")
    }

    func testColoursIsTheOnlyFreeActivity() {
        let unlock = Unlock(defaults: defaults, listen: false)
        XCTAssertFalse(unlock.isUnlocked)
        XCTAssertTrue(unlock.isAvailable(.colours))
        XCTAssertFalse(unlock.isAvailable(.shapes))
        XCTAssertFalse(unlock.isAvailable(.both))
    }

    func testProductLoadsAtFourNinetyNine() async {
        let unlock = Unlock(defaults: defaults, listen: false)
        await unlock.loadProduct()
        XCTAssertEqual(unlock.product?.id, Unlock.productID)
        XCTAssertEqual(unlock.product?.price, Decimal(string: "4.99"))
    }

    func testPurchaseUnlocksEverythingAndIsRemembered() async {
        let unlock = Unlock(defaults: defaults, listen: false)
        await unlock.purchase()
        XCTAssertTrue(unlock.isUnlocked)
        XCTAssertTrue(unlock.isAvailable(.both))
        XCTAssertEqual(unlock.status, .idle)
        // A fresh launch reads the entitlement back.
        let relaunch = Unlock(defaults: defaults, listen: false)
        await relaunch.refresh()
        XCTAssertTrue(relaunch.isUnlocked)
    }

    func testRefundLocksAgain() async throws {
        let unlock = Unlock(defaults: defaults, listen: false)
        await unlock.purchase()
        let transaction = try XCTUnwrap(session.allTransactions().first)
        try session.refundTransaction(identifier: UInt(transaction.identifier))
        // The test session applies the refund asynchronously.
        for _ in 0..<20 where unlock.isUnlocked {
            try await Task.sleep(for: .milliseconds(100))
            await unlock.refresh()
        }
        XCTAssertFalse(unlock.isUnlocked)
    }
}

final class SpeakerTests: XCTestCase {
    func testLinesAreSplitIntoSentencesForPauses() {
        XCTAssertEqual(Speaker.sentences(in: "That's red. Can you find blue?"), ["That's red.", "Can you find blue?"])
        XCTAssertEqual(Speaker.sentences(in: "Wow, Ellie! Every one, first time!"), ["Wow, Ellie!", "Every one, first time!"])
        XCTAssertEqual(Speaker.sentences(in: "Yes, that's blue!"), ["Yes, that's blue!"])
        XCTAssertEqual(Speaker.sentences(in: "Circle. A circle is round, like a ball."), ["Circle.", "A circle is round, like a ball."])
    }
}

@MainActor
final class GameOptionsTests: XCTestCase {
    func testFreeVersionIgnoresSavedCustomisations() {
        let defaults = UserDefaults(suiteName: "GameOptionsTests")!
        defaults.removePersistentDomain(forName: "GameOptionsTests")
        let settings = AppSettings(defaults: defaults)
        settings.choiceSetting = 6
        settings.roundLength = 15
        settings.slowVoice = false
        settings.showWords = true

        XCTAssertEqual(settings.options(unlocked: false), .free)
        XCTAssertTrue(settings.options(unlocked: false).growsAutomatically)
        XCTAssertEqual(settings.options(unlocked: false).roundLength, 10)

        let full = settings.options(unlocked: true)
        XCTAssertEqual(full.choiceSetting, 6)
        XCTAssertEqual(full.roundLength, 15)
        XCTAssertFalse(full.slowVoice)
        XCTAssertTrue(full.showWords)
    }
}
