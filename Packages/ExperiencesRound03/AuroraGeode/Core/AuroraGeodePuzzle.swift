// AuroraGeodePuzzle — feature R03-G23-01 T-R03G2301-014 (agent C) (FR-R03G2301-010; User Story 5; SC-R03G2301-006;
// research S5; contracts/aurora-geode-core.md). Aurora Geode expressed as a puzzle contract (`PuzzleRules`) so
// R03-G23-02 and R03-G23-03 can certify levels with `PuzzleValidator`: a state is the setting (`AuroraGeodeSetting`,
// locked sources included), a move is an `AuroraGeodeEdit` (a turn of one free source to another aim, or a step of it
// along a compass direction to an interior point no other source holds), the moves of a state are
// `AuroraGeodeCrystal.moves` (every free source in order, turns to aims 0 … 7 with the current aim skipped, then steps
// along 0 … 7), `apply` forwards to `AuroraGeodeCrystal.applied`, the one transition rule the play also uses, so it
// returns nil exactly where a play edit is refused for its source or its value (no such source, a locked source, a
// value outside 0 … 7, an unchanged aim, a step outside the crystal or onto another source), and a state is solved
// exactly when `AuroraGeodeCrystal.physicalJudge` says `solved` (the physical crystal; `certifiedImpossible` is a
// claim the search must confirm, not a rule). The rules carry no budget, ticks, outcome, undo or redo: those belong
// to the play, and a move here is exactly a play edit.
// Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Aurora Geode level as a puzzle contract.
public struct AuroraGeodePuzzle: PuzzleRules {
    /// The setting: one source (point and aim) per level source.
    public typealias State = AuroraGeodeSetting

    /// A turn or a step of one free source.
    public typealias Move = AuroraGeodeEdit

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g23-aurora-geode"

    /// The level whose crystal, sources, locks, targets and budget decide the results (the budget belongs to play).
    public let level: AuroraGeodeLevel

    /// The rules of `level`. Cost O(1).
    public init(level: AuroraGeodeLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's stored sources (the play's start). Exact; cost O(n).
    public var start: AuroraGeodeSetting { level.startSetting }

    /// The moves allowed in `state` (``AuroraGeodeCrystal/moves(_:_:)``): per free source in order, turns to aims
    /// 0 … 7 with the current aim skipped, then steps along compass directions 0 … 7 to an interior point no other
    /// source holds; at most 4 · (7 + 8) = 60 moves. Deterministic; cost O(n²) interior tests.
    public func moves(in state: AuroraGeodeSetting) -> [AuroraGeodeEdit] {
        AuroraGeodeCrystal.moves(level, state)
    }

    /// The setting after `move` (``AuroraGeodeCrystal/applied(_:_:_:)``: a turn keeps the point, a step keeps the
    /// aim), or nil exactly where `move` is not among ``moves(in:)``: a source outside 0 … n − 1, a locked source, a
    /// value outside 0 … 7, a turn to the current aim, or a step outside the crystal or onto another source. Exact;
    /// cost O(n).
    public func apply(_ move: AuroraGeodeEdit, to state: AuroraGeodeSetting) -> AuroraGeodeSetting? {
        AuroraGeodeCrystal.applied(level, state, move)
    }

    /// Whether `state` lights the target aurora: ``AuroraGeodeCrystal/physicalJudge(_:_:)`` is `solved` (every facet
    /// receives exactly its target bands). Deterministic; cost one judgement (at most 12 bands against at most 8
    /// facets).
    public func isSolved(_ state: AuroraGeodeSetting) -> Bool {
        if case .solved = AuroraGeodeCrystal.physicalJudge(level, state) { return true }
        return false
    }
}
