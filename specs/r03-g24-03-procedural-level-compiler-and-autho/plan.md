# Implementation Plan: R03-G24-03 — Snowflake Foundry: procedural level compiler and authored curriculum

**Branch**: `r03-g24-03-procedural-level-compiler-and-autho` (spec directory only; work on `main`) |
**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)

**Input**: the feature specification (specify e5a43c0f9, clarify 18b62ec90), the archived `/speckit-plan` prompt
(round3.md line 25845) with its canonical overrides, and the committed sources at e7c0f1710 (`Packages/VisualCore`,
`Packages/ExperiencesRound03/SnowflakeFoundry`, `Packages/ExperiencesRound03/Package.swift`, `docs/api` and
`.github/workflows/ci.yml` unchanged since 970312632). Every model figure comes from the lead's independent model
(`lead-scripts/g2403`, research D0): **prediction digest `9e69f069…ad93e`**, **catalog digest `b1f46071…5aa02`**.
Swift figures were measured in a scratch copy outside the repository (research D1, D2); the rest are estimates and
say so.

## Summary

The gate lifts one game-free type into VisualCoreMath, then adds three game files, one generated resource and six
test files to `SnowflakeFoundryCore`:

- **Lift L1 `HexSymmetry` (clarify Q2; own install-and-commit window, before any curriculum file).** The twelve
  symmetries of the axial hexagonal lattice (`all`, `apply`, `inverse`, `directionIndex`, `formImage`), exactly +9
  baseline declarations (N at T-001, + 9), `HexSymmetryTests` against brute force for all twelve over the 37 cells of
  radius 0 … 3, one VisualCore README paragraph, the seven-step reference regression in two chunks. Compiled in a
  scratch copy; its image digest equals the model's (`4b2d0309…e94f`). **Branch A** (this gate lifts) is expected:
  R03-G25-03, the other user, is at plan too and expects to adopt. **Branch B** (R03-G25-03 lifted first): adopt, no
  VisualCore change.
- **`SnowflakeFoundryCompiler`.** The draft in the normative draw order (research D3), the exact counter over the free
  dials on the committed level-free `growthJudgement` (research D2), the lock repair through `CurriculumRepair` and
  `CurriculumDraw.competitor`, the walked start through `PuzzleWalk` on the carrier level "sf-walk", the "sf-key"
  level, the Hamming pre-check, `SnowflakeFoundrySolver.solve` and `CurriculumAcceptance`, the idea gate, the key over
  `HexSymmetry.all`, each image at its canonical translation, through `CanonicalJSON.leastFingerprint`; `compile`,
  `compileBand`, `compileSlot`.
- **`SnowflakeFoundryCurriculum` (+ `+Authored`).** Manifest (id "snowflake-foundry", seed 0x0000_9189_efbd_1b22,
  the spec's five band shapes unchanged, ten authored recipes with their search indices 7, 0, 67, 9, 28, 8, 39, 31,
  36, 12), entries, digest, the decoder with refusals S0 … S15, the resource `SnowflakeFoundryCurriculum.json`.

**Planning findings.** (1) The model compiles all 100 levels with the spec's shapes unchanged: no band had to narrow
(clarify Q4); generated move medians 1 … 5; 100 of 100 re-checked by independent oracles (research D6). (2) The
counter needs no carrier level: the committed internal `growthJudgement` is level-free (research D2). (3) The walk
needs a carrier: "sf-walk" with the seeds as its target, valid because the growth floor keeps the hidden growth off
the seeds (research D3). (4) sf-042's proposed note is false of its level (open point O1). (5) The compile is cheap
except band 5: about 33 s serial debug, band 5 about 31 s, so the recompile splits band 5 into five ranges (research
D8). (6) A flagged level is refused `unsolvable` when no rule solves it and `unverified` when one does (open point O2).

## Technical Context

- **Language/Version:** Swift 6 (toolchain 6.4.4), strict concurrency; pure `Sendable` values; typed throws (plain
  `catch` only, the CI lesson).
- **Primary dependencies (committed, verified by grep at e7c0f1710):** R03-G24-01 `SnowflakeFoundryLevel`
  (`SnowflakeFoundryLevel.swift:164`, `init` :218, `fingerprint` :302, `decode` :312, `freeDials` :342, `startRule`
  :349, `startSolved` :64), `SnowflakeFoundryRule` (:94), `SnowflakeFoundryEdit` (:116), `SnowflakeFoundryJudgement`
  (:132); `SnowflakeFoundryMould` (`moves` :174, `applied` :190, `physicalJudge` :165, internal `growthJudgement`
  :407, internal `SnowflakeFoundryLattice(bounds:)` :527); `SnowflakeFoundryPuzzle`
  (`SnowflakeFoundryPuzzle.swift:17`, `moves(in:)` :40, `apply(_:to:)` :47). R03-G24-02 `SnowflakeFoundrySolver.solve`
  (`SnowflakeFoundrySolver.swift:129`, `defaultBudget` 2,000 :114), `SnowflakeFoundryContrast` (:34),
  `SnowflakeFoundryWitness` (:53); `SnowflakeFoundryReplay.verify` (`SnowflakeFoundryReplay.swift:68`),
  `verifyCertificate` (:96). VisualCoreSimulation: `SeededRandom`, `SeedDerivation.derive` (:31), `PuzzleWalk.walk`
  (:30), `PuzzleReplay`, `CurriculumRepair.repaired` (:41), `CurriculumProbe` (:9), `CurriculumDraw.competitor` (:73),
  `CurriculumAcceptance` (`verdict` :66, `accept` :109), `CurriculumBandAssembly` (`assemble` :53, `joinBands` :95),
  `CurriculumBandFiller.fillOne` (:156), `CurriculumIdeas.isTaught` (:24), `CurriculumManifestCheck.validate` (:28),
  `CurriculumText` (`isSlug` :18, `catalogDigest` :72, `levelID` :95), `CurriculumDocument` (:24),
  `CurriculumDocument.decodeCatalog` (`CurriculumStore.swift:37`), `StoredJSONValue`, `CanonicalJSON.leastFingerprint`
  (:51), `LevelVarietyPlanner.planCurriculum` (`LevelVariety.swift:215`), `PuzzleValidator.certify` (:26).
  VisualCoreMath: `HexCell` (`rotated(by:)` :59), `RingTurns.wrapped`, `StableHash`. Proposed: `HexSymmetry` (L1).
- **Storage:** one bundled JSON resource (79,251 bytes; the 100 canonical levels alone 30,179 bytes, model).
- **Testing:** Swift Testing in `SnowflakeFoundryCoreTests` (host; `sim-27.2` through the export) and
  `VisualCoreMathTests` (L1). Every case at most 10 s serial by measurement or arithmetic, so under 30 s under the
  parallel runner; never a wall-clock assert; no soak.
- **Target platform:** iOS 26.5+ through the one app; this gate adds no app, UI, scene or GLSL code.
- **Performance goals:** `load()` at most 1.0 s (SC-R03G2403-009; host debug, serial, `load-measure`; expected under
  0.5 s, research D8); whole compile about 33 s serial debug (estimate from the measured 390 ns per cell-tick,
  research D2); worst recompile case about 7.5 s serial (estimate, research D8); proofs and oracles about 13 s
  serial in all (estimate).
- **Constraints:** no new dependency, no ads, analytics or identifiers, no clock or system random source, no file input
  but the bundled resource in `load()`, no wall-clock assert.
- **Scale:** 100 levels, 5 × 20; at most 729 rules per level (6 free dials), at most 1,093 solver nodes; catalog
  maxima (model): 94 mould cells, 59 target cells, 8 ticks, 3 seeds, solver work 166, certificate 111 entries.
- **Memory budget (arithmetic):** solving rules ≤ 729 × 6 Ints; key images 12 per level; the catalog 100
  entries; every test case below 16 MB of live data (data-model §Memory).

## Constitution Check (2.21.0, `.specify/memory/constitution.md:1364`)

| Principle | Check | Pre | Post |
|---|---|---|---|
| I Proven renderer only | No rendering, no GL; the scene gates draw these levels on ANGLE. | PASS | PASS |
| II App-neutral public API | L1 game-free, `///` docs, +9 baseline lines; game API stays in the game. | PASS | PASS |
| II-a Preserve the reference | No ProjectM type; `reference-1`, `reference-2-x` after the lift (Branch A only). | PASS | PASS |
| III GPU lifecycle | Not applicable: pure CPU logic, no context, thread or timer. | PASS | PASS |
| IV Host-testable, test-first | Tests per file; L1 against brute force; 3 counterexamples as tests; RECORD pins. | PASS | PASS |
| V Implementation before devices | Simulator only; device automation prepared, disabled (§Devices). | PASS | PASS |
| VI Evidence over assertion | Certificate, plain count, plain depth, `certify` on all 100; the model's digests. | PASS | PASS |
| VII Native, accessible UI | No UI in this feature. | PASS | PASS |
| VIII Public Apple APIs, privacy | `Bundle.module`, `JSONEncoder`, `JSONDecoder`; nothing collected. | PASS | PASS |
| IX Bounded untrusted input | Resource decoded with every level re-validated; 16 refusal steps, 28 tampers. | PASS | PASS |
| X Licensing and provenance | Levels generated by code from a fixed seed; authored recipes are search indices. | PASS | PASS |
| XI One app, stable identity | Extends `SnowflakeFoundryCore`; no target, bundle id or scheme. | PASS | PASS |
| XII One purchase, no advertising | Unaffected; premium through the shared purchase controller. | PASS | PASS |
| XIII Code-driven visuals | Level data and a variety record only; dendrites and facets stay code (R03-G24-04 on). | PASS | PASS |

Post-design re-check: no dependency, renderer, target or app code; the lift is game-free and has no adopter file to
change. No violation, so §Complexity Tracking is empty.

## Architecture

```text
SnowflakeFoundryCurriculumManifest.standard ─► SnowflakeFoundryCompiler.compile ─► SnowflakeFoundryCurriculum
  (5 shapes, seed, 10 recipes)                         │                            (100 entries, digest) ─► encoded()
                                                       │ per band: CurriculumBandAssembly.assemble, then joinBands
                                                       ├─ authored check ×2 ─► candidate(derive(derive(S, 1000 + i), k))
                                                       └─ CurriculumBandFiller.fillOne ×18
                                                            ─► candidate(derive(levelSeed, k))
candidate: draft (bounds, mould check, seeds, ticks, hidden rule, growth floor)
           ─► solvingRules (growthJudgement on a SnowflakeFoundryLattice, odometer order over the free dials)
           ─► repaired (CurriculumRepair + CurriculumDraw.competitor; locks ≤ mostLocked)
           ─► started (carrier "sf-walk" + PuzzleWalk) ─► keyLevel ("sf-key") ─► finish: precheck (Hamming)
           ─► accept (SnowflakeFoundrySolver.solve, CurriculumAcceptance, SnowflakeFoundryReplay.verify)
           ─► ideas (CurriculumIdeas) ─► duplicate (key over 12 canonical images, "sf-key" fingerprint)
load(): Bundle.module ─► CurriculumText.resourceData ─► decode S0 … S15 ─► SnowflakeFoundryCurriculum
        (fail closed: a typed error, never a partial value)
```

**Call and data flow.** Every value is an immutable struct; the only state is each attempt's `SeededRandom`, made by
`SeedDerivation.derive` and dropped after the attempt. The draft, the solving-rule list, the locks and the walk's
edits are handed forward; nothing is cached between attempts or levels. The seen set (keys and "sf-key"
fingerprints) is passed in by value and grown only by the band loop.

**Package dependency graph.**

```text
VisualCoreMath (+ HexSymmetry) ◄── VisualCoreSimulation ◄── SnowflakeFoundryCore ◄── SnowflakeFoundryCoreTests
        ▲                                                   (resource: SnowflakeFoundryCurriculum.json)
        └── GeodeLocksmithCore (R03-G25-03 adopts HexSymmetry later; no change in this gate)
```

`SnowflakeFoundryCore` already depends on VisualCoreMath and VisualCoreSimulation (`Package.swift:126-129`); the only
manifest change is its `resources:` line. No XcodeGen change: no app target links `SnowflakeFoundryCore` before
X-R03-G24.

**Context lifecycle and CPU/renderer isolation.** No GL context, view, timer or thread; the compiler is pure CPU code
in a library target without UIKit. The Swift/GLSL boundary of the later scene gates is the stored
`SnowflakeFoundryCurriculumEntry` (level, target rule, witness, ideas, variety), read through `load()`; this gate
defines no uniform, buffer or shader. Fail-closed paths: `load()` throws `.resource`, `.schema` or `.digest`;
`decode` re-validates every level through `SnowflakeFoundryLevel.decode`; `compile` throws `.exhausted` with band,
level and counts by reason, or `.recipe(index:reason:)` for an authored recipe whose candidate is refused or lacks its
idea, never a partial catalog.

## Decisions (ADR style; research D1 … D12)

| ADR | Decision | Status |
|---|---|---|
| A1 | Lift `HexSymmetry` (9 declarations) first in its own window (Branch A); adopt it if R03-G25-03 lifts first (Branch B) | proposed |
| A2 | Counter on the committed internal `growthJudgement` (level-free), plain odometer enumeration; a bit-board sketch only as a fallback | proposed |
| A3 | Walk on the carrier "sf-walk" (target = seeds); the "sf-key" level carries the walked start | proposed |
| A4 | Key: `HexSymmetry.all`, each image at the translation with the least bounds in 1 … 6 (12 images, not up to 324: load budget); images: bounds, seeds, ticks, target, locked values | proposed |
| A5 | Band shapes exactly as the spec (no narrowing needed; model) | proposed |
| A6 | Recompile in nine ranges (bands 1 … 4 one each, band 5 five slot ranges), fixed after `recompile-measure` | proposed |
| A7 | Oracle and proof ranges: bands 1 … 4 one case each, band 5 five ranges (0 … 4, 5 … 9, 10 … 14, 15 … 16, 17 … 19; split on 2026-12-27) | implemented |
| A8 | RECORD pins and a pin-set suite that runs last | proposed |
| A9 | Group a unchanged unless `ci-mirror-a` reaches 459 s; then group e, then a new group g (clarify Q5; f is Color Vaults) | proposed |
| A10 | One iOS 27.2 pass from a git-archive export; iOS 26.5 at X-R03-G24 (open point O7) | proposed |

## Numeric stability

Integers only in the compiler, counter, key and decoder; no floating point decides a level. The only `Double` values
are the variety record from `LevelVarietyPlanner` (stored as the planner's exact values in shortest round-trip form).
No overflow: bounds ≤ 6, cells within |q|, |r| ≤ 12 after any symmetry or translation, ticks ≤ 8, rules ≤ 729.
Every order (row-major cells, dial index, odometer, `HexSymmetry.all`, translations, slots, sorted ideas) is defined,
so the same manifest gives the same bytes on every platform; `Set` and `Dictionary` serve membership only.

## Project Structure

| File | State | Owner |
|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` | new (L1, Branch A) | agent A |
| `Packages/VisualCore/Tests/VisualCoreMathTests/HexSymmetryTests.swift` | new (Branch A) | agent A |
| `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCurriculum.swift` | new | agent B |
| `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCurriculum+Authored.swift` | new | agent C |
| `Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCompiler.swift` | new | agent D |
| `Packages/ExperiencesRound03/SnowflakeFoundry/Core/Resources/SnowflakeFoundryCurriculum.json` | generated | lead |
| `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCompilerTests.swift` | new | agent E |
| `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCurriculumTests.swift` | new | agent F |
| `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCurriculumPinSetTests.swift` | new | agent F |
| `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryOracleTests.swift` | new | agent G |
| `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryCurriculumProbeTests.swift` | new | agent H |
| `Packages/ExperiencesRound03/SnowflakeFoundry/CoreTests/SnowflakeFoundryRecompileTests.swift` | new (range table: lead) | agent I |
| `Packages/ExperiencesRound03/Package.swift` (resources line of `SnowflakeFoundryCore`) | edit | lead |
| `docs/api/visualcore-public-api.txt` (+9 lines, Branch A) | edit | lead |
| `Packages/VisualCore/README.md` (one paragraph, Branch A) | edit | lead |
| `README.md` (R03-G24 row, date), `docs/automatedtesting.md` (entry, date) | edit | lead |
| `.github/workflows/ci.yml` (only if the CI fallback runs) | edit | lead |
| `specs/r03-g24-03-procedural-level-compiler-and-autho/*` (plan, research, data model, contracts, quickstart, tasks) | edit | lead |

Nine agents, one writer per file. `SnowflakeFoundryCurriculumPinSetTests.swift` and
`SnowflakeFoundryRecompileTests.swift` match the spec's proposed list; the counterexamples live in the compiler tests
(the committed `SnowflakeFoundryCounterexampleTests.swift` of R03-G24-02 stays unchanged). Agents never commit, push,
run a run-check or build the repository; each drafts in its own scratch copy (`git archive HEAD Packages`) and hands
files over; the lead retests every file before a task is ticked.

## Order of work (install windows and commits)

0. **Model and names (lead).** Copy the model into `.autonomy/private/lead-scripts/g2403/` and rerun it (`model`,
   prediction digest `9e69f069…`); freeze the names of contract `compiler.md` (tasks T-002); start agents A … I.
1. **Lift window, Branch A (lead installs agent A's two files).** `pgrep -fl xcodebuild` and `pgrep -fl
   "swift-build|swift-test"` show no repo run; `git status --short Packages/VisualCore docs/api` empty; read the count
   N (`api-before`, T-001). `baseline`, `documented-decls-before`; install; `host-vc`, `documented-api-vc`,
   `type-check-scan-vc`; `check_public_api.py --update` reviewed to exactly +9 / −0; `api-lift`; README paragraph;
   `host-vc-math`, `host-shared`; **lift commit** and push after `prepush_scan.py`; then `reference-1` and
   `reference-2-x` (from `<clone>`), each alone in the foreground. **Branch B** (R03-G25-03's lift commit is on `main`
   first): `api-before` (T-001), `baseline`, `documented-decls-before`, `lift-present`, `lift-lines` (it proves only
   that source and baseline agree; the lead compares the nine lines with contract `hex-symmetry.md` in writing, and a
   different label is adapted in the compiler only), `host-vc-math`; no VisualCore file, no README paragraph, no
   reference regression.
2. **Curriculum install (agents B … I).** Before the first build the lead adds the `resources:` line and a `{}`
   bootstrap resource in the working tree. `build`; `no-private-symmetry`; `probe-full` (13 ranges equal to research D9
   in every count); tuning only if a count differs (never by editing the model); `resource-write` (writes the JSON,
   prints `PROBE curriculum-digest` and the comparison with `b1f46071…`); `recompile-measure` (`--no-parallel`; a case
   above 10 s serial is split and the table fixed before `host-core`); `load-measure` (`PROBE load-seconds` at most
   1.0; above it the S14 check and tamper 27 move from the decoder to a host test and the row is repeated); `probe`;
   `host-core` and `host-core-r2` agreeing on the digest under RECORD; `pin` (the lead writes the digest); `pin-set`;
   `host-core-r3`; `compile-time`; `documented-decls`, `documented-api`, `type-check-scan`, `round03-curricula`,
   `api-baseline`. **Curriculum commit**: three Core sources, six test files, the resource, the `Package.swift` hunk
   (from a saved one-hunk patch, `git apply --cached`), the pin, the check records, tasks.md; push after
   `prepush_scan.py`.
3. **Simulator (§Simulator route).** Export HEAD, clone the ANGLE frameworks into the export, `sim-27-x`. **Evidence
   commit.**
4. **CI group.** `ci-mirror-a` alone, on a tree that holds the curricula of R03-G23-03 and R03-G25-03 if they have
   landed (clarify Q5; fallback §CI).
5. **Close.** Script tests a, b, c alone (never during a run that writes `.autonomy/migration`); README row
   (`readme-row`) and testing doc; `docs`, `autocreator`; **docs commit** and push; `ci-read` (or the deferral stated,
   owner ruling 2026-12-26); `/speckit-converge` until nothing is appended (`docs-converge` after the last round);
   `catalog` last; seal and record.

## Proofs, oracles and recompiles (research D8)

- `SnowflakeFoundryCurriculumTests.rangeIsUniqueAndProven(range:)`: solve (`solved`, count 1, target = stored
  target), `verifyCertificate` to 1, `verify`. `SnowflakeFoundryOracleTests.plainOraclesAndCertifyAgree(range:)`:
  `plainCount` 1, `breadthFirst` depth = moves, `certify` with depth = moves giving one solved state and shortest =
  moves. Both over `ProofRange`: bands 0 … 3 whole, band 4 in slots 0…4, 5…9, 10…14, 15…16, 17…19 (9 cases, split on
  2026-12-27 after a
  reading of 10.62 s; a `ProofRange` slot is a band-order position). Estimate: band 5 about 2.5 s serial per range.
- `SnowflakeFoundryRecompileTests.rangeRecompilesByteForByte(range:)` over nine `RecompileRange` cases: bands 0 … 3 one
  each (estimate ≤ 1.6 s), band 4 {a0, a1, 2 … 7} 6.3 s, {8 … 11} 7.4 s, {12 … 14} 6.9 s, {15 … 17} 7.5 s, {18 … 19}
  2.6 s (estimates). Each compares recompiled canonical entry bytes with the stored ones and prints `PROBE recompile
  band <b> part <label> slots <x>…<y> authored <i,…|-> attempts <a> growths <g> seconds <t>`. A `RecompileRange` slot
  is a generation slot (the entry whose `slot` field is s).

## Simulator matrix

| Run | Destination | Selection | Expectation |
|---|---|---|---|
| `sim-27-x` | `sim-27.2` (from `<export>`) | `--only-testing SnowflakeFoundryCoreTests` | all pass; the pinned digest loaded |

One iOS 27.x pass is the gate's interface evidence (CLAUDE.md rule 7). SC-R03G2403-004 names three platforms; the
iOS 26.5 digest is read at X-R03-G24 with the other iOS 26.5 rows (open point O7). No accessibility audit (deferred to
devices). Estimate: the target's tests run in about 60 … 120 s on the simulator (R03-G24-02's pass: 28.2 s for 119
tests).

## Simulator route (2026-12-26 environment)

`<export>` and `<clone>` stand for the relative path from the repository root to a `git archive HEAD` export and to
an APFS clone of the repository, both kept outside ~/Documents (the lead's scratch area; the exact relative path is
recorded in each attestation's argv, never in these documents). Since 2026-12-26 simulator test runs started from
the repository under ~/Documents block in `open()`, so the pass runs as R04-F03 and R03-G16-06 planned theirs:

1. Commit the sources, tests and resource first (the export is of HEAD).
2. Replace the export: remove the old export folder and extract `git archive HEAD` (whole tree) into it.
3. APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` (the submodule's build output, not in a
   `git archive`) into the same relative place of the export; never a symlink back into ~/Documents.
4. Run the export's script from the repository root by a relative path (row 31), so the argv carries no absolute home
   path. The tick records the exported HEAD and the tree hashes of `Packages/ExperiencesRound03` and
   `Packages/VisualCore`.

`reference-2-x` runs the same way from `<clone>` (an APFS clone of the working tree after the lift commit).

## Devices (prepared, disabled)

No device run in this gate. `python3 scripts/migration_ledger.py guard-device` refuses before ImplementationLock-100.
Prepared for the device campaign: the same `SnowflakeFoundryCoreTests` selection with `--destination` of the D1
phone, recorded as a later gate's check; nothing here calls it.

## CI (research D11; clarify Q5)

Group a's filter (`ci.yml:295-296`) already names `SnowflakeFoundry`; no edit expected. Latest local mirror 335.4 s
(`R03-G25-02.ci-mirror-a`). Added serial CPU about 55 s (estimate), roughly 25 … 40 s of wall time; Aurora Geode's
curriculum (R03-G23-03) and Geode Locksmith's (R03-G25-03) add their own. `ci-mirror-a` runs the filter copied
verbatim at run time, on a tree that holds whichever of the two have landed; a gate that lands later measures again.
Above 432 s the evidence note records it; at 459 s or more (or stopped at `timeout 540`) `SnowflakeFoundry` moves to
group e (`ci.yml:332-333`) with a dated comment in its own commit, then `ci-mirror-e` and `ci-mirror-a-r2`; if
`ci-mirror-e` reaches 459 s, a new group g with `SnowflakeFoundry` alone (group f holds Color Vaults, `ci.yml:336`;
the check keeps its name `ci-mirror-f`; group e keeps its committed filter). Never moved before a measurement.

## Run-checks

Every check is `python3 scripts/migration_ledger.py run-check --gate R03-G24-03 --name <name> -- <argv>` with exactly
this argv: argument lists only (no `bash -c`, `python3 -c` or pipe), relative paths only, the write switches as `env`
arguments. A check whose argv does not start with `timeout 540` takes run-check's `--timeout 540`, except the three
script-test runs (`--timeout 900`). The `|` inside a `--filter` or `-e` value is regular-expression alternation inside
one argument (escaped in the table). Reruns take the next free `-rN` (`-aN` after a fix). 43 planned checks in Branch A
plus the three conditional ones; Branch B drops rows 5 … 8 and 10 … 12 and adds 5B and 7B (38 checks). Times are
estimates.

| # | Name | Argv | Expected | Est. s |
|---|---|---|---|---|
| 0 | `model` | `python3 -I -B .autonomy/private/lead-scripts/g2403/run_all.py` | prediction digest `9e69f069…ad93e`, catalog digest `b1f46071…5aa02` | 56 |
| 1 | `docs-plan` | `python3 scripts/validate_docs.py` | exit 0 (this plan) | 2 |
| 2 | `baseline` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` | 119 tests in 8 suites pass (R03-G24-02's count) | 60 … 120 |
| 3 | `api-before` | `python3 scripts/check_public_api.py` | "public declarations: N; undocumented: 0"; N is the base of every later count (T-001) | 1 |
| 4 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2403-sf-api-before.txt --update` | 136 (gitignored file) | 1 |
| 5 | `host-vc` | `timeout 540 swift test --package-path Packages/VisualCore --filter HexSymmetryTests` | 8 tests in 1 suite; image digest `4b2d0309…` | 20 … 60 |
| 6 | `documented-api-vc` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreMath` | 0 undocumented | 1 |
| 7 | `type-check-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning naming `HexSymmetry*` | 30 … 120 |
| 8 | `api-lift` | `python3 scripts/check_public_api.py` | "public declarations: N + 9; undocumented: 0" (after `--update`, +9 / −0) | 1 |
| 9 | `host-vc-math` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` | every math test passes, + 8 in 1 suite | 30 … 90 |
| 10 | `host-shared` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'SnowflakeFoundryCoreTests\|GeodeLocksmithCoreTests'` | both HexCell users pass unchanged | 90 … 180 |
| 11 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 steps pass | 25 … 60 |
| 12 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 steps pass (from the clone) | 35 … 90 |
| 5B | `lift-present` | `git grep --no-index -c -e "public struct HexSymmetry" -- Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` | exit 0, count 1 (Branch B) | < 1 |
| 7B | `lift-lines` | `python3 scripts/check_public_api.py` | PASS: source and baseline agree, no more; the nine lines are compared in writing with `hex-symmetry.md` (Branch B) | 1 |
| 13 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | builds with the bootstrap resource | 60 … 240 |
| 14 | `no-private-symmetry` | `git grep --no-index -L -E -e "(HexCell\|SnowflakeFoundryCell)\(q: [A-Za-z.]+\.r, r: [A-Za-z.]+\.q\)" -- Packages/ExperiencesRound03/SnowflakeFoundry/Core/SnowflakeFoundryCompiler.swift` | exit 0 (no private mirror; rule 13) | < 1 |
| 15 | `probe-full` | `env VC_PROBE_FULL=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests` | 13 range cases equal research D9 in every count; accepted 198, 243, 144, 75, 31 of 1,000 in sum | 60 … 150 |
| 16 | `resource-write` | `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests/writeCurriculum` | `PROBE curriculum-digest b1f46071…`, `curriculum-model-digest equal`; attempts 103, 106, 117, 188, 658 | 40 … 120 |
| 17 | `recompile-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter SnowflakeFoundryRecompileTests` | nine cases equal byte for byte; every `PROBE recompile` ≤ 10 s serial | 40 … 120 |
| 17L | `load-measure` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --no-parallel --filter SnowflakeFoundryCurriculumProbeTests.loadSeconds` | `PROBE load-seconds` ≤ 1.0 (SC-R03G2403-009; read by the lead, not asserted) | 10 … 40 |
| 18 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests` | CI mode; attempts = accepted + rejections; `writeCurriculum` returns at once | 20 … 60 |
| 19 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests --skip SnowflakeFoundryCurriculumPinSetTests` | all pass under RECORD; `PROBE curriculum-digest` printed | 90 … 200 |
| 20 | `host-core-r2` | (argv of row 19, same tree) | the same digest as row 19 | 90 … 200 |
| 21 | `pin` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumTests` | passes with the written pin | 40 … 90 |
| 22 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumPinSetTests` | passes (no RECORD left) | 20 … 40 |
| 23 | `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCoreTests` | all pass, pin set included; every case ≤ 30 s | 90 … 200 |
| 24 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundryCurriculumProbeTests.compileSecondsRelease` | `PROBE compile-seconds-release` printed (estimate 2 … 6 s), not asserted | 70 … 300 |
| 25 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/SnowflakeFoundry --baseline .build/r03g2403-sf-api.txt --update` | 205 (136 + the contract's 69); 0 undocumented | 1 |
| 26 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/SnowflakeFoundry` | 0 undocumented | 1 |
| 27 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning naming a Snowflake Foundry file | 60 … 300 |
| 28 | `round03-curricula` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests` | every round-three curriculum suite passes (R03-G21-03 measured 322.3 s before this gate's suites); split by game if it nears 540 s | 330 … 430 |
| 29 | `api-baseline` | `python3 scripts/check_public_api.py` | PASS; N + 9 (Branch A) or N (Branch B), plus lines other gates committed since, each named | 1 |
| 30 | `export-head` | `git status --porcelain --untracked-files=all -- Packages/ExperiencesRound03/SnowflakeFoundry Packages/ExperiencesRound03/Package.swift Packages/VisualCore` | exit 0 and no line of this gate (read by the lead): the export is of a HEAD that holds every gate file, untracked files included; a line of another gate is named and changes nothing, since the export is of HEAD | < 1 |
| 31 | `sim-27-x` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SnowflakeFoundryCoreTests --result-name r03g2403-core-27` | all pass; pinned digest loaded | 120 … 300 |
| 32 | `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter <group a filter of ci.yml:296, copied verbatim at run time>` (alone) | < 459 s (noted above 432 s) | 360 … 440 |
| 33 | `ci-mirror-e` | (fallback) as row 32 with group e's filter of ci.yml at run time plus `\|SnowflakeFoundry` (today `PendulumTimeglass\|SnowflakeFoundry`) | < 459 s | 150 … 300 |
| 34 | `ci-mirror-a-r2` | (fallback) as row 32 with group a's new filter (without `SnowflakeFoundry`) | < 432 s | 300 … 400 |
| 35 | `ci-mirror-f` | (fallback of the fallback, new group g) as row 32 with `--filter SnowflakeFoundry` | < 459 s | 100 … 200 |
| 36 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (`--timeout 900`, alone) | OK | 45 … 70 |
| 37 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (`--timeout 900`, alone) | OK | 20 … 40 |
| 38 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (`--timeout 900`, alone) | OK | 320 … 380 |
| 39 | `readme-row` | `git grep --no-index -c -e "R03-G24-03" -- README.md` | exit 0 (the R03-G24 row names this gate) | < 1 |
| 40 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 2 |
| 41 | `autocreator` | `python3 scripts/validate_autocreator.py` | exit 0 | 2 |
| 42 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | the pushed head's run green, or the read deferred by the owner ruling of 2026-12-26 and stated as such | < 5 |
| 43 | `docs-converge` | `python3 scripts/validate_docs.py` | exit 0 after the last converge round | 2 |
| 44 | `catalog` | `python3 scripts/build_catalog.py --check` | exit 0 (last, after any `planning_index.py build`) | 2 |

Notes. Rows 0 … 32, 17L and 36 … 44 are Branch A's 43 unconditional checks; rows 33 … 35 run only on the CI fallback.
Branch B drops rows 5 … 8 and 10 … 12 and adds 5B and 7B (38 unconditional checks; row 9 stays). The two RECORD runs
skip the pin-set suite, which fails by design while a pin reads "RECORD", and read the digest through the non-failing
RECORD helper, so both exit 0. The probe filter names the suite, so `probe` and `probe-full` also run
`writeCurriculum`, which returns at once without `VC_WRITE_CURRICULUM=1`, and `loadSeconds`, which returns at once
under `VC_PROBE_FULL=1` because `load()` throws on the bootstrap. `recompile-measure` runs with `--no-parallel`: its
`PROBE recompile … seconds` are serial, the figure the 10 s rule bounds; the parallel figures are read in `host-core`
against 30 s. The Spec Kit document checks of later steps (`docs-tasks`, `docs-analyze`, `docs-impl`) follow row 1's
argv under their own names. `ci-read` finds the run with `gh run list`; `gh run watch` only on a run already
`in_progress`.

## Measured (2026-12-26 and 2026-12-27; replaces the estimates of this plan)

Seconds on this Mac, debug unless said, other work running beside them. Simulator figures are never device figures.

| Figure | Measured | Check |
|---|---|---|
| whole compile, serial | 29.95 s, of it band index 4 26.39 s | `resource-write` |
| resource | 79,251 bytes, digest b1f46071…aa02 | `resource-write`, `pin` |
| `load()`, serial | 0.392 s; 0.455 s in the later serial run | `load-measure`, `host-core-serial-r3` |
| recompile, band index 4, five parts | 6.84, 8.01, 6.98, 7.96, 2.85 s | `host-core-serial-r3` |
| oracles, band index 4, five slices | 4.68, 4.76, 4.23, 1.22, 3.21 s | `host-core-serial-r3` |
| probe, band index 4, two halves | 2.05 and 2.40 s (11.97 s in one piece on a busier machine) | `host-core-serial-r3`, `-r2` |
| whole target, host, parallel | 182 tests in 14 suites, 35.3 s | `host-core-r4` |
| whole target, iOS 27.2 | 182 tests in 14 suites, 53.7 s | `sim-27-x-r2` |
| public declarations | 205, 0 undocumented | `documented-decls` |

## Probe lines (research D9)

- `PROBE band <b> mode ci|full range <x>…<y> attempts <a> accepted <n> rejections <reason>=<count>… moves <m>=<count>…
  locks <l>=<count>… growths <g> seconds <t>` (full mode adds `model accepted <n> …`).
- `PROBE compile band <b> seconds <t> attempts <a> growths <g> rejections <reason>=<count>…` and `PROBE compile
  seconds <t> entries 100` (write path); `PROBE compile-seconds-release <t>` (`compile-time`; nothing in a
  debug build).
- `PROBE curriculum-digest <hex>`; `PROBE curriculum-model-digest equal|differ`; `PROBE curriculum-line <index>
  <line>` (write path); `PROBE resource-bytes <n>`; `PROBE load-seconds <t>`.
- `PROBE recompile band <b> part <label> slots <x>…<y> authored <i,…|-> attempts <a> growths <g> seconds <t>`.
- `PROBE oracle-seconds band <b> slots <x>…<y> proof <t>|- oracle <t>|-`; `PROBE oracle-explored-max <n> model <m>`.
- `PROBE compiler-first-draft band <b> level-seed <hex> draws <n> verdict <reason>` (compiler tests; research D3).

Seconds are printed, never asserted; the lead reads `load-seconds` of `load-measure` against 1.0 s.

## Pre-mortem (the visual complexity of crystal solids)

The players' difficulty is spatial and temporal at once: six dials act on neighbour counts that the eye cannot read,
over up to eight synchronous ticks, inside a faceted mould whose walls cut growth on some sides. The failure to
imagine is a catalog that is correct and unique but unreadable once drawn as fractal dendrites, beveled polyhedra and
faux dispersion: the right rule cannot be told from a near miss on screen.

- **Dense targets.** Band 5 targets reach 59 cells (sf-085, 59 of 86; the largest mould is sf-083, 57 of 94); a missing
  or excess cell may be one facet among dozens. Sign: target cells / mould cells above 0.6, already true of 39 levels
  (model), and of sf-058 completely (35 of 35 cells). Response: the contrast (the target's first breaking edit
  and its judgement, e.g. "missing:2.-5") is stored per entry so the scene gate can point at the deciding cell; no
  change to the catalog.
- **Thaw flicker.** A thaw dial melts grown ice and regrows it, so frames can oscillate (70 levels use `thaw`). Sign:
  a cell that changes state more than twice in a level's growth, already true of 52 levels (model). Response: the scene
  gate shows frames, never a blend; the idea tag is stored; `thaw` is never introduced before band 2.
- **Symmetric twins look alike.** Two levels that differ only by a turn, mirror or translation would read as a
  repeat. Sign: two keys equal. Response: the key over twelve symmetries and translations refuses them (`duplicate`;
  model: 100 distinct keys).
- **Crowded dials are invisible.** Dials for four, five and six neighbours decide only inside dense ice. Sign: `crowd`
  or `hexad` among a level's ideas. Response: the shapes keep them out of bands 1 … 2 (crowd) and 1 … 4 (hexad).
- **Swift compile slower than estimated.** Sign: a `PROBE recompile` case over 10 s serial. Response: split by slot or
  attempt range before the table is fixed (A6); a bit-board counter only if band 5 still cannot fit (O3).
- **Digest differs from the model's `b1f46071…`.** Sign: `PROBE curriculum-model-digest differ`. Response: find the
  first differing entry by index (`PROBE curriculum-line`); fix the Swift draw order, never the model.
- **Group a over 459 s.** Sign: `ci-mirror-a` at 459 s or stopped at 540 s. Response: move `SnowflakeFoundry` to group
  e (A9).
- **A RECORD pin committed.** Sign: `pin-set` fails. Response: pin before `host-core-r3`; `pin-set` runs last.
- **API count off by another gate's lift.** Sign: `api-lift` ≠ N + 9. Response: re-read N; review the diff to exactly
  the nine L1 lines.
- **CI type-check timeouts on test literals.** Sign: `type-check-scan` warns. Response: loops and typed literals.

## Open points for the lead (with recommendations)

- **O1 sf-042's note.** The spec's proposal ("Dials for four and five neighbours are free: crowded cells decide.") is
  false of the found level (dial 4, five neighbours, is locked). Recommendation: "The four-neighbour dial is free now:
  crowded cells can freeze or thaw." (70 characters; the witness sets k4 to freeze), recorded as a spec amendment;
  also record sf-082's 6 moves (the spec's table proposed 5). Written into the spec at the checklist step (F1).
- **O2 flagged-level reason.** The spec's edge case says a flagged level is refused `unverified`; counterexample 3c
  says `unsolvable`. Both occur (cx-symmetry `unsolvable`; the locked fixture flagged `unverified`). Recommendation:
  amend the edge case to name both (written at the checklist step, F2); the compiler tests assert both.
- **O3 counter speed.** Plain enumeration on the committed `growthJudgement` costs about 31 s serial for band 5
  (estimate). Recommendation: keep it (no new growth code, reuse) and split the recompile (A6); adopt an internal
  bit-board sketch, tested equal to `growthJudgement` on every catalog rule, only if `recompile-measure` or
  `ci-mirror-a` cannot fit after splitting.
- **O4 walk carrier.** "sf-walk" with the seeds as its target is valid by the growth floor. Recommendation: keep it
  (no new public API); the compiler tests assert its validity for every non-`bare` draft.
- **O5 lift branch.** Recommendation: Branch A (both gates are at plan; R03-G25-03 expects B); if R03-G25-03 reaches
  implement first, Branch B; either way the nine-line contract is the one both gates use, and R03-G25-03's plan cites
  it.
- **O6 `HexSymmetry` surface.** `formImage(a:b:)` returns a labelled tuple; `directionIndex(_:)` serves Geode
  Locksmith's ring directions. Recommendation: keep both (a game derives its facet permutation without a private
  table); R03-G25-03 reconciles at its plan, never by a second lift.
- **O7 iOS 26.5.** SC-R03G2403-004 names host, iOS 27.2 and iOS 26.5; CLAUDE.md rule 7 keeps iOS 26 for X gates.
  Recommendation: this gate runs `sim-27-x`; the iOS 26.5 digest is read at X-R03-G24; SC-004 says
  "3 of 3 by X-R03-G24" since the checklist step (F3; as R03-G20-04 and R03-G17-05 moved their iOS 26.5 rows).
- **O8 CI budget.** Group a 335.4 s plus about 25 … 40 s of wall time from this gate, plus the curricula of R03-G23-03
  and R03-G25-03. Recommendation: measure once on the tree that holds what has landed; follow the move rule; never move
  early.
- **O9 tamper count.** 28 tampers for 16 decode steps (contract `catalog-resource.md`). Recommendation: keep 28 (the
  spec's number), at least one per step (S0 had none until the checklist step, F8).
- **O10 not modelled.** The variety record and the JSON bytes of the key images. Recommendation: the byte-for-byte
  recompile and the duplicate tests cover them; no model change.

**Ruled by the lead (2026-12-26):** O1 … O10 accepted as recommended. The checklist step writes O1, O2 and O7 into the
spec. O5: whichever of this gate and R03-G25-03 implements first lifts `HexSymmetry`; branch A is expected. The
decoder's load time is measured at implement (`load()` over all 100 entries, host debug build) against a budget of
1.0 s, as for R03-G22-03 and R03-G25-03, because `load()` runs while a player waits. The checklist step wrote these
rulings into the spec (F1 … F4) and gave the load budget its run-check, `load-measure` (row 17L).

## Complexity Tracking

No constitution violation; nothing to justify.
