// LevelSceneCacheSlot — feature R03-G06-10 (T-R03G0610-002, research R2 Q2; contracts/api.md §VisualCoreRendering).
// The one-level scene-cache slot that Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy Spires
// each held as a private pair (`sceneCache`, `cacheLevelID`) with the same `compiled` block, lifted so Gradient
// Locksmith and later games share one copy. Behaviour is the games' block exactly:
//
// - `borrow(levelID:make:_:)` takes the stored cache when it belongs to `levelID`, else calls `make()`; it empties the
//   slot while the body mutates its local copy (so a copy-on-write cache's storage is uniquely referenced and not
//   copied), and a `defer` puts the cache back for `levelID` whether the body returns or throws. A `make` that throws
//   leaves the slot unchanged (it runs before the slot is emptied).
// - `drop()` is the cache pair of `shedCaches` (the memory warning): it empties the slot; the next borrow makes the
//   cache again.
//
// The slot holds one level only: borrowing for another level replaces the cache. The games keep their tier cache
// (`TierSnapshotCache`) around the borrow; the slot does not count compiles.

/// The scene cache of one level, kept between compiles of that level and made again for another level.
///
/// `Cache` is the game's scene cache (for example a value type holding meshes by key). Cost: O(1) per call plus
/// `make` and the body. Deterministic: no clock, no randomness; the same calls give the same state.
@MainActor
public final class LevelSceneCacheSlot<Cache> {
    /// The cache kept, nil before the first borrow, while a body runs and after ``drop()``.
    public private(set) var cache: Cache?
    /// The level id ``cache`` belongs to, nil when the slot is empty.
    public private(set) var levelID: String?

    /// An empty slot.
    ///
    /// Cost: O(1).
    public init() {}

    /// Runs `body` on the cache of `levelID` and returns its result: the kept cache when it belongs to `levelID`,
    /// else `make()`. The slot is empty while `body` runs; afterwards (also when `body` throws) it keeps the cache,
    /// with `body`'s changes, for `levelID`. A `make` that throws leaves the slot unchanged.
    ///
    /// Cost: O(1) plus `make` on a miss plus `body`. Deterministic.
    @discardableResult
    public func borrow<R>(levelID: String, make: () throws -> Cache,
                          _ body: (inout Cache) throws -> R) rethrows -> R {
        var local: Cache = try (self.levelID == levelID ? cache : nil) ?? make()
        // Released while the local copy mutates, so the cache's storage is not copied.
        cache = nil
        defer {
            cache = local
            self.levelID = levelID
        }
        return try body(&local)
    }

    /// Empties the slot (the memory warning); the next ``borrow(levelID:make:_:)`` makes the cache again.
    ///
    /// Cost: O(1) plus releasing the cache.
    public func drop() {
        cache = nil
        levelID = nil
    }
}
