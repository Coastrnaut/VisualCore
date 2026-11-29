# Implementation Plan: R02-G24-08 — Crystal Quarry: visual golden and solver regression

**Branch**: `538-crystal-quarry-visual-golden-solver-regression` (spec directory only; work on `main`) | **Date**:
2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/538-crystal-quarry-visual-golden-solver-regression/spec.md`

## Summary

Add Crystal Quarry's regression net on Erosion Painter's feature-528 pattern: a host solver regression over all 100
levels (the generated level equal to its witness's level part by part and by fingerprint; exact witness replay with
per-action fingerprints, plan digests and report, a win on exactly the final `commit` and on no proper prefix of the
planning actions followed by `commit`; exact re-solve to the witness's actions with `countsByDepth` below the plan
equal to the counterexample's `plans` and summing to the difficulty's `searchedBelow`, `nearestMissLoss`,
`nearestMiss` and `nearestMissFailure` equal to the counterexample's, and `work` equal to the difficulty's and at most
`workBound`; sixteen named alterations); a code-only golden set of 17 frame descriptions (`CrystalQuarryGolden`, DEBUG
or VISUALCORE_AUTOMATION only, pinned in `golden-frames.json` with SHA-256 digests, a 1/8-pixel quantum fallback and a
self-check; the palette and material table taken whole); simulator tests that render the 17 frames against their
descriptions and bound memory over 12 open–draw–warn–close cycles; a named CI step and a local command. The release
check's forbidden-symbol list gains `CrystalQuarryGolden`. Research: [research.md](research.md). Data:
[data-model.md](data-model.md). API: [contracts/api.md](contracts/api.md). Quickstart: [quickstart.md](quickstart.md).

## Technical Context

**Audit (2026-11-29, read-only)**: `CrystalQuarrySolver.solve(_:maxDepth:)` returns `CrystalQuarrySolution` (`moves`,
`actions` ending with `commit`, `work`, `countsByDepth`, `nearestMissLoss`, `nearestMiss`, `nearestMissFailure`,
`length`; `workBound` 50,000); `CrystalQuarryBandProfile.plan` is 2, 2, 3, 3, 4 by band; the witness type
(`Core/Content/CrystalQuarryWitness.swift`) decodes the 100 witness files (number, level, actions ending with
`commit`, per-action plan digests, fingerprints, report, counterexample `depth`, `plans`, `nearestMiss`, `plan`,
`failure`, `failureWords`, difficulty with `searchedBelow` (the sum of `countsByDepth`) and `work`, skipped); the
catalog's largest work is 1,840 (level 94); `CrystalQuarryLevel`'s public initialiser throws and refuses a level the
rules reject (13 parts: id, seed, difficulty, width, height, seeds, bedrock, nodes, seams, planes, energy, budget,
tutorial); `CrystalQuarryExperienceCore.generated(number:)`, `level(number:)`, `freshPlay(of:)` and
`levelNumber(forSeed:)` exist; `CrystalQuarryScenarios.certifiedActions(_:)` (the commit not included),
`heroEntries`, `commitFailsEntries` and `manifestSeed` exist (no `arrangementPlan` or hero-epoch analogue is needed);
`CrystalQuarrySceneSnapshot(play:liftFraction:levelNumber:time:)` leaves preview, inspected cell and orbit at their
defaults and exposes `stage`, `plan`, `selected`, `report`, `failure`, `fitScale`, `actionsLeft`, `budget`,
`liftFraction`, `chunkEdges`, `fractureEdges`; `CrystalQuarrySceneGeometry` has `camera(aspect:)` (the authored
orbit), `project(_:camera:)`, `centre(_:width:height:scale:)`, `lift(_:)`, `gaugeMargin`, `actionsBar(_:_:)`,
`referencePoints(_:)` (eight kinds) and `paintOrder(_:)` (grooves only after a commit), and internally `pips(_:)`,
`litActions(_:)` and the `Layout` failure marks (`brokenEdges`, `brokenSeam`, `brokenNode`, `brokenLifted`,
`failureOutline`, `failureCross`); the gauge ticks are computed only inside the internal drawing function
`gauge(_:_:)` (no count exists; see research R4); `CrystalQuarryPalette.all` (internal, 27 entries) and
`CrystalQuarryMaterial` (30 cases, codes 0 … 29); the board scene's `release()` and `liveObjectCount` exist and the
presenter calls `release()` in `teardown` and in `shedCaches()` (memory warning); `ProcessMemory.footprint()`
(VisualCoreRendering); the feature-533 frame-check helpers are `CrystalQuarryTest` (1,152 × 768, levels 1, 21, 41, 61,
81, the 6-pixel clearance and the colour tolerances); `StableHash.sha256Hex` is in VisualCoreMath, already a Core
dependency; CI half b's filter already includes `CrystalQuarry`; locally Crystal Quarry runs in round-two host chunk 1.
Features 535 … 537 (R02-G24-05 … 07) are not yet recorded, so the baseline is taken only after they are.
**Language/Version**: Swift 6 and Python 3. **Primary dependencies**: the Crystal Quarry Core,
`StableHash.sha256Hex` of VisualCore (no CryptoKit), VisualCoreRendering (`ProcessMemory.footprint()`, iOS tests). No
new package, target, GLSL, Objective-C++ or VisualCore API. **Storage**: the pinned `golden-frames.json` only.
**Testing**: host `swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarryRegression`;
simulator package tests on sim-27.2; app unit tests; the reference regression in two chunks; script tests alone; seed
2_539. **Target platform**: iOS 27.x and 26.5 simulators now; frame time and memory on D1–D3 after
ImplementationLock-100.
**Performance (counted, never timed)**: the re-solve judges each level's recorded work (at most 1,840, under the
50,000 bound) in 10 groups of 10 levels; the replays apply every witness action with its checked fingerprint; the
prefix check commits after every proper prefix of the planning actions; 48 alterations (16 kinds × levels 1, 41, 81);
17 descriptions; the simulator draws 17 golden frames and 12 × 4 = 48 memory frames.
**Constraints**: no wall-clock assertion; each test under 10 s (the 100-level solver checks in 10 groups of 10); the
golden manifest is rewritten only with `CRYSTAL_QUARRY_WRITE_GOLDEN=1`; the memory bound applies only when the memory
class runs alone (`TEST_RUNNER_CRYSTAL_QUARRY_MEMORY_ISOLATED=1`); nothing changes the rules, levels, witnesses or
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
| V Implementation before devices | PASS — device frame time and memory wait for D1–D3 (SC-R02G2408-007). |
| VI Evidence over assertion | PASS — counted work and pinned digests; agent results retested by the lead. |
| IX Bounded input | PASS — a damaged manifest fails naming file and frame; the search bound fails, never hangs. |
| X Licensing and provenance / XIII Code-driven visuals | PASS — baselines are code-computed descriptions, no images. |
| XI One app | PASS — the golden set is test-only and forbidden in the Release binary. |
| XII One purchase, no advertising | PASS — tier free; nothing sold or shown. |

Determinism (fixed seeds, seed 2_539 for alterations, counted work, no clock or random source) is checked under IV and
VI. Post-design re-check: PASS (the data model and contract add one DEBUG-only Core type, one behaviour-preserving
internal tick helper and test files; no dependency, target, public VisualCore name or state change).

## Project Structure

```text
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarryGolden.swift
    new   frames, snapshot, description, digest, manifest, compare, writeIfRequested (lead)
Packages/ExperiencesRound02/CrystalQuarry/Core/Presentation/CrystalQuarrySceneGeometry.swift
    edit  internal gaugeTicks(_:) extracted from gauge(_:_:), output unchanged; the golden counts it (lead)
Packages/ExperiencesRound02/CrystalQuarry/golden-frames.json
    new   17 frames, schema 1; written with CRYSTAL_QUARRY_WRITE_GOLDEN=1 (lead)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryRegressionSolverTests.swift
    new   100 levels in 10 groups; level, replay, prefixes, re-solve; 16 alteration kinds on 1, 41, 81 (agent B)
Packages/ExperiencesRound02/CrystalQuarry/CoreTests/CrystalQuarryRegressionGoldenTests.swift
    new   frame set, digests vs pinned, quantum fallback, self-check, switch on a temp file (agent C)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryRegressionGoldenFrameTests.swift
    new   17 rendered frames vs descriptions with the feature-533 tolerances (agent C)
Packages/ExperiencesRound02/CrystalQuarry/ExperienceTests/CrystalQuarryRegressionMemoryTests.swift
    new   12 open-draw-warn-close cycles, liveObjectCount, 16 MB isolated bound (agent C)
scripts/crystal_quarry_regression.py
    new   local command: host, then simulator; --dry-run, --skip-simulator (agent B)
scripts/test_scripts.py
    edit  CrystalQuarryRegressionTests class (agent B drafts it as a separate file; lead inserts)
scripts/release_check.py
    edit  RELEASE_FORBIDDEN gains CrystalQuarryGolden (lead)
.github/workflows/ci.yml
    edit  step "Crystal Quarry regression (host)" in half b after Erosion Painter's (lead)
docs/architecture/crystal-quarry.md
Packages/ExperiencesRound02/README.md
docs/automatedtesting.md
README.md
    edit  regression net, golden set, local command, chunk 1 (lead)
```

`golden-frames.json` sits beside `scenario-manifest.json`, outside the Core target's path, and is read by `#filePath`.
Files are picked up by path; no app file is added, so `xcodegen generate` is not needed. The new file sits in
`Core/Presentation/`, outside the directory the kernel invariant test scans (`Core/` top level only).

**Dependency graph**: features 535 … 537 recorded → baselines → solver regression (B; may be drafted earlier,
spec Q5) → `gaugeTicks(_:)` and `CrystalQuarryGolden` and the pinned manifest (lead) → golden description tests (C) →
simulator golden-frame and memory tests (C) → local command and its script test (B), CI step, release check (lead) →
docs. **Migration**: none (no state change; the golden manifest is a new file at schema 1). **Rollback**: revert the
feature's commits; nothing persists and no saved state is touched. **CI**: the `ci` workflow's round02 half b filter
already runs `CrystalQuarry` (no new half, no filter change); a named step runs the regression filter alone; the
script tests and the steering validators run on every push; the simulator suite and the reference regression run
locally.

## Parallel work

Implementation starts after R02-G24-05 … 07 are recorded; agent B may draft the solver regression earlier in an
isolated copy, because the solver, levels and witnesses are fixed since R02-G24-02. Agent B (solver regression, local
command, script-test draft) and agent C (golden description tests, simulator golden-frame and memory tests, against the
contract) write their new files in isolated copies in parallel; the lead writes `gaugeTicks(_:)` and
`CrystalQuarryGolden`, pins the manifest and edits the shared release check, CI workflow, `test_scripts.py` and docs.
One writer per file; agents do not build in the repository, commit or push; the lead runs every check, retests each
agent result and records only after every agent has reported. No agent runs `swift test` while a baseline or a chain
of the lead runs.
