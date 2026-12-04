// SceneControls.swift — feature R03-F08 T-R03F08-006 (FR-R03F08-004 to FR-R03F08-006, FR-R03F08-008,
// FR-R03F08-011; SC-R03F08-002, SC-R03F08-003, SC-R03F08-005; clarifications 2 and 5; research D3, D4; contract
// specs/r03-f08-touch-control-camera-and-accessibil/contracts/controls-api.md). Object control descriptions keyed by
// the `ScenePicker` ids: pick → action, a coverage check between descriptions and pickables, a platform-free element
// model whose frames are the screen rectangles of each shape's projected bounding box, and a dial that binds an
// `AssistiveStep` to a `ControlHistory`. Pure, deterministic `Double` arithmetic; the UIKit adapter lives in
// VisualCoreUI.
import VisualCoreMath

/// How an object behaves for VoiceOver and Switch Control.
///
/// Range: four kinds. Cost: O(1). Deterministic.
public enum ControlKind: Sendable, Equatable {
    /// One activation action (trait `.button`).
    case button
    /// Increment and decrement (trait `.adjustable`); activation is also offered.
    case adjustable
    /// A button with an on or off state (traits `.button`, plus `.selected` when on).
    case toggle(isOn: Bool)
    /// A part to read, not to act on (trait `.staticText`): VoiceOver speaks its label and value and does not call it
    /// a button; an activation still reaches the handler, so a game may read it again (R03-G03-06, a fixed prism or
    /// a chord ring of Prism Symphony).
    case staticElement
}

/// The description of one pickable object: its id, spoken label and value, kind, named actions and hint.
///
/// Range: `id` ≥ 0 (matching a ``Pickable/id``); `label` non-empty; every action name non-empty. Cost: O(a) to
/// validate the action names. Deterministic.
public struct ObjectControl: Sendable, Equatable {
    /// The id of the pickable this control describes, ≥ 0.
    public let id: Int
    /// The spoken label, never empty.
    public let label: String
    /// The spoken value text (may be empty).
    public let value: String
    /// The kind, which sets the traits.
    public let kind: ControlKind
    /// Named actions offered as custom actions, in order; each non-empty.
    public let actions: [String]
    /// The optional spoken hint.
    public let hint: String?

    /// A validated control description.
    ///
    /// Range: see the type. Cost: O(a) for a action names (a = actions.count). Deterministic.
    /// - Throws: ``SceneControlError/control(_:)`` with `"id"` for a negative id, `"label"` for an empty label and
    ///   `"action"` for an empty action name.
    public init(id: Int, label: String, value: String = "", kind: ControlKind = .button, actions: [String] = [],
                hint: String? = nil) throws(SceneControlError) {
        guard id >= 0 else { throw .control("id") }
        guard !label.isEmpty else { throw .control("label") }
        for action in actions where action.isEmpty { throw .control("action") }
        self.id = id
        self.label = label
        self.value = value
        self.kind = kind
        self.actions = actions
        self.hint = hint
    }
}

/// An action a control receives from a pick, VoiceOver or Switch Control.
///
/// Range: five cases. Cost: O(1). Deterministic.
public enum ControlAction: Sendable, Equatable {
    /// Activate (tap, double tap with VoiceOver).
    case activate
    /// Step an adjustable control up.
    case increment
    /// Step an adjustable control down.
    case decrement
    /// A named custom action of the control.
    case named(String)
    /// The scene container's "Reset view" action (id −1).
    case resetView
}

/// A screen rectangle in points, origin top left, y down.
///
/// Range: finite; width and height ≥ 0 for the frames ``SceneControls`` produces. Cost: O(1). Deterministic.
public struct SceneFrame: Sendable, Equatable {
    /// The left edge in points.
    public let x: Double
    /// The top edge in points.
    public let y: Double
    /// The width in points.
    public let width: Double
    /// The height in points.
    public let height: Double

    /// A frame with the given edges and size. Cost: O(1). Deterministic.
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    /// The empty frame at the origin, used for hidden elements.
    static let zero = SceneFrame(x: 0, y: 0, width: 0, height: 0)
}

/// One platform-free accessibility element: a control description plus its screen frame and visibility.
///
/// Range: `frame` inside the viewport when visible, ``SceneFrame`` zero when hidden. Cost: O(1). Deterministic.
public struct SceneElement: Sendable, Equatable {
    /// The control id.
    public let id: Int
    /// The spoken label.
    public let label: String
    /// The spoken value text.
    public let value: String
    /// The kind, which sets the traits.
    public let kind: ControlKind
    /// The named actions.
    public let actions: [String]
    /// The optional hint.
    public let hint: String?
    /// The screen frame in points (zero when hidden).
    public let frame: SceneFrame
    /// True when the pickable is missing or unusable, its box centre is behind the camera, or its frame lies entirely
    /// outside the viewport; hidden elements are left out of the platform list.
    public let isHidden: Bool

    /// An element with every field given (for adapters and tests). Cost: O(1). Deterministic.
    public init(id: Int, label: String, value: String, kind: ControlKind, actions: [String], hint: String?,
                frame: SceneFrame, isHidden: Bool) {
        self.id = id
        self.label = label
        self.value = value
        self.kind = kind
        self.actions = actions
        self.hint = hint
        self.frame = frame
        self.isHidden = isHidden
    }
}

/// The result of comparing control descriptions with pickables.
///
/// Range: both lists ascending, without repeats. Cost: O(1). Deterministic.
public struct ControlCoverage: Sendable, Equatable {
    /// Pickable ids without a control, ascending.
    public let undescribed: [Int]
    /// Control ids without a pickable, ascending.
    public let orphans: [Int]

    /// A coverage result with the given lists. Cost: O(1). Deterministic.
    public init(undescribed: [Int], orphans: [Int]) {
        self.undescribed = undescribed
        self.orphans = orphans
    }
}

/// The control descriptions of one scene: pick resolution, coverage and the accessibility element model.
///
/// Range: 0 … ``maxControls`` controls with unique ids. Cost: see each method. Deterministic: equal inputs give equal
/// results on every platform.
public struct SceneControls: Sendable, Equatable {
    /// The most controls one scene accepts: 1,024.
    public static let maxControls = 1_024
    /// The controls, in declared order.
    public let controls: [ObjectControl]

    /// Validated scene controls.
    ///
    /// Range: at most 1,024 controls, ids unique. Cost: O(n). Deterministic.
    /// - Throws: ``SceneControlError/control(_:)`` with `"count"` for more than ``maxControls`` controls, then
    ///   ``SceneControlError/duplicate(_:)`` for the first id seen twice.
    public init(_ controls: [ObjectControl]) throws(SceneControlError) {
        guard controls.count <= Self.maxControls else { throw .control("count") }
        var seen: Set<Int> = []
        for control in controls {
            if !seen.insert(control.id).inserted { throw .duplicate(control.id) }
        }
        self.controls = controls
    }

    /// The control and action a pick resolves to: ``ControlAction/activate`` for every kind (button, toggle and
    /// adjustable, whose increment and decrement come from VoiceOver instead); nil for an empty pick or a pick whose
    /// id has no control. Range: any pick. Cost: O(n). Deterministic.
    public func action(for pick: PickResult?) -> (id: Int, action: ControlAction)? {
        guard let pick else { return nil }
        for control in controls where control.id == pick.id { return (id: control.id, action: .activate) }
        return nil
    }

    /// Pickable ids without a control and control ids without a pickable, each ascending without repeats.
    /// Range: any lists. Cost: O((n + p) log(n + p)). Deterministic.
    public func coverage(pickables: [Pickable]) -> ControlCoverage {
        let described: Set<Int> = Set(controls.map(\.id))
        var pickableIds: Set<Int> = []
        for pickable in pickables { pickableIds.insert(pickable.id) }
        let undescribed: [Int] = pickableIds.subtracting(described).sorted()
        let orphans: [Int] = described.subtracting(pickableIds).sorted()
        return ControlCoverage(undescribed: undescribed, orphans: orphans)
    }

    /// One element per control, in control order, with the frame of its pickable (the first with the same id).
    ///
    /// The frame is the rectangle of the pickable's bounding box corners projected through `viewProjection`
    /// (clip = M · (p, 1); a corner with clip w ≤ 1e-9 is ignored; screen x = (ndc.x + 1) / 2 · w, y = (1 − ndc.y) /
    /// 2 · h, the `ScreenProjection` convention), clipped to [0, w] × [0, h]. An element is hidden, with a zero frame,
    /// when its pickable is missing or has no finite bounds (empty mesh or polytope, non-finite values), the box
    /// centre is behind the camera (clip w ≤ 1e-9), the rectangle lies entirely outside the viewport, or the viewport
    /// is not finite and positive. Bounds: sphere centre ± r; box; capsule ends ± r; tube samples ± radius; ribbon
    /// samples ± width / 2; polytope vertices (`Double(x) / Double(w)`); mesh `Mesh.bounds`; instances the union of
    /// each model's 8 transformed mesh-bound corners.
    ///
    /// Range: any input. Cost: O(n + p + Σ shape size) for n controls and p pickables. Deterministic.
    public func elements(pickables: [Pickable], viewProjection: Mat4, viewport: Vec2) -> [SceneElement] {
        var shapes: [Int: PickShape] = [:]
        for pickable in pickables where shapes[pickable.id] == nil { shapes[pickable.id] = pickable.shape }
        let validViewport: Bool = viewport.isFinite && viewport.x > 0 && viewport.y > 0
        var out: [SceneElement] = []
        out.reserveCapacity(controls.count)
        for control in controls {
            var frame: SceneFrame? = nil
            if validViewport, let shape = shapes[control.id], let box = Self.bounds(of: shape) {
                frame = Self.frame(min: box.min, max: box.max, viewProjection: viewProjection, viewport: viewport)
            }
            out.append(SceneElement(id: control.id, label: control.label, value: control.value, kind: control.kind,
                                    actions: control.actions, hint: control.hint, frame: frame ?? .zero,
                                    isHidden: frame == nil))
        }
        return out
    }

    // MARK: - Bounds and projection

    /// The clip-space w at or below which a point counts as behind the camera.
    static let behindLimit: Double = 1e-9

    /// The axis-aligned world bounds of `shape`, or nil when it has no finite bounds. Cost: O(shape size).
    static func bounds(of shape: PickShape) -> (min: Vec3, max: Vec3)? {
        var box: Box = Box()
        switch shape {
        case let .sphere(center, radius):
            box.add(center, pad: radius)
        case let .box(low, high):
            box.add(low, pad: 0)
            box.add(high, pad: 0)
        case let .capsule(a, b, radius):
            box.add(a, pad: radius)
            box.add(b, pad: radius)
        case let .tube(samples, radius):
            for p in samples.positions { box.add(p, pad: radius) }
        case let .ribbon(samples, width):
            for p in samples.positions { box.add(p, pad: width / 2) }
        case let .polytope(polytope):
            for v in polytope.vertices {
                let w: Double = Double(v.w)
                box.add(Vec3(Double(v.x) / w, Double(v.y) / w, Double(v.z) / w), pad: 0)
            }
        case let .mesh(mesh):
            guard case let .box(low, high) = mesh.bounds else { return nil }
            box.add(low, pad: 0)
            box.add(high, pad: 0)
        case let .instances(mesh, models):
            guard case let .box(low, high) = mesh.bounds else { return nil }
            let corners: [Vec3] = Self.corners(low, high)
            for model in models {
                for corner in corners { box.add(model.applyPoint(corner), pad: 0) }
            }
        }
        return box.result
    }

    /// The 8 corners of the box `low`…`high`, x slowest.
    static func corners(_ low: Vec3, _ high: Vec3) -> [Vec3] {
        var out: [Vec3] = []
        out.reserveCapacity(8)
        for x in [low.x, high.x] {
            for y in [low.y, high.y] {
                for z in [low.z, high.z] { out.append(Vec3(x, y, z)) }
            }
        }
        return out
    }

    /// The clipped screen rectangle of the box, or nil when it is hidden. Cost: 9 projections.
    static func frame(min low: Vec3, max high: Vec3, viewProjection: Mat4, viewport: Vec2) -> SceneFrame? {
        let centre: Vec4 = viewProjection * Vec4((low + high) * 0.5, 1)
        guard centre.w.isFinite, centre.w > behindLimit else { return nil }
        var minX: Double = .infinity, minY: Double = .infinity
        var maxX: Double = -.infinity, maxY: Double = -.infinity
        for corner in corners(low, high) {
            let clip: Vec4 = viewProjection * Vec4(corner, 1)
            guard clip.w.isFinite, clip.w > behindLimit else { continue }
            let sx: Double = (clip.x / clip.w + 1) / 2 * viewport.x
            let sy: Double = (1 - clip.y / clip.w) / 2 * viewport.y
            guard sx.isFinite, sy.isFinite else { continue }
            minX = Swift.min(minX, sx)
            maxX = Swift.max(maxX, sx)
            minY = Swift.min(minY, sy)
            maxY = Swift.max(maxY, sy)
        }
        guard minX <= maxX, minY <= maxY else { return nil }
        let left: Double = Swift.max(0, minX), right: Double = Swift.min(viewport.x, maxX)
        let top: Double = Swift.max(0, minY), bottom: Double = Swift.min(viewport.y, maxY)
        guard left <= right, top <= bottom else { return nil }
        return SceneFrame(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// An accumulating axis-aligned box that turns invalid on any non-finite input.
    struct Box {
        var low: Vec3 = Vec3(.infinity, .infinity, .infinity)
        var high: Vec3 = Vec3(-.infinity, -.infinity, -.infinity)
        var count: Int = 0
        var finite: Bool = true

        /// Adds the cube of half-size `pad` around `p`.
        mutating func add(_ p: Vec3, pad: Double) {
            guard p.isFinite, pad.isFinite else { finite = false; return }
            let r: Double = Swift.abs(pad)
            low = Vec3(Swift.min(low.x, p.x - r), Swift.min(low.y, p.y - r), Swift.min(low.z, p.z - r))
            high = Vec3(Swift.max(high.x, p.x + r), Swift.max(high.y, p.y + r), Swift.max(high.z, p.z + r))
            count += 1
        }

        /// The box, or nil when empty or invalid.
        var result: (min: Vec3, max: Vec3)? {
            guard finite, count > 0, low.isFinite, high.isFinite else { return nil }
            return (min: low, max: high)
        }
    }
}

/// A dial: an ``AssistiveStep`` whose every change is recorded in a ``ControlHistory`` and can be undone and redone.
///
/// Range: the value always inside the step's range. Cost: O(1) per step; ``set(index:)``, ``undo()`` and ``redo()``
/// walk O(|Δindex|) steps (`AssistiveStep` exposes no index setter). Deterministic: values are
/// `start + index · step`, never accumulated sums.
public struct DialControl: Sendable, Equatable {
    /// The step control holding the current index.
    public private(set) var step: AssistiveStep
    /// The history of values; labels are `"increment"`, `"decrement"` and `"set"`.
    public private(set) var history: ControlHistory<Double>

    /// A dial at the step's current value with an empty history.
    ///
    /// Range: `historyDepth` 1 … 1,000. Cost: O(1). Deterministic.
    /// - Throws: ``SceneControlError/dial(_:)`` with `"historyDepth"` for a depth outside 1 … 1,000.
    public init(step: AssistiveStep, historyDepth: Int = 100) throws(SceneControlError) {
        do {
            self.history = try ControlHistory<Double>(depth: historyDepth)
        } catch {
            throw .dial("historyDepth")
        }
        self.step = step
    }

    /// The current value. Cost: O(1). Deterministic.
    public var value: Double { step.value }

    /// Takes one step up and records it; false (nothing changed) at the upper end. Cost: O(1). Deterministic.
    public mutating func increment() -> Bool {
        guard let change = step.increment() else { return false }
        history.record("increment", before: change.before, after: change.after)
        return true
    }

    /// Takes one step down and records it; false (nothing changed) at the lower end. Cost: O(1). Deterministic.
    public mutating func decrement() -> Bool {
        guard let change = step.decrement() else { return false }
        history.record("decrement", before: change.before, after: change.after)
        return true
    }

    /// Moves to `index` steps from the start (value `start + index · step`) and records the change as `"set"`
    /// (nothing is recorded when the value does not change).
    ///
    /// Range: indices whose value lies inside the step range. Cost: O(|index − current index|). Deterministic.
    /// - Throws: ``SceneControlError/dial(_:)`` with `"index"` for an index outside the range; nothing changes.
    public mutating func set(index: Int) throws(SceneControlError) {
        let target: Double = index == 0 ? step.start : step.start + Double(index) * step.step
        guard target.isFinite, step.range.contains(target) else { throw .dial("index") }
        let before: Double = step.value
        guard walk(to: index) else { throw .dial("index") }
        history.record("set", before: before, after: step.value)
    }

    /// Restores the value before the newest applied change; false when there is nothing to undo.
    /// Cost: O(|Δindex|). Deterministic.
    public mutating func undo() -> Bool {
        guard let restored = history.undo() else { return false }
        return walk(to: index(of: restored))
    }

    /// Reapplies the oldest undone change; false when there is nothing to redo. Cost: O(|Δindex|). Deterministic.
    public mutating func redo() -> Bool {
        guard let reapplied = history.redo() else { return false }
        return walk(to: index(of: reapplied))
    }

    /// The step index whose value is `value` (values in the history are exact step values).
    private func index(of value: Double) -> Int {
        let raw: Double = ((value - step.start) / step.step).rounded()
        guard raw.isFinite, raw.magnitude < 1e15 else { return step.index }
        return Int(raw)
    }

    /// Steps the control until its index is `target`; false (with the control back where it was) when a step is
    /// refused.
    private mutating func walk(to target: Int) -> Bool {
        let saved: AssistiveStep = step
        while step.index < target {
            guard step.increment() != nil else { step = saved; return false }
        }
        while step.index > target {
            guard step.decrement() != nil else { step = saved; return false }
        }
        return true
    }
}
