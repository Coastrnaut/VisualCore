# Contract: shared lifts of R03-G17-06

Plan of 2026-12-27; nothing here is built. Four lifts go into **VisualCoreScenes** (`Packages/VisualCore`): L2, equal
triangle slices of a merged part; L3, the three twist input settings with their check; L4, the coded pieces of a
merged part with the blocker mesh; and L5, the end of a sweep by a command. L2 to L4 exist today as code of Color
Vaults, which adopts all four in the same commit.

L1, `DrawnStatePacer<State: Equatable & Sendable>`, is built by R03-G18-06 in VisualCoreParameters. The whole type is in
[that gate's contract, L1](../../r03-g18-06-touch-and-spatial-interaction/contracts/shared.md). Its members:

| Member | Used here |
|---|---|
| `init(spacing: Int = 10)` | yes, with 10 |
| `mutating func state(at frame: Int, wanted: State) -> State` | once per drawn frame |
| `func isReady(at frame: Int) -> Bool` | before the next step of a replay or a hint |
| `mutating func record(_ state: State, at frame: Int)` | no; for the blends of R03-G19-06 |

Two rules this gate relies on: the same frame index means that no time has passed; a lower one keeps the drawn state and
counts the 10 frames afresh from the lower number.

The Swift blocks of L2 and L3 were type-checked together against the package's built modules on 2026-12-27 (Swift 6
mode, macOS, `swiftc -typecheck`), including the forms in which Color Vaults' recorded code and tests use L3. L3 was
also compiled and run alone, unoptimised and optimised, with a stand-in for `SceneInputRanges`: the 12 refusal cases of
Color Vaults' own test gave the right name and code. No package was built and no package test was run.

## L2: `Packages/VisualCore/Sources/VisualCoreScenes/Pickable+Slices.swift` (new)

```swift
extension Pickable {
    /// Cuts a merged part of `count` equal pieces into one `.mesh` pickable per piece: piece i is triangles
    /// i · T ÷ count ..< (i + 1) · T ÷ count of the part's T triangles, with id `firstID` + i.
    ///
    /// Range: empty when `count` < 1, the mesh has no triangle, its index count is not a multiple of 3 or T is not a
    /// multiple of `count` (fail closed). The caller keeps `firstID` + count inside its own id block. Cost:
    /// O(count + triangles); the pieces share the part's vertex arrays. Deterministic.
    public static func slices(of mesh: Mesh, count: Int, firstID: Int) -> [Pickable] {
        let triangles: Int = mesh.indices.count / 3
        guard count >= 1, triangles >= 1, mesh.indices.count % 3 == 0, triangles % count == 0 else { return [] }
        let share: Int = triangles / count
        var out: [Pickable] = []
        out.reserveCapacity(count)
        for piece in 0..<count {
            let slice: [Int] = Array((piece * share)..<((piece + 1) * share))
            out.append(Pickable(id: firstID + piece, shape: .mesh(mesh.subMesh(triangles: slice))))
        }
        return out
    }
}
```

The body is the one of `ColorVaultsPicking.bars(_:count:)` (`ColorVaultsPicking.swift:353`) without its two game
constants: the 100-piece id block and the id base 500.

**Rules a test must hold** (`Tests/VisualCoreScenesTests/PickableSlicesTests.swift`, new):
1. three merged boxes with count 3 give three pickables with ids `firstID` … `firstID` + 2, each with one third of the
   triangles, in order, and the slices together hold every triangle once;
2. count 1 gives the whole mesh; count 0, a negative count, an empty mesh, an index count that is not a multiple of 3
   and a triangle count that is not a multiple of `count` give an empty list;
3. a ray at the centre of box i picks id `firstID` + i through `ScenePicker`.

## L3: `Packages/VisualCore/Sources/VisualCoreScenes/TwistInputSettings.swift` (new)

```swift
/// The game a set of twist input settings belongs to: it gives only the reason code of a refused setting.
///
/// Range: conformers are empty enums, never instantiated. Cost: O(1). Deterministic.
public protocol TwistInputGame: Sendable {
    /// The stable reason code of a refused setting, for example "r3-g17.input". Range: fixed. Cost: O(1).
    static var inputReasonCode: String { get }
}

/// Why a twist input setting was refused. Every case carries the game's reason code.
///
/// Range: one case naming the setting and the value found. Cost: O(1). Deterministic.
public enum TwistInputError<Game: TwistInputGame>: Error, Sendable, Equatable {
    /// The setting `name` ("stepTravel", "touchRadius" or "highlightGain") is not finite or outside its range.
    case setting(name: String, value: Double)

    /// The stable reason code of every case: ``TwistInputGame/inputReasonCode``. Range: fixed. Cost: O(1).
    public var reasonCode: String { Game.inputReasonCode }
}

/// The three tunable values of a twist interaction: step travel, touch radius and highlight gain.
///
/// Range: the shared `SceneInputRanges` (8 … 64 points, 22 … 44 points, 0.0 … 1.0); every value finite. Cost: O(1).
/// Deterministic.
public struct TwistInputSettings<Game: TwistInputGame>: Sendable, Equatable {
    /// The standard settings: step travel 24 points, touch radius 22 points, highlight gain 0.5. Range: fixed. Cost:
    /// O(1). Deterministic.
    public static var standard: TwistInputSettings<Game> {
        TwistInputSettings<Game>(unchecked: 24, touchRadius: 22, highlightGain: 0.5)
    }

    /// Sweep travel per step, points of arc round the ring or of screen x. Range: 8 … 64. Cost: O(1).
    public let stepTravel: Double
    /// The picker's reach beyond a surface, points. Range: 22 … 44. Cost: O(1).
    public let touchRadius: Double
    /// The emission added to the selected object, as a factor of its role colour. Range: 0.0 … 1.0. Cost: O(1).
    public let highlightGain: Double

    /// Validated settings through `SceneInputRanges.firstRefusal`, in the order stepTravel, touchRadius,
    /// highlightGain.
    ///
    /// Range: see the type. Cost: O(1). Deterministic.
    /// - Throws: ``TwistInputError/setting(name:value:)`` for the first value not finite or outside its range.
    public init(stepTravel: Double, touchRadius: Double,
                highlightGain: Double) throws(TwistInputError<Game>) {
        let refused: (name: String, value: Double)? = SceneInputRanges.firstRefusal([
            (name: "stepTravel", value: stepTravel, range: SceneInputRanges.stepTravel),
            (name: "touchRadius", value: touchRadius, range: SceneInputRanges.touchRadius),
            (name: "highlightGain", value: highlightGain, range: SceneInputRanges.highlightGain),
        ])
        if let refused { throw .setting(name: refused.name, value: refused.value) }
        self.init(unchecked: stepTravel, touchRadius: touchRadius, highlightGain: highlightGain)
    }

    /// Settings without checks, for constants known to be in range.
    private init(unchecked stepTravel: Double, touchRadius: Double, highlightGain: Double) {
        self.stepTravel = stepTravel
        self.touchRadius = touchRadius
        self.highlightGain = highlightGain
    }
}
```

**Why a type parameter.** Each game's refusals carry its own reason code ("r3-g16.input", "r3-g17.input"), and the
recorded Color Vaults test reads it from the error (`inputSettingsRefuseOutOfRange` in
`ColorVaultsInteractionTests.swift`).
A plain shared error would lose the code or need it stored in every value. The parameter is a tag that is never stored,
so equality and size do not change. A generic type cannot hold a static stored property, so `standard` is computed.

**Rules a test must hold** (`Tests/VisualCoreScenesTests/TwistInputSettingsTests.swift`, new):
1. `standard` is 24, 22 and 0.5; both ends of every range are accepted;
2. just outside each end, NaN and infinity are refused with the field's name and value; with two bad fields the first in
   the order stepTravel, touchRadius, highlightGain is named;
3. two tags give their own reason codes.

## L4: `Pickable.coded` in `Pickable+Slices.swift`, `Mesh.mergedOrFirst` in `Mesh+MergedOrFirst.swift` (new)

Added by ruling O3. Written after the type-check above; `visualcore-lift` is the first compile of these two.

```swift
extension Pickable {
    /// The pieces of a coded part: piece i holds the triangles whose vertex code is i (`PickShape.codedMesh`), with id
    /// `firstID` + i, for i in 0 ..< `count`; a code without a triangle gives no pickable.
    ///
    /// Range: empty when `count` < 1. The caller keeps `firstID` + count inside its own id block. Cost: O(count ·
    /// triangles). Deterministic.
    public static func coded(_ mesh: Mesh, count: Int, scale: Int, firstID: Int) -> [Pickable]
}

extension Mesh {
    /// One mesh of several that share one role: nil for none, the mesh itself for one, `Mesh.merged` for more; the
    /// first alone when the merge is refused.
    ///
    /// Range: any list. Cost: O(vertices). Deterministic.
    public static func mergedOrFirst(_ meshes: [Mesh]) -> Mesh?
}
```

The type of `scale` is the one that `PickShape.codedMesh` takes. The bodies are those of `ColorVaultsPicking.pieces`
(`ColorVaultsPicking.swift:338`) and `blockerMesh` (`:370`) without the 100-piece block and the game's scale.

**Rules a test must hold**: codes 0, 1 and 3 with count 4 give the ids `firstID`, + 1 and + 3; count 0 gives none;
`mergedOrFirst` gives nil, the same mesh, and the merged mesh for 0, 1 and 2 meshes, and the first for a refused merge.

Color Vaults keeps `pieces(_:count:base:)`, which calls `Pickable.coded(coded, count: min(count, block), scale:
VaultPartCodes.scale, firstID: base)`. Its `blockerMesh` is removed and its callers use `Mesh.mergedOrFirst`.

## L5: `TwistControlSession.endForCommand()` in `TwistControlSession.swift`

Added by the lead on 2026-12-27, after the checklist showed that a command during a sweep only clears the preview.

```swift
    /// Ends the sweep or press in progress because a key, button or accessibility command is about to run: a pending
    /// turn that the twist owns is discarded, and the gesture is inert until every pointer lifts, so the release sends
    /// nothing. A pending turn set by a keyboard path (`twisting` false) is kept; a camera drag or pinch goes on. A
    /// press on empty space or on a blocker is not ended: the lift of a tap on empty space still clears the selection
    /// and any pending turn, and that of a tap on a blocker changes nothing.
    ///
    /// Range: any time; with no touch it changes nothing. Cost: O(1). Deterministic.
    public mutating func endForCommand() {
        if twisting { discardPending() }
        gesture.makeInert()
    }
```

**Rules a test must hold** (`Tests/VisualCoreScenesTests/TwistControlSessionTests.swift`, extended): after a sweep to +1
and `endForCommand()` nothing is pending, further moves and the release give no event, and the next touch turns again; a
press on a control gives no selection; a press on empty space is not ended, and its tap still clears the selection and
any pending turn; a camera drag goes on; a pending turn set with `twisting` false stays.

**Adoption** (corrected at analyze, 2026-12-27). Color Vaults calls it first in `command` and `accessibility` in the
VisualCore commit; Photon Orchard does so in its interaction commit, where these functions are new.
Six more recorded games hold the same session and the same fault (read in their sources, proven only by the new tests):
Prism Symphony, Phase Prism, Polar Waveglass, Bessel Fountain, Harmonic Archipelago and Gradient Locksmith. Each gets
the same call and one test, "undo during a sweep sends no turn on release", in one repair commit of this gate after the
VisualCore commit. The test is run once before the repair and must fail there. Their pinned digests must stay; a pin
that moves stops the repair of that game and is reported.

**Keyboard-set turns** (corrected at tasks, 2026-12-27). Of the six, Prism Symphony (`PrismSymphonyInputMap.swift:45`)
and Harmonic Archipelago (`HarmonicArchipelagoInputMap.swift:57`) set a pending turn by key and apply it by Return. Each
gets a second test: that turn survives a command while a finger rests, and Return sends it exactly once. Return during a
sweep sends nothing, because the sweep's count is discarded first. Phase Prism, Polar Waveglass, Bessel Fountain and
Gradient Locksmith send a step at once and hold no such turn.

**Ripple Clockwork** uses `TwistControlGesture` without the session. Its command path, `handle(_:state:tick:)`, is read
in the same task and repaired with `flow.makeInert()` alone when its test fails. It has no flag that tells the count of
a sweep from one set by key. Ruling of the lead (corrected at tasks, 2026-12-27), accepted as it is:

- a command ends the sweep, and the count stays a visible, spoken pending turn like one set by key;
- Return sends it exactly once; Escape clears it; undo, redo, restart and check clear it as today;
- the finger's release sends nothing.

One test holds the rule, with one assertion each: Reset view during a sweep, then the release sends nothing, then Return
sends one turn. It is proven by `repair-scenes-1`; the keyboard tests are regression guards and are not expected to fail
before the repair. Only the undo test must fail first.

**Harmonic Helix** (corrected at analyze, 2026-12-27) has the same fault and neither the session nor the shared gesture:
the release of a dial drag computes the pending turn again from its own phase. Its `handle(_:state:tick:)`
(`HarmonicHelixInputMap.swift:164`) is repaired, when its test fails, by a first statement that turns the phases
`.spiralPress` and `.dialDrag` into `.inert`. It sets and applies turns by key too, so the ruling and the three tests of
Ripple Clockwork apply unchanged. With it the repair commit covers eight games.

## Adoption by Color Vaults (same commit)

`ColorVaultsPicking.swift`: `bars(_:count:)` keeps its name, its 100-piece guard and its ids, and calls L2:

```swift
static func bars(_ mesh: Mesh, count: Int) -> [Pickable] {
    guard count <= block else { return [] }
    return Pickable.slices(of: mesh, count: count, firstID: clashBase)
}
```

`ColorVaultsInputMap.swift`: the enum `VaultInputError` (lines 31 … 37) and the struct `VaultInputSettings` (43 … 81)
are replaced by a tag and two aliases:

```swift
/// Color Vaults' tag of the shared twist input settings. Range: never instantiated. Cost: O(1).
public enum VaultInputGame: TwistInputGame {
    /// "r3-g16.input". Range: fixed. Cost: O(1). Deterministic.
    public static var inputReasonCode: String { "r3-g16.input" }
}

/// Why an input setting was refused (the shared error with the reason code "r3-g16.input").
public typealias VaultInputError = TwistInputError<VaultInputGame>

/// The tunable values of the interaction (the shared settings; standard 24, 22 and 0.5).
public typealias VaultInputSettings = TwistInputSettings<VaultInputGame>
```

**Why its pins cannot move.**

| Pin | Where | Why it stays |
|---|---|---|
| interaction digest `90414106…0c7a29` | `ColorVaultsInteractionTests.swift:48` | same settings values, same pickables in the same order with the same ids |
| look digest `5c9ae0cc…0b30` | `ColorVaultsLookTests.swift:82` | no look file is edited |
| five scene digests | `ColorVaultsSceneTests.swift:202…206` | no compiler file is edited |
| stills (`stills`, `-lit`, `-input`, `-guide`, `-persistence`) | `docs/apps/color-vaults/` | no drawing file is edited |

Besides the call of L5 and the one caller of `blockerMesh` (:162), no call site changes. `VaultInputSettings` and
`VaultInputError` are named in `ColorVaultsInteraction.swift`,
`ColorVaultsInputView.swift` and four test files, always as a type, as `.standard`, through the initialiser or as
`.setting(name:value:)`. All four forms work through an alias. Color Vaults has no package manifest yet
(`docs/apps/color-vaults/` holds none), so none goes stale.

## Not adopted here

Ten round-three games hold a settings struct (grep `struct [A-Za-z]*InputSettings`): Spire, Vault, PrismSymphony,
Prism, Polar, Helix, RippleClockwork, Fountain, Archipelago and Lock. Clarify Q5 limits adoption to Color Vaults and
Photon Orchard. The other nine stay as recorded.

## API baseline

`docs/api/visualcore-public-api.txt` grows by 11 lines in the commit that adds the blocks above, and
loses none. They declare 13 counted names, but `stepTravel` and `reasonCode` of L3 have the text of existing lines of
VisualCoreScenes, and equal text in one folder counts once (corrected at analyze, 2026-12-27). R03-G18-06 adds its own
lines in its own commit; see plan.md §The VisualCore commit of this gate.
