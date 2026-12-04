# Research: R03-G04-01 — Harmonic Archipelago domain rules

No NEEDS CLARIFICATION remained after the two clarification passes of 2026-12-04. Each decision below was read
against committed code.

## D1 — Standing waves on the existing kernel

- **Decision:** A · sin(π n k / M) · cos(θ_t) = (A/2) · sin(πnk/M + θ_t) + (A/2) · sin(πnk/M − θ_t). These are two
  `Harmonic` terms of frequency n and amplitude A/2, with phases θ_t and (65,536 − θ_t) mod 65,536, at kernel tick
  k · 32,768 / M. Here θ_t = (θ + n · Ω · t) mod 65,536.
- **Rationale:** `HarmonicKernel.sum` evaluates Σ a · sin(2π (f · tick + φ) / 65,536) exactly, by integer CORDIC. The
  argument 2π · n · k · 32,768 / (M · 65,536) is π n k / M. With M in {8, 16, 32}, the tick k · 32,768 / M is an
  integer and n ≤ 8 is inside the frequency range 0 … 1,024. Four modes need eight terms, the kernel's maximum.
- **Alternatives:** a new sine table (a second kernel, forbidden by the spec); evaluating each standing term as a
  product of two kernel sines (a Q60 product with its own rounding rule, and no reuse of `sum`).

## D2 — The course judgement is Harmonic Helix's, moved

- **Decision:** `PolylineCourse` holds Helix's `entrySegment` and `firstContact` logic unchanged, generalised from
  rings and capsules of a level to plain spheres and capsules. It adds the polyline-pair clearance. Helix calls it from
  `spiralTick`.
- **Rationale:** The two games' predicates are the same sentence in the catalogue. The owner's reuse ruling asks for a
  single copy. Helix's pins (trace hash, judgement digests, curriculum) are the proof that it is unchanged.
- **Alternatives:** copying the helpers (rejected: duplication); a generic collision world with broad phases (more
  than needed: at most 28,672 pair verdicts per tick).

## D3 — `GridPoint` moves to VisualCoreMath

- **Decision:** One `public struct GridPoint: Sendable, Hashable, Codable { x, y, z: Int }` in `VisualCoreMath`. The
  copies in `HarmonicHelixLevel.swift` and `RippleClockworkLevel.swift` are deleted.
- **Rationale:** The two copies are identical, keys included, so encodings are byte for byte the same. Both modules
  already import VisualCoreMath, so their 29 using files resolve the shared type without an edit. No other type of
  that name exists in `Packages` or `Apps` (checked 2026-12-04).
- **Alternatives:** a third copy (rejected); a typealias in each game (pointless once the shared type exists).

## D4 — Orientation, anchors and clearance

- **Decision:** Each island's mode is measured from its own end (k or M − k). Samples 0 and M are the anchors. The
  clearance pairs are i < j in level order, segments in order. When two bridges share an island, the 2 segments at
  that island's end of each are exempt.
- **Rationale:** With this rule, a stored direction never changes the puzzle, the ends are exact without relying on a
  kernel zero, and the reported reason is stable.

## D5 — Judgement digest and bounds

- **Decision:** As in Prism Symphony, the digest is the SHA-256 of the canonical text of every setting's judgement,
  defined only for levels of at most 4,096 settings. The trace hash is little-endian Int64 x, y, z per sample, ordered
  by ticks 0 … 6, then bridges, then samples.
- **Rationale:** It proves that the platforms agree, with bounded work. The format follows R03-F03 clarification 5.
