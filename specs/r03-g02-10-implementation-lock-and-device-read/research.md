# Research: R03-G02-10 — Ripple Clockwork packaging

All items resolved 2026-12-03 from the repository (read-only inspection); no open NEEDS CLARIFICATION. R03-G01-10's
research is the model; where a decision is the same it is restated briefly.

## R1 Candidate registration, not integration

- **Decision:** link Ripple Clockwork's three products into the app target and list it in
  `ExperienceRegistry.candidates`; X-R03-G02's follow-through moves it to `all` and flips `available`.
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; Helix
  took the same path (R03-G01-10, then X-R03-G01). `candidates` is empty today.
- **Alternatives:** link only at X (no candidate to verify); integrate now (premium experience available before its
  gate). Rejected.

## R2 What is lifted from Harmonic Helix

- **Decision:** `ArchivedScenarioPlan` and `ScenarioScript<Core>` into VisualCoreExperience; `HostedUIView` and
  `SingleViewHost` into VisualCoreUI. Helix keeps its public names (`HarmonicHelixScenarios.acceptanceConditions`,
  `faultKinds`, `acceptanceSeeds`, `acceptanceName(_:)`, `faultName(_:)`, `analogLevel(_:)`,
  `acceptanceCondition(_:)`, `acceptanceArchivedLevel(_:)`, `acceptanceTitle(_:)`, `faultKind(_:)`, `faultTicks(_:)`,
  `faultTitle(_:)`) as forwards to its plan value, and `HarmonicHelixScript` becomes
  `ScenarioScript<HarmonicHelixExperienceCore>` plus a small Helix extension (catalog entry lookup, `open`, witness
  play). The game-specific analog choices stay in each game.
- **Rationale:** the archived tables of R03-G01 and R03-G02 are the same apart from seeds and prefixes (checked
  2026-12-03: 12 conditions and 25 fault kinds equal, 80 seeds each); the script touches the core only through
  `ExperienceCore` and `ExperienceInput.validate`; the two UI types contain nothing of the game. 18 more round-three
  games follow the same tables.
- **Guard:** Helix's regenerated `scenario-manifest.json` must be byte-identical (`git diff --exit-code`), and its
  scenario tests pass unchanged.
- **Alternatives:** copy Helix's code (owner reuse ruling); a shared presenter base class (fits two games, bends the
  third); VisualCoreTestSupport for the plan (shipped Scene code builds the manifest; rule R5). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios as Helix's: rows S001 … S080 keep their archived condition and title (archived level,
  seed, config group as text) and run on rc-00((r − 1) mod 5 + 1); cases F001 … F050 likewise, with the case's tick
  count (9 · f) spent before the injection entry. Every seed opens rc-001 (R03-G02-08) and the checked restore
  refuses a locked level, so only levels reachable in at most four certified wins are scripted.
- **Rationale:** `audit_content` counts 80 `acceptance-*` and 50 `fault-*` names; manifest size stays far under
  4 MiB.

### R3a Ripple's analogs

d = dial 0; w = the level's certified witness, played through `RippleClockworkReplay.action(for:in:tick:)` (dial and
selector moves at steps 0, 1, 2, …), then `play.commit`.

| Condition | Analog |
|---|---|
| Load/reset | `dial.turn [d, 1]`, `play.restart`: the digest right after `level.open` |
| Win | w, `play.commit`: `level-solved` |
| Failure | moves of d that spend the budget off the witness, `play.commit`: `level-failed` |
| Undo/redo | `dial.turn [d, 1]`, `play.undo`, `play.redo`, `dial.turn [d, −1]`, `play.redo` refused |
| Replay | w, `play.commit`, `watch.start [L]`, `watch.step` × the kept count, one more refused, `watch.stop` |
| Gesture | w's moves 0 steps apart, `play.commit`: `level-solved` |
| Accessibility | `settings.clues [1]`, `hint.next`, then w and `play.commit` |
| Graphics | w, `play.commit`; the probes of `RippleClockworkFrameProbes` |
| Performance | `dial.set` of every dial to 63 and back to its start, then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | `dial.turn [d, 1]`, idle steps: digest unchanged |
| iOS compatibility | `dial.set` of every dial to its target step, the witness's selector shifts, `play.commit` |

Fault analogs follow Helix's table with Ripple's controls: zero tick `dial.turn [d, 0]` and `selector.shift [0, 0]`
refused; NaN payload `dial.turn [d, 0.5]` refused (`r03-g02.not-whole` or the validator's code, as the core gives
it); negative parameter `dial.set [d, −1]` refused; excess object count `dial.set [3, 0]` and `selector.shift [2, 1]`
refused; catalog mismatch `level.open [101]` refused and a locked level refused; multiple undo stacks `play.undo`
past the start refused; end-of-level save w and `play.commit`; long procedural scene the full sweep on rc-005; every
GL-side kind is "turn, idle steps" in the manifest and a named test in `RippleClockworkFaultTests`.

## R4 Schema-1 example

- **Decision:** `RippleClockworkExperienceCore.schemaOneMigrationExample()` in `RippleClockworkSchemaExample.swift`:
  the R03-G02-07 progress value of the fresh opening as a schema-1 payload (the shape `migrateOneToTwo` accepts),
  returned as a `MigrationExample` that restores through the chain to a valid core.
- **Rationale:** the app's X follow-through test restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row in `EXPERIENCES` of `scripts/check_package_manifest.py` (package
  `Packages/ExperiencesRound03/RippleClockwork`, scenario manifest, curriculum
  `Core/Resources/RippleClockworkCurriculum.json`, pins `pinnedShaderDigests` of
  `ExperienceTests/RippleClockworkGoldenFrameTests.swift`, output `docs/apps/ripple-clockwork/package-manifest.json`)
  and a per-row `shader_names` (Helix: the four it has; Ripple: vertex, fragment-matte, fragment-sheet,
  fragment-path, fragment-node, fragment-ring, fragment-particle). The global `SHADER_NAMES` is replaced; Helix's
  output is unchanged.
- **Alternatives:** a second script (copy); hashing built binaries (toolchain-dependent). Rejected.

## R6 Device rows

- **Decision:** RC-D1 launch, first frame and premium lock; RC-D2 frame time per tier (T-R03G0204-016,
  T-R03G0205-024, T-R03G0209-027); RC-D3 memory per tier, thermal and the 30-minute stress session on D3 only
  (T-R03G0205-024, T-R03G0209-027); RC-D4 touch and spatial interaction, twist feel (T-R03G0206-028); RC-D5 tutorial,
  VoiceOver and Dynamic Type (T-R03G0207-028, VoiceOver non-gating); RC-D6 termination and relaunch mid-level
  (T-R03G0208-026); RC-D7 the full playthrough of levels 1–3 and watching a kept solution; RC-D8 reduce motion and
  reduce flashing. Device scenarios: the nine standard ones, `full-playthrough`, `hero`.
- **Rationale:** `check_device_rows.py` already discovers round-three device tasks (R03-G01-10); no code change.

## R7 Presenter

- **Decision:** `RippleClockworkPresenter` wraps `RippleClockworkLitDrawing` (geometry drawing as the fallback),
  `RippleClockworkInputView` with `RippleClockworkInteraction` (pointer and panel, hosted by `SingleViewHost` in a
  `HostedUIView`) and the guide and level-list views of `RippleClockworkGuideViews.swift` (`RippleClockworkGuideView`,
  `RippleClockworkLevelListView`); its mirror, summary and controls follow
  Helix's presenter shape with three dials and two selectors. Probes: `backdrop-top-left` and
  `backdrop-bottom-right`, class `dark` (the lit drawing clears to black), none on the fallback.

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Ripple Clockwork by its accessibility
  identifier, wait for the first-frame probe, solve rc-001 with panel buttons (dial and selector steppers, Commit),
  read "Solved"; a unit test opens without the entitlement and expects `.refused(.notEntitled)`.
- **Rationale:** button taps, not segmented pickers or timed drags (R02-G21-09).
