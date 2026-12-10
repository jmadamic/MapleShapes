# Maple Shapes & Colours: notes for Claude

SwiftUI (iOS 17+) colours-and-shapes game for children aged 3–5, iPad first, iPhone too. Sibling of Maple Math (`../MapleMath`), which shares its Theme, Ads and release scripts. Local-first: no backend. The only network use is a child-directed AdMob banner on Home and Progress.

## Conventions
- **Update README.md and this file in the same change as the code.** PRODUCT.md and DESIGN.md are the design authority (Impeccable).
- The project is generated: edit `project.yml`, then run `xcodegen generate`. The `.xcodeproj` is git-ignored. Regenerating resets signing (team 9J27AKG53J).
- **Never break saved data.** Every field in `progress.json` types (`SavedData`, `Player`, `RoundRecord`) decodes with `decodeIfPresent` plus a default. Don't change `itemKey` formats ("colour.red", "shape.circle") or level keys ("playerID.activity") without migrating.
- **Teaching colours are fixed hex on `ColourName`**, not Theme colours, and must not adapt to dark mode. Chrome colours come only from `Theme`.
- **The play screen must work without reading.** Anything a child needs is spoken (`Prompt` holds the lines). No red "wrong" feedback, timers or ads in a round.
- Accessibility is a requirement: VoiceOver labels on every control, at least 44 pt targets, Reduce Motion handling, Dynamic Type reflow, keyboard shortcuts in the game. Grown-up controls use `HoldButton`, which must keep its immediate `accessibilityAction`. See docs/accessibility-audit.md.
- Ads: `MapleShapes/Ads/Ads.swift`. Keep the child age treatment and G rating, add no ATT prompt, and keep ads off GameView, ResultsView and LearnView. `-hideAds YES` hides them.
- If you add a required-reason API or any data collection, update `Resources/PrivacyInfo.xcprivacy`.
- Write commit messages to a file and use `git commit -F` (heredocs break the permission stream).

## How it works
- `RoundSession` (@Observable, @MainActor): `tap` returns correct(firstTry:), wrong or ignored. A wrong tap goes into `ruledOut`; `showHint` turns on after 2 misses or when only the answer is left. `advance()` moves on; at the end it adjusts the level ([2, 3, 4, 6]: up after 3 first-tap finds in a row, down after 2 hinted questions in a row) and records a `RoundRecord`.
- `PromptGenerator` weights items by `ProgressStore.practiceWeight` (unseen 3, otherwise 1 + (3 − mastery)) and never repeats the last target. Pass a seeded RNG in tests.
- Mastery is 0–3 stars from the last 5 first-tap results (`ProgressStore.mastery`).
- `Speaker` uses VoiceOver announcements when VoiceOver is running; otherwise AVSpeechSynthesizer with a `.playback` / `.spokenAudio` session.
- `ChoiceGrid.bestLayout` picks the column count giving the largest square tile (cap 460 pt). The top bar's `ProgressTrail` shrinks via `ViewThatFits`, so 15 dots never widen the phone layout.
- Testing: seed demo data with `scripts/screenshots/seed_demo.py <udid>`. After simulator testing, terminate the app and shut the simulator down.

## Release
- The AdMob IDs in project.yml are still Google's test IDs. The user must create the AdMob app and banner unit; `scripts/archive.sh` refuses test IDs. **Never run `scripts/archive.sh --upload` without the user's go-ahead.**
- No App Store Connect record, privacy site or listing yet (Maple Math's `docs/site` and `docs/app-store/listing.md` are the model).
