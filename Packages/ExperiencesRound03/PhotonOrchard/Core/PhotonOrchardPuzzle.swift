// PhotonOrchardPuzzle — feature R03-G17-01 T-R03G1701-015 (agent C) (FR-R03G1701-010; User Story 5; SC-R03G1701-006;
// contracts/photon-orchard-core.md). Photon Orchard expressed as a puzzle contract (`PuzzleRules`) so R03-G17-02 and
// R03-G17-03 can certify levels with `PuzzleValidator`: a state is the direction of every prism (`PhotonSetting`,
// pinned prisms included), a move is the shared `DialTurn` of one prism (control = the prism index, 0 … n − 1; no game
// type of its own), the moves of a state are `PhotonOrchardField.turns` (each turnable prism in prism order, +1 before
// −1; no prism dial stops, so the list is the same in every state), `apply` forwards to `PhotonOrchardField.turned`,
// the one turn rule the play also uses, so it returns nil exactly where a play turn of that prism is refused for its
// prism (no such prism, pinned), and a state is solved exactly when `PhotonOrchardField.judge` says `solved` (so never
// on a level marked `certifiedImpossible`). The rules carry no budget, ticks, outcome, undo or redo: those belong to
// the play, and a move here is exactly a play turn. Integers only; no clock, no random source.
// R03-G17-02 T-R03G1702-002 (lead) adds the board rule `isBoard` in an extension: the starts the solver accepts.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Photon Orchard level as a puzzle contract.
public struct PhotonOrchardPuzzle: PuzzleRules {
    /// The direction of every prism, one per prism in stored order (pinned prisms keep the level's directions).
    public typealias State = PhotonSetting

    /// One direction step of one prism (control k: prism k, 0 … n − 1; direction +1 or −1): the shared
    /// VisualCoreMath dial step.
    public typealias Move = DialTurn

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g17-photon-orchard"

    /// The level whose lattice, emitters, prisms, fruits, leaves and pins decide the results.
    public let level: PhotonOrchardLevel

    /// The rules of `level`. Cost O(1).
    public init(level: PhotonOrchardLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(prisms).
    public var start: PhotonSetting { level.startSetting }

    /// The prism steps allowed in `state` (``PhotonOrchardField/turns(_:_:)``): per turnable prism k in prism order,
    /// (k, +1) then (k, −1); 2 to 8 moves. Deterministic; cost O(prisms).
    public func moves(in state: PhotonSetting) -> [DialTurn] {
        PhotonOrchardField.turns(level, state)
    }

    /// The setting after `move` (``PhotonOrchardField/turned(_:_:_:)``: one direction step wrapping −z ↔ +x), or nil
    /// exactly where that step is not allowed: a control of no prism 0 … n − 1 of the level or a pinned prism.
    /// Exact; cost O(prisms).
    public func apply(_ move: DialTurn, to state: PhotonSetting) -> PhotonSetting? {
        PhotonOrchardField.turned(level, state, move)
    }

    /// Whether `state` solves the level: ``PhotonOrchardField/judge(_:_:)`` is `solved` (every fruit ripe, no beam
    /// lost; never on a `certifiedImpossible` level). Deterministic; cost one judgement (at most 4 beams of at most
    /// 2,885 cells each).
    public func isSolved(_ state: PhotonSetting) -> Bool {
        PhotonOrchardField.judge(level, state) == .solved
    }
}

extension PhotonOrchardPuzzle {
    /// Whether `state` is a setting the player can hold (R03-G17-02 FR-R03G1702-007): exactly one direction per prism
    /// (the count equals the level's prism count), every direction 0 … 5 (+x, +y, +z, −x, −y, −z) and every pinned
    /// prism at its level direction. The solver refuses any other start before work. Deterministic; cost
    /// O(prisms + pinned).
    public func isBoard(_ state: PhotonSetting) -> Bool {
        guard state.directions.count == level.prismCells.count else { return false }
        for direction in state.directions where direction < 0 || direction >= PhotonOrchardField.domainSize {
            return false
        }
        for prism in level.pinned where state.directions[prism] != level.prismDirections[prism] { return false }
        return true
    }
}
