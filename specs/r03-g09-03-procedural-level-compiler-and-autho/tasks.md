# Tasks: R03-G09-03 — Polar Waveglass: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [contracts/curriculum-draw.md](contracts/curriculum-draw.md),
[quickstart.md](quickstart.md), [checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `PW/CoreTests/PolarWaveglassProbeTests.swift`, the generated resource, the
    Phase Prism forwarding in `R3/PhasePrism/Core/PhasePrismCompiler.swift`, tuning of
    `PolarCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline,
    `Packages/VisualCore/README.md`, `docs/apps/phase-prism/package-manifest.json`, `README.md`,
    `docs/automatedtesting.md`, the spec documents, every run, pin, tick and commit.
  - Agent A drafts `Sim/CurriculumDraw.swift` and `SimTests/CurriculumDrawTests.swift`.
  - Agent B drafts `PW/Core/PolarWaveglassCompiler.swift` and `PW/CoreTests/PolarWaveglassCompilerTests.swift`.
  - Agent C drafts `PW/Core/PolarWaveglassCurriculum.swift` (types, standard manifest, checks, encoding, digest,
    decode, load) and `PW/CoreTests/PolarWaveglassCurriculumTests.swift`, against the compiler contract.
  - Agent D drafts `PW/Core/PolarWaveglassCurriculum+Authored.swift` (`standardAuthored`, 10 recipes).
  - Agent E (the optional competitor-pick adoption in Gradient Locksmith and Bessel Fountain, research D7) is not
    started unless `/speckit-analyze` admits it; analyze then appends its tasks (`host-adopt`, `ci-mirror-a`,
    `manifest-r03-g06.gradient-locksmith`, `manifest-r03-g07.bessel-fountain`).
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed (a fixed 64-bit constant chosen in T-R03G0903-015 and never changed
  after the pin); a test-only manifest of 5 small shapes (one lens, 2 dials, 1 … 3 shards, attempts 200) for
  `compile` = concatenation, the cross-band duplicate and refusals; one of attempts 1 for exhaustion; the three spec
  counterexamples as fixed levels (base 100) with their numbers from the spec. Every random draw comes from
  `SeededRandom` with a seed derived by `SeedDerivation` from a fixed test constant. No placeholder levels. Pins follow
  the "RECORD" rule (pin after the writing run and two agreeing host runs).
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `R3` is `Packages/ExperiencesRound03`; `PW` is
  `Packages/ExperiencesRound03/PolarWaveglass`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI); one band per test case; band 5
  compiled once per suite; no soak, endurance or long replay run; generation always bounded (64 crystal draws,
  64 start tries, 16 repair rounds, the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; it has no
  device assertion, and any later device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G08-03 (applied up front, not left to converge)

- **One band-5 compile per suite.** `compileBand` is `compileDetailed(…).entries`; the per-band byte-equality test
  compares the shared static of each band with the resource and never compiles a band a second time (R03-G08-03
  T-023: 31 s to 13.5 s). `compile` = concatenation is proven on the small test manifest, not on the standard one.
- **Text equals code before close.** Converge appended three text corrections last time (solver-error mapping,
  generator redraw rules, unrecorded public additions). T-R03G0903-036 reconciles contract, research and spec with
  the installed code before `docs` and before converge.
- **Public additions recorded.** Every public declaration of the drafts is listed in contracts/curriculum.md (the
  contract already names `PolarRecipe.start`, `bandCount`, `maxNoteLength`, `maxIDLength`); anything new is added in
  T-R03G0903-036.
- **Resource bootstrap.** The resource holds `{}` in the working tree only until the first compile; the
  `Package.swift` entry is committed together with the generated file (R03-G08-03 T-008/T-015).
- **CI.** The new test files are scanned with `-warn-long-expression-type-checking` (loops, not nested literals); no
  `catch let … as` on a typed-throws call; no e-mail-shaped or UUID-shaped literal in any fixture; the API baseline
  is updated before any push that carries the new public declarations; pushes are batched so a `ci` run completes.

## Phase 1: Setup

- [X] T-R03G0903-001 (lead) Baseline: VisualCore sources, `docs/api`, `PW/Core` and `R3/PhasePrism/Core` are unchanged
  since 5cab74a38; record `--name baseline` (`git diff --exit-code --stat 5cab74a38 -- …`, plan table). Re-read
  research §0 and C1 … C4. — Verified 2026-12-11: baseline exit 0 (.autonomy/migration/checks/R03-G09-03.baseline.json)
- [X] T-R03G0903-002 (lead) Resource bootstrap: `PW/Core/Resources/PolarWaveglassCurriculum.json` holds `{}` in the
  working tree only, so the package resolves before the first compile; never committed with `{}`. It is replaced by
  T-R03G0903-028 and committed only then. Evidence: `host-core-r2` (T-R03G0903-028). — Verified 2026-12-11: {} bootstrap in the working tree only, replaced by the generated resource (T-028); host-core-r2 exit 0
- [X] T-R03G0903-003 (lead) `R3/Package.swift`: `PolarWaveglassCore` gains `resources:
  [.copy("Resources/PolarWaveglassCurriculum.json")]` (no product, target or test target added). Committed and ticked
  together with T-R03G0903-028. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-11: Package.swift resource line; load() from Bundle.module passes in host-core and host-core-r2 (core-27/26 at T-030)

## Phase 2: Foundational — the shared start draw and competitor pick (US5, blocks the compiler)

- [X] T-R03G0903-004 [P] [US5] Write tests first in `SimTests/CurriculumDrawTests.swift` (agent A), per
  contracts/curriculum-draw.md §Tests:
  - **Refusals.** Mismatched lengths, a size 0, a half width −1, a target index equal to its size, tries 0: each
    returns nil and leaves a copied `SeededRandom` state equal to the original.
  - **Pinned draw.** One fixed seed gives a pinned start vector and a pinned generator state afterwards ("RECORD"
    until two runs agree); the same inputs twice agree.
  - **Skip order.** Closure counters: `solves` never called for a draw equal to the target, `distance` never for a
    solving draw; a draw at distance outside `moves` is skipped; nil after `tries` with counters equal to `tries`.
  - **Cyclic wrap.** Target index 0 with shift −1 gives size − 1; half width 0 keeps the index and still draws.
  - **Equivalence.** A hand-written loop of Phase Prism's pre-lift form over plain vectors agrees with `start` on
    1,000 seeded cases (sizes 2 … 24, half widths 0 … 6, seeds derived from one constant): results and states.
  - **Competitor.** First other solution; nil for all-goal and for empty; order kept; a shorter vector returned.
  - E2E: the Phase Prism recompile (T-R03G0903-007). Check: `--name host-draw`. — Verified 2026-12-11: host-draw exit 0, 9 tests in suite CurriculumDraw (.autonomy/migration/checks/R03-G09-03.host-draw.json)
- [X] T-R03G0903-005 [US5] Write `Sim/CurriculumDraw.swift` (agent A) exactly per contracts/curriculum-draw.md and
  research D1: input checks before any draw, `((t + shift) % size + size) % size`, skip order equal → solves →
  distance; `///` docs with range, cost and determinism; the `start` declaration breaks after
  `moves: ClosedRange<Int>,` (the baseline records its first line); no other declaration changes. Check:
  `--name host-draw`. — Verified 2026-12-11: host-draw exit 0 (CurriculumDraw.swift installed from agent A, retested by the lead)
- [X] T-R03G0903-006 (lead) API baseline: `python3 scripts/check_public_api.py --update`, then `--name api`; exactly the
  three lines of contracts/curriculum-draw.md §API baseline are new, nothing else moves. The VisualCore README table
  row and paragraph in `Packages/VisualCore/README.md`; `--name documented-api-sim`. Pushed only with this baseline. — Verified 2026-12-11: api exit 0 with exactly three new baseline lines; documented-api-sim exit 0; VisualCore README row and paragraph
- [X] T-R03G0903-007 [US5] (lead) Phase Prism adoption in `R3/PhasePrism/Core/PhasePrismCompiler.swift`: `drawStart`
  and `competitor` keep their signatures and forward to `CurriculumDraw.start` (64 tries, `phaseOffset` 2 per
  chamber, `count / 2` per harmonic, closures over `PhasePrismCrystal.setting`, `judge`, `dialSteps`) and
  `CurriculumDraw.competitor`; the private loops are deleted, not kept beside. Unit: `PhasePrismCompilerTests` unchanged
  (including its `competitor` call). E2E: the stored curriculum recompiles byte for byte per band and the digest pin of
  contracts/curriculum-draw.md holds; the Phase Prism `PROBE` lines equal the previous run's. Check:
  `--name phase-prism-unchanged` (SC-R03G0903-008, US5 scenario 3). — Verified 2026-12-11: phase-prism-unchanged exit 0, 210 tests in 17 suites (byte equality per band and digest pin hold; core PROBE lines identical to X-R03-G08's host run)
- [X] T-R03G0903-008 (lead) In the same commit as T-R03G0903-007:
  `python3 scripts/check_package_manifest.py --experience r03-g08.phase-prism --write` rewrites
  `docs/apps/phase-prism/package-manifest.json`; the diff moves only the compiler's hash, never the curriculum digest.
  Check: `--name manifest-phase-prism`. — Verified 2026-12-11: manifest --write moved only PhasePrismCompiler.swift's hash; manifest-phase-prism exit 0

## Phase 3: User Story 1 — a complete, ordered catalog of 100 disks (P1) 🎯 MVP

- [X] T-R03G0903-009 [P] [US1] Write tests first in `PW/CoreTests/PolarWaveglassCompilerTests.swift` (agent B):
  - **Construction.** For at least 6 fixed recipes (bands 1 … 5, a petal dial, an amplitude dial, two twist dials,
    shards above and below), `level(from:id:budget:)` gives the recipe's base, lenses with start values, gates and
    shards exactly and ignores the target.
  - **Generation.** For each of the 5 standard shapes, 20 seeded `generate` draws give recipes inside the shape: lens
    and dial counts, at most `twistDials` twist dials, band 1 never a petal dial and no shard, list sizes and
    `maxAmplitude`, lists containing the target, pairwise distinct target petals, base = 16 · Σ largest allowed
    amplitude + 8 … 32 ≤ 255, gates exactly the target's 1 … 12 strict crests in spoke order with windows holding the
    crest radii, distinct shard sectors clear of the target's sweeps, the target a board that `judge` solves, a start
    that is not the target, does not solve and has `dialSteps` in the shape's moves; `slack` = shape slack, `idea` and
    `note` nil; the same seed gives the same recipe and generator state; a shape outside the level ranges returns nil
    before any draw.
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `trivial`, `outOfBand` (a band-4 start one turn from
    the target), `overBudget`, and an accepted one whose witness target equals the hidden target and replays with
    `PolarWaveglassReplay.verify` at budget moves + slack; a thrown `PolarSolverError` maps to `invalidLevel`.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `pw-001` …; a level rebuilt with id and budget moveCount + slack.
  - Fixture: fixed recipes and the small manifest; seeds from one constant. Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-010 [US1] Write `PW/Core/PolarWaveglassCompiler.swift`, part 1 (agent B), per contracts/curriculum.md
  and research D2, D4, D10: `workBudget`, `level(from:id:budget:)`, `generate` (64 crystal draws in the D2 order, the
  twin and crest rules, then `CurriculumDraw.start` with half widths 6 and ⌊size / 2⌋, 64 tries; nil →
  `noCandidate`), `accept` through `CurriculumAcceptance.verdict` with every check (`largestBudget` 60), the candidate
  step with rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`,
  `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`,
  `untaught`; bands through `CurriculumBandAssembly.assemble`, seeds from the shared filler (global level index, then
  attempt); `finalEntries` with ids `CurriculumText.levelID(prefix: "pw", index:)`, world index / 10 + 1, tier =
  world, palette and variety from `LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)`;
  `compileBand` depends only on the manifest and band. `///` docs on every public declaration. Check:
  `--name host-core`; `--name documented-api-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-011 [P] [US1] Write tests first in `PW/CoreTests/PolarWaveglassCurriculumTests.swift`, catalog part
  (agent C), compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - 100 entries, 20 per band in band order, ids `pw-001` … `pw-100`, world index / 10 + 1, tier = world
    (SC-R03G0903-001).
  - Every witness verifies with `PolarWaveglassReplay.verify`, and its actions played through `PolarWaveglassPlay`
    followed by a commit give `solved` with moveCount = moves.count ≤ budget = moveCount + slack ≤ 60 (US1 sc. 2).
  - Every entry's palette and variety equal `planCurriculum` for the standard seed (FR-R03G0903-011).
  - Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-012 [US1] Write `PW/Core/PolarWaveglassCurriculum.swift`, part 1 (agent C): `PolarIdea`,
  `PolarRecipe` (with `start`), `PolarBandShape`, `PolarCurriculumManifest` (constants `perBand` 20,
  `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id `polar-waveglass`,
  the fixed seed, the data-model shape table with attempts 2,000, `standardAuthored`), `PolarCurriculumEntry`,
  `PolarCurriculumError` (reason code `r3-g09.curriculum`, `CurriculumFillFailure`), `PolarCurriculum` init. `///`
  docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-013 (lead) Probe: `PW/CoreTests/PolarWaveglassProbeTests.swift` runs the compiler's candidate step
  (generate, repair, accept, idea check; no duplicate check) per standard shape until 30 acceptances or the shape's
  attempts, and prints one `PROBE <band>` line: attempts, acceptances, rejections by reason, median and largest work,
  largest certificate, largest space, move range and median, most shards. It expects at least one acceptance per
  band; no wall-clock assertion. Figures go to research §Tuning beside the model's (research D8); a band that does
  not fill is narrowed by the fallback order of clarification 2 and recorded in the spec table. Check: `--name probe`. — Verified 2026-12-11: probe exit 0, every band accepts 30 (.autonomy/migration/checks/R03-G09-03.probe.json)

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G0903-014 [P] [US2] Write tests in `PW/CoreTests/PolarWaveglassCurriculumTests.swift`, resource part
  (agent C):
  - **Digest.** `PolarCurriculum.load().digest` equals a pinned constant ("RECORD" until two host runs agree,
    printing `PROBE curriculum-digest <value>`); the digest line is `<fingerprint> <moveCount> <target.line>`.
  - **Byte equality (5 test cases).** Each band's shared static encodes equal to the resource's entries; when
    `VC_WRITE_CURRICULUM` is set the test writes the fresh full catalog instead of comparing (the only `compile`
    call on the standard manifest).
  - **Round trip.** `decode(encoded())` equals the catalog; `load()` equals `decode` of the resource bytes; the stored
    rejection totals equal the sum of the fresh per-band counts; the file ends with LF and has sorted keys.
  - **Seeds.** A changed seed changes a generated band-1 level and none of band 1's authored ones (band 1 only);
    seeds 0 and `UInt64.max` are accepted by the manifest.
  - Check: `--name host-core`, `--name host-core-r2` (SC-R03G0903-004, US2 sc. 1 and 2). — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-015 [US2] Write `PW/Core/PolarWaveglassCurriculum.swift`, part 2 (agent C): `digest` through
  `CurriculumText.catalogDigest`; `encoded()` through `CurriculumDocument` with `CanonicalJSON.encoder` and a final
  LF; stored entry fields per the data model and research D6 (moves as `[controlID, direction]` rows, contrast
  `{move, reason}`, idea and note only when present); `decode` with `CurriculumDocument.decoded(_:schema:)`, every
  level through `PolarWaveglassLevel.decode`, rows through `PolarVariable(controlID:)`, the judgement text parsed,
  world, tier and moveCount checked, then the digest; `load()` through
  `CurriculumText.resourceData(bundle: .module, name:)`. The standard seed constant is written here. Check:
  `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 5: User Story 3 — each disk unique, proven and fair (P1)

- [X] T-R03G0903-016 [P] [US3] Write tests in `PW/CoreTests/PolarWaveglassCompilerTests.swift`, proof part (agent B):
  - **Counterexample 1 (swap).** `twinRule` returns "swap"; built anyway, the level has 2 solutions with identical
    radii and no separator (`ambiguous`), with twists fixed and with both twists free (2,304 settings).
  - **Counterexample 2 (window ladder).** Solution counts 1, 3, 5, 7 at w = 2, 3, 12, 16; `repaired` from w = 16
    narrows gate 0 in 4 rounds to 146 … 159 and leaves 1 solution.
  - **Counterexample 3 (mirror).** Twist 21 also solves; no window separates it; `repaired` adds the sector-0 shard
    164 … 169 and leaves 1 solution.
  - **Rules.** The crest rule (0 crests, a plateau, more than 12) redraws; distinct target petals always; `repair`
    returns nil for a competitor equal to the target, identical radii and sweeps, shards at `maxShards`, a shard
    already present; 16 rounds without uniqueness → `ambiguous`; no certificate → `uncertified`.
  - **Geometry key.** Equal under lens reorder, shard reorder, the reflection and an admitted rotation, and for two
    levels differing only in id and budget; different for a moved gate window, a moved shard and a rotation not
    admitted (the petal-dial admission case and the fixed-petal case are both pinned).
  - **Brute force.** On accepted levels of at most 4,096 settings, an in-test enumeration over
    `PolarWaveglassRim.setting(_:values:)` with `physicalJudge` (and `judge`) agrees with the solver's count.
  - Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-017 [US3] Write `PW/Core/PolarWaveglassCompiler.swift`, part 2 (agent B), per research D3 and D5:
  `twinRule`, `repair` and `repaired` (at most 16 rounds; `CurriculumDraw.competitor` through the internal
  `competitor(_:goal:solutions:)`; lowest differing gate narrowed, else the first sector's excess shard within
  `maxShards`; authored recipes never repaired), `domainVector`, `geometryKey` (at most 48 images; lenses sorted by
  canonical encoding, gates by spoke, shards by (sector, lo, hi); smallest `CanonicalJSON.fingerprint`). No second
  copy of the competitor pick. Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-018 [P] [US3] Write tests in `PW/CoreTests/PolarWaveglassCurriculumTests.swift`, uniqueness part
  (agent C), on the loaded catalog:
  - All 100 certificates re-check to 1 with `PolarWaveglassReplay.verifyCertificate`; every solve is `solved` with a
    contrast and moves in its band's range (generated) or 1 … 60 (authored) (SC-R03G0903-002, US3 sc. 1).
  - On levels of at most 4,096 settings, the brute force and `PuzzleValidator.certify` agree with count 1.
  - 0 duplicate fingerprints and 0 duplicate geometry keys among the 100 (US3 sc. 2).
  - A reordered, a mirrored and an admitted-rotation twin of one catalog level each have the catalog level's geometry
    key and are refused `duplicate` by the candidate step's seen check (SC-R03G0903-003).
  - Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G0903-019 [P] [US4] Write `PW/Core/PolarWaveglassCurriculum+Authored.swift` (agent D): the internal static
  `PolarCurriculumManifest.standardAuthored`, 10 recipes in band order with ideas `twistDial`, `amplitudeDial`,
  `petalDial`, `shard`, `twoModes`, `fixedLens`, `twinTwists`, `threeModes`, `fourModes`, `practice` (research D9),
  each using only its band's ideas or earlier ones, a start that is not the target, a slack 0 … 10, an English note of
  1 … 80 characters with no e-mail- or identifier-shaped text, and no level copied from another game. Each is first
  checked on the lead's Python model (`.autonomy/private/lead-scripts/g0903/pw_model.py`): one solving setting, a
  contrast, moves 1 … 60. The Swift compile is the evidence: `checkAuthored` accepts all 10. Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-020 [P] [US4] Write tests in `PW/CoreTests/PolarWaveglassCurriculumTests.swift`, teaching part
  (agent C):
  - The first 2 entries of each band are the authored recipes in written order with their idea and note
    (SC-R03G0903-005, US4 sc. 1).
  - No entry's `ideas` holds an idea introduced in a later band; `practice` is never returned by `ideas` (US4 sc. 2).
  - Generated move counts non-decreasing within each band; the medians of the 18 generated levels strictly rising
    from band 1 to band 5 (SC-R03G0903-006).
  - Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-021 [US4] Write `PW/Core/PolarWaveglassCompiler.swift`, part 3 (agent B): `ideas(_:)` per the
  contract's idea-use rules, `introduction(of:)`, `isTaught(_:band:)` (`untaught`), and `checkAuthored` (moves
  1 … 60, the recipe's own slack, no repair, the idea check against its band, the seen check; a failure throws
  `.recipe(index:reason:)` with the rejection key). Unit test in the compiler file (agent B): `ideas` for one level
  per idea, band 1's shape never produces `petalDial` or `shard`. Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 7: User Story 5 — refusals, reports and shared steps (P2)

- [X] T-R03G0903-022 [P] [US5] Write tests in `PW/CoreTests/PolarWaveglassCurriculumTests.swift`, refusal part
  (agent C); every refusal carries `r3-g09.curriculum` (SC-R03G0903-007):
  - **Manifest (at least 6, in check order).** An id that is not a slug; 4 shapes (US5 sc. 1); 9 recipes; a shape
    field out of range (attempts 10,001; moves 0 … 3; slack 11); a recipe the level refuses (reason
    `r3-g09.window`); a target that does not solve ("target"); a start equal to the target ("start"); a missing idea;
    a note of 81 characters. Each names the first bad value.
  - **Exhaustion.** The test manifest with attempts 1 throws `.exhausted(band:level:rejections:)` naming the band and
    its counts; no partial catalog is returned (US5 sc. 2).
  - **Decode.** Schema 2 → `schema(2)`; a tampered digest → `digest`; a noncanonical level, a bad move row, a bad
    reason text, a wrong world, tier or moveCount → `resource`.
  - Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-023 [US5] Write `PW/Core/PolarWaveglassCurriculum.swift`, part 3 (agent C): the manifest initializer's
  checks in the contract's order through `CurriculumText.isSlug`, `CurriculumManifestCheck.validate` and
  `CurriculumText.isWithin`, the recipe checks with id "pw-key" and budget 60. Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead
- [X] T-R03G0903-024 [P] [US5] Write tests in `PW/CoreTests/PolarWaveglassCompilerTests.swift`, report part
  (agent B): a failing authored recipe throws `.recipe(index:reason:)` with its rejection key; a geometry key repeated
  across bands of the small test manifest throws `.exhausted` with `["duplicate": 1]`. Check: `--name host-core`. — Verified 2026-12-11: host-core and host-core-r2 exit 0, 159 tests in 10 suites (.autonomy/migration/checks/R03-G09-03.host-core.json, .host-core-r2.json); draft installed and retested by the lead

## Phase 8: Integration — install, full compile, tuning, resource and pins

- [X] T-R03G0903-025 (lead) Install the drafts of agents B, C and D (A was installed in Phase 2); scan them for
  e-mail- or UUID-shaped literals and absolute paths; `swift test --package-path R3 --filter
  PolarWaveglassCompilerTests` until green. Check: `--name documented-api-core`. — Verified 2026-12-11: drafts B, C, D installed; scans found no e-mail-, UUID-shaped literal or absolute path; PolarWaveglassCompilerTests 27/27; documented-api-core exit 0
- [X] T-R03G0903-026 (lead) Run the probe on the installed code (`--name probe`); record its lines in research
  §Tuning (T-R03G0903-013). — Verified 2026-12-11: probe lines recorded in research Tuning
- [X] T-R03G0903-027 (lead) Run the full compile; where a band is exhausted, a test class exceeds 30 s or the medians do
  not rise, tune only the standard manifest's attempt limits (never above 10,000) or authored recipes, or narrow a
  band by the fallback order of clarification 2 (never the checks, never wider), recording each change in research
  §Tuning and the spec table. Evidence: the rejection totals per band and `PROBE curriculum-compile-seconds`. — Verified 2026-12-11: full compile 13 rejections, medians 1,3,5,6,7 after the seed choice PWGLASS2 (research Tuning); no shape or attempt change
- [X] T-R03G0903-028 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest
  (two runs agree), record the file's byte count in research §Tuning (under 1 MB), then `--name host-core` and
  `--name host-core-r2` (all pass, byte equality holds). Commit the resource with T-R03G0903-002/003. — Verified 2026-12-11: writing run and two host runs agree on digest c34251b0…; resource 100,051 bytes; host-core, host-core-r2 exit 0
- [X] T-R03G0903-029 (lead) Type-check scan of the four new test files with `-warn-long-expression-type-checking=100`;
  any expression over the limit rewritten as a loop; result recorded in research §Tuning. — Verified 2026-12-11: -warn-long-expression-type-checking=100 build reports no expression over the limit (research Tuning)

## Phase 9: Platforms

- [X] T-R03G0903-030 Run `--name core-27` and `--name core-26` (`PolarWaveglassCoreTests` on iOS 27.2 and 26.5; the
  loaded digest equals the pin; result names `r03g0903-core-27`/`-26`) and `--name sim-27` and `--name sim-26`
  (`VisualCoreSimulationTests`, including `CurriculumDrawTests`) (SC-R03G0903-004, 008). iOS 27 and 26 run in
  parallel; each run under 540 s. — Verified 2026-12-11: core-27 and core-26 exit 0 (159 tests, digest c34251b0 loaded); sim-27 and sim-26 exit 0 (634 tests in 69 suites incl. CurriculumDraw)

## Phase 10: CI

- [X] T-R03G0903-031 (lead) Run the CI host commands locally: `--name ci-mirror-b` (half b already names
  `PolarWaveglass` and `PhasePrism`; no workflow change) and `--name baseline-host` (`swift test --package-path
  Packages/VisualCore`). — Verified 2026-12-11: ci-mirror-b timed out at 590 s and was split by whole classes: ci-mirror-b-a and ci-mirror-b-b exit 0; baseline-host exit 0
- [X] T-R03G0903-032 (lead) After pushing a commit that holds the resource, read its `ci` run with `gh run list` (never
  watching a queued run; keep working meanwhile); record the outcome, or its state if unfinished, in research §Tuning
  (SC-R03G0903-008); a failure is fixed before the gate is recorded. — Verified 2026-12-11: ci run 48804307505 of d7e9e6eff, 8 of 9 jobs success incl. round03-host-tests b; app-build got no runner (cancelled, no step), re-run queued; recorded in research Tuning

## Phase 11: Reference regression

- [X] T-R03G0903-033 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-11: reference-1 and reference-2 exit 0

## Phase 12: Documents

- [X] T-R03G0903-034 (lead) `docs/automatedtesting.md` (the shared `CurriculumDraw`, the Polar Waveglass probe, the
  curriculum resource and its `VC_WRITE_CURRICULUM` rewrite) and the README R03-G09 row (R03-G09-03 pass, the lift
  and Phase Prism's unchanged catalog), the `Packages/ExperiencesRound03` row ("rule kernel, solver and stored
  curriculum in `PolarWaveglassCore`") and the README date. — Verified 2026-12-11: docs/automatedtesting.md R03-G09-03 section and date; README R03-G09 row (R03-G09-03 text and compiler spec link) and ExperiencesRound03 row
- [X] T-R03G0903-035 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py` (no
  run-check or tick meanwhile). — Verified 2026-12-11: script-tests exit 0, run alone (.autonomy/migration/checks/R03-G09-03.script-tests.json)
- [X] T-R03G0903-036 (lead) Reconcile the text with the installed code: contracts/curriculum.md (every public
  declaration added by the drafts, the solver-error mapping, the internal statics), research D2/D3 (every redraw and
  rejection path as built), the spec's band table and clarifications (any narrowing), data-model.md (stored fields);
  then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-11: contract internal statics, research D2/D3 as built, spec measured note; docs exit 0 (.autonomy/migration/checks/R03-G09-03.docs.json)

## Phase 13: Close

- [X] T-R03G0903-037 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the catalog check
  last (`--name catalog`), seal and record. — Verified 2026-12-11: converge round 1 appended T-038, implement round 2 ticked it, converge round 2 clean; catalog exit 0 last before seal

## Dependencies

- T-001 → every agent brief (agents draft against the committed sources of research §0).
- T-004 → T-005 → T-006 and T-007 → T-008; T-005 → T-010 and T-017 (the compiler calls `CurriculumDraw`).
- Agent B: T-009 → T-010; T-016 → T-017; T-021; T-024 (one file pair, drafted in one pass, test parts first).
- Agent C: T-011 → T-012; T-014 → T-015; T-018; T-020; T-022 → T-023 (one file pair, test parts first).
- T-012 (types) is the contract agent B and D compile against; T-019 is read by T-012's `standard`.
- T-010, T-012, T-015, T-017, T-019, T-021, T-023 → T-025 → T-026 → T-027 → T-028 (with T-002, T-003) → T-029 …
  T-036 → T-037. T-013 (probe source) needs T-010 and T-017 and runs in T-026.
- T-035 runs alone; T-037's catalog check is the last command before seal.

## Parallel execution

- Agents A, B, C and D draft T-004/005, T-009/010/016/017/021/024, T-011/012/014/015/018/020/022/023 and T-019 at the
  same time in scratchpad copies (disjoint files); the lead runs T-001 … T-003 meanwhile, installs A first
  (T-006 … T-008), writes the probe (T-013), then installs B, C and D together (T-025).
- `core-27` and `core-26` run in parallel; `sim-27` and `sim-26` likewise; the reference chunks and the script tests
  run alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-010, T-012 and T-019 pass `host-core` on a
first compile; US3's proofs ride on the same compile; then the stored resource and pins (US2), the teaching and
refusal checks (US4, US5), platforms, CI, reference, documents and the close. Phase priority: the three P1 stories
first in spec order, then the two P2 stories; the shared lift of US5 is foundational because the compiler calls it.

## Requirement map (analyze 2026-12-11)

| Requirement | Tasks |
|---|---|
| FR-R03G0903-001 | 009, 010, 011, 012, 027 |
| FR-R03G0903-002 | 014, 015, 028 |
| FR-R03G0903-003 | 012, 013, 026, 027 |
| FR-R03G0903-004, 005 | 009, 010 |
| FR-R03G0903-006 | 016, 017 |
| FR-R03G0903-007 | 017, 018 |
| FR-R03G0903-008 | 019, 020, 021 |
| FR-R03G0903-009 | 022, 023, 027 |
| FR-R03G0903-010 | 014, 015, 028 |
| FR-R03G0903-011 | 011 |
| FR-R03G0903-012 | 004, 005, 006, 007, 008, 022, 023 |
| SC-R03G0903-001 … 008 | 011; 016; 018; 014, 028, 030; 020; 027; 022; 030–033 |

## Phase 14: Convergence

- [X] T-R03G0903-038 Record in research D9 and contracts/curriculum.md that authored recipes are checked against moves
  1 … 60, their own slack and their band's ideas, never against the band shape (the band-2 `petalDial` recipe has no
  shard and the band-2 `shard` recipe has windows 92 … 114; some authored shards are teaching filler 2 clear of the
  target's sweep) per FR-R03G0903-003, FR-R03G0903-008 and plan: text equals code (partial) — Verified 2026-12-11: research D9 as built and contract line match checkAuthored (moves 1...60, own slack, ideas, seen set, no shape check); docs-r2 exit 0
