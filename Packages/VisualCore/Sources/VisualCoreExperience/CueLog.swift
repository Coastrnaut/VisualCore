// CueLog — feature R03-G05-10 T-R03G0510-004 (agent C) (FR-R03G0510-012; research R2 P8; contract
// specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The bounded log of cue presentations that the
// four round-three presenters kept by hand in `present` (append, then drop the oldest beyond 64): the same rule once.
// No clock, no UIKit.

/// A log of the newest `limit` cues, oldest first.
///
/// `append` adds a cue at the end and drops the oldest ones beyond ``limit``, exactly as
/// `log.append(cue); if log.count > limit { log.removeFirst(log.count - limit) }`. Cost: O(1) amortised per append
/// while below the limit, O(limit) when one is dropped. Deterministic.
public struct CueLog<Cue> {
    /// The most cues kept; a negative limit given to ``init(limit:)`` is kept as 0.
    public let limit: Int
    /// The cues kept, oldest first, at most ``limit``.
    public private(set) var entries: [Cue] = []

    /// An empty log keeping at most `limit` cues (0 when `limit` is negative).
    ///
    /// Cost: O(1).
    public init(limit: Int) {
        self.limit = max(limit, 0)
    }

    /// Adds `cue` at the end, then drops the oldest cues beyond ``limit``.
    ///
    /// Cost: O(1) amortised, O(limit) when a cue is dropped.
    public mutating func append(_ cue: Cue) {
        entries.append(cue)
        if entries.count > limit { entries.removeFirst(entries.count - limit) }
    }

    /// Removes every cue.
    ///
    /// Cost: O(count).
    public mutating func removeAll() {
        entries.removeAll()
    }
}

extension CueLog: Sendable where Cue: Sendable {}

extension CueLog: Equatable where Cue: Equatable {}
