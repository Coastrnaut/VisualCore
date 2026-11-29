// StarlightSurveyorsPuzzle — feature 541 (R02-G25-01) T-R02G2501-005 (agent C; research R15, spec clarification Q5).
// Starlight Surveyors expressed as an R02-F23 puzzle contract so R02-G25-02 can certify levels with
// `PuzzleValidator`: a state is a `Position` (the pose, the locked poses in lock order, the actions spent), a move is
// a `StarlightSurveyorsMove` (`turn(axis, step)`, `zoom(step)` or `lock`; never unlock or the commit), and a state is
// solved when every checkpoint is locked and the judge wins (`StarlightSurveyorsSky.report(level, pose:, locks:)
// .wins`). The legal moves are, in exactly this order: turn x −1, x +1, y −1, y +1, z −1, z +1 (an axis the level
// lists as turnable, y staying inside ±17, an action left; x and z wrap modulo 72), zoom −1, zoom +1 (to a neighbouring
// setting of the level's zoom list, an action left), then lock (a checkpoint left to lock; a lock spends nothing and
// never checks the budget). So a move list holds at most 6 + 2 + 1 = 9 moves and R02-G25-02's fairness budget passes a
// maxBranching of at least 9. `unlock` and `commit` are not moves: a lock sequence they reach is reachable with fewer
// moves without them. A move is legal here exactly when `StarlightSurveyorsPlay`, in `playing` from the same pose,
// locks and actions spent, accepts the action it stands for, and both produce the same pose, locks and actions spent
// (contracts/api.md). The rules carry no stage, fingerprints, report, failure, records, undo or redo: those belong to
// the play. Integers only; no clock, no random source. Modelled on `CrystalQuarryPuzzle` (feature 531).
import VisualCoreSimulation

/// A step of Starlight Surveyors as a puzzle move: a turn of one gimbal, a zoom to a neighbouring setting, or a lock.
public enum StarlightSurveyorsMove: Sendable, Hashable, Codable {
    /// Turns the gimbal of `axis` one 5° step down or up (the play's `turn(axis, step)`); spends 1 action.
    case turn(StarlightSurveyorsAxis, StarlightSurveyorsStep)
    /// Moves to the neighbouring zoom setting below or above (the play's `zoom(step)`); spends 1 action.
    case zoom(StarlightSurveyorsStep)
    /// Locks the current pose for the next checkpoint (the play's `lock`); spends nothing.
    case lock
}

/// The pure rules of one Starlight Surveyors level as an R02-F23 puzzle contract.
public struct StarlightSurveyorsPuzzle: PuzzleRules {
    /// A position of a Starlight Surveyors play as the rules see it: the pose, the locked poses and the actions spent.
    public struct Position: Hashable, Codable, Sendable {
        /// The current pose of the observatory.
        public let pose: StarlightSurveyorsPose
        /// The locked poses in lock order, one per checkpoint locked so far.
        public let locks: [StarlightSurveyorsPose]
        /// The actions spent, 0 … the level's budget.
        public let actionsSpent: Int

        /// A position of the given values (not checked).
        public init(pose: StarlightSurveyorsPose, locks: [StarlightSurveyorsPose], actionsSpent: Int) {
            self.pose = pose
            self.locks = locks
            self.actionsSpent = actionsSpent
        }
    }

    /// A position: the pose, the locked poses and the actions spent.
    public typealias State = Position
    /// A step: a turn, a zoom or a lock.
    public typealias Move = StarlightSurveyorsMove

    /// The number of 5° steps in a full turn of the x and z gimbals, which wrap.
    static let fullTurn: Int = 72
    /// The largest tilt of the y gimbal in steps either side of 0; y never wraps.
    static let tilt: Int = 17

    /// The level whose stars, lenses, zoom list, turnable axes, checkpoints and budget decide the results.
    public let level: StarlightSurveyorsLevel

    /// The rules of `level`.
    public init(level: StarlightSurveyorsLevel) {
        self.level = level
    }

    /// The family's id, stored in every certified level.
    public var rulesID: String { "r02-g25-starlight-surveyors" }

    /// The start position: the level's start pose, no locks, no action spent.
    public var initialState: Position {
        Position(pose: level.start, locks: [], actionsSpent: 0)
    }

    /// Whether `state` can take a turn or a zoom: an action left.
    func hasActionLeft(_ state: Position) -> Bool {
        state.actionsSpent >= 0 && state.actionsSpent < level.budget
    }

    /// Every move in the order of research R15, legal or not: turn x −1, x +1, y −1, y +1, z −1, z +1, zoom −1,
    /// zoom +1, lock.
    static var candidates: [StarlightSurveyorsMove] {
        let axes: [StarlightSurveyorsAxis] = [.x, .y, .z]
        let steps: [StarlightSurveyorsStep] = [.down, .up]
        var result: [StarlightSurveyorsMove] = []
        for axis in axes {
            for step in steps { result.append(.turn(axis, step)) }
        }
        for step in steps { result.append(.zoom(step)) }
        result.append(.lock)
        return result
    }

    /// The play action a move stands for: `turn(axis, step)`, `zoom(step)` or `lock`.
    static func action(_ move: StarlightSurveyorsMove) -> StarlightSurveyorsAction {
        switch move {
        case .turn(let axis, let step): .turn(axis, step)
        case .zoom(let step): .zoom(step)
        case .lock: .lock
        }
    }

    /// `value + step` wrapped into 0 … 71.
    static func wrapped(_ value: Int, by step: Int) -> Int {
        let raw: Int = (value + step) % fullTurn
        return raw < 0 ? raw + fullTurn : raw
    }

    /// The pose after turning `axis` by `step` from `pose`, or nil when the play would refuse it (ignoring the budget):
    /// an axis the level does not list as turnable, or y leaving −17 … 17. x and z wrap modulo 72.
    func turned(_ pose: StarlightSurveyorsPose, axis: StarlightSurveyorsAxis,
                step: StarlightSurveyorsStep) -> StarlightSurveyorsPose? {
        guard level.turnable.contains(axis) else { return nil }
        let delta: Int = step.rawValue
        switch axis {
        case .x:
            return StarlightSurveyorsPose(x: Self.wrapped(pose.x, by: delta), y: pose.y, z: pose.z, zoom: pose.zoom)
        case .y:
            let y: Int = pose.y + delta
            guard y >= -Self.tilt && y <= Self.tilt else { return nil }
            return StarlightSurveyorsPose(x: pose.x, y: y, z: pose.z, zoom: pose.zoom)
        case .z:
            return StarlightSurveyorsPose(x: pose.x, y: pose.y, z: Self.wrapped(pose.z, by: delta), zoom: pose.zoom)
        }
    }

    /// The pose after zooming by `step` from `pose`, or nil when the play would refuse it (ignoring the budget): the
    /// current setting not in the level's zoom list, or no listed setting on that side.
    func zoomed(_ pose: StarlightSurveyorsPose, step: StarlightSurveyorsStep) -> StarlightSurveyorsPose? {
        guard let index = level.zooms.firstIndex(of: pose.zoom) else { return nil }
        let next: Int = index + step.rawValue
        guard next >= 0 && next < level.zooms.count else { return nil }
        return StarlightSurveyorsPose(x: pose.x, y: pose.y, z: pose.z, zoom: level.zooms[next])
    }

    /// The legal moves in the order of research R15 (turns x, y, z each down then up, zoom down then up, then lock),
    /// each skipping what the play would refuse; at most 9. With the budget spent only the lock can remain; with every
    /// checkpoint locked the lock is gone.
    public func moves(in state: Position) -> [StarlightSurveyorsMove] {
        var result: [StarlightSurveyorsMove] = []
        for move in Self.candidates where apply(move, to: state) != nil {
            result.append(move)
        }
        return result
    }

    /// The position after `move`, or nil when the play would refuse it. A turn or a zoom changes the pose and spends 1
    /// action; refused with no action left, for an axis not turnable, for y beyond ±17, or past either end of the zoom
    /// list. A lock appends the current pose to the locks and spends nothing; refused with every checkpoint locked
    /// (never for the budget).
    public func apply(_ move: StarlightSurveyorsMove, to state: Position) -> Position? {
        switch move {
        case .turn(let axis, let step):
            guard hasActionLeft(state) else { return nil }
            guard let pose = turned(state.pose, axis: axis, step: step) else { return nil }
            return Position(pose: pose, locks: state.locks, actionsSpent: state.actionsSpent + 1)
        case .zoom(let step):
            guard hasActionLeft(state) else { return nil }
            guard let pose = zoomed(state.pose, step: step) else { return nil }
            return Position(pose: pose, locks: state.locks, actionsSpent: state.actionsSpent + 1)
        case .lock:
            guard state.locks.count < level.checkpoints.count else { return nil }
            var locks: [StarlightSurveyorsPose] = state.locks
            locks.append(state.pose)
            return Position(pose: state.pose, locks: locks, actionsSpent: state.actionsSpent)
        }
    }

    /// Whether a commit from `state` would win: every checkpoint is locked and the judge of the alignment report finds
    /// no failure (viewport, aperture, glare) at the locked poses.
    public func isSolved(_ state: Position) -> Bool {
        guard state.locks.count == level.checkpoints.count else { return false }
        return StarlightSurveyorsSky.report(level, pose: state.pose, locks: state.locks).wins
    }
}
