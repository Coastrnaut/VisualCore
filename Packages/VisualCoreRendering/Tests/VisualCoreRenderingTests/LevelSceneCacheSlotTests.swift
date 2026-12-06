// LevelSceneCacheSlotTests — feature R03-G06-10 (T-R03G0610-002, research R2 Q2; contracts/api.md
// §VisualCoreRendering). The shared per-level scene-cache slot reproduces the `compiled` block of Ripple Clockwork,
// Prism Symphony, Harmonic Archipelago and Color Alchemy Spires: the first borrow makes the cache, a borrow for the
// same level reuses it (with every mutation of the earlier borrow), a borrow for another level makes a new one, a
// body that throws still puts the (mutated) cache back for its level, a `make` that throws leaves the slot as it was,
// and `drop()` (the cache pair of `shedCaches`) empties it so the next borrow makes the cache again. A legacy copy of
// the games' block (`LegacySlot`, game types replaced by the fixture's) runs the same script and must agree at every
// step. No GL, no clock.
import Testing
@testable import VisualCoreRendering

/// A tiny scene cache: the level it was made for, a serial number from the maker and how often it was used.
struct FakeLevelCache: Equatable {
    /// The level id the cache was made for.
    let levelID: String
    /// The maker's serial number (1 for the first cache made).
    let serial: Int
    /// Snapshot calls on this cache.
    var uses: Int = 0
}

/// A body failure on purpose.
struct InjectedBodyFailure: Error {}

/// The games' block, copied verbatim (Prism Symphony's `compiled` without the tier cache), game types replaced.
@MainActor
final class LegacySlot {
    private var sceneCache: FakeLevelCache?
    private var cacheLevelID: String?
    var stored: FakeLevelCache? { sceneCache }
    var storedLevelID: String? { cacheLevelID }

    func compiled(_ levelID: String, make: () -> FakeLevelCache, fail: Bool) throws -> Int {
        var cache: FakeLevelCache = (cacheLevelID == levelID ? sceneCache : nil) ?? make()
        // Released while the local copy mutates, so the cache's dictionaries are not copied.
        sceneCache = nil
        defer {
            sceneCache = cache
            cacheLevelID = levelID
        }
        cache.uses += 1
        if fail { throw InjectedBodyFailure() }
        return cache.serial * 100 + cache.uses
    }

    func shed() {
        sceneCache = nil
        cacheLevelID = nil
    }
}

@Suite("LevelSceneCacheSlot")
@MainActor
struct LevelSceneCacheSlotTests {
    /// A maker that counts and numbers its caches.
    final class Maker {
        private(set) var made: Int = 0
        func make(_ levelID: String) -> FakeLevelCache {
            made += 1
            return FakeLevelCache(levelID: levelID, serial: made)
        }
    }

    @Test("an empty slot holds nothing")
    func emptySlot() {
        let slot: LevelSceneCacheSlot<FakeLevelCache> = LevelSceneCacheSlot()
        #expect(slot.levelID == nil)
        #expect(slot.cache == nil)
    }

    @Test("the cache is made once per level and its mutations are kept")
    func reusesForSameLevel() {
        let slot: LevelSceneCacheSlot<FakeLevelCache> = LevelSceneCacheSlot()
        let maker: Maker = Maker()
        for _ in 0..<3 {
            slot.borrow(levelID: "t-001", make: { maker.make("t-001") }) { (cache: inout FakeLevelCache) in
                cache.uses += 1
            }
        }
        #expect(maker.made == 1, "one cache for three borrows of one level")
        #expect(slot.levelID == "t-001")
        #expect(slot.cache == FakeLevelCache(levelID: "t-001", serial: 1, uses: 3))
    }

    @Test("another level makes a new cache; going back makes another")
    func newCachePerLevelChange() {
        let slot: LevelSceneCacheSlot<FakeLevelCache> = LevelSceneCacheSlot()
        let maker: Maker = Maker()
        let order: [String] = ["t-001", "t-002", "t-002", "t-001"]
        var serials: [Int] = []
        for id in order {
            let serial: Int = slot.borrow(levelID: id, make: { maker.make(id) }) { (cache: inout FakeLevelCache) in
                cache.uses += 1
                return cache.serial
            }
            serials.append(serial)
        }
        #expect(serials == [1, 2, 2, 3], "only one slot: the first level's cache is gone after the switch")
        #expect(slot.cache?.levelID == "t-001")
        #expect(slot.cache?.uses == 1)
    }

    @Test("a body that throws still puts the mutated cache back for its level")
    func throwingBodyRestores() {
        let slot: LevelSceneCacheSlot<FakeLevelCache> = LevelSceneCacheSlot()
        let maker: Maker = Maker()
        #expect(throws: InjectedBodyFailure.self) {
            try slot.borrow(levelID: "t-004", make: { maker.make("t-004") }) { (cache: inout FakeLevelCache) in
                cache.uses += 1
                throw InjectedBodyFailure()
            }
        }
        #expect(slot.levelID == "t-004")
        #expect(slot.cache == FakeLevelCache(levelID: "t-004", serial: 1, uses: 1))
        let uses: Int = slot.borrow(levelID: "t-004", make: { maker.make("t-004") }) { (cache: inout FakeLevelCache) in
            cache.uses += 1
            return cache.uses
        }
        #expect(uses == 2, "the next borrow reuses the restored cache")
        #expect(maker.made == 1)
    }

    @Test("a make that throws leaves the slot as it was")
    func throwingMakeKeepsSlot() {
        let slot: LevelSceneCacheSlot<FakeLevelCache> = LevelSceneCacheSlot()
        let maker: Maker = Maker()
        slot.borrow(levelID: "t-001", make: { maker.make("t-001") }) { (cache: inout FakeLevelCache) in
            cache.uses += 1
        }
        #expect(throws: InjectedBodyFailure.self) {
            try slot.borrow(levelID: "t-002", make: { throw InjectedBodyFailure() }) { (_: inout FakeLevelCache) in }
        }
        #expect(slot.levelID == "t-001")
        #expect(slot.cache == FakeLevelCache(levelID: "t-001", serial: 1, uses: 1))
    }

    @Test("drop empties the slot and the next borrow makes the cache again")
    func dropEmpties() {
        let slot: LevelSceneCacheSlot<FakeLevelCache> = LevelSceneCacheSlot()
        let maker: Maker = Maker()
        slot.borrow(levelID: "t-001", make: { maker.make("t-001") }) { (_: inout FakeLevelCache) in }
        slot.drop()
        #expect(slot.levelID == nil)
        #expect(slot.cache == nil)
        slot.drop()
        #expect(slot.cache == nil, "dropping an empty slot is harmless")
        slot.borrow(levelID: "t-001", make: { maker.make("t-001") }) { (_: inout FakeLevelCache) in }
        #expect(maker.made == 2, "the same level is made again after a drop")
    }

    @Test("the slot agrees with the games' block step by step")
    func matchesLegacyBlock() {
        let slot: LevelSceneCacheSlot<FakeLevelCache> = LevelSceneCacheSlot()
        let legacy: LegacySlot = LegacySlot()
        let slotMaker: Maker = Maker()
        let legacyMaker: Maker = Maker()
        // (level, body throws, shed before)
        let script: [(String, Bool, Bool)] = [("t-001", false, false), ("t-001", false, false), ("t-001", true, false),
                                              ("t-002", false, false), ("t-002", true, false), ("t-002", false, true),
                                              ("t-001", false, false), ("t-001", false, true), ("t-003", true, false)]
        for (step, (id, fails, shedFirst)) in script.enumerated() {
            if shedFirst {
                slot.drop()
                legacy.shed()
            }
            let new: Int? = try? slot.borrow(levelID: id, make: { slotMaker.make(id) }) {
                (cache: inout FakeLevelCache) throws -> Int in
                cache.uses += 1
                if fails { throw InjectedBodyFailure() }
                return cache.serial * 100 + cache.uses
            }
            let old: Int? = try? legacy.compiled(id, make: { legacyMaker.make(id) }, fail: fails)
            #expect(new == old, "step \(step): result")
            #expect(slot.cache == legacy.stored, "step \(step): stored cache")
            #expect(slot.levelID == legacy.storedLevelID, "step \(step): stored level")
            #expect(slotMaker.made == legacyMaker.made, "step \(step): caches made")
        }
    }
}
