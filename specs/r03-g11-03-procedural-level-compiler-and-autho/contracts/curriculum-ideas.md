# Contract: shared idea gate and twin search (R03-G11-03, VisualCoreSimulation)

`Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumIdeas.swift` (agent A). Every public declaration has
`///` documentation giving its range, cost and determinism; the API baseline gains exactly these lines.

```swift
public enum CurriculumIdeas {
    /// Whether every idea of `ideas` is introduced in band `band` or earlier.
    public static func isTaught<Idea: Hashable>(_ ideas: Set<Idea>, band: Int,
                                                introduction: (Idea) -> Int) -> Bool
    /// The first setting of `settings` other than `target` whose key equals the target's, or nil.
    public static func firstTwin<Setting: Equatable, Key: Equatable>(_ settings: some Sequence<Setting>,
                                                                    target: Setting,
                                                                    key: (Setting) -> Key) -> Setting?
}
```

Rules:

- `isTaught`: iterates `ideas` and returns false at the first idea with `introduction(idea) > band`; true otherwise
  (the empty set included). The result does not depend on the set's iteration order. Cost O(|ideas|) calls.
- `firstTwin`: computes `key(target)` once, then for each setting in sequence order skips settings equal to `target`
  and returns the first whose key equals it; nil when the sequence ends. `key` is called at most once per setting
  plus once for the target. Cost O(n) key calls.

Adoption (agent B): `StandingWaveGardenCompiler.isTaught(_:band:)` becomes `CurriculumIdeas.isTaught(ideas, band: band,
introduction: introduction(of:))`; `firstTwin(_:target:heights:)` becomes `CurriculumIdeas.firstTwin(table, target:
HeightRow(setting: target, heights: heights), key: \.heights)?.setting`, with the private `HeightRow` given the
synthesized `Equatable` conformance (analyze F1), keeping the private signatures so callers are unchanged. Proof: the
garden's per-band byte equality, pinned digest and probe tests pass unchanged.

Tests (`CurriculumIdeasTests.swift`, Swift Testing): `isTaught` on the empty set, an idea exactly at the band, one
after it, a mixed set, a negative band; `firstTwin` with no twin, the target first, the target last, two twins (the
first returned), a sequence holding the target twice, a key that counts its calls (target once, each other at most
once), integer-vector and string keys.
