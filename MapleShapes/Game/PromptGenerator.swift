import Foundation

/// Builds questions. Colour questions show one shape in different colours, and shape
/// questions show different shapes in one colour, so only the thing being taught changes.
enum PromptGenerator {
    /// Shapes used as the plain "canvas" for colour questions.
    static let colourCanvasShapes: [ShapeName] = [.circle, .square, .heart, .star]
    /// Colours used for shape questions (white is hard to see as a filled shape).
    static let shapeCanvasColours: [ColourName] = ColourName.allCases.filter { $0 != .white }

    /// - Parameters:
    ///   - choiceCount: pictures on screen, clamped to what the activity can show.
    ///   - weight: how much an item key needs practice (bigger = asked more often).
    ///   - previous: the last target, so the same answer isn't asked twice in a row.
    static func make<R: RandomNumberGenerator>(
        activity: Activity,
        choiceCount: Int,
        weight: (String) -> Double = { _ in 1 },
        previous: Card? = nil,
        using rng: inout R
    ) -> Prompt {
        let phrasing = Int.random(in: 0..<3, using: &rng)
        switch activity {
        case .colours:
            let count = min(max(choiceCount, 2), ColourName.allCases.count)
            let pool = ColourName.allCases.filter { $0 != previous?.colour }
            let target = weightedPick(pool, weight: { weight($0.itemKey) }, using: &rng)
            let others = ColourName.allCases.filter { $0 != target }.shuffled(using: &rng).prefix(count - 1)
            let shape = colourCanvasShapes.randomElement(using: &rng)!
            let targetCard = Card(colour: target, shape: shape)
            let cards = [targetCard] + others.map { Card(colour: $0, shape: shape) }
            return Prompt(activity: activity, target: targetCard, choices: cards.shuffled(using: &rng), phrasing: phrasing)

        case .shapes:
            let count = min(max(choiceCount, 2), ShapeName.allCases.count)
            let pool = ShapeName.allCases.filter { $0 != previous?.shape }
            let target = weightedPick(pool, weight: { weight($0.itemKey) }, using: &rng)
            let others = ShapeName.allCases.filter { $0 != target }.shuffled(using: &rng).prefix(count - 1)
            let colour = shapeCanvasColours.randomElement(using: &rng)!
            let targetCard = Card(colour: colour, shape: target)
            let cards = [targetCard] + others.map { Card(colour: colour, shape: $0) }
            return Prompt(activity: activity, target: targetCard, choices: cards.shuffled(using: &rng), phrasing: phrasing)

        case .both:
            let count = min(max(choiceCount, 2), 8)
            var target: Card
            repeat {
                target = Card(colour: shapeCanvasColours.randomElement(using: &rng)!,
                              shape: ShapeName.allCases.randomElement(using: &rng)!)
            } while previous.map { target.sameLook(as: $0) } ?? false

            // Near misses teach the most: same colour, other shape; same shape, other colour.
            let sameColour = Card(colour: target.colour,
                                  shape: ShapeName.allCases.filter { $0 != target.shape }.randomElement(using: &rng)!)
            let sameShape = Card(colour: shapeCanvasColours.filter { $0 != target.colour }.randomElement(using: &rng)!,
                                 shape: target.shape)
            var cards = [target]
            if count == 2 {
                cards.append(Bool.random(using: &rng) ? sameColour : sameShape)
            } else {
                cards += [sameColour, sameShape]
            }
            while cards.count < count {
                let c = Card(colour: shapeCanvasColours.randomElement(using: &rng)!,
                             shape: ShapeName.allCases.randomElement(using: &rng)!)
                if !cards.contains(where: { $0.sameLook(as: c) }) { cards.append(c) }
            }
            return Prompt(activity: activity, target: target, choices: cards.shuffled(using: &rng), phrasing: phrasing)
        }
    }

    static func weightedPick<T, R: RandomNumberGenerator>(_ items: [T], weight: (T) -> Double, using rng: inout R) -> T {
        let weights = items.map { max(weight($0), 0.01) }
        var roll = Double.random(in: 0..<weights.reduce(0, +), using: &rng)
        for (item, w) in zip(items, weights) {
            if roll < w { return item }
            roll -= w
        }
        return items[items.count - 1]
    }
}
