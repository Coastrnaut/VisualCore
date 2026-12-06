// CodedPartCache — feature R03-G06-06 T-R03G0606-042 (convergence round 2; CLAUDE.md rule 13). The coded-part cache
// that Gradient Locksmith and Color Alchemy Spires each held privately in their lit drawings, lifted so later lit games
// share one copy: a coded copy of each part's mesh is kept per part key together with the snapshot mesh it was made
// from, and is made again only when that part's mesh changed, so a state change codes only the parts whose mesh moved
// and the shared `LitPartDrawing` rebuilds only those renderers.
//
// One pass (`code(_:key:source:label:coding:)`) walks the parts in the caller's order: a key whose kept entry has an
// equal source mesh reuses it, every other part is coded by the caller's closure and counted in `codings`; entries of
// keys absent from the pass are dropped. A part the coding refused carries its failure text; the pass reports them as
// "codes: <label>: <failure>; …" in part order (`failureReason`), nil while every part is coded. The coding rule, the
// neutral copy of a refused part and the failure text are the caller's. Pure CPU: no GL call, deterministic.
import VisualCoreScenes

/// A per-key cache of coded part meshes: each part is coded again only when its source mesh changed (see the file
/// header).
///
/// Range: any hashable key; the caller's part order is kept. Cost: one pass is O(parts) dictionary work plus the
/// codings of the changed parts and an O(vertices) mesh comparison per kept part. Deterministic: the same passes give
/// the same entries, counts and reasons.
public struct CodedPartCache<Key: Hashable & Sendable>: Sendable {
    /// One part's coded copy and the mesh it was made from.
    ///
    /// Range: `failure` nil when coded; otherwise the copy is the caller's neutral copy. Cost: O(1).
    public struct Entry: Sendable, Equatable {
        /// The snapshot mesh the copy was made from (the copy is reused while the part's mesh equals it).
        public let source: Mesh
        /// The coded copy handed to the shared drawing.
        public let mesh: Mesh
        /// Why the coding refused the part (the copy is then the caller's neutral copy); nil when coded.
        public let failure: String?

        /// An entry of `mesh` coded from `source`, refused with `failure` (nil when coded). Cost: O(1).
        public init(source: Mesh, mesh: Mesh, failure: String?) {
            self.source = source
            self.mesh = mesh
            self.failure = failure
        }
    }

    /// The result of one pass: the entries in part order and the failure reason of the pass.
    ///
    /// Cost: O(1). Deterministic.
    public struct Pass: Sendable, Equatable {
        /// One entry per part of the pass, in the order the parts were given.
        public let entries: [Entry]
        /// "codes: <label>: <failure>; …" over the refused parts in part order; nil while every part is coded.
        public let failureReason: String?

        /// A pass of `entries` with `failureReason`. Cost: O(1).
        public init(entries: [Entry], failureReason: String?) {
            self.entries = entries
            self.failureReason = failureReason
        }
    }

    /// The entries of the last pass by part key (empty before the first pass).
    public private(set) var entries: [Key: Entry] = [:]

    /// The number of coded copies made since creation (a reused entry does not count). Range: ≥ 0.
    public private(set) var codings: Int = 0

    /// An empty cache: no entries, no codings. Cost: O(1).
    public init() {}

    /// The kept entry of `key`, or nil when the last pass had no such part. Cost: O(1).
    public subscript(key: Key) -> Entry? { entries[key] }

    /// Codes `parts` in order: a part whose key holds an entry with a source equal to `source(part)` reuses it, every
    /// other part gets `coding(part)` and increments `codings`. The kept entries become exactly those of this pass (a
    /// key seen twice keeps its last entry). `label(part)` is asked only for a refused part and prefixes its failure
    /// in the reason.
    ///
    /// - Returns: the entries in part order and "codes: " followed by the "<label>: <failure>" items joined by "; ",
    ///   or nil when no part was refused.
    /// Cost: O(parts) plus the codings of the changed parts and one mesh comparison per kept part. No GL call.
    public mutating func code<Part>(_ parts: [Part], key: (Part) -> Key, source: (Part) -> Mesh,
                                    label: (Part) -> String, coding: (Part) -> Entry) -> Pass {
        var next: [Key: Entry] = [:]
        var list: [Entry] = []
        var failures: [String] = []
        list.reserveCapacity(parts.count)
        for part in parts {
            let partKey: Key = key(part)
            let entry: Entry
            if let kept = entries[partKey], kept.source == source(part) {
                entry = kept
            } else {
                entry = coding(part)
                codings += 1
            }
            next[partKey] = entry
            if let failure = entry.failure { failures.append("\(label(part)): \(failure)") }
            list.append(entry)
        }
        entries = next
        let reason: String? = failures.isEmpty ? nil : "codes: " + failures.joined(separator: "; ")
        return Pass(entries: list, failureReason: reason)
    }
}
