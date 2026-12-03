# Data model: R03-G01-07 — Harmonic Helix: Onboarding, progression and accessibility

All types are proposals until built. Level ids are `hh-001` … `hh-100`; level number n = id suffix; band
b = (n − 1) / 20 + 1.

## HelixProgress (Core)

| Field | Type | Rule |
|---|---|---|
| `schema` | Int | 1 |
| `solved` | sorted unique `[String]` | catalog ids; only grows |
| `unaided` | sorted unique `[String]` | ⊆ `solved`; only grows |
| `cards` | sorted unique `[String]` | ⊆ the 8 card ids (hh-021, 022, 041, 042, 061, 062, 081, 082) |
| `tutorialStep` | Int | 0 … 4 (4 = finished) |
| `last` | String? | a catalog id or nil |

Operations: `fresh`; `isOpen(_ n:)`; `open(_ id:) -> Result<HelixProgress, HelixOpenRefusal>` (sets `last`);
`recordSolve(_ id:, unaided:)`; `markCardSeen(_ id:)`; `setTutorialStep(_:)`; `encoded() -> Data`; `digest`;
`static decode(_:) throws(HelixProgressError)`.

`HelixOpenRefusal`: `locked(previous: Int)`, `lockedBand(previous: Int, band: Int)`, `unknownLevel(String)`.

`HelixProgressError`: `damaged`, `schema(Int)`, `unknownLevel(String)`, `duplicate(String)`,
`unaidedNotSolved(String)`, `cardNotAuthored(String)`, `tutorialStep(Int)`, `tooLarge` (input over 16 KiB).

Canonical bytes: `{"cards":[…],"last":"hh-…"|null,"schema":1,"solved":[…],"tutorialStep":n,"unaided":[…]}`, no
spaces, ids as plain ASCII strings.

Opening rule (research D5): open(n) ⇔ n = 1 ∨ solved(n − 1) ∨ (n = 20b + 1, b ≥ 1, |solved ∩ band b| ≥ 10).

## HelixLevelList (Core)

`entries: [HelixLevelEntry]` (100) with `id`, `number`, `band` (1 … 5), `state` (`locked`, `open`, `solved`),
`unaided` (Bool), `accessibilityLabel` ("Level 23, band 2, solved, unaided"). `bands: [[HelixLevelEntry]]` (5 × 20).
`allSolved` → header "Every braid threaded".

## HelixTutorial (Core)

- `contract`: `TutorialContract(id: "harmonic-helix-basics")` with steps `turn` (`.move`), `check`
  (`.solveLevel("hh-001")`), `order` (`.solveLevel("hh-002")`), `free` (`.acknowledge`).
- `text(stepID:)`: the four sentences of US1.
- `restore(step:) -> TutorialContractProgress`: replays the first `step` canonical events (research D4).
- `instruction(progress:levelID:enabled:) -> String?`: the current step's text on hh-001 or hh-002 when enabled.
- `ideaCard(levelID:progress:enabled:) -> String?`: the catalog note on the 8 card levels when not yet seen.
- Event mapping: accepted `turn`/`set` → `moved`; solve of id → `solved(id)`; acknowledge control → `acknowledged`.
  Undo, redo, restart and refusals map to nothing.

## HelixFeedback (Core)

- `sentence(for: HelixStatus) -> String` (7 kinds; research D7). `playing` → "" (nothing to report).
- `HelixHintLevel`: 0 (none shown) … 3.
- `hint(level:play:) -> HelixHint` where `HelixHint` = `.spiral(s)`, `.direction(spiral:dial:up:)`,
  `.step(spiral:dial:step:)`, `.ready`, `.notEnoughMoves`, `.noAnswer`, `.notFound`, `.failed`, `.none` (solved),
  each with `text`. `clearsUnaided` is true for `.step`.

## HelixClueSet (Scene)

| Spiral | Shape | Pattern | Name |
|---|---|---|---|
| 0 | circle | solid | "circles" |
| 1 | triangle | stripes | "triangles" |
| 2 | diamond | dots | "diamonds" |

`cell(for level:)` = 2 × tube radius (world units); darkening 0.45; antialias 0.08. `fallbackLuminance` = 0.12, 0.30,
0.55.

## HelixComfort (Scene)

Inputs: game `HelixGuideSettings { tutorial: Bool = true, clues: AccessibilityChoice = .system }`; shell
`reduceFlashing`, `reduceMotion` (`AccessibilityChoice`); system flags `differentiateWithoutColor`, `reduceMotion`,
`reduceFlashing` (Bool) and `colorVisionStandard` (Bool), all passed in. Resolution: `.on` → true, `.off` → false,
`.system` → the system flag (clues: Differentiate Without Color ∨ ¬colorVisionStandard).

## HelixCelebration (Scene)

`glowFactor(t:reduced:)`: normal 1 + 0.6 · pulse(t) (rise 0.15 s, fall to 0.6 s, smoothstep); reduced
1 + 0.25 · min(max(t, 0) / 1.0, 1). `cue(_ RejectCue, comfort) -> HelixCuePresentation`: `shake(0.25 s)`, `pulse`,
`outlinedCounter(1.0 s)`, `none`.
