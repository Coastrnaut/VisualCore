// GradientLocksmithPuzzle — feature R03-G06-01 T-R03G0601-014 (agent C) (FR-R03G0601-010; User Story 5;
// clarification 5; spec decision "Puzzle contract"; contracts/gradient-locksmith-core.md). Gradient Locksmith
// expressed as a puzzle contract (`PuzzleRules`) so R03-G06-02 and R03-G06-03 can certify levels with
// `PuzzleValidator`: a state is every wheel's offset in wheel order (`LockOffsets`, geared wheels included, wheel 0
// always 0), the moves are, for each free wheel in wheel order, a turn of +1 and then a turn of −1, and a state is
// solved exactly when `GradientLocksmithLock.judge` opens the lock (the win predicate, independent of any budget or
// certificate). `apply` turns through `GradientLocksmithLock.turned`, so a move drags every geared follower exactly
// as a play turn does, and refuses (nil) a wheel that is not free, a direction other than ±1 and offsets of another
// lock size. The rules carry no budget, ticks, status, undo or redo: those belong to the play, and a move here is
// exactly a play turn. Integers only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// One puzzle move: a turn of free wheel `wheel` by `direction` (+1 or −1) sectors.
public struct LockMove: Sendable, Hashable, Codable {
    /// The turned wheel, 0 … wheels − 1 (legal only for a free wheel).
    public let wheel: Int
    /// The direction, +1 or −1 (legal only for these).
    public let direction: Int

    /// A move of `wheel` by `direction` (unchecked; ``GradientLocksmithPuzzle/apply(_:to:)`` refuses an illegal one).
    /// Exact; cost O(1).
    public init(wheel: Int, direction: Int) {
        self.wheel = wheel
        self.direction = direction
    }
}

/// The pure rules of one Gradient Locksmith level as a puzzle contract.
public struct GradientLocksmithPuzzle: PuzzleRules {
    /// Every wheel's offset in wheel order.
    public typealias State = LockOffsets
    /// A turn of a free wheel by ±1.
    public typealias Move = LockMove

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g06-gradient-locksmith"

    /// The level whose wheels, drives and pins decide the results.
    public let level: GradientLocksmithLevel

    /// The rules of `level`. Cost O(1).
    public init(level: GradientLocksmithLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start offsets (the play's start). Exact; cost O(wheels).
    public var start: LockOffsets { level.startOffsets }

    /// The moves in their fixed order: for each free wheel in wheel order, +1 and then −1 (2 · free wheels moves, at
    /// most 10); the same list for every state of the level, and empty when `state` does not hold one offset per
    /// wheel. Deterministic; cost O(wheels).
    public func moves(in state: LockOffsets) -> [LockMove] {
        guard state.wheels.count == level.wheels.count else { return [] }
        var result: [LockMove] = []
        for wheel in level.freeWheels {
            result.append(LockMove(wheel: wheel, direction: 1))
            result.append(LockMove(wheel: wheel, direction: -1))
        }
        return result
    }

    /// The offsets after `move` (``GradientLocksmithLock/turned(_:offsets:wheel:by:)``: the wheel and every geared
    /// follower, each modulo S), or nil when it is not legal: a wheel that is not free (fixed, geared or outside the
    /// lock), a direction other than ±1, or a `state` that does not hold one offset per wheel. Exact; cost
    /// O(wheels · depth).
    public func apply(_ move: LockMove, to state: LockOffsets) -> LockOffsets? {
        guard state.wheels.count == level.wheels.count,
              move.direction == 1 || move.direction == -1,
              move.wheel >= 0 && move.wheel < level.wheels.count,
              level.wheels[move.wheel].kind == .free else { return nil }
        return GradientLocksmithLock.turned(level, offsets: state, wheel: move.wheel, by: move.direction)
    }

    /// Whether `state` opens the lock: ``GradientLocksmithLock/judge(_:offsets:)`` reports it open (every pin holds and
    /// no unpinned seam place shows one hue on both sides); never true for offsets of another lock size.
    /// Deterministic; cost of one judgement.
    public func isSolved(_ state: LockOffsets) -> Bool {
        GradientLocksmithLock.judge(level, offsets: state).isOpen
    }
}

// Board rule — feature R03-G06-02 T-R03G0602-005 (FR-R03G0602-007, 012; clarification 8; second-pass clarification
// 2; research D11). Additive: the offsets a player can reach from the level's start by puzzle moves.
extension GradientLocksmithPuzzle {
    /// Whether `state` is a setting the player can reach: one offset per wheel, each in 0 … S − 1, and equal to
    /// `GradientLocksmithLock.prefixOffsets(level, free: state's free-wheel offsets).offsets` (free-wheel offsets in
    /// `level.freeWheels` order), so every fixed wheel sits at its start and every geared wheel where its root free
    /// wheel's displacement puts it. False for offsets of another lock size; never traps.
    ///
    /// Range: any `state`. Cost: O(W · depth) (one ``GradientLocksmithLock/prefixOffsets(_:free:)``).
    /// Deterministic; depends only on the level and `state`.
    public func isBoard(_ state: LockOffsets) -> Bool {
        guard state.wheels.count == level.wheels.count else { return false }
        for offset in state.wheels where offset < 0 || offset >= level.sectors { return false }
        var free: [Int] = []
        for wheel in level.freeWheels { free.append(state.wheels[wheel]) }
        return GradientLocksmithLock.prefixOffsets(level, free: free).offsets == state
    }
}
