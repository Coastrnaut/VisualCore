// GuideCelebrationClock — feature R03-G03-10, task T-R03G0310-030 (FR-R03G0310-012; plan A4). The solve celebration's
// clock of a puzzle presenter: from the first frame that shows a solve, the glow follows
// `GuideCelebration.glowFactor(t:reduced:)` over the time since that frame; a new solve (another fingerprint) restarts
// it and any unsolved frame clears it. Lifted from Harmonic Helix, Ripple Clockwork and Prism Symphony, whose
// presenters each held the same few lines (owner ruling of 2026-12-03: maximal reuse). The clue title of a guide
// panel's clue button, which the three presenters also repeated, lives here too, beside the guide settings.
import Foundation

/// The clock of one presenter's solve celebration: the fingerprint of the solved play being celebrated and the frame
/// time its celebration started.
///
/// Cost: O(fingerprint length) per frame (one string comparison). Deterministic: the factor depends only on the
/// arguments of the calls so far.
public struct GuideCelebrationClock: Equatable, Sendable {
    /// The fingerprint of the solved play being celebrated; nil when the last frame was not solved.
    public private(set) var fingerprint: String?
    /// The frame time the current celebration started; nil when the last frame was not solved.
    public private(set) var start: Double?

    /// A clock with no celebration.
    public init() {}

    /// The glow factor of a frame at `time` (seconds): 1 when `solved` is false (and the celebration is cleared);
    /// otherwise `GuideCelebration.glowFactor(t: time − start, reduced:)`, where start is the time of the first frame
    /// that showed this `fingerprint` solved. A non-finite or negative `time` counts as 0.
    ///
    /// Range: 1 … 1.6 (normal), 1 … 1.25 (reduced). Cost: O(fingerprint length). Deterministic.
    public mutating func factor(solved: Bool, fingerprint: String, time: Double, reduced: Bool) -> Double {
        guard solved else {
            self.fingerprint = nil
            start = nil
            return 1
        }
        let now: Double = time.isFinite ? max(0, time) : 0
        if self.fingerprint != fingerprint {
            self.fingerprint = fingerprint
            start = now
        }
        return GuideCelebration.glowFactor(t: now - (start ?? now), reduced: reduced)
    }
}

extension GuideSettings {
    /// The title of a guide panel's clue button for the panel's clue setting `clues` (0 follow the system, 1 on,
    /// 2 off; any other value reads as the system): "Clues: system", "Clues: on" or "Clues: off".
    ///
    /// Cost: O(1). Deterministic.
    public static func cluesTitle(_ clues: Int) -> String {
        switch clues {
        case 1: "Clues: on"
        case 2: "Clues: off"
        default: "Clues: system"
        }
    }
}
