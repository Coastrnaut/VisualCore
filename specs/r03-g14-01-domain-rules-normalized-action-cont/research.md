# Research: R03-G14-01 — Surface Sonata domain rules

All findings were read in committed code on 2026-12-22.

## S1 — Copy check: the summed table profile

- **Decision:** lift `CyclicProfile.harmonicSum(table:amplitudes:frequencies:offsets:)` into `VisualCoreMath`, as an
  extension in its own file (`CyclicProfile+Harmonics.swift`): value x (x in 0 ..< n, n = `table.count`) is
  Σ aᵢ · table[`RingTurns.wrapped`(fᵢ · x + oᵢ, count: n)]; nil for an empty table, lists of unequal length or an
  overflow.
- **Rationale:** a search of the thirteen round-three cores and `Packages/VisualCore/Sources` for `cosineTable` found
  three game users. Polar Waveglass (`PolarWaveglassRim.radii`) sums amplitude · C[(petals · j − twist) mod 24] over
  its lenses; Sinewave Sculptor (`SinewaveSculptorLoop`) sums a · C[f · j + p] (its x coordinate; its y reads the
  same table a quarter turn later); Standing Wave Garden reads a 48-step table for a two-dimensional field. Surface
  Sonata's membrane Σ A · C[(f · x + 2φ) mod 24] would be the third copy of the one-dimensional sum. Polar Waveglass
  (offset −twist) and Sinewave Sculptor (offset p) are both this function. They keep their own loops in this feature:
  Polar Waveglass's package manifest hashes its files at R03-G09-10, and Sinewave Sculptor's gate R03-G11-01 is held
  on the owner's Developer Tools step; each adopts the shared sum in its next feature that touches those files, so no
  sealed gate reopens.
- **Alternatives:** a private sum in `SurfaceSonataMembrane` (the third copy); a two-dimensional sum (no second
  caller).

## S2 — Copy check: descent on a cyclic integer profile

- **Decision:** lift `CyclicProfile.descent(_:from:)` and `CyclicDescent` (path, rest, teeters) into `VisualCoreMath`
  (`CyclicProfile+Descent.swift`).
- **Rationale:** the same search for `steepest`, `downhill` and `descent` found one descent, `ErosionMask` in
  VisualCoreScenes, which flows water over an 8-neighbour grid by drop over distance; no code walks a ring downhill.
  The function is game-free (a marker on a closed integer profile, decisions 2 and 3 of the spec), it belongs beside
  `CyclicProfile.crests` and `sweep`, and the owner's 2026-12-03 ruling puts such helpers in VisualCore before a
  second game copies them. Rules: from x, with left = values[x − 1] and right = values[x + 1] (wrapped), move to the
  strictly lower neighbour, or to the lower of two lower neighbours; rest when neither is strictly lower; teeter (stop,
  `teeters` true) when both are lower by the same amount. Each step strictly lowers the value, so the path has at most
  n entries. nil for fewer than 3 values or a start outside 0 ..< n (with 1 or 2 values the two neighbours coincide).
- **Alternatives:** a private roll in the membrane file (a later rolling game would copy it); a grid descent shared
  with `ErosionMask` (different neighbourhood and a float drop).

## S3 — The membrane and its order

- **Decision:** heights = `harmonicSum(table: C, amplitudes:, frequencies:, offsets: 2 · phases)` with
  C = `CyclicProfile.cosineTable(steps: 24, scale: 16)`, the patches in stored order; each bead's roll =
  `descent(heights, from: bead)`, beads in stored order.
- **Rationale:** decision 1; integer sums do not depend on order, a fixed order only keeps one code path. The phase is
  in twelfths of a turn and the table in 24ths, hence the factor 2.

## S4 — Variables and the constraint form

- **Decision:** variables are the turnable patches in stored order; each domain is the 48 values 12 · (f − 1) + φ
  (f 1 … 4, φ 0 … 11). A prefix shorter than the variable count is never refuted; a full prefix is judged exactly
  (constraint 0 a teeter, 1 a bead outside its cradle, 2 a collision; the smallest violated constraint is reported).
- **Rationale:** every height depends on every patch, so an undecided patch can change every roll; a bound such as
  Polar Waveglass's interval bound would need a height interval at every sample and a descent over intervals, with
  little pruning at 48 values per patch. Plain enumeration is the source's "bounded integer-frequency enumeration":
  at most 48³ = 110,592 settings. The model's counts are in plan §Fail-closed paths.
- **Alternatives:** an interval bound on heights (complex, unsound if the descent is bounded wrongly); separate
  frequency and phase variables (two variables per patch, the same enumeration).

## S5 — Failure order of the judgement

- **Decision:** `impossible` first on a certified level; otherwise `solved` when no bead teeters, every bead rests in
  its cradle and no two beads rest on one sample; else `unsettled(teetering:outside:colliding:)`. A teetering bead is
  listed only as teetering (it has no rest); outside lists the other beads resting outside their cradles; colliding
  lists the non-teetering beads that share a rest with another non-teetering bead, whether inside or outside their
  cradles. All lists in bead order.
- **Rationale:** decisions 3 and 4; the judgement names every wrong bead, as the readout must for the renderer's
  marks. The model's outcome counts use exactly this rule (spec counterexample 2: the start lists both beads as
  outside and as colliding).

## S6 — Pins predicted before the first build

- **Decision:** an independent Python model (outside the repository) computed the table (equal to the committed
  table's comment), the fixture's 2,304 settings (all reachable), the one solution (patch 0 at frequency 4 phase 1,
  patch 1 at frequency 3 phase 2), the shortest witness of 4 steps reached by 12 shortest sequences, the farthest
  setting 18 steps away, the start judgement `unsettled(teetering: [], outside: [0], colliding: [])`, the outcome
  counts of the spec, the search counts of the plan and the three counterexamples as the spec writes them. The
  fingerprints, readout hash and judgement digest are predicted from the contract's canonical encoding before the
  first build and pinned after two agreeing host runs.
- **Rationale:** as at R03-G10-01 … R03-G13-01, a pin written before the first build is a prediction the build checks.

## S7 — CI

- **Decision:** add `SurfaceSonata` to round-three host group c
  (`PhasePrism|PolarWaveglass|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|SpectrumGarden`).
- **Rationale:** the core-only targets live there; R03-G13-01's local mirror of group c passed (8 runs).
- **Alternatives:** group a or b (scene suites); a new group (one more runner for one small target).

## S8 — Undo, redo, restart and the judgement digest

- **Decision:** `SnapshotHistory` for undo and redo (restart pushes a snapshot like any turn);
  `ReachableDigest.sha256(from:limit:line:successors:)` over the puzzle moves from the start setting, limit 4,096, the
  line being the setting and its judgement.
- **Rationale:** the committed shared pieces every round-three core since R03-G06 uses.

## S9 — Frequency stops in the puzzle moves

- **Decision:** `moves(in:)` lists, for each turnable patch in order, frequency +1, frequency −1, phase +1, phase −1,
  leaving out a frequency turn past 1 or 4; play refuses such a turn with `frequencyStop`.
- **Rationale:** clarification 4 (the frequency dial stops); the certifier's breadth-first search then sees exactly
  the moves a player can make, and the 4-step shortest witness of the fixture is measured over them.
