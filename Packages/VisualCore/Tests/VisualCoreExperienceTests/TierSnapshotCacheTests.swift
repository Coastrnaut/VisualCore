// TierSnapshotCacheTests — R03-G04-10 (T-R03G0410-003, research R2 L4/L5/L6). The per-tier compiled-scene cache
// that Ripple Clockwork's and Prism Symphony's presenters each held as `compiledScenes` with `compileCount`, lifted
// into VisualCoreExperience with the same semantics. Written before the code:
// - one kept value per tier: the same key and tier compile once; a frame without a change compiles nothing;
// - another key at the same tier compiles and replaces that tier's kept value (the old key compiles again after);
// - tiers are independent: a key kept at tier 1 is not reused at tier 2;
// - a thrown compile keeps the tier's earlier value and does not count;
// - `keepOnly(tier:)` drops every other tier's value (nil drops all) and leaves the count as it was.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience

/// A compile failure of the tests.
private struct CompileFailure: Error, Equatable {}

@Suite struct TierSnapshotCacheTests {
    /// The cache under test: string keys, string values.
    typealias Cache = TierSnapshotCache<String, String>

    /// The value made for `key` at `tier`, counting the call in `calls`.
    static func make(_ key: String, _ tier: Int, calls: inout Int) -> String {
        calls += 1
        return "\(key)@\(tier)"
    }

    @Test func sameKeyAndTierCompileOnce() {
        var cache: Cache = Cache()
        var calls: Int = 0
        for _ in 0..<5 {
            let value: String = cache.value(key: "a", tier: 1) { Self.make("a", 1, calls: &calls) }
            #expect(value == "a@1")
        }
        #expect(calls == 1)
        #expect(cache.compileCount == 1)
        #expect(cache.keptTiers == [1])
    }

    @Test func newKeyReplacesTheTiersValue() {
        var cache: Cache = Cache()
        var calls: Int = 0
        _ = cache.value(key: "a", tier: 0) { Self.make("a", 0, calls: &calls) }
        let second: String = cache.value(key: "b", tier: 0) { Self.make("b", 0, calls: &calls) }
        #expect(second == "b@0")
        #expect(cache.compileCount == 2)
        // One value per tier: "a" was replaced and compiles again.
        _ = cache.value(key: "a", tier: 0) { Self.make("a", 0, calls: &calls) }
        #expect(cache.compileCount == 3)
        #expect(calls == 3)
        #expect(cache.keptTiers == [0])
    }

    @Test func tiersAreIndependent() {
        var cache: Cache = Cache()
        var calls: Int = 0
        for tier in 0...3 {
            _ = cache.value(key: "a", tier: tier) { Self.make("a", tier, calls: &calls) }
        }
        #expect(cache.compileCount == 4)
        #expect(cache.keptTiers == [0, 1, 2, 3])
        for tier in 0...3 {
            let value: String = cache.value(key: "a", tier: tier) { Self.make("a", tier, calls: &calls) }
            #expect(value == "a@\(tier)")
        }
        #expect(cache.compileCount == 4)
        #expect(calls == 4)
    }

    @Test func thrownCompileKeepsTheEarlierValue() throws {
        var cache: Cache = Cache()
        var calls: Int = 0
        _ = cache.value(key: "a", tier: 2) { Self.make("a", 2, calls: &calls) }
        #expect(throws: CompileFailure.self) {
            _ = try cache.value(key: "b", tier: 2) { () throws -> String in throw CompileFailure() }
        }
        #expect(cache.compileCount == 1)
        let kept: String = cache.value(key: "a", tier: 2) { Self.make("a", 2, calls: &calls) }
        #expect(kept == "a@2")
        #expect(cache.compileCount == 1)
        #expect(calls == 1)
    }

    @Test func keepOnlyDropsOtherTiers() {
        var cache: Cache = Cache()
        var calls: Int = 0
        for tier in 0...3 {
            _ = cache.value(key: "a", tier: tier) { Self.make("a", tier, calls: &calls) }
        }
        cache.keepOnly(tier: 2)
        #expect(cache.keptTiers == [2])
        #expect(cache.compileCount == 4)
        _ = cache.value(key: "a", tier: 2) { Self.make("a", 2, calls: &calls) }
        #expect(cache.compileCount == 4)
        _ = cache.value(key: "a", tier: 0) { Self.make("a", 0, calls: &calls) }
        #expect(cache.compileCount == 5)
        cache.keepOnly(tier: nil)
        #expect(cache.keptTiers.isEmpty)
        #expect(cache.compileCount == 5)
    }
}
