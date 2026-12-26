# Research: R03-G17-03 — Photon Orchard curriculum

All facts were checked read-only at commit 6df995f81 (unchanged through 794b16b35 for the files this feature reads)
and on the specify-time exact model of the committed R03-G17-01 rules and R03-G17-02 solver (lead scratchpad
`g1703/`: `pobase.py`, `compiler.py`, `probe.py`, `rare.py`, `untaught.py`, `authored.py`, `catalog.py`, `cx.py`,
`validate.py`; `clarify_probe.py`, `clarify_walk.py` and their `.json` were clarify-step model runs whose files were not
kept, so their figures are model output only (analyze F20); the rule model is `lead-scripts/g1702/model.py` and
`solver.py`). Model figures are labelled as model; the Swift figures are recorded in §Tuning after the probe test runs.

## D1 — One shared lift: `LatticeSymmetry`

- **Decision:** add `LatticeSymmetry` to VisualCoreMath with the shape, maps, order and oracle of spec clarify Q1
  (`permutation: [Int]`, `reversals: [Bool]`, no public initializer, `identity`, `symmetries(of:)`,
  `image(of:in:)`, `image(of:)`); nothing else is lifted.
- **Rationale:** the 2D `GridSymmetry` (R03-G12-03) covers square grids only; Wavefront Weaver (R03-G18) is a second
  game on the same `GridPoint`/`LatticeAxis` lattice whose geometry key would copy a private enumeration (owner ruling
  2026-12-03). Every other game-free step is committed: repair loop and probe answer, free rejection reason, start
  draw, competitor, filler with `fillOne`, assembly with `joinBands`, acceptance, idea gate, twin search, least
  fingerprint, manifest check, curriculum text, catalog envelope with `decodeCatalog`.
- **Alternatives:** a private enumeration in `PhotonOrchardCore` (copied by R03-G18); `Codable` (a symmetry is never
  stored, and a synthesized decoder would admit a non-permutation); a 48-case enum (most cases illegal for most
  boxes); composition or inverse members (no caller; the tests compose the maps); a shared "beam construction" or
  "separating cell" helper (game rules).
- **Cost:** `symmetries(of:)` O(48) per call; each map O(1) exact integer arithmetic. Element order: permutations in
  lexicographic order (012, 021, 102, 120, 201, 210) that keep the box, each with masks m = 4 · rx + 2 · ry + rz,
  0 … 7 ascending; identity first.

## D2 — The generator and its walk

Every draw through `SeededRandom.int(_:)` (inclusive ranges) in the draw order of spec clarify Q2, the single source
of the draw order (not restated here): lattice and emitters, beams emitter by emitter with their segments, decoys and
foliage, the Fisher–Yates prefix of turnable prisms, then in the candidate step n′ and the shared start draw. The
walk keeps, per beam in emitter order, the cells it entered, the hue after each prism and the fruit it ended on; the
tests compare it with `PhotonOrchardField.trace` of the recipe's level at the hidden target (spec clarify Q2; model:
1,648 of 1,648 beams over 1,113 drafts, `clarify_walk.json`). Model effects (spec grounding): the construction's own
rejections (`blocked`, `clash`, `sparse`) are the cost; `twin`, `ambiguous` and `loop` are guards (in `rare.py`,
`ambiguous` 3, 0, 0, 1 and 1 times over 1,000 attempts per band; one band-5 level repaired by one leaf).

## D3 — The trace level, the twin test and the screen

- **Decision:** the trace level is the recipe's level ("po-key", budget 60) at the first turnable setting in the
  solver's entry order (first turnable prism outermost, directions 0 … 5 ascending, pinned prisms at their target)
  that the initializer does not refuse; none → `twin` (spec clarify Q3). The twin test is
  `CurriculumIdeas.firstTwin` over the same settings with the key `PhotonOrchardField.readout(traceLevel,
  setting).beams` (`[BeamReadout]`, `Equatable`). The screen walks the same order with the target skipped and returns
  the first setting whose level is refused with `startSolved`; none → `settled`, one →
  `ambiguous(goal: target directions, solutions: [its directions])`.
- **Rationale:** a level needs a start that does not solve, and the start is drawn only after the repair; the
  initializer's last check is exactly `physicalJudge(start) == .solved`, so its refusal is the field's own judgement.
  `trace` and `readout` never read the level's start, so which setting is the trace level changes no key or path.
  Cost: at most 6^m builds (216 for the catalog's shapes); model: 1 build for 91 of 100 catalog recipes and 2 for 9;
  1 for 963 and 2 for 150 of 1,113 drafts (`clarify_probe.json`).
- **Held in reserve (equivalent):** the screen may judge each setting with `physicalJudge(traceLevel, setting)` (the
  judge reads the given setting, never the start), saving one validation per setting; used only if the probe shows
  the screen costs more than a few seconds per band. The tests compare the screen with the solver's count either way.
- **Alternatives:** the solver as probe (needs a start first; a second count could disagree); a hand-made "beams only"
  level type (a second level form); building the trace level at the drawn start (drawn later); a separate reason for
  a missing trace level (it is a twin, spec clarify Q3).
- **Check:** `screen == nil` against the solver's `solutionCount == 1` on every catalog level, the counterexamples and
  20 generated drafts per band in the compiler tests.

## D4 — The leaf repair

The shared `CurriculumRepair.repaired` (`maxRounds` 8) with a probe (target check, then the screen) and a repair that
adds one leaf on the first cell, walking the competitor's beams (`trace` on the trace level) in emitter order and path
order, that holds no object and that no beam enters at the hidden target; nil when no such cell exists or the
recipe's leaves already number the band's `mostLeaves`. The target's beams are unchanged by construction; the
competitor loses a beam. The model's 280 accepted probe and catalog levels needed no repair (spec grounding), so this
is a guard; counterexample 2 (`r03-g17-cx-still`, hidden target +y, competitor +x) proves the nil path.

## D5 — The geometry key

As spec clarify Q5: `CanonicalJSON.leastFingerprint` over every image of the orchard at its hidden target, one per
element of `LatticeSymmetry.symmetries(of: latticeSize)` times 24 hue maps h → s · h + r (s = ±1, r = 0 … 11; shift
δ → s · δ, all mod 12); an image is {"emitters": [x, y, z, direction, hue], "fruits": [x, y, z, hue], "leaves":
[x, y, z], "prisms": [x, y, z, pinned 0/1, shift, target direction], "size": [sx, sy, sz]}, each row list sorted
ascending (`lexicographicallyPrecedes`). Cells through `image(of:in:)`, directions through `image(of:)`; the image
size equals the size (a kept symmetry maps the box onto itself). `leastFingerprint` returns `String?`;
`geometryKey` unwraps it with `?? CanonicalJSON.fingerprint(image 0)` (never nil: the identity is always an element;
no force unwrap). Exact because the rules use hues only through equality of sums (rotation, reflection), a lattice
symmetry applied to every cell and direction keeps every judgement (spec rule facts), and sorting removes the object
order. The model's key values differ from Swift's (its own text); only the equalities carry over (100 distinct keys;
authored 8 and its six copies one key). Images may be generated and fingerprinted one at a time (no array of 1,152)
if the probe shows memory or time pressure; the result is the same minimum.

## D6 — Recompilation in the tests

- **Decision:** each band recompiles in one test case through `compileBand` (five parameterized cases) and one
  generated slot per band through `compileSlot` (the shared `CurriculumBandFiller.fillOne` with the seen set of the
  band's authored levels and the stored generated entries of earlier slots), required equal field by field to the
  stored entry after `placed`; the full `compile` runs in the probe test's write path.
- **Rationale:** FR-R03G1703-010; the model compiles the catalog in 0.3 s, so no per-slot split is needed for time;
  only the Swift key images are unknown (§Tuning). `compileSlot` stays public so the slot proof does not copy the
  filler loop.
- **Alternatives:** per-slot cases (no time need known); copying the filler loop (reuse ruling).

## D7 — Authored recipes

The spec's 10 recipes, found by `g1703/authored.py` with the band's generator from the manifest seed and checked on
the model: unique, certified, the stated moves, a contrast, ideas within the band's and earlier ones, 0 repair rounds.
The Swift compiler's authored check (twin, repair with 0 rounds, level, acceptance with moves 1 … 12 and the recipe's
own slack, idea, seen) is the evidence. Model predictions for the tests: work 7, 7, 7, 7, 13, 13, 13, 19, 19, 19;
certificates 6, 6, 6, 6, 11, 11, 11, 16, 16, 16; digest lines po-001 begins `db83e4f68c9cafe60196` and ends " 1 3",
po-082 ends " 7 3,2,5"; authored 1 at "po-key", budget 60: fingerprint begins `090cc5f4917a1b90`.

## D8 — Start draw on the ring of 6

The shared `CurriculumDraw.start` with sizes 6 and half widths 3 per turnable prism: an offset in −3 … 3 taken modulo
6, so the sum of `RingTurns.distance(from:to:count: 6)` equals the number of turns of the fewest-turn witness (at
distance 3 the shared ring plan turns +1; offsets −3 and +3 give the same direction). The draw's `solves` closure
builds the level at the full setting (pinned prisms at their target) and reports a `startSolved` refusal.

## D9 — Attempts, the standard manifest and the small test manifest

- Attempts 2,000 per level in every band (model at most 2.1 per accepted level, band 5); the lead may lower or raise
  them after the probe (§Tuning), never the shapes' ranges (the probe may only narrow them).
- **Small test manifest** (compiler tests, R03-G16-03 analyze A3): five shapes with 1 turnable prism, moves 1 … 3,
  slack 4, attempts 300, the cumulative standard ideas, and one (lattice size, emitter count) class per band that no
  other band and no authored recipe of another band has: band 0 4 × 4 × 1 with 1 emitter, band 1 5 × 3 × 1 with 1,
  band 2 4 × 4 × 1 with 2, band 3 3 × 3 × 2 with 1, band 4 4 × 4 × 2 with 2 (authored classes: 3 × 3 × 1, 4 × 3 × 1,
  5 × 4 × 1 and 5 × 5 × 1 with 1 emitter; 4 × 3 × 2, 3 × 3 × 3 and 5 × 4 × 3 with 2; 5 × 4 × 3 with 3). The key
  keeps the size and the emitter count (a kept symmetry keeps the box), so no generated key repeats across bands.
  Bands 0 … 2 are flat (no `lift` before band 3); band 1 has shifts and decoys 0 … 1, band 2 foliage 0 … 1 and most
  2, bands 3 and 4 foliage 0 … 1 and most 2. Authored recipes: the 10 standard ones (the authored check never consults
  the shape).
- **Cross-band duplicate:** an x-mirrored, hue-rotated (r = 5) copy of authored index 2 (authored 3, 4 × 3 × 1; the x
  reversal keeps ±y, so its 3 moves stay 3) with idea `trio` and its own note, placed at authored index 8, passes
  `checkAuthored` in band index 4 (every idea taught there), and `compile` throws
  `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])` from `joinBands` (the later entry's position:
  band 4, global index 80; CurriculumBandAssembly.swift `joinBands`).
- **Exhausted band:** band 0 of the small manifest replaced by a shape with turnable 2, emitters 1 … 1, bends 1 … 1
  and attempts 5: one beam carries one prism, so every attempt ends `sparse` unless `blocked` first; `compileBand`
  throws `.exhausted(band: 0, level: 2, rejections:)` with counts summing to 5, keys within {blocked, sparse}.

## D10 — Stored format and decoder

The R03-G16-03 layout with Photon Orchard names (spec Q8), the Interference Orchard order, the count, position and
band checks of R03-G16-03, and the five Photon Orchard checks of spec clarify Q4: a level id other than
`CurriculumText.levelID(prefix: "po", index:)`; a turn row naming a pinned prism (`control(_:id:)` returns pinned
prisms, so the decoder checks `level.pinned`); a turnable prism whose cell no beam's `path` enters in
`readout(level, target)`; a solution count other than 1; an `authored` flag other than (index mod 20 < 2) or idea and
note not present exactly when authored. All `resource` except `schema(n)` and `digest` (last). Cost per entry: one
level decode, one readout, one judgement and one replay; no solve.

## D11 — The digest and the RECORD path

`CurriculumText.catalogDigest` over the id "photon-orchard" and per entry "<fingerprint> <moveCount> <target line>"
(the stored level's fingerprint; `PhotonSetting.line` of every prism's direction, pinned included). The pin reads
"RECORD" until `resource-write` writes the resource and two host runs print the same value; while "RECORD" the test
prints `PROBE curriculum-digest <value>` and passes (non-failing path; `OrchardFixtures.checkPin` would record an
Issue). The model's own digest (`82458e04…`, Python draws) is never pinned.

## D12 — CI

As spec clarify Q5 and plan.md "CI group c": group c (local mirror 382.0 s at R03-G18-02), budget 60 s per new suite,
mirror at most 459 s, else the move to group d with a dated `ci.yml` comment and `ci-mirror-d`, `ci-mirror-c-r2`.
`LatticeSymmetryTests` run in the VisualCore `host-tests` job (a few thousand map evaluations).

## Band table and probe numbers (spec, model)

| Band | Name | Lattices | Emitters | Bends | Decoys | Foliage | Turnable | Shifts | Most | Moves | Slack | Space |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-beam | 3×3×1, 4×3×1, 4×4×1 | 1 | 1 | 0 | 0 | 1 | no | 0 | 1–2 | 4 | 6 |
| 2 | tinted-glass | 4×3×1, 4×4×1, 5×4×1 | 1 | 2–3 | 0–1 | 0 | 1 | yes | 0 | 2–3 | 4 | 6 |
| 3 | hedgerow | 4×4×1, 5×4×1, 5×5×1 | 1–2 | 1–2 | 0–1 | 0–2 | 2 | yes | 3 | 3–5 | 3 | 36 |
| 4 | canopy | 3×3×2, 4×3×2, 4×4×2, 3×3×3 | 2 | 1–2 | 1–2 | 1–3 | 2 | yes | 5 | 4–6 | 3 | 36 |
| 5 | full-orchard | 4×4×2, 4×4×3, 5×4×3 | 2–3 | 1–2 | 0–2 | 1–4 | 3 | yes | 8 | 6–9 | 2 | 216 |

Allowed ideas, cumulative: `aim`, `wrap` | + `tint`, `pinned` | + `pair`, `leaf` | + `lift`, `bruise` | + `trio`,
`grove`.

Specify-time probe (model; Python's generator seeded from 0xc717 ^ band; 40 acceptances in bands 1 … 4, 20 in band 5;
duplicates not checked):

| Band | Attempts per accepted level | Rejections | Moves med/min/max | Repair rounds | Leaves | Solver work |
|---|---|---|---|---|---|---|
| 1 | 1.0 | none | 1/1/2 | 0: 40 | 0: 40 | 7 |
| 2 | 1.0 | blocked 1 | 3/2/3 | 0: 40 | 0: 40 | 7 |
| 3 | 1.9 | sparse 29, clash 6, blocked 2, untaught 1 | 4/3/5 | 0: 40 | 0: 15, 1: 13, 2: 12 | 13 |
| 4 | 1.4 | clash 8, blocked 6 | 5/4/6 | 0: 40 | 1: 16, 2: 12, 3: 12 | 13, 19 |
| 5 | 2.1 | blocked 9, clash 8, sparse 3, noCandidate 3 | 7/6/9 | 0: 20 | 1: 2, 2: 6, 3: 5, 4: 7 | 19, 25, 37 |

Full model compilation (`catalog.py`): 23, 18, 29, 28 and 31 attempts per band; rejections clash 17, blocked 8,
sparse 7, duplicate 5 (band 1), noCandidate 2; 100 distinct keys and fingerprints; generated medians 1.5, 2.5, 4, 5
and 7; no repair round; solver work at most 7, 7, 13, 19 and 61 and certificates at most 6, 6, 11, 16 and 51 per band;
`validate.py` 100 of 100 (largest space 216). The model's digest is its own (Python draws), never pinned.

## Tuning

Swift probe of 2026-12-25 (check `probe`, `PhotonOrchardProbeTests`, 20 acceptances wanted per band, empty seen set;
every draft that reached the trace level was also checked walk = trace by `PhotonOrchardCompilerTests.confirmWalk`):

| Band index | Shape | Attempts | Accepted | Rejections | Moves (median) | Repairs max | Leaves max | Work median / max | Largest certificate | Walks checked | Seconds |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | first-beam | 20 | 20 | none | 1–2 (1.0) | 0 | 0 | 7 / 7 | 6 | 20 | 0.35 |
| 1 | tinted-glass | 20 | 20 | none | 2–3 (3.0) | 0 | 0 | 7 / 7 | 6 | 19 | 0.44 |
| 2 | hedgerow | 33 | 20 | blocked 2, clash 1, sparse 10 | 3–5 (4.0) | 0 | 2 | 13 / 13 | 11 | 12 | 0.52 |
| 3 | canopy | 31 | 20 | blocked 5, clash 6 | 4–6 (4.5) | 0 | 3 | 13 / 19 | 16 | 12 | 0.82 |
| 4 | full-orchard | 30 | 20 | blocked 3, clash 5, sparse 2 | 6–9 (7.0) | 0 | 4 | 19 / 61 | 51 | 10 | 0.72 |

- The generated move medians rise band by band (1.0, 3.0, 4.0, 4.5, 7.0); band index 0's median is below band index
  1's (the model predicted 1.5 and 2.5), so the pre-decided narrowing of analyze F7 was not needed and no shape or
  attempt limit changed (T-R03G1703-027: nothing to narrow). Every band fills far inside its attempts.
- The probe saw no `twin`, `ambiguous` or repair round in the standard shapes; the twin and repair paths are proven
  by the counterexamples and the fork fixture of `PhotonOrchardCompilerTests`.
- The full standard compile (`resource-write`, `VC_WRITE_CURRICULUM=1`) took 3.81 s and wrote 100 entries in 74,117
  bytes (under 1 MB) with digest `135b76fe8991144d9f1a79bb2c0c9ba6922f19849fca347c530d4ab92cfa92e6`, printed equal
  by `host-core` and `host-core-r2` and pinned; `host-core-r3` passed with the pin.
- Host times (`host-core-r3`, suites in parallel): `PhotonOrchardCoreTests` 159 tests in 10 suites, 14.3 s;
  `PhotonOrchardCompilerTests` 14.3 s, `PhotonOrchardCurriculumTests` 6.0 s; with the bootstrap resource
  (`host-bootstrap`, curriculum suite skipped) 131 tests in 12.0 s. The group c mirror time is in T-R03G1703-036.

Probe fields after convergence (check `probe-r3`, 2026-12-25; T-R03G1703-044): the walk = trace check now runs on the
candidate step's own drafts (20 per band, every one that reached the trace level), and each band line also reports
trace levels and keys:

| Band index | Shape | Trace drafts | Trace builds median / max | Keys | Key images (sum / max per key) | Key seconds |
|---|---|---|---|---|---|---|
| 0 | first-beam | 20 | 1.0 / 2 | 20 | 6,144 / 384 | 0.42 |
| 1 | tinted-glass | 20 | 1.0 / 2 | 20 | 5,760 / 384 | 0.51 |
| 2 | hedgerow | 20 | 1.0 / 2 | 20 | 6,528 / 384 | 0.59 |
| 3 | canopy | 20 | 1.0 / 1 | 20 | 9,216 / 1,152 | 0.87 |
| 4 | full-orchard | 20 | 1.0 / 1 | 20 | 6,336 / 384 | 0.69 |

The probe uses an empty seen set, so it never sees `duplicate` or `noCandidate`. The stored catalog's compile
(`PhotonOrchardCurriculum.json`, T-R03G1703-045) recorded these rejection totals over all 90 generated slots:
ambiguous 1, blocked 14, clash 16, duplicate 3, noCandidate 4, sparse 16. `noCandidate` is also reached directly by
`noCandidateIsReachedBeyondTheRingDistances` (40 of 40 repaired draws, `host-core-r4`).

Hosted CI (read 2026-12-25 with `gh run list`/`gh run view`): run 51852624401 on 752f488a5 had every job green except
`round02-host-tests (c)` and `round03-host-tests (a)`, cancelled after 38–42 minutes for runner capacity, not by a
test. Run 51863462747 on f29d1526c, a descendant of every commit of this gate, completed `success` in all 11 jobs;
`round03-host-tests (c)` (this game's group) ran 23:26:56–23:55:12 UTC, 28 min 16 s including the build.
