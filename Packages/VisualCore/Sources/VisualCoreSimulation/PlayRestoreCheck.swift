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
