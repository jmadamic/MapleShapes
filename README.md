# Maple Shapes & Colours

A colours and shapes game for children aged 3–5, on iPad (first) and iPhone. The app says a colour or shape out loud ("Can you find blue?") and the child taps the matching picture, so no reading is needed. It's about learning and getting it right, not speed: there's no clock, a wrong tap only sets that picture aside, and after two misses the right one is highlighted. Sibling of [Maple Math](https://github.com/jmadamic/MapleMath). Players and progress stay on the device. Free, with a child-directed AdMob banner on the Home and Progress screens only, never during play.

## Features

- **Three activities.** Colours (10: red, orange, yellow, green, blue, purple, pink, brown, black, white), Shapes (8: circle, square, triangle, rectangle, star, heart, oval, diamond) and Colours & Shapes ("Can you find the blue square?", with near-miss pictures such as a blue circle and a red square).
- **Teaching, not testing.**
  - A colour question changes only the colour (all the pictures are the same shape); a shape question changes only the shape.
  - A wrong tap fades that picture and the voice says what it was ("That one is red. Can you find blue?").
  - After two misses, or when only the answer is left, the right picture glows. Every question ends in a find.
  - First-time finds earn a star.
- **Grows with the child.** It starts with 2 pictures and moves to 3, 4, then 6 after three first-time finds in a row, and back down after two questions in a row that needed the hint. The level is saved per child, per activity. Questions favour colours and shapes the child doesn't know yet.
- **Learn.** Tap any colour or shape to hear its name and a fact ("Red, like a strawberry." / "A circle is round, like a ball.").
- **Progress boards** (not leaderboards).
  - Family stars, plus stars this week.
  - "Knows X of 10 colours / Y of 8 shapes".
  - A sticker chart per child: 0–3 stars per colour and shape, from their last 5 first-tap results.
  - Recent rounds.
- **Players.** Each child gets a name and an animal (they pick themselves by the animal). Grown-ups add, edit, reset or remove players.
- **Few settings, on purpose.**
  - Pictures to choose from: "Grow with my child", or a fixed 2, 3, 4 or 6.
  - Pictures in a round: 5, 10 or 15.
  - Slower voice.
  - Show words.
- **Grown-up controls take a hold.** Leaving a round and opening settings need a 0.8 s press (a ring fills); a quick tap shows "Hold to…".
- **Voice.** AVSpeechSynthesizer with the best installed English (Canada) voice. It plays even with the silent switch on and ducks other audio. Under VoiceOver, lines go out as announcements instead, so nothing is spoken twice.
- **Accessibility.**
  - VoiceOver, Switch Control and a hardware keyboard (1–9 pick a picture, Space repeats the question).
  - Dynamic Type, Reduce Motion, Increase Contrast, and light and dark appearances.
  - Differentiate Without Colour shows words under the pictures automatically.
  - See [docs/accessibility-audit.md](docs/accessibility-audit.md).

## Storage

| What | Where |
|---|---|
| Settings | `UserDefaults`: `currentPlayer`, `choices`, `roundLength`, `slowVoice`, `showWords` |
| Players, answer history, levels, rounds | `Application Support/progress.json` |

Every field decodes with `decodeIfPresent` and a default, so older saves keep loading. If the file can't be read, it's copied to `progress.unreadable.json` before anything new is saved. History keeps the last 5 first-tap results per item; rounds keep the latest 500 per player.

## Project layout

```
MapleShapes/
  App/MapleShapesApp.swift        entry point; injects AppSettings, ProgressStore, Speaker
  Models/Items.swift              ColourName, ShapeName (fixed teaching swatches), Activity, Card, Prompt (spoken lines)
  Models/Player.swift             Player (name + animal), RoundRecord
  Game/PromptGenerator.swift      builds questions: weighted toward unknown items, no immediate repeats
  Game/RoundSession.swift         a round: taps, ruled-out pictures, hints, stars, adaptive picture count
  Speech/Speaker.swift            AVSpeechSynthesizer + VoiceOver announcements
  Stores/AppSettings.swift        grown-up settings (UserDefaults)
  Stores/ProgressStore.swift      players, mastery, levels, rounds (JSON file)
  Views/                          Home, Game, Results, Learn, ProgressBoard, Settings, ShapeArt, Components, Theme
  Ads/Ads.swift                   AdMob start-up (child age treatment, rated G) + AdBanner view
  Resources/PrivacyInfo.xcprivacy no tracking, no data collected by the app, UserDefaults (CA92.1)
MapleShapesTests/                 prompt generator, progress store, round session
scripts/assets/make_icon.py       draws icon-source.png and copies it to AppIcon + Logo
scripts/screenshots/seed_demo.py  demo players and history for a simulator
scripts/archive.sh                tests, Release archive, export (refuses Google test ad IDs)
PRODUCT.md / DESIGN.md            Impeccable product + design context
```

## Build & run

```bash
brew install xcodegen
```

```bash
xcodegen generate && open MapleShapes.xcodeproj
```

```bash
xcodebuild -scheme MapleShapes -destination 'platform=iOS Simulator,name=iPhone 16' test
```

Signing uses Jordan's paid team `9J27AKG53J`, bundle id `com.mapleshapes.app`, home-screen name "Shapes & Colours". `xcodegen generate` resets signing; re-select the team in Xcode if a device build says "No Account for Team".

Testing tips:
- `-hideAds YES` as a launch argument hides the banner.
- `xcrun simctl spawn <udid> defaults write com.mapleshapes.app roundLength -int 5` shortens rounds.
- `python3 scripts/screenshots/seed_demo.py <udid>` seeds demo players (run the app once first).

## Ads

One full-width adaptive banner (max 60 pt on iPhone, 90 pt on wide iPad) at the bottom of Home and Progress. There are none in a round, on the results screen or in Learn. `Ads.start()` sets `ageRestrictedTreatment = .child` and `maxAdContentRating = .general`. There's no ATT prompt and nothing is personalised. The banner takes no space until an ad loads, so the app works offline. Debug builds log `AdBanner: loaded/failed` to the console.

**Before release:** create the AdMob app and a banner unit, then put the real IDs in `project.yml` (`ADMOB_APP_ID`, and `ADMOB_BANNER_ID` in the base settings). Keep the Debug override on Google's sample unit. Both IDs are currently Google's test IDs, and `scripts/archive.sh` refuses to archive until they're replaced. The App Store category is Education rather than Kids, because the Kids category doesn't allow this kind of ad.

## Design tooling

[Impeccable](https://github.com/pbakaus/impeccable) is installed per project in `.claude/skills/impeccable` and `.claude/agents`. Its hooks live in `.claude/settings.local.json` (git-ignored), and its engine binary (`scripts/bin/`) is re-downloaded on demand. PRODUCT.md and DESIGN.md are the design authority.
