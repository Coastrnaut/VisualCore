# Math audit for Round 3 (R03-F03)

**Date**: 2026-12-01 · **Gate**: R03-F03 · **Prior completions**: R02-F03
([feature 203](../../specs/203-numerical-foundations-and-deterministic-seeded-scene-time/spec.md)), R02-F23 and R02-F24 ·
**Specification**: [R03-F03](../../specs/r03-f03-mathematical-kernels-and-bounded-nu/spec.md)

**Verdict:** three kernels were genuinely missing and are now in VisualCoreMath; the other two Round 3 abstractions reuse
existing types. All new code is pure and deterministic, and the same committed hashes pass on the macOS host, the iOS
27.2 simulator and the iOS 26.5 simulator.

## Round 3 abstractions and what they use

| Abstraction (catalog `design.core_abstraction`) | Games | Uses |
|---|---|---|
| Harmonic field | the 12 Wave mathematics games (Harmonic Helix, Ripple Clockwork, Harmonic Archipelago, Bessel Fountain, Phase Prism, Polar Waveglass, Standing Wave Garden, Sinewave Sculptor, Surface Sonata, Interference Orchard, Wavefront Weaver, Moiré Observatory) | **new** `HarmonicKernel`, `HarmonicPath` (integer CORDIC, Q30); **new** `SegmentDistance`, `Segment3`, `ContactVerdict` (waypoints, forbidden volumes); existing `Vec3`, `StableHash` |
| Spectral constraint grid | the 7 Chromatic logic games (Prism Symphony, Color Alchemy Spires, Gradient Locksmith, Neon Mosaic Route, Spectrum Garden, Color Vaults, Photon Orchard) | reused: integer arithmetic modulo 12 for hue indices, `NumericHygiene.wrapped` for real values, `PuzzleGenerator`, `CertificateChecker` (R02-F23/F24); no new kernel |
| Fixed-step timeline | the 3 Temporal puzzles (Pendulum Timeglass, Time-Lock Labyrinth, Phase Garden) | reused: `FixedStepRunner`, `FixedStepClock`, `StableHash` for periodic state hashes; no new kernel |
| Convex solid graph | the 3 Crystal solids (Aurora Geode, Snowflake Foundry, Geode Locksmith) | **new** `ExactPolytope`, `HalfSpace`, `RationalPoint` (exact half-space clipping with `Int128` predicates); existing `StableHash` |

## New kernels, bounds and evidence

| Kernel | Range | Bound | Committed hash | Host | iOS 27.2 | iOS 26.5 |
|---|---|---|---|---|---|---|
| `HarmonicKernel.sinCos` | phase any `Int64` (mod 65,536) | ≤ 16 Q30 units (2⁻²⁶ of full scale); measured worst 2.47 in an exact emulation; quarter turns exact | — | pass | pass | pass |
| `HarmonicPath` | 1…8 harmonics per axis; amplitude ±32,768; frequency 0…1,024; phase 0…65,535; tick 0…2³¹ − 1 | `count × max|amplitude| × 16` Q30 units per sum | 4,096 samples: `c32827a52c7b2d0b3abd808abffbce53b16b8ac7083622feca1f2c83b0382abd` | pass | pass | pass |
| `SegmentDistance` | finite coordinates, magnitude ≤ 10⁶; radius ≥ 0 | squared distance within `64 × 2⁻⁵³ × (S + L)²`; `uncertain` inside the band | — | pass | pass | pass |
| `ExactPolytope` | box ±2¹⁵; half-space \|a\|,\|b\|,\|c\| ≤ 2¹⁵, \|d\| ≤ 2³⁰; ≤ 64 cuts | exact | 64 cuts: `4f221f446940fcfe3bb5e3360116d0e24efbb5dce63c8ccb57b565e4989a29f9` | pass | pass | pass |

Both committed hashes were first predicted by independent exact Python emulations of the integer algorithms and then
produced, unchanged, by the Swift code on all three platforms. Refusal cases in the tests: 15 (harmonic), 6 (segment),
13 (polytope).

Run-checks of gate R03-F03: `host-math`, `host-math-r3` (231 math tests on the host), `math-27` and `math-26` (231 tests
each), `public-api` (68 added declarations, 0 undocumented), `documented-api`.

## Measured durations (host, `host-math-r3`)

The math suites run in parallel; the whole run of 231 tests finished 0.60 s after it started. The harmonic suite (which
samples the 4,096-tick path twice and 10,000 ticks for the bound) finished at 0.60 s, the polytope suite with the 64-cut
sequence at 0.21 s and the segment suite at 0.09 s, all inside the spec's limits (4,096 samples < 0.5 s, 64 cuts
< 0.5 s, each suite < 2 s). These are host measurements, not device measurements, and the tests assert no wall-clock
time (CI runners are slower).
