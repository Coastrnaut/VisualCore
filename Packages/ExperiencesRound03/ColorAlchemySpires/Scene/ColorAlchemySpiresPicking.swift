// ColorAlchemySpiresPicking — feature R03-G05-06 T-R03G0506-012, T-R03G0506-016, T-R03G0506-020 (agent D)
// (FR-R03G0506-002, 003, 004; SC-R03G0506-002; research D2, D7; plan §Numeric stability; data-model.md §SpireSource,
// §SpireDrop, §SpirePick; contract specs/r03-g05-06-touch-and-spatial-interaction/contracts/interaction.md
// §ColorAlchemySpiresScene). The pickable parts of a Color Alchemy Spires scene, the touch query over them through the
// shared `ScenePicker`, the tray slot split and the carry targets of the shared `CarryGesture`:
//   - every scene part is a `.mesh(part.mesh)` pickable: cell c (plinth, rock or fixed spire) → id c (0 … 35), beam b
//     → 100 + b (0 … 11), the tray part → 200 (at most 36 + 12 + 1 = 49 pickables);
//   - the nearest surface hit in depth wins (`ScenePicker.pick(touch:…)`), so a beam in front of a plinth's discs is
//     the beam (counterexample 1);
//   - a tray hit is split into slots by the hit point's world x: slot k is centred at x = (k − (K − 1) ÷ 2) · 0.90
//     (the R03-G05-04 pitch), the nearest centre wins, ties to the lower k;
//   - with no surface hit, the shared `ScenePicker.nearestProjectedMesh` within the touch radius (≥ 22 points) over the
//     plinths, the beams and the tray (rocks and fixed spires take no part; equal distances: the lower id);
//   - a pick refused by the picker (it throws) gives `.none`;
//   - the touch-down target (research D2): tray slot k with discs left → `.source(.tray(k))`, an empty slot →
//     `.blockedSource(.tray(k))`, a plinth holding discs → `.source(.plinth(c))`, an empty plinth or a rock →
//     `.selectable(.cell(c))`, a fixed spire → `.blockedSource(.cell(c))`, a beam → `.selectable(.beam(b))`, nothing →
//     `.empty`;
//   - the drop target while carrying: from a tray kind any cell (`.cell(c)`; the rules refuse rocks, fixed spires and
//     full stacks themselves), from a plinth the tray (`.tray`); nil otherwise (no action on release).
// Accessibility frames (research D7) add per tray kind k a box under id 300 + k: the slot centre ± 0.36 in x and z,
// y 0 … 0.11 + 0.07 · (n − 1) for n discs left (the pad's top 0.04 when none is left).
// Pure, deterministic `Double` arithmetic; no clock, no randomness, no UIKit.
import ColorAlchemySpiresCore
import VisualCoreMath
import VisualCoreScenes

/// What a carry starts from, and what a tap selects (data-model.md §SpireSource; the shared gesture's `Source`).
///
/// Range: `tray(k)` with k a tray kind (0 … 5), `plinth(c)` a plinth holding discs, `cell(c)` any cell that is not a
/// carry source (an empty plinth, a rock, a fixed spire; 0 … 35), `beam(b)` a beam (0 … 11). Cost: O(1).
/// Deterministic.
public enum SpireSource: Sendable, Hashable {
    /// Tray kind `k`: a drag carries one of its discs (or is blocked when none is left), a tap arms it.
    case tray(Int)
    /// Plinth `c` holding discs: a drag carries its top disc, a tap selects it (or places the armed kind on it).
    case plinth(Int)
    /// Cell `c` that is not a carry source: a tap selects it (or places the armed kind on it), a drag orbits (a fixed
    /// spire is blocked once with its lock cue).
    case cell(Int)
    /// Beam `b`: a tap selects and reads it, a drag orbits.
    case beam(Int)
}

/// Where a carry can be dropped (data-model.md §SpireDrop; the shared gesture's `Target`).
///
/// Range: `cell(c)` with c a cell of the level (0 … 35), or the tray. Cost: O(1). Deterministic.
public enum SpireDrop: Sendable, Hashable {
    /// Cell `c`: a tray carry released here sends `.place(cell: c, kind: k)`.
    case cell(Int)
    /// The tray: a plinth carry released here sends `.lift(cell: c)`.
    case tray
}

/// What a point picks in a Color Alchemy Spires scene (data-model.md §SpirePick).
///
/// Range: `cell(c)` 0 … 35, `slot(k)` 0 … 5, `beam(b)` 0 … 11, all within the level, or `none`. Cost: O(1).
/// Deterministic.
public enum SpirePick: Sendable, Equatable {
    /// Cell `c` (its plinth, rock or fixed-spire part).
    case cell(Int)
    /// Tray slot `k` (the tray part, split by world x).
    case slot(Int)
    /// Beam `b` (its tube and end spheres).
    case beam(Int)
    /// Nothing within reach, a touch outside the viewport, an id the level does not have, or a refused pick.
    case none
}

/// The pickables of a Color Alchemy Spires scene, the touch query, the tray slot split and the carry targets (research
/// D2).
///
/// Pure and deterministic: equal inputs give equal results on every platform. Nothing here reads a clock, a random
/// source or GPU state.
public enum ColorAlchemySpiresPicking {
    /// The first beam id: 100 (beam b has pick and accessibility id 100 + b). Range: fixed. Cost: O(1).
    /// Deterministic.
    public static let beamBase: Int = 100
    /// The pick id of the tray part: 200. Range: fixed. Cost: O(1). Deterministic.
    public static let trayID: Int = 200
    /// The first accessibility id of a tray kind: 300 (kind k has id 300 + k). Not a pick id: ``elementPickables(_:
    /// level:)`` adds a box per slot under these ids so the shared element frames reach the tray kinds.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let trayElementBase: Int = 300
    /// The half width of a tray kind's element box in x and z: 0.36 (the pad radius). Range: fixed. Cost: O(1).
    static let slotHalfWidth: Double = 0.36

    /// The part meshes of `snapshot` as `.mesh` pickables: cell c → c, beam b → 100 + b, the tray part → 200, in the
    /// snapshot's part order. A cell or beam part whose index does not fit its id block (100 per kind) is left out.
    ///
    /// Range: any snapshot; at most 49 pickables for a valid level. Cost: O(parts); the meshes are shared, not copied.
    /// Deterministic.
    public static func pickables(_ snapshot: SpireSceneSnapshot) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let fits: Bool = part.index >= 0 && part.index < beamBase
            let id: Int?
            switch part.kind {
            case .plinth, .rock, .fixed: id = fits ? part.index : nil
            case .beam: id = fits ? beamBase + part.index : nil
            case .tray: id = trayID
            }
            if let id { out.append(Pickable(id: id, shape: .mesh(part.mesh))) }
        }
        return out
    }

    /// The pickables of the accessibility element frames (research D7): the cell and beam pickables of
    /// ``pickables(_:)`` (the tray part left out), then per tray kind k a box under id 300 + k (``trayElementBase``):
    /// x and z the slot centre ± 0.36, y 0 … 0.11 + 0.07 · (n − 1) with n the discs of kind k left at the snapshot's
    /// stacks (0.04 for none). Never hand these to the picker (the boxes overlap the tray part).
    ///
    /// Range: any snapshot of `level`; at most 54 pickables. Cost: O(parts + cells · heights + kinds). Deterministic.
    public static func elementPickables(_ snapshot: SpireSceneSnapshot,
                                        level: ColorAlchemySpiresLevel) -> [Pickable] {
        var out: [Pickable] = pickables(snapshot).filter { (pickable: Pickable) -> Bool in pickable.id != trayID }
        let left: [Int] = ColorAlchemySpiresField.trayLeft(level, stacks: snapshot.stacks)
        let z: Double = Double(level.rows - 1) / 2 + ColorAlchemySpiresSceneCompiler.trayGap
        for kind in 0..<level.tray.count {
            let x: Double = slotX(kind, kinds: level.tray.count)
            let discs: Int = kind < left.count ? max(0, left[kind]) : 0
            let top: Double = ColorAlchemySpiresSceneCompiler.trayDiscBase
                + ColorAlchemySpiresSceneCompiler.trayDiscDepth / 2
                + ColorAlchemySpiresSceneCompiler.trayDiscStep * Double(discs - 1)
            let low: Vec3 = Vec3(x - slotHalfWidth, 0, z - slotHalfWidth)
            let high: Vec3 = Vec3(x + slotHalfWidth, top, z + slotHalfWidth)
            out.append(Pickable(id: trayElementBase + kind, shape: .box(min: low, max: high)))
        }
        return out
    }

    /// The part under a touch at `touch` (screen points, origin top left) in a `viewport` (w × h points) seen through
    /// `camera`.
    ///
    /// Uses `ScenePicker.pick(touch:viewport:viewProjection:among:touchRadius:)` with `camera.viewProjection(aspect:
    /// w / h)`: the nearest surface hit in depth wins. A tray hit is the slot ``slot(atWorldX:kinds:)`` of the hit
    /// point's world x. With no surface hit and the touch inside the viewport, the plinth, beam or tray part whose
    /// projected triangles come nearest the touch within `touchRadius` (a tray fallback is split by the world x of the
    /// nearest triangle point). A radius below 22 (or not finite) is raised to 22. A cell or beam id outside `level`
    /// gives `.none`. A viewport that is not finite and positive, a touch that is not finite, a miss, or a pick the
    /// picker refuses (it throws) gives `.none`.
    ///
    /// Range: any input. Cost: one 4 × 4 inverse plus O(Σ triangles) for the ray test; the fallback adds one
    /// projection per plinth, beam and tray vertex and O(triangles) 2-D distance tests (≤ 49 pickables, once per
    /// touch-down and at most once per carrying move). Deterministic.
    public static func pick(at touch: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                            level: ColorAlchemySpiresLevel, touchRadius: Double) -> SpirePick {
        guard touch.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return .none }
        let radius: Double = touchRadius.isFinite ? max(touchRadius, ScenePicker.minimumTouchRadius)
                                                  : ScenePicker.minimumTouchRadius
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        let result: PickResult?
        do throws(ScenePickError) {
            result = try ScenePicker.pick(touch: touch, viewport: viewport, viewProjection: viewProjection,
                                          among: pickables, touchRadius: radius)
        } catch {
            return .none
        }
        if let found = result { return classify(found.id, point: found.point, level: level) }
        guard touch.x >= 0, touch.x <= viewport.x, touch.y >= 0, touch.y <= viewport.y else { return .none }
        let eligible: (Int) -> Bool = { (id: Int) -> Bool in
            if id >= 0, id < beamBase { return id < level.cells.count && level.cells[id].kind == .plinth }
            return id >= beamBase && id <= trayID
        }
        guard let near = ScenePicker.nearestProjectedMesh(touch: touch, viewport: viewport,
                                                          viewProjection: viewProjection, among: pickables,
                                                          radius: radius, eligible: eligible) else { return .none }
        return classify(near.id, point: near.point, level: level)
    }

    /// The tray slot of world x `x` for a tray of `kinds` kinds: the k in 0 ..< kinds minimising
    /// |x − (k − (kinds − 1) ÷ 2) · 0.90|, ties to the lower k (plan §Numeric stability). 0 for `kinds` ≤ 1 or a
    /// non-finite x.
    ///
    /// Range: any input; the result lies in 0 … max(kinds − 1, 0). Cost: O(kinds). Deterministic.
    public static func slot(atWorldX x: Double, kinds: Int) -> Int {
        guard kinds > 1, x.isFinite else { return 0 }
        var best: Int = 0
        var bestDistance: Double = abs(x - slotX(0, kinds: kinds))
        for kind in 1..<kinds {
            let distance: Double = abs(x - slotX(kind, kinds: kinds))
            if distance < bestDistance {
                best = kind
                bestDistance = distance
            }
        }
        return best
    }

    /// The touch-down target of `pick` at `state` (research D2; the file header): a tray slot with discs left is a
    /// source, an empty one a blocked source; a plinth holding discs a source, an empty plinth or a rock selectable, a
    /// fixed spire a blocked source; a beam selectable; anything else (or a state whose stacks or tray do not fit the
    /// level) empty.
    ///
    /// Range: any pick and state. Cost: O(1). Deterministic.
    public static func source(_ pick: SpirePick, level: ColorAlchemySpiresLevel,
                              state: ColorAlchemySpiresState) -> CarryTarget<SpireSource> {
        switch pick {
        case .slot(let kind):
            guard kind >= 0, kind < level.tray.count, kind < state.trayLeft.count else { return .empty }
            return state.trayLeft[kind] > 0 ? .source(.tray(kind)) : .blockedSource(.tray(kind))
        case .cell(let cell):
            guard cell >= 0, cell < level.cells.count, cell < state.stacks.cells.count else { return .empty }
            switch level.cells[cell].kind {
            case .plinth:
                return state.stacks.cells[cell].isEmpty ? .selectable(.cell(cell)) : .source(.plinth(cell))
            case .rock:
                return .selectable(.cell(cell))
            case .fixed:
                return .blockedSource(.cell(cell))
            }
        case .beam(let beam):
            guard beam >= 0, beam < level.beams.count else { return .empty }
            return .selectable(.beam(beam))
        case .none:
            return .empty
        }
    }

    /// The drop target of `pick` for a carry from `source` (research D2): from a tray kind any cell, from a plinth the
    /// tray; nil for every other pick or source (a release there sends nothing).
    ///
    /// Range: any pick and source. Cost: O(1). Deterministic.
    public static func drop(_ pick: SpirePick, from source: SpireSource) -> SpireDrop? {
        switch (source, pick) {
        case (.tray, .cell(let cell)): return .cell(cell)
        case (.plinth, .slot): return .tray
        default: return nil
        }
    }

    // MARK: - Helpers

    /// The world x of tray slot `kind`'s centre for `kinds` kinds: (kind − (kinds − 1) ÷ 2) · 0.90. Cost: O(1).
    static func slotX(_ kind: Int, kinds: Int) -> Double {
        (Double(kind) - Double(kinds - 1) / 2) * ColorAlchemySpiresSceneCompiler.traySpacing
    }

    /// The pick named by a pickable id within `level` (`point` only matters for the tray): 0 … 99 a cell, 100 … 199 a
    /// beam, 200 the tray slot of the point's world x; an id outside the level, or any other id, is `.none`.
    /// Cost: O(kinds). Deterministic.
    static func classify(_ id: Int, point: Vec3, level: ColorAlchemySpiresLevel) -> SpirePick {
        switch id {
        case 0..<beamBase:
            return id < level.cells.count ? .cell(id) : .none
        case beamBase..<trayID:
            return id - beamBase < level.beams.count ? .beam(id - beamBase) : .none
        case trayID:
            guard !level.tray.isEmpty else { return .none }
            return .slot(slot(atWorldX: point.x, kinds: level.tray.count))
        default:
            return .none
        }
    }
}
