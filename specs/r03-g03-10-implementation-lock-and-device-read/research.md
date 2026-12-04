# Research: R03-G03-10 — Prism Symphony packaging

All items resolved 2026-12-04 from the repository (read-only inspection); no open NEEDS CLARIFICATION. R03-G02-10's
research is the model; where a decision is the same it is restated briefly.

## R1 Candidate registration, not integration

- **Decision:** link Prism Symphony's three products into the app target and list it in
  `ExperienceRegistry.candidates`; X-R03-G03's follow-through moves it to `all` and flips `available`.
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; Helix
  and Ripple took the same path. `candidates` is empty today.
- **Alternatives:** link only at X (no candidate to verify); integrate now (premium experience available before its
  gate). Rejected.

## R2 The archived scenario builder (Clarifications Q1)

- **Decision:** a protocol `ArchivedScenarioGame` and a generic `ArchivedScenarioBuilder<Game>` in
  VisualCoreExperience (`ArchivedScenarioBuilder.swift`). The builder holds what both games repeat: `manifest(for:)`
  (id check, plan check, the opening digest, standard + 80 acceptance + 50 fault scenarios in that order, kind
  `game`, the game's round), the nine standard scenarios with `full-playthrough` and `hero`, the switch over the
  twelve conditions of `ArchivedScenarioPlan.condition(_:)` and the switch over the fault kinds of
  `ArchivedScenarioPlan.faultKind(_:)`. The game supplies its opening, its level moves (`open`, `win`, `reach`,
  `playInput`, `playRejections`, `fail`, `watch`, `sweep`, `setToTarget`), its nudge and the nudge's inverse (the
  first accepted move of Load/reset, Undo/redo, Backgrounding, unavailable optional feature, multiple undo stacks
  and the default fault kind), its accessibility prelude (Helix: `settings.clues [1]`; Ripple and Prism also
  `hint.next`), its four injection lists (zero tick, NaN, negative, excess; the first entry spends the case's ticks,
  the rest one step each) and its frame probes.
- **Differences found by `diff` (2026-12-04)** between the two existing dispatches, all expressible by the game's
  values: Ripple's accessibility prelude adds `hint.next`; Ripple's zero-tick list adds `selector.shift [0, 0]`;
  the excess lists differ (`dial.set [6, 0]` and `dial.set [dials, 0]` for Helix, `dial.set [3, 0]` and
  `selector.shift [2, 1]` for Ripple); the hero probe tables are named differently. Everything else (order, names,
  seeds, the `require` invariants, which analogs record digests) is equal.
- **Guard:** each game's regenerated `scenario-manifest.json` must be byte-identical (`git diff --exit-code`), and
  its scenario tests pass unchanged; the earlier games keep their public names as forwards.
- **Alternatives:** a third copy (owner reuse ruling); closures instead of a protocol (no associated core type, more
  allocation, harder to document). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios as both earlier games: rows S001 … S080 keep their archived condition and title and run
  on ps-00((r − 1) mod 5 + 1); cases F001 … F050 likewise, with the case's tick count (9 · f) spent before the
  injection entry. Every seed opens ps-001 (R03-G03-08) and the checked restore refuses a locked level, so only
  levels reachable in at most four certified wins are scripted. The 80 archived seeds are copied from round3.md
  §R03-G03 rows S001 … S080 (lines 4157 … 4236).

### R3a Prism's analogs (Clarifications Q2)

a = the level's first adjustable prism; w = the level's certified witness turns
(`PrismSymphonyReplay.turnActions(for:)`: `prism.turn [p, ±1]` at steps 0, 1, 2, …), then `play.commit`.

| Condition | Analog |
|---|---|
| Load/reset | `prism.turn [a, 1]`, `play.restart`: the digest right after `level.open` |
| Win | w, `play.commit`: `level-solved` |
| Failure | ±1 turns of a that spend the whole budget off the witness, `play.commit`: `level-failed` |
| Undo/redo | `prism.turn [a, 1]`, `play.undo`, `play.redo`, `prism.turn [a, −1]`, `play.redo` refused |
| Replay | w, `play.commit`, `watch.start [L]`, `watch.step` × the kept count, one more refused, `watch.stop` |
| Gesture | w's turns 0 steps apart, `play.commit`: `level-solved` |
| Accessibility | `settings.clues [1]`, `hint.next`, then w and `play.commit` |
| Graphics | w, `play.commit`; the probes of `PrismSymphonyFrameProbes` |
| Performance | `prism.turn [a, 1]` while the budget allows, then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | `prism.turn [a, 1]`, idle steps: digest unchanged |
| iOS compatibility | `prism.set` of every adjustable prism whose target differs from its start, `play.commit` |

Injections: zero tick `prism.turn [a, 0]`; NaN payload `prism.turn [a, 0.5]` (`r03-g03.not-whole`); negative
parameter `prism.set [a, −1]`; excess object count `prism.set [24, 0]` (outside the declared range) and
`prism.turn [n, 1]` with n the level's prism count (`unknownControl`). The rejection scenario: values outside the
declared ranges, a fractional value, wrong value counts, a turn of 0 and of 2 out of range, a fixed prism
(`fixedPrism`), an index beyond the prism's transfers (`indexOutOfRange`), nothing to undo or redo, a locked
`level.open`, watching without a kept solution; never an undeclared control. Every GL-side fault kind is "turn, idle
steps" in the manifest and a named test in `PrismSymphonyFaultTests`.

## R4 Schema-1 example (Clarifications Q4)

- **Decision:** `PrismSymphonyExperienceCore.schemaOneMigrationExample()` in `PrismSymphonySchemaExample.swift`: the
  R03-G03-07 progress value of the fresh opening as a schema-1 payload (the shape `migrateOneToTwo` accepts),
  returned as a `MigrationExample` that restores through the chain to a valid core.
- **Rationale:** the app's X follow-through test restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row in `EXPERIENCES` of `scripts/check_package_manifest.py` (package
  `Packages/ExperiencesRound03/PrismSymphony`, scenario manifest, curriculum
  `Core/Resources/PrismSymphonyCurriculum.json`, pins `pinnedShaderDigests` of
  `ExperienceTests/PrismSymphonyGoldenFrameTests.swift`, shader names vertex, fragment-voice, fragment-prism,
  fragment-ring, fragment-link, output `docs/apps/prism-symphony/package-manifest.json`). The two other rows and
  their outputs are unchanged apart from the renewed hashes of the adopted scenario files.
- **Alternatives:** a second script (copy); hashing built binaries (toolchain-dependent). Rejected.

## R6 Device rows (Clarifications Q5)

- **Decision:** PS-D1 … PS-D8 as in the Clarifications, devices D1, D2, D3 (PS-D3 on D3 only); device scenarios: the
  nine standard ones, `full-playthrough`, `hero`.
- **Rationale:** `check_device_rows.py` finds the manifest, the earlier spec directories and their open device tasks
  from the experience id; no code change.

## R7 Presenter

- **Decision:** `PrismSymphonyPresenter` wraps `PrismSymphonyLitDrawing` (geometry drawing as the fallback),
  `PrismSymphonyInputView` with `PrismSymphonyInteraction` (pointer and panel, hosted by `SingleViewHost` in a
  `HostedUIView`) and the guide and level-list views of `PrismSymphonyGuideViews.swift`; its mirror, summary and
  controls follow Ripple's presenter shape with the level's adjustable prisms (turn ±1, set) instead of dials and
  selectors. Probes: `backdrop-top-left` and `backdrop-bottom-left`, class `dark` (the lit drawing clears to black,
  `PrismSymphonyLook` `clearColor` (0, 0, 0, 1)), none on the fallback. The Experience target gains the
  `VisualCoreExperienceHost` product, as Ripple's has.

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Prism Symphony by its accessibility
  identifier, wait for the first-frame probe, solve ps-001 with panel buttons (prism turn buttons, Commit), read
  "Solved"; a unit test opens without the entitlement and expects `.refused(.notEntitled)`.
- **Rationale:** button taps, not segmented pickers or timed drags (R02-G21-09).
