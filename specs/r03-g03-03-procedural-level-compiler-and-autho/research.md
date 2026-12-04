# Research: R03-G03-03 — Prism Symphony: procedural level compiler and authored curriculum

## §0 Audit of what exists (read-only, 2026-12-03)

- `PrismSymphonyLevel` ranges: prisms 1 … 24 (lists 1 … 11 strictly increasing transfers 1 … 11), 3 voices (source
  0 … 11, path 1 … 12, no prism twice on a path), junctions 1 … 6 (positions non-decreasing, the last at the path
  ends, kind and optional root), listed pairs 0 … 32 (different voices, not implied), budget 1 … 50.
- `PrismSymphonySolver.solve` returns the fewest-turn witness, `fewestSets`, `solvingSettings` over the whole space, a
  contrast and a certificate (nil past 65,536 entries); `PrismSymphonyReplay.verify` and `verifyCertificate` exist.
- `ChordKind` has six kinds with `steps(root:)` and `roots(sounding:)`; `HueStep` wraps Z_12.
- Ripple Clockwork's compiler holds the band loop (seeds, attempts, tally, exhausted, sort, duplicate keys) inline;
  Harmonic Helix's holds a similar loop with a different seed path. Neither is in VisualCore.

## D1 — The shared band filler

- **Decision:** `CurriculumBandFiller.fill` with a caller closure, generic over the accepted value; it reproduces
  Ripple's loop exactly: global index `band · perBand + position` for positions `authored ..< perBand`,
  `levelSeed = SeedDerivation.derive(seed, index: index)`, attempt `k` uses
  `SeededRandom(seed: SeedDerivation.derive(levelSeed, index: k))`, the first success ends the attempts, rejection
  reasons are counted per level and summed per band, an empty level throws `exhausted(band:level:rejections:)` with that
  level's counts, an accepted candidate's key and fingerprint join `seen`, and the result is sorted by
  `(order, fingerprint)`.
- **Rationale:** byte-identical adoption by Ripple proves the lift; the closure keeps all game types out of VisualCore.
- **Alternatives:** a protocol with associated types (more ceremony, same effect); lifting authored-level and entry
  handling too (needs game types; rejected in clarification 5).

## D2 — Constructive generation

- **Decision:** a recipe is drawn in this order from one `SeededRandom`:
  1. adjustable and fixed prism counts; each adjustable prism's list length from the shape;
  2. voice paths: every prism on one voice, `shared` prisms on two; each voice at least one prism; order drawn;
  3. junction positions: the last at the path ends, earlier ones strictly earlier on at least one voice and never
     later on any;
  4. target transfers and sources, junction by junction: for each voice, the segment of its path since the previous
     junction is "free" when it holds an unshared prism whose target transfer is not yet set; a free voice can reach
     any hue except its current one plus 0 (a transfer of 0 does not exist), a voice without a free segment has a
     fixed hue. The chord (kind among the band's taught kinds, root, assignment of the three chord tones to the
     voices) is drawn uniformly from those consistent with the fixed hues and reachable by the free ones; the free
     prism's target transfer is set to the needed shift and its other segment prisms' transfers are drawn first.
     Sources are drawn for junction 0 the same way (a source is always free);
  5. allowed lists: each adjustable prism's list contains its target transfer plus distinct other transfers drawn
     from 1 … 11, sorted; the target index is the transfer's place in the list;
  6. fixed roots for the shape's count of junctions (the chord's root), listed pairs for the shape's count (positions
     of different voices, not implied, whose target hues differ);
  7. start indices drawn per prism so that the fewest-turn distance lies in the band's range (at most 64 draws, else
     `noCandidate`).
- **Rationale:** every junction sounds by construction, so acceptance is limited by uniqueness, not by chance chords.
- **Alternatives:** pure rejection sampling (a random triple forms a major or minor set with probability about 0.11
  per junction, so four junctions would need thousands of attempts).

## D3 — Uniqueness repair

- **Decision:** after a first solve with `solvingSettings > 1`, the compiler takes the certificate's first solution
  other than the target and adds one constraint that the target satisfies and that solution breaks: a listed pair
  (positions of different voices, not implied, target hues differ, the other solution's hues equal) if the shape
  allows another pair, else a fixed root on a junction where the other solution sounds a different root, if the
  shape allows another root. At most 3 repairs, each followed by a solve; still ambiguous → `ambiguous`.
- **Rationale:** a deterministic, bounded way to cut extra solutions without new randomness.
- **Alternatives:** rejecting every ambiguous candidate (much lower acceptance in bands 3–5).

## D4 — Ordering, ids and digest

- **Decision:** as spec clarification 4; ids `ps-001` … `ps-100`; the digest line uses the final level's fingerprint.
  The geometry key uses id `ps-key` and start index 0 for every prism.
- **Rationale:** identical to Ripple's scheme, so the regression and progress tools treat both games alike.

## D5 — Stored resource

- **Decision:** `PrismCurriculum.encoded()` writes schema 1 with sorted keys, no whitespace and one LF; entries carry
  the level's stored form (R03-G03-01), target indices, turns, fewest sets, solving count, contrast, idea, note,
  palette and variety. `load()` reads `Bundle.module`, checks schema and digest, and refuses a mismatch.
- **Rationale:** the same rules as Ripple's resource; certificates are not stored (recomputed in tests).

## D6 — Test time

- **Decision:** the byte-for-byte recompile runs one band per test case (5 cases); brute force and `certify` on bands
  1–4; certificate re-check and witness replay on all 100. Each class measured on the host and kept under 30 s.

## D7 — Authored levels

- **Decision:** 10 fixed recipes (ideas per spec clarification 3), designed with a Python model of the judge in the
  scratchpad and confirmed by the Swift tests; each passes every acceptance check with turns 1 … 50 and its own slack.

## D8 — Variety

- **Decision:** `VarietySpec(scope: "r03-g03", palettes: ["prism", "opal", "nebula", "glacier", "sunset"], ranges:
  glow 0.6 … 1.0, hueShift −0.08 … 0.08, tubeScale 0.8 … 1.2)`; `LevelVarietyPlanner.plan` gets the level seeds
  `derive(seed, index: i)` for i in 0 ..< 100 and the bands `i / 20`. It is held as an internal static of
  `PrismSymphonyCompiler`.
- **Rationale:** R03-F07 variety is reused unchanged, as in R03-G02-03 D5. The palette names belong to the game.

## Tuning (T-R03G0303-011, 2026-12-03)

- **First full compile (standard manifest as planned):** no band exhausted, 336 rejections, band medians 2.5, 4.0,
  5.0, 6.5, 8.0 (strictly rising). Band 5 (lists of 5 or 6, up to 46,656 settings) took 49.6 s to compile on the
  host, above the 30 s class limit of D6.
- **Change:** band 5 draws lists of 5 only (at most 15,625 settings) and its turn range becomes 6 … 12 (the largest
  fewest-turn distance of six lists of 5). The checks are unchanged; the authored recipes are unchanged (recipe 9 keeps
  its 22,500 settings, within the certificate limit).
- **Result:** no band exhausted, 275 rejections, medians 2.5, 4.0, 5.0, 6.5, 9.0; band 5 compiles in 24.9 s and the
  whole Prism core suite in 26.8 s; resource 87,564 bytes; digest d6850559… equal on two host runs.
