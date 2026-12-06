# Data model: R03-G06-07 — Gradient Locksmith onboarding, progression and accessibility

## Shared (reused unchanged)

`LevelProgress<Rules>` (with `ideaCard`), `LevelList<Rules>`, `LevelOpenRefusal`, `LevelProgressError`, `HintLadder`,
`TutorialContract`, `TutorialEvent`, `TutorialContractProgress` (with `restored` and `instruction`), `GuideSentences`,
`GuideSettings` (`tutorial`, `clues`), `GuideSystemFlags`, `GuideComfort`, `GuideCelebration`, `GuideRefusalCue`,
`GuideCuePresentation`, `GuideCameraTransition`, `GuidePanelView` (with `note`), `LevelListView`, `HueStep`,
`HueGlyph`, `HueGlyphClue`, `vc/hueclue.glsl`, `HueClueUniforms`, `SphereFraming` and `SphereFramer`.

## Shared (new, VisualCoreSimulation)

- `GuideSolveOutcome<Witness>`: `solved(Witness)`, `trivial`, `unsolvable`, `undecided`.
- `GuidePlayEnd<Failure>`: `solved`, `failed(Failure)`.
- `GuideHintRoute<Witness, Failure>`: `none`, `solvedAlready`, `failed(Failure)`, `ready`, `undecided`, `unsolvable`,
  `notEnoughMoves`, `witness(Witness, level: Int)` (level 1 … `HintLadder.maximumLevel`), and
  `route(ladderLevel:ended:movesLeft:cost:solve:)`. Precedence: ladder level below 1, ended play, solve (throw →
  `undecided`), outcome, cost against moves left. `solve` runs at most once and only when the play has not ended.
- `LevelProgress.cardNotes(catalogNotes: [String?]) -> [String: String]`: keys exactly the card ids whose catalog
  index exists and whose note is not nil.

## Gradient Locksmith Core

- `LockLevelRules: LevelProgressRules`: ids `gl-001` … `gl-100`, band size 20, band opening 10, the 8 card ids,
  tutorial length 4, reason code `r3-g06.progress`, complete header "Every lock is open".
- `LockProgress`, `LockLevelList`: typealiases with the shared semantics.
- `LockTutorial`: the contract `gradient-locksmith-basics` (`turn`, `check`, `back`, `free`); instructions only on
  gl-001 and gl-002; idea cards gl-021 (twoWheels), gl-022 (outerSeam), gl-041 (gearWith), gl-042 (gearAgainst),
  gl-061 (fixedRing), gl-062 (chain), gl-081 (bigLock), gl-082 (practice), the text the catalog note.
- `LockHint`: `.wheel(Int)`, `.turn(wheel:direction:)` (direction ±1), `.target(wheel:sector:turns:)` (sector 1 … S,
  turns ≥ 1), and the special cases `.ready`, `.notEnoughMoves`, `.solved`, `.failed(LockFailure)`, `.undecided`,
  `.unsolvable`, `.none`; a hint never changes the play.
- `LockGuideFeedback`: `sentence(for:level:offsets:)` (nil while playing), `hint(level:play:ladderLevel:)`,
  `hintSentence(_:level:)`; one sentence per status kind (5).

## Gradient Locksmith Scene

- `LockClueSet`: `blockCell` 0.16, `pegCell` 0.14, `antialias` 0.08, `darkening` 0.45, `clue(hue:) -> HueGlyphClue?`
  (nil outside 0 … 11), `carriesClue(_ partClass: LockPartClass)` (true only for `glass`, `ring`, `dim`),
  `cell(for partClass:) -> Double?` (block cell for glass, peg cell for ring and dim, else nil).
- `LockComfortMapping`: `refusalCue(_: LockCue) -> GuideRefusalCue`, `cue(_:comfort:)`, `beat(_:comfort:)`,
  `notice(cluesOn:fallbackActive:)`, `notice(comfort:fallbackActive:)`, `fallbackNotice` ("Hue marks need the full
  renderer.").
- `LockShading` clue overload: `clueCoverage(_ partClass:, position:, normal:, hue:)` (0 for a class without a clue)
  and `linear`/`color` with `clueCoverage:` (darkening 0.45 × coverage of the linear colour before the cap and fit).
- Wheel value clause: "same hue as wheel k at spoke q" / "at spokes q1, q2", one per clashing neighbour in wheel
  order, numbers from 1.

## Progress fixture (schema 1)

`CoreTests/Fixtures/progress-fixtures.json`, the Spires form: 6 sequences, 6 progresses with pinned SHA-256 and 5
malformed inputs:

```json
{"schema":1, "format":"<description>",
 "sequences":[{"name":"<n>","solves":[],"unaided":[],"checks":[{"after":0,"open":[]}],"solved":[],"unaidedSet":[]}],
 "progresses":[{"name":"<n>","canonical":"<bytes>","sha256":"<hex>"}],
 "malformed":[{"input":"<text>","error":"<case>","value":"<value>"}]}
```
