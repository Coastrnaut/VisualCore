// BesselFountainPuzzle — feature R03-G07-01 T-R03G0701-013 (agent C) (FR-R03G0701-006, 010; User Story 5;
// clarification 4; spec decision "Puzzle contract", edge case "Mode wrap"; contracts/bessel-fountain-core.md). Bessel
// Fountain expressed as a puzzle contract (`PuzzleRules`) so R03-G07-02 and R03-G07-03 can certify levels with
// `PuzzleValidator`: a state is every slot's (mode, level) in slot order (`FountainSetting`, fixed slots included),
// the moves are, for each adjustable slot in slot order, mode +1 and mode −1 (full slots only), then level +1 and
// level −1, and a state is solved exactly when `BesselFountainBasin.judge` says the fountain rises (the win predicate,
// independent of any budget or certificate). The move list is the same for every state of the level, like Gradient
// Locksmith's; `apply` forwards to `BesselFountainPlay.stepped`, so it returns nil exactly where a play step is
// refused for its slot, kind, direction, level limit or pump (a level step beyond ±L and one that overruns the pump
// are listed but refused). A full slot of two modes reaches the same mode by +1 and by −1 (two moves, one result).
// The rules carry no budget, ticks, status, undo or redo: those belong to the play, and a move here is exactly a play
// step. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// One puzzle move: a step of dial `dial` of slot `slot` by `direction` (+1 or −1).
public struct FountainMove: Sendable, Hashable, Codable {
    /// The stepped slot, 0 … slots − 1 (legal only for an adjustable slot; the mode dial only for a full slot).
    public let slot: Int
    /// The stepped dial.
    public let dial: FountainDial
    /// The direction, +1 or −1 (legal only for these).
    public let direction: Int

    /// A move of dial `dial` of `slot` by `direction` (unchecked; ``BesselFountainPuzzle/apply(_:to:)`` refuses an
    /// illegal one). Exact; cost O(1).
    public init(slot: Int, dial: FountainDial, direction: Int) {
        self.slot = slot
        self.dial = dial
        self.direction = direction
    }
}

/// The pure rules of one Bessel Fountain level as a puzzle contract.
public struct BesselFountainPuzzle: PuzzleRules {
    /// Every slot's mode and level in slot order.
    public typealias State = FountainSetting
    /// A step of one dial of an adjustable slot by ±1.
    public typealias Move = FountainMove

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g07-bessel-fountain"

    /// The level whose slots, crowns, lids and pump decide the results.
    public let level: BesselFountainLevel

    /// The rules of `level`. Cost O(1).
    public init(level: BesselFountainLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start setting (the play's start). Exact; cost O(slots).
    public var start: FountainSetting { level.startSetting }

    /// The moves in their fixed order: for each adjustable slot in slot order (`level.adjustableSlots`), mode +1 and
    /// mode −1 (full slots only), then level +1 and level −1 (at most 16 moves); the same list for every state of the
    /// level, and empty when `state` does not hold one term per slot. A listed move may still be refused by
    /// ``apply(_:to:)`` (±L, pump). Deterministic; cost O(slots).
    public func moves(in state: FountainSetting) -> [FountainMove] {
        guard state.slots.count == level.slots.count else { return [] }
        var result: [FountainMove] = []
        for slot in level.adjustableSlots {
            if level.slots[slot].kind == .full {
                result.append(FountainMove(slot: slot, dial: .mode, direction: 1))
                result.append(FountainMove(slot: slot, dial: .mode, direction: -1))
            }
            result.append(FountainMove(slot: slot, dial: .level, direction: 1))
            result.append(FountainMove(slot: slot, dial: .level, direction: -1))
        }
        return result
    }

    /// The setting after `move` (``BesselFountainPlay/stepped(_:setting:slot:dial:direction:)``), or nil exactly
    /// where that step is refused: a slot outside the basin, a fixed slot, the mode dial of an amplitude slot, a
    /// direction other than ±1, a level beyond ±L, a level step over the pump, or a `state` that does not hold one
    /// term per slot. Exact; cost O(slots + modes).
    public func apply(_ move: FountainMove, to state: FountainSetting) -> FountainSetting? {
        let result: Result<FountainSetting, FountainRejectReason> = BesselFountainPlay.stepped(
            level, setting: state, slot: move.slot, dial: move.dial, direction: move.direction)
        switch result {
        case .success(let setting): return setting
        case .failure: return nil
        }
    }

    /// Whether `state` raises the fountain: ``BesselFountainBasin/judge(_:setting:)`` reports it rising (every crown
    /// passed, no lid touched); never true for a setting of another length. Deterministic; cost of one judgement.
    public func isSolved(_ state: FountainSetting) -> Bool {
        BesselFountainBasin.judge(level, setting: state).rises
    }
}

// Board rule — feature R03-G07-02 T-006 (agent B) (FR-R03G0702-007, 011; clarification 8; research D13; contract
// specs/r03-g07-02-deterministic-solver-proof-and-repl/contracts/bessel-fountain-solver.md). Additive: the settings a
// player can hold on the level. The pump is counted as `BesselFountainPlay.stepped` counts it: Σ |level| over every
// slot, fixed slots included.
extension BesselFountainPuzzle {
    /// Whether `state` is a setting the player can hold: one term per slot; every fixed slot at its term (its mode and
    /// level); every amplitude slot at its mode; every full slot's mode in its allowed list; every |level| ≤ L; and
    /// Σ |level| over every slot (fixed slots included, as the play's pump rule counts it) ≤ the pump. False for a
    /// setting of another length; never traps.
    ///
    /// Range: any `state`. Cost: O(slots · modes). Deterministic; depends only on the level and `state`.
    public func isBoard(_ state: FountainSetting) -> Bool {
        guard state.slots.count == level.slots.count else { return false }
        var drawn: Int = 0
        for index in 0..<level.slots.count {
            let slot: FountainSlot = level.slots[index]
            let term: DrumTerm = state.slots[index]
            switch slot.kind {
            case .fixed:
                if term.mode != slot.mode || term.level != slot.level { return false }
            case .amplitude:
                if term.mode != slot.mode { return false }
            case .full:
                if !slot.modes.contains(term.mode) { return false }
            }
            if term.level < -level.limit || term.level > level.limit { return false }
            drawn += abs(term.level)
        }
        return drawn <= level.pump
    }
}
