# Contract: R03-G21-05 — present, step rule, states, codes and draw order (`BloomPartCodes.swift`)

**Implemented** in `57810c7b5` (2026-12-27). Host-tested, pure, `Sendable`, no clock.

## Present

```swift
public struct BloomPresent: Sendable, Equatable {
    public let tick: Int                         // the drawn (lower) tick a
    public let share: Double                     // p, exactly 0 at rest, else 0 ..< 1
    public var tau: Double { get }               // tick + share
    public init(tick: Int)
    public init(blend: TickBlend)                // at rest on blend.restingTick when it has one
    public func growth(hold: Double) -> Double   // clamp(p ÷ hold, 0, 1)
    public func opening(hold: Double) -> Double  // clamp((p − hold) ÷ (1 − hold), 0, 1): ruling R2
}
```

**Held share, settled 2026-12-27 (T-027).** The shared function is in HEAD since `bf8f61303`:
`TickBlend.windowShare(_:from:to:)`. `growth(hold:)` is `windowShare(share, from: 0, to: hold)` and `opening(hold:)` is
`windowShare(share, from: hold, to: 1)`, the same order of operations as the formulas above, so the bits are the same.
Neither formula is written out in this game, and T-028 … T-032 are not needed.

A step is `TickBlend(from: a, to: b, frame:, length: N)`. The blend stores a backward frame j as N − j, so forward
frame i and backward frame N − i hand the same value to the same code: equal bits without a direction anywhere. Frames
0 and N draw the resting snapshot itself.

The drawing cuts to the resting snapshot of the tick the step was asked to end on when: the ticks are not adjacent;
`BloomPartCodes.joins` is false (level, gusts, tier or detail row of the two snapshots differ); N is 0; Reduce Motion is
on; the frame is outside 0 … N (the blend is nil). Both snapshots of a step come from one cache at one tier, so `joins`
never fails in the drawing; it is the guard, and `reduceMotionCutsAndHolds` tests the function itself.

## Step rule (a → b = a + 1; G and O as above)

| Quantity | At rest at tick s | In a step |
|---|---|---|
| petal j's height share r_j | 1 for j < phase, else 0 | 1 for j < phase_a; G for the petals b raises and, in a flower that blooms into b, for every other petal; else 0. In a blooming flower then times 1 − O |
| petal height | 0.04 + 0.08 r_j above 0.86 | same; drawn as y′ = 0.86 + (y − 0.86) · scale_j, scale_j = (0.04 + 0.08 r_j) ÷ (compiled 0.12 or 0.04) |
| petal's birth | first tick since the last bloom (or 0) with phase > j | the same from tick a; b for a petal that rises |
| share_j | budShade + (w(max(0, τ − birth_j), petalFloor, 1) − budShade) · r_j | same |
| pip i's u_i; its height 0.04 + 0.06 u_i above 0.10 | 1 for i < lone | mix of a and b by O; scale as for petals (0.10 or 0.04) |
| corolla o; height 0.06 o above 0.86 | 1 with a bloom code | max(o_a (1 − G), o_b O); outside the clip volume at 0 |
| bloom light β | 1 with code `c` and verdict `synced` | max(β_a (1 − G), β_b O) |
| released weight ρ of a link | 1 when its source has a bloom code | max(ρ_a (1 − G), ρ_b O), the source's o |
| grey A | 1 for the wilted flower from the wilt tick | mix by O |
| sync y; hold h (hold > 0) | tick ≥ T; tick ≥ T + hold | mix by O |
| slot use of s | s = tick mod L | (1 − p)[s = a mod L] + p[s = b mod L] |
| cursor ring | compiled radius | radius + 0.40 p, along each vertex's own direction from the axis |
| pointer | compiled place | shifted by R(φ)·c − c, φ = 2π p ÷ L, c its centre at tick a (ruling R3); R(φ) is clockwise from above: (x cos φ − z sin φ, z cos φ + x sin φ) |

Checked by the model over the 748 steps of the 100 target runs: at p = 1 every share, height, light and grey equals
the resting tick b exactly (difference 0); every share is monotone up to p = 0.6 and after it; no corolla opens before
its ring is full (419 blooms); a flower that bloomed stands at phase 0.

**Why the pointer is shifted.** Every moved vertex must equal the upper snapshot's within 1e-12 (SC-004), and the
compiled pointer is an unturned sphere at each slot. Turning its vertices as one body would also turn the sphere about
itself and miss the upper mesh by up to 0.1000 (loop 2). Only the centre turns about the dial's axis; the sphere is
shifted by the way its centre goes (spec Q2, ruling R3) and meets the upper mesh within 1e-15. At a loop wrap φ still
grows from 0 to 2π ÷ L. No normal changes and no rotation helper is needed.

**Normals.** Petals and pips have flat faces, so a vertical scale leaves their normals right. The corolla's normals
are blended over its profile corners; the scaled ring keeps the compiled ones (ruling R6). At o = 1 they are the
compiled normals of the compiled shape.

## States

```swift
/// Every state of FR-008 for one frame. All arrays have fixed lengths; an unused entry holds the value in brackets.
public struct BloomStateUniforms: Sendable, Equatable {
    public static let maxFlowers = 4, maxPetals = 12, maxPips = 6, maxSlots = 8, maxLinks = 12
    public let present: BloomPresent
    public let horizon: Int
    public let loop: Int                         // L
    public let flowerCount: Int                  // n
    public let periods: [Int]                    // 4: P_k (0)
    public let slotFlowers: [Int]                // 8: 0 calm, k + 1 a gust on flower k (0)
    public let slots: SIMD2<Int>                 // a mod L, b mod L; equal at rest
    public let linkSources: [Int]                // 12: the source flower of a link (0)
    public let births: [[Int]]                   // 4 × 12: birth_j; −1 for a petal that neither stands nor rises (−1)
    public let petalShares: [[Double]]           // 4 × 12: r_j (0)
    public let petalShades: [[Double]]           // 4 × 12: share_j (budShade)
    public let petalScales: [[Double]]           // 4 × 12: scale_j of the lower snapshot's compiled height (1)
    public let spent: [[Double]]                 // 4 × 6: u_i (0)
    public let pipScales: [[Double]]             // 4 × 6 (1)
    public let corollas: [Double]                // 4: o (0)
    public let lights: [Double]                  // 4: β (0)
    public let released: [Double]                // 4: ρ (0)
    public let greys: [Double]                   // 4: A (0)
    public let verdict: Int                      // 0 none, 1 synced, 2 wilt, of the lower snapshot
    public let synced: Double                    // y
    public let held: Double                      // h
    public let ringShift: Double                 // 0.40 p
    public let pointerShift: SIMD2<Double>       // x and z of R(φ)·c − c
    /// `upper` is nil at rest. Precondition of the caller: `joins(lower, upper)`. Pure, O(records).
    public init(lower: BloomSceneSnapshot, upper: BloomSceneSnapshot?, level: PhaseGardenLevel, present: BloomPresent,
                look: BloomLook)
}
```

No variety is needed here: petal ages take opacity 1, and the beads' weight and the level are functions of
`BloomShading`. The struct reads the trail record, never the phase alone, for births (counterexample 3), and the
verdict record before any bloom code (counterexample 2).

| State | Starts at their focus ticks | Targets at their focus ticks |
|---|---|---|
| gusting slots | 392 of 540 | 485 of 540 |
| raised petals | 771 of 2,255 | 0 of 2,255 |
| open corollas, lit | 126, 0 | 280, 280 |
| released links | 35 of 91 | 91 of 91 |
| spent pips | 139 of 139 | 139 of 139 |
| wilt frames | 96 | 0 |

Births over every tick of both sets: 17,305 raised petals, 5,760 of them born with their neighbour.

## Codes (uv.x, scale 64)

Runs in the merge order of `PhaseGardenSceneCompiler`; vertices on detail rows 0, 1, 2, 3.

```swift
/// The nine drawn kinds. The raw value is `PG_PROGRAM` and the program class; the backdrop is program 9 and no kind.
public enum BloomDrawKind: Int, Sendable, CaseIterable {
    case ground = 0, loop, pollen, plant, corolla, petals, trail, cursor, verdict
}
public enum BloomPartCodes {
    public static let scale: Int = 64
    /// The runs of `part` of `snapshot`, nil for a part without codes. Throws `.codes(part: "<kind> <index>")` when
    /// they do not add up to the part's vertex count.
    public static func runs(_ part: BloomScenePart, snapshot: BloomSceneSnapshot, level: PhaseGardenLevel)
        throws(BloomLookError) -> [VertexCodeRun]?
    /// The coded copy through `VertexCode.coded`, nil for a part without codes. Throws as `runs`.
    public static func coded(_ part: BloomScenePart, snapshot: BloomSceneSnapshot, level: PhaseGardenLevel)
        throws(BloomLookError) -> Mesh?
    /// The three drawn meshes of a coded flower: codes 0, 1 and 24 …; code 2 (nil when it holds none); codes 8 … in
    /// the blocks of `order`. Through `VertexCode.triangles(of:codes:scale:)` and `Mesh.subMesh(triangles:)`.
    public static func split(_ coded: Mesh, order: [Int]) -> (plant: Mesh, corolla: Mesh?, petals: Mesh)
    /// The flowers far to near from `eye`; ties by index.
    public static func headOrder(flowers count: Int, eye: Vec3) -> [Int]
    /// The petals of flower `flower` far to near from `eye`; ties by index.
    public static func petalOrder(flower: Int, of count: Int, period: Int, eye: Vec3) -> [Int]
    /// `GhostTrail.tick(at: (x² + z²).squareRoot(), origin: tickOrigin, pitch: tickPitch)`.
    public static func beadTick(x: Double, z: Double) -> Int
    /// Whether one step may be drawn from both: equal level fingerprint, gusts, tier and detail row, ticks a and
    /// a + 1.
    public static func joins(_ lower: BloomSceneSnapshot, _ upper: BloomSceneSnapshot) -> Bool
}
```

| Part | Runs (code: vertices) |
|---|---|
| loop | s sector: 84, 60, 48, 36 per slot; 8 + s badge of a gusting slot: 72, 18, 24, 24 for glyphs 0, 1, 2, 3; then per slot 16 free mark 145, 101, 65, 37 or 17 locked mark 380, 212, 212, 92 |
| pollen | per link 2i arc 44, 44, 22, 22; 2i + 1 its beads, nudge × 145, 101, 65, 37 |
| flower | 0 stem 44, 44, 22, 22; 8 + j petal: 84, 60, 48, 36; 1 tag (glyph k); 2 corolla 125, 125, 65, 65 when bloomed; 24 + i pip: 84, 60, 48, 36 |
| cursor | 0 ring 125, 125, 65, 65; 1 pointer 145, 101, 65, 37 |
| synced verdict | 0 sync ring, 1 hold ring (hold > 0): 125, 125, 65, 65 each |
| ground, trail, wilt frame | none |

`runs` takes the snapshot for the detail row, the gusts, the bloom code and the verdict record, which a part holds only
as text or not at all, and the level for period, stamina, locks, nudges and hold. The 200 focus scenes hold 1,003,192
coded vertices on row 0; the run lists add up in all 800 scene rows. The coded copies are at most 30,907, 22,683, 17,199
and 12,607 vertices at the rules bound (989,024 bytes on row 0).

A trail vertex's tick is `GhostTrail.tick(at: √(x² + z²), origin: 2.40, pitch: 0.40)`: the caller computes the scalar.
The farthest bead vertex is 0.4000 of a tick from its centre; 0 wrong over the 121 ticks and 4 trails of
`r03-g21-wide`.

A part whose codes are refused is drawn whole, opaque, uncoded, without motion and without light; a flower is then not
split, takes the stem class and is drawn as the plant part of its index from the lower snapshot. In a step the flowers
of both snapshots are coded, and a refusal in either one counts. The reason is kept per part, all failing parts are
listed, and the part's uniform is written in its own draw.

## Drawn parts and translucent order

A flower part becomes three drawn parts through `BloomPartCodes.split`: plant (codes 0, 1, 24 …), corolla (2),
petals (8 …). A petal is 8 · arcSteps + 4 consecutive triangles (52, 36, 28, 20).

1. Program order: backdrop, ground, loop, pollen, plant, corolla, trail, cursor, verdict, petals. The petals' program
   is the one translucent class and comes last.
2. Petal parts: `SphereFraming.farToNear` of the head centres (`SpokeLayout.point` at radius 1.60, y 0.86).
3. Inside a head: `farToNear` of the petal centres, `SpokeLayout.point(around: head, radius: 0.26, spoke: j, of:
   period, y: 0.86)`; the part's triangle list is the petal blocks in that order. The part is rebuilt only when the
   permutation changes: exactly 2P times in one full turn of the eye for P = 3 … 12 petals. Both orders are taken when
   the part list is handed over (a new snapshot or camera), before the frame's sync, never inside the draw.
4. In a step the corolla part is in the list for the whole step when either snapshot holds it, because adding a part
   would build a renderer. At o = 0 its vertices leave the clip volume.
5. This file calls no sort of its own (row `pg-no-own-sort`).

Two equal wedges of one ring are mirror images in the vertical plane between them, so far before near is exact: 0
wrong of 205,200 pairs. At most 22 draws: 13 parts, 8 more for four split flowers, the backdrop. The largest focus
scene of the curriculum needs 18.

## Named host tests

`PhaseGardenLookTests`: `lookTableIsComplete`, `encodedFieldCounts`, `refusalsNameTheirField`, `varietySweep`,
`tiersEqualDetailRows`, `codesDecodeToTheirPiece`, `beadsDecodeToTheirTick`, `birthsComeFromTheTrail`,
`statesEqualTheRules`, `ghostWeightsStayInRange`, `stepIsReversible`, `ringFillsBeforeItOpens`,
`stepEndsOnTheUpperMesh`, `petalOrderIsExact`, `cameraIsConstantOverTicks`, `classOrderAndCaps`, `glowRangesAtRest`,
`rosetteMeetsEveryBead`, `lostGardenStaysDark` (counterexample 2), `bloomNeverShrinksFirst` (1), `agesAreNotIndices`
(3), `uncodedPartsAreDark`, `playIsUntouched`: 23 tests. `PhaseGardenLookPinTests`: `lookDigestIsPinned`, 1 test.
`PhaseGardenLookProbeTests`: `probe`, 1 test (never fails). With the 38 of R03-G21-04 the target holds 63.

### Expected probe lines

| Line | Fields | Model |
|---|---|---|
| `PROBE codes` | scenes, vertices on row 0, mismatches | 200 1003192 0 |
| `PROBE bead-band` | ticks, trails, mismatches (`r03-g21-wide`) | 121 4 0 |
| `PROBE births` | raised petals over every tick of both sets, mismatches | 17305 0 |
| `PROBE petal-order` | pairs, mismatches | 205200 0 |
| `PROBE reversible` | frame pairs at the stored paces, mismatches | 14235 0 |
| `PROBE blooms` | blooms of the target runs, corollas open too early | 419 0 |

Every suite here is Swift Testing. The records, parts and snapshots of `PhaseGardenScene` have internal initializers,
so a hand-built or broken one needs `@testable import PhaseGardenScene`: `uncodedPartsAreDark` and
`ringFillsBeforeItOpens` here, `refusedCodesDrawDark` in the simulator suites.
