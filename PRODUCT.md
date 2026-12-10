# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Stack
Native SwiftUI (iOS 17+), iPad first and iPhone too, project generated with xcodegen. No backend: everything is stored on the device. Sibling of Maple Math (same family, same build and release setup).

## Users
Children aged 3–5 who can't read yet, usually on the family iPad (the main device), sometimes an iPhone. Several children share one device, and a grown-up sets it up, adds each child, and checks their progress. Sessions are short: one round of 5–15 pictures, or a few minutes in Learn.

## Product Purpose
Teach the simple, everyday colours (red, orange, yellow, green, blue, purple, pink, brown, black, white) and shapes (circle, square, triangle, rectangle, star, heart, oval, diamond) by voice: the app says a name, the child taps the matching picture. It is about learning and getting it right, not speed. Success is a child who knows every colour and shape on their sticker chart, and who asks to play again.

## Positioning
A pre-reader can play alone: every question, answer and bit of praise is spoken, and nothing on the playing screen needs reading. A wrong tap never ends anything: the picture is set aside, the child hears what they tapped ("That's blue. Can you find red?"), and tries again; after two misses the right one is highlighted, so every question ends in a find. The number of pictures grows with the child (2 → 3 → 4 → 6) and questions favour the colours and shapes they don't know yet.

## Operating Context
- iPad flat on a table or held, any orientation; iPhone portrait.
- Played with the sound on. The voice plays even with the silent switch on, because the game doesn't work without it.
- A grown-up adds players (a name and an animal the child recognises) and opens settings by holding the gear; children pick themselves by their animal.
- Leaving a round needs a press-and-hold, so small fingers don't quit by accident.

## Capabilities and Constraints
- Activities: Colours, Shapes, Colours & Shapes (e.g. "the blue square", with near-miss pictures), plus Learn colours / Learn shapes (tap any picture to hear its name and a fact).
- Progress boards rather than leaderboards: family stars, stars this week, "knows X of 10 colours / Y of 8 shapes", a per-child sticker chart (0–3 stars per colour and shape from their last 5 first-tap results), and recent rounds.
- Few settings on purpose: pictures to choose from (grow with my child, or 2/3/4/6), round length (5/10/15), slower voice, show words.
- Local-first: settings in UserDefaults, players and progress in one JSON file in Application Support. No accounts, sync or analytics.
- Free to try, one purchase to unlock: Colours (play and learn) is free; a single non-consumable in-app purchase ($4.99 CAD, Family Sharing on) unlocks Shapes, Colours & Shapes, Learn shapes and the settings (the free version always plays with the defaults; accessibility, such as Differentiate Without Colour showing words, is never paywalled). No ads, no subscription, no third-party SDKs.
- Locked activities show a lock; tapping one says "Ask a grown-up to unlock Shapes." and opens the grown-up sheet, which starts with a parental gate (a written multiplication to type the answer to). Purchases and restore live only behind that gate.
- App Store: Kids category (Ages 5 & under), Education as the secondary category. Signed with Jordan's paid team 9J27AKG53J.
- Saved progress must keep decoding as fields are added.

## Brand Commitments
Name: Maple Shapes & Colours (home-screen name "Shapes & Colours"). Part of the Maple family with Maple Math: maple palette on the chrome, but the teaching colours are true colours.

## Evidence on Hand
None yet: no users beyond the family, no metrics. Do not invent any.

## Product Principles
1. The voice is the interface: anything a child needs to know is said out loud; text is for grown-ups and early readers.
2. Every question ends in a find. Wrong is a hint, never a failure, a buzzer or a red X.
3. Teach one thing at a time: colour questions change only colour, shape questions only shape.
4. Progress is about growing, not beating a sibling: stars collect, charts fill in, nothing ranks children against each other.
5. Grown-up controls take a deliberate hold; child controls are one big tap.

## Accessibility & Inclusion
Standard set, fully: VoiceOver (questions announced, every picture named), Switch Control and hardware keyboard (number keys pick pictures, space repeats), Dynamic Type, Reduce Motion, WCAG AA contrast in light and dark, touch targets far above 44 pt. Colour-blind players: "Differentiate Without Colour" turns on words under every picture automatically.
