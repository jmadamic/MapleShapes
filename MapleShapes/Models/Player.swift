import Foundation

/// Someone who plays on this device. Young players can't read their names,
/// so each one also has an animal they can recognise.
struct Player: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var animal: String
    var createdAt = Date()

    static let animals = ["🦊", "🐻", "🦉", "🐸", "🐰", "🦫", "🐢", "🐝", "🐳", "🦁", "🐼", "🐙"]

    /// Spoken names for the animals, for VoiceOver ("Sam, the fox").
    static let animalNames: [String: String] = [
        "🦊": "fox", "🐻": "bear", "🦉": "owl", "🐸": "frog", "🐰": "bunny", "🦫": "beaver",
        "🐢": "turtle", "🐝": "bee", "🐳": "whale", "🦁": "lion", "🐼": "panda", "🐙": "octopus",
    ]

    var animalName: String { Self.animalNames[animal] ?? "animal" }
    var accessibilityName: String { "\(name), the \(animalName)" }

    init(name: String, animal: String) {
        self.name = name
        self.animal = animal
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Player"
        animal = try c.decodeIfPresent(String.self, forKey: .animal) ?? "🦊"
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

/// One finished round.
struct RoundRecord: Codable, Identifiable, Hashable {
    var id = UUID()
    var date = Date()
    var playerID: UUID
    var activity: Activity
    /// Pictures asked for in the round.
    var total: Int
    /// Found on the first tap: one star each.
    var stars: Int
    /// How many pictures were on screen at the end of the round.
    var choices: Int

    init(playerID: UUID, activity: Activity, total: Int, stars: Int, choices: Int, date: Date = Date()) {
        self.playerID = playerID
        self.activity = activity
        self.total = total
        self.stars = stars
        self.choices = choices
        self.date = date
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try c.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        playerID = try c.decode(UUID.self, forKey: .playerID)
        activity = try c.decodeIfPresent(Activity.self, forKey: .activity) ?? .colours
        total = try c.decodeIfPresent(Int.self, forKey: .total) ?? 0
        stars = try c.decodeIfPresent(Int.self, forKey: .stars) ?? 0
        choices = try c.decodeIfPresent(Int.self, forKey: .choices) ?? 2
    }
}
