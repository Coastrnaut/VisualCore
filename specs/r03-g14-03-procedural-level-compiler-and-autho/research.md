# Research: R03-G14-03 — Surface Sonata curriculum

All facts were checked read-only at commit 84e0ba440 and on the specify-time exact model of the committed R03-G14-01
rules and R03-G14-02 solver (lead scratchpad `g1403/`, kept in `.autonomy/private/lead-scripts/g1403/`: `model.py`,
`gen.py`, `cx*.py`, `auth.py`, `out0` … `out4.txt`). Model figures are labelled as model; the Swift figures are
recorded in §Tuning after the probe test runs.

## D1 — The rest map

- **Decision:** `CyclicProfile.rests(_:)` in `VisualCoreMath/CyclicProfile+Rests.swift` (spec clarify Q1).
- **Rationale:** the bead draw, the repair and the counterexample tests all compare rest maps; every later
  rolling-bead-on-a-ring game would copy the loop. It is defined through the committed `descent`, so it cannot drift.
- **Alternatives:** a game-private loop (rejected, reuse ruling); `[CyclicDescent]` (rejected: callers need rests).

## D2 — The generator

As spec clarification 2, steps 1 … 8. Model effects (spec grounding): distinct turnable amplitudes remove every twin
(`twin` 0 in 3,070 band 3 … 5 attempts); the constructive bead draw replaced 3,521 rejected free draws of 4,950 in
band 4 by 327 `crowded`; the aimed repair fixes the drafts whose competitor differs at some bead and leaves the hidden
targets (most of `ambiguous`).

## D3 — The screen as the repair probe

- **Decision:** the probe of `CurriculumRepair.repaired` is `screen`: enumerate the 48^m turnable settings in the
  solver's entry order (patch-major, frequency before phase, last entry fastest) and stop at the first solving setting
  other than the target. None → `settled`; one → `ambiguous(goal: target indices, solutions: [its indices])`, so
  `CurriculumDraw.competitor` returns it. Before the screen the target must solve (`targetFails`).
- **Rationale:** a three-patch solve with its certificate costs about 2.5 s in the debug test build (R03-G14-02
  §Tuning) and the model needs about 57 band-5 attempts per accepted level, most of them ambiguous; the solver-based
  probe of R03-G13-03 would cost about 40 minutes for band 5. The screen uses per-patch height tables
  (table[f − 1][p][x] = amplitude · C[(f · x + 2p) mod 24]) plus the pinned patches' sum, so one setting costs 24
  additions per patch and the descents of its beads, with early exit at the first bead outside its cradle; an
  ambiguous draft usually stops early. Acceptance still rests on the solver (FR-R03G1403-005, -006); the screen is
  never trusted to accept.
- **Alternatives:** the solver as the probe (correct, too slow for band 5); a uniqueness test by rest maps alone
  (finds hidden targets but not the other competitors); compiling in release mode (CI and the simulators run debug
  test builds).
- **Check:** the tests compare `screen == nil` with the solver's `solutionCount == 1` on every catalog level, the 3
  counterexamples and 40 generated drafts per turnable count.

## D4 — The geometry key

As spec clarify Q3: 2 images, sorted patches, beads as [start, cradleStart, cradleLength] sorted;
`CanonicalJSON.leastFingerprint`. Exact under the reflection and patch order (model: counterexample 2 and 40 random
reflected-and-permuted copies keep the solution count and moves).

## D5 — Splitting band 5's recompilation

- **Decision:** expose one position of the shared filler as `CurriculumBandFiller.fillOne` and make `fill` call it;
  store each generated entry's `slot` (its filler position) and `attempt`; the resource test recompiles band 5 one
  slot per parameterized case with the seen set of the authored levels and the stored generated entries of earlier
  slots, and requires the stored entry byte for byte. Bands 1 … 4 recompile in one case each through `compileBand`.
- **Rationale:** the filler's slot k depends on the earlier slots only through the seen set, which the stored entries
  give; Swift Testing runs parameterized arguments in parallel, so 18 slots share the machine's cores. A full band-5
  `compileBand` still runs in the probe test (not in `SurfaceSonataCoreTests` on CI) as the end-to-end proof.
- **Alternatives:** one band-5 case (a single serial case far over 30 s on CI's slower runners); checking only the
  accepted attempt (skips the proof that earlier attempts were rejected); copying the filler loop into the game
  (rejected, reuse ruling).

## D6 — Authored recipes

Spec clarify Q5's 10 recipes, found by `g1403/auth.py` with the band's generator (the band-1 seeds 140301 …,
attempts 8 … 431) and checked on the model: unique, certified, the stated moves, a contrast, ideas within the band's
and earlier ones. They are written as fixed recipes; the Swift compiler's authored check is the evidence.

## D7 — Attempts and the manifest

Attempts 2,000 per level in every band (model maximum per level well under 400); the lead may lower or raise them
after the probe (§Tuning), never the shapes' ranges.

## Tuning

Probe test (T-R03G1403-013, check `probe`, 2026-12-25, host debug build): the compiler's own candidate step per
standard shape until 20 acceptances, empty seen set.

| Band | Attempts | Rejections | Moves (median) | Repairs median/max | Work max | Certificate max | Seconds |
|---|---|---|---|---|---|---|---|
| single-voice | 31 | ambiguous 5, untaught 6 | 2–4 (3) | 1/1 | 53 | 48 | 0.04 |
| held-note | 69 | ambiguous 43, crowded 5, untaught 1 | 3–6 (5) | 0/0 | 53 | 48 | 0.05 |
| duet | 320 | ambiguous 264, crowded 12, untaught 24 | 5–9 (8) | 1/2 | 2,549 | 2,304 | 4.05 |
| wide-chord | 939 | ambiguous 660, crowded 188, untaught 71 | 7–12 (10) | 1/3 | 2,549 | 2,304 | 9.35 |
| full-sonata | 1,696 | ambiguous 1,376, crowded 300 | 10–16 (13) | 1/1 | 122,357 | 110,592 | 168.99 |

- Every band fills inside its 2,000 attempts with room to spare, so no shape is narrowed.
- The model predicted medians 3, 5, 7, 9, 13 and about 57 band-5 attempts per level; the Swift probe draws from
  another seed (manifest seed ^ band constant) and finds 3, 5, 8, 10, 13 and about 85. The figures are statistics of
  different draws, not a contradiction; the stored catalog is the compiler's own.
- Band 5 costs about 8.5 s per accepted level in the debug build (the three-patch solve and certificate of every
  screened draft dominate), so one band-5 slot case is about 8.5 s on average; the slot split keeps each case well
  under the 540 s run limit.

Stored catalog (T-R03G1403-028, check `resource-write`, 2026-12-25): `SurfaceSonataCompiler.compile` of the standard
manifest took 197 s in the host debug build and wrote 100 entries, 66,384 bytes (under 1 MB), digest
`d05ff991deb2755fad34597d01aeb3efead7a09fabb889579a9ed2b188601147` (pinned in the curriculum tests).

| Band | Generated attempts (Σ / max per slot) | Moves (median) | Repairs max |
|---|---|---|---|
| single-voice | 13 / 4 | 2–4 (3) | 1 |
| held-note | 70 / 22 | 3–6 (5) | 0 |
| duet | 531 / 88 | 5–9 (7) | 2 |
| wide-chord | 1,002 / 259 | 7–12 (8) | 2 |
| full-sonata | 1,895 / 381 | 10–15 (12) | 1 |

- Stored rejection totals: ambiguous 2,787, crowded 604, untaught 119, noCandidate 1 (Σ 3,511 = Σ attempts).
- The generated medians rise strictly (3, 5, 7, 8, 12); no band was exhausted, so no limit was tuned and no band
  narrowed.
- `host-core-r2`: 152 tests in 9 suites, 63 s; the slowest band-5 slot case (slot 12, attempt 381) took 36.0 s under
  parallel load, over the 30 s case limit. No attempt limit or band change helps a slot that accepts at attempt 381,
  so the screen was made cheaper instead (the checks unchanged): it keeps prefix sums of the pinned and outer
  turnable patches and recomputes only from the lowest changed odometer position. `probe-r2` gives the same
  acceptances and figures with band 5 in 76.44 s instead of 168.99 s.
- `host-core-r3` (same pinned digest): 152 tests, 37 s; slowest slot cases 23.7 s (slot 12), 19.2 s (slot 15),
  18.7 s (slot 17), all under 30 s with the 18 cases running in parallel.
- Type-check scan (`type-check-scan`, `-warn-long-expression-type-checking=100`, every ExperiencesRound03 target and
  test): no expression of the new compiler, curriculum, authored or test files exceeds 100 ms; the only warning is
  the existing `VisualCoreMath/Matrix.swift:125` (684 ms), outside this feature.
