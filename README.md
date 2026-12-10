# Maple Shapes & Colours

A colours and shapes game for children aged 3–5, on iPad (first) and iPhone. The app says a colour or shape out loud ("Can you find blue?") and the child taps the matching picture, so no reading is needed. It's about learning and getting it right, not speed: there's no clock, a wrong tap only sets that picture aside, and after two misses the right one is highlighted. Sibling of [Maple Math](https://github.com/jmadamic/MapleMath). Players and progress stay on the device. Free to try: Colours is free, and one $4.99 CAD in-app purchase unlocks everything else. No ads, no subscription, no tracking.

## Features

- **Three activities.** Colours (10: red, orange, yellow, green, blue, purple, pink, brown, black, white), Shapes (8: circle, square, triangle, rectangle, star, heart, oval, diamond) and Colours & Shapes ("Can you find the blue square?", with near-miss pictures such as a blue circle and a red square).
- **Teaching, not testing.**
  - A colour question changes only the colour (all the pictures are the same shape); a shape question changes only the shape.
  - A wrong tap fades that picture and the voice says what it was ("That's red. Can you find blue?").
  - After two misses, or when only the answer is left, the right picture glows. Every question ends in a find.
  - First-time finds earn a star.
- **Grows with the child.** It starts with 2 pictures and moves to 3, 4, then 6 after three first-time finds in a row, and back down after two questions in a row that needed the hint. The level is saved per child, per activity. Questions favour colours and shapes the child doesn't know yet.
- **Learn.** Tap any colour or shape to hear its name and a fact ("Red, like a strawberry." / "A circle is round, like a ball.").
- **Progress boards** (not leaderboards).
  - Family stars, plus stars this week.
  - "Knows X of 10 colours / Y of 8 shapes".
  - A sticker chart per child: 0–3 stars per colour and shape, from their last 5 first-tap results.
  - Recent rounds.
- **Free sample, one unlock.**
  - Colours (play and learn) is free, always with the default settings (grows with the child, 10 pictures a round, slower voice on, words off).
  - Changing the settings is part of the unlock. In the free version Settings shows them greyed out at the defaults, with "Unlock to change these". Differentiate Without Colour still turns on words for free users.
  - Shapes, Colours & Shapes and Learn shapes show a lock. Tapping one says "Ask a grown-up to unlock Shapes." and opens the grown-up sheet.
  - The sheet starts with a parental gate (type the answer to a sum like 13 × 9), then offers the unlock and Restore purchases. It's also in Settings.
  - The unlock is shared through Family Sharing, and Ask to Buy approvals unlock automatically.
- **Players.** Each child gets a name and an animal (they pick themselves by the animal). Grown-ups add, edit, reset or remove players.
- **Few settings, on purpose** (full version only).
  - Pictures to choose from: "Grow with my child", or a fixed 2, 3, 4 or 6.
  - Pictures in a round: 5, 10 or 15.
  - Slower voice.
  - Show words.
- **Grown-up controls take a hold.** Leaving a round and opening settings need a 0.8 s press (a ring fills); a quick tap shows "Hold to…".
- **Voice.** Every question uses the same simple words ("Can you find blue?"), and praise is short ("Yes, that's blue!", "You found it!", "Well done!"). AVSpeechSynthesizer at natural pitch and the system's normal speed ("slower voice" is 10% slower). It uses the best installed English voice, Premium first, then Enhanced, skipping novelty and Eloquence voices. Without a downloaded voice, iOS falls back to its basic one, which sounds robotic; Debug builds log the chosen voice (`Speaker: using …`). Each sentence is spoken separately with a 0.7 s pause after it, and after a find the game waits for the praise to finish, plus 0.8 s, before showing the next pictures and asking (0.6 s later). It plays even with the silent switch on and ducks other audio. Under VoiceOver, lines go out as announcements instead, so nothing is spoken twice.
- **Accessibility.**
  - VoiceOver, Switch Control and a hardware keyboard (1–9 pick a picture, Space repeats the question).
  - Dynamic Type, Reduce Motion, Increase Contrast, and light and dark appearances.
  - Differentiate Without Colour shows words under the pictures automatically.
  - See [docs/accessibility-audit.md](docs/accessibility-audit.md).

## Storage

| What | Where |
|---|---|
| Settings | `UserDefaults`: `currentPlayer`, `choices`, `roundLength`, `slowVoice`, `showWords` |
| Unlock (cache) | `UserDefaults`: `unlocked`. The StoreKit entitlement is the truth and is re-checked at launch |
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
  Stores/Unlock.swift             StoreKit 2 in-app purchase: entitlement, purchase, restore, Ask to Buy
  Views/                          Home, Game, Results, Learn, ProgressBoard, Settings, Upgrade (+ ParentalGate), ShapeArt, Components, Theme
  Resources/PrivacyInfo.xcprivacy no tracking, no data collected by the app, UserDefaults (CA92.1)
MapleShapesTests/                 prompt generator, progress store, round session, purchase (SKTestSession)
Configuration/MapleShapes.storekit  local StoreKit config: the $4.99 CAD unlock
docs/site/                        static site: home, privacy policy, support (host for the App Store URLs)
scripts/assets/icon-source.png    original 1254 px artwork (maple leaf with a circle, square and triangle) for the app icon, home-screen logo and site icon
scripts/screenshots/seed_demo.py  demo players and history for a simulator
scripts/archive.sh                tests, Release archive, export (stops if an ad SDK sneaks in)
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
- `-unlockAll YES` as a launch argument unlocks everything in Debug builds, and is remembered until a launch with `-unlockAll NO`. Release (App Store) builds ignore it. To unlock your own phone after installing a Debug build: `xcrun devicectl device process launch --device <udid> com.mapleshapes.app -- -unlockAll YES`.
- Running from Xcode uses `Configuration/MapleShapes.storekit`, so the purchase works locally without an App Store account. Xcode › Debug › StoreKit › Manage Transactions lets you refund or delete it to test the locked state.
- `xcrun simctl spawn <udid> defaults write com.mapleshapes.app roundLength -int 5` shortens rounds.
- `python3 scripts/screenshots/seed_demo.py <udid>` seeds demo players (run the app once first).

## Pricing and the App Store

- **Price:** free download; one non-consumable in-app purchase, `com.mapleshapes.app.unlock`, at $4.99 CAD. Turn Family Sharing on for it.
- **Category:** Kids (Ages 5 & under), with Education as the secondary category. Kids apps must have no third-party ads or analytics (there are none), must put purchases and links behind a parental gate (done), and need a privacy policy URL (see below).
- **Before release, in App Store Connect:**
  - Create the app record with price Free.
  - Add the in-app purchase with the same product ID, price and a review screenshot.
  - Set the Kids category and age band.
  - Add the privacy policy and support URLs.
  - Privacy answers: "Data Not Collected".
- Privacy policy, support and home pages live in `docs/site/` (plain HTML and CSS, light and dark, same style as Maple Math). GitHub Pages serves them from `main` › `/docs`; the repo is public for this (free GitHub plan). Live URLs:
  - Privacy Policy: https://jmadamic.github.io/MapleShapes/site/privacy.html
  - Support: https://jmadamic.github.io/MapleShapes/site/support.html
  - Marketing (optional): https://jmadamic.github.io/MapleShapes/site/
  Keep the pages in step with the app's features and data use. `docs/site/icon.png` is a 256 px resize of `scripts/assets/icon-source.png`.
- `scripts/archive.sh` runs the tests, archives Release and exports; `--upload` sends it to App Store Connect.

## Design tooling

[Impeccable](https://github.com/pbakaus/impeccable) is installed per project in `.claude/skills/impeccable` and `.claude/agents`. Its hooks live in `.claude/settings.local.json` (git-ignored), and its engine binary (`scripts/bin/`) is re-downloaded on demand. PRODUCT.md and DESIGN.md are the design authority.
