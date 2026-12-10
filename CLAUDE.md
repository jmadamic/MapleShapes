# Maple Shapes & Colours: notes for Claude

SwiftUI (iOS 17+) colours-and-shapes game for children aged 3–5, iPad first, iPhone too. Sibling of Maple Math (`../MapleMath`), which shares its Theme and release scripts. Local-first: no backend, no ads, no third-party SDKs. Free to try (Colours), with one $4.99 CAD in-app purchase that unlocks the rest. Targets the App Store Kids category (Ages 5 & under). Repo: jmadamic/MapleShapes (**public**, so GitHub Pages can serve docs/site for the App Store privacy and support URLs; never commit secrets).

## Conventions
- **Update README.md and this file in the same change as the code.** PRODUCT.md and DESIGN.md are the design authority (Impeccable).
- The project is generated: edit `project.yml`, then run `xcodegen generate`. The `.xcodeproj` is git-ignored. Regenerating resets signing (team 9J27AKG53J).
- **Never break saved data.** Every field in `progress.json` types (`SavedData`, `Player`, `RoundRecord`) decodes with `decodeIfPresent` plus a default. Don't change `itemKey` formats ("colour.red", "shape.circle") or level keys ("playerID.activity") without migrating.
- **Teaching colours are fixed hex on `ColourName`**, not Theme colours, and must not adapt to dark mode. Chrome colours come only from `Theme`.
- **The play screen must work without reading.** Anything a child needs is spoken (`Prompt` holds the lines). No red "wrong" feedback, timers or ads in a round.
- Accessibility is a requirement: VoiceOver labels on every control, at least 44 pt targets, Reduce Motion handling, Dynamic Type reflow, keyboard shortcuts in the game. Grown-up controls use `HoldButton`, which must keep its immediate `accessibilityAction`. See docs/accessibility-audit.md.
- **Kids category rules:** never add ad or analytics SDKs (`scripts/archive.sh` stops if an ad SDK is in the archive), and put anything that spends money or leaves the app (purchases, links, App Store, mail) behind `ParentalGate`. No sales prompts in a round.
- In-app purchase: `Stores/Unlock.swift` (StoreKit 2, product `com.mapleshapes.app.unlock`). Free content is `Activity.isFree` (Colours only); check `unlock.isAvailable(_:)` before opening anything. Game settings are also paid: read them through `settings.options(unlocked:)` (free = `GameOptions.free` defaults), never the raw `AppSettings` values. Don't paywall accessibility (Differentiate Without Colour still shows words). `Configuration/MapleShapes.storekit` is the local test config (scheme Run action and the test bundle). `-unlockAll YES` unlocks Debug builds and is remembered (`debugUnlockAll`) until `-unlockAll NO`; Release ignores it. Jordan's iPhone 12 Pro has a Debug build unlocked this way.
- App icon (1024), home-screen `Logo` (1024) and `docs/site/icon.png` (256) are all resized from `scripts/assets/icon-source.png` (Jordan's maple-leaf artwork). Regenerate all three together if the artwork changes; keep them RGB with no alpha.
- If you add a required-reason API or any data collection, update `Resources/PrivacyInfo.xcprivacy`.
- Write commit messages to a file and use `git commit -F` (heredocs break the permission stream).

## How it works
- `RoundSession` (@Observable, @MainActor): `tap` returns correct(firstTry:), wrong or ignored. A wrong tap goes into `ruledOut`; `showHint` turns on after 2 misses or when only the answer is left. `advance()` moves on; at the end it adjusts the level ([2, 3, 4, 6]: up after 3 first-tap finds in a row, down after 2 hinted questions in a row) and records a `RoundRecord`.
- `PromptGenerator` weights items by `ProgressStore.practiceWeight` (unseen 3, otherwise 1 + (3 − mastery)) and never repeats the last target. Pass a seeded RNG in tests.
- Mastery is 0–3 stars from the last 5 first-tap results (`ProgressStore.mastery`).
- `Speaker` uses VoiceOver announcements when VoiceOver is running; otherwise AVSpeechSynthesizer with a `.playback` / `.spokenAudio` session, pitch 1.0 and the default rate (0.9× for slower voice). Don't raise the pitch or slow it much: Jordan found it robotic. Keep spoken lines simple and consistent: always "Can you find X?", never commands like "Tap X". `say` splits lines into sentences (`Speaker.sentences`) with a `sentenceGap` pause; GameView awaits `speaker.finished` before moving to the next question. Jordan wanted more time between sentences.
- `ChoiceGrid.bestLayout` picks the column count giving the largest square tile (cap 460 pt). The top bar's `ProgressTrail` shrinks via `ViewThatFits`, so 15 dots never widen the phone layout.
- Testing: seed demo data with `scripts/screenshots/seed_demo.py <udid>`. After simulator testing, terminate the app and shut the simulator down.

## Release
- App Store Connect still needs: the app record (price Free, Kids category Ages 5 & under, Education secondary), the non-consumable `com.mapleshapes.app.unlock` at $4.99 CAD with Family Sharing on, and the privacy policy and support URLs (live: https://jmadamic.github.io/MapleShapes/site/privacy.html and …/site/support.html, from `docs/site/`). **Never run `scripts/archive.sh --upload` without the user's go-ahead.**
- `docs/site/` (index, privacy, support) mirrors Maple Math's site. If data use, the purchase or features change, update privacy.html and support.html in the same change. No store listing file yet (Maple Math's `docs/app-store/listing.md` is the model).
