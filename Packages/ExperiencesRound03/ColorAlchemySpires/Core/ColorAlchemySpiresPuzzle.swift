// ColorAlchemySpiresPuzzle — feature R03-G05-01 T-R03G0501-014 (agent C) (FR-R03G0501-010; User Story 5; spec
// decision "Puzzle contract"; contracts/color-alchemy-spires-core.md; implement-log I1: the contract's nested
// `Puzzle.Move` is `SpireMove` of the field, so the judgement digest and the puzzle share one move list). Color Alchemy
// Spires expressed as a puzzle contract (`PuzzleRules`) so R03-G05-02 can certify levels with `PuzzleValidator`: a
// state is every cell's stack (`SpireStacks`; the tray counts follow from it), the moves are, for each buildable
// plinth in row-major order, a place of each disc kind in kind order and then a lift (`ColorAlchemySpiresField.moves`),
// and a state is solved exactly when `ColorAlchemySpiresField.judge` solves (the win predicate, independent of any
// budget or certificate). `apply` refuses (nil) a place with no disc of that kind left or on a full stack, a lift from
// an empty stack, a move off a plinth, and any state that is not a board of the level. The rules carry no budget,
// ticks, status, undo or redo: those belong to the play, and a move here is exactly a play place or lift. Integers
// only; no clock, no random source.
import VisualCoreMath
import VisualCoreSimulation

/// The pure rules of one Color Alchemy Spires level as a puzzle contract.
public struct ColorAlchemySpiresPuzzle: PuzzleRules {
    /// Every cell's stack, disc kinds bottom to top.
    public typealias State = SpireStacks
    /// A place of a disc kind on a plinth, or a lift of a plinth's top disc.
    public typealias Move = SpireMove

    /// The family's id, stored in every certified level.
    public let rulesID: String = "r03-g05-color-alchemy-spires"

    /// The level whose board, tray and beams decide the results.
    public let level: ColorAlchemySpiresLevel

    /// The rules of `level`. Cost O(1).
    public init(level: ColorAlchemySpiresLevel) {
        self.level = level
    }

    /// The puzzle's start state: the level's start stacks (the play's start). Exact; cost O(cells).
    public var start: SpireStacks { level.startStacks }

    /// The moves in their fixed order: for each buildable plinth in row-major order, a place of each disc kind in kind
    /// order, then a lift (plinths · (kinds + 1) moves, at most 36 · 7 = 252); the same list for every board of the
    /// level, and empty when `state` does not hold one stack per cell. Deterministic; cost O(cells · kinds).
    public func moves(in state: SpireStacks) -> [SpireMove] {
        guard state.cells.count == level.cells.count else { return [] }
        return ColorAlchemySpiresField.moves(level)
    }

    /// The stacks after `move` (``ColorAlchemySpiresField/apply(_:to:in:)``), or nil when it is not legal: a place
    /// with no disc of that kind left, on a full stack, of an unknown kind or off a plinth; a lift from an empty stack
    /// or off a plinth; or a `state` that is not a board of the level (see ``isBoard(_:)``). Exact; cost
    /// O(cells · heights + kinds).
    public func apply(_ move: SpireMove, to state: SpireStacks) -> SpireStacks? {
        guard isBoard(state) else { return nil }
        return ColorAlchemySpiresField.apply(move, to: state, in: level)
    }

    /// Whether `state` solves the level: the field's judgement of these stacks (every beam arrives with its target hue
    /// and no orthogonal neighbour pair holds equal transfers at one height); false when `state` is not a board of the
    /// level. Deterministic; cost of one judgement.
    public func isSolved(_ state: SpireStacks) -> Bool {
        guard isBoard(state) else { return false }
        return ColorAlchemySpiresField.judge(level, stacks: state).isSolved
    }

    /// Whether `state` is a board of the level: one stack per cell; a rock's stack empty; a fixed spire's stack its
    /// level stack; a plinth's stack at most `heights` discs of kinds 0 … kinds − 1; and no kind used more often than
    /// the tray holds. Exact; cost O(cells · heights + kinds).
    public func isBoard(_ state: SpireStacks) -> Bool {
        guard state.cells.count == level.cells.count else { return false }
        var used: [Int] = Array(repeating: 0, count: level.tray.count)
        for (index, cell) in level.cells.enumerated() {
            let stack: [Int] = state.cells[index]
            switch cell.kind {
            case .rock:
                if !stack.isEmpty { return false }
            case .fixed:
                if stack != cell.stack { return false }
            case .plinth:
                if stack.count > level.heights { return false }
                for kind in stack {
                    guard kind >= 0 && kind < level.tray.count else { return false }
                    used[kind] += 1
                }
            }
        }
        for kind in 0..<level.tray.count where used[kind] > level.tray[kind].count {
            return false
        }
        return true
    }
}
