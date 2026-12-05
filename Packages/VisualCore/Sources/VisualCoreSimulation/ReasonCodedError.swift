// ReasonCodedError — feature R03-G05-08 T-R03G0508-005 (agent A) (research D1 L1). An error with a stable reason
// code, so a generic caller (the default `prepare(seed:)` of `PuzzleExperienceCore`) can report a game's catalog
// error with the same code the game's own core reported (`error.reasonCode`, for example "r3-g03.curriculum").

/// An error that names itself with a stable reason code.
///
/// Cost: O(1) per member. Deterministic.
public protocol ReasonCodedError: Error {
    /// The stable reason code of the error, for example "r3-g03.curriculum".
    var reasonCode: String { get }
}
