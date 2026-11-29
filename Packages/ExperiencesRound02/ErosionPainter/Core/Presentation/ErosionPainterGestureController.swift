// ErosionPainterGestureController — feature 524 (R02-G23-04) T-R02G2304-004 (FR-R02G2304-001 … 006, 009, 010, 012;
// SC-R02G2304-001, 002, 003, 006; clarifications Q2–Q5; research R4 … R6; data-model.md; contracts/api.md). Turns
// pointer events into Erosion Painter gesture actions (raise, lower or dig a spillway into an editable cell, place a
// cloud, clear or move a placed cloud, show an epoch, inspect a cell, preview a change, orbit, reset the view, explain
// why a gesture does nothing), host-testable without a screen. A small state machine on the pattern of Mycelium
// Architect's gesture controller (feature 514), with its constants, adapted to terrain tools on editable cells, clouds
// dragged between rain sites, the epoch scrub on the ledger gauge and cell inspection:
//
// - One finger goes down: the point is picked once with `ErosionPainterPicker.pick(_:viewSize:snapshot:orbit:)` at the
//   given view orbit and view size; the touch-down snapshot (the drawn one) and orbit are kept for the whole gesture.
//   - `.cell(c)` when the tool acts on c (``change(_:snapshot:tool:)``: a terrain tool on an editable cell, the rain
//     tool on a cell without a placed or fixed cloud; the kernel decides rain sites, outlets, limits) and the
//     touch-down snapshot is playing: a cell press (state `cellPress`) whose change is the tool's action, previewed
//     at touch-down (`[.preview([change])]`; the presenter asks the adapter for the kernel's report or refusal). Any
//     other cell, and every cell outside playing: an inspect press (`inspectPress`).
//   - `.cloud(c, fixed: false)` (a placed cloud): while playing a cloud press (`cloudPress`) previewing
//     `[.preview([.clearRain(c)])]`; outside playing an inspect press that also explains the stage.
//   - `.cloud(c, fixed: true)`: a fixed-cloud press (`fixedCloudPress`), any stage.
//   - `.gauge`: a gauge press (`gaugePress`); `.empty`: an empty press (`emptyPress`), tracked for a double tap.
// - The travel is the farthest distance of the finger from its touch-down point; the release point counts as a last
//   move. A press reaching ``dragDistance`` (16 points) is decided once, at the move (or release) that reaches it:
//   - a cell press: the preview is cancelled (`[.clearPreview]`) and the release sends nothing;
//   - a cloud press: a cloud drag (`cloudDrag`): the finger is picked as a cell with `ErosionPainterPicker.cell`
//     (clouds skipped) on the touch-down snapshot and orbit; over a cell t other than the source the preview is
//     `[.clearRain(source), .rain(t)]`, off the board `[.clearRain(source)]` (what a release there sends), over the
//     source none (`.clearPreview`); each move whose previewed actions differ from the last sends the change;
//   - a placed cloud outside playing: `[.explain(stageReason)]` and nothing else;
//   - a fixed-cloud press: `[.explain(fixedCloudReason)]` and nothing else;
//   - a gauge press: a scrub (`scrub`), in any stage: every move (the release point included) whose epoch
//     `ErosionPainterPicker.epoch(atPlaneX:epochsRun:)` of the cast x differs from the last one sent sends
//     `[.showEpoch(epoch)]`;
//   - an inspect or empty press: nothing.
//   A release never previews itself.
// - Release (`.ended`):
//   - a cell or cloud press not dragged (a tap, or a longer press under 16 points), released over the same target
//     (picked with the touch-down snapshot and orbit; otherwise only `.clearPreview`): while the releasing snapshot is
//     playing, exactly one `.send` of the change (`cell.raise`, `cell.lower`, `cell.spillway`, `cell.rain` or
//     `cell.clear` with [column, row]) and `.clearPreview`; a change the kernel refuses is still sent once, so its
//     refusal is shown and logged; when the play stopped meanwhile, `[.clearPreview, .explain(stageReason)]`;
//   - a cloud drag, while the releasing snapshot is playing: released over a cell t other than the source whose move
//     the kernel accepts (`ErosionPainterPreview.of([.clearRain(source), .rain(t)], …)` on the releasing snapshot: the
//     change rule for each action in turn and two actions left), `.send("cell.clear", source)`,
//     `.send("cell.rain", t)` and `.clearPreview`; refused, `[.clearPreview, .explain(refusal)]` with the reason code
//     (``refusalReason(_:)``); released off the board (a finite point that picks no cell),
//     `.send("cell.clear", source)` and `.clearPreview`; released over the source or at an unusable point,
//     `.clearPreview` only; when the play stopped meanwhile, `[.clearPreview, .explain(stageReason)]`;
//   - a gauge press not dragged (any duration): `[.showEpoch(e)]` for the epoch under the release point, any stage;
//   - a tap (travel under 10 points, lifted less than 0.5 s after touch-down by event timestamps) on an inspect press
//     or a fixed cloud: `[.inspect(c)]`, or `[.inspect(nil)]` when c is the touch-down snapshot's inspected cell, in
//     any stage; when the press would have changed something while playing, also `.explain(stageReason)`;
//   - a tap on empty space: nothing; as the second tap of a double tap (the previous gesture a tap on empty space, its
//     `.ended` at most 0.35 s earlier and at most 22 points away), `[.resetView]`. A completed double tap starts no
//     new one;
//   - anything else: nothing.
// - Kernel actions (`.send`) and previews are produced only while playing; epochs, inspection and orbit in any stage.
//   The kernel still applies its own rules (stage, change rule, budget) to every action sent.
// - A second finger cancels any one-finger gesture — sending `[.clearPreview]` when a preview was showing, nothing
//   else — and the fingers orbit (state `orbiting`): from the orbit passed with each move, yaw += Δx / width × 90° and
//   pitch −= Δy / height × 60°, clamped by `ErosionPainterViewOrbit.clamped()`, sent as `[.orbit(o)]` when it differs
//   from the orbit passed; a third finger re-bases the midpoint. A finger lifting while others stay → `cancelled` until
//   every finger has lifted. A `.cancelled` phase sends no kernel action (only `[.clearPreview]` when a preview was
//   showing). ``cancel()`` sends nothing.
//
// Only event timestamps are read, never a clock. Presentation only: the controller never holds the kernel; the orbit,
// the preview, the shown epoch and the inspection are the presenter's. The controller calls only the picker's contract
// (`pick`, `cell`, `cast`, `epoch`), the kernel's preview rule (`ErosionPainterPreview.of`) and the snapshot (level,
// arrangement, stage, actions left, epochs run, inspected cell).
import Foundation
import VisualCoreMath
import VisualCoreScenes

/// What an Erosion Painter gesture asks for (feature 524, R02-G23-04).
public enum ErosionPainterGestureAction: Sendable, Equatable {
    /// Send the adapter control `control` with `values`: `cell.raise`, `cell.lower`, `cell.spillway`, `cell.rain` or
    /// `cell.clear` with [column, row]. Produced only while playing.
    case send(String, [Double])
    /// Show epoch `epoch` (`erosion.show [epoch]`; presentation only; any stage).
    case showEpoch(Int)
    /// Inspect a cell, or clear the inspection with nil (presentation only; any stage).
    case inspect(ErosionPainterCell?)
    /// The press or drag would make the kernel actions `actions` (one action, or a clear then a rain): the presenter
    /// previews them through the adapter (presentation only).
    case preview([ErosionPainterAction])
    /// The presenter drops its preview.
    case clearPreview
    /// The camera turned to the orbit (two fingers; clamped); the presenter stores and redraws it.
    case orbit(ErosionPainterViewOrbit)
    /// The camera returns to the authored view (a double tap on empty space).
    case resetView
    /// Why the gesture does nothing (the play not running, a fixed cloud, a refused cloud move); shown in the
    /// description.
    case explain(String)
}

/// Turns pointer events into Erosion Painter gesture actions (feature 524), deterministic for the same events. See the
/// file header for the rules.
public struct ErosionPainterGestureController: Sendable {
    /// The state of the gesture controller.
    public enum State: Sendable, Equatable {
        /// No press, drag or orbit.
        case idle
        /// One finger went down on a cell the tool acts on while playing: its change is previewed.
        case cellPress
        /// One finger went down on a placed cloud while playing: its clear is previewed; a drag moves it.
        case cloudPress
        /// A drag of a placed cloud towards another cell.
        case cloudDrag
        /// One finger went down on a fixed cloud: a tap inspects its cell.
        case fixedCloudPress
        /// One finger went down on the ledger gauge: a press or a scrub is possible.
        case gaugePress
        /// A drag along the ledger gauge showing the epoch under the finger.
        case scrub
        /// One finger went down on a cell that a tap inspects.
        case inspectPress
        /// One finger went down on empty space, tracked for a double tap.
        case emptyPress
        /// Two or more fingers turn the camera.
        case orbiting
        /// A gesture was cancelled; nothing responds until every finger has lifted.
        case cancelled
    }

    /// The largest travel in view points of a tap, exclusive: 10 (feature 514).
    public static let tapDistance: Double = 10
    /// The smallest travel in view points of a drag: 16 (feature 514).
    public static let dragDistance: Double = 16
    /// The time in seconds (event timestamps) from touch-down at which a lift is no longer a tap, 0.5 (a tap lifts
    /// strictly before it; feature 514).
    public static let tapDuration: Double = 0.5
    /// The longest time in seconds between the two `.ended` events of a double tap, 0.35 (feature 514).
    public static let doubleTapWindow: Double = 0.35
    /// The largest distance in view points between the two lift points of a double tap, 22 (feature 514).
    public static let doubleTapDistance: Double = 22
    /// The yaw turn in radians for a two-finger movement across the whole view width, 90° (feature 514).
    public static let yawPerViewWidth: Double = Double.pi / 2
    /// The pitch change in radians for a two-finger movement across the whole view height, 60° (feature 514).
    public static let pitchPerViewHeight: Double = Double.pi / 3

    /// The explanation of a kernel gesture when the play is over (won, failed, result shown).
    public static let finishedReason: String = "The play is over: undo or go to the next level"
    /// The explanation of a kernel gesture while the level is not played (loading, tutorial, paused).
    public static let notRunningReason: String = "The level is not being played"
    /// The explanation of a drag from a fixed cloud (in any stage).
    public static let fixedCloudReason: String = "This cloud is fixed by the level"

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

    /// What a one-finger gesture went down on.
    private enum Target: Sendable, Equatable {
        /// The ledger gauge.
        case gauge
        /// A cell the tool acts on while playing, with the change a release sends.
        case change(ErosionPainterCell, ErosionPainterAction)
        /// A placed cloud while playing.
        case placedCloud(ErosionPainterCell)
        /// A placed cloud while the play is not running (a tap inspects and explains, a drag explains).
        case stoppedCloud(ErosionPainterCell)
        /// A fixed cloud.
        case fixedCloud(ErosionPainterCell)
        /// A cell a tap inspects; `blocked` when it would be a change but the play is not running.
        case inspect(ErosionPainterCell, blocked: Bool)
        /// Empty space.
        case nothing
    }

    /// A one-finger gesture in progress.
    private struct Touch: Sendable {
        /// The finger's pointer id.
        let pointer: Int
        /// Where the finger went down, in view points.
        let start: Vec2
        /// The touch-down timestamp.
        let time: Double
        /// What the finger went down on.
        let target: Target
        /// The touch-down snapshot.
        let snapshot: ErosionPainterSceneSnapshot
        /// The touch-down view orbit.
        let orbit: ErosionPainterViewOrbit
        /// The farthest distance from `start` the finger has gone, points.
        var travel: Double = 0
        /// Whether the press became a drag (travel reached ``dragDistance``).
        var dragging: Bool = false
        /// Whether a preview is showing.
        var previewing: Bool = false
        /// The actions last previewed.
        var previewed: [ErosionPainterAction]?
        /// The epoch a scrub last sent.
        var epoch: Int?
    }

    /// Creates an idle controller.
    public init() {}

    /// Applies one pointer event for a view of `viewSize` points showing `snapshot` (the drawn one) with `tool` chosen
    /// and the camera at `orbit`. Returns the actions the event produces (see the file header); `[]` otherwise.
    public mutating func handle(_ event: PointerEvent, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                                tool: ErosionPainterTool,
                                orbit: ErosionPainterViewOrbit) -> [ErosionPainterGestureAction] {
        guard tracker.handle(event) else { return [] }
        switch event.phase {
        case .began:
            return began(event, viewSize: viewSize, snapshot: snapshot, tool: tool, orbit: orbit)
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
    public static func stageReason(_ stage: ErosionPainterStage) -> String {
        switch stage {
        case .won, .failed, .result: return finishedReason
        default: return notRunningReason
        }
    }

    /// The explanation of a cloud move the kernel refuses: "The cloud cannot move there (" + the reason code, then
    /// ": " + the change rule's reason for an action refusal, + ")".
    public static func refusalReason(_ error: ErosionPainterError) -> String {
        if case .action(let reason) = error {
            return "The cloud cannot move there (" + error.reasonCode + ": " + reason + ")"
        }
        return "The cloud cannot move there (" + error.reasonCode + ")"
    }

    /// The `.send` of kernel action `action`: `cell.raise`, `cell.lower`, `cell.spillway`, `cell.rain` or `cell.clear`
    /// with [column, row]; nil for the run (never a gesture).
    public static func send(_ action: ErosionPainterAction) -> ErosionPainterGestureAction? {
        switch action {
        case .raise(let cell): return .send("cell.raise", values(cell))
        case .lower(let cell): return .send("cell.lower", values(cell))
        case .spillway(let cell): return .send("cell.spillway", values(cell))
        case .rain(let cell): return .send("cell.rain", values(cell))
        case .clearRain(let cell): return .send("cell.clear", values(cell))
        case .run: return nil
        }
    }

    /// The change a tap on `cell` makes with `tool` in `snapshot` (ignoring the stage): the tool's action on an
    /// editable cell for a terrain tool, `.rain(cell)` on a cell without a placed or fixed cloud for the rain tool (the
    /// kernel decides rain sites, outlets and the cloud limit); nil for any other cell (a tap inspects it).
    public static func change(_ cell: ErosionPainterCell, snapshot: ErosionPainterSceneSnapshot,
                              tool: ErosionPainterTool) -> ErosionPainterAction? {
        let level: ErosionPainterLevel = snapshot.level
        guard level.contains(cell) else { return nil }
        if tool.isTerrain { return level.editable.contains(cell) ? tool.action(cell) : nil }
        if snapshot.arrangement.clouds.contains(cell) || level.fixedRain.contains(cell) { return nil }
        return .rain(cell)
    }

    // MARK: Phases

    /// The values of `cell`: [column, row].
    private static func values(_ cell: ErosionPainterCell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// Whether `state` is a one-finger state.
    private static func oneFinger(_ state: State) -> Bool {
        switch state {
        case .orbiting, .cancelled: return false
        default: return true
        }
    }

    /// A finger went down: a first finger starts a one-finger gesture, a second cancels it (clearing a preview) and
    /// orbits, a third re-bases the orbit's midpoint.
    private mutating func began(_ event: PointerEvent, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                                tool: ErosionPainterTool,
                                orbit: ErosionPainterViewOrbit) -> [ErosionPainterGestureAction] {
        switch state {
        case .idle:
            if tracker.count == 1 && touch == nil {
                return start(event, viewSize: viewSize, snapshot: snapshot, tool: tool, orbit: orbit)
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
                                orbit: ErosionPainterViewOrbit) -> [ErosionPainterGestureAction] {
        if Self.oneFinger(state) {
            guard var current = touch, current.pointer == event.id else { return [] }
            let actions: [ErosionPainterGestureAction] = follow(&current, to: event.location, viewSize: viewSize,
                                                                previewing: true)
            touch = current
            return actions
        }
        guard state == .orbiting, let midpoint = tracker.centroid, let last = orbitMidpoint else { return [] }
        orbitMidpoint = midpoint
        guard Self.usable(viewSize), midpoint.isFinite, last.isFinite else { return [] }
        let delta: Vec2 = midpoint - last
        let turned: ErosionPainterViewOrbit =
            ErosionPainterViewOrbit(yaw: orbit.yaw + delta.x / viewSize.x * Self.yawPerViewWidth,
                                    pitch: orbit.pitch - delta.y / viewSize.y * Self.pitchPerViewHeight).clamped()
        return turned == orbit ? [] : [.orbit(turned)]
    }

    /// A finger lifted (or was cancelled): the one-finger gesture is released, an orbit ends or a cancelled gesture
    /// waits for the last finger.
    private mutating func ended(_ event: PointerEvent, cancelled: Bool, viewSize: Vec2,
                                snapshot: ErosionPainterSceneSnapshot) -> [ErosionPainterGestureAction] {
        if Self.oneFinger(state) {
            guard var current = touch, current.pointer == event.id else { return [] }
            touch = nil
            state = tracker.count == 0 ? .idle : .cancelled
            guard !cancelled else {
                lastTap = nil
                return current.previewing ? [.clearPreview] : []
            }
            let last: [ErosionPainterGestureAction] = follow(&current, to: event.location, viewSize: viewSize,
                                                             previewing: false)
            return last + release(current, at: event, viewSize: viewSize, snapshot: snapshot)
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

    /// Starts a one-finger gesture: picks the touch-down point once and decides what the gesture is on; a cell press
    /// or a cloud press previews its change.
    private mutating func start(_ event: PointerEvent, viewSize: Vec2, snapshot: ErosionPainterSceneSnapshot,
                                tool: ErosionPainterTool,
                                orbit: ErosionPainterViewOrbit) -> [ErosionPainterGestureAction] {
        var pick: ErosionPainterPickTarget = .empty
        if Self.usable(viewSize), event.location.isFinite {
            pick = ErosionPainterPicker.pick(event.location, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
        }
        let playing: Bool = snapshot.stage == .playing
        let target: Target
        var preview: [ErosionPainterAction]? = nil
        switch pick {
        case .gauge:
            target = .gauge
            state = .gaugePress
        case .cloud(let cell, let fixed):
            if fixed {
                target = .fixedCloud(cell)
                state = .fixedCloudPress
            } else if playing {
                target = .placedCloud(cell)
                state = .cloudPress
                preview = [.clearRain(cell)]
            } else {
                target = .stoppedCloud(cell)
                state = .inspectPress
            }
        case .cell(let cell):
            let change: ErosionPainterAction? = Self.change(cell, snapshot: snapshot, tool: tool)
            if let action = change, playing {
                target = .change(cell, action)
                state = .cellPress
                preview = [action]
            } else {
                target = .inspect(cell, blocked: change != nil)
                state = .inspectPress
            }
        case .empty:
            target = .nothing
            state = .emptyPress
        }
        var current: Touch = Touch(pointer: event.id, start: event.location, time: event.timestamp, target: target,
                                   snapshot: snapshot, orbit: orbit)
        var actions: [ErosionPainterGestureAction] = []
        if let shown = preview {
            current.previewing = true
            current.previewed = shown
            actions = [.preview(shown)]
        }
        touch = current
        return actions
    }

    /// Moves `touch`'s finger to `location` (a non-finite location changes nothing) in a view of `viewSize`: the travel
    /// grows to the farthest distance from the start; a press reaching ``dragDistance`` is decided once (see the file
    /// header); a scrub sends a changed epoch; when `previewing` (a move, not the release) a cloud drag sends its
    /// changed preview.
    private mutating func follow(_ touch: inout Touch, to location: Vec2, viewSize: Vec2,
                                 previewing: Bool) -> [ErosionPainterGestureAction] {
        guard location.isFinite, touch.start.isFinite else { return [] }
        touch.travel = max(touch.travel, (location - touch.start).length)
        let starting: Bool = !touch.dragging && touch.travel >= Self.dragDistance
        if starting { touch.dragging = true }
        switch touch.target {
        case .gauge:
            guard touch.dragging else { return [] }
            if starting { state = .scrub }
            guard let epoch = epoch(location, touch: touch, viewSize: viewSize), epoch != touch.epoch else {
                return []
            }
            touch.epoch = epoch
            return [.showEpoch(epoch)]
        case .change:
            guard starting, touch.previewing else { return [] }
            touch.previewing = false
            touch.previewed = nil
            return [.clearPreview]
        case .placedCloud(let source):
            guard touch.dragging else { return [] }
            if starting { state = .cloudDrag }
            guard previewing else { return [] }
            let wanted: [ErosionPainterAction]? = Self.movePreview(source, at: location, viewSize: viewSize,
                                                                   touch: touch)
            guard wanted != touch.previewed else { return [] }
            touch.previewed = wanted
            guard let shown = wanted else {
                touch.previewing = false
                return [.clearPreview]
            }
            touch.previewing = true
            return [.preview(shown)]
        case .stoppedCloud:
            guard starting else { return [] }
            return [.explain(Self.stageReason(touch.snapshot.stage))]
        case .fixedCloud:
            guard starting else { return [] }
            return [.explain(Self.fixedCloudReason)]
        case .inspect, .nothing:
            return []
        }
    }

    /// The preview of a cloud drag from `source` at `location` (see the file header): the move to the cell under the
    /// finger, the clear alone off the board, none over the source or at an unusable point.
    private static func movePreview(_ source: ErosionPainterCell, at location: Vec2, viewSize: Vec2,
                                    touch: Touch) -> [ErosionPainterAction]? {
        guard usable(viewSize), location.isFinite else { return nil }
        guard let cell = ErosionPainterPicker.cell(location, viewSize: viewSize, snapshot: touch.snapshot,
                                                   orbit: touch.orbit) else {
            return [.clearRain(source)]
        }
        return cell == source ? nil : [.clearRain(source), .rain(cell)]
    }

    /// Whether `point` picks `target` again with the touch-down snapshot and orbit (feature 514's T-R02G2204-014 rule):
    /// a press lifted over a neighbouring cell or off its cloud sends nothing.
    private static func releasesOverSameTarget(_ target: ErosionPainterPickTarget, at point: Vec2, viewSize: Vec2,
                                               touch: Touch) -> Bool {
        guard usable(viewSize), point.isFinite else { return false }
        return ErosionPainterPicker.pick(point, viewSize: viewSize, snapshot: touch.snapshot, orbit: touch.orbit)
            == target
    }

    /// The release actions of the one-finger gesture `touch` lifted by `event` (its last move already followed) in a
    /// view of `viewSize`; `snapshot` is the releasing snapshot.
    private mutating func release(_ touch: Touch, at event: PointerEvent, viewSize: Vec2,
                                  snapshot: ErosionPainterSceneSnapshot) -> [ErosionPainterGestureAction] {
        let tap: Bool = isTap(touch, at: event)
        if case .nothing = touch.target {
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
        switch touch.target {
        case .gauge:
            guard !touch.dragging, let epoch = epoch(event.location, touch: touch, viewSize: viewSize) else {
                return []
            }
            return [.showEpoch(epoch)]
        case .change(let cell, let change):
            guard !touch.dragging else { return [] }
            guard Self.releasesOverSameTarget(.cell(cell), at: event.location, viewSize: viewSize, touch: touch) else {
                return [.clearPreview]
            }
            guard playing else { return [.clearPreview, .explain(Self.stageReason(snapshot.stage))] }
            guard let send = Self.send(change) else { return [.clearPreview] }
            return [send, .clearPreview]
        case .placedCloud(let source):
            guard touch.dragging else {
                guard Self.releasesOverSameTarget(.cloud(source, fixed: false), at: event.location,
                                                  viewSize: viewSize, touch: touch) else {
                    return [.clearPreview]
                }
                guard playing else { return [.clearPreview, .explain(Self.stageReason(snapshot.stage))] }
                return [.send("cell.clear", Self.values(source)), .clearPreview]
            }
            return Self.dropCloud(source, at: event.location, viewSize: viewSize, touch: touch, snapshot: snapshot)
        case .stoppedCloud(let cell):
            guard tap else { return [] }
            return [.inspect(touch.snapshot.inspected == cell ? nil : cell),
                    .explain(Self.stageReason(touch.snapshot.stage))]
        case .fixedCloud(let cell):
            guard tap else { return [] }
            return [.inspect(touch.snapshot.inspected == cell ? nil : cell)]
        case .inspect(let cell, let blocked):
            guard tap else { return [] }
            var actions: [ErosionPainterGestureAction] = [.inspect(touch.snapshot.inspected == cell ? nil : cell)]
            if blocked { actions.append(.explain(Self.stageReason(touch.snapshot.stage))) }
            return actions
        case .nothing:
            return []
        }
    }

    /// The release of a cloud drag from `source` at `point` (see the file header); `snapshot` is the releasing one.
    private static func dropCloud(_ source: ErosionPainterCell, at point: Vec2, viewSize: Vec2, touch: Touch,
                                  snapshot: ErosionPainterSceneSnapshot) -> [ErosionPainterGestureAction] {
        guard snapshot.stage == .playing else { return [.clearPreview, .explain(stageReason(snapshot.stage))] }
        guard usable(viewSize), point.isFinite else { return [.clearPreview] }
        guard let target = ErosionPainterPicker.cell(point, viewSize: viewSize, snapshot: touch.snapshot,
                                                     orbit: touch.orbit) else {
            return [.send("cell.clear", values(source)), .clearPreview]
        }
        guard target != source else { return [.clearPreview] }
        let move: [ErosionPainterAction] = [.clearRain(source), .rain(target)]
        let judged: ErosionPainterPreview = ErosionPainterPreview.of(move, level: snapshot.level,
                                                                     arrangement: snapshot.arrangement,
                                                                     stage: snapshot.stage,
                                                                     actionsLeft: snapshot.actionsLeft)
        if let refusal = judged.refusal { return [.clearPreview, .explain(refusalReason(refusal))] }
        return [.send("cell.clear", values(source)), .send("cell.rain", values(target)), .clearPreview]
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
    private mutating func secondFinger() -> [ErosionPainterGestureAction] {
        var actions: [ErosionPainterGestureAction] = []
        if let current = touch, current.previewing { actions = [.clearPreview] }
        touch = nil
        lastTap = nil
        orbitMidpoint = tracker.centroid
        state = .orbiting
        return actions
    }

    // MARK: Helpers

    /// The epoch under `location` on the gauge (the cast x by the gauge formula of the touch-down snapshot's epochs
    /// run); nil for unusable input.
    private func epoch(_ location: Vec2, touch: Touch, viewSize: Vec2) -> Int? {
        guard Self.usable(viewSize), location.isFinite,
              let plane = ErosionPainterPicker.cast(location, viewSize: viewSize, orbit: touch.orbit) else {
            return nil
        }
        return ErosionPainterPicker.epoch(atPlaneX: plane.x, epochsRun: touch.snapshot.epochsRun)
    }

    /// Whether `size` is finite and positive on both axes.
    private static func usable(_ size: Vec2) -> Bool {
        size.x.isFinite && size.y.isFinite && size.x > 0 && size.y > 0
    }
}
