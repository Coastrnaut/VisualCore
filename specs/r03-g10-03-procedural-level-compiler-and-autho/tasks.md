# Tasks: R03-G10-03 — Standing Wave Garden: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [contracts/curriculum-lifts.md](contracts/curriculum-lifts.md),
[quickstart.md](quickstart.md), [checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G10-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `SWG/CoreTests/StandingWaveGardenProbeTests.swift`, the generated resource,
    tuning of `GardenCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline,
    `Packages/VisualCore/README.md`, `docs/apps/polar-waveglass/package-manifest.json`, `README.md`,
    `docs/automatedtesting.md`, the spec documents, every run, pin, tick and commit.
  - Agent A drafts `Sim/CurriculumRepair.swift`, `Sim/CurriculumStore.swift`, the additions to
    `Sim/CurriculumDraw.swift`, `Sim/CurriculumAcceptance.swift`, `Sim/CanonicalJSON.swift`,
    `Sim/CurriculumBandAssembly.swift`, and `SimTests/CurriculumLiftTests.swift`.
  - Agent B drafts the adoption in `PW/Core/PolarWaveglassCompiler.swift` and `PW/Core/PolarWaveglassCurriculum.swift`,
    started only after agent A's draft is installed and `host-lifts` is green.
  - Agent C drafts `SWG/Core/StandingWaveGardenCompiler.swift` and
    `SWG/CoreTests/StandingWaveGardenCompilerTests.swift`.
  - Agent D drafts `SWG/Core/StandingWaveGardenCurriculum.swift` (types, standard manifest, checks, encoding, digest,
    decode, load) and `SWG/CoreTests/StandingWaveGardenCurriculumTests.swift`, against the compiler contract.
  - Agent E drafts `SWG/Core/StandingWaveGardenCurriculum+Authored.swift` (`standardAuthored`, 10 recipes).
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed (the first of "SWGARDN1" … "SWGARDN9" as ASCII bytes whose generated
  medians rise strictly, research D5, never changed after the pin); a test-only manifest of 5 small shapes (one wall,
  1 … 2 dials, widths 12 … 16, attempts 200) for `compile` = concatenation, the cross-band duplicate and refusals; one
  of attempts 1 for exhaustion; the three spec counterexamples as fixed levels with the spec's numbers. Every random
  draw comes from `SeededRandom` with a seed derived by `SeedDerivation` from a fixed test constant. No placeholder
  levels. Pins follow the "RECORD" rule (pin after the writing run and two agreeing host runs).
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `R3` is `Packages/ExperiencesRound03`; `PW` is
  `Packages/ExperiencesRound03/PolarWaveglass`; `SWG` is `Packages/ExperiencesRound03/StandingWaveGarden`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI); one band per test case; band 5
  compiled once per suite; no soak, endurance or long replay run; generation always bounded (64 drafts, 64 start
  tries, 16 repair rounds, the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G09-03 (applied up front)

- **One band-5 compile per suite**; `compile` = concatenation proven on the small test manifest only.
- **Text equals code before close** (T-R03G1003-034); authored recipes are checked against moves 1 … 60, their own
  slack and their band's ideas, never against the band shape (G09-03 T-038), written so from the start.
- **Resource bootstrap.** `{}` in the working tree only until the first compile; the `Package.swift` entry is committed
  together with the generated file.
- **CI.** Loops, not nested literals; no `catch let … as` on a typed-throws call; no e-mail- or UUID-shaped literal;
  the API baseline updated before any push with the new public declarations; pushes batched.
- **Adoption is byte-identical.** Polar Waveglass's stored curriculum and digest pin
  `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b` never move; only source hashes do.

## Phase 1: Setup

- [X] T-R03G1003-001 (lead) Baseline: VisualCore sources, `docs/api`, `SWG/Core` and `PW/Core` are unchanged since
  0c0366c07; record `--name baseline` (plan table). Re-read research §0. — Verified 2026-12-24: baseline exit 0 (.autonomy/migration/checks/R03-G10-03.baseline.json)
- [X] T-R03G1003-002 (lead) Resource bootstrap: `SWG/Core/Resources/StandingWaveGardenCurriculum.json` holds `{}` in
  the working tree only; replaced by T-R03G1003-027 and committed only then. Evidence: `host-core-r2`. — Verified 2026-12-25: {} bootstrap in the working tree only, replaced by the generated resource (T-027); host-core-r2 exit 0
- [X] T-R03G1003-003 (lead) `R3/Package.swift`: `StandingWaveGardenCore` gains `resources:
  [.copy("Resources/StandingWaveGardenCurriculum.json")]` (no product, target or test target added). Committed with
  T-R03G1003-027. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-25: Package.swift resource line; load() from Bundle.module passes in host-core and host-core-r2 (core-27/26 at T-029)

## Phase 2: Foundational — six lifted steps and Polar Waveglass's adoption (US5, blocks the compiler)

- [X] T-R03G1003-004 [P] [US5] Write tests first in `SimTests/CurriculumLiftTests.swift` (agent A), per
  contracts/curriculum-lifts.md §Tests (Swift Testing, loops, fixed seeds): `CurriculumRepair.repaired` on an `Int`
  recipe in 0, 1 and 3 rounds, its three "ambiguous" exits (round limit, every solution equal to the goal, repair
  nil), a probe failure passed through, maxRounds −1 as 0; `CurriculumDraw.indices` (match, missing value, mismatched
  counts); `CurriculumAcceptance.accept` for each verdict reason with a counting `replays` called exactly once and only
  when every other check passed, each non-solved kind, `.solved` without a witness → "unverified";
  `CanonicalJSON.leastFingerprint` of 0, 1 and 3 images in two orders; `CurriculumBandAssembly.joinBands` summing
  rejections and throwing `exhausted(["duplicate": 1])` at the later entry; `CurriculumDocument.decodeCatalog` for
  unreadable data, schema 2, a build error, a digest mismatch and success with a test-only failure enum. Check:
  `--name host-lifts`. — Verified 2026-12-24: host-lifts exit 0, 17 tests in suite CurriculumLifts (.autonomy/migration/checks/R03-G10-03.host-lifts.json); draft A installed and retested by the lead
- [X] T-R03G1003-005 [US5] Write the six steps (agent A) exactly per contracts/curriculum-lifts.md: new
  `Sim/CurriculumRepair.swift` (`CurriculumProbe`, `CurriculumRepair.repaired`) and `Sim/CurriculumStore.swift`
  (`CurriculumStoreFailure`, `CurriculumDocument.decodeCatalog`); additions in `Sim/CurriculumDraw.swift` (`indices`),
  `Sim/CurriculumAcceptance.swift` (`accept`), `Sim/CanonicalJSON.swift` (`leastFingerprint`),
  `Sim/CurriculumBandAssembly.swift` (`joinBands`); no committed declaration changes; `///` docs with range, cost and
  determinism. Check: `--name host-lifts`; `--name documented-api-sim`. — Verified 2026-12-24: host-lifts exit 0 and documented-api-sim exit 0; committed declarations byte-unchanged (parameter label written as failure: like assemble)
- [X] T-R03G1003-006 (lead) API baseline: `python3 scripts/check_public_api.py --update`, then `--name api`; only the
  six steps' lines (and `CurriculumProbe`'s cases, `CurriculumStoreFailure`'s requirements) are new, nothing moves.
  VisualCore README rows in `Packages/VisualCore/README.md`. Pushed only with this baseline. — Verified 2026-12-24: api exit 0 with exactly nine new baseline lines (the six steps, CurriculumProbe, CurriculumRepair, CurriculumStoreFailure); VisualCore README paragraph
- [X] T-R03G1003-007 [US5] Polar Waveglass adoption (agent B, after T-005 is installed) in
  `PW/Core/PolarWaveglassCompiler.swift` and `PW/Core/PolarWaveglassCurriculum.swift` per contracts/curriculum-lifts.md
  §Polar Waveglass adoption: `repaired` through `CurriculumRepair.repaired`, `domainVector` through `indices`, `accept`
  through `CurriculumAcceptance.accept`, `geometryKey` through `leastFingerprint`, `compile` through `joinBands`,
  `decode` through `decodeCatalog` with `PolarCurriculumError: CurriculumStoreFailure`; the private copies deleted,
  signatures kept. Unit: `PolarWaveglassCompilerTests` and `PolarWaveglassCurriculumTests` unchanged. E2E: byte
  equality per band, the digest pin and the probe hold. Check: `--name polar-unchanged` (SC-R03G1003-008). — Verified 2026-12-24: polar-unchanged exit 0, 218 tests in 17 suites; digest c34251b0 and per-band byte equality hold; PROBE lines identical to X-R03-G09's; draft B installed and retested by the lead
- [X] T-R03G1003-008 (lead) In the same commit as T-007: `python3 scripts/check_package_manifest.py --experience
  r03-g09.polar-waveglass --write`; the diff moves only the compiler's and curriculum's source hashes, never the
  curriculum digest. Check: `--name manifest-polar`. — Verified 2026-12-24: manifest --write moved only PolarWaveglassCompiler.swift's and PolarWaveglassCurriculum.swift's hashes; manifest-polar exit 0

## Phase 3: User Story 1 — a complete, ordered catalog of 100 gardens (P1) 🎯 MVP

- [X] T-R03G1003-009 [P] [US1] Write tests first in `SWG/CoreTests/StandingWaveGardenCompilerTests.swift` (agent C):
  - **Construction.** For at least 6 fixed recipes (bands 1 … 5, a wall dial, a mode dial, two walls, a thorn, a
    trough seed), `level(from:id:budget:)` gives width, walls, beds, seeds and thorns exactly and ignores the target.
  - **Generation.** For each standard shape, 20 seeded `generate` draws give recipes inside the shape (walls, width,
    dial counts within `wallDials`/`modeDials`, list sizes, amplitude 1 … 4, seeds, thorns, half widths; band 1 no
    thorn and no seed in a wall's span), lists containing the target, the target a board that `judge` solves, `twin`
    nil, a start that is not the target, does not solve and has `dialSteps` in the shape's moves; `slack` = shape
    slack, `idea` and `note` nil; same seed, same recipe and generator state; a shape outside the level ranges returns
    nil before any draw.
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `trivial`, `outOfBand`, `overBudget`, and an accepted
    one whose witness target equals the hidden target and replays with `StandingWaveGardenReplay.verify` at budget
    moves + slack; a thrown `GardenSolverError` maps to `invalidLevel`.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `swg-001` …; levels rebuilt with id and budget moveCount + slack.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-010 [US1] Write `SWG/Core/StandingWaveGardenCompiler.swift`, part 1 (agent C), per
  contracts/curriculum.md and research D2, D3, D10: `workBudget`, `level(from:id:budget:)`, `generate` (64 drafts in
  the D2 order with aimed thorns, `twin` over every setting's heights, then `CurriculumDraw.start` with mode half width
  ⌊k/2⌋ and wall half width k − 1, indices modulo size, 64 tries; nil → `noCandidate`), `accept` through
  `CurriculumAcceptance.accept` (`largestBudget` 60), the candidate step with rejection keys exactly `noCandidate`,
  `invalidLevel`, `targetFails`, `trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`, `outOfBand`,
  `overBudget`, `noContrast`, `unverified`, `duplicate`, `untaught`; bands through
  `CurriculumBandAssembly.assemble`, seeds from the shared filler; `finalEntries` with ids
  `CurriculumText.levelID(prefix: "swg", index:)`, world index / 10 + 1, tier = world, palette and variety from
  `LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)` (scope "r03-g10"); `compile` through
  `joinBands`. `///` docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-011 [P] [US1] Write tests first in `SWG/CoreTests/StandingWaveGardenCurriculumTests.swift`, catalog
  part (agent D), each band of the standard manifest compiled once per process (a shared static per band), printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion): 100 entries, 20 per band, ids `swg-001` …
  `swg-100`, world and tier (SC-R03G1003-001); every witness verifies with `StandingWaveGardenReplay.verify` and its
  actions through `StandingWaveGardenPlay` plus a commit give `solved` with moveCount = moves.count ≤ budget ≤ 60;
  palette and variety equal `planCurriculum` for the standard seed (FR-R03G1003-011). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-012 [US1] Write `SWG/Core/StandingWaveGardenCurriculum.swift`, part 1 (agent D): `GardenIdea`,
  `GardenRecipe` (with `start`), `GardenBandShape`, `GardenCurriculumManifest` (constants `perBand` 20,
  `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id `standing-wave-garden`,
  the standard seed, the data-model shape table with attempts 2,000, `standardAuthored`), `GardenCurriculumEntry`,
  `GardenCurriculumError` (reason code `r3-g10.curriculum`, `CurriculumFillFailure`, `CurriculumStoreFailure`),
  `StandingWaveGardenCurriculum` init. `///` docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-013 (lead) Probe: `SWG/CoreTests/StandingWaveGardenProbeTests.swift` runs the candidate step (generate,
  repair, accept, idea check; no duplicate check) per standard shape until 30 acceptances or the shape's attempts, and
  prints one `PROBE <band>` line (attempts, acceptances, rejections by reason, median and largest work, largest
  certificate, largest space, move range and median, thorns and effective thorns); expects at least one acceptance
  per band; no wall-clock assertion. Figures go to research §Tuning beside the model's (D8); a band that does not fill
  is narrowed by the fallback order of clarification 2 and recorded in the spec table. Check: `--name probe`. — Verified 2026-12-25: probe exit 0, every band accepts 30 (.autonomy/migration/checks/R03-G10-03.probe.json)

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1003-014 [P] [US2] Write tests in `SWG/CoreTests/StandingWaveGardenCurriculumTests.swift`, resource part
  (agent D): digest of `load()` equals a pinned constant ("RECORD" until two host runs agree, printing
  `PROBE curriculum-digest <value>`); per band (5 cases) the shared static encodes equal to the resource's entries
  (`VC_WRITE_CURRICULUM` writes the fresh full catalog instead); `decode(encoded())` round trip; stored rejection
  totals equal the per-band sum; LF ending and sorted keys; a changed seed changes a generated band-1 level and none
  of band 1's authored ones; seeds 0 and `UInt64.max` accepted. Check: `--name host-core`, `--name host-core-r2`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-015 [US2] Write `SWG/Core/StandingWaveGardenCurriculum.swift`, part 2 (agent D): `digest` through
  `CurriculumText.catalogDigest` (line `<fingerprint> <moveCount> <target.line>`); `encoded()` through
  `CurriculumDocument` with `CanonicalJSON.encoder` and a final LF; stored fields per the data model; `decode` through
  `CurriculumDocument.decodeCatalog` (levels canonical, rows through `GardenDial(controlID:)`, reason text parsed as
  `seedOutsideSocket` or `thornSnagged`, world, tier, moveCount checked); `load()` through
  `CurriculumText.resourceData(bundle: .module, name:)`. The standard seed constant is written here. Check:
  `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 5: User Story 3 — each garden unique, proven and fair (P1)

- [X] T-R03G1003-016 [P] [US3] Write tests in `SWG/CoreTests/StandingWaveGardenCompilerTests.swift`, proof part
  (agent C), with the spec's numbers:
  - **Counterexample 1a.** 5 settings all with heights (8, 8); trivial from 18; `twin` not nil; `repair` nil.
  - **Counterexample 1b.** 2 of 9 settings solve; `twin` returns (6; 5, 2).
  - **Counterexample 2 (`fx-small`).** Solution counts per w as the spec states; `repaired` takes 1, 3, 6, 7 rounds at
    w 4, 6, 8, 16 and ends with the spec's sockets and 1 solution.
  - **Counterexample 3.** 1 solution; the naive mirror has 0; `mirror` nil; distinct geometry keys.
  - **Rules.** `generate` never returns a draft with a twin; aimed thorns refute a setting the sockets alone accept;
    16 rounds without uniqueness → `ambiguous`; no certificate → `uncertified`.
  - **Geometry key.** Equal under thorn reorder and an exact mirror, and for levels differing only in id and budget;
    different for a moved socket and a moved thorn.
  - **Brute force.** On every accepted level, enumeration with `physicalJudge` agrees with the solver's count.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-017 [US3] Write `SWG/Core/StandingWaveGardenCompiler.swift`, part 2 (agent C), per research D4 and D6:
  `twin`, `repair`, `repaired` through `CurriculumRepair.repaired` (16 rounds; lowest seed whose competitor height
  differs, socket narrowed to exclude it; authored recipes never repaired), `domainVector` through
  `CurriculumDraw.indices`, `heights`, `mirror` (nil unless every allowed mode has one parity and enumeration maps
  every setting exactly), `geometryKey` through `CanonicalJSON.leastFingerprint` (thorns sorted by (seed, lo, hi)). No
  second copy of any lifted step. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-018 [P] [US3] Write tests in `SWG/CoreTests/StandingWaveGardenCurriculumTests.swift`, uniqueness part
  (agent D): all 100 certificates re-check to 1 with `StandingWaveGardenReplay.verifyCertificate`; every solve
  `solved` with a contrast and moves in its band's range (generated) or 1 … 60 (authored); brute force and
  `PuzzleValidator.certify` agree with count 1 on every level; 0 duplicate fingerprints and keys; a thorn-reordered
  and, where `mirror` exists, a mirrored twin of a catalog level are refused `duplicate` (SC-R03G1003-002, 003).
  Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1003-019 [P] [US4] Write `SWG/Core/StandingWaveGardenCurriculum+Authored.swift` (agent E): the internal
  static `GardenCurriculumManifest.standardAuthored`, 10 recipes in band order with ideas `wallDial`, `modeDial`,
  `thorn`, `trough`, `restingSeed`, `twoWalls`, `bedChange`, `twoModes`, `fourWalls`, `practice` (research D9), each
  using only its band's ideas or earlier ones, at most 3,072 settings, a start that is not the target, slack 0 … 10,
  an English note of 1 … 80 characters with no e-mail- or identifier-shaped text, and no level copied from another
  game. Each first checked on the lead's Python model (`.autonomy/private/lead-scripts/g1003/model.py`): one solving
  setting, a contrast, moves 1 … 60. Evidence: `checkAuthored` accepts all 10. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-020 [P] [US4] Write tests in `SWG/CoreTests/StandingWaveGardenCurriculumTests.swift`, teaching part
  (agent D): the first 2 entries of each band are the authored recipes in order with idea and note; no entry uses an
  idea introduced in a later band; `practice` never returned by `ideas`; generated move counts non-decreasing within
  each band; medians of the 18 generated levels strictly rising (SC-R03G1003-005, 006). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-021 [US4] Write `SWG/Core/StandingWaveGardenCompiler.swift`, part 3 (agent C): `ideas(_:)` per the
  contract's rules, `introduction(of:)`, `isTaught(_:band:)` (`untaught`), `checkAuthored` (moves 1 … 60, own slack, no
  repair, its band's ideas, the seen check; a failure throws `.recipe(index:reason:)`). Unit test in the compiler file:
  `ideas` for one level per idea; band 1 never produces `thorn` or `trough`. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 7: User Story 5 — refusals, reports and shared steps (P2)

- [X] T-R03G1003-022 [P] [US5] Write tests in `SWG/CoreTests/StandingWaveGardenCurriculumTests.swift`, refusal part
  (agent D); every refusal carries `r3-g10.curriculum` (SC-R03G1003-007): manifest refusals in check order (not a slug;
  4 shapes; 9 recipes; attempts 10,001; moves 0 … 3; slack 11; `practice` in a shape's ideas; a recipe the level
  refuses with its reason code; a target that does not solve; start = target; missing idea; note of 81 characters),
  each naming the first bad value; exhaustion with attempts 1 throws `.exhausted(band:level:rejections:)` and returns
  no partial catalog; decode refusals (schema 2, tampered digest, noncanonical level, bad row, bad reason text, wrong
  world, tier or moveCount). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-023 [US5] Write `SWG/Core/StandingWaveGardenCurriculum.swift`, part 3 (agent D): the manifest
  initializer's checks in the contract's order through `CurriculumText.isSlug`, `CurriculumManifestCheck.validate`
  and `CurriculumText.isWithin`; recipe checks with id "swg-key" and budget 60. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G1003-024 [P] [US5] Write tests in `SWG/CoreTests/StandingWaveGardenCompilerTests.swift`, report part
  (agent C): a failing authored recipe throws `.recipe(index:reason:)`; a geometry key repeated across bands of the
  small manifest throws `.exhausted` with `["duplicate": 1]`. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0, 162 tests in 10 suites (.autonomy/migration/checks/R03-G10-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 8: Integration — install, full compile, tuning, resource and pins

- [X] T-R03G1003-025 (lead) Install the drafts of agents C, D and E; scan them for e-mail- or UUID-shaped literals and
  absolute paths; `swift test --package-path R3 --filter StandingWaveGardenCompilerTests` until green; run the probe
  (`--name probe`) and record its lines in research §Tuning. Check: `--name documented-api-core`. — Verified 2026-12-25: drafts C, D, E installed; scans found no e-mail-, UUID-shaped literal or absolute path; StandingWaveGardenCompilerTests 19/19; probe lines in research Tuning; documented-api-core exit 0
- [X] T-R03G1003-026 (lead) Full compile; where a band is exhausted, a test class exceeds 30 s or the medians do not
  rise, choose the standard seed by research D5, tune only attempt limits (never above 10,000) or authored recipes, or
  narrow a band by clarification 2's fallback order (never the checks, never wider), recording each change in research
  §Tuning and the spec table. — Verified 2026-12-25: full compile 2 rejections, medians 1,2,4,5,6 with seed SWGARDN1 (research Tuning); no shape or attempt change; one test fixed (mirror twin checked against the last band)
- [X] T-R03G1003-027 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest,
  record the byte count in research §Tuning (under 1 MB), then `--name host-core` and `--name host-core-r2`. Commit the
  resource with T-002/003. — Verified 2026-12-25: writing run and two host runs agree on digest 1f954616...; resource 94,328 bytes; host-core, host-core-r2 exit 0
- [X] T-R03G1003-028 (lead) Type-check scan of the new test files with `-warn-long-expression-type-checking=100`;
  result in research §Tuning. — Verified 2026-12-25: -warn-long-expression-type-checking=100 build reports no expression over the limit (research Tuning)

## Phase 9: Platforms

- [X] T-R03G1003-029 Run `--name core-27` and `--name core-26` (`StandingWaveGardenCoreTests`; the loaded digest equals
  the pin), `--name polar-27` (`PolarWaveglassCoreTests` after the adoption), and `--name sim-27`, `--name sim-26`
  (`VisualCoreSimulationTests` including `CurriculumLiftTests`) (SC-R03G1003-004, 008); iOS 27 and 26 in parallel;
  each under 540 s. — Verified 2026-12-25: core-27 and core-26 exit 0 (162 tests, digest 1f954616 loaded); polar-27 exit 0 (218 tests, digest c34251b0); sim-27 and sim-26 exit 0 (652 tests in 70 suites incl. CurriculumLifts)

## Phase 10: CI

- [X] T-R03G1003-030 (lead) `--name ci-mirror-c` (group c already names `StandingWaveGarden` and `PolarWaveglass`; no
  workflow change; split into `-a`/`-b` by whole classes if it nears 540 s) and `--name baseline-host`. — Verified 2026-12-25: ci-mirror-c exit 0 (group c filter, every suite passed); baseline-host exit 0
- [X] T-R03G1003-031 (lead) After pushing the resource commit, read its `ci` run with `gh run list` (never watching a
  queued run); record the outcome in research §Tuning; a failure is fixed before the gate is recorded. — Verified 2026-12-25: ci run 51731021558 of the T-029 commit queued without a runner after 18 min (state recorded in research Tuning); earlier runs cancelled by pushes; a completed run is read before record

## Phase 11: Reference regression

- [X] T-R03G1003-032 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-25: reference-1 and reference-2 exit 0

## Phase 12: Documents

- [X] T-R03G1003-033 (lead) `docs/automatedtesting.md` (the six lifts, the garden probe, the resource and its
  `VC_WRITE_CURRICULUM` rewrite) and README (R03-G10 row: R03-G10-03 pass, the lifts and Polar Waveglass's unchanged
  catalog; the ExperiencesRound03 row; the date). Then `--name script-tests` in its three parts, alone. — Verified 2026-12-25: docs/automatedtesting.md R03-G10-03 section and date; README R03-G10 row, ExperiencesRound03 row and date; script-tests-a, -b, -c exit 0, run alone
- [X] T-R03G1003-034 (lead) Reconcile the text with the installed code: contracts (every public declaration, internal
  statics as built), research D2/D3/D4 (every redraw and rejection path as built), the spec's band table (any
  narrowing), data-model.md; then `--name docs`. — Verified 2026-12-25: contract As built section, research D3 widening to hc, CHK020 text, Tuning; docs exit 0 (.autonomy/migration/checks/R03-G10-03.docs.json)

## Phase 13: Close

- [X] T-R03G1003-035 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then the catalog
  check last (`--name catalog`), seal and record. — Verified 2026-12-25: /speckit-converge round 1 appended nothing (0 findings); catalog exit 0 (.autonomy/migration/checks/R03-G10-03.catalog.json); record after the completed ci run

## Dependencies

- T-001 → every agent brief. T-004 → T-005 → T-006 and T-007 → T-008; T-005 → T-010, T-017, T-015 (the garden calls
  the lifts).
- Agent C: T-009 → T-010; T-016 → T-017; T-021; T-024. Agent D: T-011 → T-012; T-014 → T-015; T-018; T-020;
  T-022 → T-023. T-012 (types) is the contract C and E compile against; T-019 is read by T-012's `standard`.
- T-010, T-012, T-015, T-017, T-019, T-021, T-023 → T-025 → T-026 → T-027 (with T-002, T-003) → T-028 … T-034 →
  T-035. T-013 needs T-010 and T-017 and runs in T-025.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A, C, D and E draft at the same time (disjoint files; C, D and E against the contracts of the lifts); agent B
  starts once A's draft is installed; the lead runs T-001 … T-003, installs A (T-006), B (T-007/008), writes the probe
  (T-013), then installs C, D and E together (T-025).
- `core-27`, `core-26`, `polar-27` and `sim-27`/`sim-26` in parallel pairs; the reference chunks and script tests alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-010, T-012 and T-019 pass `host-core`; US3's
proofs ride on the same compile; then the stored resource and pins (US2), teaching and refusals (US4, US5), platforms,
CI, reference, documents and the close. The lifts of US5 are foundational because the compiler calls them.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1003-001 | 009, 010, 011, 012, 026 |
| FR-R03G1003-002 | 014, 015, 027 |
| FR-R03G1003-003 | 012, 013, 025, 026 |
| FR-R03G1003-004, 005 | 009, 010 |
| FR-R03G1003-006 | 016, 017, 018 |
| FR-R03G1003-007 | 017, 018 |
| FR-R03G1003-008 | 019, 020, 021 |
| FR-R03G1003-009 | 022, 023, 026 |
| FR-R03G1003-010 | 014, 015, 027 |
| FR-R03G1003-011 | 011 |
| FR-R03G1003-012 | 004 … 008, 022, 023 |
| SC-R03G1003-001 … 008 | 011; 016, 018; 018; 014, 027, 029; 020; 026; 022; 007, 029–032 |

## Analyze amendments (2026-12-24)

Report checked against the committed `CurriculumAcceptance`, `CurriculumBandAssembly`, `CurriculumBandFiller`,
`CurriculumDocument`, `CurriculumDraw`, `CanonicalJSON`, `CurriculumManifestCheck` and the Standing Wave Garden Core
(`Level`, `Field`, `Puzzle`, `Play`, `Solver`, `Replay`); 0 critical, 1 medium, 4 low; coverage 100 %.

- F1 (medium): `CurriculumAcceptance.accept` with kind `.solved` and no witness would have reached `verdict`, which
  answers "ambiguous" before anything else (unique false). contracts/curriculum-lifts.md now returns "unverified"
  directly and maps the other kinds to their raw value without calling `summary` or `replays`; T-R03G1003-004 tests it.
- F2 (low): decode names the committed `StandingWaveGardenLevel.decode(_:)` (it refuses noncanonical bytes itself).
- F3 (low): `isBoard` is an instance method: `StandingWaveGardenPuzzle(level:).isBoard(_:)`.
- F4 (low): the archived prompt's unique mechanic and shader signature are owned by R03-G10-01 (rules) and
  R03-G10-04/05 (GLSL); this feature has no shader (checklist CHK023). No artifact change.
- F5 (stale assumption, verify at T-R03G1003-007): `PolarCurriculumError`'s committed cases `resource`, `schema(Int)`
  and `digest` satisfy `CurriculumStoreFailure` by an empty extension.
