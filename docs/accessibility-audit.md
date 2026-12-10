# Accessibility audit: Maple Shapes & Colours

Date: 2026-12-09. Evidence: iOS Simulator only (iPad Pro 13" M4 and iPhone 16 (iOS 18.6)). Speech quality, VoiceOver gestures and Switch Control timing still need a real device.

## Who it's for
Pre-readers aged 3–5, with a grown-up setting it up. The main "accessibility" need is the audience itself: nothing on the play screen may require reading.

## Checked

| Area | Result |
|---|---|
| No reading needed | Pass. Every question, retry and praise line is spoken; the speaker button repeats the question. Text in a round is optional ("show words"). |
| VoiceOver | Pass (by code review and labels). Pictures read as their name ("blue square"), with the value "Not this one" or "Found it" and a hint on the highlighted picture. The progress trail reads "Picture 3 of 10, 2 stars so far". Players read "Ellie, the fox". Spoken lines become announcements, so they aren't doubled. Decorative art is hidden. |
| Switch Control / keyboard | Pass. Tiles are buttons; 1–9 pick pictures and Space repeats the question. Hold-to-confirm controls have an immediate accessibility action, so they don't need a long press. |
| Dynamic Type | Pass at AX5 (largest) on iPad: Home cards wrap their titles (fixed "Colours & S…" truncation), the round and its captions fit. Results stacks its buttons at accessibility sizes. |
| Reduce Motion | Pass. The hint ring stops pulsing (shown thicker and static instead), and the found bounce, press scaling and speaker animation are off. |
| Colour | Pass. Teaching swatches have a dark ink outline, so white and black show on any tile. Differentiate Without Colour turns on words under pictures. Feedback never relies on colour alone: the found state has a check mark, the hint has sparkles, and ruled-out pictures fade. |
| Contrast | Pass. Chrome uses Maple Math's measured Theme pairs (all text AA or better, light and dark, plus Increase Contrast borders). |
| Touch targets | Pass. Picture tiles are 150–460 pt; top-bar controls are 48–56 pt; the speaker button is 64–84 pt. |
| Layout | Fixed: on iPhone, the top bar's natural width (ten 16 pt dots plus fixed spacers) was wider than the screen and pushed the round off both edges. The trail now shrinks with `ViewThatFits`; verified with 15-picture rounds. |
| Accidental exits | Pass. Leaving a round and opening settings need a 0.8 s hold. |
| Locked activities and purchase | Pass. Locked cards read "Play Shapes, Locked" with a hint, and say out loud "Ask a grown-up to unlock Shapes." The parental gate's sum reads "13 times 9", its field is labelled, and the number pad and Continue button are standard controls. The purchase flow was exercised in StoreKit unit tests; the sheet was checked on the iPhone simulator. |

## Still to check on hardware
- The en-CA voice and its rate at "slower voice" on a real iPad, with the silent switch on.
- A full VoiceOver pass by ear (announcement timing against the 1.9 s move to the next question).
- Switch Control scanning through 6 pictures.
