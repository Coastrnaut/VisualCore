// TierSnapshotCache — R03-G04-10 (T-R03G0410-003, research R2 L4/L5/L6). The per-tier compiled-scene cache of a
// round-three puzzle presenter, lifted from Ripple Clockwork's and Prism Symphony's identical `compiledScenes`
// dictionaries and `compileCount` counters with the same semantics:
//
//   one value per tier   a tier keeps the value of the last key compiled at it; a lookup with that key and tier
//                        returns it without compiling; another key at that tier compiles and replaces it;
//   counting             `compileCount` counts the successful compiles only; a compile that throws keeps the tier's
//                        earlier value and does not count;
//   shedding             `keepOnly(tier:)` (the memory warning) drops every other tier's value; nil drops all.
//
// The game's own scene cache (made again per level) stays inside the `make` closure. Pure: no clock, no random
// source, no GPU.

/// The compiled value kept per quality tier, keyed by the game's snapshot key (see the file header).
///
/// Cost: O(1) average per lookup plus one key comparison; `keepOnly` O(tiers). Deterministic.
public struct TierSnapshotCache<Key: Hashable, Value> {
    /// The kept key and value per tier.
    private var kept: [Int: (key: Key, value: Value)] = [:]

    /// Successful compiles since creation (a frame without a change compiles nothing).
    public private(set) var compileCount: Int = 0

    /// An empty cache.
    ///
    /// Cost: O(1). Deterministic.
    public init() {}

    /// The tiers that keep a value, ascending.
    ///
    /// Cost: O(tiers log tiers). Deterministic.
    public var keptTiers: [Int] {
        kept.keys.sorted()
    }

    /// The value of `key` at `tier`: the kept one of that tier when its key equals `key`, else `make()`, which then
    /// replaces the tier's kept value and counts one compile. A thrown error leaves the cache unchanged.
    ///
    /// Cost: O(1) plus one key comparison, plus `make` on a miss. Deterministic.
    public mutating func value(key: Key, tier: Int, make: () throws -> Value) rethrows -> Value {
        if let entry = kept[tier], entry.key == key { return entry.value }
        let made: Value = try make()
        compileCount += 1
        kept[tier] = (key: key, value: made)
        return made
    }

    /// Drops the kept value of every tier but `tier` (every tier when nil); the count is unchanged.
    ///
    /// Cost: O(tiers). Deterministic.
    public mutating func keepOnly(tier: Int?) {
        for other in Array(kept.keys) where other != tier { kept[other] = nil }
    }
}

extension TierSnapshotCache: Sendable where Key: Sendable, Value: Sendable {}
