import Foundation
import Observation

/// Everything saved about players: who they are, their rounds, how well they know
/// each colour and shape, and how many pictures they're ready to choose between.
/// Stored as one JSON file in Application Support on this device.
@MainActor @Observable
final class ProgressStore {
    private(set) var players: [Player] = []
    private(set) var rounds: [RoundRecord] = []
    /// playerID → item key ("colour.red") → recent first-tap results, oldest first.
    private(set) var history: [String: [String: [Bool]]] = [:]
    /// "playerID.activity" → number of pictures on screen when choices grow automatically.
    private(set) var levels: [String: Int] = [:]

    /// First-tap results kept per item; mastery looks at these.
    static let historyLength = 5
    /// Rounds kept per player (oldest dropped first).
    static let maxRoundsPerPlayer = 500
    /// The steps "grows with your child" moves through.
    static let choiceSteps = [2, 3, 4, 6]

    private let fileURL: URL

    init(fileURL: URL? = nil) {
        self.fileURL = fileURL ?? Self.defaultURL
        load()
    }

    static var defaultURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("progress.json")
    }

    // MARK: Players

    func player(_ id: UUID?) -> Player? {
        guard let id else { return nil }
        return players.first { $0.id == id }
    }

    @discardableResult
    func addPlayer(name raw: String, animal: String) -> Player {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let player = Player(name: name.isEmpty ? "Player \(players.count + 1)" : name, animal: animal)
        players.append(player)
        save()
        return player
    }

    func updatePlayer(_ player: Player) {
        guard let i = players.firstIndex(where: { $0.id == player.id }) else { return }
        players[i] = player
        save()
    }

    /// Removes a player and everything saved about them.
    func deletePlayer(_ id: UUID) {
        players.removeAll { $0.id == id }
        rounds.removeAll { $0.playerID == id }
        history[id.uuidString] = nil
        levels = levels.filter { !$0.key.hasPrefix(id.uuidString) }
        save()
    }

    /// Clears a player's stars, rounds and levels but keeps the player.
    func resetProgress(for id: UUID) {
        rounds.removeAll { $0.playerID == id }
        history[id.uuidString] = nil
        levels = levels.filter { !$0.key.hasPrefix(id.uuidString) }
        save()
    }

    // MARK: Mastery

    func outcomes(player: UUID, item: String) -> [Bool] {
        history[player.uuidString]?[item] ?? []
    }

    /// 0–3 stars for how well a player knows one colour or shape, from their recent first taps.
    /// 0 until they've seen it twice, 3 once at least 4 of the last 5 were right first time.
    static func mastery(of outcomes: [Bool]) -> Int {
        guard outcomes.count >= 2 else { return 0 }
        let right = outcomes.filter { $0 }.count
        let ratio = Double(right) / Double(outcomes.count)
        if right >= 4 && ratio >= 0.8 { return 3 }
        if ratio >= 0.6 { return 2 }
        return right > 0 ? 1 : 0
    }

    func mastery(player: UUID, item: String) -> Int {
        Self.mastery(of: outcomes(player: player, item: item))
    }

    /// Items at 3 stars, e.g. "knows 7 of 10 colours".
    func masteredCount(player: UUID, keys: [String]) -> Int {
        keys.filter { mastery(player: player, item: $0) == 3 }.count
    }

    /// How much an item needs practice: unseen and shaky items come up more often.
    func practiceWeight(player: UUID?, item: String) -> Double {
        guard let player else { return 1 }
        let seen = outcomes(player: player, item: item)
        if seen.isEmpty { return 3 }
        return 1 + Double(3 - Self.mastery(of: seen))
    }

    func recordAnswer(player: UUID, item: String, firstTry: Bool) {
        var forPlayer = history[player.uuidString] ?? [:]
        var list = forPlayer[item] ?? []
        list.append(firstTry)
        if list.count > Self.historyLength { list.removeFirst(list.count - Self.historyLength) }
        forPlayer[item] = list
        history[player.uuidString] = forPlayer
        save()
    }

    // MARK: Rounds and levels

    func level(player: UUID, activity: Activity) -> Int {
        levels["\(player.uuidString).\(activity.rawValue)"] ?? Self.choiceSteps[0]
    }

    func setLevel(_ choices: Int, player: UUID, activity: Activity) {
        levels["\(player.uuidString).\(activity.rawValue)"] = choices
        save()
    }

    func record(_ round: RoundRecord) {
        rounds.append(round)
        let mine = rounds.filter { $0.playerID == round.playerID }.sorted { $0.date < $1.date }
        if mine.count > Self.maxRoundsPerPlayer {
            let dropped = Set(mine.prefix(mine.count - Self.maxRoundsPerPlayer).map(\.id))
            rounds.removeAll { dropped.contains($0.id) }
        }
        save()
    }

    func rounds(for player: UUID) -> [RoundRecord] {
        rounds.filter { $0.playerID == player }.sorted { $0.date > $1.date }
    }

    func totalStars(for player: UUID) -> Int {
        rounds.filter { $0.playerID == player }.reduce(0) { $0 + $1.stars }
    }

    func stars(for player: UUID, since start: Date) -> Int {
        rounds.filter { $0.playerID == player && $0.date >= start }.reduce(0) { $0 + $1.stars }
    }

    // MARK: Persistence

    private struct SavedData: Codable {
        var players: [Player] = []
        var rounds: [RoundRecord] = []
        var history: [String: [String: [Bool]]] = [:]
        var levels: [String: Int] = [:]

        init() {}

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            players = try c.decodeIfPresent([Player].self, forKey: .players) ?? []
            rounds = try c.decodeIfPresent([RoundRecord].self, forKey: .rounds) ?? []
            history = try c.decodeIfPresent([String: [String: [Bool]]].self, forKey: .history) ?? [:]
            levels = try c.decodeIfPresent([String: Int].self, forKey: .levels) ?? [:]
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let saved = try? decoder.decode(SavedData.self, from: data) else {
            // Keep the unreadable file rather than overwrite it on the next save.
            let backup = fileURL.deletingPathExtension().appendingPathExtension("unreadable.json")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.copyItem(at: fileURL, to: backup)
            return
        }
        players = saved.players
        rounds = saved.rounds
        history = saved.history
        levels = saved.levels
    }

    private func save() {
        var data = SavedData()
        data.players = players
        data.rounds = rounds
        data.history = history
        data.levels = levels
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try encoder.encode(data).write(to: fileURL, options: .atomic)
        } catch {
            print("Maple Shapes: couldn't save progress: \(error)")
        }
    }
}
