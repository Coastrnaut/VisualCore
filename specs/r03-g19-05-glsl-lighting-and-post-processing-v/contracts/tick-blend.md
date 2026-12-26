# Contract: R03-G19-05 — `TickBlend`, the reversible tick blend (VisualCoreParameters)

Lift of clarify Q1 (CLAUDE.md rule 13). CPU only; the GPU receives τ and its derived values as uniforms, so there is
no GLSL file, no shader pin and no parity test for it. Proposed file:
`Packages/VisualCore/Sources/VisualCoreParameters/TickBlend.swift` (agent A), its tests
`Packages/VisualCore/Tests/VisualCoreParametersTests/TickBlendTests.swift` (agent A).

VisualCoreParameters already depends on VisualCoreMath, which owns `ease(_:_:_:)` (Easing.swift:17): no edit to
`Packages/VisualCore/Package.swift`. The declaration below was compiled on 2026-12-26 in a scratch copy of
`git archive HEAD Packages`: `swift build --target VisualCoreParameters` completes, and `check_public_api.py` on that
copy reads 6,559 declarations, 0 undocumented (6,551 + 8).

## Declaration

```swift
import VisualCoreMath

/// The present τ between tick `lower` and tick `lower + 1` at frame `frame` of `length`, the same value for a step
/// forward and for the mirrored frame of the step back.
///
/// Range: any `lower` below `Int.max`, 0 ≤ `frame` ≤ `length`, `length` ≥ 1 (checked by the initialiser). Cost: O(1).
/// Deterministic: no time and no state.
public struct TickBlend: Sendable, Equatable {
    /// The lower tick of the step.
    public let lower: Int
    /// The frame counted from the lower tick, 0 … `length` (a backward frame j is stored as `length` − j).
    public let frame: Int
    /// The number of frames of the step, ≥ 1.
    public let length: Int

    /// The blend of frame `frame` of `length` of the step from tick `start` to tick `end`.
    ///
    /// - Returns: nil unless `start` and `end` are adjacent, `length` ≥ 1 and 0 ≤ `frame` ≤ `length`; the caller then
    ///   cuts to `end`. Cost: O(1). Deterministic.
    public init?(from start: Int, to end: Int, frame: Int, length: Int) {
        let step: (partialValue: Int, overflow: Bool) = end.subtractingReportingOverflow(start)
        guard !step.overflow, step.partialValue == 1 || step.partialValue == -1 else { return nil }
        guard length >= 1, frame >= 0, frame <= length else { return nil }
        self.lower = min(start, end)
        self.frame = step.partialValue == 1 ? frame : length - frame
        self.length = length
    }

    /// The eased share of the step, `ease(frame ÷ length, .sine, .inOut)`: exactly 0 at the lower tick and exactly 1
    /// at the upper one, non-decreasing between. Cost: O(1). Deterministic.
    public var progress: Double { ease(Double(frame) / Double(length), .sine, .inOut) }

    /// The present τ = `lower` + `progress`, in `lower` … `lower` + 1. Cost: O(1). Deterministic.
    public var tau: Double { Double(lower) + progress }

    /// The tick the blend rests on: `lower` at frame 0, `lower` + 1 at frame `length`, nil between. Cost: O(1).
    public var restingTick: Int? { frame == 0 ? lower : (frame == length ? lower + 1 : nil) }
}
```

The direction is dropped at `init`, so no later value can depend on it: forward frame i and backward frame N − i build
*equal* values, and bit-equality of every derived quantity follows. A stored `frame` is never negative and never a
clock value. `restingTick` tells the caller which snapshot to draw undeformed.

## API baseline (exactly these 8 lines, module `VisualCoreParameters`)

| Kind | Text |
|---|---|
| struct | `public struct TickBlend: Sendable, Equatable` |
| let | `public let lower: Int` |
| let | `public let frame: Int` |
| let | `public let length: Int` |
| init | `public init?(from start: Int, to end: Int, frame: Int, length: Int)` |
| var | `public var progress: Double` |
| var | `public var tau: Double` |
| var | `public var restingTick: Int?` |

The absolute count after the lift is the count of `api-before` plus 8 (6,551 today; 6,552 once `LitShading.levelled` of
R03-G17-05 is in). The tick quotes the delta, not a fixed total.

## Tests (`TickBlendTests`, 6)

1. `mirroredFramesAreEqual`: N 16 … 20, lower tick 0 … 119, every frame: forward i and backward N − i are equal values
   with bit-equal `tau` (11,400 pairs, 0 mismatches), and the direction-of-travel form `b + (a − b) · ease(j ÷ N)`
   differs in 176 of them (computed, not assumed: it is why the type exists).
2. `endsAreExact`: frame 0 gives `tau == Double(lower)`, frame N `Double(lower + 1)`; `restingTick` at both ends, nil
   between; `progress` 0.5 at frame 9 of 18.
3. `progressNeverDecreases`: every N 1 … 60.
4. `onlyAdjacentTicksBlend`: nil for equal ticks, distance 2 and −2, `Int.min` to `Int.max` (no overflow trap).
5. `badFramesAreRefused`: nil for length 0 and −1, frame −1 and N + 1.
6. `negativeTicksAreAllowed`: from −1 to 0 and back.

Checked in the drafting run (scratch `swiftc`): 11,400 pairs, 0 mirrored mismatches, 176 of the other form, 0
decreasing steps, τ 0.5 at frame 9 of 18, nil for (0, 2) and (`Int.min`, `Int.max`), `restingTick` 3
for (3, 2, frame 0).

## Next users

R03-G20 (Time-Lock Labyrinth) and R03-G21 (Phase Garden) carry the same "reversible deformation shaders" signature;
they adopt the type at their -05 gates. No existing game holds a tick blend, so this gate has no adoption outside
Pendulum Timeglass.
