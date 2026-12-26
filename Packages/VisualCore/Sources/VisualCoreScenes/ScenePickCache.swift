// ScenePickCache — feature R03-G16-06 T-R03G1606-006 (research D8, lift L1; contract
// specs/r03-g16-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). Two pieces every touch
// controller over a compiled scene needs, lifted from Polar Waveglass's private `PickCache` and `wholePickables`:
//   - `ScenePickCache`: the pickables of the last snapshot a game cut, kept by a key that names the snapshot, so that
//     repeated touches on one scene cut its meshes once;
//   - `Pickable.wholeMeshes(_:)`: every part of a scene as one whole mesh, for a snapshot that must only block.
// Pure; no clock, no randomness, no UIKit.
import VisualCoreMath

/// The pickables of the last snapshot a game cut, kept by a key.
///
/// `Key` must name the snapshot completely: two snapshots with equal keys must have equal pickables (for a scene that
/// is a pure function of a level, a setting and a tier, the setting and the tiers of one level). One list is kept, so
/// alternating keys cut every time.
///
/// Range: any key. Cost: the kept list's memory (its meshes share storage with what `make` returned). Deterministic.
public struct ScenePickCache<Key: Equatable & Sendable>: Sendable {
    /// The key of the kept list; nil before the first cut and after ``clear()``.
    ///
    /// Range: any key, or nil. Cost: O(1) to read. Deterministic.
    public private(set) var key: Key?
    /// How many times `make` ran since the cache was created; ``clear()`` does not reset it.
    ///
    /// Range: ≥ 0. Cost: O(1) to read. Deterministic.
    public private(set) var cuts: Int = 0
    /// The kept list; empty before the first cut.
    private var kept: [Pickable] = []

    /// An empty cache. Cost: O(1).
    public init() {}

    /// The kept list when `key` equals the stored key; otherwise `make()` once, kept under `key` and returned. An empty
    /// list is kept like any other.
    ///
    /// Range: any key. Cost: one key comparison on a hit; one `make()` otherwise. Deterministic when `make` is.
    public mutating func pickables(for key: Key, make: () -> [Pickable]) -> [Pickable] {
        if let held = self.key, held == key { return kept }
        let list: [Pickable] = make()
        self.key = key
        kept = list
        cuts += 1
        return list
    }

    /// Forgets the kept list; the next call cuts again. Cost: O(1) plus the release of the list. Deterministic.
    public mutating func clear() {
        key = nil
        kept = []
    }
}

extension Pickable {
    /// One `.mesh` pickable per mesh, in order, with id = its index: the parts of a scene whose pieces have no names
    /// (another level's snapshot), which then only block.
    ///
    /// Range: any meshes; ``ScenePicker`` validates them at the pick. Cost: O(meshes), no geometry is copied.
    /// Deterministic.
    public static func wholeMeshes(_ meshes: [Mesh]) -> [Pickable] {
        var out: [Pickable] = []
        out.reserveCapacity(meshes.count)
        for (index, mesh) in meshes.enumerated() {
            out.append(Pickable(id: index, shape: .mesh(mesh)))
        }
        return out
    }
}
