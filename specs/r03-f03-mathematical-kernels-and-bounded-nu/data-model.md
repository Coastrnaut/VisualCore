# Data model: R03-F03

- **Harmonic**: `amplitude` Int32 in −32,768…32,768; `frequency` Int32 in 0…1,024; `phase` Int32 in 0…65,535.
- **HarmonicPath**: three arrays of 1…8 harmonics (x, y, z); a sample is three Q30 `Int64` values at an integer tick
  0…2³¹ − 1.
- **Segment3**: endpoints `a`, `b` (`Vec3`, finite, |coordinate| ≤ 10⁶).
- **ContactVerdict**: `inside` | `outside` | `uncertain`.
- **HalfSpace**: integers `a`, `b`, `c` with |·| ≤ 32,768 and not all 0; `d` with |d| ≤ 2³⁰; the inside is
  `a·x + b·y + c·z ≤ d`.
- **RationalPoint**: numerators `x`, `y`, `z` and denominator `w > 0` (`Int128`), exposed reduced.
- **ExactPolytope**: planes (the box's 6 and up to 64 cuts), vertices as plane triples with their rational points,
  faces as plane index plus ordered vertex indices; `isEmpty`.
- **Canonical bytes**: see spec clarification 5.
