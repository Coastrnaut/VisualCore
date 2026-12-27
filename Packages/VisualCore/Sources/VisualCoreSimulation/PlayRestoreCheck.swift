// PlayRestoreCheck — feature R03-G05-08 T-R03G0508-005 (agent A) (research D1 L3; contracts/persistence.md
// §VisualCoreSimulation). The verdict of a puzzle play's restore check, lifted from the three copies Prism Symphony
// (`PrismRestoreCheck`), Ripple Clockwork (`RippleClockworkPlay.RestoreCheck`) and Harmonic Archipelago
// (`ArchipelagoRestoreCheck`) wrote out case for case, so Color Alchemy Spires does not write a fourth. A game's
// `restoreCheck(level:state:)` returns it; `PuzzleSaveRefusal.check(_:)` (VisualCoreExperience) turns it into the
// save refusal.

/// Whether a saved play state can be restored as a play of its level.
///
/// A game checks the ranges first (``invalidPlay``), then the status (``statusMismatch``). Cost: O(1).
/// Deterministic.
public enum PlayRestoreCheck: Sendable, Equatable {
    /// The state is a valid play of the level; the game's restoring initializer accepts it.
    case valid
    /// A value is out of range for the level (for example the level fingerprint differs, a value lies outside the
    /// level's controls, the moves spent are outside 0 … budget, or the last tick is negative).
    case invalidPlay
    /// The values are in range but the status is neither `playing` nor exactly what a commit at those values gives.
    case statusMismatch
}

// R03-G06-08 T-R03G0608-030: the counter range and status verdict, lifted from Gradient Locksmith, Color Alchemy
// Spires, Harmonic Archipelago, Prism Symphony and Ripple Clockwork; the counter range also from Harmonic Helix.
extension PlayRestoreCheck {
    /// Whether a stored play's counters are in range: `0 ≤ movesSpent ≤ budget` and `lastTick ≥ 0`.
    ///
    /// A negative `budget` admits no value of `movesSpent`, so the result is `false`. Cost: O(1). Deterministic.
    /// - Parameters:
    ///   - movesSpent: The moves the stored play has spent; in range when in `0 … budget`.
    ///   - budget: The level's move budget; any value.
    ///   - lastTick: The stored play's last tick; in range when `≥ 0`.
    /// - Returns: `true` when both counters are in range.
    public static func countersInRange(movesSpent: Int, budget: Int, lastTick: Int) -> Bool {
        movesSpent >= 0 && movesSpent <= budget && lastTick >= 0
    }

    /// The status verdict of a stored play whose ranges already passed.
    ///
    /// ``valid`` when `stored` equals `playing` (and `committed` is then not called); ``valid`` when `stored` equals
    /// `committed()`; else ``statusMismatch``. Never returns ``invalidPlay``: the caller checks the ranges first.
    /// Cost: one call of `committed` unless `stored` is `playing`, plus at most two `==` comparisons. Deterministic
    /// when `committed` is.
    /// - Parameters:
    ///   - stored: The status the stored play carries.
    ///   - playing: The game's in-progress status.
    ///   - committed: The status a commit at the stored values gives; called at most once.
    /// - Returns: ``valid`` or ``statusMismatch``.
    public static func status<Status: Equatable>(
        _ stored: Status, playing: Status, committed: () -> Status
    ) -> PlayRestoreCheck {
        if stored == playing { return .valid }
        return stored == committed() ? .valid : .statusMismatch
    }
}

// R03-G16-08 T-R03G1608-005 (lift L1; contracts/lifts.md): the rule of an optional last tick, lifted from Polar
// Waveglass's restore check for Color Vaults.
extension PlayRestoreCheck {
    /// Whether a stored last tick is possible for a play whose tick is absent before its first accepted action.
    ///
    /// `nil` only for the untouched play: `movesSpent` 0 and `isOpen`. Otherwise at least 0 and at least
    /// `movesSpent` − 1 for an open play (the first action may carry tick 0 and every action has its own tick), or at
    /// least `movesSpent` for a judged play (the commit came after the moves). A negative `movesSpent` gives `false`.
    /// Never traps for any integer. Cost: O(1). Deterministic.
    /// - Parameters:
    ///   - lastTick: The stored last tick, or `nil`.
    ///   - movesSpent: The moves the stored play has spent; the caller has checked 0 … budget.
    ///   - isOpen: Whether the stored outcome is the game's in-progress one.
    /// - Returns: `true` when a play could have that last tick.
    public static func tickIsPossible(_ lastTick: Int?, movesSpent: Int, isOpen: Bool) -> Bool {
        guard movesSpent >= 0 else { return false }
        guard let lastTick else { return movesSpent == 0 && isOpen }
        // `movesSpent` is not negative here, so the subtraction cannot overflow.
        let least: Int = isOpen ? movesSpent - 1 : movesSpent
        return lastTick >= 0 && lastTick >= least
    }
}
