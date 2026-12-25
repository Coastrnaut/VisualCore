# Tasks: R03-G11-03 — Sinewave Sculptor: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [contracts/curriculum-ideas.md](contracts/curriculum-ideas.md),
[quickstart.md](quickstart.md), [checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G11-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `SS/CoreTests/SinewaveSculptorProbeTests.swift`, the generated resource, tuning
    of `SculptorCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline,
    `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md`, the spec documents, every run, pin, tick
    and commit.
  - Agent A drafts `Sim/CurriculumIdeas.swift` and `SimTests/CurriculumIdeasTests.swift`.
  - Agent B drafts the adoption in `SWG/Core/StandingWaveGardenCompiler.swift`, started only after agent A's draft is
    installed and `host-ideas` is green.
  - Agent C drafts `SS/Core/SinewaveSculptorCompiler.swift` and `SS/CoreTests/SinewaveSculptorCompilerTests.swift`.
  - Agent D drafts `SS/Core/SinewaveSculptorCurriculum.swift` (types, standard manifest, checks, encoding, digest,
    decode, load) and `SS/CoreTests/SinewaveSculptorCurriculumTests.swift`, against the compiler contract.
  - Agent E drafts `SS/Core/SinewaveSculptorCurriculum+Authored.swift` (`standardAuthored`, 10 recipes).
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed 0x0000621364d4137a (research D5; the next of …7b … at most 8 tries
  if the medians do not rise, never changed after the pin); a test-only manifest of 5 small shapes (2 harmonics, 1 … 2
  dials, phase lists 3 … 4, attempts 200) for `compile` = concatenation, the cross-band duplicate and refusals; one of
  attempts 1 for exhaustion; the three spec counterexamples as fixed levels with the spec's numbers. Every random draw
  comes from `SeededRandom` with a seed derived by `SeedDerivation` from a fixed test constant. No placeholder levels.
  Pins follow the "RECORD" rule (pin after the writing run and two agreeing host runs).
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `R3` is `Packages/ExperiencesRound03`; `SWG` is
  `Packages/ExperiencesRound03/StandingWaveGarden`; `SS` is `Packages/ExperiencesRound03/SinewaveSculptor`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI); one band per test case; band 5
  compiled once per suite; no soak, endurance or long replay run; generation always bounded (64 drafts, 64 start
  tries, 16 repair rounds, the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G10-03 (applied up front)

- **One band-5 compile per suite**; `compile` = concatenation proven on the small test manifest only.
- **Authored recipes** are checked against moves 1 … 60, their own slack and their band's ideas, never against the
  band shape.
- **Resource bootstrap.** `{}` in the working tree only until the first compile; the `Package.swift` entry is committed
  together with the generated file.
- **CI.** Loops, not nested literals; no `catch let … as` on a typed-throws call; no e-mail- or UUID-shaped literal;
  the API baseline updated before any push with the new public declarations; pushes batched.
- **Adoption is byte-identical.** Standing Wave Garden's stored curriculum and digest pin
  `1f954616c5667de765ec9e6b0573be93b16ce2d7c859553aaf1d6a2fa98d0b5b` never move.
- **Text equals code before close** (the last documents task).

## Phase 1: Setup

- [X] T-R03G1103-001 (lead) Baseline: VisualCore sources, `docs/api`, `SS/Core` and `SWG/Core` are unchanged since
  21447c4ac; record `--name baseline` (plan table). Re-read research §0. — Verified 2026-12-25: baseline exit 0 (.autonomy/migration/checks/R03-G11-03.baseline.json)
- [X] T-R03G1103-002 (lead) Resource bootstrap: `SS/Core/Resources/SinewaveSculptorCurriculum.json` holds `{}` in the
  working tree only; replaced by T-R03G1103-027 and committed only then. Evidence: `host-core-r2`. — Verified 2026-12-25: resource generated and committed with T-027
- [X] T-R03G1103-003 (lead) `R3/Package.swift`: `SinewaveSculptorCore` gains `resources:
  [.copy("Resources/SinewaveSculptorCurriculum.json")]` (no product, target or test target added). Committed with
  T-R03G1103-027. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-25: load() from Bundle.module passes in host-core/-r2

## Phase 2: Foundational — the shared idea gate and twin search, and Standing Wave Garden's adoption (US5)

- [X] T-R03G1103-004 [P] [US5] Write tests first in `SimTests/CurriculumIdeasTests.swift` (agent A), per
  contracts/curriculum-ideas.md §Tests (Swift Testing, loops): `isTaught` on the empty set, an idea exactly at the
  band, one after it, a mixed set, a negative band; `firstTwin` with no twin, the target first, the target last, two
  twins (the first returned), the target twice in the sequence, a counting key (target once, each other at most once),
  integer-vector and string keys. Check: `--name host-ideas`. — Verified 2026-12-25: host-ideas exit 0, 13 tests (CurriculumIdeasTests)
- [X] T-R03G1103-005 [US5] Write `Sim/CurriculumIdeas.swift` (agent A) exactly per contracts/curriculum-ideas.md:
  `CurriculumIdeas.isTaught(_:band:introduction:)`, `CurriculumIdeas.firstTwin(_:target:key:)`; `///` docs with range,
  cost and determinism. Check: `--name host-ideas`; `--name documented-api-sim`. — Verified 2026-12-25: host-ideas exit 0; documented-api-sim exit 0 (6466 public, 0 undocumented)
- [X] T-R03G1103-006 (lead) API baseline: `python3 scripts/check_public_api.py --update`, then `--name api`; only the
  two steps' lines are new, nothing moves. VisualCore README row in `Packages/VisualCore/README.md`. Pushed only with
  this baseline. — Verified 2026-12-25: API baseline +3 lines; api exit 0; VisualCore README updated
- [X] T-R03G1103-007 [US5] Standing Wave Garden adoption (agent B, after T-005 is installed) in
  `SWG/Core/StandingWaveGardenCompiler.swift`: `isTaught(_:band:)` calls `CurriculumIdeas.isTaught` with
  `introduction(of:)`; `firstTwin(_:target:heights:)` calls `CurriculumIdeas.firstTwin` over the height rows with the
  row's heights as key (`HeightRow` gains `Equatable`, analyze F1); private bodies replaced, signatures kept. Unit:
  `StandingWaveGardenCompilerTests` unchanged. E2E: byte equality per band, the digest pin and the probe hold. Check:
  `--name garden-unchanged` (SC-R03G1103-008). — Verified 2026-12-25: garden-unchanged exit 0, 163 tests incl. per-band byte equality, digest pin and probe; F5 call sites confirmed

## Phase 3: User Story 1 — a complete, ordered catalog of 100 loops (P1) 🎯 MVP

- [X] T-R03G1103-008 [P] [US1] Write tests first in `SS/CoreTests/SinewaveSculptorCompilerTests.swift` (agent C):
  - **Construction.** For at least 6 fixed recipes (bands 1 … 5, an amplitude dial, a phase dial, a negative
    frequency, a silence list, a void), `level(from:id:budget:)` gives harmonics, windows and voids exactly and ignores
    the target.
  - **Generation.** For each standard shape, 20 seeded `generate` draws give recipes inside the shape (harmonic count,
    harmonic 0 at frequency 1, distinct nonzero frequencies, positive only before band 3, dial count, list sizes,
    0 only where silence is allowed, windows, voids at most the shape's upper bound, half-widths; band 1 no void), lists
    holding the target, reach ≤ 16, space ≤ 4,096, the target solving, `twin` nil, every void meeting no target edge,
    a start that is not the target, does not solve and has `dialSteps` in the shape's moves; `slack` = shape slack,
    `idea` and `note` nil; same seed, same recipe; a shape outside the level ranges returns nil before any draw.
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `trivial`, `outOfBand`, `overBudget`, and an accepted
    one whose witness target equals the hidden target and replays with `SinewaveSculptorReplay.verify` at budget
    moves + slack; a thrown `SculptorSolverError` maps to `invalidLevel`.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `ss-001` …; levels rebuilt with id and budget moveCount + slack.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-009 [US1] Write `SS/Core/SinewaveSculptorCompiler.swift`, part 1 (agent C), per contracts/curriculum.md
  and research D2, D3, D10: `workBudget`, `level(from:id:budget:)`, `settings`, `outcomeKey`, `twin` through
  `CurriculumIdeas.firstTwin`, `meetsTarget`, `generate` (64 drafts in the D2 order with aimed voids, then
  `CurriculumDraw.start` with a drawn move count, phase half width ⌊n/2⌋ and amplitude half width n − 1, indices modulo
  size, 64 tries; nil → `noCandidate`), `accept` through `CurriculumAcceptance.accept` (`largestBudget` 60), the
  candidate step with rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`,
  `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`,
  `untaught`; bands through `CurriculumBandAssembly.assemble`, seeds from the shared filler; `finalEntries` with ids
  `CurriculumText.levelID(prefix: "ss", index:)`, world index / 10 + 1, tier = world, palette and variety from
  `LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)` (scope "r03-g11"); `compile` through
  `joinBands`. `///` docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-010 [P] [US1] Write tests first in `SS/CoreTests/SinewaveSculptorCurriculumTests.swift`, catalog part
  (agent D), each band of the standard manifest compiled once per process (a shared static per band), printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion): 100 entries, 20 per band, ids `ss-001` … `ss-100`,
  world and tier (SC-R03G1103-001); every witness verifies with `SinewaveSculptorReplay.verify` and its actions through
  `SinewaveSculptorPlay` plus a commit give `solved` with moveCount = moves.count ≤ budget ≤ 60; palette and variety
  equal `planCurriculum` for the standard seed (FR-R03G1103-011). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-011 [US1] Write `SS/Core/SinewaveSculptorCurriculum.swift`, part 1 (agent D): `SculptorIdea`,
  `SculptorRecipe` (with `start`), `SculptorBandShape`, `SculptorCurriculumManifest` (constants `perBand` 20,
  `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id `sinewave-sculptor`,
  seed 0x0000621364d4137a, the data-model shape table with attempts 2,000, `standardAuthored`),
  `SculptorCurriculumEntry`, `SculptorCurriculumError` (reason code `r3-g11.curriculum`, `CurriculumFillFailure`,
  `CurriculumStoreFailure`), `SinewaveSculptorCurriculum` init. `///` docs. Check: `--name host-core`;
  `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-012 (lead) Probe: `SS/CoreTests/SinewaveSculptorProbeTests.swift` runs the candidate step (generate,
  repair, accept, idea check; no duplicate check) per standard shape until 30 acceptances or the shape's attempts, and
  prints one `PROBE <band>` line (attempts, acceptances, rejections by reason, median and largest work, largest
  certificate, largest space, move range and median, most voids and levels with voids); expects at least one
  acceptance per band; no wall-clock assertion. Figures go to research §Tuning beside the model's (D8); a band that
  does not fill is narrowed by the fallback order of clarification 2 and recorded in the spec table. Check:
  `--name probe`. — Verified 2026-12-25: probe lines in host-core logs, all 5 bands accept 30; research Tuning

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1103-013 [P] [US2] Write tests in `SS/CoreTests/SinewaveSculptorCurriculumTests.swift`, resource part
  (agent D): digest of `load()` equals a pinned constant ("RECORD" until two host runs agree, printing
  `PROBE curriculum-digest <value>`); per band (5 cases) the shared static encodes equal to the resource's entries
  (`VC_WRITE_CURRICULUM` writes the fresh full catalog instead); `decode(encoded())` round trip; stored rejection
  totals equal the per-band sum; LF ending and sorted keys; a changed seed changes a generated band-1 level and none of
  band 1's authored ones; seeds 0 and `UInt64.max` accepted. Check: `--name host-core`, `--name host-core-r2`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-014 [US2] Write `SS/Core/SinewaveSculptorCurriculum.swift`, part 2 (agent D): `digest` through
  `CurriculumText.catalogDigest` (line `<fingerprint> <moveCount> <target.line>`); `encoded()` through
  `CurriculumDocument` with `CanonicalJSON.encoder` and a final LF; stored fields per the data model; `decode` through
  `CurriculumDocument.decodeCatalog` (levels canonical, rows with control ids `harmonic<i>.amplitude` or
  `harmonic<i>.phase` of the level and direction ±1, reason text parsed as a judgement `canonicalText`, world, tier,
  moveCount checked, every witness verified); `load()` through `CurriculumText.resourceData(bundle: .module, name:)`.
  Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0

## Phase 5: User Story 3 — each loop unique, proven and fair (P1)

- [X] T-R03G1103-015 [P] [US3] Write tests in `SS/CoreTests/SinewaveSculptorCompilerTests.swift`, proof part (agent
  C), with the spec's numbers:
  - **Counterexample 1.** The two settings' samples (256, 0), (242, 80), (200, 152) … and (242, 80), (200, 152),
    (138, 202) …; equal `outcomeKey`; with point windows at target samples 0, 8, 16: 2 solutions, `trivial` from
    (1, 2); `twin` returns phases (1, 2).
  - **Counterexample 2.** At amplitude 0 the phases 0 and 4 give identical samples; with point windows at four target
    samples: 2 solutions; `twin` returns the phase-4 setting.
  - **Counterexample 3.** The level has 1 solution (6, 3; 2, 5) at 4 steps; its quarter-turn image 1 solution
    (6, 3; 8, 11) at 4 steps; every one of the 12 corresponding settings judged alike; fingerprints differ; geometry
    keys equal.
  - **Images.** For 3 fixed levels, every one of the 192 `images` agrees setting by setting with the level under its
    map (samples rotated, reflected or renumbered; judgements equal).
  - **Rules.** `generate` never returns a draft with a twin; every aimed void refutes a setting the windows alone
    accept and meets no target edge; 16 rounds without uniqueness → `ambiguous`; band 1 ambiguity → `ambiguous`
    without repair; more than 8 voids → `ambiguous`; no certificate → `uncertified`.
  - **Geometry key.** Equal under void reorder, a quarter turn, the reflection, a renumbering, and for levels differing
    only in id and budget; different for a moved window and a moved void.
  - **Brute force.** On every accepted level, enumeration with `physicalJudge` agrees with the solver's count.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-016 [US3] Write `SS/Core/SinewaveSculptorCompiler.swift`, part 2 (agent C), per research D4 and D6:
  `repair`, `repaired` through `CurriculumRepair.repaired` (16 rounds; a point void at the competitor's first sample
  that meets no target edge; at most 8 voids; none in a band whose shape allows no void; authored recipes never
  repaired), `domainVector` through `CurriculumDraw.indices`, `images` (192, the level first), `geometryKey` through
  `CanonicalJSON.leastFingerprint` (harmonics sorted by frequency, voids sorted, windows in order). No second copy of
  any shared step. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-017 [P] [US3] Write tests in `SS/CoreTests/SinewaveSculptorCurriculumTests.swift`, uniqueness part
  (agent D): all 100 certificates re-check to 1 with `SinewaveSculptorReplay.verifyCertificate`; every solve `solved`
  with a contrast and moves in its band's range (generated) or 1 … 60 (authored); brute force and
  `PuzzleValidator.certify` agree with count 1 on every level; 0 duplicate fingerprints and keys; a void-reordered,
  quarter-turned, reflected and renumbered copy of a catalog level are each refused `duplicate` (SC-R03G1103-002,
  003). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1103-018 [P] [US4] Write `SS/Core/SinewaveSculptorCurriculum+Authored.swift` (agent E): the internal
  static `SculptorCurriculumManifest.standardAuthored`, 10 recipes in band order with ideas `amplitudeDial`,
  `phaseDial`, `void`, `twoDials`, `counterRotation`, `silence`, `threeDials`, `windowChain`, `fourHarmonics`,
  `practice` (research D9), each using only its band's ideas or earlier ones, at most 4,096 settings, reach at most
  16, a start that is not the target, slack 0 … 10, an English note of 1 … 80 characters with no e-mail- or
  identifier-shaped text, and no level copied from another game. Each first checked on the lead's Python model
  (`.autonomy/private/g1103-model/`): one solving setting, a contrast, moves 1 … 60. Evidence: `checkAuthored` accepts
  all 10. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-019 [P] [US4] Write tests in `SS/CoreTests/SinewaveSculptorCurriculumTests.swift`, teaching part
  (agent D): the first 2 entries of each band are the authored recipes in order with idea and note; no entry uses an
  idea introduced in a later band; `practice` never returned by `ideas`; generated move counts non-decreasing within
  each band; medians of the 18 generated levels strictly rising (SC-R03G1103-005, 006). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-020 [US4] Write `SS/Core/SinewaveSculptorCompiler.swift`, part 3 (agent C): `ideas(_:)` per the
  contract's rules, `introduction(of:)`, the idea gate through `CurriculumIdeas.isTaught` (`untaught`),
  `checkAuthored` (moves 1 … 60, own slack, no repair, its band's ideas, the seen check; a failure throws
  `.recipe(index:reason:)`). Unit test in the compiler file: `ideas` for one level per idea; band 1 never produces
  `void`, band 1 and 2 never `counterRotation` or `silence`. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0

## Phase 7: User Story 5 — refusals and reports (P2)

- [X] T-R03G1103-021 [P] [US5] Write tests in `SS/CoreTests/SinewaveSculptorCurriculumTests.swift`, refusal part
  (agent D); every refusal carries `r3-g11.curriculum` (SC-R03G1103-007): manifest refusals in check order (not a slug;
  4 shapes; 9 recipes; attempts 10,001; moves 0 … 3; slack 11; `practice` in a shape's ideas; a recipe the level
  refuses with its reason code, for example reach 17 → `r3-g11.reach`; a target that does not solve; start = target;
  missing idea; note of 81 characters), each naming the first bad value; exhaustion with attempts 1 throws
  `.exhausted(band:level:rejections:)` and returns no partial catalog; decode refusals (schema 2, tampered digest,
  noncanonical level, bad row, bad reason text, wrong world, tier or moveCount). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-022 [US5] Write `SS/Core/SinewaveSculptorCurriculum.swift`, part 3 (agent D): the manifest
  initializer's checks in the contract's order through `CurriculumText.isSlug`, `CurriculumManifestCheck.validate` and
  `CurriculumText.isWithin`; recipe checks with id "ss-key" and budget 60. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0
- [X] T-R03G1103-023 [P] [US5] Write tests in `SS/CoreTests/SinewaveSculptorCompilerTests.swift`, report part (agent
  C): a failing authored recipe throws `.recipe(index:reason:)`; a geometry key repeated across bands of the small
  manifest throws `.exhausted` with `["duplicate": 1]`. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (163 tests, 10 suites, incl. compiler 21 and curriculum 25); documented-api-core exit 0

## Phase 8: Integration — install, full compile, tuning, resource and pins

- [X] T-R03G1103-024 (lead) Install the drafts of agents C, D and E; scan them for e-mail- or UUID-shaped literals and
  absolute paths; `swift test --package-path R3 --filter SinewaveSculptorCompilerTests` until green; run the probe
  (`--name probe`) and record its lines in research §Tuning. Check: `--name documented-api-core`. — Verified 2026-12-25: drafts C/D/E installed, literal scan clean, compiler suite green, probe recorded
- [X] T-R03G1103-025 (lead) Full compile; where a band is exhausted, a test class exceeds 30 s or the medians do not
  rise, choose the standard seed by research D5, tune only attempt limits (never above 10,000) or authored recipes, or
  narrow a band by clarification 2's fallback order (never the checks, never wider), recording each change in research
  §Tuning and the spec table. — Verified 2026-12-25: full compile fills all bands, medians 1/3/3.5/6/7.5, no tuning needed (research Tuning)
- [X] T-R03G1103-026 (lead) Type-check scan of the new test files with `-warn-long-expression-type-checking=100`;
  result in research §Tuning. — Verified 2026-12-25: -warn-long-expression-type-checking=100 reports nothing
- [X] T-R03G1103-027 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the
  digest, record the byte count in research §Tuning (under 1 MB), then `--name host-core` and `--name host-core-r2`.
  Commit the resource with T-002/003. — Verified 2026-12-25: resource 106,919 B written, digest pinned after two agreeing runs (host-core, host-core-r2)

## Phase 9: Platforms

- [X] T-R03G1103-028 Run `--name core-27` and `--name core-26` (`SinewaveSculptorCoreTests`; the loaded digest equals
  the pin), `--name garden-27` (`StandingWaveGardenCoreTests` after the adoption), and `--name sim-27`, `--name sim-26`
  (`VisualCoreSimulationTests` including `CurriculumIdeasTests`) (SC-R03G1103-004, 008); iOS 27 and 26 in parallel;
  each under 540 s. — Verified 2026-12-25: core-27 and core-26 exit 0 (163 tests, digest 2a4f0f8a loaded), garden-27 exit 0 (163), sim-27 and sim-26 exit 0 (673 tests, 72 suites)

## Phase 10: CI

- [X] T-R03G1103-029 (lead) `--name ci-mirror-c` (group c already names `SinewaveSculptor` and `StandingWaveGarden`; no
  workflow change; split into `-a`/`-b` by whole classes if it nears 540 s), `--name baseline-host` and
  `--name manifests` (the 9 package manifests still pass). — Verified 2026-12-25: ci-mirror-c exit 0 (18 bundles, e.g. 163 SinewaveSculptor, 163 StandingWaveGarden), baseline-host exit 0, manifests exit 0 for all 9 (manifests-<game>)
- [ ] T-R03G1103-030 (lead) After pushing the resource commit, read its `ci` run with `gh run list` (never watching a
  queued run); record the outcome in research §Tuning; a failure is fixed before the gate is recorded.

## Phase 11: Reference regression

- [X] T-R03G1103-031 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-25: reference-1 exit 0 (3/3 steps), reference-2 exit 0 (4/4 steps)

## Phase 12: Documents

- [ ] T-R03G1103-032 (lead) `docs/automatedtesting.md` (the lift, the sculptor probe, the resource and its
  `VC_WRITE_CURRICULUM` rewrite) and README (R03-G11 row: R03-G11-03 pass, the lift and Standing Wave Garden's
  unchanged catalog; the ExperiencesRound03 row; the date). Then `--name script-tests` in its three parts, alone.
- [X] T-R03G1103-033 (lead) Reconcile the text with the installed code: contracts (every public declaration, internal
  statics as built), research D2/D3/D4 (every redraw and rejection path as built), the spec's band table (any
  narrowing), data-model.md; then `--name docs`. — Verified 2026-12-25: contracts (repaired band shape, contrast reason forms), research D3/D4 as built, data-model bounds reconciled; docs exit 0

## Phase 13: Close

- [ ] T-R03G1103-034 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then the catalog
  check last (`--name catalog`), seal and record.

## Dependencies

- T-001 → every agent brief. T-004 → T-005 → T-006 and T-007; T-005 → T-009, T-020 (the compiler calls the lift).
- Agent C: T-008 → T-009; T-015 → T-016; T-020; T-023. Agent D: T-010 → T-011; T-013 → T-014; T-017; T-019;
  T-021 → T-022. T-011 (types) is the contract C and E compile against; T-018 is read by T-011's `standard`.
- T-009, T-011, T-014, T-016, T-018, T-020, T-022 → T-024 → T-025 → T-026 → T-027 (with T-002, T-003) → T-028 …
  T-033 → T-034. T-012 needs T-009 and T-016 and runs in T-024.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A, C, D and E draft at the same time (disjoint files; C against the lift's contract); agent B starts once A's
  draft is installed; the lead runs T-001 … T-003, installs A (T-006), B (T-007), writes the probe (T-012), then
  installs C, D and E together (T-024).
- `core-27`, `core-26`, `garden-27` and `sim-27`/`sim-26` in parallel pairs; the reference chunks and script tests
  alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-009, T-011 and T-018 pass `host-core`; US3's
proofs ride on the same compile; then the stored resource and pins (US2), teaching and refusals (US4, US5), platforms,
CI, reference, documents and the close. The lift of US5 is foundational because the compiler calls it.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1103-001 | 008, 009, 010, 011, 025 |
| FR-R03G1103-002 | 013, 014, 027 |
| FR-R03G1103-003 | 011, 012, 024, 025 |
| FR-R03G1103-004, 005 | 008, 009 |
| FR-R03G1103-006 | 015, 016, 017 |
| FR-R03G1103-007 | 016, 017 |
| FR-R03G1103-008 | 018, 019, 020 |
| FR-R03G1103-009 | 021, 022, 025 |
| FR-R03G1103-010 | 013, 014, 027 |
| FR-R03G1103-011 | 010 |
| FR-R03G1103-012 | 004 … 007, 021, 022 |
| SC-R03G1103-001 … 008 | 010; 015, 017; 017; 013, 027, 028; 019; 019, 025; 021; 007, 028–031 |

## Analyze amendments (2026-12-25)

Report checked against the committed `CurriculumDraw.start`, `CurriculumText`, `CurriculumCandidate`,
`SeededRandom+Choice`, `SinewaveSculptorPuzzle.Move`, `LoopDial.controlID`/`init?(controlID:)`, `LoopSetting.line` and
Standing Wave Garden's `HeightRow`, `isTaught` and `firstTwin`; 0 critical, 1 medium, 4 low; coverage 100 %.

- F1 (medium): `CurriculumIdeas.firstTwin` needs an `Equatable` setting of the target's type; the garden's private
  `HeightRow` is not `Equatable`. contracts/curriculum-ideas.md and T-R03G1103-007 now give it the synthesized
  conformance and call `firstTwin(table, target: HeightRow(setting: target, heights: heights), key: \.heights)`.
- F2 (low): the shared `CurriculumDraw.start` takes a move range; research D2 now draws the count first and passes
  `want...want`.
- F3 (low): stored rows are parsed with the committed `LoopDial(controlID:)` and checked against the level's
  `variables` (contract curriculum §decode).
- F4 (low): the archived prompt's unique mechanic and shader signature are owned by R03-G11-01 (rules) and
  R03-G11-04/05 (GLSL); this feature has no shader (checklist CHK023). No artifact change.
- F5 (stale assumption, verify at T-R03G1103-007): the garden's two `isTaught` call sites (compiler lines 835, 877)
  use only `isTaught(ideas(level), band:)`.
