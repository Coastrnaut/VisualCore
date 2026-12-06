// BundledCatalogCacheTests — feature R03-G06-08 T-R03G0608-003 (agent B) (plan §BundledCatalogCache; the catalog
// cache lifted from the five Round 3 games). The cache runs its loader once, at creation, and replays the result:
// - a counting loader is called exactly once across three `catalog()` calls, which return the same value;
// - a failing loader's typed error is thrown, equal, on every one of three calls, and the loader ran once;
// - `level(_:in:level:id:)` finds the first entry with the id, gives nil for an unknown id and an empty list, and
//   resolves a duplicate id to the first entry.
// Explicit types, plain loops; no clock, no random source, no bundle.
import Testing
import VisualCoreSimulation

/// The typed failure of the test loaders.
private enum TestFailure: Error, Equatable {
    /// The test catalog could not be read.
    case unreadable
}

/// A level of the test catalog.
private struct Level: Sendable, Equatable {
    /// The level's identifier.
    let id: String
    /// A value telling two levels with the same identifier apart.
    let value: Int
}

/// An entry of the test catalog: a level and a tag.
private struct Entry: Sendable, Equatable {
    /// The entry's level.
    let level: Level
    /// A tag telling two entries apart.
    let tag: String
}

/// The cache under test: an integer catalog and the test failure.
private typealias TestCache = BundledCatalogCache<Int, TestFailure>

@Suite struct BundledCatalogCacheTests {

    /// The level with `id` in `entries`, through the shared lookup.
    private static func lookUp(_ id: String, in entries: [Entry]) -> Level? {
        TestCache.level(id, in: entries, level: { (entry: Entry) -> Level in entry.level },
                        id: { (level: Level) -> String in level.id })
    }

    /// Three entries with the identifiers a, b and a again (the duplicate carries other values).
    private static let entries: [Entry] = [
        Entry(level: Level(id: "a", value: 1), tag: "first"),
        Entry(level: Level(id: "b", value: 2), tag: "second"),
        Entry(level: Level(id: "a", value: 3), tag: "third"),
    ]

    @Test func loaderRunsOnceAndTheValueIsReplayed() throws {
        var calls: Int = 0
        let cache: TestCache = TestCache(load: { () throws(TestFailure) -> Int in
            calls += 1
            return 42
        })
        #expect(calls == 1)
        var values: [Int] = []
        for _ in 0..<3 {
            values.append(try cache.catalog())
        }
        #expect(values == [42, 42, 42])
        #expect(calls == 1)
    }

    @Test func failureIsReplayedEqualOnEveryCall() {
        var calls: Int = 0
        let cache: TestCache = TestCache(load: { () throws(TestFailure) -> Int in
            calls += 1
            throw TestFailure.unreadable
        })
        #expect(calls == 1)
        var failures: [TestFailure] = []
        for _ in 0..<3 {
            do {
                let value: Int = try cache.catalog()
                Issue.record("expected the loader's failure, got \(value)")
            } catch {
                failures.append(error)
            }
        }
        #expect(failures == [TestFailure.unreadable, TestFailure.unreadable, TestFailure.unreadable])
        #expect(calls == 1)
    }

    @Test func levelFindsTheEntryWithTheID() {
        #expect(Self.lookUp("b", in: Self.entries) == Level(id: "b", value: 2))
    }

    @Test func levelIsNilForAnUnknownID() {
        #expect(Self.lookUp("z", in: Self.entries) == nil)
    }

    @Test func levelIsNilForAnEmptyList() {
        #expect(Self.lookUp("a", in: []) == nil)
    }

    @Test func duplicateIDResolvesToTheFirstEntry() {
        #expect(Self.lookUp("a", in: Self.entries) == Level(id: "a", value: 1))
    }
}
