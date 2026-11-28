# Implementation Plan: R02-G22-08 — Mycelium Architect: visual golden and solver regression

**Branch**: `518-mycelium-architect-visual-golden-solver-regression` (spec directory only; work on `main`) | **Date**:
2026-11-28 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/518-mycelium-architect-visual-golden-solver-regression/spec.md`

## Summary

Add Mycelium Architect's regression net on Binary Gardens' feature-508 pattern: a host solver regression over all 100
levels (the generated level equal to its witness's level part by part and by fingerprint; exact witness replay with
per-action fingerprints, digests and report, a win on exactly the final `run` and on no proper prefix; exact re-solve to
the witness's actions with the arrangements judged below the plan's depth, `nearestMissLoss` and `nearestMiss` equal to
the counterexample's and `work` equal to the difficulty's and at most `workBound`; sixteen named alterations); a
code-only golden set of 17 frame descriptions (`MyceliumArchitectGolden`, DEBUG or VISUALCORE_AUTOMATION only, pinned
in `golden-frames.json` with SHA-256 digests, a 1/8-pixel quantum fallback and a self-check; the palette and material
table taken whole); simulator tests that render the 17 frames against their descriptions and bound memory over 12
open–draw–warn–close cycles; a named CI step and a local command. The release check's forbidden-symbol list gains
`MyceliumArchitectGolden`. Research: [research.md](research.md). Data: [data-model.md](data-model.md). API:
[contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-28, read-only)**: `MyceliumArchitectSolver.solve(_:maxDepth:)` returns `MyceliumArchitectSolution`
(`actions` ending with `run`, `work`, `countsByDepth`, `nearestMissLoss`, `nearestMiss`, `nearestMissFailure`;
`workBound` 20,000); `MyceliumArchitectBandProfile.plan` is 1, 2, 3, 3, 4 by band; the witness type
(`Core/Content/MyceliumArchitectWitness.swift`) decodes the 100 witness files (number, level, actions ending with `run`,
digests, fingerprints, report, counterexample `depth`, `arrangements`, `nearestMiss`, `arrangement`, `failure`,
`failureWords`, difficulty with `work`, skipped); the catalog's largest work is 2,219 (level 92);
`MyceliumArchitectExperienceCore.generated(number:)`, `level(number:)`, `freshPlay(of:)` and `arrangementPlan(of:)`
exist; `MyceliumArchitectScenarios.heroPulse(_:)` gives the hero pulse;
`MyceliumArchitectSceneSnapshot(play:shownPulse:levelNumber:time:)` leaves the presentation state at its defaults;
`MyceliumArchitectSceneGeometry` has `camera(aspect:)` (the authored orbit), `project(_:camera:)`, `centre(_:_:)`,
`actionsBar(_:_:)`, `referencePoints(_:)` and `paintOrder`; `MyceliumArchitectPalette.all` (internal, 24 entries) and
`MyceliumArchitectMaterial` (24 cases, codes 0 … 23); the board scene's `release()` and `liveObjectCount` exist and
the presenter calls `release()` at teardown and on a memory warning; `ProcessMemory.footprint()` (VisualCoreRendering);
the feature-513 frame-check helpers are `MyceliumArchitectTest` (1,152 × 768, the FrameChecks tolerances); CI half b's
filter already includes `MyceliumArchitect`; locally Mycelium Architect runs in round-two host chunk 1. Features 514 …
517 (R02-G22-04 … 07) are recorded, so the baseline is taken on final code.
**Language/Version**: Swift 6 and Python 3. **Primary dependencies**: the Mycelium Architect Core,
`StableHash.sha256Hex` of VisualCore (no CryptoKit), VisualCoreRendering (`ProcessMemory.footprint()`, iOS tests). No
new package, target, GLSL, Objective-C++ or VisualCore API. **Storage**: the pinned `golden-frames.json` only.
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitectRegression`;
simulator package tests on sim-27.2; app unit tests; the reference regression in two chunks; script tests alone; seed
2_518. **Target platform**: iOS 27.x and 26.5 simulators now; frame time and memory on D1–D3 after
ImplementationLock-100.
**Performance (counted, never timed)**: the re-solve judges each level's recorded work (at most 2,219, under the
20,000 bound) in 10 groups of 10 levels; the replays apply every witness action with its checked fingerprint; the prefix
check runs every proper prefix then `run`; 48 alterations (16 kinds × levels 1, 41, 81); 17 descriptions; the
simulator draws 17 golden frames and 12 × 4 = 48 memory frames.
**Constraints**: no wall-clock assertion; each test under 10 s (the 100-level solver checks in 10 groups of 10); the
golden manifest is rewritten only with `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1`; the memory bound applies only when the memory
class runs alone (`TEST_RUNNER_MYCELIUM_ARCHITECT_MEMORY_ISOLATED=1`); nothing changes the rules, levels, witnesses or
state.

No NEEDS CLARIFICATION remains.

## Constitution Check

| Principle | Result |
|---|---|
| I Proven renderer only | PASS — frames drawn by the existing system scene; no renderer change. |
| II App-neutral API | PASS — game code in ExperiencesRound02; VisualCore unchanged. |
| II-a Preserve the reference | PASS — the reference regression runs in two chunks (7 of 7). |
| III GPU lifecycle | PASS — memory test proves `liveObjectCount` 0 after each close and warning, rebuilt next frame. |
| IV Host-testable | PASS — solver and golden-description checks on the host; rendering and memory on the simulator. |
| V Implementation before devices | PASS — device frame time and memory wait for D1–D3 (SC-R02G2208-007). |
| VI Evidence over assertion | PASS — counted work and pinned digests; agent results retested by the lead. |
| IX Bounded input | PASS — a damaged manifest fails naming file and frame; the search bound fails, never hangs. |
| X Licensing and provenance / XIII Code-driven visuals | PASS — baselines are code-computed descriptions, no images. |
| XI One app | PASS — the golden set is test-only and forbidden in the Release binary. |
| XII One purchase, no advertising | PASS — tier free; nothing sold or shown. |

Determinism (fixed seeds, seed 2_518 for alterations, counted work, no clock or random source) is checked under IV and
VI. Post-design re-check: PASS (the data model and contract add one DEBUG-only Core type and test files; no
dependency, target, public VisualCore name or state change).

## Project Structure

```text
Packages/ExperiencesRound02/MyceliumArchitect/Core/Presentation/MyceliumArchitectGolden.swift
    new   frames, snapshot, description, digest, manifest, compare, writeIfRequested (lead)
Packages/ExperiencesRound02/MyceliumArchitect/golden-frames.json
    new   17 frames, schema 1; written with MYCELIUM_ARCHITECT_WRITE_GOLDEN=1 (lead)
Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectRegressionSolverTests.swift
    new   100 levels in 10 groups; level, replay, prefixes, re-plan; 13 alterations on 1, 41, 81 (agent B)
Packages/ExperiencesRound02/MyceliumArchitect/CoreTests/MyceliumArchitectRegressionGoldenTests.swift
    new   frame set, digests vs pinned, quantum fallback, self-check, switch on a temp file (agent C)
Packages/ExperiencesRound02/MyceliumArchitect/ExperienceTests/MyceliumArchitectRegressionGoldenFrameTests.swift
    new   17 rendered frames vs descriptions with the feature-513 tolerances (agent C)
Packages/ExperiencesRound02/MyceliumArchitect/ExperienceTests/MyceliumArchitectRegressionMemoryTests.swift
    new   12 open-draw-warn-close cycles, liveObjectCount, 16 MB isolated bound (agent C)
scripts/mycelium_architect_regression.py
    new   local command: host, then simulator; --dry-run, --skip-simulator (agent B)
scripts/test_scripts.py
    edit  MyceliumArchitectRegressionTests class (agent B drafts it as a separate file; lead inserts)
scripts/release_check.py
    edit  RELEASE_FORBIDDEN gains MyceliumArchitectGolden (lead)
.github/workflows/ci.yml
    edit  step "Mycelium Architect regression (host)" in half b after Binary Gardens' (lead)
docs/architecture/mycelium-architect.md
Packages/ExperiencesRound02/README.md
docs/automatedtesting.md
README.md
    edit  regression net, golden set, local command, chunk 2 (lead)
```

`golden-frames.json` sits beside `scenario-manifest.json`, outside the Core target's path, and is read by `#filePath`.
Files are picked up by path; no app file is added, so `xcodegen generate` is not needed. The new file sits in
`Core/Presentation/`, outside the directory the kernel invariant test scans.

**Dependency graph**: features 514 … 517 recorded → baselines → solver regression (B; may be drafted
earlier, spec Q6) → `MyceliumArchitectGolden` and the pinned manifest (lead) → golden description tests (C) → simulator
golden-frame and memory tests (C) → local command and its script test (B), CI step, release check (lead) → docs.
**Migration**: none (no state change; the golden manifest is a new file at schema 1). **Rollback**: revert the
feature's commits; nothing persists and no saved state is touched. **CI**: the `ci` workflow's round02 half b filter
already runs `MyceliumArchitect` (no new half, no filter change); a named step runs the regression filter alone; the script
tests and the steering validators run on every push; the simulator suite and the reference regression run locally.

## Parallel work

Implementation starts after R02-G22-04 … 07 are recorded; agent B may draft the solver regression earlier in an
isolated copy, because the solver, levels and witnesses are fixed since R02-G22-02. Agent B (solver regression, local
command, script-test draft) and agent C (golden description tests, simulator golden-frame and memory tests, against the
contract) write their new files in isolated copies in parallel; the lead writes `MyceliumArchitectGolden`, pins the
manifest and edits the shared release check, CI workflow, `test_scripts.py` and docs. One writer per file; agents do
not build in the repository, commit or push; the lead runs every check, retests each agent result and records only
after every agent has reported. No agent runs `swift test` while a baseline or a chain of the lead runs.
