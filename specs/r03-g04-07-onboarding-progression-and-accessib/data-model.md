# Data model: R03-G04-07 — Harmonic Archipelago onboarding, progression and accessibility

## Shared (reused unchanged)

`LevelProgress<Rules>`, `LevelList<Rules>`, `LevelOpenRefusal`, `LevelProgressError`, `HintLadder`,
`TutorialContract`, `TutorialEvent`, `TutorialContractProgress`, `GuideSettings` (`tutorial`, `clues`),
`GuideSystemFlags`, `GuideComfort`, `GuideCelebration`, `GuideRefusalCue`, `GuideCuePresentation`, `GuidePanelView`
(with `note`), `LevelListView`, `SurfaceClue`, `ClueShape`, `CluePattern`.

## Shared (new)

- `SphereFraming.authoredDistance(radius:aspect:)`: 2.2 r for a ≥ 1, or a not finite or ≤ 0; otherwise a is clamped
  to ≥ 0.25 (`minimumAspect`) and the distance is 2.2 r · sin(π/6) ÷ sin(atan(tan(π/6) · a)), capped at 550,000
  (`maximumAuthoredDistance`) so the orbit range stays inside `OrbitCamera.distanceRange`, and never below 2.2 r.
- `SphereFraming.adaptedAspect(_:)`: nil for an aspect that is not finite, ≤ 0 or ≥ 1; otherwise max(aspect, 0.25).
- `SphereFraming.authoredCamera(centre:radius:aspect:)`: equals `authoredCamera(centre:radius:)` for a ≥ 1;
  otherwise distance d, near 0.5 r and far d + 1.8 r.
- `SphereFraming.orbitLimits(centre:radius:aspect:)`: equals `orbitLimits(centre:radius:)` for a ≥ 1; otherwise
  distance 1.2 r … max(4 r, d · 4 ÷ 2.2) and authored distance d.
- `HarmonicArchipelagoInteraction.reframe(viewport:)` (public, plan I7): when the adapted aspect of the viewport
  differs from the framed one, the limits become those of the new aspect; an orbit at its authored view moves to the
  new first view, a moved orbit keeps yaw, pitch and distance (clamped). `HarmonicArchipelagoInputView` builds its
  interaction at its bounds' aspect and calls it from `layoutSubviews` while no touch is down; `handle` calls it on a
  touch-down with no other touch.
- `SurfaceClueUniforms`: the names `u_clueOn`, `u_clueShape`, `u_cluePattern`, `u_clueCell` and `write`; a nil shape
  or a cell that is not finite and positive writes 0, 0, 0, 0.

## Harmonic Archipelago Core

- `ArchipelagoLevelRules: LevelProgressRules`: ids `ha-001` … `ha-100`, band size 20, the 8 card ids, tutorial
  length 4, reason code `r3-g04.progress`.
- `ArchipelagoProgress`, `ArchipelagoLevelList`: typealiases with the shared semantics.
- `ArchipelagoTutorial`: the contract `harmonic-archipelago-basics` (`tune`, `check`, `back`, `free`); instructions
  only on ha-001 and ha-002.
- `ArchipelagoHint`: `.island(Int)`, `.control(island:kind:forward:)`,
  `.target(island:kind:place:of:mode:tunes:forward:)` with kind `ArchipelagoHintControl` (`crown`, `rock`), and the
  special cases `.ready`, `.notEnoughMoves`, `.solved`, `.failed`, `.undecided`, `.unsolvable`, `.none` (plan I3); a
  hint never changes the play.
- `ArchipelagoGuideFeedback`: `sentence(for:level:settings:)`, `hint(level:play:ladderLevel:)`, `hintSentence(_:)`; one
  sentence per status.

Idea cards: ha-021 (sharedIsland), ha-022 (storm), ha-041 (clearance), ha-042 (practice), ha-061 (overtone), ha-062
(practice), ha-081 (drift), ha-082 (practice); the text is the catalog note.

## Harmonic Archipelago Scene

- `ArchipelagoClue`: `shape: ClueShape`, `pattern: CluePattern`, `name: String`; Equatable.
- `ArchipelagoClueSet`: `darkening` 0.45, `antialias` 0.08, `bridgeShapes` [circle, triangle, square, diamond,
  star], `membraneCell` 0.30; `clue(kind:index:level:settings:)` returns the clue and its cell, or nil.
- `ArchipelagoComfortMapping`: `refusalCue(_:)`, `cue(_:comfort:)`, `beat(_:comfort:)`, `notice(cluesOn:
  fallbackActive:)`, `notice(comfort:fallbackActive:)`, `fallbackNotice`; outlined cues under comfort (plan I4).
- Island value clause: "; bridges: b holds; c unsafe, misses stone s", for the bridges touching the island in bridge
  order, at the bridge elements' setting (the preview while a count is pending, plan I2).

## Progress fixture (schema 1)

`CoreTests/Fixtures/progress-fixtures.json`, the Prism form (as built, plan I6): 6 sequences, 6 progresses with
pinned SHA-256 and 5 malformed inputs:

```json
{"schema":1, "format":"<description>",
 "sequences":[{"name":"<n>","solves":[],"unaided":[],"checks":[{"after":0,"open":[]}],"solved":[],"unaidedSet":[]}],
 "progresses":[{"name":"<n>","canonical":"<bytes>","sha256":"<hex>"}],
 "malformed":[{"input":"<text>","error":"<case>","value":"<value>"}]}
```
