# Implement log: R03-G04-05

Amendments found while implementing, each applied to the documents named.

- **I1 (2026-12-04, T-004/T-005):** research D2 gave `maxStep` as core · 2π (wave ÷ length + rhythm) ÷ P "for a
  position change of at most one length per period". At a fixed position both phases move 1 ÷ P per beat whatever
  the length and |sin a − sin b| ≤ |a − b|, so the bound is |core| · 2π (|wave| + |rhythm|) ÷ P; the length version is
  smaller than the real change for length > 1 and the test would fail. Agent B's draft uses the correct bound (the
  same as Prism Symphony's `voiceGain` documentation); research D2 and T-004 are corrected.
