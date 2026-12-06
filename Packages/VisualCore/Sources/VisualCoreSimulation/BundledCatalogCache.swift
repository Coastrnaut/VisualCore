// BundledCatalogCache — feature R03-G06-08 T-R03G0608-004 (research D1 L1; contracts/persistence.md
// §VisualCoreSimulation). The load-once rule for a puzzle game's bundled catalog, lifted from the five copies Color
// Alchemy Spires (`SpireCatalogCache`), Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix
// wrote out line for line, so Gradient Locksmith does not write a sixth.
//
// A game keeps its internal `<Game>CatalogCache` enum and its members; only their bodies change: a
// `private static let loaded = BundledCatalogCache(load: …)`, a `catalog()` that returns `try loaded.catalog()`, and
// a `level(_:in:)` that calls ``BundledCatalogCache/level(_:in:level:id:)`` over the catalog's entries. Every call site
// and every byte stays the same.

/// A bundled catalog loaded exactly once, with its typed load failure kept so every later call sees the same outcome.
///
/// The cache holds the `Result` of one call of the load closure. It is a value: a game stores it in a `static let`
/// so the process loads its bundle once, lazily on first use of that property, and thread-safely by the language's
/// global initialization rule. Cost: the load's cost once; O(1) per ``catalog()`` call. Deterministic as long as the
/// load is.
public struct BundledCatalogCache<Catalog: Sendable, Failure: Error>: Sendable {
    /// The outcome of the one load: the catalog or its typed failure. `Failure` is `Sendable` because `Error` is.
    private let loaded: Result<Catalog, Failure>

    /// Runs `load` once, now, and keeps its catalog or its typed failure.
    ///
    /// The closure is not stored. Cost: one call of `load`.
    /// - Parameter load: the game's bundle load (for example `SpireCurriculum.load`); it may throw only `Failure`.
    public init(load: () throws(Failure) -> Catalog) {
        do throws(Failure) {
            loaded = .success(try load())
        } catch {
            loaded = .failure(error)
        }
    }

    /// The loaded catalog, or the same failure on every call.
    ///
    /// Cost: O(1) (a copy of the stored catalog value). Deterministic.
    /// - Throws: the `Failure` the load threw (for a game, a damaged bundle), identically on every call.
    public func catalog() throws(Failure) -> Catalog {
        switch loaded {
        case .success(let catalog): return catalog
        case .failure(let error): throw error
        }
    }

    /// The level of the first entry of `entries` whose level has id `id`, or nil.
    ///
    /// Entries are searched in order; a later entry with the same id is never returned. Cost: O(entries) calls of
    /// `level` and `levelID`, no allocation. Deterministic.
    /// - Parameters:
    ///   - id: the level id to find (compared exactly, case and Unicode canonical equivalence as `String ==`).
    ///   - entries: the catalog's entries in catalog order (any count, including none).
    ///   - level: the level of one entry.
    ///   - levelID: the id of one level.
    /// - Returns: the matching level, or nil when no entry's level has the id.
    public static func level<Entry, Level>(_ id: String, in entries: [Entry], level: (Entry) -> Level,
                                           id levelID: (Level) -> String) -> Level? {
        for entry in entries {
            let candidate = level(entry)
            if levelID(candidate) == id { return candidate }
        }
        return nil
    }
}
