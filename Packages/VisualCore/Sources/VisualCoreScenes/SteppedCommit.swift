// SteppedCommit — feature R03-G04-06 T-R03G0406-004 (FR-R03G0406-012; research D1; contract
// specs/r03-g04-06-touch-and-spatial-interaction/contracts/interaction.md). The applied-count mapping of a stepped
// control, lifted from Prism Symphony's interaction (R03-G03-06 clarification 1) so Harmonic Archipelago does not copy
// it: a pending count k of places on a control with `places` values becomes one step when k = ±1 and one set to the
// wrapped place otherwise, so a gesture, a key press or an accessibility adjustment costs one move however far it
// reaches. Pure Int arithmetic; no clock, no randomness, no UIKit.

/// The one action a pending count of places becomes when it is applied.
///
/// Range: see ``resolve(current:count:places:)``. Cost: O(1). Deterministic.
public enum SteppedCommit {
    /// What a pending count becomes.
    ///
    /// Range: `.step` carries +1 or −1; `.set` carries an index in 0 ..< places. Cost: O(1). Deterministic.
    public enum Outcome: Sendable, Equatable {
        /// One step of +1 or −1 place (the game's tune or turn action).
        case step(Int)
        /// A set to this place, in 0 ..< places (the game's set action).
        case set(index: Int)
    }

    /// The outcome of applying `count` places to a control at `current` of `places` values.
    ///
    /// The count is first clamped to −(places − 1) … places − 1; a clamped count of ±1 is `.step`, any other non-zero
    /// count is `.set(index: ((current + k) mod places + places) mod places)`.
    ///
    /// Range: nil when `count` is 0, `places` is below 2 or `current` is outside 0 ..< places. Cost: O(1).
    /// Deterministic.
    public static func resolve(current: Int, count: Int, places: Int) -> Outcome? {
        guard count != 0, places >= 2, current >= 0, current < places else { return nil }
        let limit: Int = places - 1
        let clamped: Int = min(max(count, -limit), limit)
        if clamped == 1 || clamped == -1 { return .step(clamped) }
        return .set(index: ((current + clamped) % places + places) % places)
    }

    /// The place `value` wrapped into 0 ..< places: ((value mod places) + places) mod places (R03-G06-06 research D8,
    /// lift L2, the wrapped place of Prism Symphony's interaction and input map, Harmonic Archipelago's input map and
    /// Ripple Clockwork's and Harmonic Helix's preview). Computed as r = value % places, then r + places when r < 0,
    /// which equals the formula and cannot overflow.
    ///
    /// Range: 0 when `places` is below 1; otherwise 0 ..< places for any `value`. Cost: O(1). Deterministic.
    public static func wrap(_ value: Int, places: Int) -> Int {
        guard places >= 1 else { return 0 }
        let remainder: Int = value % places
        return remainder < 0 ? remainder + places : remainder
    }
}

extension SteppedCommit {
    /// The one-step direction of applying `count` places to a control at `current` of `places` values: ±1 when
    /// ``resolve(current:count:places:)`` is `.step(±1)`, nil otherwise (`.set`, or nil for count 0, fewer than two
    /// places or `current` outside 0 ..< places) (R03-G07-06 research D8, lift L7: Gradient Locksmith's
    /// `commitAction(wheel:count:offsets:tick:)` mapping, so a game whose twists are limited to ±1 sends one step or
    /// nothing).
    ///
    /// Exactly the resolve mapping: the count is clamped first, so with two places any non-zero count is a step (as
    /// `resolve` gives); with three or more places a count beyond ±1 is a set and gives nil.
    ///
    /// Range: −1, +1 or nil. Cost: O(1). Deterministic.
    public static func unitStep(current: Int, count: Int, places: Int) -> Int? {
        guard case .step(let direction)? = resolve(current: current, count: count, places: places) else { return nil }
        return direction
    }
}
