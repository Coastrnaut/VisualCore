# Data model: R03-G05-07 — Color Alchemy Spires onboarding, progression and accessibility

## Shared (reused unchanged)

`LevelProgress<Rules>`, `LevelList<Rules>`, `LevelOpenRefusal`, `LevelProgressError`, `HintLadder`,
`TutorialContract`, `TutorialEvent`, `TutorialContractProgress`, `GuideSettings` (`tutorial`, `clues`),
`GuideSystemFlags`, `GuideComfort`, `GuideCelebration`, `GuideRefusalCue`, `GuideCuePresentation`,
`GuideCameraTransition`, `GuidePanelView` (with `note`), `LevelListView`, `HueGlyph`, `HueGlyphClue`,
`vc/hueclue.glsl`, `SphereFraming` (aspect-aware first view).

## Shared (new)

- `HueClueUniforms` (VisualCoreRendering, iOS): the names `u_clues`, `u_clueCell`, `u_clueAA`, `u_clueDark`,
  `u_clueShape`, `u_cluePattern` and `write(_:on:cell:antialias:darkening:root:)`. Writes all six on every call in
  that order; the switch is 1 only when `on` and the cell is finite and > 0; the root shape and pattern are their raw
  values or −1.

## Color Alchemy Spires Core

- `SpireLevelRules: LevelProgressRules`: ids `cas-001` … `cas-100`, band size 20, band opening 10, the 8 card ids,
  tutorial length 4, reason code `r3-g05.progress`, complete header "Every beam arrives".
- `SpireProgress`, `SpireLevelList`: typealiases with the shared semantics.
- `SpireTutorial`: the contract `color-alchemy-spires-basics` (`place`, `check`, `lift`, `free`); instructions only
  on cas-001 and cas-002; idea cards cas-021 (crossing), cas-022 (rock), cas-041 (fixedSpire), cas-042 (scarceTray),
  cas-061 (stacking), cas-062 (deepStack), cas-081 (wideBoard), cas-082 (practice), the text the catalog note.
- `SpireHint`: `.plinth(cell:)`, `.move(cell:kind:)` (kind nil for a lift), `.target(cell:stack:moves:)`, and the
  special cases `.ready`, `.notEnoughMoves`, `.solved`, `.failed`, `.undecided`, `.unsolvable`, `.none`; a hint never
  changes the play.
- `SpireGuideFeedback`: `sentence(for:level:stacks:)` (nil while playing), `hint(level:play:ladderLevel:)`,
  `hintSentence(_:level:)`; one sentence per status kind (5).

## Color Alchemy Spires Scene

- `SpireClueSet`: `cell` 0.09, `antialias` 0.08, `darkening` 0.45, `clue(hue:) -> HueGlyphClue` (nil outside 0 … 11),
  `carriesClue(_ partClass:)` (true only for beam, emitter and receiver).
- `SpireComfortMapping`: `refusalCue(_: SpireCue) -> GuideRefusalCue`, `cue(_:comfort:)`, `beat(_:comfort:)`,
  `notice(cluesOn:fallbackActive:)`, `notice(comfort:fallbackActive:)`, `fallbackNotice` ("Hue marks need the full
  renderer.").
- `SpireShading` clue overload: `clueCoverage(_ partClass:, position:, normal:, hue:)` (0 for a class without a clue)
  and `linear`/`color` with `clueCoverage:` (darkening 0.45 × coverage of the linear colour before the fit).
- Cell value clause: "; beams: b enters hue x, leaves hue y", for the beams whose line contains the cell, in beam
  order, numbered from 1.

## Progress fixture (schema 1)

`CoreTests/Fixtures/progress-fixtures.json`, the Prism form: 6 sequences, 6 progresses with pinned SHA-256 and 5
malformed inputs:

```json
{"schema":1, "format":"<description>",
 "sequences":[{"name":"<n>","solves":[],"unaided":[],"checks":[{"after":0,"open":[]}],"solved":[],"unaidedSet":[]}],
 "progresses":[{"name":"<n>","canonical":"<bytes>","sha256":"<hex>"}],
 "malformed":[{"input":"<text>","error":"<case>","value":"<value>"}]}
```
