# Research: R03-G11-01 — Sinewave Sculptor domain rules

All findings were read in committed code on 2026-12-22.

## S1 — Copy check: an exact segment–box contact test

- **Decision:** lift `GridBox2` into `VisualCoreMath` (inclusive integer box; point containment, range overlap and
  exact segment contact); no adopter today besides this game.
- **Rationale:** a search of the ten round-three cores (Bessel Fountain, Color Alchemy Spires, Gradient Locksmith,
  Harmonic Archipelago, Harmonic Helix, Phase Prism, Polar Waveglass, Prism Symphony, Ripple Clockwork, Standing Wave
  Garden) and `Packages/VisualCore/Sources` on 2026-12-22 found no integer segment–box test:
  - `PolylineCourse` (`entry`, `firstContact`, `firstClose`) and `SegmentDistance` (`squared`, `verdict` with
    `ContactVerdict.uncertain`) judge `Double` distances from `Segment3` to spheres and capsules, as Harmonic Helix
    and Harmonic Archipelago need;
  - `Ray2.cast(against:)` intersects `Double` rays with `Segment2`;
  - `GridPoint` holds integer points and `roundedQuotient`, with no box.
  The test is game-free (does the segment between two integer points meet an inclusive integer box) and every later
  path game with forbidden regions would otherwise copy it; the owner's 2026-12-03 ruling puts such logic in
  VisualCore.
- **Alternatives:** keep it in `SinewaveSculptorLoop` (a later copy); a `Double` capsule through `SegmentDistance`
  (needs a tolerance and an `uncertain` verdict, and an axis-aligned box is not a capsule); sampling the segment at
  sub-steps (misses corner cuts; counterexample 2's edge 13 shows the exact test is needed).
- **Method:** reject when the segment's bounding box misses the box; otherwise the segment meets the box unless all
  four corners lie strictly on one side of the segment's line (cross products all > 0 or all < 0). For a degenerate
  segment (both ends equal) the cross products are all 0, so the bounding-box test alone decides, which is point
  containment. This is the method the specify step's independent model used.

## S2 — Copy check: an in-order match on a cycle

- **Decision:** lift `CyclicOrder.match(count:targets:meets:)` into `VisualCoreMath`.
- **Rationale:** no committed core matches ordered targets on a cycle: Ripple Clockwork's nodes are met at given
  ticks, Harmonic Helix's rings in order along an open path from its start, Polar Waveglass judges crests at spokes.
  The match is game-free (n samples on a cycle, k ordered targets, a predicate) and both the exact judgement and the
  prefix form use it with different predicates, so the kernel would otherwise hold two copies.
- **Method:** for each start s = 0 … n − 1 in order, walk t = 0 … n − 1 and advance the target index when sample
  (s + t) mod n meets the current target; the first start that reaches k targets is returned with the samples it used;
  otherwise the result is the largest count reached. Greedy earliest matching is optimal for a subsequence match, so
  a start meets the targets exactly when the greedy walk does. Cost at most n² predicate calls (576 for n = 24).
- **Alternatives:** a single walk over 2n samples (wrong: it can use one sample twice across the wrap); a dynamic
  program over (sample, target) (same answer, more code).

## S3 — The cosine table

- **Decision:** read `CyclicProfile.cosineTable(steps: 24, scale: 32)` directly; the sine of entry k is entry
  (k − 6) mod 24. `IntervalModes` is not used.
- **Rationale:** `IntervalModes.sineTable(halfTurnSteps:scale:)` samples standing modes on an interval and returns a
  2h-entry sine table; the loop needs a full-turn cosine at 24 steps, which is exactly the committed
  `CyclicProfile` table (bit-identical integer route from `HarmonicKernel.sinCos`). The 24 values are pinned in spec
  decision 2; the nearest entry of 32 · cos(k · 15°) to a rounding tie is 0.28 away.
- **Alternatives:** `IntervalModes.sineTable(halfTurnSteps: 12, scale: 32)` read a quarter turn later (same values,
  an extra indirection for no gain); a hand-typed table (no derivation).

## S4 — Prefix order and the prefix bound for the search

- **Decision:** variables are the adjustable dials in harmonic order, amplitude before phase (clarification 3).
  Undecided harmonics widen each sample to a reach box (plan §Fail-closed paths); the prefix is refuted on constraint
  0 when no start meets the windows in order over the boxes; a complete setting is judged exactly, with constraint 0
  for the windows and constraint 1 + v for void v, so `ProductSearch.run` counts only solving settings as solutions.
- **Rationale:** sound (every actual sample lies in its box, and greedy matching over supersets succeeds whenever it
  succeeds over the actual samples) and useful: on the fixture 636 of the 709 prefixes are refuted, and counterexample
  1 is refuted at the empty prefix (its reach of 64 cannot turn the loop around).
- **Alternatives:** judging only complete settings (no pruning; the solver of R03-G11-02 would enumerate everything);
  judging voids on prefixes through swept reach boxes (sound, but an edge's reach box is large and prunes little).

## S5 — Failure order of the judgement

- **Decision:** windows first (`missedWindow(window: best)`, where best is the most windows any start meets in order;
  the window index is that count), then voids in stored order and, for each, the first edge in sample order
  (`voidTouched(void:edge:)`).
- **Rationale:** spec decision 8. The specify step's model iterated edges before voids; that ordering is equal on
  every level with one void (the fixture and the counterexamples) but not in general, so the model was corrected on
  2026-12-22 to the spec's void-first order before predicting anything else.

## S6 — Pins predicted before the first build

- **Decision:** an independent Python model (outside the repository) computed: the fixture's 576 settings, its unique
  solution ((6,0),(1,0),(1,16)) reached in 4 moves with 12 shortest orderings, all 576 settings reachable from the
  start within 12 moves, the start judgement `missedWindow(window: 0)`, the outcome counts (574 missed window,
  1 void touched, 1 solved), the solution's window samples 1, 14 and 22 from start 0, and all three counterexamples
  as the spec writes them. The tests repeat these as independent evaluations; the fingerprints, readout hash and
  judgement digest are pinned after two agreeing host runs.
- **Rationale:** as at R03-G09-01 and R03-G10-01, a pin written before the first build is a prediction checked by the
  build, not a value copied from it.

## S7 — CI

- **Decision:** add `SinewaveSculptor` to round-three host group c (`PhasePrism|PolarWaveglass|StandingWaveGarden`,
  ci.yml line 299).
- **Rationale:** the core-only targets live there; R03-G10-01's local mirror of group c took 236 s.
- **Alternatives:** group a (carries four games with scene suites); a new group (one more runner for one small
  target).

## S8 — Undo, redo, restart and the judgement digest

- **Decision:** `SnapshotHistory` for undo and redo (restart pushes a snapshot like any step, as in Standing Wave
  Garden); `ReachableDigest.sha256(from:limit:line:successors:)` over the puzzle moves from the start setting, limit
  4,096, the line being the setting and its judgement.
- **Rationale:** both are the committed shared pieces every round-three core since R03-G06/R03-G07 uses.
