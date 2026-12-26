# Research: R03-G25-03 — Geode Locksmith level compiler and authored curriculum

Inputs: [spec.md](spec.md) (specify 55fb85820, clarify e48b12e56, wording a93dc28fa), the committed rules and solver
(unchanged since the R03-G25-02 record 92f08f36a), the shared helpers, the lead's Python model and R03-G21-03 as
executed. Swift figures come from a working prototype in a scratch copy of `Packages/VisualCore` and the Geode
Locksmith targets (host, debug and serial unless stated); the prototype is not handed over. Other agents were working
on the machine, so times are given as ranges over three runs.

## D0 — The model, rerun and compared with the Swift helpers

- **Rerun:** `python3 -I run_all.py` on a copy: `out.txt` byte-equal to the lead's, prediction digest
  `e4c1ebf5276167eb4e82a7a539e225cfb8ddabc4e8237eb22be0862a35fa9fe5`, catalog digest
  `e18d068d94a344e3039582f2b5d56a78d8827689470b1f26cd83ad988e9cf7c4`.
- **By reading:** `SeededRandom.int` (rejection limit UInt64.max − UInt64.max % span, one draw for a range of one
  value), `SeedDerivation.derive(_:index:)` = mix(seed ^ mix(index + 1)), `CurriculumDraw.start` (shifts in variable
  order, wrapped; skip equal, skip solving, skip outside the band; 16 tries), `CurriculumRepair.repaired` (rounds
  spent, competitor, repair, each "ambiguous") and `CurriculumBandFiller.fillOne` (level seed from the global index)
  agree with `rng.py`, `compiler.py` and `catalog.py`. No difference in the draw order.
- **By running:** the Swift prototype compiles the standard manifest to the same catalog digest with the same
  rejections per band, and its 1,000-attempt grounding equals the model's in every count (accepted 304, 433, 665, 608,
  880). The images of gl-041 (turn 2, mirror) have an equal key, a new fingerprint and give `duplicate` in band index
  2 and, judged with band index 2's shape, `untaught` in band index 1 (with that band's own shape `outOfBand`).
- **Differences found, none in a draw:** (1) the model has no `uncertified` and no `overBudget` check; the shared
  acceptance has both, and neither can fire here (every solved answer is certified; budgets are at most 8). (2) The
  model searches the authored recipes from k = 0; Swift runs the stored k once. (3) The discovered-state counts are
  defined differently (D6).

## D1 — The lift `HexSymmetry`

- **Decision:** adopt R03-G24-03's drafted API unchanged (nine declarations). It serves both games: Snowflake Foundry
  permutes its bounds with it, Geode Locksmith maps its cut through `formImage`.
- **Alternative:** a smaller API of seven declarations with a normal index in place of `inverse`, `directionIndex`
  and `formImage` (prototyped first; rejected: the lift would then hold a table of six normals that both games also
  hold, and the two plans would disagree).
- **Both branches** are planned (contract [hex-symmetry.md](contracts/hex-symmetry.md) §Which branch runs).

## D2 — The counter stays on the committed kernel

- **Decision:** `openings` judges each state with `keyCells` and `judgement`, as FR-R03G2503-004 says.
- **Cost:** the whole catalog compiles in 7.8 … 19.2 s in Swift debug (D7) and 0.47 s in release. Nothing needs a
  second, faster kernel.
- **Alternative:** placing each ring once per turn and filtering by the cut (rejected: a second judgement to prove
  equal, for a saving no test needs). It is the first step if D7's ranges ever pass 10 s.

## D3 — No level at the hidden state

`GeodeLocksmithLevel.init` refuses a solved start, so the counter, the repair and the start draw work on `GeodeDraft`.
The level is built once, at the drawn start, id "gl-key", budget 40; `rebuilt` gives the stored id and budget.
Alternative: a level with an arbitrary other start (rejected: the free start would have to be proven unsolved first).

## D4 — Key and seen set

The key takes the target state, which only the entry stores: `geometryKey(_:target:)`. The seen set holds the key and
the "gl-key" fingerprint of every accepted level of the band; `joinBands` compares keys across bands, which is enough
(equal fingerprints mean one level, a unique level has one target, so the keys are equal too); the decoder
compares both. The key's text uses the model's field names, so a key can be compared with the model's by hand.

## D5 — RECORD pin

As R03-G21-03 research D9: `pinnedDigest` starts as "RECORD" and is read through a helper that prints and never
fails; two runs on one tree must agree; the lead writes the value; the pin-set suite fails while a pin reads "RECORD"
and is skipped only in the RECORD runs. During those runs the model's digest is only printed beside the measured one;
after the pin the pin-set suite also fails when the pin differs from the model's digest.

## D6 — Proofs and oracles (measured, serial, debug)

| Band | Proof s | Oracle s | `breadthFirst` explored | `certify` explored |
|---|---|---|---|---|
| 1 | 0.05 … 0.24 | 0.11 … 0.25 | 33 | 41 |
| 2 | 0.05 … 0.18 | 0.13 … 0.26 | 106 | 124 |
| 3 | 0.04 … 0.09 | 0.14 … 0.34 | 203 | 278 |
| 4 | 0.07 … 0.20 | 1.41 … 3.25 | 1,253 | 1,419 |
| 5 | 0.08 … 0.12 | 2.41 … 3.92 | 2,589 | 2,633 |

Proof = solve, `verifyCertificate` to 1, `verify`; oracle = `plainCount`, `breadthFirst`, `certify`. All 100 levels
passed. **Decision:** one case per band; the longest is about 12 s under the parallel runner's factor of 3. Tests
assert the depth, never an explored count from the model: its breadth-first search counts to the goal's expansion
(at most 4,147), the shared search to its discovery.

## D7 — Recompile ranges (measured, serial, debug)

| Band | Compile s (three runs) | Attempts (generated) |
|---|---|---|
| 1 | 0.45 … 1.16 | 50 |
| 2 | 0.46 … 1.26 | 45 |
| 3 | 0.34 … 0.86 | 24 |
| 4 | 3.24 … 8.56 | 25 |
| 5 | 3.31 … 7.35 | 20 |

- **Finding:** an attempt in bands 4 and 5 costs about 0.12 … 0.16 s (two counts when a ring is locked), so cost
  follows attempts, not slots; the dearest slot took 0.40 s.
- **Decision:** seven cases: bands 1 … 3 whole; bands 4 and 5 each {authored 0, authored 1, slots 2 … 10} and
  {slots 11 … 19}. Slots go through `compileSlot`, authored positions through `checkAuthored` and `entry`. Each case is
  about half a band: 1.6 … 4.3 s serial, at most about 13 s in parallel. A whole band would
  have passed 10 s serial on a slightly busier machine (8.56 s measured).
- `recompile-measure` repeats the measurement on the installed code before the table is final; a case over 10 s serial
  is split, none merged.

## D8 — The probe

- **CI mode:** attempts 0 … 99 for bands 1 … 3 (1.0 … 1.9 s each) and 0 … 39 for bands 4 and 5 (100 attempts took
  12.2 … 16.7 s and 16.0 … 17.9 s, so 40 take about 5 … 7 s). Asserted: attempts = accepted + rejections, only named
  reasons, no guard reason. Accepted counts are printed, not asserted.
- **Full mode (`VC_PROBE_FULL=1`):** 1,000 attempts per band in release configuration (18.4 s measured for all five);
  debug would take about 5 minutes. It asserts its counts equal to the model's row (spec §Band shapes grounding).
  Measured again at analyze: 0.8, 0.9, 1.1, 8.1 and 9.6 s of CPU per band, all counts equal, so no case is split.
- **Write mode (`VC_WRITE_CURRICULUM=1`):** compiles, writes, prints the digest and the seconds per band. A tool run,
  never part of a host, simulator or CI pass; it returns at once without the variable.
- **Compile-time probe:** `probeCompileTimeOfTheCatalog` prints the seconds of one whole compile; the `compile-time`
  row runs it in release (0.47 s measured in scratch), which bounds a later on-device recompile by arithmetic. The
  app never compiles the catalog; it loads the resource. In debug runs the test returns after printing that it is a
  release probe, so it adds no CI time.

## D9 — CI group

Group a's last mirror is 335.4 s (`R03-G25-02.ci-mirror-a`), without any of the three curricula. This gate adds about
35 … 60 s of serial CPU (recompile 8 … 19, proofs and oracles 4 … 9, probe 14 … 18, compiler tests about 10,
estimate), so about 10 … 40 s of wall time: 345 … 375 s alone. Aurora Geode's and Snowflake Foundry's curricula come on
top when installed. The move rule is in plan §CI.

## D10 — Variety and notes

`LevelVarietyPlanner.planCurriculum` with scope "r03-g25", the palettes and ranges of clarify Q5. The notes of spec
§Authored levels and the variety names are final since the checklist step (gl-082's note was corrected there); a later
wording change is a resource change.

## D11 — Simulator route

Test runs started from the repository under the Documents folder hang since 2026-12-26 (the runner blocks in
`open()`), so the one pass runs from a `git archive` export (plan §Simulator matrix). iOS 26.5 is left to
X-R03-G25 (plan open point O1).

## Contract compile (scratch)

`swift build --build-tests` of the reduced package (contract types, working compiler prototype, stub codec, the
lift): exit 0. The committed 120 tests pass beside it. Type-check scan at 100 ms: only the known `Matrix.swift:125`
warning of VisualCoreMath, none in a new file. Declarations: Geode Locksmith 131 → 198, VisualCoreMath +9, 0
undocumented. The codec (`encoded`, `decode`) was a stub at plan; the analyze step replaced it (below).

## Analyze compile (scratch, 2026-12-26)

The full internal surface of [contracts/compiler.md](contracts/compiler.md), with real bodies, real calls to every
shared helper and R03-G24-03's `HexSymmetry` text copied unchanged, built in debug and in release outside the
repository. It is no evidence for a gate and is not handed over. The machine was heavily loaded, so times are CPU
seconds.

| Fact | Result |
|---|---|
| Catalog digest, attempts, rejections | `e18d068d…`; 50, 45, 24, 25, 20; ambiguous 55, noStart 1, untaught 18 |
| Declarations | 131 → 198, 0 undocumented |
| Resource | 78,021 bytes; decoded and encoded again to the same bytes |
| Whole compile | 9.2 s debug, 0.55 s release |
| `load()` of 100 entries | 0.17 s debug, 0.03 s release, so the fallback is not expected |
| Recompile | 100 of 100 entries byte-equal, authored ones through `checkAuthored` and `entry` |
| Tampers | 34 of 34 refused with the stated error; without `isProven` exactly 23, 24 and 32 pass |
| Counter against the plain oracle | equal on 45, 45, 45, 16 and 16 drafts with the carrier of contract §Counter |
| Drafts, repairs, CI and full probe counts, copies of gl-041, refused recipes, unfillable band | equal to tasks.md |

One contract statement failed: `StoredJSONValue` holds no fraction, so it cannot read a whole stored catalog
(contracts/catalog-resource.md §Tamper tree).
