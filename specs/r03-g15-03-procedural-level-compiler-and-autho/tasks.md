# Tasks: R03-G15-03 — Interference Orchard: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md),
[checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G15-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `IO/CoreTests/InterferenceOrchardProbeTests.swift`, the generated resource,
    tuning of `OrchardCurriculumManifest.standard`'s attempt limits, `README.md`, `docs/automatedtesting.md`, the spec
    documents, every run, pin, tick and commit.
  - Agent C drafts `IO/Core/InterferenceOrchardCompiler.swift` and
    `IO/CoreTests/InterferenceOrchardCompilerTests.swift`.
  - Agent D drafts `IO/Core/InterferenceOrchardCurriculum.swift` and
    `IO/CoreTests/InterferenceOrchardCurriculumTests.swift`, against the compiler contract.
  - Agent E drafts `IO/Core/InterferenceOrchardCurriculum+Authored.swift` (`standardAuthored`, the 10 recipes of the
    spec's "Authored recipes" table with its notes).
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed 0x00003e65615476de (never changed after the pin); a test-only
  manifest of 5 small shapes (sides 2 … 4, 1 … 2 emitters, 1 turnable, 1 … 2 spots, attempts 300) for `compile` =
  concatenation, the cross-band duplicate and refusals; one of attempts 1 for exhaustion; the three spec
  counterexamples as fixed recipes and levels with the spec's numbers (counterexample 1 is the committed
  `r03-g15-cx-off` level of `OrchardFixtures.cxOff()`). Every random draw comes from `SeededRandom` with a seed derived
  by `SeedDerivation` from a fixed test constant (0x5EED1503). No placeholder levels. Pins follow the "RECORD" rule
  (pin after the writing run and two agreeing host runs).
- **Paths:** `R3` is `Packages/ExperiencesRound03`; `IO` is `Packages/ExperiencesRound03/InterferenceOrchard`.
- **Test time:** each test case under 30 s on the host (measured, not asserted on CI); bands 1 … 4 one case each,
  band 5 one parameterized case per generated slot (research D5) and one per level for the certificate re-check; the
  full band-5 compile only in the probe test; no soak or long replay run; generation always bounded (8 repair rounds,
  64 start tries, the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G14-03 (applied up front)

- **Compile once per process**: a shared static per band; `compile` = concatenation proven on the small manifest.
- **Authored recipes** are checked against moves 1 … 27, their own slack and their band's ideas, never the band shape.
- **Resource bootstrap.** `{}` in the working tree only until the first compile; the `Package.swift` entry is committed
  together with the generated file.
- **Screen cost.** Prefix sums of the pinned and outer turnable emitters from the start (R03-G14-03's 36 s slot case).
- **CI.** Loops, not nested literals; no `catch let … as` on a typed-throws call; no e-mail- or UUID-shaped literal;
  pushes batched.
- **Text equals code before close** (the last documents task).

## Phase 1: Setup

- [X] T-R03G1503-001 (lead) Baseline: `IO/Core` is unchanged since 1402d5494; record `--name baseline` (plan table). — Verified 2026-12-25: baseline exit=0 (IO/Core unchanged since 1402d5494)
- [X] T-R03G1503-002 (lead) Resource bootstrap: `IO/Core/Resources/InterferenceOrchardCurriculum.json` holds `{}` in
  the working tree only; replaced by T-R03G1503-024 and committed only then. Evidence: `host-core-r2`. — Verified 2026-12-25: resource written by resource-write exit=0 (73,705 bytes)
- [X] T-R03G1503-003 (lead) `R3/Package.swift`: `InterferenceOrchardCore` gains `resources:
  [.copy("Resources/InterferenceOrchardCurriculum.json")]` (no product, target or test target added). Committed with
  T-R03G1503-024. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-25: Package.swift resources entry; load() passes in host-core, host-core-r2 exit=0

## Phase 2: User Story 1 — a complete, ordered catalog of 100 orchards (P1) 🎯 MVP

- [X] T-R03G1503-004 [P] [US1] Write tests first in `IO/CoreTests/InterferenceOrchardCompilerTests.swift`, part 1
  (agent C):
  - **Construction.** For the 10 authored recipes and 5 fixed generated ones, `level(from:id:budget:)` gives grid,
    cells, powers and phases = start, pinned, spots, growth, wave number and thresholds exactly and ignores the target.
  - **Intensity.** `intensity(recipe, setting, at:)` equals `InterferenceOrchardField.intensities` at every spot of 40
    seeded built levels and settings.
  - **Generation.** For each standard shape, 20 seeded `generate` draws give recipes inside the shape (sides, emitter,
    turnable and spot counts, k), turnable target powers 1 … 3, pinned start = target, T ≤ S drawn from the target's
    free-cell intensities, every spot unscorched at the target, growth spots lit and dormant spots dark there, no
    dormant spot where the shape forbids it, spots in row order (y, then x), `start = target`; same seed, same recipe;
    a shape whose grid leaves too few lit cells gives `crowded`; a draw with no positive free-cell intensity gives
    `dark` (a fixed single-emitter fixture).
  - **Screen.** `screen` is nil exactly when the solver counts 1 solution, on 40 seeded drafts per turnable count
    (1, 2, 3) and the 3 counterexamples; a returned setting solves (`physicalJudge`) and differs from the target.
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `outOfBand`, `overBudget`, and an accepted one whose
    witness target equals the hidden target and replays with `InterferenceOrchardReplay.verify` at budget moves + slack.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `io-001` …; levels rebuilt with id and budget moveCount + slack; `compileSlot` for each
    generated slot of its band 1 equals the compiled entry (except index, id, world, tier, palette, variety).
  - Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-005 [US1] Write `IO/Core/InterferenceOrchardCompiler.swift`, part 1 (agent C), per
  contracts/curriculum.md and spec clarify Q2: `workBudget`, `maxRepairs`, `level(from:id:budget:)`, `intensity`
  (`CyclicProfile.weightedSum` over `InterferenceOrchardField.table`, d by `GridPoint.manhattanDistance`), `generate`
  (the draw order of spec clarify Q2; rejections `silent` for a recipe check, `dark`, `crowded`), `screen` (research
  D3: per-emitter intensity tables at the spots, the solver's entry order, prefix sums, first solving setting other
  than the target), the start through `CurriculumDraw.start` (sizes [4, 12] per turnable emitter, half widths
  [shape.powerShift, 6], moves n … n, 64 tries, distance = power line distance of the wrapped draw + `RingTurns` phase
  distance; `noCandidate`), `accept` through `CurriculumAcceptance.accept` (`largestBudget` 60; a thrown solver error →
  `invalidLevel`), the candidate step with rejection keys exactly `silent`, `dark`, `crowded`, `targetFails`,
  `ambiguous`, `noCandidate`, `invalidLevel`, `trivial`, `unsolvable`, `undecided`, `uncertified`, `outOfBand`,
  `overBudget`, `noContrast`, `unverified`, `turnsMismatch`, `untaught`, `duplicate`; bands through
  `CurriculumBandAssembly.assemble`, seeds from the shared filler; `finalEntries` with ids
  `CurriculumText.levelID(prefix: "io", index:)`, world index / 10 + 1, tier = world, slot, attempt, palette and
  variety from `LevelVarietyPlanner.planCurriculum` (scope "r03-g15", bands 5, perBand 20); `compile` through
  `joinBands`; `compileSlot` through `CurriculumBandFiller.fillOne`. `///` docs and a file header as R03-G14-03's.
  Check: `--name host-core`; `--name documented-api`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-006 [P] [US1] Write tests first in `IO/CoreTests/InterferenceOrchardCurriculumTests.swift`, catalog
  part (agent D), working from the loaded resource (bands 1 … 4 also compiled once per process): 100 entries, 20 per
  band, ids `io-001` … `io-100`, world and tier (SC-R03G1503-001); every witness verifies with
  `InterferenceOrchardReplay.verify` and its `actions(for:in:)` applied to an `InterferenceOrchardPlay` (`apply(_:)`,
  ending with `.commit(tick:)`) give `solved` with moveCount = turns.count ≤ budget ≤ 60; palette and variety equal
  `planCurriculum` for the standard seed (FR-R03G1503-011). Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-007 [US1] Write `IO/Core/InterferenceOrchardCurriculum.swift`, part 1 (agent D): `OrchardIdea`,
  `OrchardRecipe`, `OrchardBandShape`, `OrchardCurriculumManifest` (constants `perBand` 20, `authoredPerBand` 2,
  `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id `interference-orchard`, seed
  0x00003e65615476de, the spec's band table with names "first-light", "pinned-grove", "duet-grove", "scorch-grove",
  "full-orchard" and attempts 2,000, `standardAuthored`), `OrchardCurriculumEntry` (with `slot`, `attempt`,
  `repairs`), `OrchardCurriculumError` (reason code `r3-g15.curriculum`, `CurriculumFillFailure`,
  `CurriculumStoreFailure`), `InterferenceOrchardCurriculum` init. `///` docs. Check: `--name host-core`;
  `--name documented-api`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-008 (lead) Probe: `IO/CoreTests/InterferenceOrchardProbeTests.swift` runs the candidate step per
  standard shape until 20 acceptances or the shape's attempts and prints one `PROBE <band>` line (attempts,
  acceptances, rejections by reason, repairs, move range and median, screens and solves with their seconds, largest
  work and certificate); then the full `compileBand` of band 5 once with its seconds; `VC_WRITE_CURRICULUM` writes the
  fresh catalog. No wall-clock assertion. Figures go to research §Tuning; a band that does not fill is narrowed (never
  widened) and recorded in the spec table. Check: `--name probe`. — Verified 2026-12-25: probe exit=0; figures in research Tuning

## Phase 3: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1503-009 [P] [US2] Write tests in `IO/CoreTests/InterferenceOrchardCurriculumTests.swift`, resource part
  (agent D): digest of `load()` equals a pinned constant ("RECORD" until two host runs agree, printing
  `PROBE curriculum-digest <value>`); bands 1 … 4 (4 cases) the fresh compile encodes equal to the resource's
  entries; band 5 one parameterized case per generated slot 2 … 19: `compileSlot` with the authored keys and the stored
  earlier slots' geometry keys and "io-key" fingerprints as the seen set equals the stored entry (except index, id,
  world, tier, palette, variety); `encoded()` → `decode` round trip byte-equal; compiling band 1 twice gives equal
  bytes; band 1 of a manifest with seed + 1 changes its generated levels and keeps its authored ones (SC-R03G1503-004).
  Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-010 [US2] Write `IO/Core/InterferenceOrchardCurriculum.swift`, part 2 (agent D): `digest` through
  `CurriculumText.catalogDigest` over lines `<fingerprint> <moveCount> <target.line>`; `encoded()` and `decode` through
  `CurriculumDocument` (schema 1, keys of spec clarify Q4 plus `slot`, `attempt`, seed as 16 lowercase hex digits);
  `load()` from `Bundle.module` through `decodeCatalog`; every decode refusal of the contract (`resource`,
  `schema(n)`, `digest`). Check: `--name host-core`; `--name documented-api`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0

## Phase 4: User Story 3 — each orchard unique, reachable, proven and fair (P1)

- [X] T-R03G1503-011 [P] [US3] Write tests in `IO/CoreTests/InterferenceOrchardCompilerTests.swift`, proof part
  (agent C): counterexample 1 (`r03-g15-cx-off` has 12 solutions; a recipe with a turnable target power 0 is refused
  `silent`); counterexample 2 (authored 6 and its mirrored, shifted copy: equal `geometryKey`, different fingerprints,
  1 solution at 5 turns each to powers [3, 3] phases [6, 7]); counterexample 3 (`screen` returns powers [1, 1] phases
  [8, 11]; `repair` returns nil; `repaired` gives `ambiguous`; the 7-spot level from start [3, 3] / [2, 1] has 2
  solutions, the cheapest the hidden target at 9 turns); each of the 8 key images of 10 catalog-like recipes keeps the
  solution count and moves; emitter reordering keeps the key; `repair` adds exactly one spot, growth on a lit cell and
  dormant on a dark one, never on a scorched cell, never dormant where forbidden, and the competitor then fails.
  Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-012 [US3] Write `IO/Core/InterferenceOrchardCompiler.swift`, part 2 (agent C): `repair` (spec
  clarification 2 step 5, the offset drawn once per candidate, cap `mostSpots`), the repair loop through
  `CurriculumRepair.repaired` with `maxRepairs` and the screen probe (domain indices [power, phase] per turnable
  emitter), `geometryKey` (spec clarify Q3; `CanonicalJSON.leastFingerprint` over 8 translated images), the seen check
  on geometry key and "io-key" fingerprint at budget 60. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-013 [P] [US3] Write tests in `IO/CoreTests/InterferenceOrchardCurriculumTests.swift`, uniqueness part
  (agent D): every level's solver result is `solved` with solution count 1, a certificate that
  `InterferenceOrchardReplay.verifyCertificate` re-checks to 1 (band 5 one parameterized case per level), a contrast and
  moves in its band's range (authored: 1 … 27); `PuzzleValidator.certify` and an in-test brute force with
  `physicalJudge` agree on every level of bands 1 … 4 and on 4 band-5 levels (indices 82, 88, 94, 99); the screen is
  nil on every level; 100 distinct fingerprints and geometry keys; a mirrored copy, a shifted copy in a larger grid, an
  emitter-reordered copy and one with all three of a catalog level are refused `duplicate` (SC-R03G1503-003). Check:
  `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0

## Phase 5: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1503-014 [P] [US4] Write `IO/Core/InterferenceOrchardCurriculum+Authored.swift` (agent E): the internal
  static `OrchardCurriculumManifest.standardAuthored` with the 10 recipes of the spec table in order (grid, k, T, S,
  emitter cells, target powers and phases, pinned, spot cells in row order with growth flags, start, slack = budget −
  moves: 4, 4, 4, 4, 3, 3, 3, 3, 2, 2), ideas `light`, `wrap`, `power`, `pinned`, `pair`, `dormant`, `scorch`, `wake`,
  `trio`, `crowd`, and the spec's 10 notes verbatim (each at most 80 characters). `///` docs. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-015 [P] [US4] Write tests in `IO/CoreTests/InterferenceOrchardCurriculumTests.swift`, teaching part
  (agent D): the first 2 entries of each band are the authored recipes in order with their ideas and notes; each
  authored entry's moves and contrast (dial id, direction, judgement text) equal the spec table; for every level each
  idea it uses was introduced at or before its band (SC-R03G1503-005); within each band the generated moves never
  decrease and the medians of the 18 generated levels rise strictly from band 1 to band 5 (SC-R03G1503-006).
  Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-016 [US4] Write `IO/Core/InterferenceOrchardCompiler.swift`, part 3 (agent C): `ideas(_:witness:)`
  per spec §Ideas and the contract (wrap replayed from the level's start); the `untaught` gate through
  `CurriculumIdeas.isTaught`; tests in `InterferenceOrchardCompilerTests.swift` with one fixed level per idea. Check:
  `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0

## Phase 6: User Story 5 — refusals and reports (P2)

- [X] T-R03G1503-017 [P] [US5] Write tests in `IO/CoreTests/InterferenceOrchardCurriculumTests.swift`, refusal part
  (agent D): at least 6 manifest refusals with reason code `r3-g15.curriculum` and the first bad value (id not a
  slug, 4 shapes, 9 recipes, a shape with turnable above its least emitter count, a recipe with a turnable target
  power 0 (`silent`), a recipe whose start solves, a note of 81 characters); the attempts-1 manifest throws
  `.exhausted(band:level:rejections:)` with counts; decode refusals (schema 2, a changed digest, an unknown idea, a turn
  row naming a pinned dial, direction 2); seeds 0 and `UInt64.max` compile band 1. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-018 [US5] Write `IO/Core/InterferenceOrchardCurriculum.swift`, part 3 (agent D): the manifest
  initializer's checks in the contract's order through `CurriculumManifestCheck.validate`. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0
- [X] T-R03G1503-019 [P] [US5] Write tests in `IO/CoreTests/InterferenceOrchardCompilerTests.swift`, report part
  (agent C): the rejection counts of a small band sum to its attempts; every key is one of the 18 named reasons; the
  cross-band duplicate on the small manifest is refused by `joinBands`. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2 exit=0 (165 tests, digest 37459da0…); documented-api exit=0

## Phase 7: Integration — install, probe, tuning, resource and pins

- [X] T-R03G1503-020 (lead) Install the drafts of agents C, D and E; scan them for e-mail- or UUID-shaped literals and
  absolute paths; `swift build` of `InterferenceOrchardCore`; fix compile errors in place (recorded in the task line). — Verified 2026-12-25: drafts of C, D, E installed unchanged; literal scan clean; build clean on first try
- [X] T-R03G1503-021 (lead) Run `--name probe` (T-R03G1503-008); record the figures in research §Tuning. — Verified 2026-12-25: probe exit=0; research Tuning
- [X] T-R03G1503-022 (lead) Tuning: where a band is exhausted, a test case exceeds 30 s or the medians do not rise,
  narrow the shape or change the attempt limit (never widen a range), update the spec table and §Tuning, rerun. — Verified 2026-12-25: every band fills within 2,000 attempts, medians 3,4,7,9,12; no tuning needed
- [X] T-R03G1503-023 (lead) `--name host-core` with the bootstrap resource: every test that does not read the resource
  passes; record the RECORD digest line. — Verified 2026-12-25: host-core exit=0 (165 tests; RECORD digest 37459da0…)
- [X] T-R03G1503-024 (lead) Generate the resource with `VC_WRITE_CURRICULUM` (`--name resource-write`), pin the digest,
  run the host tests twice (`host-core-r2`, `host-core-r3`) with the same digest; commit the resource, the
  `Package.swift` entry and the pin together; record byte count and time in §Tuning. — Verified 2026-12-25: resource-write exit=0 (46 s, 100 entries, 73,705 bytes); host-core-r2 exit=0 same pinned digest
- [X] T-R03G1503-025 (lead) `--name api` (no baseline change), `--name documented-api`, `--name round03-curricula`
  (every earlier curriculum digest unchanged), `--name type-check-scan`. — Verified 2026-12-25: api exit=0 (6486, no baseline change), documented-api exit=0, round03-curricula exit=0, type-check-scan exit=0 (no new expression over 100 ms)

## Phase 8: Platforms

- [X] T-R03G1503-026 Run `--name core-27` and `--name core-26` (`InterferenceOrchardCoreTests`; the loaded digest
  equals the pin on both runtimes) in parallel. — Verified 2026-12-25: core-27 exit=0 (sim-27.2), core-26 exit=0 (sim-26.5)

## Phase 9: CI

- [X] T-R03G1503-027 (lead) `--name ci-mirror-c` (group c already names `InterferenceOrchard`; no workflow change;
  split into halves if it nears 540 s). — Verified 2026-12-25: ci-mirror-c exit=0 but 458 s; Interference Orchard moved to CI group d; ci-mirror-d exit=0 (213 s), ci-mirror-c-r2 exit=0 (382 s)
- [ ] T-R03G1503-028 (lead) After pushing the resource commit, read its `ci` run with `gh run list` (never watching a
  queued run); record the outcome and the group-c duration in research §Tuning; fix any failure before the close.

## Phase 10: Reference regression and script tests

- [X] T-R03G1503-029 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-25: reference-1 exit=0, reference-2 exit=0
- [X] T-R03G1503-030 Run the script tests alone in three parts: `--name script-tests-a`, `-b`, `-c`. — Verified 2026-12-25: script-tests-a, -b, -c exit=0 (ledger tree unchanged)

## Phase 11: Documents

- [ ] T-R03G1503-031 (lead) `docs/automatedtesting.md` (the Interference Orchard curriculum entry and lessons),
  `README.md` R03-G15 row; `--name docs`.
- [ ] T-R03G1503-032 (lead) Reconcile the text with the installed code: contracts (every public declaration), data
  model, plan file table and research §Tuning match the sources; amendments recorded in this file.

## Phase 12: Close

- [ ] T-R03G1503-033 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then the catalog
  check (`--name catalog`, last), `seal --gate R03-G15-03`, `record --gate R03-G15-03 --result pass`, README totals.

## Analyze amendments (2026-12-25)

- I1: the cx-off fixture is `OrchardFixtures.cxOff()` (CoreTests), not `OrchardSolverFixtures`; fixtures line fixed.
- I2: T-006 names the play API (`apply(_:)` with `.turn(dial:direction:tick:)`, ending with `.commit(tick:)`).
- A1: spec guardrail "each test class" changed to "each test case" (the band-5 split relies on cases).
- S1 (stale assumption to verify before execution): the probe clamped power shifts, the Swift code wraps them modulo
  4 (research D8); T-R03G1503-021 records the Swift figures.
- R1 (implement round 1, before the agent briefs): the spec's authored table listed spots in draw order; it now lists
  them in row order (y, then x), as stored, and the contrast judgement indices were recomputed on the model
  (`g1503/resort.py`, `authored_sorted.json`): moves, targets, uniqueness and ideas unchanged.

## Dependencies

- T-001 → every agent brief. Agent C: T-004 → T-005; T-011 → T-012; T-016; T-019. Agent D: T-006 → T-007; T-009 →
  T-010; T-013; T-015; T-017 → T-018. Agent E: T-014.
- T-005, T-007, T-010, T-012, T-014, T-016, T-018 → T-020 → T-021 → T-022 → T-023 → T-024 (with T-002, T-003) →
  T-025 … T-032 → T-033.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents C, D and E draft at the same time (disjoint files; D against the compiler contract); the lead writes the
  probe test meanwhile.
- `core-27`/`core-26` in a parallel pair; the reference chunks and script tests alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-005, T-007 and T-014 pass `host-core`;
US3's proofs ride on the same compile; then the stored resource and pins (US2), teaching and refusals (US4, US5),
platforms, CI, reference, documents and the close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1503-001 | 004, 005, 006, 007, 022 |
| FR-R03G1503-002 | 009, 010, 024 |
| FR-R03G1503-003 | 007, 008, 021, 022 |
| FR-R03G1503-004 | 004, 005, 011, 012 |
| FR-R03G1503-005 | 004, 005, 013 |
| FR-R03G1503-006 | 004, 011, 013 |
| FR-R03G1503-007 | 011, 012, 013 |
| FR-R03G1503-008 | 014, 015, 016 |
| FR-R03G1503-009 | 017, 019 |
| FR-R03G1503-010 | 009, 010, 024 |
| FR-R03G1503-011 | 006, 007 |
| FR-R03G1503-012 | 017, 018, 025 |
| SC-R03G1503-001 | 006 |
| SC-R03G1503-002 | 013 |
| SC-R03G1503-003 | 011, 013 |
| SC-R03G1503-004 | 009, 024, 026 |
| SC-R03G1503-005 | 015 |
| SC-R03G1503-006 | 015, 022 |
| SC-R03G1503-007 | 011, 017, 019 |
| SC-R03G1503-008 | 025, 026, 027, 028, 029 |
