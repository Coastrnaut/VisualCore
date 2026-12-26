# Tasks: R03-G16-03 — Color Vaults: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md),
[checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
  Exception (analyze A6, M1): T-004 … T-025 land in one commit with the resource and the `Package.swift` entry (as
  8e5e58387 did for R03-G15-03); their ticks and evidence ride in that commit and nothing is pushed in between.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `CV/CoreTests/ColorVaultsProbeTests.swift`, the generated resource
    `CV/Core/Resources/ColorVaultsCurriculum.json`, tuning of `VaultCurriculumManifest.standard`'s attempt limits, the
    digest pin, `README.md`, `docs/automatedtesting.md`, the spec documents, every run, pin, tick and commit.
  - Agent A drafts `CV/Core/ColorVaultsCompiler.swift` and `CV/CoreTests/ColorVaultsCompilerTests.swift`.
  - Agent B drafts `CV/Core/ColorVaultsCurriculum.swift`, `CV/Core/ColorVaultsCurriculum+Authored.swift`
    (`standardAuthored`, the 10 recipes of the spec's "Authored recipes" table with its notes) and
    `CV/CoreTests/ColorVaultsCurriculumTests.swift`, against the compiler contract.
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed 0x0000cbccb57a181b (never changed after the pin); a test-only small
  manifest (id "cv-small-test", the 10 standard authored recipes, which the authored check never compares with the
  shape) of 5 key-disjoint shapes, 1 turnable gate each, widths 0 … 2, moves 1 … 4, slack 4, attempts 300, as (chambers,
  pinned, targets … most, dark): (2, 0, 1 … 1, no), (3, 1, 1 … 2, no), (4, 2, 2 … 3, yes), (6, 4, 2 … 3, yes),
  (7, 5, 1 … 2, no); the (chambers, pinned) classes differ per band and from every authored recipe of another band
  (authored: (2, 0) ×2 band index 0; (5, 3), (3, 1) index 1; (5, 2), (4, 1) index 2; (5, 2), (6, 3) index 3; (9, 5),
  (11, 7) index 4), so no geometry key repeats across bands; ideas cumulative as the standard introduction (index 0
  {hue, wrap}, then adding {nest, pinned}, {pair, shade}, {clash, leak}, {trio, crowd}); used for `compile` =
  concatenation, the cross-band duplicate and refusals (model: InterferenceOrchardCompilerTests.swift lines 18 … 24 and
  349 … 353); one of attempts 1 for exhaustion; the three spec counterexamples as the committed levels
  `r03-g16-cx-still` (`VaultSolverFixtures.cxStill()`), `r03-g16-deep` (`VaultFixtures.deep()`) and `r03-g16-cx-flag`
  (`VaultSolverFixtures.cxFlag()`) plus their recipe forms (cx-still with hidden target shift 3; the width-2 variant
  with hidden target 1); the brute force is `VaultSolverFixtures.brute(_:start:)`, which judges every setting with the
  independent plain judgement `VaultFixtures.plainJudge`, plus `physicalJudge` equal to `.solved` on the target. Every
  random draw comes from `SeededRandom` with a seed derived by `SeedDerivation` from a fixed test constant (0x5EED1603)
  or from the standard seed. No placeholder levels. Pins follow the "RECORD" rule (spec clarify Q5: pin after the
  writing run and two agreeing host runs; never seal with "RECORD").
- **Paths:** `R3` is `Packages/ExperiencesRound03`; `CV` is `Packages/ExperiencesRound03/ColorVaults`.
- **Test time:** each test case under 30 s on the host (measured, not asserted on CI); each band recompiles in one
  parameterized case through `compileBand` and one generated slot per band through `compileSlot` (research D6); no
  per-slot band split unless the probe shows a case near 30 s; the full `compile` only in the probe test; no soak or
  long replay run; generation always bounded (8 repair rounds, 64 start tries, at most 1,728 settings per twin test
  or screen, the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G15-03 (applied up front)

- **Compile once per process**: a shared static per band; `compile` = concatenation proven on the small manifest.
- **Authored recipes** are checked against moves 1 … 24, their own slack and their band's ideas, never the band shape.
- **Resource bootstrap.** `{}` in the working tree only until the first compile; the `Package.swift` entry is committed
  together with the generated file.
- **CI group time.** Interference Orchard's new tests pushed the group-c mirror to 458 s and it moved to group d;
  group c was already 403 s at R03-G16-02, so ColorVaults' new tests are budgeted under 100 s and a move to group d
  is likely (T-R03G1603-028).
- **CI.** Loops, not nested literals; no `catch let … as` on a typed-throws call; no e-mail- or UUID-shaped literal;
  pushes batched.
- **Text equals code before close** (the last documents task).

## Phase 1: Setup

- [X] T-R03G1603-001 (lead) Baseline: `CV/Core` is unchanged since 8501d00bf; record `--name baseline` (plan table). — Verified 2026-12-25: baseline exit=0 (ColorVaults/Core unchanged since 8501d00bf)
- [X] T-R03G1603-002 (lead) Resource bootstrap: `CV/Core/Resources/ColorVaultsCurriculum.json` holds `{}` in the
  working tree only; replaced by T-R03G1603-025 and committed only then. Evidence: `host-core-r2`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…); resource replaced by the 100-entry write
- [X] T-R03G1603-003 (lead) `R3/Package.swift`: `ColorVaultsCore` gains `resources:
  [.copy("Resources/ColorVaultsCurriculum.json")]` (no product, target or test target added). Committed with
  T-R03G1603-025. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-25: load() from Bundle.module passes in host-core-r4, core-27 and core-26 (all exit=0)

## Phase 2: User Story 1 — a complete, ordered catalog of 100 vaults (P1) 🎯 MVP

- [X] T-R03G1603-004 [P] [US1] Write tests first in `CV/CoreTests/ColorVaultsCompilerTests.swift`, part 1 (agent A):
  - **Construction.** For the 10 authored recipes and 5 fixed generated ones, `level(from:id:budget:)` gives parents,
    source, shifts = start, filter starts and widths, pinned gates and chamber targets exactly and ignores the hidden
    target; a recipe whose start solves throws `startSolved`.
  - **Shown.** `shown(recipe, setting)` equals `ColorVaultsField.hues` (raw value) where `lit` and 12 where dark, at
    every chamber of the committed fixtures and of 40 seeded built levels and settings; a short setting reads the
    recipe's start for the missing entries and never traps.
  - **Generation.** For each standard shape, 20 seeded `generate` draws give recipes inside the shape (chamber count,
    depth at most 3, at most 3 inner chambers per chamber, m turnable gates, widths, start 0 for width 0, drawn
    target count, dark targets only where the shape allows), pinned start = target, a clash-free hidden target that
    `physicalJudge` solves, no twin, the first target a hue target on a lit inner chamber, `start = target` and the
    shape's slack; same seed, same recipe; fixed drafts give `twin` (a turnable gate behind a dark parent), `dark`
    (no lit inner chamber) and `crowded` (too few chambers for the drawn targets).
  - **Twin and screen.** On 40 seeded drafts per band (after the repair), `screen` is nil exactly when the solver
    counts 1 solution; a returned setting solves (`physicalJudge`) and differs from the target; `twin` is nil on
    every accepted draft.
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `outOfBand`, `overBudget` (an over-large slack passed
    directly), and an accepted one whose witness target equals the hidden target and replays with
    `ColorVaultsReplay.verify` at budget moves + slack.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `cv-001` …; levels rebuilt with id and budget moveCount + slack; `compileSlot` for each
    generated slot of its band index 0 equals the compiled entry (except index, id, world, tier, palette, variety).
  - Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-005 [US1] Write `CV/Core/ColorVaultsCompiler.swift`, part 1 (agent A), per contracts/curriculum.md
  and spec clarify Q2: `workBudget`, `maxRepairs`, `level(from:id:budget:)`, `shown` (`HueStep(wrapping:)`,
  `adding`, `isOnArc(from:width:)`), `twin` (`CurriculumIdeas.firstTwin` over the turnable settings in the solver's
  entry order, key `shown(…).dropFirst()`), `generate` (the draw order of spec clarify Q2; rejections `twin`, `dark`,
  `crowded`), `screen` (research D3: the first turnable setting other than the target, in the solver's entry order,
  whose level the initializer refuses with `startSolved`), the start through `CurriculumDraw.start` (sizes 12, half
  widths 6, moves n′ … n′, 64 tries, distance Σ `RingTurns.distance(from:to:count: 12)`, solves = refused with
  `startSolved`; `noCandidate`), `accept` through `CurriculumAcceptance.accept` (`largestBudget` 60; a thrown
  `VaultSolverError` → `invalidLevel`), the candidate step with rejection keys exactly `twin`, `dark`, `crowded`,
  `targetFails`, `invalidLevel`, `ambiguous`, `noCandidate`, `trivial`, `unsolvable`, `undecided`, `uncertified`,
  `outOfBand`, `overBudget`, `noContrast`, `unverified`, `turnsMismatch`, `untaught`, `duplicate`; bands through
  `CurriculumBandAssembly.assemble`, seeds from the shared filler; `finalEntries` with ids
  `CurriculumText.levelID(prefix: "cv", index:)`, world index / 10 + 1, tier = world, slot, attempt, palette and
  variety from `LevelVarietyPlanner.planCurriculum` (scope "r03-g16", bands 5, perBand 20; the contract's palettes and
  ranges); `compile` through `joinBands`; `compileSlot` through `CurriculumBandFiller.fillOne` and `placed`. `///`
  docs and a file header as R03-G15-03's. Check: `--name host-core`; `--name documented-api`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-006 [P] [US1] Write tests first in `CV/CoreTests/ColorVaultsCurriculumTests.swift`, catalog part
  (agent B), working from the loaded resource (bands also compiled once per process): 100 entries, 20 per band, band
  index / 20, ids `cv-001` … `cv-100`, world and tier (SC-R03G1603-001); every witness verifies with
  `ColorVaultsReplay.verify` and its `actions(for:in:)` applied to a `ColorVaultsPlay` (`apply(_:)`, ending with the
  commit action) give `solved` with moveCount = turns.count ≤ budget ≤ 60; palette and variety equal
  `planCurriculum` for the standard seed (FR-R03G1603-011). Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-007 [US1] Write `CV/Core/ColorVaultsCurriculum.swift`, part 1 (agent B): `VaultIdea`, `VaultRecipe`,
  `VaultBandShape`, `VaultCurriculumManifest` (constants `perBand` 20, `authoredPerBand` 2, `bandCount` 5,
  `maxNoteLength` 80, `maxIDLength` 64; `standard` with id `color-vaults`, seed 0x0000cbccb57a181b, the spec's band
  table with names "first-light", "nested-glass", "twin-gates", "clash-vaults", "grand-vault" and attempts 2,000,
  `standardAuthored`), the internal `keyID` "cv-key", `keyBudget` 60, `standardSeed`, `standardIdeas`,
  `standardShapes`, `digestLine`, `world(of:)`; `VaultCurriculumEntry` (with `slot`, `attempt`, `repairs`),
  `VaultCurriculumError` (reason code `r3-g16.curriculum`, `CurriculumFillFailure`, `CurriculumStoreFailure`),
  `ColorVaultsCurriculum` init, `schema` 1, `resourceName`. `///` docs. Check: `--name host-core`;
  `--name documented-api`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-008 (lead) Probe: `CV/CoreTests/ColorVaultsProbeTests.swift` runs the candidate step per standard
  shape until 20 acceptances or the shape's attempts and prints one `PROBE <band>` line (attempts, acceptances,
  rejections by reason, repair rounds, targets after repair, move range and median, twin tests, screens and solves
  with their seconds, largest work and certificate); then the full `compile` once with its seconds;
  `VC_WRITE_CURRICULUM` writes the fresh catalog to `CV/Core/Resources/ColorVaultsCurriculum.json`. No wall-clock
  assertion. Figures go to research §Tuning; a band that does not fill is narrowed (never widened) and recorded in the
  spec table. Check: `--name probe`. — Verified 2026-12-25: probe exit=0, five PROBE band lines; figures in research §Tuning

## Phase 3: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1603-009 [P] [US2] Write tests in `CV/CoreTests/ColorVaultsCurriculumTests.swift`, resource part (agent B):
  digest of `load()` equals a pinned constant; while the pin reads "RECORD" (until two host runs agree) a non-failing
  path prints `PROBE curriculum-digest <value>` and passes (not `VaultFixtures.checkPin`, which fails on "RECORD"); the
  model's authored digest lines (cv-001 begins `fe5eb271c82c0a18254a` and ends " 3 3", cv-082 ends
  " 14 10,7,3,5,7,2,11,11,6,6"); band indices 0 … 4 (one parameterized case each) the fresh `compileBand` encodes equal
  to the resource's entries; one fixed generated slot per band: `compileSlot` with the authored keys and the stored
  earlier slots' geometry keys and "cv-key" fingerprints as the seen set equals the stored entry field by field (except
  index, id, world, tier, palette, variety); `encoded()` → `decode` round trip byte-equal; compiling band index 0 twice
  gives equal bytes; band index 0 of a manifest with seed + 1 changes at least one of its 18 generated levels and keeps
  its 2 authored ones (SC-R03G1603-004). Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-010 [US2] Write `CV/Core/ColorVaultsCurriculum.swift`, part 2 (agent B): `digest` through
  `CurriculumText.catalogDigest` over id "color-vaults" and lines `<fingerprint> <moveCount> <target.line>`;
  `encoded()` and `decode` through `CurriculumDocument` (schema 1, keys of spec clarify Q4, seed as 16 lowercase hex
  digits); `load()` from `Bundle.module` through `CurriculumText.resourceData` and `decodeCatalog`; every decode
  refusal of the contract in its order (`resource`, `schema(n)`, `digest`), including an entry count other than 100,
  an index other than its position and a band other than index / 20. Check: `--name host-core`;
  `--name documented-api`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)

## Phase 4: User Story 3 — each vault unique, reachable, proven and fair (P1)

- [X] T-R03G1603-011 [P] [US3] Write tests in `CV/CoreTests/ColorVaultsCompilerTests.swift`, proof part (agent A):
  counterexample 1 (`cxStill`: solved with 6 solutions, cheapest shift 0 two turns away g1 +1, g1 +1, work 13,
  certificate 12, contrast g1 −1 `unmatched::1:`; as a recipe with hidden target 3, `twin` and `screen` give shift 0,
  `repair` returns nil and acceptance is `ambiguous`; the width-2 variant with hidden target 1 has 2 solutions and
  twin 0); counterexample 2 (`deep`: 1 solution [2, 11, 2] in 9 turns, work 25, certificate 23, contrast g1 +1
  `unmatched:2,3::`; at budget 8 the replay fails (`unverified`); with band index 2's moves 5 … 9 and slack 3
  accepted at budget 12; with band index 0's moves 2 … 5 `outOfBand`); counterexample 3 (`cxFlag`: solved,
  1 solution, target shift 2, 5 turns g1 −1, work 13, certificate 12, contrast g1 +1 `unmatched:3::`,
  `contradictsFlag`; acceptance `unverified`;
  the same level without the flag accepted); both key images of 10 catalog-like recipes keep the solution count and
  moves; hue rotation and chamber relabelling keep the key; authored 6 and its hue-rotated, hue-reflected,
  relabelled and all-three copies have one key, five fingerprints, 1 solution and 8 moves each (`geometryKey` and the
  "cv-key" `fingerprint` compared directly); `repair` adds exactly
  one target at the first allowed chamber from the offset (wrapping), its hue where lit and 12 where dark, never dark
  without `dark`, returns nil at `mostTargets`, for a competitor that is not a setting and when no chamber separates,
  and the competitor then fails. Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-012 [US3] Write `CV/Core/ColorVaultsCompiler.swift`, part 2 (agent A): `repair` (spec clarify Q2, the
  offset drawn once per candidate, cap `mostTargets`), the repair loop through `CurriculumRepair.repaired` with
  `maxRepairs` and the probe (target check: built → `targetFails`, other refusal → `invalidLevel`; then `screen` →
  `settled` or `ambiguous(goal:solutions:)`), the competitor through `CurriculumDraw.competitor`, `geometryKey` (spec
  clarify Q3, research D5: `CanonicalJSON.leastFingerprint` over the as-drawn and hue-reflected canonical trees, hues
  relative to the source, children sorted by fingerprint, a width-0 gate keyed start 0 in both images after the
  transform; the `String?` unwrapped with `?? CanonicalJSON.fingerprint(image 0)`), the seen check on geometry key and
  "cv-key" fingerprint at budget 60, `checkAuthored` (twin, level, repair with 0 rounds, acceptance with moves 1 … 24
  and the recipe's slack, idea, seen; refusals `recipe(index:reason:)`), `recipe(of:)`, `seenKeys(of:)`. Check:
  `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-013 [P] [US3] Write tests in `CV/CoreTests/ColorVaultsCurriculumTests.swift`, uniqueness part
  (agent B): every level's solver result is `solved` with solution count 1, a certificate that
  `ColorVaultsReplay.verifyCertificate` re-checks to 1 (one parameterized case per band), a contrast and moves in its
  band's range (authored: 1 … 24); `PuzzleValidator.certify` and `VaultSolverFixtures.brute` agree on all 100 levels:
  the brute force (the independent plain judgement `VaultFixtures.plainJudge` over at most 1,728 settings) finds exactly
  the stored target, which `physicalJudge` judges `.solved`; `certify` of a `PuzzleLevel` with uniqueness `.goal` and
  `FairnessBudget(maxLength: 24)` is `.valid` with one solved state and shortest = the solver's moves; `screen` and
  `twin` are nil and `shown` equals the field on every level; 100 distinct fingerprints and geometry keys; a
  hue-rotated, a hue-reflected, a relabelled and an all-three copy of authored 6: their `geometryKey` and "cv-key"
  `fingerprint` equalities checked directly, and each copy refused `.recipe(index:reason: "duplicate")` by
  `checkAuthored` with a seen set holding authored 6's keys (`seenKeys(of:)`) (SC-R03G1603-003). Check:
  `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)

## Phase 5: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1603-014 [P] [US4] Write tests in `CV/CoreTests/ColorVaultsCurriculumTests.swift`, teaching part
  (agent B): the first 2 entries of each band are the authored recipes in order with their ideas and the spec's notes
  verbatim; each authored entry's moves (3, 4, 5, 5, 9, 8, 11, 8, 12, 14), budgets (7, 8, 9, 9, 12, 11, 14, 11, 14,
  16), contrast (gate id, direction, judgement text of the spec table), work (13 ×4, 25 ×4, 37 ×2) and certificate
  size (12 ×4, 23 ×4, 34 ×2) equal the spec; for every level each idea it uses was introduced at or before its band
  (SC-R03G1603-005); within each band the generated moves never decrease and the medians of the 18 generated levels
  rise strictly from band 1 to band 5 (SC-R03G1603-006). Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-015 [P] [US4] Write `CV/Core/ColorVaultsCurriculum+Authored.swift` (agent B): the internal static
  `VaultCurriculumManifest.standardAuthored` with the 10 recipes of the spec table in order (parents with −1 first,
  source, filter starts and widths with 0/0 on chamber 0, pinned gates, hidden target with entry 0 = 0, chamber
  targets −1/hue/12, start, slack = budget − moves: 4, 4, 4, 4, 3, 3, 3, 3, 2, 2), ideas `hue`, `wrap`, `nest`,
  `pinned`, `pair`, `shade`, `clash`, `leak`, `trio`, `crowd`, and the spec's 10 notes verbatim (each at most 80
  characters); explicit types and plain initializer calls (no nested-closure literals). `///` docs. Check:
  `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-016 [P] [US4] Write tests in `CV/CoreTests/ColorVaultsCompilerTests.swift`, ideas part (agent A):
  one fixed level per idea gives exactly the ideas of spec §Ideas (`wrap` replayed from the level's start, `nest` only
  strictly inside a turnable gate's chamber, `clash` and `leak` read from the contrast's judgement, `crowd` at 6
  targets); a band-1 (index 0) candidate with a clashing contrast and a band-4 (index 3) candidate with 6 targets are
  refused `untaught`.
  Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-017 [US4] Write `CV/Core/ColorVaultsCompiler.swift`, part 3 (agent A): `ideas(_:witness:)` per spec
  §Ideas and the contract; the `untaught` gate through `CurriculumIdeas.isTaught` with the introduction bands 0 … 4.
  Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)

## Phase 6: User Story 5 — refusals and reports (P2)

- [X] T-R03G1603-018 [P] [US5] Write tests in `CV/CoreTests/ColorVaultsCurriculumTests.swift`, refusal part (agent B):
  at least 6 manifest refusals with reason code `r3-g16.curriculum` and the first bad value (id not a slug, 4 shapes, 9
  recipes, a shape with turnable above its least chamber count − 1, a recipe whose start solves (`r3-g16.startSolved`),
  a target of another length or with entry 0 ≠ 0 (`target`), a pinned gate whose start differs from its target
  (`pinned`: the start's pinned shift moved, the target unchanged and still solving, as Orchard's `pinBroken`; reachable
  because the "target" check is length, range and entry 0, not `isBoard`), start equal to target (`r3-g16.startSolved`:
  that start solves, so the level refuses it first and "start" is unreachable for a recipe whose target solves), idea
  nil (`idea`), a note of 81 characters (`note`)); the attempts-1 manifest throws `.exhausted(band:level:rejections:)`
  with counts and returns no partial catalog; a manifest whose authored recipe is the cx-still recipe compiles to
  `recipe(index:reason: "twin")` before any solve; decode refusals (schema 2, a changed digest, an unknown idea, a turn
  row naming a pinned gate, direction 2, 99 entries, an entry out of position, a band other than index / 20, the `deep`
  level stored at budget 8, a flagged level); seeds 0 and `UInt64.max` compile band index 0. Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-019 [US5] Write `CV/Core/ColorVaultsCurriculum.swift`, part 3 (agent B): the manifest initializer's
  checks in the contract's order through `CurriculumManifestCheck.validate` (`shapeProblem`, `recipeProblem`). Check:
  `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)
- [X] T-R03G1603-020 [P] [US5] Write tests in `CV/CoreTests/ColorVaultsCompilerTests.swift`, report part (agent A):
  the rejection counts of a small band sum to the generated entries' `attempt` values; every key is one of the 18
  named reasons; the cross-band duplicate: a hue-reflected copy of authored index 2 (band index 1's first),
  retagged `trio` with its own note,
  replaces authored index 8 (band index 4's first) in the small manifest; its `geometryKey` equals the source's and
  its "cv-key" fingerprint differs; `compile` throws `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])`
  from `joinBands` (mirroring InterferenceOrchardCompilerTests.swift lines 1040 … 1072). Check: `--name host-core`. — Verified 2026-12-25: host-core-r4 exit=0 (161 ColorVaults tests, digest pinned 933083ea…)

## Phase 7: Integration — install, probe, tuning, resource and pins

- [X] T-R03G1603-021 (lead) Install the drafts of agents A and B; scan them for e-mail- or UUID-shaped literals and
  absolute paths; `swift build` of `ColorVaultsCore`; fix compile errors in place (recorded in the task line). — Verified 2026-12-25: installed; swift build --build-tests exit 0; host-bootstrap exit=0
- [X] T-R03G1603-022 (lead) Run `--name probe` (T-R03G1603-008); record the figures in research §Tuning. — Verified 2026-12-25: probe exit=0; research §Tuning table
- [X] T-R03G1603-023 (lead) Tuning: where a band is exhausted, a test case exceeds 30 s or the medians do not rise,
  narrow the shape or change the attempt limit (never widen a range), update the spec table and §Tuning, rerun. — Verified 2026-12-25: every band fills in at most 68 of 2,000 attempts, medians rise, no case near 30 s; nothing narrowed (research §Tuning)
- [X] T-R03G1603-024 (lead) `--name host-bootstrap` (plan table; a non-sealing diagnostic run with the bootstrap
  resource that skips `ColorVaultsCurriculumTests`, the suite that reads it): every other ColorVaults test passes. — Verified 2026-12-25: host-bootstrap exit=0 (134 tests, curriculum suite skipped)
- [X] T-R03G1603-025 (lead) Generate the resource with `VC_WRITE_CURRICULUM` (`--name resource-write`); the second
  host run `--name host-core-r2` prints the same `PROBE curriculum-digest` value (two agreeing runs); pin the digest;
  `--name host-core-r3` passes with the pin; commit the resource, the `Package.swift` entry, the pin and the sources
  and tests of T-004 … T-024 together in one commit (A6), then push;
  record byte count (under 1 MB) and time in §Tuning. — Verified 2026-12-25: resource-write exit=0 (100 entries, 66,954 bytes, 1.38 s); host-core and host-core-r2 print the same digest 933083ea… (both exit 1 only on authoredSixCopies, fixed in the test: contract order untaught before duplicate); pinned; host-core-r3 caught a precedence slip; host-core-r4 exit=0
- [X] T-R03G1603-026 (lead) `--name api` (no baseline change), `--name documented-api`, `--name round03-curricula`
  (`timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter CurriculumTests`; every earlier
  curriculum digest unchanged), `--name type-check-scan` (plan table's `swift build … --scratch-path .build-typecheck`
  command; no new expression over 100 ms). — Verified 2026-12-25: api exit=0 (no baseline change); documented-api exit=0 (names); documented-decls exit=0 (check_public_api.py over ColorVaults: 218 public declarations, 0 undocumented; added because documented-api checks names, not ///); round03-curricula exit=0 (10 curriculum suites, every digest pin holds); type-check-scan exit=0, 0 expressions over 100 ms

## Phase 8: Platforms

- [X] T-R03G1603-027 Run `--name core-27` and `--name core-26` (`ColorVaultsCoreTests`; the loaded digest equals the
  pin on both runtimes) in parallel. — Verified 2026-12-25: core-27 and core-26 exit=0, ColorVaultsCoreTests 161 tests in 10 suites each (resource loads, digest pin holds)

## Phase 9: CI

- [X] T-R03G1603-028 (lead) `--name ci-mirror-c` (group c already names `ColorVaults`; it took 403 s at R03-G16-02,
  `.autonomy/migration/checks/R03-G16-02.ci-mirror-c.json`; the new ColorVaults tests are budgeted under 100 s, so a
  move is likely). If it exceeds about 450 s, ColorVaults moves from group c's filter to group d's in `ci.yml` with a
  dated comment naming the seconds, and `--name ci-mirror-d` and `--name ci-mirror-c-r2` are recorded (plan.md's
  "CI group c" procedure). — Verified 2026-12-25: ci-mirror-c exit=0 but 472.4 s (over 450 s; ColorVaultsCoreTests 7 s, the heaviest game Polar Waveglass's scene/look/interaction suites about 105 s), so Polar Waveglass, not Color Vaults, moved from group c to group d in ci.yml with a dated comment; ci-mirror-d exit=0 in 324.0 s; ci-mirror-c-r3 exit=0 in 297.5 s (the rerun of group c took -r3 by mistake for -r2; no -r2 exists)
- [X] T-R03G1603-029 (lead) After pushing the resource commit, read its `ci` run with `gh run list` (never watching a
  queued run); record the outcome and the group duration in research §Tuning; fix any failure before the close. — Verified 2026-12-25: ci run 51863462747 on f29d1526c (descendant of the resource commit) success in all 11 jobs; recorded in research §Tuning

## Phase 10: Reference regression and script tests

- [X] T-R03G1603-030 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-25: reference-1 and reference-2 exit=0
- [X] T-R03G1603-031 Run the script tests alone in three parts: `--name script-tests-a`, `-b`, `-c`. — Verified 2026-12-25: script-tests-a, -b, -c exit=0 (run alone)

## Phase 11: Documents

- [X] T-R03G1603-032 (lead) `docs/automatedtesting.md` (the Color Vaults curriculum entry and lessons), `README.md`
  R03-G16 row, research §Tuning complete; `--name docs`. — Verified 2026-12-25: docs/automatedtesting.md (Color Vaults curriculum entry, the idea-gate and precedence lessons, the group-d move), README R03-G16 row, research §Tuning complete; docs exit=0 (607 dossiers, 0 problems)
- [X] T-R03G1603-033 (lead) Reconcile the text with the installed code: contracts (every public declaration), data
  model, plan file table and research §Tuning match the sources; amendments recorded in this file. — Verified 2026-12-25: contract names all 74 public declarations of the compiler and curriculum files; plan file table names every installed file and the resource; research §Tuning filled; amendments A1… and I1 recorded here

## Phase 12: Close

- [X] T-R03G1603-034 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then the catalog
  check (`--name catalog`, last), `seal --gate R03-G16-03`, `record --gate R03-G16-03 --result pass`, README totals. — Verified 2026-12-25: converged in round 2; catalog exit 0 last; sealed (24 passing); recorded pass

## Analyze amendments (2026-12-25)

- A1 (HIGH): a recipe whose start equals its target is refused by `ColorVaultsLevel.init` first (`startSolved`,
  ColorVaultsLevel.swift about line 190), so T-018 expects `r3-g16.startSolved` for that case; the contract notes the
  "start" check is unreachable for a recipe whose target solves (as InterferenceOrchardCurriculumTests.swift:1127).
  Changed: contracts/curriculum.md (manifest checks), T-018.
- A2 (HIGH): the manifest "target" check is length = chambers, every entry 0 … 11 and entry 0 = 0, without `isBoard`
  (as InterferenceOrchardCurriculum.swift:322-343), so "pinned" stays reachable; T-018 keeps `pinned` (start's pinned
  shift moved, target unchanged) and adds a `target` case. Changed: contracts/curriculum.md, data-model.md
  (`VaultRecipe`), T-018.
- A3 (HIGH): the small test manifest has five key-disjoint shapes (chambers 2, 3, 4, 6, 7 with pinned 0 … 5, target
  counts and dark flags per band, cumulative ideas of the standard introduction), none sharing a (chambers, pinned)
  class with an authored recipe of another band; the cross-band duplicate is a hue-reflected copy of authored index 2
  placed at authored index 8, refused through `joinBands` as `.exhausted(band: 4, level: 80, rejections:
  ["duplicate": 1])` (as InterferenceOrchardCompilerTests.swift:18-24, 349-353, 1040-1072). Changed: tasks
  Fixtures, T-020.
- A4: the brute force is `VaultSolverFixtures.brute` with the independent plain judgement `VaultFixtures.plainJudge`,
  plus `physicalJudge` equal to `.solved` on the target. Changed: spec FR-R03G1603-006, SC-R03G1603-002; plan
  References; contract §Tests; tasks Fixtures, T-013.
- A5: the T-009 digest pin uses a non-failing path printing `PROBE curriculum-digest <value>` while "RECORD", not
  `VaultFixtures.checkPin` (which fails on "RECORD"). Changed: T-009, contract §Tests.
- A6: T-004 … T-025 land in one commit with the resource and the `Package.swift` entry (as 8e5e58387 for
  R03-G15-03); nothing is pushed in between. Changed: tasks Commits bullet, T-025; plan Resource bootstrap.
- A7: the authored-6 copies are checked by `geometryKey` and "cv-key" `fingerprint` equalities directly plus
  `checkAuthored` with a seen set holding authored 6's keys (`seenKeys(of:)`) refusing each copy "duplicate".
  Changed: spec SC-R03G1603-003; contract §Tests; T-011, T-013.
- A8: CI group c's local mirror was 403 s at R03-G16-02 (`.autonomy/migration/checks/R03-G16-02.ci-mirror-c.json`);
  the new ColorVaults tests are budgeted under 100 s and a group-d move is likely, with the procedure (dated `ci.yml`
  comment, `ci-mirror-d`, `ci-mirror-c-r2`). Changed: plan CI group c; research D11; tasks Lessons, T-028.
- A9: manifest check `idea` (nil → "idea") before `note`, as Orchard's `recipeProblem`. Changed: contract, data
  model, T-018.
- A10: `round03-curricula` = `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  CurriculumTests`. Changed: plan table, T-026.
- A11: `geometryKey` unwraps `CanonicalJSON.leastFingerprint`'s `String?` with `?? CanonicalJSON.fingerprint(image
  0)`. Changed: spec clarify Q3, research D5, contract, T-012.
- A12: a width-0 filter keys start 0 in both images after the transform. Changed: spec clarify Q3, research D5,
  contract, T-012.
- A13: certify agreement defined: `PuzzleLevel` with uniqueness `.goal`, `FairnessBudget(maxLength: 24)`, verdict
  `.valid`, one solved state, shortest = the solver's move count. Changed: spec FR-R03G1603-006, plan References,
  contract §Tests, T-013.
- A14: `isBoard` is the instance method `ColorVaultsPuzzle(level:).isBoard(_:)`. Changed: spec clarify Q4, contract
  decode refusals.
- A15: band indices are 0 … 4 in code, the stored `band` field and the idea introduction; prose bands 1 … 5. Changed:
  spec §Ideas, data-model.md (`VaultIdea`, entry), T-004, T-009, T-016, T-018.
- A16: the spec Input schema's band fields are the contract's `VaultBandShape` fields; 20 and 2 are the manifest
  constants `perBand` and `authoredPerBand`. Changed: spec §Input schema.
- A17: accepted, no change of design: `ColorVaultsCore` is outside the VisualCore API baseline (Orchard precedent);
  noted in the contract header.
- A18: `type-check-scan` = `swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path
  .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`. Changed: plan table, T-026.
- A19: spec clarify Q2 is the single source of the draw order; spec clarification 2, research D2, the plan sketch,
  the contract's `generate` rule and data-model reference it instead of restating it. Changed: spec, research D2,
  plan Architecture, contract.
- A20: T-024 is the non-sealing diagnostic run `host-bootstrap`, which skips the resource-reading
  `ColorVaultsCurriculumTests`. Changed: plan table, T-024.

Analyze round 2 (2026-12-25, after 655486a66): A1–A20 hold against the code; no CRITICAL or HIGH finding.
- M1: the single-commit range is T-004 … T-025 (T-004 is the test-first part of the compiler tests). Changed:
  Commits, T-025 notes, A6 line, stale-assumption line, plan "Resource bootstrap".
- M2: the contract fixes `joinBands`' key (`geometryKey` alone) and position (entry.band, entry.index), which
  T-020's expected error needs. Changed: contract.
- M3: `swift test --skip` verified on the installed toolchain. Changed: stale assumptions.
- M4: T-020 compares the rejection counts with the generated entries' `attempt` values. Changed: T-020.
- M5: spec Input schema names the manifest field `shapes`. Changed: spec.
- M6: T-011 names band indices 2 and 0. Changed: T-011.

### Implement round 1 (2026-12-25)

- I1: the first host runs refused the relabelled and all-three copies of authored 6 `untaught`, not `duplicate`:
  their eight turns sit on other gates, so their idea set does not teach band 2, and the idea gate precedes the
  duplicate check (contract order). The code follows the contract; SC-R03G1603-003 and
  `authoredSixCopiesShareTheKeyAndAreRefused` now state this, and the test asserts the held geometry key instead.

### Stale assumptions to verify before execution

- The 403 s group-c figure is from R03-G16-02; later gates (R03-G17 … R03-G19) may have added group-c tests: rerun
  `ci-mirror-c` before judging the move.
- Verified 2026-12-25 (analyze round 2): `swift test --skip <regex>` is available in the installed toolchain.
- `VaultSolverFixtures.brute(_:start:)` (ColorVaultsSolverTests.swift:302) still enumerates with the plain judgement
  and `VaultFixtures.plainJudge` (ColorVaultsTestFixtures.swift:306) and `checkPin` (line 54) are unchanged.
- `ColorVaultsLevel.init` still ends with the `startSolved` check; `CanonicalJSON.leastFingerprint` still returns
  `String?` (CanonicalJSON.swift:51); `isBoard` is still an instance method (ColorVaultsPuzzle.swift:68).
- The five small shapes fill within 300 attempts each (7 chambers with 1 turnable gate may meet twins or untaught
  contrast clashes); if one does not, change only the test manifest and keep the (chambers, pinned) classes
  disjoint.
- The hue-reflected copy of authored index 2 keeps 1 solution and 5 moves and passes `checkAuthored` in band index 4,
  and `joinBands` reports the cross-band key as `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])`
  through `CurriculumFillFailure`, as Orchard's test shows.
- `FairnessBudget(maxLength: 24)` certifies a 1,728-setting level within the 30 s case limit (the R03-G16-02 tests
  used maxLength 10).
- The single A6 commit: tick T-004 … T-024 without a separate commit (`tick_task` commits the whole tree), as
  8e5e58387 carried tasks.md.

## Dependencies

- T-001 → every agent brief. Agent A: T-004 → T-005; T-011 → T-012; T-016 → T-017; T-020. Agent B: T-006 → T-007;
  T-009 → T-010; T-013; T-014 → T-015; T-018 → T-019.
- T-005, T-007, T-010, T-012, T-015, T-017, T-019 → T-021 → T-022 → T-023 → T-024 → T-025 (with T-002, T-003) →
  T-026 … T-033 → T-034.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A and B draft at the same time (disjoint files; B against the compiler contract, A against B's types in the
  contract); the lead writes the probe test meanwhile.
- `core-27`/`core-26` in a parallel pair; the reference chunks and script tests alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-005, T-007 and T-015 pass `host-core`;
US3's proofs ride on the same compile; then the stored resource and pins (US2), teaching and refusals (US4, US5),
platforms, CI, reference, documents and the close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1603-001 | 004, 005, 006, 007, 023 |
| FR-R03G1603-002 | 004, 009, 010, 025 |
| FR-R03G1603-003 | 007, 008, 022, 023 |
| FR-R03G1603-004 | 004, 005, 011, 012 |
| FR-R03G1603-005 | 004, 005, 011, 013 |
| FR-R03G1603-006 | 011, 013 |
| FR-R03G1603-007 | 011, 012, 013, 020 |
| FR-R03G1603-008 | 014, 015, 016, 017 |
| FR-R03G1603-009 | 005, 018, 020 |
| FR-R03G1603-010 | 009, 010, 025 |
| FR-R03G1603-011 | 006, 007 |
| FR-R03G1603-012 | 018, 019, 026 |
| SC-R03G1603-001 | 006 |
| SC-R03G1603-002 | 013 |
| SC-R03G1603-003 | 011, 013 |
| SC-R03G1603-004 | 009, 025, 027 |
| SC-R03G1603-005 | 014 |
| SC-R03G1603-006 | 014, 023 |
| SC-R03G1603-007 | 011, 018, 020 |
| SC-R03G1603-008 | 026, 027, 028, 029, 030 |

## Phase 13: Convergence

- [X] T-R03G1603-035 Assert the rejection reason in `oneAttemptBandIsExhausted`
  (`ColorVaultsCurriculumTests.swift`): the single attempt's rejections equal `["noCandidate": 1]`, so a `twin` on
  that attempt no longer passes. Check: `--name host-core-r5 -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter ColorVaults` (exit 0). Per spec clarification 2 step 5, T-R03G1603-018 (partial) — Verified 2026-12-25: oneAttemptBandIsExhausted asserts rejections == ["noCandidate": 1]; host-core-r5 exit=0 (161 tests in 10 suites)
- [X] T-R03G1603-036 Record next to `everyAcceptanceVerdictFromARealLevel` (`ColorVaultsCompilerTests.swift`) and in
  contracts/curriculum.md that `turnsMismatch` cannot fire for a unique level (the witness length equals the drawn
  ring distance), and assert it on every catalog entry (witness move count equals its drawn distance n′). Check:
  `host-core-r5`. Per spec Edge cases (`turnsMismatch`) (missing) — Verified 2026-12-25: every generated catalog entry has moves = Σ ring distance start→goal (new check in the catalog loop); unreachability recorded beside everyAcceptanceVerdictFromARealLevel and in the contract; host-core-r5 exit=0
- [X] T-R03G1603-037 Correct the text that still says every authored-6 copy is refused `duplicate`
  (contracts/curriculum.md §Tests, the `ColorVaultsCurriculumTests.swift` header): after I1 the hue-rotated and
  hue-reflected copies are `duplicate`, the relabelled and all-three copies `untaught` with their key held; add a
  "Converge notes" paragraph to this file for T-013 (I1), T-026 (16 `*CurriculumTests` suites, not 10) and T-025
  (`VC_WRITE_CURRICULUM=1` set in the environment outside the recorded argv, proven by the `PROBE compile` line).
  Check: `--name docs-r2 -- python3 scripts/validate_docs.py`. Per I1, SC-R03G1603-003, T-R03G1603-033 (partial) — Verified 2026-12-25: contract §Tests and the curriculum test header state the I1 outcomes; converge notes for T-013, T-026, T-025 appended; docs-r2 exit=0
- [X] T-R03G1603-038 Record in research §Tuning which fields the probe prints (attempts, rejections, moves, repairs,
  work, largest certificate, seconds) and that targets after repair and per-stage counts and seconds of T-008 were
  not printed; none of them was needed for tuning (no tuning was made). Check: `docs-r2`. Per T-R03G1603-008 (partial) — Verified 2026-12-25: research §Tuning 'Probe fields' paragraph; docs-r2 exit=0

Converge notes (2026-12-25): T-R03G1603-013's text says each authored-6 copy is refused `duplicate`; after amendment
I1 the hue-rotated and hue-reflected copies are `duplicate` and the relabelled and all-three copies `untaught`, their
geometry key held. T-R03G1603-026's "10 curriculum suites" is 16 `*CurriculumTests` suites in its log (exit 0).
T-R03G1603-025's `resource-write` set `VC_WRITE_CURRICULUM=1` in the environment, outside the recorded argv; the
`PROBE compile … entries=100` line, printed only when it is set, proves the write ran.
