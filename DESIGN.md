---
name: Maple Shapes & Colours
description: A voice-led colour and shape game for pre-readers (3–5), with per-child sticker charts.
colors:
  paper: "#FBF6EC"
  paper-dark: "#1B1714"
  card: "#FFFFFF"
  card-dark: "#27211C"
  card-border: "#E8DCC6"
  card-border-dark: "#3D342C"
  ink: "#2B1D14"
  ink-dark: "#F6EEE2"
  ink-soft: "#6B5646"
  ink-soft-dark: "#C2B2A1"
  maple: "#B3261E"
  maple-dark: "#FF7A66"
  syrup: "#8A4B08"
  syrup-dark: "#F2B04C"
  correct: "#1E7A46"
  correct-dark: "#5FD38D"
  swatch-red: "#E53935"
  swatch-orange: "#FB8C00"
  swatch-yellow: "#FDD835"
  swatch-green: "#43A047"
  swatch-blue: "#1E88E5"
  swatch-purple: "#8E24AA"
  swatch-pink: "#F06EAA"
  swatch-brown: "#795548"
  swatch-black: "#212121"
  swatch-white: "#FFFFFF"
typography:
  title:
    fontFamily: "SF Pro Rounded"
    fontSize: "34px"
    fontWeight: 800
  body:
    fontFamily: "SF Pro Rounded"
    fontSize: "17px"
    fontWeight: 400
rounded:
  tile: "28px"
  button: "18px"
  card: "20px"
  activity-card: "24px"
  pill: "999px"
spacing:
  sm: "8px"
  md: "12px"
  lg: "20px"
  touch: "44px"
  tile-max: "460px"
components:
  choice-tile:
    backgroundColor: "{colors.card}"
    borderColor: "{colors.card-border}"
    rounded: "{rounded.tile}"
  choice-tile-hint:
    borderColor: "{colors.syrup}"
  choice-tile-found:
    borderColor: "{colors.correct}"
  chunky-button:
    backgroundColor: "{colors.maple}"
    textColor: "{colors.card}"
    rounded: "{rounded.button}"
---

# Design System: Maple Shapes & Colours

## Overview

**Creative North Star: "The Sugar Shack, for little hands"**

Same warm birch-paper, bark-ink and maple-red chrome as Maple Math, so the two read as a family. The difference: the playing screen has almost nothing on it but big pictures. Chrome stays muted so the teaching colours are the loudest thing on screen.

**Key characteristics**
- Pictures are the content: flat shapes in true colours with a dark ink outline, on white tiles, as big as the screen allows (up to 460 pt).
- Nothing on the play screen needs reading. Text exists for grown-ups (Home, Progress, Settings) and optionally under pictures ("show words").
- Gentle feedback only: a wrong pick fades back, the right one glows green with a check. No red, no buzzer, no shake.

## Colors

Chrome colours live in `Theme.swift` as light/dark pairs (see Maple Math's DESIGN.md for measured contrast; the values are identical). Teaching swatches live on `ColourName` and **never change with appearance or theme**: a red circle must be the same red in dark mode, or the lesson breaks.

| Swatch | Hex | Note |
|---|---|---|
| Red | #E53935 | |
| Orange | #FB8C00 | |
| Yellow | #FDD835 | |
| Green | #43A047 | |
| Blue | #1E88E5 | |
| Purple | #8E24AA | |
| Pink | #F06EAA | lighter than red so they don't merge |
| Brown | #795548 | |
| Black | #212121 | relies on the ink outline in dark mode |
| White | #FFFFFF | relies on the ink outline in light mode; excluded as the colour of shape questions |

Every picture gets a `Theme.ink` stroke (max(2, side × 3.5%)), which keeps white visible on white tiles and black visible on dark tiles.

### Named Rules
**Teaching colours are not decoration.** Never use a swatch colour for chrome, and never use maple or correct-green as a swatch: maple red would compete with "red", and green would muddle "found".
**Syrup means "look here".** Syrup is the hint ring, nothing else in a round.

## Typography
SF Pro Rounded (`Theme.rounded`) with system text styles everywhere, so Dynamic Type scales all text. The play screen has no required text; its optional captions also use text styles.

## Layout
- iPad first. The choice grid picks the column count that gives the largest square tile (ties go to more columns), capped at 460 pt.
- Home content is centred with a max width; Learn uses 4 columns in wide landscape, adaptive (150 pt iPad / 96 pt iPhone) otherwise.
- iPhone is portrait only; iPad supports every orientation.

## Components
- **Choice tile** states: normal, ruled out (28% opacity, disabled), hint (pulsing syrup ring and sparkles; static under Reduce Motion), found (green ring, check, 1.06 scale), resting (others after a find).
- **Progress trail**: one dot per question in the top bar, a star for each first-time find.
- **Speaker button**: repeats the question; the only control in the prompt bar.
- **Hold button**: grown-up controls (leave round, settings) need a 0.8 s press with a ring filling; a quick tap flashes "Hold to…". VoiceOver and Switch Control activate immediately.
- **Avatar**: animal emoji in a maple-ringed circle, sized by context.
- **Mastery stars**: 0–3 small stars per colour or shape on the sticker chart.
- **Locked card**: same card, the play icon swapped for `lock.circle.fill` in ink-soft.
- **Parental gate / upgrade sheet**: a sheet on paper; gate first ("For grown-ups", a written sum, number pad), then the offer with a feature list card and a chunky "Unlock for $4.99" button plus "Restore purchases".

## Accessibility
- Every picture has a label ("blue square"); questions are announced to VoiceOver instead of spoken twice.
- Number keys 1–9 pick pictures, Space repeats the question.
- Reduce Motion removes the hint pulse, found bounce and press scaling.
- Differentiate Without Colour turns on words under pictures automatically.
- Tiles are far above 44 pt; grown-up controls are at least 44 pt.

## Do's and Don'ts
**Do** say everything out loud. **Do** keep the play screen to prompt bar, progress trail and pictures.
**Do** show locked activities with their full-colour art and a grey lock, so the free sample looks like the real thing.
**Don't** show ads, sales prompts, timers, scores against siblings, or red "wrong" feedback in a round. Purchase screens only appear after the parental gate. **Don't** add text a child must read to play.
