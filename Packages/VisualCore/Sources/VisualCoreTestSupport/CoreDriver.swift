// CoreDriver.swift — feature R03-G04-09 T-R03G0409-004 (agent B) (research D9 L1; analysis amendment A4): the core
// driver of the round-three games' save and session tests (the tick of the next action, `act`, `must`, the state
// digest over the shared `DigestBuilder` and the watch-to-end loop), lifted from Prism Symphony's, Ripple
// Clockwork's, Harmonic Helix's and Harmonic Archipelago's local drivers so no game holds a copy. Test-only (rule
// R5). Ticks, refusal texts and digests are byte-equal to the copies'. No clock, no random source, no file access.
import Foundation
import VisualCoreExperience

/// Why a driven action failed: the text the games' local `…StateError.refused` carried, byte for byte.
public enum CoreDriverError: Error, Equatable, Sendable, CustomStringConvertible {
    /// The action "<control> <values>: <result code>" was refused.
    case refused(String)

    /// The refusal text alone. Cost: O(1).
    public var description: String {
        switch self {
        case .refused(let text): return text
        }
    }
}

/// How a watch-to-end loop finished: the accepted steps, the refusal that ended it (nil when the limit came first)
/// and whether that refusal changed the state digest.
public struct WatchRun: Sendable, Equatable {
    /// The number of accepted steps before the refusal or the limit.
    public let steps: Int
    /// The first refused step's result, or nil when `limit` steps were all accepted.
    public let end: ActionResult?
    /// Whether the digest read after the refused step differs from the one read before it; false without a
    /// refusal or without a digest reader.
    public let refusalChangedDigest: Bool

    /// A finished loop. Cost: O(1).
    public init(steps: Int, end: ActionResult?, refusalChangedDigest: Bool) {
        self.steps = steps
        self.end = end
        self.refusalChangedDigest = refusalChangedDigest
    }

    /// Whether a refused step ended the loop within its limit. Cost: O(1).
    public var ended: Bool { end != nil }

    /// The watch-to-end loop of the games' session tests over any stepper (a session host's `act("watch.step")`):
    /// `step` until it is refused or `limit` steps were accepted; `digest` is read before each step and after the
    /// refused one (the overload without it reads nothing). Cost: at most `limit` + 1 `step` calls.
    public static func watchToEnd(limit: Int, step: () throws -> ActionResult,
                                  digest: () throws -> String) rethrows -> WatchRun {
        var steps: Int = 0
        while steps < limit {
            let before: String = try digest()
            let stepped: ActionResult = try step()
            if stepped.isAccepted {
                steps += 1
                continue
            }
            let after: String = try digest()
            return WatchRun(steps: steps, end: stepped, refusalChangedDigest: after != before)
        }
        return WatchRun(steps: steps, end: nil, refusalChangedDigest: false)
    }

    /// The watch-to-end loop without a digest (Harmonic Helix's loop): `refusalChangedDigest` is always false. A
    /// separate overload rather than a default closure, so a non-throwing `step` needs no `try`. Cost: at most
    /// `limit` + 1 `step` calls.
    public static func watchToEnd(limit: Int, step: () throws -> ActionResult) rethrows -> WatchRun {
        try watchToEnd(limit: limit, step: step, digest: { "" })
    }
}

/// A core and the tick of the last action: every action carries a tick one above the one before, so a play never
/// refuses it as stale. Generic over the shared `ExperienceCore`; a game adds its own steps (solve a level, open a
/// set) in an extension constrained to its core. A value type: copies drive independent cores. Deterministic.
public struct CoreDriver<Core: ExperienceCore>: Sendable {
    /// The core being driven.
    public var core: Core
    /// The tick of the last action sent.
    public var tick: Int

    /// A driver of `core` whose next action is at `tick` + 1. Cost: O(1).
    public init(core: Core, tick: Int = 0) {
        self.core = core
        self.tick = tick
    }

    /// Sends `control` with `values` at the next tick (the tick is raised first, as in the games' copies) and
    /// returns the core's result. Cost: one `apply`.
    public mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
        tick += 1
        return core.apply(ExperienceAction(control: control, values: values, step: tick))
    }

    /// Sends `control` with `values`; throws `CoreDriverError.refused("<control> <values>: <code>")` when it is
    /// refused (the tick stays raised, as in the copies). Cost: one `apply`.
    public mutating func must(_ control: String, _ values: [Double] = []) throws(CoreDriverError) {
        let result: ActionResult = act(control, values)
        guard result == .accepted else {
            throw .refused("\(control) \(values): \(result.code)")
        }
    }

    /// The state digest of the driven core in `domain` (the games pass their experience id), as the engine
    /// computes it. Cost: one `writeDigest` and one SHA-256.
    public func digest(domain: String) throws(DigestError) -> String {
        try Self.digest(core, domain: domain)
    }

    /// The state digest of `core` in `domain`: `DigestBuilder(domain:)`, `writeDigest(into:)`, `finish().hex`.
    /// Cost: one `writeDigest` and one SHA-256.
    public static func digest(_ core: Core, domain: String) throws(DigestError) -> String {
        var builder: DigestBuilder = DigestBuilder(domain: domain)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// Sends `control` with `values` until it is refused or `limit` steps were accepted; with a `domain` the digest
    /// is read before each step and after the refused one. Cost: at most `limit` + 1 `apply` calls.
    public mutating func watchToEnd(limit: Int, control: String = "watch.step", values: [Double] = [],
                                    domain: String? = nil) throws(DigestError) -> WatchRun {
        var steps: Int = 0
        while steps < limit {
            let before: String = try digestIfNamed(domain)
            let stepped: ActionResult = act(control, values)
            if stepped.isAccepted {
                steps += 1
                continue
            }
            let after: String = try digestIfNamed(domain)
            return WatchRun(steps: steps, end: stepped, refusalChangedDigest: after != before)
        }
        return WatchRun(steps: steps, end: nil, refusalChangedDigest: false)
    }

    /// The digest in `domain`, or "" without a domain. Cost: as `digest(domain:)`, or O(1).
    private func digestIfNamed(_ domain: String?) throws(DigestError) -> String {
        guard let domain else { return "" }
        return try digest(domain: domain)
    }
}
