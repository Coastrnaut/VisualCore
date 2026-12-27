# Research: R03-G23-03 — Aurora Geode curriculum

Measured 2026-12-26 on the lead's Mac (18 cores), debug build, `--no-parallel`, in a scratch copy of `Packages` made by
`git archive HEAD` with a prototype of the compiler. D0 … D10 are that prototype's figures unless a check is named; the
installed code's are in §Measurements at implement. The model is the specify model,
rerun; `direct.py` beside it is this plan's only extension and is outside the prediction digest.

## D0. The model reproduces, and Swift equals it

- `run_all.py`: 14.2 s; prediction digest `e26f3115799714682ebbeca51e489804cc0eecea4871f1de4edee6ffe0476d22` and catalog
  digest `264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455`, both as specified.
- `probe.py 1000`: accepted 92, 57, 99, 38, 14, as the spec. The probe seed is `derive(0x2303 ^ band, k)` with the band
  **0-based** (R03-G21-03 used 1-based bands; the test must not copy that).
- The Swift prototype: the same catalog digest on its first complete run and again on the second; the same attempts per
  band (236, 309, 197, 872, 2,482), rejection counts, slots and attempt indices; 100 distinct keys.

A Python model and a Swift program written from it agree on every level, so the draw order in
contracts/compiler.md is complete. The installed code reproduced the digest, the attempts, the rejections and every slot
index (`resource-write`).

## D1. Cost of the compile

| Band | Attempts | Counter calls | `exits` calls | Most candidates | Solves | Solver work | Seconds |
|---|---|---|---|---|---|---|---|
| 1 | 236 | 238 | 37,144 | 48 | 25 | 3,149 | 0.37 |
| 2 | 309 | 621 | 77,584 | 83 | 21 | 5,776 | 0.79 |
| 3 | 197 | 383 | 72,200 | 81 | 24 | 31,289 | 3.34 |
| 4 | 872 | 1,469 | 182,688 | 109 | 20 | 43,656 | 5.42 |
| 5 | 2,482 | 4,913 | 1,134,480 | 192 | 20 | 175,255 | 26.05 |
| All | 4,096 | 7,624 | 1,504,096 | 192 | 110 | 259,125 | 35.97 |

A first run gave 0.35, 0.76, 3.39, 5.21 and 25.01 s, so figures repeat within about 6 %. **Decision**: the counter is
the repair probe (clarify Q3). **Rejected**: the solver as the probe, 31,967,970 nodes in band 5 alone.

The counter equalled the solver's count (placements · f!) on 110 of 110 solves.

## D2. Eight rays per point

The model reads three `exits` per aim, 24 calls per point. The three bands of aim a are the directions a − 1, a, a + 1,
so eight calls per point give every fan. **Decision**: compute the eight rays once and compose. The result is
identical (same digest) for a third of the calls. **Rejected**: a private exit test; the counter reads only the public
`exits`, so there is one judgement path.

## D3. The carrier level

`AuroraGeodeCrystal.interior` takes a level, and a level needs a source at an interior point before any is drawn. The
model used an unchecked shell with a source at (1, 1). In Swift `AuroraGeodeLevel.init` would refuse that point where
the south-west cut is 2 (checked: 5 × 4 with cuts 0, 0, 2, 2). **Decision**: one source at (width / 2, height / 2),
integer division. For cuts at most min(w, h) − 2 the centre is strictly inside: a cut c removes points within c of its
corner along both axes together, and the centre's two distances to any corner sum to at least floor(w / 2) +
floor(h / 2) ≥ min(w, h) − 1 > c for the south-west corner, the closest case. Checked in Swift over every width and
height 4 … 10 and all 21,412 cut sets that leave every side at least 1 long: none refused. A refusal of the carrier
therefore means exactly "a side is too short", the rejection `shape`.

## D4. Recipes hold k

The specify model searched k = 0, 1, … for each recipe; the spec's "137 solver runs, 309,127 work" include those
searches. The compiler checks only the stored k. `direct.py` repeats the model that way: the same catalog digest, 110
solver runs, 259,125 work, 7,624 counter calls, equal to Swift. **Decision**: amend the spec's figures (plan A4).

## D5. The goal cap

`repeatGoal` needs a count, not membership. The model kept marked strings in the seen set. The shared helpers define the
seen set as keys and fingerprints, and `joinBands` compares it across bands. **Decision**: a `[String: Int]` captured by
the band's closures; `compileSlot` takes it as `goals`. Order of refusals: `untaught`, `duplicate`, `repeatGoal`. The
cap counts authored levels too.

Key texts: `CanonicalJSON.leastFingerprint` hashes canonical JSON without a trailing LF while `level.fingerprint`
includes it, so key strings differ from the model's. The classes are equal (same rejections, 100 distinct keys). No
test may compare a key string with a model value; the sort uses `level.fingerprint`.

Symmetry check in Swift on ag-062: all eight images with sources relabeled 2, 0, 1 give the same geometry key and goal
key, with eight different fingerprints.

## D6. What `certify` can show

`PuzzleValidator.certify` with uniqueness `.goal` requires exactly one solved state within `maxLength`. With two free
sources the swapped setting also solves; at `maxLength` = moves it is found on 6 of 28 such levels, and `.goal` then
answers `notUnique`. Measured by both programs:

| Free sources | Levels | Solved states within the moves |
|---|---|---|
| 1 | 72 | 1 on 72 |
| 2 | 28 | 1 on 22; 2 on 6 (ag-074, ag-076, ag-091, ag-096, ag-097, ag-100) |

**Decision**: uniqueness `.none`, `minLength` 1, `maxLength` = moves, `maxBranching` 32 (two free sources offer at most
2 · (7 turns + 8 steps) = 30 moves), `nodeBudget` `FairnessBudget.maxNodes`; assert `valid`, `shortest` = moves and the
solved-state counts above. It explores the whole depth, at most 26,812 states (ag-091, model), and keeps each state's
move list (spec §Nonfunctional guardrails, memory). On all 100 levels `shortest` equalled the moves. **Rejected**:
`.goal` (refuses six correct levels); a depth large enough to find both settings (no bound on cost).

## D7. Sizes of the test cases

Seconds of the band-5 slots 2 … 19 (slot 2 includes the two authored levels): 3.32, 0.47, 1.32, 0.57, 0.93, 3.95, 1.35,
1.17, 0.20, 0.31, 1.39, 0.87, 0.87, 2.82, 1.45, 4.46, 0.39, 0.21; attempts used: 13, 122, 126, 157, 274, 81, 199, 340,
49, 85, 171, 44, 71, 78, 416, 97, 99, 42. Cost follows solver work, not attempts.

Proofs of the stored levels (`solve`, `verify`, `verifyCertificate`) take 0.25, 0.58, 5.18, 7.18 and 27.79 s by band,
41.0 s in all; the largest single levels are ag-091 7.1 s, ag-088 6.3 s, ag-085 3.8 s. The oracles take:

| Band | `certify` | Plain breadth-first | Plain count |
|---|---|---|---|
| 1 | 0.01 | 0.00 | 0.00 |
| 2 | 0.04 | 0.00 | 0.06 |
| 3 | 0.89 | 0.09 | 1.47 |
| 4 | 2.79 | 0.39 | 1.28 |
| 5 | 13.58 | 2.17 | 4.71 |

**Decision**: the two tables in plan.md §Proof and recompile ranges. No serial case is above 8.6 s here. On the
installed code the oracle case of places 11 … 19 took 12.9 s, so `ProofRange` has nine cases (§Measurements at
implement).

## D8. Declarations and type checking

The scratch contract (bodies of the decoder and entry builders stubbed) adds 68 public declarations, 140 → 208. A build
with `-warn-long-expression-type-checking=100` named no expression in the new files; the only warning was the existing
`Matrix.swift:125` of VisualCoreMath (491 ms). Installed: 208 declarations (`documented-decls`); the scan: after
type-check-scan.

## D9. RECORD rule

A non-failing helper prints `PROBE curriculum-digest` and compares only when the pin is not "RECORD"
(`TimeLockLabyrinthCurriculumTests.checkDigestPin` is the pattern; it is a test helper of another target, so the few
lines are written again in the game's tests, as each curriculum does). `AuroraGeodeCurriculumPinSetTests` fails while
the pin reads "RECORD" or differs from the model's digest, and is skipped in the two recording runs.

## D10. Analyze step: a complete scratch implementation (2026-12-26)

The two Swift blocks of the contracts were compiled in an export of `2f7b9db3f` with full bodies: compiler, manifest
checks, notes, encoder, decoder and variety. Debug build, serial, machine load 13 … 28. Its results
were predictions; the installed files are the agents', retested by the lead.

- The whole compile gave the model's digest `264830f1…`, attempts 236, 309, 197, 872, 2,482, solves 25, 21, 24, 20,
  20, work 259,125, 1,504,096 `exits` calls, the rejection sums of the spec and 110 agreements, in 43.9 s.
- The resource has 72,253 bytes; decoding and encoding it again gives the same bytes.
- `decode` of all 100 entries took 0.34 s, 0.30 s of it for the geometry keys of S16; the equality test of the load
  fallback took 0.004 s. The budget of 1.0 s has a margin of about three.
- The 35 tampers were each refused at their named step.
- Every slot of band indices 0 and 1, recompiled through `authoredSlots`, `compileSlot` and `placed`, equalled its
  stored bytes (25 and 21 solves).
- Counter against solver: the 24 small levels in 1.0 s (0 … 4 placements), 20 accepted drafts of the band indices 0,
  1 and 2 in 0.4, 0.6 and 4.0 s. Counter against the plain count: 30 drafts in 1.4 s, 27 of them with more than one
  placement, at most 188.
- The full probe: 1.9, 4.2, 19.3, 10.6 and 11.5 s by band. **Decision**: ten range cases, the longest 8.0 s
  (contracts/compiler.md §Fixtures). **Rejected**: one case per band (three pass 10 s); fewer attempts (the spec's
  grounding is 1,000 per band).
- Counterexamples 2a, 2b, 3a and 3b, the five first drafts with their draws, the ag-062 copies, the unfillable band,
  both refused recipes and the seed + 1 case gave the values of contracts/compiler.md §Fixtures.

## Measurements at implement

From the run-check records of 2026-12-26 (host, debug builds; "elapsed" is `elapsed_seconds`, with the build). The full
list is quickstart §Measured values. The committed sources are those of `7498771c0`.

**Whole compile (`resource-write`)**: digest `264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455`, equal
to the model's, 72,253 bytes.

| Band | Attempts | `exits` calls | Solves (all agree) | Solver work | Seconds | Prototype (D1) |
|---|---|---|---|---|---|---|
| 1 | 236 | 37,144 | 25 | 3,149 | 0.47 | 0.37 |
| 2 | 309 | 77,584 | 21 | 5,776 | 0.99 | 0.79 |
| 3 | 197 | 72,200 | 24 | 31,289 | 3.79 | 3.34 |
| 4 | 872 | 182,688 | 20 | 43,656 | 5.88 | 5.42 |
| 5 | 2,482 | 1,134,480 | 20 | 175,255 | 26.57 | 26.05 |
| All | 4,096 | 1,504,096 | 110 | 259,125 | 37.70 | 35.97 |

Every count equals D1. `probe-full` compiled the catalog beside the ten probe cases and gave the same counts; its
seconds (2.55, 5.78, 20.14, 19.96, 57.13) are those of a parallel run. The number of counter calls and the largest
candidate count are not printed by any check: not measured on the installed code.

**Load (`load-measure`)**: 0.335 s for 100 entries, serial, against the budget of 1.0 s; the fallback was not taken.
Inside parallel runs the same line read 1.196 s (`host-core`), 1.207 s (`host-core-r2`), 0.416 s (`host-core-r3`) and
0.495 s (`pin`). Those are not the budget's figure, which is defined for a serial run.

**Recompile cases (`recompile-measure`)**: 0.64, 1.20, 4.00, 6.80, 6.83, 7.42, 8.03 and 5.33 s; no split.

**Proof and oracle cases, serial seconds:**

| Band index, places | Proof, first run | Proof, `-r2` | Oracle, first run | Oracle, `-r2` |
|---|---|---|---|---|
| 0, 0 … 19 | 0.56 | 0.84 | 0.03 | 0.02 |
| 1, 0 … 19 | 0.59 | 1.13 | 0.12 | 0.12 |
| 2, 0 … 19 | 5.18 | 8.69 | 2.54 | 3.27 |
| 3, 0 … 19 | 6.48 | 8.28 | 4.15 | 7.55 |
| 4, 0 … 4 | 6.99 | 8.12 | 5.01 | 6.31 |
| 4, 5 … 9 | 6.56 | 6.71 | 3.07 | 3.40 |
| 4, 10 | 7.18 | 7.37 | 3.61 | 3.65 |
| 4, 11 … 19 | 6.96 | — | 12.95 | — |
| 4, 11 … 14 | — | 2.07 | — | 2.56 |
| 4, 15 … 19 | — | 4.87 | — | 5.62 |

The first run is `proof-measure`, `-r2` is `proof-measure-r2`. The longest case after the split is the proof of band
index 2 with 8.69 s. The two halves of the split oracle case together took 8.18 s, near D7's 8.6 s, while the unsplit
case had taken 12.95 s; and the unchanged case "2, 0 … 19" went from 5.18 to 8.69 s. So single serial figures vary by
more than half between runs on this machine. The split stays: it leaves room below 10 s.

**Parallel runner.** In the three whole-target runs three printed cases passed 30 s: recompile slots 12 … 16 (31.87 s)
and 7 … 11 (30.02 s) of band index 4 in `host-core`, and the proof of band index 4, places 0 … 4 (30.40 s) in
`host-core-r2`. In `host-core-r3` the longest was 29.55 s. The factor against the serial figures is about 4 for these
cases, not the 3 taken from R03-G20-03. Nothing is asserted on time.

**Counts.** 66 new tests in 6 suites (compiler 31, curriculum 23, probe 5, oracle 4, recompile 2, pin set 1) beside the
110 old ones in 9: 176 in 15 (`host-core-r3`). `round03-curricula`: 23 suites, 560 tests, 365.8 s elapsed. Declarations
208, 0 undocumented (`documented-decls`); shared baseline 6,571 (`api-baseline`).

**Still open**

- Long type checks: after type-check-scan. Release seconds: after compile-time.
- A second whole compile: after resource-write-r2, after resource-equal. No shared change: after vc-unchanged.
- The iOS 27.2 run through `<export>`: after core-27; iOS 26.5: after X-R03-G23.
- The group-a mirror with the new tests: after ci-mirror-a.
- Script tests, CI read, catalog: after script-tests, after ci-read, after catalog.
- Serial seconds of the ten full-probe cases on the installed code: not measured (the probe prints none).
