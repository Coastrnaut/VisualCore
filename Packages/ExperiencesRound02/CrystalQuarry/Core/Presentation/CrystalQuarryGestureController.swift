// CrystalQuarryGestureController — feature 534 (R02-G24-04) T-R02G2404-004 (FR-R02G2404-001 … 005, 008 … 010, 012;
// SC-R02G2404-001, 002, 006; clarifications Q2–Q4; research R4, R6, R7; data-model.md; contracts/api.md). Turns
// pointer events into Crystal Quarry gesture actions (a cleavage stroke that selects a plane and splits a piece, a
// tap that lifts a loose piece or puts a lifted one back, a press that previews that lift or unlift, the inspection of
// a gem, a bedrock cell or any cell outside playing, orbit, view reset, and why a gesture does nothing), host-testable
// without a screen. A small state machine on the pattern of Erosion Painter's gesture controller (feature 524), with
// its constants, adapted to strokes across the slab, pieces, gems and bedrock:
//
// - One finger goes down: the point is picked once with `CrystalQuarryPicker.pick(_:viewSize:snapshot:orbit:)` at the
//   given view orbit and view size; the touch-down snapshot (the drawn one) and orbit are kept for the whole gesture.
//   A slab target is a cell (`.cell(c)`), a gem (`.gem(node:cell:)`: its node's cell) or a lifted piece
//   (`.lifted(c)`: its cell under the finger); its piece is the report's piece name of that cell, bedrock when the
//   cell's chunk is a bedrock chunk, lifted when the pick is `.lifted` or the piece is in the report's `lifted`. The
//   state is `bedrockPress` (a bedrock cell or a gem on one), `gemPress`, `piecePress` (a plain cell of a remaining
//   piece, or a lifted piece) or `emptyPress` (`.empty`, a cell off the lattice, unusable input), tracked for a double
//   tap. Nothing is produced at touch-down.
// - The travel is the farthest distance of the finger from its touch-down point; the release point counts as a last
//   move. A press reaching ``dragDistance`` (16 points) becomes a drag, decided once:
//   - from a slab target while the touch-down snapshot is playing: a stroke (state `stroke`). At each move the segment
//     from the touch-down point to the finger, both read on the slab with `CrystalQuarryPicker.lattice` (touch-down
//     snapshot and orbit), is classified by `CrystalQuarryStroke.classify(from:to:start:level:)` with the target's
//     cell as the start: nil (a point off the slab plane or a segment wholly outside the slab) gives
//     ``offSlabReason``, no direction ``ambiguousReason``, no plane ``missingPlaneReason(_:)``; a plane p gives the
//     preview `[.select(p), .split(cell)]` (`.select` omitted when p is the touch-down snapshot's selected plane).
//     Each move whose outcome differs from the last sends `[.preview(actions)]`, or `.clearPreview` (when a preview
//     was showing) then `.explain(reason)` (a reason is not repeated while it stands);
//   - from a slab target outside playing: `.clearPreview` when a press preview was showing, then
//     `.explain(stageReason)`, and nothing else for the gesture;
//   - from empty space while playing: `.explain(offSlabReason)`; outside playing nothing.
// - A press held ``tapDuration`` (0.5 s, event timestamps) or longer without reaching 16 points is decided at the
//   first move at or after that time: on a bedrock target `.explain(bedrockReason)` (any stage); on a loose piece
//   (its gems included) while the touch-down snapshot is playing the preview `[.preview([toggle])]`, the toggle being
//   `.unlift(cell)` for a lifted piece and `.lift(cell)` otherwise; outside playing `.explain(stageReason)`.
// - Release (`.ended`):
//   - a stroke: with the outcome at the release point (computed, never previewed): a plane p while the releasing
//     snapshot is playing gives the actions for p on the releasing snapshot (the select omitted when p is selected);
//     when the kernel's change rule and budget accept them in turn (``refusal(of:snapshot:)`` is nil) one `.send` per
//     action, `plane.select [index]` (p's index in the level's planes, ascending) then `cell.split [column, row]`,
//     then `.clearPreview`; refused, `.clearPreview` and `.explain(refusalReason)` with the reason code; when the play
//     stopped meanwhile `.clearPreview` and `.explain(stageReason)`. A reason gives `.clearPreview` (when showing) and
//     its `.explain` unless it was the last one given;
//   - a tap (travel under 10 points, lifted less than 0.5 s after touch-down) on a gem or a bedrock cell, in any
//     stage, and on any slab target when the touch-down snapshot is not playing: `[.inspect(c)]`, or
//     `[.inspect(nil)]` when c is the touch-down snapshot's inspected cell; a tap on a loose piece outside playing
//     adds `.explain(stageReason)`;
//   - a tap on a plain cell or a lifted piece while playing, released over the same piece (picked with the touch-down
//     snapshot and orbit): exactly one `.send` of its toggle, `cell.lift [column, row]` or `cell.unlift [column, row]`
//     (a toggle the kernel refuses is still sent once, so its refusal is shown and logged); released elsewhere
//     nothing; when the play stopped meanwhile `.explain(stageReason)`;
//   - a press whose preview showed: released over the same piece while playing, the toggle's `.send` and
//     `.clearPreview`; elsewhere `.clearPreview`; when the play stopped meanwhile `.clearPreview` and
//     `.explain(stageReason)`. A press never previewed (no move after 0.5 s) sends nothing (spec edge case: a press
//     commits only if a ghost was shown); held on bedrock it gives `.explain(bedrockReason)`, on a loose piece
//     outside playing `.explain(stageReason)`, unless already given;
//   - a release that moved 10 points or more but never 16: nothing;
//   - a tap on empty space: nothing; as the second tap of a double tap (the previous gesture a tap on empty space, its
//     `.ended` at most 0.35 s earlier and at most 22 points away), `[.resetView]`. A completed double tap starts no
//     new one.
// - Kernel actions (`.send`) and previews are produced only while playing; inspection and orbit in any stage. The
//   kernel still applies its own rules (stage, change rule, budget) to every action sent.
// - A second finger cancels any one-finger gesture — sending `[.clearPreview]` when a preview was showing, nothing
//   else — and the fingers orbit (state `orbiting`): from the orbit passed with each move, yaw += Δx / width × 90° and
//   pitch −= Δy / height × 60°, clamped by `CrystalQuarryViewOrbit.clamped()`, sent as `[.orbit(o)]` when it differs
//   from the orbit passed; a third finger re-bases the midpoint. A finger lifting while others stay → `cancelled` until
//   every finger has lifted. A `.cancelled` phase sends no kernel action (only `[.clearPreview]` when a preview was
//   showing). ``cancel()`` sends nothing.
//
// Only event timestamps are read, never a clock. Presentation only: the controller never holds the kernel; the orbit,
// the preview and the inspection are the presenter's (the presenter computes a preview's report with
// `CrystalQuarryExperienceCore.preview(_:)`). The controller calls only the picker's contract (`pick`, `lattice`), the
// stroke classifier, the kernel's change rule (`CrystalQuarryPlay.changed`, `spends`) and the snapshot (level, stage,
// plan, selected plane, report, actions left, inspected cell).
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// What a Crystal Quarry gesture asks for (feature 534, R02-G24-04).
public enum CrystalQuarryGestureAction: Sendable, Equatable {
    /// Send the adapter control `control` with `values`: `plane.select` with [index], `cell.split`, `cell.lift` or
    /// `cell.unlift` with [column, row]. Produced only while playing.
    case send(String, [Double])
    /// Inspect a cell, or clear the inspection with nil (presentation only; any stage).
    case inspect(CrystalQuarryCell?)
    /// The stroke or press would make the kernel actions `actions` (a split with an optional select first, or one lift
    /// or unlift): the presenter previews them through the adapter (presentation only).
    case preview([CrystalQuarryAction])
    /// The presenter drops its preview.
    case clearPreview
    /// The camera turned to the orbit (two fingers; clamped); the presenter stores and redraws it.
    case orbit(CrystalQuarryViewOrbit)
    /// The camera returns to the authored view (a double tap on empty space).
    case resetView
    /// Why the gesture does nothing (the play not running, bedrock, a stroke off the slab, ambiguous or without a
    /// plane, a refused stroke); shown in the description.
    case explain(String)
}

/// Turns pointer events into Crystal Quarry gesture actions (feature 534), deterministic for the same events. See the
/// file header for the rules.
public struct CrystalQuarryGestureController: Sendable {
    /// The state of the gesture controller.
    public enum State: Sendable, Equatable {
        /// No press, stroke or orbit.
        case idle
        /// One finger went down on a plain cell of a remaining loose piece or on a lifted piece.
        case piecePress
        /// One finger went down on a gem of a loose piece.
        case gemPress
        /// One finger went down on a bedrock cell (or a gem on one).
        case bedrockPress
        /// A cleavage stroke across the slab while playing.
        case stroke
        /// One finger went down on empty space, tracked for a double tap.
        case emptyPress
        /// Two or more fingers turn the camera.
        case orbiting
        /// A gesture was cancelled; nothing responds until every finger has lifted.
        case cancelled
    }

    /// The largest travel in view points of a tap, exclusive: 10 (feature 524).
    public static let tapDistance: Double = 10
    /// The smallest travel in view points of a stroke: 16 (feature 524).
    public static let dragDistance: Double = 16
    /// The time in seconds (event timestamps) from touch-down at which a lift is no longer a tap and a press is
    /// decided, 0.5 (a tap lifts strictly before it; feature 524).
    public static let tapDuration: Double = 0.5
    /// The longest time in seconds between the two `.ended` events of a double tap, 0.35 (feature 524).
    public static let doubleTapWindow: Double = 0.35
    /// The largest distance in view points between the two lift points of a double tap, 22 (feature 524).
    public static let doubleTapDistance: Double = 22
    /// The yaw turn in radians for a two-finger movement across the whole view width, 90° (feature 524).
    public static let yawPerViewWidth: Double = Double.pi / 2
    /// The pitch change in radians for a two-finger movement across the whole view height, 60° (feature 524).
    public static let pitchPerViewHeight: Double = Double.pi / 3

    /// The explanation of a kernel gesture when the play is over (won, failed, result shown).
    public static let finishedReason: String = "The play is over: undo or go to the next level"
    /// The explanation of a kernel gesture while the level is not played (loading, tutorial, paused).
    public static let notRunningReason: String = "The level is not being played"
    /// The explanation of a press on bedrock (in any stage).
    public static let bedrockReason: String = "Bedrock stays"
    /// The explanation of a stroke that does not start on the slab or lies wholly off it.
    public static let offSlabReason: String = "Start the stroke on the slab"
    /// The explanation of a stroke within 5° of a sector boundary.
    public static let ambiguousReason: String = "Ambiguous direction"

    /// The current gesture state (for the presenter's diagnostics).
    public private(set) var state: State = .idle

    /// The active pointers.
    private var tracker: PointerTracker = PointerTracker()
    /// The one-finger gesture in progress.
    private var touch: Touch?
    /// The midpoint the orbit last followed.
    private var orbitMidpoint: Vec2?
    /// The last tap on empty space that may start a double tap: its lift point and its `.ended` timestamp.
    private var lastTap: (location: Vec2, time: Double)?

    /// A slab target a one-finger gesture went down on.
    private struct Target: Sendable, Equatable {
        /// The touched cell (a gem's node cell, a lifted piece's cell under the finger).
        let cell: CrystalQuarryCell
        /// The report's piece name of `cell`.
        let piece: CrystalQuarryCell
        /// Whether the touch picked a gem.
        let gem: Bool
        /// Whether the cell's chunk is a bedrock chunk.
        let bedrock: Bool
        /// Whether the piece is lifted.
        let lifted: Bool

        /// The lift or unlift a tap or press on this loose piece makes.
        var toggle: CrystalQuarryAction { lifted ? .unlift(cell) : .lift(cell) }
    }

    /// What a stroke amounts to at a finger position.
    private enum Outcome: Sendable, Equatable {
        /// The stroke snaps to this plane.
        case plane(CrystalQuarryPlane)
        /// The stroke does nothing, for this reason.
        case reason(String)
    }

    /// A one-finger gesture in progress.
    private struct Touch: Sendable {
        /// The finger's pointer id.
        let pointer: Int
        /// Where the finger went down, in view points.
        let start: Vec2
        /// The touch-down timestamp.
        let time: Double
        /// The slab target the finger went down on; nil for empty space.
        let target: Target?
        /// The touch-down snapshot.
        let snapshot: CrystalQuarrySceneSnapshot
        /// The touch-down view orbit.
        let orbit: CrystalQuarryViewOrbit
        /// The farthest distance from `start` the finger has gone, points.
        var travel: Double = 0
        /// Whether the press became a drag (travel reached ``dragDistance``).
        var dragging: Bool = false
        /// Whether the press was decided at a move ``tapDuration`` or more after touch-down.
        var pressed: Bool = false
        /// Whether a preview is showing.
        var previewing: Bool = false
        /// The stroke's last outcome.
        var outcome: Outcome?
        /// The reason last explained during this gesture.
        var explained: String?
    }

    /// Creates an idle controller.
    public init() {}

    /// Applies one pointer event for a view of `viewSize` points showing `snapshot` (the drawn one) with the camera at
    /// `orbit`. Returns the actions the event produces (see the file header); `[]` otherwise.
    public mutating func handle(_ event: PointerEvent, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                                orbit: CrystalQuarryViewOrbit) -> [CrystalQuarryGestureAction] {
        guard tracker.handle(event) else { return [] }
        switch event.phase {
        case .began:
            return began(event, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
        case .moved:
            return moved(event, viewSize: viewSize, orbit: orbit)
        case .ended:
            return ended(event, cancelled: false, viewSize: viewSize, snapshot: snapshot)
        case .cancelled:
            return ended(event, cancelled: true, viewSize: viewSize, snapshot: snapshot)
        }
    }

    /// Drops every pointer and any gesture in progress without sending anything (a system cancel; the presenter clears
    /// its own preview); the next touch starts a fresh gesture.
    public mutating func cancel() {
        tracker = PointerTracker()
        touch = nil
        orbitMidpoint = nil
        lastTap = nil
        state = .idle
    }

    /// The explanation of a kernel gesture in `stage` (not playing): ``finishedReason`` for a won or failed play or a
    /// shown result, ``notRunningReason`` otherwise (loading, tutorial, paused).
    public static func stageReason(_ stage: CrystalQuarryStage) -> String {
        switch stage {
        case .won, .failed, .result: return finishedReason
        default: return notRunningReason
        }
    }

    /// The explanation of a stroke in `direction` when the level has no plane of it: "No rising plane in this level".
    public static func missingPlaneReason(_ direction: CrystalQuarryCleavage) -> String {
        "No " + direction.words + " plane in this level"
    }

    /// The explanation of a stroke the kernel refuses: "The stroke cannot split here (" + the reason code, then ": " +
    /// the change rule's reason for an action refusal, + ")".
    public static func refusalReason(_ error: CrystalQuarryError) -> String {
        if case .action(let reason) = error {
            return "The stroke cannot split here (" + error.reasonCode + ": " + reason + ")"
        }
        return "The stroke cannot split here (" + error.reasonCode + ")"
    }

    /// The `.send` of kernel action `action` in `level`: `plane.select` with the plane's index in the level's planes,
    /// `cell.split`, `cell.lift` or `cell.unlift` with [column, row]; nil for rotate, unsplit, commit (never gestures)
    /// and a plane the level lacks.
    public static func send(_ action: CrystalQuarryAction, level: CrystalQuarryLevel) -> CrystalQuarryGestureAction? {
        switch action {
        case .select(let plane):
            guard let index = level.planes.firstIndex(of: plane) else { return nil }
            return .send("plane.select", [Double(index)])
        case .split(let cell): return .send("cell.split", values(cell))
        case .lift(let cell): return .send("cell.lift", values(cell))
        case .unlift(let cell): return .send("cell.unlift", values(cell))
        case .rotate, .unsplit, .commit: return nil
        }
    }

    /// The kernel actions of a stroke snapped to `plane` from `cell` in `snapshot`: `[.select(plane), .split(cell)]`,
    /// the select omitted when `plane` is already selected.
    public static func strokeActions(_ plane: CrystalQuarryPlane, cell: CrystalQuarryCell,
                                     snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryAction] {
        plane == snapshot.selected ? [.split(cell)] : [.select(plane), .split(cell)]
    }

    /// The kernel's first refusal of `actions` applied in turn to `snapshot`'s play, or nil when it accepts them all:
    /// `.stage` outside playing; per action the change rule (`CrystalQuarryPlay.changed`), then `.budget` for a split
    /// or lift with no action left — the order of `CrystalQuarryPlay.apply`.
    public static func refusal(of actions: [CrystalQuarryAction],
                               snapshot: CrystalQuarrySceneSnapshot) -> CrystalQuarryError? {
        guard snapshot.stage == .playing else { return .stage }
        var plan: CrystalQuarryPlan = snapshot.plan
        var selected: CrystalQuarryPlane = snapshot.selected
        var left: Int = snapshot.actionsLeft
        for action in actions {
            do throws(CrystalQuarryError) {
                let next: (plan: CrystalQuarryPlan, selected: CrystalQuarryPlane) =
                    try CrystalQuarryPlay.changed(snapshot.level, plan: plan, selected: selected, by: action)
                plan = next.plan
                selected = next.selected
            } catch {
                return error
            }
            if CrystalQuarryPlay.spends(action) {
                guard left >= 1 else { return .budget }
                left -= 1
            }
        }
        return nil
    }

    // MARK: Phases

    /// The values of `cell`: [column, row].
    private static func values(_ cell: CrystalQuarryCell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// Whether `state` is a one-finger state.
    private static func oneFinger(_ state: State) -> Bool {
        switch state {
        case .orbiting, .cancelled: return false
        default: return true
        }
    }

    /// A finger went down: a first finger starts a one-finger gesture, a second cancels it (clearing a preview) and
    /// orbits, a third re-bases the orbit's midpoint.
    private mutating func began(_ event: PointerEvent, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                                orbit: CrystalQuarryViewOrbit) -> [CrystalQuarryGestureAction] {
        switch state {
        case .idle:
            if tracker.count == 1 && touch == nil {
                start(event, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
                return []
            }
            return secondFinger()
        case .orbiting:
            orbitMidpoint = tracker.centroid
            return []
        case .cancelled:
            return []
        default:
            return secondFinger()
        }
    }

    /// A finger moved: the one-finger gesture follows it, or the orbit follows the fingers' midpoint.
    private mutating func moved(_ event: PointerEvent, viewSize: Vec2,
                                orbit: CrystalQuarryViewOrbit) -> [CrystalQuarryGestureAction] {
        if Self.oneFinger(state) {
            guard var current = touch, current.pointer == event.id else { return [] }
            let actions: [CrystalQuarryGestureAction] = follow(&current, to: event.location, at: event.timestamp,
                                                               viewSize: viewSize, moving: true)
            touch = current
            return actions
        }
        guard state == .orbiting, let midpoint = tracker.centroid, let last = orbitMidpoint else { return [] }
        orbitMidpoint = midpoint
        guard Self.usable(viewSize), midpoint.isFinite, last.isFinite else { return [] }
        let delta: Vec2 = midpoint - last
        let turned: CrystalQuarryViewOrbit =
            CrystalQuarryViewOrbit(yaw: orbit.yaw + delta.x / viewSize.x * Self.yawPerViewWidth,
                                   pitch: orbit.pitch - delta.y / viewSize.y * Self.pitchPerViewHeight).clamped()
        return turned == orbit ? [] : [.orbit(turned)]
    }

    /// A finger lifted (or was cancelled): the one-finger gesture is released, an orbit ends or a cancelled gesture
    /// waits for the last finger.
    private mutating func ended(_ event: PointerEvent, cancelled: Bool, viewSize: Vec2,
                                snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryGestureAction] {
        if Self.oneFinger(state) {
            guard var current = touch, current.pointer == event.id else { return [] }
            touch = nil
            state = tracker.count == 0 ? .idle : .cancelled
            guard !cancelled else {
                lastTap = nil
                return current.previewing ? [.clearPreview] : []
            }
            let last: [CrystalQuarryGestureAction] = follow(&current, to: event.location, at: event.timestamp,
                                                            viewSize: viewSize, moving: false)
            return last + release(&current, at: event, viewSize: viewSize, snapshot: snapshot)
        }
        if state == .orbiting {
            orbitMidpoint = nil
            state = tracker.count == 0 ? .idle : .cancelled
        } else if tracker.count == 0 {
            state = .idle
        }
        return []
    }

    // MARK: Gestures

    /// The slab target of `pick` in `snapshot`; nil for empty space or a cell off the lattice.
    private static func target(_ pick: CrystalQuarryPickTarget, snapshot: CrystalQuarrySceneSnapshot) -> Target? {
        let cell: CrystalQuarryCell
        var gem: Bool = false
        var liftedPick: Bool = false
        switch pick {
        case .empty:
            return nil
        case .lifted(let picked):
            cell = picked
            liftedPick = true
        case .gem(_, let picked):
            cell = picked
            gem = true
        case .cell(let picked):
            cell = picked
        }
        let chunks: [[Int]] = snapshot.report.chunks
        guard snapshot.contains(cell), chunks.indices.contains(cell.row),
              chunks[cell.row].indices.contains(cell.column) else { return nil }
        let piece: CrystalQuarryCell = snapshot.pieceOf(cell)
        return Target(cell: cell, piece: piece, gem: gem,
                      bedrock: snapshot.level.isBedrock(chunk: chunks[cell.row][cell.column]),
                      lifted: liftedPick || snapshot.isLifted(piece))
    }

    /// Starts a one-finger gesture: picks the touch-down point once and decides what the gesture is on.
    private mutating func start(_ event: PointerEvent, viewSize: Vec2, snapshot: CrystalQuarrySceneSnapshot,
                                orbit: CrystalQuarryViewOrbit) {
        var pick: CrystalQuarryPickTarget = .empty
        if Self.usable(viewSize), event.location.isFinite {
            pick = CrystalQuarryPicker.pick(event.location, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
        }
        let target: Target? = Self.target(pick, snapshot: snapshot)
        if let slab = target {
            state = slab.bedrock ? .bedrockPress : (slab.gem ? .gemPress : .piecePress)
        } else {
            state = .emptyPress
        }
        touch = Touch(pointer: event.id, start: event.location, time: event.timestamp, target: target,
                      snapshot: snapshot, orbit: orbit)
    }

    /// `.explain(reason)` unless `reason` is the one `touch` last explained.
    private static func explain(_ touch: inout Touch, _ reason: String) -> [CrystalQuarryGestureAction] {
        guard touch.explained != reason else { return [] }
        touch.explained = reason
        return [.explain(reason)]
    }

    /// `.clearPreview` when `touch` shows a preview (which it then no longer does).
    private static func clear(_ touch: inout Touch) -> [CrystalQuarryGestureAction] {
        guard touch.previewing else { return [] }
        touch.previewing = false
        return [.clearPreview]
    }

    /// Moves `touch`'s finger to `location` at event time `time` (a non-finite location changes nothing) in a view of
    /// `viewSize`: the travel grows to the farthest distance from the start; a press reaching ``dragDistance`` becomes
    /// a drag, decided once; a stroke follows the finger; a press held ``tapDuration`` is decided at a move. When
    /// `moving` is false (the release point) a stroke's outcome is updated but never previewed and no press is decided.
    private mutating func follow(_ touch: inout Touch, to location: Vec2, at time: Double, viewSize: Vec2,
                                 moving: Bool) -> [CrystalQuarryGestureAction] {
        guard location.isFinite, touch.start.isFinite else { return [] }
        touch.travel = max(touch.travel, (location - touch.start).length)
        let starting: Bool = !touch.dragging && touch.travel >= Self.dragDistance
        if starting { touch.dragging = true }
        let playing: Bool = touch.snapshot.stage == .playing
        guard let target = touch.target else {
            guard starting, playing else { return [] }
            return Self.explain(&touch, Self.offSlabReason)
        }
        if touch.dragging {
            guard playing else {
                guard starting else { return [] }
                return Self.clear(&touch) + Self.explain(&touch, Self.stageReason(touch.snapshot.stage))
            }
            if starting && moving { state = .stroke }
            let outcome: Outcome = Self.strokeOutcome(target, to: location, touch: touch, viewSize: viewSize)
            guard outcome != touch.outcome else { return [] }
            touch.outcome = outcome
            guard moving else { return [] }
            switch outcome {
            case .plane(let plane):
                touch.previewing = true
                touch.explained = nil
                return [.preview(Self.strokeActions(plane, cell: target.cell, snapshot: touch.snapshot))]
            case .reason(let reason):
                return Self.clear(&touch) + Self.explain(&touch, reason)
            }
        }
        let held: Double = time - touch.time
        guard moving, !touch.pressed, held.isFinite, held >= Self.tapDuration else { return [] }
        touch.pressed = true
        if target.bedrock { return Self.explain(&touch, Self.bedrockReason) }
        guard playing else { return Self.explain(&touch, Self.stageReason(touch.snapshot.stage)) }
        touch.previewing = true
        return [.preview([target.toggle])]
    }

    /// The outcome of a stroke from `touch`'s start on `target` to `location` (see the file header).
    private static func strokeOutcome(_ target: Target, to location: Vec2, touch: Touch, viewSize: Vec2) -> Outcome {
        guard usable(viewSize), location.isFinite,
              let from = CrystalQuarryPicker.lattice(touch.start, viewSize: viewSize, snapshot: touch.snapshot,
                                                     orbit: touch.orbit),
              let to = CrystalQuarryPicker.lattice(location, viewSize: viewSize, snapshot: touch.snapshot,
                                                   orbit: touch.orbit),
              let stroke = CrystalQuarryStroke.classify(from: from, to: to, start: target.cell,
                                                        level: touch.snapshot.level) else {
            return .reason(offSlabReason)
        }
        guard let direction = stroke.direction else { return .reason(ambiguousReason) }
        guard let plane = stroke.plane else { return .reason(missingPlaneReason(direction)) }
        return .plane(plane)
    }

    /// Whether `point` picks a cell of `target`'s piece again with the touch-down snapshot and orbit (feature 524's
    /// rule): a tap or press lifted over another piece sends nothing.
    private static func releasesOverSamePiece(_ target: Target, at point: Vec2, viewSize: Vec2, touch: Touch) -> Bool {
        guard usable(viewSize), point.isFinite else { return false }
        let pick: CrystalQuarryPickTarget = CrystalQuarryPicker.pick(point, viewSize: viewSize,
                                                                     snapshot: touch.snapshot, orbit: touch.orbit)
        guard let again = Self.target(pick, snapshot: touch.snapshot) else { return false }
        return again.piece == target.piece && !again.bedrock
    }

    /// The release actions of the one-finger gesture `touch` lifted by `event` (its last move already followed) in a
    /// view of `viewSize`; `snapshot` is the releasing snapshot.
    private mutating func release(_ touch: inout Touch, at event: PointerEvent, viewSize: Vec2,
                                  snapshot: CrystalQuarrySceneSnapshot) -> [CrystalQuarryGestureAction] {
        let tap: Bool = isTap(touch, at: event)
        guard let target = touch.target else {
            guard tap else {
                lastTap = nil
                return []
            }
            guard secondTap(at: event) else {
                lastTap = (event.location, event.timestamp)
                return []
            }
            lastTap = nil
            return [.resetView]
        }
        lastTap = nil
        let playing: Bool = snapshot.stage == .playing
        let wasPlaying: Bool = touch.snapshot.stage == .playing
        if touch.dragging {
            guard wasPlaying, let outcome = touch.outcome else { return [] }
            switch outcome {
            case .reason(let reason):
                return Self.clear(&touch) + Self.explain(&touch, reason)
            case .plane(let plane):
                guard playing else { return Self.clear(&touch) + [.explain(Self.stageReason(snapshot.stage))] }
                let actions: [CrystalQuarryAction] = Self.strokeActions(plane, cell: target.cell, snapshot: snapshot)
                if let refused = Self.refusal(of: actions, snapshot: snapshot) {
                    return Self.clear(&touch) + [.explain(Self.refusalReason(refused))]
                }
                var sends: [CrystalQuarryGestureAction] = []
                for action in actions {
                    if let send = Self.send(action, level: snapshot.level) { sends.append(send) }
                }
                return sends + Self.clear(&touch)
            }
        }
        if tap {
            let shown: CrystalQuarryCell? = touch.snapshot.inspected == target.cell ? nil : target.cell
            let inspect: CrystalQuarryGestureAction = .inspect(shown)
            if target.gem || target.bedrock { return [inspect] }
            guard wasPlaying else { return [inspect, .explain(Self.stageReason(touch.snapshot.stage))] }
            guard Self.releasesOverSamePiece(target, at: event.location, viewSize: viewSize, touch: touch) else {
                return []
            }
            guard playing else { return [.explain(Self.stageReason(snapshot.stage))] }
            guard let send = Self.send(target.toggle, level: snapshot.level) else { return [] }
            return [send]
        }
        if touch.previewing {
            guard Self.releasesOverSamePiece(target, at: event.location, viewSize: viewSize, touch: touch) else {
                return Self.clear(&touch)
            }
            guard playing else { return Self.clear(&touch) + [.explain(Self.stageReason(snapshot.stage))] }
            guard let send = Self.send(target.toggle, level: snapshot.level) else { return Self.clear(&touch) }
            return [send] + Self.clear(&touch)
        }
        let held: Double = event.timestamp - touch.time
        guard held.isFinite, held >= Self.tapDuration else { return [] }
        if target.bedrock { return Self.explain(&touch, Self.bedrockReason) }
        guard wasPlaying else { return Self.explain(&touch, Self.stageReason(touch.snapshot.stage)) }
        return []
    }

    /// Whether a tap on empty space lifted by `event` is the second tap of a double tap: the last tap was on empty
    /// space, its `.ended` at most ``doubleTapWindow`` earlier and its lift point at most ``doubleTapDistance`` away.
    private func secondTap(at event: PointerEvent) -> Bool {
        guard let last = lastTap else { return false }
        let gap: Double = event.timestamp - last.time
        return gap >= 0 && gap <= Self.doubleTapWindow
            && (event.location - last.location).length <= Self.doubleTapDistance
    }

    /// Whether `touch` lifted by `event` is a tap: not a drag, under ``tapDistance`` of travel, lifted less than
    /// ``tapDuration`` after touch-down (finite timestamps and location).
    private func isTap(_ touch: Touch, at event: PointerEvent) -> Bool {
        let held: Double = event.timestamp - touch.time
        return !touch.dragging && touch.travel < Self.tapDistance && held.isFinite && held >= 0
            && held < Self.tapDuration && event.location.isFinite
    }

    /// Cancels any one-finger gesture for a second finger (sending only `clearPreview` when a preview was showing)
    /// and starts an orbit from the current midpoint.
    private mutating func secondFinger() -> [CrystalQuarryGestureAction] {
        var actions: [CrystalQuarryGestureAction] = []
        if let current = touch, current.previewing { actions = [.clearPreview] }
        touch = nil
        lastTap = nil
        orbitMidpoint = tracker.centroid
        state = .orbiting
        return actions
    }

    // MARK: Helpers

    /// Whether `size` is finite and positive on both axes.
    private static func usable(_ size: Vec2) -> Bool {
        size.x.isFinite && size.y.isFinite && size.x > 0 && size.y > 0
    }
}
