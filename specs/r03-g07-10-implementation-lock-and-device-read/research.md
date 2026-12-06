# Research: R03-G07-10 — Bessel Fountain packaging

All items resolved 2026-12-06 from the repository (read-only inspection and a read-only comparison, by a parallel
agent, of the six earlier presenters, entry points, scenario-move files, schema examples and presenter, fault and
scenario tests); no open NEEDS CLARIFICATION. R03-G06-10's research is the model; where a decision is the same it is
restated briefly.

## R1 Candidate registration, not integration

- **Decision:** link Bessel Fountain's three products into the app target and list it in
  `ExperienceRegistry.candidates`; X-R03-G07's follow-through moves it to `all` and flips `available`.
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; the six
  earlier games took the same path. `candidates` is empty today (Gradient Locksmith is integrated, X-R03-G06 pass).
- **Alternatives:** link only at X (no candidate to verify); integrate now (premium experience available before its
  gate). Rejected.

## R2 Shared presenter pieces (Clarifications Q1)

A read-only comparison (2026-12-06, one agent, retested by the lead against the cited lines) of the Helix (HH),
Ripple (RC), Prism (PS), Archipelago (HA), Spires (CAS) and Locksmith (GL) presenters, entry points, scenario-move
files, schema examples and presenter, fault and scenario tests found, after the lifts L1 … L11, P1 … P8, Q1 … Q8 and
S1 … S7, three blocks of eight lines or more still copied with the same logic and words:

| Lift | New shared piece | Replaces | Adopters |
|---|---|---|---|
| B1 | five `LitEffectSlot` frame steps (contracts/api.md) | the lit-frame steps of `draw`, ~22 | GL, CAS, HA; PS |
| B2 | `ScenarioScript.failOnFirstUnsolvedPair`, `sweepFirstPair` | `fail` (~16), `sweep` (~9) over pairs | GL, CAS |
| B3 | `ScenarioScript.orderedIfLegal` | `compatibilityTurns`, `targetBuild`, ~12 | GL, CAS |

B1's steps are `dropIfLevelChanged(_:drawn:context:)`, `syncMesh(_:meshChanged:update:)`, `syncTier(_:apply:)`,
`syncOrbit(_:camera:)` and `renderNoting(_:lit:context:frame:fallbackFlipped:)` (level drop, mesh, tier, orbit,
render with the fallback flip); PS adopts the mesh, tier, orbit and render steps (it has no level drop).

- **Decision:** lift B1 … B3; Bessel Fountain is written on all of them (its presenter on B1, its fail, sweep and iOS
  compatibility analog on B2 and B3). R03-G06-10 deferred B1 because "the orbit would need a type in the slot"; the
  slot's `drawnOrbit` is a `BoundedOrbit?` today, so that reason is gone, and the game's own uniform calls (between
  the orbit step and the render) stay in the game, which is why B1 is five small steps rather than one call. Each
  game keeps its own call order: the steps are called where the copied lines stood.
- **Guards (byte-identical):** every test method name stays; every scenario entry, step count and expectation stays
  (each adopting game's `scenario-manifest.json` regenerated, `git diff --exit-code`); every probe stays (each
  adopting game's presenter and fault suites on both runtimes with the same probes); HA keeps clearing
  `drawnCluesOn` on a level change (its own line after `dropIfLevelChanged` returns true); B2's `solvesAfter`
  returns nil for a move that does not apply (CAS's `apply == nil`), which skips the pair exactly as today; B3's
  `precheck` keeps each game's own (GL `ordered.count == entry.turns.count`, CAS `!ordered.isEmpty`) and `reached`
  keeps GL's `isSolved`.
- **Not lifted, with reasons:** blocks under eight lines (`advanceGestureClocks`, `cancelPointers`, `canvasAspect`,
  `celebrationFactor`, `comfort`, `programSources`, `catalogEntry`, the controls' reading and button helpers); blocks
  whose words or behaviour differ (`acknowledge`'s sentence, `present`'s feedback enums, `requestHint`'s search, the
  refusal-code parse where GL alone checks `hasPrefix`, HA's and PS's `fail` and `sweep`); the `moves` table of
  `ArchivedScenarioMoves` (one conditional conformance of `ScenarioScript` per protocol, so each game's stays); the
  `deliver` tail (needs a presenter protocol, R03-G05-10's deferral stands); the test files' `inputView(for:)` and
  accepted-step helpers (would change issue texts). RC and HH draw without the lit-frame steps and adopt nothing.
- **Alternatives:** a seventh copy (owner reuse ruling); one generic presenter now (deferred). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios on the shared `ArchivedScenarioBuilder`: rows S001 … S080 keep their archived
  condition and title and run on bf-00((r − 1) mod 5 + 1); cases F001 … F050 likewise, with the case's tick count
  spent before the injection entry. Every seed opens bf-001 (R03-G07-08) and the shared level rules open a level only
  after the one before it is solved (or its band's opening count), and the checked restore refuses a locked level, so
  only levels reachable in at most four certified wins are scripted. The 80 archived seeds are copied from round3.md
  §R03-G07 rows S001 … S080 (lines 8417 … 8496); the fault cases from lines 8501 … 8550.

### R3a The Fountain's analogs (Clarifications Q2 and the clarify answer on legality)

f = the level's first witness step `fountain.step [s, d, k]` (legal from the start, since the witness starts
there); w = the level's certified witness steps (`BesselFountainReplay.actions(for:)` as `fountain.step [slot, dial,
direction]`, dial 0 mode, 1 level, at steps 0, 1, 2, …), then `play.commit`. bf-001's witness is one step:
`fountain.step [0, 1, 1]`.

| Condition | Analog |
|---|---|
| Load/reset | f, `play.restart`: the digest right after `level.open` |
| Win | w, `play.commit`: `level-solved` |
| Failure | f and its inverse alternately until the budget is spent, `play.commit`: `level-failed` |
| Undo/redo | f, `play.undo`, `play.redo`, the inverse of f, `play.redo` refused |
| Replay | w, `play.commit`, `watch.start [L]`, `watch.step` × the kept count, one more refused, `watch.stop` |
| Gesture | w's steps 0 steps apart, `play.commit`: `level-solved` |
| Accessibility | `settings.clues [1]`, `hint.next`, then w and `play.commit` |
| Graphics | w, `play.commit`; the backdrop probes |
| Performance | f and its inverse alternately while the budget allows, then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | f, idle steps: digest unchanged |
| iOS compatibility | w's steps stably sorted by (slot, dial), `play.commit`: the same setting with the same count; |
| | where any sorted step is refused (`levelLimit`, `pumpOverrun`), w's own order (fixed in the manifest) |

Injections: slot beyond range `fountain.step [4, 1, 1]`; not-whole payload `[s, 1, 0.5]` (`r03-g07.not-whole`);
negative parameter `[−1, 1, 1]`; direction beyond range `[s, 1, 2]`; excess object count `[n, 1, 1]` with n the
level's slot count (refused by the play as `unknownControl` when n < 4, outside the declared range when n = 4). The
rejection scenario: values outside the declared ranges, a fractional value, wrong value counts, a step of a fixed slot
(`fixedSlot`), the mode dial of an amplitude slot (`modeLocked`), direction 0 (`badDirection`), a level step beyond L
(`levelLimit`), a step over the pump (`pumpOverrun`), nothing to undo or redo, a locked `level.open`, watching
without a kept solution (`no-solution`); never an undeclared control. Every GL-side fault kind is "step, idle steps"
in the manifest and a named test in `BesselFountainFaultTests`. A rejection whose case no reachable level offers (no
fixed slot on bf-001 … 005, say) uses the first of the reachable five that has one, or is left out with the reason
recorded in the scenario test; never invented.

## R4 Schema-1 example (Clarifications Q4)

- **Decision:** `BesselFountainExperienceCore: SchemaOneExampling` in `BesselFountainSchemaExample.swift`: the
  R03-G07-07 progress value of the fresh opening as a schema-1 payload (the shape
  `BesselFountainSave.migrateOneToTwo` accepts), `exampleExperienceID` "r03-g07.bessel-fountain", seed 0; the shared
  defaults give `schemaOneRestoredDigest()` and `schemaOneMigrationExample()`.
- **Rationale:** the app's X follow-through test restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row in `EXPERIENCES` of `scripts/check_package_manifest.py` (package
  `Packages/ExperiencesRound03/BesselFountain`, scenario manifest, curriculum
  `Core/Resources/BesselFountainCurriculum.json` (digest `0fad9415…44fbcf`), pins `pinnedShaderDigests` of
  `ExperienceTests/BesselFountainGoldenFrameTests.swift`, the 16 names as keyed there, output
  `docs/apps/bessel-fountain/package-manifest.json`). The Fountain keys its fragment pins by file name
  (`bessel-fountain-rim.frag` …), which `PIN_ENTRY`'s name class `[A-Za-z0-9-]+` does not accept; the class gains
  `.` (an addition: every earlier name still matches and the six other rows' outputs are unchanged). Entries wrapped
  over two lines already match (`\s*` spans the line break). A script test plants a dotted name and a wrapped entry.
- **Alternatives:** renaming the pins in `BesselFountainGoldenFrameTests` to `fragment-0 …` (edits a sealed
  R03-G07-09 test and its pinned names for no behaviour); a second script (copy). Rejected.

## R6 Device rows (Clarifications Q5)

- **Decision:** BF-D1 … BF-D8 as in the Clarifications, devices D1, D2, D3 (BF-D3 on D3 only); device scenarios: the
  nine standard ones, `full-playthrough`, `hero`.
- **Rationale:** `check_device_rows.py` finds the manifest, the earlier spec directories and their open device tasks
  (T-R03G0704-017, T-R03G0705-023, T-R03G0706-031, T-R03G0707-024, T-R03G0708-022, T-R03G0709-023) from the
  experience id; no code change.

## R7 Presenter

- **Decision:** `BesselFountainPresenter` in Gradient Locksmith's shape, on the shared pieces: a
  `LitEffectSlot<BesselFountainLitDrawing>` (`requiresLitFrame` true), `WarmProgramSet` over the fourteen programs in
  `BesselFountainShaders.programOrder`, `TierSnapshotCache` of the compiled fountain scene keyed by level, slot modes
  and levels, selection, pending step, highlight and celebration, `LevelSceneCacheSlot`, `PuzzleStatusMirror` plus
  its slot, pump and crown rows, `PuzzlePanelScaffold` with prefix "bf." and rows (slot picker by buttons, Mode down,
  Mode up, Level down, Level up), `PuzzleSummaryText` with prefix "Bessel Fountain." and readings of slots, crowns,
  lids and the pump (the accessibility readings of `BesselFountainInputMap`), `GuideTutorialState<FountainTutorial>`,
  `PuzzleGuideWiring`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy` / `index` / `presenterRefusal`.
  Game parts: `BesselFountainInputView` (a `SceneInteractionView<BesselFountainInteraction>`) hosted by
  `SingleViewHost.installInput` in a `HostedUIView`, the guide and level-list views of
  `BesselFountainGuideViews.swift`, the play refusal words. Probes: backdrop points of class `dark` read from a drawn
  bf-001 frame (chosen at implement from the drawn frame), none on the fallback. The Experience and ExperienceTests
  targets gain the `VisualCoreExperienceHost` product.

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Bessel Fountain by its accessibility
  identifier, wait for the first-frame probe, solve bf-001 with panel buttons (slot 1 selected in one-based display,
  Level up, Check; the witness of bf-001 is `fountain.step [0, 1, 1]`), read "Solved"; a unit test opens without the
  entitlement and expects `.refused(.notEntitled)`. The release check's UI chunk key is `n7` (unused today).
- **Rationale:** button taps, not segmented pickers or timed drags (R02-G21-09).

## R9 Fallback and resource caps (clarify answers)

- **Decision:** the lit drawing's existing `fallbackReason` path hands drawing to `BesselFountainGeometryDrawing`; a
  presenter simulator test forces it through `PresenterChecks.forcedLitFallback` and checks the digest is unchanged
  and no probe is declared. Caps on the simulator: zero live GL objects after teardown, growth under 2 MiB over 12
  open/close cycles, the isolated 16 MB footprint of R03-G07-09. No device number is claimed.
