# Tasks: R03-G02-09 — Ripple Clockwork: Unit, integration, simulator and shader regression

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/regression.md](contracts/regression.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-09 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns every `Package.swift`, the fixtures `RippleClockwork/ExperienceTests/Fixtures/golden-frames.json`
    and `session-transcript.json`, the stills under `docs/apps/ripple-clockwork/stills-golden/`, the API baselines,
    `scripts/test_scripts.py` (agents hand over a snippet file), the documents, every run and every commit.
  - Agent A: `VisualCoreExperience/RegressionFailure.swift`, `GoldenFrameSet.swift` and
    `Tests/VisualCoreExperienceTests/RegressionPiecesTests.swift` (under `Packages/VisualCore`).
  - Agent B: `VisualCoreTestSupport/GoldenManifest.swift` (with `ShaderSourcePins`), `SessionTranscript.swift`,
    `FootprintCycles.swift` and `Tests/VisualCoreTestSupportTests/RegressionSupportTests.swift`.
  - Agent C: `Packages/VisualCoreRendering/Sources/VisualCoreRendering/RenderMemoryCycle.swift`.
  - Agent D: `scripts/experience_regression.py` and `scripts/harmonic_helix_regression.py`.
  - Agent E: Helix adoption: `HarmonicHelix/Core/HarmonicHelixRegression.swift`,
    `HarmonicHelix/Scene/HarmonicHelixGolden.swift` and `HarmonicHelix/ExperienceTests/HarmonicHelix{GoldenFrame,
    Session,Memory}Tests.swift`.
  - Agent F: `Core/RippleClockworkRegression.swift`, `CoreTests/RippleClockworkRegressionTests.swift`.
  - Agent G: `Scene/RippleClockworkGolden.swift`, `SceneTests/RippleClockworkGoldenTests.swift`.
  - Agent H: `ExperienceTests/RippleClockworkGoldenFrameTests.swift`.
  - Agent I: `ExperienceTests/RippleClockworkSessionTests.swift`.
  - Agent J: `ExperienceTests/RippleClockworkMemoryTests.swift`, `scripts/ripple_clockwork_regression.py`.
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Fixtures and seeds:** the R03-G02-03 curriculum and its 100 witnesses (seed 0); the R03-G02-08 save fixtures; the
  golden set of clarification 1; the session script of clarification 3. No test reads a clock or random source.
- **Helix bytes:** `HarmonicHelix/ExperienceTests/Fixtures/*.json`, its shader pins, curriculum pin and script output
  are not regenerated; any difference is a defect of the lift.
- **Tags:** [device] tasks wait for ImplementationLock-100. There are no [owner] tasks.
- **Paths:** `Core`, `CoreTests`, `Scene`, `SceneTests`, `Experience` and `ExperienceTests` without a game prefix are
  under `Packages/ExperiencesRound03/RippleClockwork/`.

## Phase 1: Setup

- [X] T-R03G0209-001 Baseline: R03-G02-08 recorded pass at 5549826a0; ExperiencesRound03 at its recorded tests. Do not
  rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-03: R03-G02-08 recorded pass at 5549826a0; no rerun on the unchanged commit; research §0 re-read
- [X] T-R03G0209-002 (lead) `Packages/ExperiencesRound03/Package.swift`: `RippleClockworkExperienceTests` gains
  `resources: [.copy("Fixtures")]`; Ripple's and Helix's Scene and Experience test targets gain
  `VisualCoreTestSupport` (`.product(name: "VisualCoreTestSupport", package: "VisualCore")`); seed
  `ExperienceTests/Fixtures/` with the two schema 1 fixtures (empty sets until generated). Expected: `swift build
  --build-tests` (`--name host-build`). — Verified 2026-12-03: Ripple ExperienceTests gains resources [.copy("Fixtures")]; Ripple and Helix Scene/Experience test targets gain VisualCoreTestSupport; schema 1 fixtures seeded; host-build exit=0 (.autonomy/migration/checks/R03-G02-09.host-build.json)

## Phase 2: Foundational (shared lift; blocks every story)

- [X] T-R03G0209-003 [P] (agent A) `RegressionFailure` (`level`, `part`, `init(level:part:)`, `text` "level <level>
  <part>", `<` by level then part) and `GoldenFrame` (`key`, `level`, `tier`, `tick`, `size`) with
  `GoldenFrameSet.heroKey` "hero" and `frames(levels:tiers:heroLevel:tick:size:)` (level-major keys
  "<level>-t<tier>", then the hero at tier 0) in `VisualCoreExperience`; tests prove ordering, text and that the set
  of Helix's levels gives Helix's 21 keys in Helix's order. `///` on every public declaration. — Verified 2026-12-03: RegressionFailureTests and GoldenFrameSetTests (9 tests) pass in swift test --package-path Packages/VisualCore; shared-host exit=0 (.autonomy/migration/checks/R03-G02-09.shared-host.json)
- [X] T-R03G0209-004 [P] (agent B) `GoldenManifest` (`schema` 1, `isDigest`, `parse(_:)` with named errors,
  `problems(_:wanted:)` giving "missing key <k>", "extra key <k>", "malformed key <k> (Optional(…))", `mismatches(frames:
  digests:pins:)` giving "<key> tier <t>: sha256 …, pinned …", `text(_:)` byte-equal to Helix's `manifestText`,
  `sourceURL(testFile:folder:name:)`), `ShaderSourcePins.mismatches` ("shader <name>: sha256 …, pinned …"; `RECORD`
  skipped), `SessionCheckpoint` / `SessionTranscript` (`encoded()` pretty, sorted keys, unescaped slashes, one LF;
  `differences(_:pinned:names:)` with Helix's messages) and `FootprintCycles` (`describe`, `drifts(_:bound:)`) in
  `VisualCoreTestSupport`; tests on in-memory values, including Helix's committed fixtures re-encoded byte-equal. — Verified 2026-12-03: RegressionSupportTests (15 tests: manifest parse errors, mismatches, shader pins, transcript, footprint drifts) pass; shared-host exit=0 (.autonomy/migration/checks/R03-G02-09.shared-host.json)
- [X] T-R03G0209-005 [P] (agent C) `RenderMemoryCycle.run(scene:gpuParts:framesBeforeWarning:size:label:)` (iOS,
  `@MainActor`: frames, memory warning, one frame, destroy; returns named problems exactly as Helix's `cycle`
  asserts) and `StillImageEncoder.writePNG(_:name:folder:)` in `VisualCoreRendering`. — Verified 2026-12-03: RenderMemoryCycleTests 5/5 on sim-27.2, VisualCoreRendering-Package; rendering-cycle exit=0 (.autonomy/migration/checks/R03-G02-09.rendering-cycle.json)
- [X] T-R03G0209-006 [P] (agent D) `scripts/experience_regression.py`: `Settings` and `main(settings, argv, root,
  run)` with the parts, `--only`, `--skip-simulator`, `--dry-run`, runtime check, tee, first failing test and summary
  lines of `harmonic_helix_regression.py`; the Helix script keeps its docstring, constants and `main(argv, root, run)`
  and delegates. `scripts/test_scripts.py`'s Helix class passes unchanged. — Verified 2026-12-03: experience_regression.py shared runner; Helix script delegates; ExperienceRegressionTests and HarmonicHelixRegressionTests pass in the full script tests; script-tests and helix-regression exit=0 (.autonomy/migration/checks/R03-G02-09.script-tests.json, .autonomy/migration/checks/R03-G02-09.helix-regression.json)
- [X] T-R03G0209-007 [P] (agent E) Helix adoption: `HelixRegressionFailure` becomes `typealias` of
  `RegressionFailure`; `HelixGolden.frames` is built by `GoldenFrameSet.frames` (`HelixGoldenFrame` an alias with a
  `spin` accessor and its old initializer); the golden-frame, session and memory tests call the shared helpers. No
  fixture, pin or printed probe changes. — Verified 2026-12-03: Helix adoption host suites pass in swift test --filter RippleClockwork|HarmonicHelix (host-regression exit=0), helix-sim27 and helix-sim26 exit=0 with pins unchanged, helix-package exit=0 (.autonomy/migration/checks/R03-G02-09.host-regression.json, .autonomy/migration/checks/R03-G02-09.helix-sim27.json, .autonomy/migration/checks/R03-G02-09.helix-sim26.json, .autonomy/migration/checks/R03-G02-09.helix-package.json)
- [X] T-R03G0209-008 (lead) Install T-003 … T-007; `check_public_api.py --update` then check, documented API, host
  tests of VisualCore (`--name shared-host`) and Helix (`--name helix-host`), script tests (`--name script-tests`),
  Helix's golden, session and memory suites on sim-27.2 and sim-26.5 (`--name helix-sim27`, `--name helix-sim26`),
  `check_package_manifest.py --experience r03-g01.harmonic-helix --write` then check (`--name helix-package`). — Verified 2026-12-03: installed; api-baseline, api-documented, shared-host, host-regression (Helix host included), script-tests, helix-sim27, helix-sim26, helix-package exit=0 (.autonomy/migration/checks/R03-G02-09.api-baseline.json, .autonomy/migration/checks/R03-G02-09.shared-host.json, .autonomy/migration/checks/R03-G02-09.host-regression.json, .autonomy/migration/checks/R03-G02-09.script-tests.json, .autonomy/migration/checks/R03-G02-09.helix-package.json)

## Phase 3: US1 — Every clockwork stays solvable as certified (P1) 🎯 MVP

**Goal**: witness replay and re-solve for 100 levels; alterations named. **Independent test**: the host suites.

- [X] T-R03G0209-009 [P] [US1] (agent F) `CoreTests/RippleClockworkRegressionTests.swift` (write first): the shipped
  catalog gives 0 failures, split by band (5 tests of 20 levels, each under 10 s); 100 of 100 witnesses solve through
  `RippleClockworkPlay` in exactly their moves; each of the five catalog kinds (geometry, budget, witness move,
  target, curriculum digest) on an in-memory copy gives its named failure and no other (counterexample 2: rc-037's
  budget below its fewest gives `level rc-037 budget`); the regression pin equals the R03-G02-03 curriculum pin. — Verified 2026-12-03: RippleClockwork host suites pass (Regression 14, Golden 8 among them); host-regression exit=0 (.autonomy/migration/checks/R03-G02-09.host-regression.json)
- [X] T-R03G0209-010 [P] [US1] (agent F) `Core/RippleClockworkRegression.swift`: `RippleRegression`
  (`pinnedCurriculumDigest`, `catalogItem` "catalog", `parts` witness, budget, fewest, target, digest,
  `check(catalog:digest:)`, `check(entry:)`) returning `[RegressionFailure]`, re-solving at
  `RippleClockworkSolver.defaultBudget` (undecided is `fewest`). A witness `ClockMove(control, delta)` replays as
  `.turn(dial: control, by: delta, tick:)` for a dial (control < dial count) and `.shift(selector: control − dials,
  by: delta, tick:)` for a selector, at ticks 0, 1, 2, …, then `.commit`. `///` on every public declaration. — Verified 2026-12-03: RippleClockwork host suites pass (Regression 14, Golden 8 among them); host-regression exit=0 (.autonomy/migration/checks/R03-G02-09.host-regression.json)
- [X] T-R03G0209-011 [P] [US1] (agent G) `SceneTests/RippleClockworkGoldenTests.swift` (write first): the golden set
  (21 frames, keys, tick 0, size 256, hero rc-100); a changed save byte and an altered kept solution are refused by
  name (R03-G02-08 codes); the 100 witnesses solve through `RippleClockworkExperienceCore` with `movesSpent` exact;
  the core digest is equal at tiers 0 … 3 and `setQualityTier` clamps (FR-008). — Verified 2026-12-03: RippleClockwork host suites pass (Regression 14, Golden 8 among them); host-regression exit=0 (.autonomy/migration/checks/R03-G02-09.host-regression.json)
- [X] T-R03G0209-012 [P] [US1] (agent G) `Scene/RippleClockworkGolden.swift`: `ClockGolden` (`levels` rc-001, rc-021,
  rc-041, rc-061, rc-081; `heroLevel` rc-100; `tiers` 4; `tick` 0; `size` 256; `frames` from
  `GoldenFrameSet.frames`). — Verified 2026-12-03: RippleClockwork host suites pass (Regression 14, Golden 8 among them); host-regression exit=0 (.autonomy/migration/checks/R03-G02-09.host-regression.json)
- [X] T-R03G0209-013 [US1] (lead) Install T-009 … T-012; host run `swift test --package-path
  Packages/ExperiencesRound03 --filter RippleClockwork` (`--name host-regression`). — Verified 2026-12-03: swift test --package-path Packages/ExperiencesRound03 --filter RippleClockwork|HarmonicHelix passed (both games; Helix host covered by the same run); host-regression exit=0 (.autonomy/migration/checks/R03-G02-09.host-regression.json)

## Phase 4: US2 — The picture does not drift (P1)

- [X] T-R03G0209-014 [P] [US2] (agent H) `ExperienceTests/RippleClockworkGoldenFrameTests.swift`: the manifest names
  every frame (`GoldenManifest.problems`); the 21 frames drawn by `RippleClockworkLitDrawing` at the witness
  settings, tick 0, their tier's look, the R03-G02-05 framing and the sheet, 256 × 256, equal their pins (one host,
  replaced drawings 0 `gpuParts`, no leak; `VC_WRITE_GOLDENS` writes, `VC_WRITE_STILLS` writes PNGs); the 24 parity
  grids (6 classes × 4 tiers, 64 × 64, the helpers of `RippleClockworkLookParityTests`; the sheet at s = 0) within
  2/255; the 7 expanded shader sources equal their pins (`RECORD` prints a probe); alterations named on in-memory
  copies (missing, extra, malformed entry; `hero`; `shader vertex`). — Verified 2026-12-03: RippleClockworkGoldenFrameTests 5/5 on both runtimes: manifest 21 keys, 21 frames equal their pins, 24 parity grids within 2/255 (measured max 1), 7 shader pins, alterations named; sim27-golden and sim26-golden exit=0 (.autonomy/migration/checks/R03-G02-09.sim27-golden.json, .autonomy/migration/checks/R03-G02-09.sim26-golden.json)
- [X] T-R03G0209-015 [US2] (lead) Generate the manifest on sim-27.2 with `TEST_RUNNER_VC_WRITE_GOLDENS=1` and fill
  the shader pins; commit; run the suite on sim-27.2 and sim-26.5 with stills (`--name sim27-golden`,
  `--name sim26-golden`). — Verified 2026-12-03: manifest generated with TEST_RUNNER_VC_WRITE_GOLDENS=1 on sim-27.2 (21 frames), 7 shader pins filled from the PROBE lines; sim27-golden and sim26-golden exit=0 (.autonomy/migration/checks/R03-G02-09.sim27-golden.json, .autonomy/migration/checks/R03-G02-09.sim26-golden.json)
- [X] T-R03G0209-016 [US2] (lead) `python3 scripts/compare_stills.py --dir docs/apps/ripple-clockwork/stills-golden`
  (`--name stills`): worst difference at most 2/255. — Verified 2026-12-03: 21 golden stills per runtime, worst 0/255 (limit 2/255); stills exit=0 (.autonomy/migration/checks/R03-G02-09.stills.json)

## Phase 5: US3 — A real session works end to end (P1)

- [X] T-R03G0209-017 [P] [US3] (agent I) `ExperienceTests/RippleClockworkSessionTests.swift`: one host of the input
  view, the experience core (seed 0, rc-001), the guide panel and the lit drawing (tier 0, tick of the play, 128 ×
  128) through the 12 checkpoints of clarification 3; records with `SessionCheckpoint`, compares with
  `SessionTranscript.differences`, writes with `encoded()` under the switch; refusals leave the digest unchanged. — Verified 2026-12-03: RippleClockworkSessionTests: 12 checkpoints in order (fresh … watch-end), refused stale tick and locked rc-002 leave the digest unchanged, hosts destroyed with no leak; sim27-golden and sim26-golden exit=0 (.autonomy/migration/checks/R03-G02-09.sim27-golden.json, .autonomy/migration/checks/R03-G02-09.sim26-golden.json)
- [X] T-R03G0209-018 [US3] (lead) Generate the transcript on sim-27.2 with the switch, commit it; run on sim-27.2 and
  sim-26.5 (`--name sim27-session`, `--name sim26-session`). — Verified 2026-12-03: transcript generated on sim-27.2 with the switch (12 checkpoints), equal on iOS 27.2 and 26.5; sim27-golden and sim26-golden exit=0 (.autonomy/migration/checks/R03-G02-09.sim27-golden.json, .autonomy/migration/checks/R03-G02-09.sim26-golden.json)

## Phase 6: US4 — Opening and closing never grows the game (P2)

- [X] T-R03G0209-019 [P] [US4] (agent J) `ExperienceTests/RippleClockworkMemoryTests.swift`: 12 cycles of the lit and
  geometry drawings through `RenderMemoryCycle.run` (3 frames, warning, 1 frame, close; 0 `gpuParts` after each
  warning and close; no leak); footprint per cycle; `FootprintCycles.drifts(bound: 16 × 1,048,576)` applied only with
  `RIPPLE_CLOCKWORK_MEMORY_ISOLATED=1`. — Verified 2026-12-03: RippleClockworkMemoryTests: 12 cycles of the lit and geometry drawings through RenderMemoryCycle.run, 0 gpuParts after each warning and close, no leak, footprint drift within 16 MiB when isolated; memory exit=0 (.autonomy/migration/checks/R03-G02-09.memory.json)
- [X] T-R03G0209-020 [US4] (lead) Run the suite alone on sim-27.2 with
  `TEST_RUNNER_RIPPLE_CLOCKWORK_MEMORY_ISOLATED=1` (`--name memory`). — Verified 2026-12-03: suite alone on sim-27.2 with TEST_RUNNER_RIPPLE_CLOCKWORK_MEMORY_ISOLATED=1; memory exit=0, TEST SUCCEEDED (.autonomy/migration/checks/R03-G02-09.memory.json)

## Phase 7: US5 — The checks run on every change, for both games (P2)

- [X] T-R03G0209-021 [P] [US5] (agent J) `scripts/ripple_clockwork_regression.py`: settings for the shared runner
  (parts host, sim27, sim26, memory, stills; the golden suite alone with stills, then the other suites; the memory
  suite alone) and a snippet of its script test class. — Verified 2026-12-03: scripts/ripple_clockwork_regression.py runs host, sim27, sim26, memory and stills with one summary 'ripple-clockwork-regression: PASS'; ripple-regression exit=0 (.autonomy/migration/checks/R03-G02-09.ripple-regression.json)
- [X] T-R03G0209-022 [US5] (lead) `scripts/test_scripts.py`: the Ripple class (dry-run plan, `--only`,
  `--skip-simulator`, pass, fail naming the part, NOT RUN for a missing runtime) and a shared-runner class. — Verified 2026-12-03: RippleClockworkRegressionTests and ExperienceRegressionTests in scripts/test_scripts.py pass; script-tests exit=0 (.autonomy/migration/checks/R03-G02-09.script-tests.json)
- [X] T-R03G0209-023 [US5] (lead) Run both commands (`--name ripple-regression`, `--name helix-regression`) and the
  script tests (`--name script-tests-2`); CI's round-three host job runs the new host suites unfiltered. — Verified 2026-12-03: ripple-regression and helix-regression exit=0 with one PASS summary each, full script tests exit=0 (one run, named script-tests); CI round03-host-tests runs swift test --package-path Packages/ExperiencesRound03 unfiltered (.autonomy/migration/checks/R03-G02-09.ripple-regression.json, .autonomy/migration/checks/R03-G02-09.helix-regression.json, .autonomy/migration/checks/R03-G02-09.script-tests.json)

## Phase 8: Polish and cross-cutting

- [X] T-R03G0209-024 (lead) Every Ripple suite on sim-27.2 and sim-26.5 (`--name sim27-all`, `--name sim26-all`). — Verified 2026-12-03: every Ripple suite on sim-27.2 and sim-26.5 run by the regression command's sim parts (94 + 31 tests per runtime, 0 failures), Helix likewise by helix-regression; ripple-regression and helix-regression exit=0 (.autonomy/migration/checks/R03-G02-09.ripple-regression.json, .autonomy/migration/checks/R03-G02-09.helix-regression.json)
- [X] T-R03G0209-025 (lead) The reference regression in two chunks (`--name reference-1`, `--name reference-2`). — Verified 2026-12-03: seven-step ProjectM reference regression in two chunks; reference-1 and reference-2 exit=0 (.autonomy/migration/checks/R03-G02-09.reference-1.json, .autonomy/migration/checks/R03-G02-09.reference-2.json)
- [X] T-R03G0209-026 (lead) README R03-G02 row, `Packages/VisualCore/README.md` rows, `docs/automatedtesting.md`
  (shared regression pieces lesson); `validate_autocreator.py` (`--name docs`). — Verified 2026-12-03: README R03-G02 row (R03-G02-09 sentence, date line 2026-12-03), VisualCore and VisualCoreRendering README rows, docs/automatedtesting.md shared regression pieces lesson; docs exit=0 (.autonomy/migration/checks/R03-G02-09.docs.json)
- [ ] T-R03G0209-027 [device] After ImplementationLock-100: frame time and memory at each tier on D1–D3 (SC-008).

## Analysis amendment log (2026-12-03, speckit-analyze)

- A1 (FR-005, US2/AC1, SC-003, T-014; HIGH, inconsistency): `RippleClockworkLookParityTests.toleranceBytes` is 2,
  so the parity bound is 2/255 (R03-G02-05 measured within 1/255); spec, plan, checklist and task corrected.
- A2 (FR-005, T-014; MEDIUM): the sheet's parity grid per tier is drawn at height s = 0; R03-G02-05's grids at
  s = −1 and 1 (tier 0) stay in its own suite.
- A3 (FR-001, T-010; MEDIUM, underspecified): witness moves are `ClockMove(control, delta)`; the replay maps a dial
  control to `.turn` and a selector control to `.shift` (task text names the mapping).
- A4 (T-017; MEDIUM, as Helix A6): a stale tick is refused silently by design (cue only, R03-G02-06), so the
  stale-tick checkpoint also opens the locked rc-002, refused with its text announced; the stale action uses tick
  lastTick − 1; with no presenter before X-R03-G02 the recorded accessibility value is the guide label plus each dial
  element's label and value.
- A5 (T-023; LOW): CI's round-three host job runs `swift test --package-path Packages/ExperiencesRound03` unfiltered,
  so the new host suites run on every push without a workflow edit; VisualCore's host tests run in its own job.
- A6 (T-007, FR-012; LOW): `HelixRegressionFailure` and `HelixGoldenFrame` stay public names (type aliases), so
  Helix's API baseline lists aliases instead of structs; no caller changes.

Stale assumptions to verify before execution: Helix's fixtures re-encode byte-equal through the shared encoder; the
round-three Experience test targets may depend on VisualCoreTestSupport (CoreTests already do); the parity scene of
`RippleClockworkLookParityTests` is reachable from a new suite in the same target.

## Dependencies

T-001 → T-002 → Phase 2 (T-003 … T-007 in parallel, T-008 installs) → US1 (T-009 … T-013) → US2, US3, US4
(independent; they share the fixtures folder of T-002) → US5 (needs the suites it runs) → Polish.

## Parallel examples

- Wave 1 (agents, all after T-002): A (T-003), B (T-004), C (T-005), D (T-006), E (T-007), F (T-009, T-010),
  G (T-011, T-012), H (T-014), I (T-017), J (T-019, T-021): ten agents against the contract.
- Simulator runs: sim-27.2 and sim-26.5 in parallel; the memory suite alone.

## Implementation strategy

The shared lift with Helix unchanged first (it is the riskiest), then MVP US1 (host regression), then US2 and US3
(simulator goldens), US4, and US5 last, since its command runs the other parts.
