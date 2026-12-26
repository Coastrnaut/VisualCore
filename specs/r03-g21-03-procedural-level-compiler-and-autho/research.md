# Research: R03-G21-03 — Phase Garden level compiler and authored curriculum

Inputs: [spec.md](spec.md) (specify dcf2a8ac7, clarify 72f34d60e), the committed Phase Garden kernel and solver
(R03-G21-01, R03-G21-02), the shared curriculum helpers of VisualCoreSimulation and the lead's independent Python
model (prediction digest `517c0d2abad0d7067c8b2f14b241f425acffc12917f0183391d426bcefe4bc9b`, catalog digest
`4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9`; rerun at plan in 51.5 s, both digests
reproduced). Swift figures come from a scratch copy of `Packages/VisualCore` and the three games of
`Packages/ExperiencesRound03` that this gate touches (Phase Garden, Wavefront Weaver, Neon Mosaic Route), host,
debug build, `--no-parallel` unless stated. Every figure below is measured or taken from the model output; an
estimate says so and names its arithmetic. The implement measurements (2026-12-26) are in §Tuning, copied from the
run-check logs; D1, D6, D7, D8 and D10 carry an "At implement" note (reconciled at T-050).

## D1 — The lift L1 `IndexPermutations` (VisualCoreMath)

- **Decision:** a game-free `public enum IndexPermutations` in
  `Packages/VisualCore/Sources/VisualCoreMath/IndexPermutations.swift` with `all(count:) -> [[Int]]` (every order
  of 0 ..< count, ascending lexicographic, identity first; `count` 0 … 8, else []) and `next(after:) -> [Int]?`
  (the next order of a multiset, nil after the last). The geometry key calls `all(count: flowers)` (2 or 3 flowers:
  2 or 6 relabelings); Wavefront Weaver's and Neon Mosaic Route's test copies adopt `next(after:)` with identical
  behaviour (contract [lifts.md](contracts/lifts.md) §Adopters).
- **Rationale:** owner reuse ruling of 2026-12-03 (CLAUDE.md rule 13) and spec clarify Q2. The two private copies
  are the same algorithm (`WavefrontWeaverCompilerTests.swift:309-319` returns the next array; the Neon Mosaic Route
  copy at `NeonMosaicRouteCurriculumTests.swift:206-221` steps in place and returns a flag); a third copy in Phase
  Garden would break rule 13.
- **Alternatives:** an in-place `inout` variant (rejected: two call shapes for one step; the array form reads as a
  value and both adopters convert in one line); a generic `Comparable` version (rejected: every caller has `Int`
  indices; a generic adds API without a user); `all(count:)` without a cap (rejected: 9! = 362,880 arrays would be a
  silent memory spike; 8 is the largest loop length of the game rules, `PhaseGardenLevel.swift:162`).
- **Scratch result (2026-12-26):** `IndexPermutationsTests` 3 tests in 1 suite pass in 0.036 s: `all(count:)`
  equals an odometer brute force for n = 0 … 6 (1 + 1 + 2 + 6 + 24 + 120 + 720 = 874 orders) and `all(count: 8)`
  has 40,320 orders; `next(after:)` walks the 12 orders of [0, 0, 1, 2] and gives nil at the last; counts −1 and 9
  give []. `check_public_api.py --root <scratch>` before `--update`: "3 added, 0 removed" (the enum and the two
  functions); after `--update` "public declarations: 6525; undocumented: 0" (6,522 → 6,525; the baseline file
  6,523 → 6,526 lines). The adopters' suites pass in the same scratch copy: `WavefrontWeaverCompilerTests` 31 tests
  (0.8 s), `NeonMosaicRouteCurriculumTests` 25 tests (32.4 s).
- **At implement (lift commit 4b62b10b8):** installed as the scratch copy; `host-vc` 3 tests in 1 suite (0.063 s);
  `documented-api-vc` PASS; `type-check-scan-vc` no long-expression warning naming the files; `--update` exactly
  +3 / −0 (6,523 → 6,526 lines); `api-lift` "public declarations: 6525; undocumented: 0"; `host-vc-math` 515 tests in
  68 suites (512 in 67 before, + 3 in 1); `ww-unchanged` 31 tests (0.79 s) and `nmr-unchanged` 25 tests (32.3 s),
  the counts before the lift; `reference-1` 3/3, `reference-2` 4/4. The geometry key calls `all(count:)` for 2 or 3
  flowers (2 or 6 images; `keyImagesMapEveryPartOfTheGeometry`).
- **Third copy, not adopted (O1, decided by the lead at plan):** `TileArrangementsTests.swift:19` in VisualCoreMathTests
  holds the same in-place step as the brute-force oracle of `TileArrangements`. Clarify named two adopters; keeping this
  one keeps that oracle independent of the code under test in the same target.

## D2 — Level-free fast judgement (planning finding)

- **Finding:** `PhaseGardenLevel.init` refuses a start that is already synced (`startSolved`,
  `PhaseGardenLevel.swift:68`), so no level exists at the hidden loop, and the counter judges up to 4,096 loops per
  draft (10,397,987 counter runs for band 5 in the model). Building a level per loop would also re-validate and
  fingerprint it.
- **Decision:** an internal `GardenSketch` (periods, phases, stamina, links, loop, hold) and
  `PhaseGardenCompiler.run(_:values:horizon:)` giving the judgement and the idea facts (a lone bloom, a cascade
  bloom). It must equal `PhaseGardenRun.physicalJudge` (`PhaseGardenRun.swift:163`) for any level with the same
  fields and horizon.
- **Scratch result:** over every loop of the free slots of the 100 model levels (54,074 loops), 0 differences from
  `physicalJudge`; 6.15 µs per run against 12.26 µs for `physicalJudge` (Swift debug, host). The Python model's
  `fast.judge` takes 2.66 µs per run over the same 54,074 loops, so Swift debug is about 2.3 × the model per run.
- **Alternatives:** judging on a level with a far horizon (rejected: a synced start is refused at any horizon);
  calling `physicalJudge` on a "closed" level as R03-G20-03 did (rejected: there is no closed start in this game;
  every loop value is a legal gust).

## D3 — The walk level (planning finding)

- **Decision:** the walk runs `PuzzleWalk.walk` over `PhaseGardenRun.moves` and `applied` (`PhaseGardenRun.swift:172`,
  `:188`) on a *walk level*: the settled garden with the hidden loop as its start, id "pg-walk", budget 40, horizon
  T_min + hold − 1. Its start is not synced (the hold cannot finish inside the horizon), so the level exists; moves
  and applied read only the loop, the locked slots and the flower count, never the horizon, so the walk equals the
  model's walk on its unvalidated probe level.
- **Alternatives:** a private walk (rejected: FR-R03G2103-012 names `PuzzleWalk`); a level at another start then
  edited back (rejected: one more draw-free step that the model does not take).
- **Edge:** T_min ≥ loop ≥ 3 and hold ≥ 0, so the walk horizon T_min + hold − 1 ≥ 2 is within 1 … 120.

## D4 — Draw order, counter, repair (FR-R03G2103-004)

- **Decision:** the Swift draft draws exactly as the model (`compiler.py` `draft`, `settle`, `candidate`): periods
  (one `int(periods)` per flower), the link count, per link a pair index over the unused ordered pairs ascending and
  a nudge 1 … 3, the hold, the draft loop (one value 0 … n per slot), the sync tick among the feasible ones, the phase
  combination among the feasible ones (per-flower phase options whose lone blooms end exactly at the sync tick with
  at most the band's stamina, combined in odometer order and kept when the fast judge syncs them within the cap),
  the pre-locked slots; "blocked" when no sync tick is feasible or the draft's sync tick is below the loop.
  `SeededRandom.int` consumes one draw even for a range of one value, so every range is drawn.
- **Counter (`earliest`):** an odometer over the free slots (first slot most significant), base the draft loop,
  horizon starting at the draft's sync tick + hold and shrinking to best + hold; "blocked" when some loop syncs
  below the loop length. The hidden loop is one draw among the ties; the horizon becomes T_min + hold; the stamina
  is retightened to the hidden loop's lone counts; the ties are re-filtered with the tight stamina.
- **Repair:** `CurriculumRepair.repaired` with `probe` (settled at one tie, else ambiguous with the ties in
  odometer order) and `repair` (lock the free slot where `CurriculumDraw.competitor` differs that leaves the fewest
  ties, the lowest slot on a tie), while locks < the band's most and at least 2 free slots remain; at most 8 rounds.
  The helper's order of refusals (rounds spent, competitor nil, repair nil, each "ambiguous") is kept.
- **Acceptance (`finish`):** start equal to the hidden loop → `invalidLevel`; a refused level → `invalidLevel`;
  the Hamming pre-check outside the band's moves → `outOfBand`; then the R03-G21-02 solve and
  `CurriculumAcceptance.accept` (order trivial/unsolvable/undecided, uncertified, ambiguous, targetFails,
  outOfBand, overBudget, noContrast, unverified); ideas before the band → `untaught`; a key or fingerprint in the
  seen set → `duplicate`. This is the model's `compiler.py` `finish` (:264-302) exactly; the stages after the
  "pg-key" level (pre-check, solve and acceptance, ideas, duplicate) form the internal `finish`, which `candidate`
  calls and the tests reach directly (analyze A5). The order decides the stored `rejections` (resource bytes and the
  printed comparison with the model's counts), not only the digest; the model has no `uncertified` check, and the
  Swift solver certifies every `solved` answer, so the extra shared check is a guard (T-031).
- **Alternatives:** a shuffled draw order (rejected: the model digest is the cross-check); a solver-driven
  repair (rejected: the counter's tie list is exact and cheaper).

## D5 — Geometry key (FR-R03G2103-007)

- **Decision:** `geometryKey` = `CanonicalJSON.leastFingerprint` over the `IndexPermutations.all(count: n)`
  images; image k is {flowers: [[period, phase, stamina]] of old flower relabeling[k], links: [[from, to, nudge]]
  mapped and sorted, locked: [[slot, mapped gust]] ascending, loop, hold, horizon}. Free-slot gusts, budget and id
  are not keyed. The duplicate check also uses the fingerprint of the level rebuilt with id "pg-key", budget 40.
- **Model check:** relabelings 102 and 210 of authored `pg-061` give new fingerprints, the same key and one
  solution each; band 4 refuses them `duplicate`, band 3 `untaught` (out.txt, §counterexamples).
- **Alternatives:** loop rotation as a symmetry (rejected at specify, Q3: the gust of tick t is slot t mod loop from
  tick 0).

## D6 — Proof and oracle sizes (Swift, scratch, host, serial)

The 100 model levels were rebuilt in Swift from the model output (fingerprints equal 100 of 100; catalog digest
`4bc24892…` reproduced from the Swift fingerprints, model moves and targets) and run through the committed solver,
replay and fixtures (`ScratchMeasureTests`, 3 tests, 5.6 s). Proof = solve + `verifyCertificate` + `verify`;
oracle = `plainCount` + `plainReach` + `certify`:

| Range | Work sum | Explored max | Proof s | Oracle s |
|---|---|---|---|---|
| band 1, slots 0…19 | 272 | 19 | 0.005 | 0.005 |
| band 2, slots 0…19 | 812 | 64 | 0.015 | 0.017 |
| band 3, slots 0…19 | 4,512 | 376 | 0.078 | 0.110 |
| band 4, slots 0…19 | 11,788 | 1,909 | 0.298 | 0.616 |
| band 5, slots 0…4 | 6,061 | 3,367 | 0.175 | 0.491 |
| band 5, slots 5…9 | 8,493 | 3,367 | 0.233 | 0.476 |
| band 5, slots 10…14 | 10,865 | 3,367 | 0.359 | 0.546 |
| band 5, slots 15…19 | 14,517 | 4,096 | 0.436 | 0.739 |

- **Decision:** the clarify sizing stands: bands 1 … 4 one case each, band 5 in four ranges of 5 (8 cases). Every
  case is at most 0.74 s serial, far below the 10 s cap; under the parallel runner's factor of about 3 (R03-G20-03
  reconcile R9) at most about 2.2 s. The spec's arithmetic (7.6 … 25 s for band 5 at 190 … 625 µs per node)
  was a bound; the measured band-5 total is 1.20 s proof + 2.25 s oracle.
- **Alternatives:** one case per band (would also fit by measurement; rejected because clarify fixed four ranges
  and the cost of 3 more cases is under 0.1 s).
- **At implement:** the stored catalog equals the model's (digest 4bc24892…), and the explored maxima printed by
  `PhaseGardenOracleTests` equal the table (19, 64, 376, 1,909; 3,367 ×3, 4,096). Parallel seconds in `host-core-r3`
  (no serial run of these suites was needed): proof 0.022, 0.080, 0.412, 1.509, then 0.956, 1.178, 1.727, 1.986;
  oracle 0.019, 0.062, 0.437, 2.413, then 1.916, 1.896, 2.169, 2.766 (band 5: 5.85 s + 8.75 s); in `ci-mirror-c` at
  most 2.60 s proof and 2.84 s oracle per case. Every case far below 30 s; the eight ranges stand.

## D7 — Recompile sizes and the per-slot split (FR-R03G2103-009, -010)

The compile cost is the counter. Model counter runs per authored search and per generated slot (scratch
`tools/slots.py` over the model; total 13,063,985 runs, of which band 5 10,397,987) times the measured Swift rate of
6.15 µs per run give the Swift estimates (estimate; measured at implement, §Tuning):

| Band | Authored runs (k) | Generated runs | Estimate, Swift debug serial |
|---|---|---|---|
| 1 | 637 (34), 81 (4) | 1,101 | < 0.1 s |
| 2 | 6,283 (26), 256 (0) | 9,318 | 0.1 s |
| 3 | 7,517 (11), 34,576 (41) | 75,588 | 0.7 s |
| 4 | 162,786 (72), 1,507,786 (634) | 860,069 | 15.6 s (authored 634 alone 9.3 s) |
| 5 | 309,112 (166), 1,487,948 (921) | 8,600,927 | 64.8 s (slot 19 alone 2,121,705 runs, 13.0 s) |

- **Analyze correction (A8, tasks O4):** the authored runs above are the model's search over k = 0 … k
  (`catalog.py` `find_authored`); `checkAuthored` runs one candidate at the stored k, which costs at most 4,096
  counter runs (measured at analyze on the model: 27, 27, 256, 256, 1,024, 1,024 and 4,096 for each of the last
  four recipes; about 0.03 s at 6.15 µs). The Swift compile is about 9.57 million runs (9,547,003 generated plus
  18,998 authored), about 60 s serial plus the solves, not 85 s.
- **Decision:** host tests recompile every slot byte for byte, but never a whole band 4 or 5 in one case. A
  `RecompileRange` table (contract [curriculum.md](contracts/curriculum.md) §Tests) of 14 cases, each estimated at
  most 10 s serial: bands 1 … 3 whole (`compileBand`, 3 cases); band 4 as {authored 0 and slots 2…19} about 5.3 s
  and {authored 1} about 0.03 s; band 5 as {authored 0, slots 2…7} about 7.3 s, {authored 1} about 0.03 s,
  {slots 8…9} 8.8 s, {slots 10…14} 6.1 s, {slots 15…16} 5.1 s, {slot 17} 7.6 s, {slot 18} 5.0 s, and slot 19 in
  two attempt ranges (attempts 0…645 rejected throughout, attempts 646…1292 ending at the stored attempt; about
  6.5 s each). The two cheap authored cases are kept (no merge; analyze A8): each keeps its own `PROBE recompile`
  line and the table may only be split. A slot is a generation slot (the filler position 2 … 19, stored as the
  entry's `slot`, analyze A1); it is recompiled through `compileSlot` with the seen set of its band's stored
  authored entries and stored generated entries of lower `slot`; an attempt range runs `candidate` directly with the
  seeds `derive(derive(S, 20·band + slot), k)`.
- **Measure first:** at implement, after `resource-write` (the cases compare with the stored entries), the lead runs
  the recompile suite once, serially (`recompile-measure` with `--no-parallel`, analyze A4; as R03-G20-03's
  `oracle-serial`), and reads every `PROBE recompile … seconds` line before the table is fixed; any case over 10 s
  serial is split further by slot or attempt range (spec §Lessons: "the plan measures one band before it fixes any
  split").
- **Alternatives:** whole-band recompiles (rejected: band 5 about 65 s serial in one case); recompiling only a
  sample (rejected: FR-R03G2103-010 requires a byte-for-byte recompile); a release-mode build for tests (rejected:
  CI and every host check run `swift test` debug).
- **At implement (T-037):** the Swift compile ran 9.57 million counter runs as estimated (8,609,119 in band 5) but
  took 74.35 s, not 60 s (about 7.8 µs per run with the solves). `recompile-measure` (`--no-parallel`, 14 cases, 74.7 s)
  put {band 5, authored 0, slots 2…7} at 9.69 s and {slots 8…9} at 10.94 s; the first was split into {authored 0,
  slots 2…4} and {slots 5…7}, the second into {8} and {9}. The fixed table (`PhaseGardenRecompileTests.ranges`) has
  16 cases; `recompile-measure-r2` (74.5 s) is in §Tuning, every case byte-equal and at most 9.60 s serial. Slot 19's
  stored attempt is 1,292 (model 1,292), so its parts are 0…645 and 646…1292 as planned.

## D8 — The probe

- **CI mode:** 100 attempts per band from `derive(0x2103 ^ (band + 1), k)` (band 1-based, unlike R03-G20-03's
  0-based `0x2003 ^ b`; the model's `probe.py:18`), no seen set, counts only, one `PROBE band` line per band.
  Estimate: the model's 1,000-attempt probe took 0.1, 0.5, 1.3, 5.7, 4.6 s per band; a tenth at 2.3 × is at most
  1.3 s per band.
- **Full mode (`VC_PROBE_FULL=1`):** 1,000 attempts per band, bands 4 and 5 in two attempt ranges of 500 (estimate
  6.6 s and 5.3 s per range at 2.3 ×), counts summed in the evidence note; the model's accepted counts are 248, 437,
  123, 43, 5. The probe may narrow band ranges (never widen) by a spec amendment.
- **Write mode (`VC_WRITE_CURRICULUM=1`):** `writeCurriculum` compiles the whole catalog once (estimate about 60 s
  serial: about 9.57 million runs at 6.15 µs plus the solves; analyze A8), writes the resource, prints the digest and
  the comparison with the model digest. It is a tool run (alone, foreground, `--timeout 540`), returns at once without
  the variable and is never part of a host or CI pass (open point O3; normative in spec §Nonfunctional guardrails,
  checklist F6).
- **At implement:** CI mode 3.4 s for the five bands (`probe`; 0.03 … 0.39 s for band indices 0 … 2, 1.80 s and
  1.50 s for 3 and 4 against the 1.3 s estimate); full mode 16.9 s for 7 cases (`probe-full`; longest 8.82 s, band
  index 3 attempts 0…499, against the 6.6 s estimate); write mode 144.7 s (compile 74.35 s, then the counter re-count
  of every attempt that the `PROBE compile` lines print). The counter runs of the probe are re-counted in the test
  from the same seeds (no counter in production code) and equal the model's in every band.

## D9 — RECORD helper and pin set

- **Decision:** as R03-G20-03 (spec clarify, Q9 there): the catalog digest pin starts as "RECORD" and is checked
  through a non-failing RECORD helper in `PhaseGardenCurriculumTests` (prints the value, compares only when the pin is
  not "RECORD", never records an Issue; as `TimeLockLabyrinthCurriculumTests.swift:322-331`), not through the existing
  `checkPin(_:_:_:)` (`PhaseGardenTestFixtures.swift:38`), which records an Issue while a pin reads "RECORD" and would
  fail both RECORD runs; two RECORD runs on one tree must exit 0 and print the same digest before the lead writes it
  in; `PhaseGardenCurriculumPinSetTests` fails while any pin of this gate reads "RECORD" and runs last.

## D10 — CI

- Group c's filter (`ci.yml:316`) already names `PhaseGarden`; no edit expected. Latest group c mirror:
  350.2 s (`R03-G20-03.ci-mirror-c`, 2026-12-26, 8 games; Phase Garden then 114 tests in 8 suites, 7.8 s).
- Added CPU, serial, estimate: recompile about 60 s (D7, analyze A8), proofs and oracles 4.6 s (D6), probe CI mode about
  3 s (D8), compiler, curriculum and tamper tests under 10 s: about 80 s. Under the parallel runner the group's wall
  time grows by an estimated 25 … 100 s, so the mirror is expected at 375 … 450 s against the 432 s warning and the
  459 s move threshold.
- **At implement:** `ci-mirror-c` 397.6 s (+47.4 s; filter read from `ci.yml:316` at run time), Phase Garden 165 tests
  in 14 suites, its suites passed after at most 25.4 s (`PhaseGardenRecompileTests`), longest case 16.9 s (band 5,
  slot 17). Below 432 s: no note, no move, `ci.yml` unchanged.
- **Fallback** (spec rule, "whichever gate's mirror first passes 459 s moves its own game"): `PhaseGarden` moves to
  group e (`ci.yml:332-333`, filter 'PendulumTimeglass', latest 143.3 s, `R03-G19-04.ci-mirror-e`) with a dated
  comment in its own commit after the curriculum commit; `ci-mirror-e` and `ci-mirror-c-r2` recorded; if
  `ci-mirror-e` reaches 459 s, a new group f with `PhaseGarden` alone (`ci-mirror-f`; analyze A11, as R03-G20-03
  analyze A8). Never a test shortened.

## D11 — Ideas, authored recipes, variety

- **Ideas:** as spec §Ideas; thresholds trio 3 flowers, hold ≥ 2, endurance stamina ≥ 2, octave loop ≥ 8, swarm
  ≥ 3 links; stamina and cascade from the target run's facts (D2). Model idea use over the 100 levels: gust 98,
  lock 96, trio 80, stamina 65, pollen 60, cascade 52, hold 28, octave 20, swarm 5, endurance 3.
- **Authored:** each recipe stores its search index k (34, 4, 26, 0, 11, 41, 72, 634, 166, 921 for i = 0 … 9);
  `checkAuthored` runs `candidate` at `derive(derive(S, 1000 + i), k)` with the band's seen set and requires the
  recipe's idea among the level's ideas. The model's search also required the position-0 level to *lack* the band's
  second idea (`catalog.py:16-20`, :27); the Swift check keeps that rule, normative in spec FR-R03G2103-008 and
  §Authored levels (open point O2, closed at checklist F1).
- **Variety:** `LevelVarietyPlanner.planCurriculum` with scope "r03-g21", palettes dawn, meadow, lilac, amber,
  nightbloom and ranges petalGlow 0.8 … 1.2, ghostTrail 0.85 … 1.15, swayPace 0.9 … 1.1 (names only feed the later
  scene feature; fixed at `resource-write` by spec FR-R03G2103-011, open point O4 closed at checklist F9).

## Contract compile (scratch)

`swift build --package-path Packages/ExperiencesRound03 --build-tests` in the scratch copy (contract stubs with
`preconditionFailure` bodies, the lift, both adopters, the `{}` bootstrap resource and the resource line): exit 0,
13.2 s, 0 warnings. `swift build --package-path Packages/VisualCore --target VisualCoreMathTests`: exit 0, 8.6 s.
The type-check scan (`-warn-long-expression-type-checking=100`) of both: exit 0, no warning in the new or adopted
files. Phase Garden public declarations: 142 → 212 (+70, `check_public_api.py --packages
Packages/ExperiencesRound03/PhaseGarden`), undocumented 0.

## Tuning

Recorded at implement (2026-12-26) from the run-check logs; host figures from the parallel Swift Testing runner unless
stated, seconds printed and never asserted. Band numbers are band indices 0 … 4 (spec bands 1 … 5).

**Grounding (`probe-full`, exit 0, "4 tests in 1 suite" 16.9 s, 7 cases).** 1,000 attempts per band, equal to the
model's grounding row (out.txt :10-14) in every count, counter runs included:

| Band | Accepted | Rejections | Moves | Rounds | Runs | Seconds |
|---|---|---|---|---|---|---|
| 0 | 248 | ambiguous 465, blocked 287 | 1×158, 2×90 | 0×11, 1×237 | 20,083 | 0.30 |
| 1 | 437 | ambiguous 246, blocked 125, invalidLevel 23, outOfBand 169 | 2×406, 3×31 | 0×18, 1×135, 2×284 | 232,997 | 1.81 |
| 2 | 123 | ambiguous 299, blocked 394, invalidLevel 6, outOfBand 178 | 3×117, 4×6 | 0×4, 1×39, 2×80 | 649,551 | 4.15 |
| 3 | 43 (22 + 21) | ambiguous 354, blocked 479, invalidLevel 2, outOfBand 122 | 4×40, 5×3 | 0×5, 1×15, 2×23 | 2,253,025 | 8.82 + 8.56 |
| 4 | 5 (2 + 3) | ambiguous 279, blocked 686, outOfBand 30 | 5×5 | 0×2, 1×3 | 1,573,138 | 7.51 + 6.70 |

Band indices 3 and 4 are the sums of two ranges of 500. Every band accepts; no reason outside the named list and no
guard reason. No tuning was needed (T-035): no band exhausts (worst slot: band index 4, slot 19, attempt 1,292 of
10,000) and no case nears 10 s serial; `probe-full-r2` was not run.

**Write path (`resource-write`, exit 0, "1 test in 1 suite" 144.7 s; `PROBE compile seconds 74.35 entries 100`).**
Swift compile seconds, attempts and rejections per band, equal to the model's (out.txt :16-20) but for the counter
runs, which the model counts with its authored search (`catalog.py` `find_authored`) and Swift with one candidate per
authored recipe (analyze A8):

| Band | Seconds | Attempts | Rejections | Runs (model) |
|---|---|---|---|---|
| 0 | 0.02 | 58 | ambiguous 20, blocked 19, duplicate 1 | 1,155 (1,819) |
| 1 | 0.06 | 42 | ambiguous 13, blocked 6, outOfBand 5 | 9,830 (15,857) |
| 2 | 0.43 | 116 | ambiguous 32, blocked 45, outOfBand 21 | 77,636 (117,681) |
| 3 | 5.90 | 363 | ambiguous 128, blocked 163, outOfBand 54 | 868,261 (2,530,641) |
| 4 | 67.93 | 5,341 | ambiguous 1,569, blocked 3,580, outOfBand 174 | 8,609,119 (10,397,987) |

`PROBE curriculum-digest 4bc248922103c802465cf96b2d4f0096fdbbe570bed1589a09e9cfbb78033bf9`, `curriculum-model-digest
equal`; pg-001, pg-003 and pg-100 lines equal to the model's; rejection totals ambiguous 1,762, blocked 3,813,
outOfBand 254, duplicate 1, equal; 66,233 bytes (estimate under 100 KB). The whole compile took 74.35 s against the
estimate of about 60 s; the rest of the 144.7 s is the test's counter re-count for the printed runs. No absolute path
is printed.

**Recompile (`recompile-measure-r2`, `--no-parallel`, exit 0, "2 tests in 1 suite" 74.5 s).** The 16 cases of the
fixed table, every one byte-equal; attempts are candidate calls (one per authored check); runs printed "-" (the lead's
decision: no doubled counter run):

| Case | Attempts | Serial s | Parallel s (`host-core-r3`) |
|---|---|---|---|
| band 0 whole | 60 | 0.016 | 0.048 |
| band 1 whole | 44 | 0.062 | 0.212 |
| band 2 whole | 118 | 0.425 | 1.443 |
| band 3 a0-s2…19 | 364 | 5.918 | 12.652 |
| band 3 a1 | 1 | 0.047 | 0.189 |
| band 4 a0-s2…4 | 162 | 2.173 | 6.930 |
| band 4 s5…7 | 588 | 7.428 | 14.318 |
| band 4 a1 | 1 | 0.072 | 0.243 |
| band 4 s8 | 537 | 6.262 | 12.830 |
| band 4 s9 | 379 | 4.774 | 10.585 |
| band 4 s10…14 | 639 | 7.839 | 14.412 |
| band 4 s15…16 | 509 | 6.555 | 13.004 |
| band 4 s17 | 769 | 9.598 | 16.211 |
| band 4 s18 | 466 | 6.441 | 12.544 |
| band 4 s19-k1of2 (0…645) | 646 | 8.563 | 14.624 |
| band 4 s19-k2of2 (646…1292) | 647 | 8.236 | 14.392 |

The first `recompile-measure` (14 cases, 74.7 s) gave {band 4, a0-s2…7} 9.69 s (750 attempts) and {s8…9} 10.94 s
(916 attempts), the cases split above; the other twelve as in the table within 0.33 s. Slot 19's rejections:
ambiguous 200, blocked 425, outOfBand 21 in part 1 and ambiguous 189, blocked 433, outOfBand 24 in part 2.

**CI probe (`probe`, exit 0, "4 tests in 1 suite" 3.4 s).** 100 attempts per band: accepted 32, 49, 8, 5, 0;
seconds 0.03, 0.19, 0.39, 1.80, 1.50; every promised field printed; the unfillable band refused `exhausted`;
`writeCurriculum` returned at once.

**Pin.** `host-core` and `host-core-r2` (RECORD, pin set skipped) exit 1 on the same three
`counterEqualsAPlainEnumeration` cases (band index 3 k 10, band index 4 k 19 and 23): a draft whose every loop syncs
inside a horizon shorter than the loop has no carrier level (the level refuses `startSolved`), so the test's plain
enumeration had nothing to run; the compiler said `blocked`, and the test now asserts `blocked` with no draw (a
test-side fix, no source change). `host-core-a2` and `host-core-a3`: exit 0, "164 tests in 13 suites" (25.9 s and
27.6 s), the same digest 4bc24892…, longest parallel case 21.7 s; pinned in `pinnedDigest`; `pin` "19 tests in 1
suite", `pin-set` "1 test in 1 suite".

**Host target (`host-core-r3`).** "Test run with 165 tests in 14 suites passed after 27.101 seconds": the 114 tests in
8 suites of R03-G21-01/02 plus 51 new tests in 6 suites (`PhaseGardenCompilerTests` 24, `PhaseGardenCurriculumTests`
19, `PhaseGardenProbeTests` 4, `PhaseGardenRecompileTests` 2, `PhaseGardenOracleTests` 1,
`PhaseGardenCurriculumPinSetTests` 1); every R03-G21-01/02 pin unchanged. Medians of the generated moves 1, 2, 3, 4,
5 and idea use (gust 98 … endurance 3) equal to the model; the other seed's band 0 slot 2 accepted at attempt 8
(standard 5; model 8 against 5). Longest case 16.2 s (recompile s17).

**Checks.** `documented-decls` 212 declarations, undocumented 0; `documented-api` PASS; `type-check-scan` no
long-expression warning naming a Phase Garden or adopter file; `round03-curricula` exit 0 (every earlier curriculum
suite and `PhaseGardenCurriculumTests`); `api-baseline` 6525.

**Simulators (`core-27`, `core-26`, in parallel).** "Test run with 165 tests in 14 suites passed" on iOS 27.2
(53.8 s) and 26.5 (54.3 s), the pinned digest loaded; run-checks 178.2 s each. Simulator results, not device evidence.

**CI mirror (`ci-mirror-c`).** 397.6 s, exit 0, alone, with the group c filter of `ci.yml:316` (8 games); base
350.197 s. Phase Garden "165 tests in 14 suites passed after 25.370 seconds"; its suites passed after at most 25.4 s
(`PhaseGardenRecompileTests`; `PhaseGardenCompilerTests` 18.5 s). No group move. The hosted `ci` run (T-047) is
recorded here when it completes.
