# Tasks: R03-G14-03 — Surface Sonata: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [contracts/shared-steps.md](contracts/shared-steps.md),
[quickstart.md](quickstart.md), [checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G14-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `SS/CoreTests/SurfaceSonataProbeTests.swift`, the generated resource, tuning of
    `SonataCurriculumManifest.standard`'s attempt limits, the API baseline, `Packages/VisualCore/README.md`,
    `README.md`, `docs/automatedtesting.md`, the spec documents, every run, pin, tick and commit.
  - Agent A drafts `Math/CyclicProfile+Rests.swift` and `MathTests/CyclicProfileRestsTests.swift`.
  - Agent B drafts the `fillOne` change of `Sim/CurriculumBandFiller.swift` and
    `SimTests/CurriculumBandFillerOneTests.swift`.
  - Agent C drafts `SS/Core/SurfaceSonataCompiler.swift` and `SS/CoreTests/SurfaceSonataCompilerTests.swift`,
    against the shared steps' contract.
  - Agent D drafts `SS/Core/SurfaceSonataCurriculum.swift` and `SS/CoreTests/SurfaceSonataCurriculumTests.swift`,
    against the compiler contract.
  - Agent E drafts `SS/Core/SurfaceSonataCurriculum+Authored.swift` (`standardAuthored`, the 10 recipes of spec
    clarify Q5).
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed 0x0000ee33507247b6 (never changed after the pin); a test-only
  manifest of 5 small shapes (1 … 2 patches, 1 turnable, 1 … 2 beads, attempts 300) for `compile` = concatenation,
  the cross-band duplicate and refusals; one of attempts 1 for exhaustion; the three spec counterexamples as fixed
  recipes and levels with the spec's numbers. Every random draw comes from `SeededRandom` with a seed derived by
  `SeedDerivation` from a fixed test constant. No placeholder levels. Pins follow the "RECORD" rule (pin after the
  writing run and two agreeing host runs).
- **Paths:** `Math` is `Packages/VisualCore/Sources/VisualCoreMath`; `MathTests` is
  `Packages/VisualCore/Tests/VisualCoreMathTests`; `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`;
  `SimTests` is `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `R3` is `Packages/ExperiencesRound03`; `SS` is
  `Packages/ExperiencesRound03/SurfaceSonata`.
- **Test time:** each test case under 30 s on the host (measured, not asserted on CI); bands 1 … 4 one case each,
  band 5 one parameterized case per generated slot (research D5) and one per level for the certificate re-check; the
  full band-5 compile only in the probe test; no soak or long replay run; generation always bounded (8 repair rounds,
  64 start tries, the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G13-03 (applied up front)

- **Compile once per process**: a shared static per band; `compile` = concatenation proven on the small manifest.
- **Authored recipes** are checked against moves 1 … 27, their own slack and their band's ideas, never the band shape.
- **Resource bootstrap.** `{}` in the working tree only until the first compile; the `Package.swift` entry is committed
  together with the generated file.
- **CI.** Loops, not nested literals; no `catch let … as` on a typed-throws call; no e-mail- or UUID-shaped literal;
  the API baseline updated before any push with the new public declarations; pushes batched.
- **Text equals code before close** (the last documents task).

## Phase 1: Setup

- [X] T-R03G1403-001 (lead) Baseline: `SS/Core` is unchanged since 84e0ba440; record `--name baseline` (plan table). — Verified 2026-12-25: baseline exit=0 (SS/Core unchanged since 84e0ba440)
- [X] T-R03G1403-002 (lead) Resource bootstrap: `SS/Core/Resources/SurfaceSonataCurriculum.json` holds `{}` in the
  working tree only; replaced by T-R03G1403-028 and committed only then. Evidence: `host-core-r2`. — Verified 2026-12-25: resource written by resource-write exit=0 (66,384 bytes)
- [X] T-R03G1403-003 (lead) `R3/Package.swift`: `SurfaceSonataCore` gains `resources:
  [.copy("Resources/SurfaceSonataCurriculum.json")]` (no product, target or test target added). Committed with
  T-R03G1403-028. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-25: Package.swift resources entry; host-core, host-core-r2, host-core-r3 exit=0 (152 tests)

## Phase 2: Foundational — the two shared steps (US5)

- [X] T-R03G1403-004 [P] [US5] Write tests first in `MathTests/CyclicProfileRestsTests.swift` (agent A), per
  contracts/shared-steps.md: equality with `descent` on every index of 200 seeded rings (seed 0x5EED1403, 3 … 24
  values in −20 … 20); a flat ring rests on itself everywhere; a single symmetric crest teeters (nil); `[]` for 0, 1
  and 2 values; the 24 heights of counterexample 3's target membrane give the model's rests. Check: `--name host-math`. — Verified 2026-12-25: host-math exit=0 (6 rest-map tests)
- [X] T-R03G1403-005 [US5] Write `Math/CyclicProfile+Rests.swift` (agent A): `CyclicProfile.rests(_:) -> [Int?]` with
  `///` docs (range, cost, determinism). Check: `--name host-math`; `--name documented-api-math`. — Verified 2026-12-25: host-math exit=0; documented-api-math exit=0
- [X] T-R03G1403-006 [P] [US5] Write tests first in `SimTests/CurriculumBandFillerOneTests.swift` (agent B): for a
  seeded toy candidate closure (accept when the first draw is divisible by 5, key from the draw), `fillOne` for every
  (band 0 … 2, position 0 … 3) equals `fill`'s candidate at that position with the same seen set, and its counts sum
  to `fill`'s tally; the accepted attempt index; `.shape("band")`, `.shape("perBand")`, `.shape("position")`;
  attempts 0 → `.exhausted(band:level:rejections:)` with the global index. Check: `--name host-math`. — Verified 2026-12-25: host-math exit=0 (fillOne tests + existing filler tests)
- [X] T-R03G1403-007 [US5] Change `Sim/CurriculumBandFiller.swift` (agent B): add `CurriculumSlotFill` and
  `fillOne(band:perBand:position:attempts:seed:seen:candidate:)` per the contract; `fill` calls it per position; the
  mapped-failure overload follows. `fill`'s results, errors, counts and order unchanged (the existing
  `CurriculumBandFillerTests` unchanged). Check: `--name host-math`; `--name documented-api-sim`;
  `--name baseline-host` (every earlier curriculum test in VisualCore). — Verified 2026-12-25: host-math exit=0; documented-api-sim exit=0; baseline-host exit=0
- [X] T-R03G1403-008 (lead) API baseline: `python3 scripts/check_public_api.py --update`, then `--name api`; only the
  two steps' lines are new, nothing moves. Rows in `Packages/VisualCore/README.md`. Pushed only with this baseline. — Verified 2026-12-25: API baseline +6 lines, 0 undocumented

## Phase 3: User Story 1 — a complete, ordered catalog of 100 membranes (P1) 🎯 MVP

- [X] T-R03G1403-009 [P] [US1] Write tests first in `SS/CoreTests/SurfaceSonataCompilerTests.swift` (agent C):
  - **Construction.** For the 10 authored recipes and 5 fixed generated ones, `level(from:id:budget:)` gives
    amplitudes, frequencies and phases = start, pinned, beads and cradles exactly and ignores the target.
  - **Generation.** For each standard shape, 20 seeded `generate` draws give recipes inside the shape (patch,
    turnable and bead counts, lengths), turnable amplitudes distinct, pinned start = target, every bead settled at the
    target on a distinct rest inside its cradle, `start = target`; same seed, same recipe; a shape that cannot place
    its beads gives `crowded`.
  - **Screen.** `screen` is nil exactly when the solver counts 1 solution, on 40 seeded drafts per turnable count
    (1, 2, 3) and the 3 counterexamples; a returned setting solves (`physicalJudge`) and differs from the target.
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `outOfBand`, `overBudget`, and an accepted one whose
    witness target equals the hidden target and replays with `SurfaceSonataReplay.verify` at budget moves + slack.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `ss-001` …; levels rebuilt with id and budget moveCount + slack; `compileSlot` for each
    generated slot of its band 1 equals the stored entry.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-010 [US1] Write `SS/Core/SurfaceSonataCompiler.swift`, part 1 (agent C), per contracts/curriculum.md
  and spec clarification 2: `workBudget`, `maxRepairs`, `level(from:id:budget:)`, `generate` (draw order of the
  contract; rejections `twin`, `crowded`), `rests` through `CyclicProfile.rests` on `SurfaceSonataMembrane.heights`,
  `screen` (research D3: height tables, solver entry order, first solving setting other than the target), the start
  through `CurriculumDraw.start` (sizes [4, 12] per turnable patch, half widths [shape.frequencyShift, 6], moves n … n,
  64 tries, distance = frequency line distance + `RingTurns` phase distance; `noCandidate`), `accept` through
  `CurriculumAcceptance.accept` (`largestBudget` 60; a thrown solver error → `invalidLevel`), the candidate step with
  rejection keys exactly `twin`, `crowded`, `targetFails`, `ambiguous`, `noCandidate`, `invalidLevel`, `trivial`,
  `unsolvable`, `undecided`, `uncertified`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `turnsMismatch`,
  `untaught`, `duplicate`; bands through `CurriculumBandAssembly.assemble`, seeds from the shared filler;
  `finalEntries` with ids `CurriculumText.levelID(prefix: "ss", index:)`, world index / 10 + 1, tier = world, slot,
  attempt, palette and variety from `LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)`
  (scope "r03-g14"); `compile` through `joinBands`; `compileSlot` through `CurriculumBandFiller.fillOne`. `///` docs.
  Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-011 [P] [US1] Write tests first in `SS/CoreTests/SurfaceSonataCurriculumTests.swift`, catalog part
  (agent D), working from the loaded resource (bands 1 … 4 also compiled once per process): 100 entries, 20 per band,
  ids `ss-001` … `ss-100`, world and tier (SC-R03G1403-001); every witness verifies with `SurfaceSonataReplay.verify`
  and its `SurfaceSonataReplay.actions(for:in:)` played on a `SurfaceSonataPlay` give `solved` with moveCount =
  turns.count ≤ budget ≤ 60; palette and variety equal `planCurriculum` for the standard seed (FR-R03G1403-011).
  Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-012 [US1] Write `SS/Core/SurfaceSonataCurriculum.swift`, part 1 (agent D): `SonataIdea`,
  `SonataRecipe`, `SonataBandShape`, `SonataCurriculumManifest` (constants `perBand` 20, `authoredPerBand` 2,
  `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id `surface-sonata`, seed 0x0000ee33507247b6,
  the spec's band table with names "single-voice", "held-note", "duet", "wide-chord", "full-sonata" and attempts
  2,000, `standardAuthored`), `SonataCurriculumEntry` (with `slot`, `attempt`, `repairs`), `SonataCurriculumError`
  (reason code `r3-g14.curriculum`, `CurriculumFillFailure`, `CurriculumStoreFailure`), `SurfaceSonataCurriculum`
  init. `///` docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-013 (lead) Probe: `SS/CoreTests/SurfaceSonataProbeTests.swift` runs the candidate step per standard
  shape until 20 acceptances or the shape's attempts and prints one `PROBE <band>` line (attempts, acceptances,
  rejections by reason, repairs, move range and median, screens and solves with their seconds, largest work and
  certificate); then the full `compileBand` of band 5 once with its seconds; `VC_WRITE_CURRICULUM` writes the fresh
  catalog. No wall-clock assertion. Figures go to research §Tuning; a band that does not fill is narrowed (never
  widened) and recorded in the spec table. Check: `--name probe`. — Verified 2026-12-25: probe, probe-r2 exit=0; figures in research Tuning

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1403-014 [P] [US2] Write tests in `SS/CoreTests/SurfaceSonataCurriculumTests.swift`, resource part
  (agent D): digest of `load()` equals a pinned constant ("RECORD" until two host runs agree, printing
  `PROBE curriculum-digest <value>`); bands 1 … 4 (4 cases) the fresh compile encodes equal to the resource's
  entries; band 5 one parameterized case per generated slot 2 … 19: `compileSlot` with the authored keys and
  fingerprints plus those of the stored generated entries of earlier slots equals the stored entry
  (research D5); `decode(encoded())` round trip; stored rejection totals equal the per-band sum; LF ending and sorted
  keys; a changed seed changes a generated band-1 level and none of band 1's authored ones; seeds 0 and `UInt64.max`
  accepted (band 1 only). Check: `--name host-core`, `--name host-core-r2`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-015 [US2] Write `SS/Core/SurfaceSonataCurriculum.swift`, part 2 (agent D): `digest` through
  `CurriculumText.catalogDigest` (line `<fingerprint> <moveCount> <target.line>`); `encoded()` through
  `CurriculumDocument` with `CanonicalJSON.encoder` and a final LF; stored fields per spec clarify Q4 with `slot` and
  `attempt` (turn and contrast rows as dial ids via `SurfaceSonataMembrane.dialID` with direction ±1); `decode` through
  `CurriculumDocument.decodeCatalog` (levels canonical, rows parsed with `control(_:id:)` and checked as turnable
  dials, reason text the `physicalJudge` `canonicalText` of the turned target, world, tier, moveCount, target a
  setting of the level, every witness verified); `load()` through `CurriculumText.resourceData(bundle: .module,
  name:)`. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0

## Phase 5: User Story 3 — each membrane unique, reachable, proven and fair (P1)

- [X] T-R03G1403-016 [P] [US3] Write tests in `SS/CoreTests/SurfaceSonataCompilerTests.swift`, proof part (agent C),
  with the spec's numbers:
  - **Counterexample 1.** The recipe is refused `twin`; its level (start f [2, 3] p [4, 7], beads [0, 3, 8, 12],
    cradles at [0, 7, 8, 15], budget 12) counts 2 solutions, the target at 3 moves and the swap.
  - **Counterexample 2.** The level and its reflected, patch-swapped copy: different fingerprints, equal geometry
    keys, 1 solution at 5 turns each.
  - **Counterexample 3.** The target and the two hidden settings have equal `rests` at all 24 samples; `screen` finds
    a competitor; `repair` returns nil → `ambiguous`; the level (start f [1, 2] p [9, 1], beads [0, 7, 14], cradles at
    [2, 10, 18], budget 12) counts 25 solutions with the nearest 3 turns away.
  - **Images.** For 3 fixed levels (1, 2 and 3 turnable patches), the reflection and a patch reordering keep the
    solution count and fewest turns.
  - **Geometry key.** Equal under the reflection, patch order, id, budget and start; different for a moved bead, a
    changed cradle length and a changed amplitude.
  - **Repair.** A wide cradle the competitor leaves is shrunk first; else a separating bead is added at the first
    qualifying sample from the offset; none at the band's most beads → nil.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-017 [US3] Write `SS/Core/SurfaceSonataCompiler.swift`, part 2 (agent C): `repair` (spec
  clarification 2 step 6), `repaired` through `CurriculumRepair.repaired` (8 rounds; probe = `screen`; competitor
  through `CurriculumDraw.competitor` over the screen's one solution as domain indices), the reflection image and
  `geometryKey` through `CanonicalJSON.leastFingerprint` (spec clarify Q3). No second copy of any shared step. Check:
  `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-018 [P] [US3] Write tests in `SS/CoreTests/SurfaceSonataCurriculumTests.swift`, uniqueness part
  (agent D): every level's solve is `solved` with solutionCount 1, a contrast and moves in its band's range
  (generated) or 1 … 27 (authored), and its certificate re-checks to 1 with `SurfaceSonataReplay.verifyCertificate`
  (band 5 one parameterized case per level); brute force with `physicalJudge` and `PuzzleValidator.certify` agree with
  count 1 on every level of bands 1 … 4 and on the first 4 levels of band 5; `screen` nil on every level; 0 duplicate
  fingerprints and keys; a reflected, a patch-reordered and a both copy of a catalog level are each refused
  `duplicate` (SC-R03G1403-002, 003). Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1403-019 [P] [US4] Write `SS/Core/SurfaceSonataCurriculum+Authored.swift` (agent E): the internal static
  `SonataCurriculumManifest.standardAuthored`, the 10 recipes of spec clarify Q5 in band order with ideas `settle`,
  `wrap`, `stop`, `pinned`, `pair`, `chorus`, `wide`, `teeter`, `trio`, `clash` and the clarify notes; slack 4, 4, 4,
  4, 3, 3, 3, 3, 2, 2. Evidence: the authored check accepts all 10 with the model's moves. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-020 [P] [US4] Write tests in `SS/CoreTests/SurfaceSonataCurriculumTests.swift`, teaching part
  (agent D): the first 2 entries of each band are the authored recipes in order with idea and note and moves 2, 3, 4,
  3, 6, 5, 8, 9, 10, 12; no entry uses an idea introduced in a later band; authored levels made no repair; generated
  move counts non-decreasing within each band; medians of the 18 generated levels strictly rising (SC-R03G1403-005,
  006). Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-021 [US4] Write `SS/Core/SurfaceSonataCompiler.swift`, part 3 (agent C): `ideas(_:witness:)` per
  the spec's use rules, `introduction(of:)`, the idea gate through `CurriculumIdeas.isTaught` (`untaught`),
  `checkAuthored` (moves 1 … 27, own slack, 0 repair rounds (more than 1 solution → `.recipe(index:, reason:
  "ambiguous")`), its band's ideas, the seen check; a failure throws `.recipe(index:reason:)`). Unit test in the
  compiler file: `ideas` for one level per idea. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0

## Phase 7: User Story 5 — refusals and reports (P2)

- [X] T-R03G1403-022 [P] [US5] Write tests in `SS/CoreTests/SurfaceSonataCurriculumTests.swift`, refusal part (agent
  D); every refusal carries `r3-g14.curriculum` (SC-R03G1403-007): manifest refusals in check order (not a slug;
  4 shapes; 9 recipes; attempts 10,001; moves 0 … 3; slack 11; turnable 0; a recipe the level refuses with its reason
  code; a target that does not solve; a pinned start ≠ target; equal turnable amplitudes (`twin`); start = target;
  missing idea; note of 81 characters), each naming the first bad value; exhaustion with attempts 1 throws
  `.exhausted(band:level:rejections:)` and returns no partial catalog; decode refusals (schema 2, tampered digest,
  noncanonical level, bad turn row, bad reason text, wrong world, tier or moveCount). Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-023 [US5] Write `SS/Core/SurfaceSonataCurriculum.swift`, part 3 (agent D): the manifest
  initializer's checks in the contract's order through `CurriculumText.isSlug`, `CurriculumManifestCheck.validate` and
  `CurriculumText.isWithin`; recipe checks with id "ss-key" and budget 60. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0
- [X] T-R03G1403-024 [P] [US5] Write tests in `SS/CoreTests/SurfaceSonataCompilerTests.swift`, report part (agent
  C): a failing authored recipe throws `.recipe(index:reason:)`; a geometry key repeated across bands of the small
  manifest throws `.exhausted` with `["duplicate": 1]`. Check: `--name host-core`. — Verified 2026-12-25: host-core, host-core-r2, host-core-r3 exit=0 (152 tests); documented-api-core exit=0

## Phase 8: Integration — install, probe, tuning, resource and pins

- [X] T-R03G1403-025 (lead) Install the drafts of agents A and B; `--name host-math`, `--name baseline-host`,
  `--name documented-api-math`, `--name documented-api-sim`; then T-008. — Verified 2026-12-25: host-math, baseline-host exit=0
- [X] T-R03G1403-026 (lead) Install the drafts of agents C, D and E; scan them for e-mail- or UUID-shaped literals and
  absolute paths; `swift test --package-path R3 --filter SurfaceSonataCompilerTests` until green; run the probe
  (`--name probe`) and record its lines in research §Tuning. Check: `--name documented-api-core`. — Verified 2026-12-25: installed C, D, E; line and scan checks clean; host-core, host-core-r2, host-core-r3 exit=0 (152 tests)
- [X] T-R03G1403-027 (lead) Tuning: where a band is exhausted, a test case exceeds 30 s or the medians do not rise,
  tune only attempt limits (never above 10,000) or narrow a band (never the checks, never wider), recording each
  change in research §Tuning and the spec table. Then the type-check scan of the new test files with
  `-warn-long-expression-type-checking=100`; result in research §Tuning. — Verified 2026-12-25: slot 12 36 s -> screen prefix sums, host-core-r3 slowest 23.7 s; type-check-scan exit=0
- [X] T-R03G1403-028 (lead) Generate the resource with `VC_WRITE_CURRICULUM` (probe test), run the host tests twice,
  pin the digest, record the byte count in research §Tuning (under 1 MB), then `--name host-core` and
  `--name host-core-r2`. Commit the resource with T-002/003. — Verified 2026-12-25: resource-write exit=0, digest d05ff991 pinned, host-core, host-core-r2, host-core-r3 exit=0 (152 tests)

## Phase 9: Platforms

- [X] T-R03G1403-029 Run `--name core-27` and `--name core-26` (`SurfaceSonataCoreTests`; the loaded digest equals
  the pin) and `--name vc-27`, `--name vc-26` (`VisualCoreMathTests` and `VisualCoreSimulationTests` with the two new
  test classes) (SC-R03G1403-004, 008); iOS 27 and 26 in parallel; each under 540 s. — Verified 2026-12-25: core-27 exit=0 (154 tests), core-26 exit=0 (154), vc-27-r2 and vc-26-r2 exit=0 (25 tests; vc-27/vc-26 had left out the two mapped suites)

## Phase 10: CI

- [X] T-R03G1403-030 (lead) `--name ci-mirror-c` (group c already names `SurfaceSonata`; no workflow change; split
  into `-a`/`-b` by whole classes if it nears 540 s), `--name round03-curricula` (earlier digests under the
  refactored filler) and `--name baseline-host`. — Verified 2026-12-25: ci-mirror-c exit=124 (540 s) -> CI group d for SpectrumGarden|SurfaceSonata; ci-mirror-c-r2 exit=0, ci-mirror-d exit=0, round03-curricula exit=0 (12 suites), baseline-host exit=0
- [ ] T-R03G1403-031 (lead) After pushing the resource commit, read its `ci` run with `gh run list` (never watching a
  queued run); record the outcome in research §Tuning; a failure is fixed before the gate is recorded.

## Phase 11: Reference regression

- [X] T-R03G1403-032 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-25: reference-1 exit=0, reference-2 exit=0

## Phase 12: Documents

- [X] T-R03G1403-033 (lead) `docs/automatedtesting.md` (the two shared steps, the screen, the slot-split
  recompilation, the probe, the resource and its `VC_WRITE_CURRICULUM` rewrite) and README (R03-G14 row: R03-G14-03
  pass and the shared steps; the ExperiencesRound03 row; the date). Then `--name script-tests` in its three parts,
  alone. — Verified 2026-12-25: automatedtesting.md and README R03-G14 row; script-tests-a/b/c exit=0
- [X] T-R03G1403-034 (lead) Reconcile the text with the installed code: contracts (every public declaration, internal
  statics as built), research D2/D3/D5 (every rejection path as built), the spec's band table (any narrowing),
  data-model.md; then `--name docs`. — Verified 2026-12-25: contract (screen prefix sums, compileSlot index, internal helpers) and research Tuning reconciled; docs exit=0; documented-api-core-r2 exit=0

## Phase 13: Close

- [ ] T-R03G1403-035 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then the catalog
  check last (`--name catalog`), seal and record.

## Dependencies

- T-001 → every agent brief. T-004 → T-005; T-006 → T-007; T-005, T-007 → T-025 → T-008, and → T-010, T-017 (the
  compiler calls both steps).
- Agent C: T-009 → T-010; T-016 → T-017; T-021; T-024. Agent D: T-011 → T-012; T-014 → T-015; T-018; T-020;
  T-022 → T-023. T-012 (types) is the contract C and E compile against; T-019 is read by T-012's `standard`.
- T-010, T-012, T-015, T-017, T-019, T-021, T-023 → T-026 → T-027 → T-028 (with T-002, T-003) → T-029 … T-034 →
  T-035. T-013 needs T-010 and T-017 and runs in T-026.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A, B, C, D and E draft at the same time (disjoint files; C against the shared steps' contract); the lead
  runs T-001 … T-003, writes the probe (T-013), installs A and B (T-025), then installs C, D and E together (T-026).
- `core-27`/`core-26` and `vc-27`/`vc-26` in parallel pairs; the reference chunks and script tests alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-010, T-012 and T-019 pass `host-core`;
US3's proofs ride on the same compile; then the stored resource and pins (US2), teaching and refusals (US4, US5),
platforms, CI, reference, documents and the close. The shared steps of US5 are foundational because the compiler
calls them.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1403-001 | 009, 010, 011, 012, 027 |
| FR-R03G1403-002 | 014, 015, 028 |
| FR-R03G1403-003 | 012, 013, 026, 027 |
| FR-R03G1403-004 | 009, 010, 016, 017 |
| FR-R03G1403-005 | 009, 010, 018 |
| FR-R03G1403-006 | 009, 016, 018 |
| FR-R03G1403-007 | 016, 017, 018 |
| FR-R03G1403-008 | 019, 020, 021 |
| FR-R03G1403-009 | 022, 023, 027 |
| FR-R03G1403-010 | 014, 015, 028 |
| FR-R03G1403-011 | 011 |
| FR-R03G1403-012 | 004 … 008, 022, 023, 025 |
| SC-R03G1403-001 … 008 | 011; 016, 018; 018; 014, 028, 029; 020; 020, 027; 022; 008, 029–032 |

## Analyze amendments (2026-12-25)

Report checked against the committed `CurriculumDraw.start`, `CurriculumText` (`catalogDigest`, `levelID`,
`isWithin`, `resourceData`), `LevelVarietyPlanner.planCurriculum`, `CurriculumBandFiller`, `CurriculumRepair`,
`CurriculumProbe`, `CyclicProfile.descent` and the Surface Sonata level, membrane, solver, replay and play; 0 critical,
0 high, 0 medium, 4 low; coverage 100 %.

- I1 (low): spec clarify Q5 now says the stored recipes are the post-repair levels (authored check: 0 rounds).
- I2 (low): the play applies the replay's actions through `SurfaceSonataPlay.apply(_:)`; T-011 plays the actions of
  `SurfaceSonataReplay.actions(for:in:)` as listed.
- U1 (low): contract §Rules notes that `CurriculumDraw.start` wraps indices modulo the size; the distance closure
  measures the wrapped frequency's line distance.
- C1 (low): the unique mechanic and shader signature are owned by R03-G14-01 (rules) and R03-G14-04/05 (GLSL).
- S1 (stale assumption, verify at T-014): Swift Testing runs parameterized arguments in parallel under `swift test`
  and xcodebuild; if not, each slot case must still stay under 30 s.
- S2 (verify at T-010): the solver's entries are patch-major, frequency before phase (solver header), which fixes the
  screen's order and the competitor.
- S3 (verified): `xcodebuild_package.py --only-testing` accepts several ids, so `vc-27`/`vc-26` name both targets.

## Phase 14: Convergence

- [X] T-R03G1403-036 Pin the 10 authored contrast texts in `SS/CoreTests/SurfaceSonataCurriculumTests.swift`
  (`authoredRecipeIsUniqueAsWritten`): "unsettled::0:", "unsettled::0,1:", "unsettled::0:", "unsettled::0,1:",
  "unsettled::0,1:", "unsettled::0,1,2:", "unsettled::0,1,2:", "unsettled:0:2,3:", "unsettled::0,1,2,3:2,3" twice,
  as printed by `host-core-r3` and stated for 8 … 10 in spec clarify Q5, per spec clarify Q5 (partial) — Verified 2026-12-25: host-core-r4 exit=0 with the 10 contrast texts pinned
- [X] T-R03G1403-037 Run the Surface Sonata host tests on the final source (`--name host-core-r4`, the screen's doc
  comment changed after `host-core-r3`) per FR-R03G1403-002 (partial) — Verified 2026-12-25: host-core-r4 exit=0 (152 tests, 39 s) on the final source
