import SwiftUI

/// The colours the game teaches. Kept to the simple, everyday ones.
enum ColourName: String, CaseIterable, Codable, Identifiable, Hashable {
    case red, orange, yellow, green, blue, purple, pink, brown, black, white

    var id: String { rawValue }
    /// Lower-case word, as spoken and shown under pictures: "red".
    var word: String { rawValue }
    /// Key used for progress history.
    var itemKey: String { "colour.\(rawValue)" }

    /// The swatch colour. Fixed (not light/dark adaptive): red is red at night too.
    var color: Color {
        switch self {
        case .red: Color(hex: 0xE53935)
        case .orange: Color(hex: 0xFB8C00)
        case .yellow: Color(hex: 0xFDD835)
        case .green: Color(hex: 0x43A047)
        case .blue: Color(hex: 0x1E88E5)
        case .purple: Color(hex: 0x8E24AA)
        case .pink: Color(hex: 0xF06EAA)
        case .brown: Color(hex: 0x795548)
        case .black: Color(hex: 0x212121)
        case .white: Color(hex: 0xFFFFFF)
        }
    }

    /// Something a small child knows in this colour, for Learn mode.
    var example: String {
        switch self {
        case .red: "like a strawberry"
        case .orange: "like an orange"
        case .yellow: "like a banana"
        case .green: "like a frog"
        case .blue: "like the sky"
        case .purple: "like grapes"
        case .pink: "like a flamingo"
        case .brown: "like a teddy bear"
        case .black: "like the night sky"
        case .white: "like snow"
        }
    }
}

/// The shapes the game teaches.
enum ShapeName: String, CaseIterable, Codable, Identifiable, Hashable {
    case circle, square, triangle, rectangle, star, heart, oval, diamond

    var id: String { rawValue }
    var word: String { rawValue }
    var itemKey: String { "shape.\(rawValue)" }
    /// "a circle", "an oval".
    var withArticle: String { (rawValue.first.map { "aeiou".contains($0) } ?? false ? "an " : "a ") + rawValue }

    /// One short fact, for Learn mode.
    var fact: String {
        switch self {
        case .circle: "A circle is round, like a ball."
        case .square: "A square has four sides, all the same."
        case .triangle: "A triangle has three sides."
        case .rectangle: "A rectangle has four sides. Two are long."
        case .star: "A star has five points."
        case .heart: "A heart means love."
        case .oval: "An oval is round, like an egg."
        case .diamond: "A diamond is like a kite."
        }
    }
}

/// What a round asks for.
enum Activity: String, CaseIterable, Codable, Identifiable, Hashable {
    case colours, shapes, both

    var id: String { rawValue }

    var title: String {
        switch self {
        case .colours: "Colours"
        case .shapes: "Shapes"
        case .both: "Colours & Shapes"
        }
    }
}

/// One picture on screen: a shape filled with a colour.
struct Card: Identifiable, Hashable {
    let id = UUID()
    let colour: ColourName
    let shape: ShapeName

    /// What this card is called in a given activity: "red", "circle", "red circle".
    func name(for activity: Activity) -> String {
        switch activity {
        case .colours: colour.word
        case .shapes: shape.word
        case .both: "\(colour.word) \(shape.word)"
        }
    }

    func sameLook(as other: Card) -> Bool { colour == other.colour && shape == other.shape }
}

/// One question: say a target, show it among some choices.
struct Prompt: Hashable {
    let activity: Activity
    let target: Card
    let choices: [Card]
    /// Which wording to use (0–2), picked once per prompt so "hear it again" repeats the same words.
    let phrasing: Int

    /// The progress-history key this prompt teaches, or nil for the mixed activity.
    var itemKey: String? {
        switch activity {
        case .colours: target.colour.itemKey
        case .shapes: target.shape.itemKey
        case .both: nil
        }
    }

    /// What's being looked for, spoken: "red", "the circle", "the blue square".
    var targetPhrase: String {
        switch activity {
        case .colours: target.colour.word
        case .shapes: "the \(target.shape.word)"
        case .both: "the \(target.colour.word) \(target.shape.word)"
        }
    }

    /// The spoken (and captioned) question.
    var question: String {
        switch phrasing % 3 {
        case 0: "Can you find \(targetPhrase)?"
        case 1: "Where is \(targetPhrase)?"
        default: "Tap \(targetPhrase)."
        }
    }

    /// Said after a correct tap.
    func praise(variant: Int) -> String {
        let name = target.name(for: activity)
        switch variant % 4 {
        case 0: return "Yes! That's \(activity == .colours ? name : "the " + name)!"
        case 1: return "You found \(targetPhrase)!"
        case 2: return "Great job!"
        default: return "That's right!"
        }
    }

    /// Said after a wrong tap: names what they picked, then asks again. Never "wrong" or "no".
    func gentleRetry(picked: Card) -> String {
        let what: String
        switch activity {
        case .colours: what = "That one is \(picked.colour.word)."
        case .shapes: what = "That one is \(picked.shape.withArticle)."
        case .both: what = "That one is a \(picked.colour.word) \(picked.shape.word)."
        }
        return "\(what) Can you find \(targetPhrase)?"
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
