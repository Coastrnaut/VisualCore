# Research: R03-G22-03 — Moire Observatory level compiler and authored curriculum

Plan-time research (2026-12-26). Every model figure comes from the lead's independent Python model
(`.autonomy/private/lead-scripts/g2203`, drafted in the plan scratch and copied there by the lead; `VC_REPO=<checkout>
python3 -I -B run_all.py`, output to a scratch file, about 13 s; prediction digest `4953f192…`, catalog digest
`ab7c5836…`; full values in the model's `out.txt`). The model is the R03-G22-01/02 rules and solver models
(`rules.py`, `search.py`, `solver.py`, `levels.py`, `pins.py`, `replay.py`, copied unchanged from
`lead-scripts/g2202`) and R03-G21-03's `rng.py` (`lead-scripts/g2103`), plus `compiler.py`, `catalog.py`, `oracle.py`
and `cx.py` written for this feature. It never imports repository code. Swift figures in D0 … D13 are the plan's
estimates; the measured ones are in §Measurements at implement. The only Swift measurements at plan are two
stand-alone `swiftc -Onone` timings in a scratch directory (D6), not repository builds.

## D0 — Self-checks of the model

- `golden SeededRandom/SeedDerivation: True` (seed 42: first `next()` 0x15780b2e0c2ec716, `derive(42, index: 0)`
  0xc2a6eebdf3976ad0; the same golden values as R03-G21-03's model). The port was re-read against
  `SeededRandom.int(_:)` (`SeededRandom.swift:61`: span, rejection limit `UInt64.max − UInt64.max % span`,
  `lowerBound + v % span`) and `SeedDerivation.derive(_:index:)` (`SeedDerivation.swift:31`).
- The R03-G22-01/02 pins: the model's `pins.py` reads the 24 pinned values from the committed test files (ten
  fingerprints, two readout hashes, nine judgement digests, the 91-action play chain, explored 768 and 768) and
  reproduces all 24 ("pins equal 24 of 24"). The replay digest `12dd59bc…b7490b0` equals
  `MoireObservatoryReplayTests.pinnedReplayDigest` (`MoireObservatoryReplayTests.swift:189`); the witness replay
  digest is `e6b6ed95…74b65170`, as in R03-G22-02's model.
- Rerun of the sealed models at plan: `lead-scripts/g2202/run_all.py` prints the same lines as its stored
  `run_all.txt` up to `## api.py` (SHA-256 of that part `a7647d65…` in both); only the `api.py` line differs, because
  the R03-G22-02 declarations are now installed (146 before, 0 new). `lead-scripts/g2201/pins.py` prints
  `pins_predicted.txt` byte for byte (SHA-256 `a0196b35…`).

## D1 — No VisualCore lift (clarify Q4)

The dial image under a grid symmetry stays in `MoireObservatoryCompiler`; the point images reuse `CellGrid.image(of:
under:)` (`CellGrid` extension in `GridSymmetry.swift:49`) and `CellGrid.transposedImage(of:under:)`
(`CellGrid+Transpose.swift:30`). No VisualCore source, test, `///` doc or API baseline line changes, so no
reference regression runs (`api-baseline` only confirms the count is unchanged). Rule 13 is met by forwarding to the
shared `Curriculum*` helpers; nothing is copied from another game.

## D2 — The repair's probe enumerates revealing settings (planning finding)

A level refuses a start that already reveals (`startSolved`), and the hidden setting always reveals, so the probe
cannot be a solve of the drafted level at its hidden start. Two ways were compared in the model:

- **Solver on a carrier level.** The draft with the first free layer's offset + 1 (modulo its period) as start:
  that layer then lights none of the targets, so the start never reveals; id "mo-probe", budget 40. The R03-G22-02
  solve within its default budget lists the revealing settings as the certificate's solution entries in odometer
  order.
- **Target-anchored enumeration (chosen).** A revealing setting lights every target, and for each rotation exactly
  one offset, `RingTurns.wrapped(−(a·x₀ + b·y₀), count: p)`, lights the first target (x₀, y₀). So each free layer
  has at most 8 candidate dials (those lighting every target), and the revealing settings are the products of these
  candidates (at most 8³ = 512) that light no forbidden point and show at most the allowance of strays, listed in
  odometer order (free layers ascending, rotation before offset).

The two agree exactly: on the first 200 attempts of each band (857 probes) the carrier is valid and its certificate's
solution entries equal the enumeration, and the solver's work equals the closed form 1 + Σ_k alive_k · 8 · (1 +
p_k) (`probe carrier cross-check: {'checked': 857, 'equal': 857, 'valid': 857}`); the same holds for the final
state of all 100 catalog levels (oracle column `probe True`). The enumeration is chosen because the solver path costs
about 0.8 million solver nodes over the compile (out.txt §Swift cost estimate: 17 … 66 s of debug CPU at 0.037 …
0.14 ms per node, the R03-G22-02 research rates), while the enumeration costs at most 512 three-word mask products per
probe. The carrier stays as the test oracle of the enumeration (`MoireObservatoryCompilerTests`, A2).

## D3 — Draft order, veils and refusals (FR-R03G2203-004)

Normative draw order (every draw taken even when its range holds one value; `random.int(lo...hi)` each):

1. width, height (the band's sides);
2. one period per layer (the band's periods);
3. the pre-locked layers: one index over the lexicographic combinations of `pre` layers out of n (C(n, 0) = 1
   still draws 0);
4. per layer in index order its hidden rotation: a free layer from its period's unaliased rotations ascending
   (period 3: 0, 4; periods 4 and 5: 0, 2, 4, 6; period 6: 0 … 7), a pre-locked layer from 0 … 7;
5. the anchor x (0 … w − 1), then y (0 … h − 1); each offset is then `RingTurns.wrapped(−(a·x + b·y), count: p)`;
6. no draw: the hidden stars; more than (most targets + most allowance) → **strays**; fewer than the least targets →
   **sparse** (new reason, accepted with O5);
7. the target count in max(least targets, stars − most allowance) … min(most targets, stars); the targets one at
   a time among the remaining stars in row-major order (index draw over the remaining list, removed); the allowance
   = stars − targets (tight);
8. **veils (planning finding):** the veil count in 0 … min(2, most forbidden), then the veils one at a time among
   the dark points (the points the hidden setting does not light), row-major, without replacement.

Why veils: with allowance 0 every revealing setting shows exactly the targets, so a competitor shows exactly the
hidden stars and no point can separate it; the repair can then only lock, and band 2 allows no lock. Without veils
no band-2 level could have a forbidden point and the authored `veil` level (mo-022) does not exist (the model's first
run: "no authored level for band 2 tag veil"). A veil never changes the hidden setting's judgement (dark points), and
it never removes a revealing setting when the allowance is 0, so uniqueness still comes from the repair or the lock.

Alias pools: the model derives the alias classes algebraically (two rotations alias when one normal is a unit multiple
of the other modulo p) and confirms them as sets on every sky 4 … 12 × 4 … 12 (0 of 2,754 aliased pairs differ):
period 2 {0, 3, 5} {1, 4, 7} {2, 6}; period 3 {1, 3, 6} {2, 5, 7}; period 4 {1, 7} {3, 5}; period 5 {1, 5} {3, 7};
period 6 none, the spec's classes exactly.

## D4 — Move ranges narrowed for bands 3 … 5 (SC-R03G2203-006)

`CurriculumDraw.start` shifts each dial by `random.int(−h ... h)`; with h ≥ 1 a dial changes with probability at least
2/3 (h = 1: 2/3; h = 2: 4/5). So the draw favours the upper end of each move range: band 1 (4 dials, moves 1 … 2)
P(2)/P(1) = 3, band 2 (6 dials, 2 … 3) 8/3, band 3 (4 dials, 3 … 4) gives median 3 again. The spec's moves (1–2, 2–3,
3–4, 4–5, 5–6) therefore give band medians 2, 3, 3, 4, 5 (the model at plan, first run), not strictly rising. The spec
allows the model to narrow a shape; the plan narrows **band 3 to moves 4, band 4 to 5 and band 5 to 6** and keeps half
width 1 everywhere. Medians over all 20 levels: **2, 3, 4, 5, 6** (strictly rising; generated moves never decrease).
SC-R03G2203-006's proposal "1, 2, 3, 4, 5" became "2, 3, 4, 5, 6" (O1, accepted). Rejected: wider half widths per band
(a 2-free-layer band cannot reach a robust majority at 4 moves: P(4 | in band) ≈ 0.55 at q = 6/7 and 4/5);
single-valued moves 1, 2, 3, 4, 5 in every band (loses the variety of bands 1 and 2).

Side effect in band 4: its one repair lock leaves two free layers (4 dials), which can never give 5 moves; 19 of its
138 catalog attempts end `outOfBand` that way. Narrowing band 4's most locks to 0 gives the identical catalog (digest
`ab7c5836…` in both runs; the 19 become `ambiguous`). Kept at 1 as specified (O4, accepted).

## D5 — Start, repair, acceptance (FR-R03G2203-004, -005)

- **Start:** `CurriculumDraw.start(target:sizes:halfWidths:moves:tries:random:distance:solves:)`
  (`CurriculumDraw.swift:41`) over the free layers' vectors [rotation, offset, …] (domain index = value), sizes [8, p,
  …], half widths 1, the band's moves, **32 tries**; distance = the Hamming distance (one edit sets one dial to any
  value, so it is the move count); solves = the vector is one of the repaired draft's revealing settings (D2).
  `physicalJudge` needs a level, and none can hold the hidden start (`startSolved`); by D2 the two agree on every
  setting. Nil → `outOfBand`.
- **Repair:** `CurriculumRepair.repaired(_:maxRounds:probe:repair:)` (`CurriculumRepair.swift:41`) with
  **maxRounds 16**; the probe is the enumeration (D2), settled at one revealing setting; the competitor is
  `CurriculumDraw.competitor(goal:solutions:)` (`CurriculumDraw.swift:73`). The repair takes, among the separators —
  a target (a hidden stray the competitor does not light, while the targets are below the band's most; the allowance
  drops by one) and a forbidden point (a competitor star the hidden setting does not light, while the forbidden points
  are below the band's most) — the one leaving the fewest revealing settings, ties broken targets before forbidden
  points, then the lowest row-major point; only when no separator exists, a lock on the lowest free layer where the
  competitor differs (while locks < most locks and at least 2 layers are free); else nil (`ambiguous`). The count
  after a separator needs no new probe: adding a target keeps the revealing settings that light it, adding a
  forbidden point keeps those that do not.
- **Acceptance:** the "mo-key" level (id "mo-key", budget 40, the drawn start), the Hamming pre-check
  (`outOfBand`), `MoireObservatorySolver.solve(_:start:budget:)` with the default budget 40,000
  (`MoireObservatorySolver.swift:173`, `:158`), `CurriculumAcceptance.accept` (`CurriculumAcceptance.swift:109`)
  with `largestBudget` 40 and the replay `MoireObservatoryReplay.verify` (`MoireObservatoryReplay.swift:100`) on the
  level rebuilt with budget moves + slack, then the idea gate (`untaught`), then the key or "mo-key" fingerprint in the
  seen set (`duplicate`). Reasons in the model's runs: strays, sparse, ambiguous, outOfBand, duplicate (no
  acceptance verdict ever fires after a settled repair; the verdicts stay tested through the counterexamples).

## D6 — Proof and oracle sizes (Swift estimates; two scratch timings)

Model sizes (out.txt §summary): most settings of a catalog level 76,800; most solver work 281 nodes (certificate ≤
218 entries); explored within the move count (`PuzzleValidator.certify` depth = moves) per band 2,383, 33,774,
14,784, 565,922, 751,616 (band 5: the whole space of every level, since 6 moves change all 6 dials).

Scratch timings (2026-12-26, `swiftc -Onone`, stand-alone copies outside the repository, machine load average about
44, so upper bounds): the plain count of `IndependentSky.judgement` over all 73,728 settings of a 10 × 10 sky with
four layers took **38 s CPU** (96.9 s wall; about 0.5 ms per setting, its `contains` scans dominate), and the
dictionary breadth-first search of `IndependentSky.reachable` over the same space 5.2 s; the same count with
per-dial bit masks (three `UInt64` words) took **0.013 s** and an array-indexed breadth-first search 0.27 s.

Consequences (A8): the literal FR-R03G2203-006 oracles (`IndependentSky.allSettings` count and
`IndependentSky.reachable` on all 100 levels) would cost about 1.6 million judgements in bands 4 and 5, roughly 800 …
2,000 s of debug CPU, far past the 30 s case rule and the CI group budget. The plan therefore adds a test-side plain bit
oracle `PlainBits` (in `MoireObservatoryOracleTests.swift`; its own lit masks from the plain residue rule, no compiler
or sky code): the plain count over every setting and an array breadth-first depth on all 100 levels; `IndependentSky`
stays the reference where it is affordable — its full count and `reachable` on every level with at most 1,024 settings
(bands 1 and 3, all 40), and on every level its judgement of the target-anchored settings, the start and the target
equals `PlainBits` (O2, accepted; written into the spec's FR-006 and SC-002 at checklist). `PuzzleValidator.certify`
(`PuzzleValidator.swift:26`) with depth = moves runs on all 100 (its node budget 100,000 covers 76,800); estimated 0.03
… 0.1 ms per explored state, so bands 4 and 5 cost about 40 … 130 s CPU in total and are split into ranges of at most 10
s serial measured by `oracle-measure` (O3, accepted). The anchored settings add 33,280 `IndependentSky` judgements over
the catalog (512 a level with three free layers, 64 with two), about 17 s at 0.5 ms and about 11 s of CPU in an
analyze-time scratch run; the table was planned with 12 cases and is installed with 22 (longest 7.634 s serial,
`oracle-measure`).

Proof per level (solve, `verifyCertificate` to 1, `verify`): at most 281 nodes, about 10 … 40 ms debug; all 100 in
one case per band.

## D7 — Compile and recompile sizes (FR-R03G2203-009, -010)

Attempts in the catalog compile: 65, 117, 131, 138, 585 generated (worst slot 9, 15, 27, 36, 113) plus one candidate
per authored recipe in Swift (the model's authored search tried 41, 8, 13, 265, 15 candidates; Swift reruns only the
recorded index). Per attempt: about 20 draws, at most a few enumerations of ≤ 512 products and, for 104 candidates in
all, one solve of ≤ 281 nodes, one replay and one key (8 images, a locked layer's image dial by lit-set comparison
over at most 48 dials). Estimate: whole compile 2 … 10 s debug serial (band 5 most). The recompile suite therefore
starts with **one `RecompileRange` per band** (5 cases) and is split only when `recompile-measure` (serial) shows a
case above 10 s (measured: 0.180, 0.428, 0.283, 0.493 and 1.867 s, so no split). `writeCurriculum` stays the only
whole-catalog write path (`VC_WRITE_CURRICULUM=1`, `timeout 540`).

## D8 — The probe (`MoireObservatoryProbeTests`)

Grounding seeds `derive(0x2203 ^ (band + 1), k)` (band 0-based, so 1-based in the xor, as R03-G21-03 research D8). Full
mode (`VC_PROBE_FULL=1`): 1,000 attempts per band; the model predicts accepted 275, 164, 146, 75, 38 with rejections
band 1 {ambiguous 462, strays 263}, band 2 {ambiguous 678, strays 158}, band 3 {ambiguous 654, sparse 142, strays 58},
band 4 {ambiguous 542, outOfBand 105, sparse 133, strays 145}, band 5 {ambiguous 496, outOfBand 3, sparse 463}; moves
{1: 64, 2: 211}, {2: 43, 3: 121}, {4: 146}, {5: 75}, {6: 38}. CI mode: 100 attempts per band, asserting attempts =
accepted + rejections, named reasons, no guard reason and the model's counts (deterministic, not rates): accepted 27,
14, 12, 9, 3 with rejections {ambiguous 45, strays 28}, {ambiguous 69, strays 17}, {ambiguous 68, sparse 12, strays 8},
{ambiguous 51, outOfBand 10, sparse 21, strays 9}, {ambiguous 52, sparse 45}. Repair rounds of the accepted candidates
in full mode: {0: 275}, {0: 164}, {0: 138, 1: 8}, {0: 64, 1: 11}, {0: 36, 1: 2}; locks 0, 0, 1, 0, 1. Full mode also
asserts the counts: the summed accepted, rejections and moves of each band equal the row above, so the exit code of
`probe-full` proves the agreement (a band is one case, or its parts are compared with part rows of the model).

## D9 — RECORD helper and pin set

As R03-G21-03 D9: `pinnedDigest` starts "RECORD"; `MoireObservatoryCurriculumTests` prints `PROBE curriculum-digest`
through a non-failing helper and compares with the model's `ab7c5836…`; the lead writes the value after two agreeing
exit-0 host runs (`host-core`, `host-core-r2`); `MoireObservatoryCurriculumPinSetTests` fails while any pin reads
"RECORD" or differs from the model's digest, and runs after `pin` and again inside `host-core-r3` and `core-27-x`. No
"RECORD" remains in a pinned value at close. Done: `host-core` and `host-core-r2` printed `ab7c5836…`; `pin`, `pin-set`
and `host-core-r3` pass with it.

## D10 — CI (`.github/workflows/ci.yml`)

`MoireObservatory` is in group c of `round03-host-tests` (`ci.yml:315-316`, with `PhaseGarden`); group c's latest local
mirror took 397.6 s on the current filter (`R03-G21-03.ci-mirror-c`, 2026-12-26 16:51); group e (`ci.yml:332-333`,
`PendulumTimeglass` alone) last took 143.3 s (`R03-G19-04.ci-mirror-e`). Added serial CPU of this gate (estimate):
proofs 2 … 5 s, `PlainBits` 5 … 10 s, `IndependentSky` on bands 1 and 3 about 5 … 15 s, `certify` 40 … 130 s, recompile
2 … 10 s, probe and curriculum tests 3 … 6 s: about 60 … 175 s, so group c is expected at 455 … 570 s and the move rule
of the spec probably applies. Rule (as R03-G21-03 A7): `ci-mirror-c` copies the filter verbatim at run time; above 432 s
it is noted; at 459 s or more (or stopped at 540 s) `MoireObservatory` moves to group e in its own commit with a dated
comment, then `ci-mirror-e` (expected 143 + Moire's whole suite) and `ci-mirror-c-r2`; should `ci-mirror-e` reach 459 s,
a new group with `MoireObservatory` alone under the next free letter (`ci-mirror-new`; f holds Color Vaults since
ca378e829, R03-G20-04 plans to join group e, so ci.yml is read at that time).

State at reconcile (2026-12-26): `5063511ad` moved Time-Lock Labyrinth to group e (290.6 s, `R03-G20-04.ci-mirror-e`).
Group c then took 454.5 s with this gate's suites (`R03-G20-04.ci-mirror-c-r2`; Moire Observatory's test run took 21.1 s
of it, 175 tests in 14 suites). `1769e6c06` moved Phase Garden and Moire Observatory to the new group g. Its seconds:
after ci-mirror-g. Group c without the two games is not measured. Each of the package's 57 test targets matches exactly
one group filter (read from ci.yml and Package.swift).

## D11 — Ideas, authored recipes, variety

Ideas exactly as the spec's table (turn, slide: the witness edits a rotation / an offset; trio n ≥ 3; veil a
forbidden point; lock a locked layer; stray allowance ≥ 1; wide a side ≥ 9; fine a period ≥ 5; quartet 4 layers;
cluster 5 or more targets). Idea use over the catalog: turn 96, slide 92, trio 80, veil 59, lock 40, stray 34,
wide 40, fine 38, quartet 20, cluster 2; none before its band.

Authored search indices (seeds `derive(derive(S, 1000 + i), k)`, i = 2 · band + position, the least k whose
candidate uses the tag and, at position 0, lacks the band's second idea): mo-001 turn k 20, mo-002 slide k 19, mo-021
trio k 0, mo-022 veil k 6, mo-041 lock k 4, mo-042 stray k 7, mo-061 wide k 263, mo-062 fine k 0, mo-081 quartet
k 6, mo-082 cluster k 7. Note check against the levels: mo-001 has four targets, so its note should say "every marked
star" (accepted, O7: "Turn a lattice until its lines cross on every marked star."); the other nine proposals are true
of their levels (mo-081 three targets, mo-082 eight; mo-062 at the same turn, since a period-6 lattice at rotation 1
spaces its lines 6/√5 = 2.7 apart and a period-3 lattice at rotation 0 spaces them 3).

Variety: `LevelVarietyPlanner.planCurriculum` (`LevelVariety.swift:215`) with scope "r03-g22", palettes dusk, aurora,
nebula, ember, deepfield, ranges fringeGlow 0.8 … 1.2, shimmer 0.85 … 1.15, driftPace 0.9 … 1.1; not modelled (outside
the digest); the byte-for-byte recompile covers it.

## D12 — Geometry key (FR-R03G2203-007, clarify Q3)

For each of the eight `GridSymmetry.allCases` (identity, quarterTurn, halfTurn, threeQuarterTurn, mirrorRows,
mirrorColumns, transpose, antiTranspose): the image sky (w × h for the first group of four via `CellGrid.image`, h ×
w for the row-column swaps via `CellGrid.transposedImage`, on a grid of h rows and w columns, cell = y · w + x); the
layer entries [period, 0, 0, 0] for a free layer and [period, 1, r′, o′] for a locked one, where (r′, o′) is the least
(rotation, then offset) whose lit set on the image sky equals the image of the layer's lit set ((−1, −1) if none;
never in the model: 7,680 layer images on six skies and every catalog key matched); the entries sorted; the image
targets and forbidden points re-sorted row-major; the allowance. Key = `CanonicalJSON.leastFingerprint` of the eight
`KeyImage` values (fields allowance, forbiddenX, forbiddenY, height, layers, targetX, targetY, width). The lit-set rule
also folds aliased locked dials. Catalog: 100 distinct keys, 100 distinct stored and "mo-key" fingerprints; 4
duplicates refused while band 1 was filled.

## D13 — Simulators from an export (2026-12-26)

Since about 12:30 on 2026-12-26 simulator processes have stalled on `open()` under ~/Documents (R04-F03 math-27/26;
memory note); R03-G21-03's `core-27`/`core-26` from the repository at 16:37 passed, so the stall is intermittent. The
plan runs iOS 27.2 (iOS 26.5 at X-R03-G22) from a `git archive` export of HEAD outside ~/Documents with the export's own
`scripts/xcodebuild_package.py` invoked by a relative path, as R04-F03's `math-27-x`/`math-26-x`, in this
gate's own folder `<export>`. Unlike VisualCore, `ExperiencesRound03`
depends on `VisualCoreRendering`, whose two binary targets point at `External/projectm-ios/Build/ANGLEFrameworks` (a
submodule's build output, not in `git archive`), so the export step clones those two xcframeworks into the export with
`cp -cR` (O6 settled by the lead on 2026-12-26: an ExperiencesRound03 export with cloned frameworks builds and tests on
iOS 27.2).

## Contract compile

At plan the contract was drafted from the R03-G21-03 installed shapes and the committed Moire declarations (each cited
line read on 2026-12-26). At analyze the corrected signatures were type-checked outside the repository against the
committed sources, with calls of every shared `Curriculum*` helper; the form before the fix failed (the error type
lacked `CurriculumManifestFailure`). A scratch decoder in the order S1 … S13 refused 30 of 30 tampers of the model's
catalog with the stated error, and 29 with the geometry key moved out. The compile check in the repository is `build`
(exit 0, 13.3 s).

## Measurements at implement (2026-12-26)

From the run-check records and logs; seconds are the test run's own, "whole" is `elapsed_seconds`. All exit 0.

| Check | Measured |
|---|---|
| `baseline` | 117 tests in 8 suites; whole 20.9 s |
| `probe-full` | 3 tests, 3.386 s; accepted 275, 164, 146, 75, 38; all five rows equal to the model |
| `resource-write` | 1 test, 2.649 s; attempts 65, 117, 131, 138, 585; 78,929 bytes; digest equal |
| `load-measure` | 0.102 s for 100 entries |
| `recompile-measure` | 0.180, 0.428, 0.283, 0.493, 1.867 s; attempts 67, 119, 133, 140, 587 (two recipes included) |
| `oracle-measure` | 7 tests, 106.865 s; 22 range cases 89.629 s, 30 tampers 14.709 s |
| Oracle seconds per band | 0.680, 2.479, 2.165, 28.802, 55.500 s |
| Explored maxima | 145, 2,344, 1,024, 49,360, 76,800, equal to the model |
| `probe` | 3 tests, 0.576 s; accepted 27, 14, 12, 9, 3 |
| `host-core`, `host-core-r2` | 174 tests in 13 suites, 27.673 s and 31.654 s; equal digests |
| `pin`, `pin-set` | 17 tests, 0.350 s; 1 test |
| `host-core-r3` | 175 tests in 14 suites, 27.300 s |
| `type-check-scan`, `round03-curricula`, `core-27-x`, `ci-mirror-g` | after each check |

Under the parallel runner `load()` printed 0.161 … 0.653 s, the oracle cases at most 21.827 s and band 5's recompile at
most 8.483 s (`host-core-r2`, the slowest run). A parameterised test's line counts from its first case, so
`plainOraclesAndCertifyAgree` reports 31.653 s there although no printed case passes 21.827 s.
