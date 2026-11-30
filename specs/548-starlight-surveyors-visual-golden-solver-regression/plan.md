# Implementation Plan: R02-G25-08 — Starlight Surveyors: visual golden and solver regression

**Branch**: `548-starlight-surveyors-visual-golden-solver-regression` (spec directory only; work on `main`) | **Date**:
2026-11-30 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/548-starlight-surveyors-visual-golden-solver-regression/spec.md`

## Summary

Add Starlight Surveyors' regression net on Crystal Quarry's feature-538 pattern: a host solver regression over all 100
levels (the generated level equal to its witness's level part by part and by fingerprint; exact witness replay with
per-action fingerprints, state digests and commit report, a win on exactly the final `commit` and on no proper prefix
of the actions before `commit` followed by `commit`; exact re-solve to the witness's actions with `countsByDepth`
equal to the counterexample's and the difficulty's and its last entry equal to the counterexample's `states`,
`nearestMissLoss`, `nearestMiss` and `nearestMissFailure` equal to the counterexample's `nearestMiss`, `moves` and
`failure`, `posesSettled` and `passing` equal to the difficulty's, and `work` equal to the difficulty's and at most
`workBound`; sixteen named alterations); a code-only golden set of 17 frame descriptions (`StarlightSurveyorsGolden`,
DEBUG or VISUALCORE_AUTOMATION only, pinned in `golden-frames.json` with SHA-256 digests, a 1/8-pixel quantum fallback
and a self-check; the palette and material table taken whole); simulator tests that render the 17 frames against
their descriptions with no fallback and bound memory over 12 open–draw–warn–close cycles; a named CI step and a local
command. The release check's forbidden-symbol list gains `StarlightSurveyorsGolden`. Unlike feature 538, no geometry
helper is extracted: every count the description needs already has one source in the Core. Research:
[research.md](research.md). Data: [data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md).
Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-30, read-only)**: `StarlightSurveyorsSolver.solve(_:maxDepth:)` returns `StarlightSurveyorsSolution`
(`moves`, `actions` ending with a lock and `commit`, `work`, `countsByDepth`, `posesSettled`, `passing`,
`nearestMissLoss`, `nearestMiss`, `nearestMissFailure`, `length`; `workBound` 486,031) and
`StarlightSurveyorsSolver.actions(_:)` maps moves to actions; `StarlightSurveyorsBandProfile.band(_:).plan` is 3, 4,
5, 6, 7 and `StarlightSurveyorsProgress.band(of:)` gives a level's band; the witness type
(`Core/Content/StarlightSurveyorsWitness.swift`, schema 1) decodes the 100 witness files (number, level, actions,
`digests` of 16 hex, `fingerprints` after `begin`, after `dismissTutorial` on levels 1 … 3 and after each action,
report `StarlightSurveyorsWitnessReport(report:)`, counterexample `depth`, `states`, `countsByDepth`, `nearestMiss`
(a `StarlightSurveyorsLoss`), `moves`, `failure`, `failureWords`, difficulty `work`, `countsByDepth`, `posesSettled`,
`passing`, `nearestMiss`, skipped) and `StarlightSurveyorsWitness.digest(_:)` hashes a
`StarlightSurveyorsPuzzle.Position(pose:locks:actionsSpent:)`; read 2026-11-30 from the files: every
`countsByDepth` of a counterexample equals the difficulty's and ends with its `states`, catalog work 39 (level 1) …
3,234 (level 92), budgets 8 … 19, 5 … 12 actions; `StarlightSurveyorsLevel`'s public initialiser throws `.level(name)`
and refuses a level the rules reject, including a start that wins (13 parts: id, seed, difficulty, stars, lenses,
near, zooms, zoom, start, turnable, checkpoints, budget, tutorial);
`StarlightSurveyorsExperienceCore.generated(number:)`, `level(number:)`, `freshPlay(of:)` and `levelNumber(forSeed:)`
exist; `StarlightSurveyorsScenarios.certifiedActions(_:)`
(the commit not included, the final lock included), `heroEntries`, `commitFailsEntries`, `manifestSeed` (0) and
`seed(forLevel:)` exist; `StarlightSurveyorsSceneSnapshot(play:crystalFraction:levelNumber:time:)` leaves preview,
grabbed ring, inspection and orbit at their defaults and exposes `stage`, `pose`, `locks`, `report`, `failure` (the
play's, else the report's prediction), `actionsLeft`, `budget`, `crystalFraction`, `drawnPairs`, `ghostPairs`,
`isHeld(lens:)`, `isCommitted`, `isWon`; `StarlightSurveyorsSceneGeometry` has `camera(aspect:)` (the authored view),
`project(_:camera:)` (view coordinates 0 … 1, nil behind the eye), `referencePoints(_:)` (nine kinds) and
`paintOrder(_:)` (28 element kinds, tier-independent: it lays out at tier 0), and internally `Layout`,
`instrumentPieces(_:)` and `spritePieces(_:)`, whose pieces carry the `broken` mark (failure lenses, gap line, glare
cross, designated star, edge and tray markers, the `unfinished` pip, set only in stage `failed` or `result`);
`StarlightSurveyorsPalette.all` (internal, 26 entries) and `StarlightSurveyorsMaterial` (internal, 32 cases, codes
0 … 31); `StarlightSurveyorsTier.all` (level-0 … level-2); the instrument scene's `release()`, `liveObjectCount` and
`fallbackReason` exist and the presenter calls `release()` in `teardown` and in `shedCaches()` (memory warning) and
forwards `fallbackReason`; `ProcessMemory.footprint()` (VisualCoreRendering); the feature-543 frame-check helpers are
`StarlightSurveyorsTest` (1,152 × 768, levels 1, 21, 41, 61, 81 at seeds 0, 20, 40, 60, 80, the 6-pixel clearance, the
colour tolerances, `open`, `pin`, `issue`, `still`, `settledTime`, `referencePixels`, `checkFrame`);
`StableHash.sha256Hex` is in VisualCoreMath, already a Core dependency; seeds 2_541 … 2_548 are taken in
Starlight Surveyors' tests, 2_549 nowhere; CI half b's filter already includes `StarlightSurveyors`; locally Starlight
Surveyors runs in round-two host chunk 1. R02-G25-05 and 06 are recorded; R02-G25-07 (saves) is in progress, so the
golden baseline is pinned only after it is recorded.
**Language/Version**: Swift 6 and Python 3. **Primary dependencies**: the Starlight Surveyors Core,
`StableHash.sha256Hex` of VisualCore (no CryptoKit), VisualCoreRendering (`ProcessMemory.footprint()`, iOS tests). No
new package, target, GLSL, Objective-C++ or VisualCore API; no edit of an existing Starlight Surveyors source.
**Storage**: the pinned `golden-frames.json` only. **Testing**: host
`swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyorsRegression`; simulator package tests
on sim-27.2; app unit tests; the reference regression in two chunks; script tests alone; seed 2_549. **Target
platform**: iOS 27.x and 26.5 simulators now; frame time and memory on D1–D3 after ImplementationLock-100.
**Performance (counted, never timed)**: the re-solve judges each level's recorded work (at most 3,234, under the
486,031 bound) in 10 groups of 10 levels; the replays apply every witness action with its checked fingerprint and
state digest; the prefix check commits after every proper prefix of the actions before `commit` (4 … 11 prefixes);
48 alterations (16 kinds × levels 1, 41, 81); 17 descriptions; the simulator draws 17 golden frames and 12 × 4 = 48
memory frames.
**Constraints**: no wall-clock assertion; each test under 10 s (the 100-level solver checks in 10 groups of 10); the
golden manifest is rewritten only with `STARLIGHT_SURVEYORS_WRITE_GOLDEN=1`; the memory bound applies only when the
memory class runs alone (`TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1`); nothing changes the rules, levels,
witnesses, saves or state.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | PASS — frames drawn by the existing instrument scene; no renderer change. |
| II App-neutral API | PASS — game code in ExperiencesRound02; VisualCore unchanged. |
| II-a Preserve the reference | PASS — the reference regression runs in two chunks (7 of 7). |
| III GPU lifecycle | PASS — memory test proves `liveObjectCount` 0 after each close and warning, rebuilt next frame. |
| IV Host-testable | PASS — solver and golden-description checks on the host; rendering and memory on the simulator. |
| V Implementation before devices | PASS — device frame time and memory wait for D1–D3 (SC-R02G2508-007). |
| VI Evidence over assertion | PASS — counted work and pinned digests; agent results retested by the lead. |
| VII Native, accessible UI | PASS — no interface change; audits wait for device testing. |
| VIII Public Apple APIs | PASS — only `ProcessMemory.footprint()` (public `task_info`); no capability claimed. |
| IX Bounded input | PASS — a damaged manifest fails naming file and frame; the search bound fails, never hangs. |
| X Licensing and provenance / XIII Code-driven visuals | PASS — baselines are code-computed descriptions, no images. |
| XI One app | PASS — the golden set is test-only and forbidden in the Release binary. |
| XII One purchase, no advertising | PASS — tier free; nothing sold or shown. |

Determinism (fixed seeds, seed 2_549 for alterations, counted work, no clock or random source) is checked under IV and
VI. Post-design re-check: PASS (the data model and contract add one DEBUG-only Core type and test files; no
dependency, target, public VisualCore name, existing source or state change).

## Project Structure

```text
Packages/ExperiencesRound02/StarlightSurveyors/Core/Presentation/StarlightSurveyorsGolden.swift
    new   frames, snapshot, description, digest, manifest, compare, writeIfRequested (lead)
Packages/ExperiencesRound02/StarlightSurveyors/golden-frames.json
    new   17 frames, schema 1; written with STARLIGHT_SURVEYORS_WRITE_GOLDEN=1 after R02-G25-07 is recorded (lead)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsRegressionSolverTests.swift
    new   100 levels in 10 groups; level, replay, prefixes, re-solve; 16 alteration kinds on 1, 41, 81 (agent B)
Packages/ExperiencesRound02/StarlightSurveyors/CoreTests/StarlightSurveyorsRegressionGoldenTests.swift
    new   frame set, digests vs pinned, quantum fallback, self-check, switch on a temp file (agent C)
Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsRegressionGoldenFrameTests.swift
    new   17 rendered frames vs descriptions with the feature-543 tolerances, no fallback (agent C)
Packages/ExperiencesRound02/StarlightSurveyors/ExperienceTests/StarlightSurveyorsRegressionMemoryTests.swift
    new   12 open-draw-warn-close cycles, liveObjectCount, fallbackReason, 16 MB isolated bound (agent C)
scripts/starlight_surveyors_regression.py
    new   local command: host, then simulator; --dry-run, --skip-simulator (agent B)
scripts/test_scripts.py
    edit  StarlightSurveyorsRegressionTests class (agent B drafts it as a separate file; lead inserts)
scripts/release_check.py
    edit  RELEASE_FORBIDDEN gains StarlightSurveyorsGolden (lead)
.github/workflows/ci.yml
    edit  step "Starlight Surveyors regression (host)" in half b after Crystal Quarry's (lead)
docs/architecture/starlight-surveyors.md
Packages/ExperiencesRound02/README.md
docs/automatedtesting.md
README.md
    edit  regression net, golden set, local command, chunk 1 (lead)
```

`golden-frames.json` sits beside `scenario-manifest.json`, outside the Core target's path
(`StarlightSurveyors/Core`), and is read by `#filePath`. Files are picked up by path; no app file is added, so
`xcodegen generate` is not needed. The new source sits in `Core/Presentation/`, outside the directory the kernel
invariant test scans (`Core/` top level only). The golden type counts broken marks from the internal
`instrumentPieces(_:)` and `spritePieces(_:)` of the same module, so no geometry file is edited (research R4).

**Dependency graph**: baselines → solver regression (B; the solver, levels and witnesses are fixed since R02-G25-02,
so it does not wait, spec Q5) → `StarlightSurveyorsGolden` (lead) → golden description tests against a computed
manifest (C) → simulator golden-frame and memory tests (C) → local command and its script test (B), CI step, release
check (lead) → R02-G25-07 recorded → the manifest pinned with the switch and checked again without it (lead) → docs.
**Migration**: none (no state change; the golden manifest is a new file at schema 1). **Rollback**: revert the
feature's commits; nothing persists and no saved state is touched. **CI**: the `ci` workflow's round02 half b filter
already runs `StarlightSurveyors` (no new half, no filter change); a named step runs the regression filter alone; the
script tests and the steering validators run on every push; the simulator suite and the reference regression run
locally.

**Evidence checks** (names and commands as R02-G24-08 and R02-G25-06): `baseline-host`, `baseline-timing`,
`baseline-round02-1` (filter `VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors`),
`baseline-round02-2`, `baseline-round02-3c`, `baseline-round02-3e`, `baseline-round02-3f`; `host`
(`--filter StarlightSurveyorsRegressionSolverTests`), `host-2` (`--filter StarlightSurveyorsRegressionGoldenTests`),
`host-3` (`--filter StarlightSurveyors`, every existing test unchanged; R02-G24-08's `host-geometry` covered its
geometry edit, which this feature does not make), `host-full`, `round02-host-1` … `round02-host-3f`, `regression`
(`python3 scripts/starlight_surveyors_regression.py`), `sim-27` (`--only-testing StarlightSurveyorsExperienceTests`),
`sim-27-memory` (`env TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1 … --only-testing
StarlightSurveyorsExperienceTests/StarlightSurveyorsRegressionMemoryTests`), `script-tests`
(`python3 scripts/test_scripts.py`), `app-unit`, `experiences`, `rendering-27`, `rendering-26`, `reference-1`,
`reference-2`. Exact commands: [quickstart.md](quickstart.md).

## Parallel work

Agent B (solver regression, local command, script-test draft) and agent C (golden description tests, simulator
golden-frame and memory tests, against the contract) write their new files in isolated copies in parallel; agent B
may start before R02-G25-07 is recorded, because the solver, levels and witnesses are fixed since R02-G25-02. The lead
writes `StarlightSurveyorsGolden`, pins the manifest once R02-G25-07 is recorded and edits the shared release check,
CI workflow, `test_scripts.py` and docs. One writer per file; agents do not build in the repository, commit or push;
the lead runs every check, retests each agent result and records only after every agent has reported. No agent runs
`swift test` while a baseline or a chain of the lead runs.
