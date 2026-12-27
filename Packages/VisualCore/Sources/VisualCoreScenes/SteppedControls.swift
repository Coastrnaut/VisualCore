// SteppedControls — feature R03-G02-06 T-R03G0206-004 (agent A) (FR-R03G0206-012; SC-R03G0206-006; research D1, D2,
// D3; data-model.md; contract specs/r03-g02-06-touch-and-spatial-interaction/contracts/interaction.md). The pure
// pieces of a stepped-dial game's input that Harmonic Helix (R03-G01-06) and Ripple Clockwork (R03-G02-06) share:
//   - `SteppedDrag`: a travel in points rounded to whole steps, half away from zero, clamped to ±limit;
//   - `ScreenAxis`: the unit screen image of a world vector at a point, with a foreshortening fallback to screen +x
//     (Helix's drag direction with the axis and reference vectors as parameters);
//   - `RingTwist`: the signed tangential travel of a finger moving around the screen image of a ring, positive for an
//     anticlockwise motion when the ring's normal faces the camera;
//   - `SceneKeyModifiers`, `SceneKeyInput`, `SceneKeyBinding<Command>`: a key table as plain data (the iOS bridge maps
//     it to `UIKeyCommand`s);
//   - `SceneAnnouncements`: the fixed refusal and level-ended texts.
// Screen points have the origin at the top left with y down (`ScreenProjection`). Pure, deterministic `Double`
// arithmetic; no clock, no randomness, no UIKit.
import VisualCoreMath
import VisualCoreSimulation

/// Rounds a drag travel to whole dial steps.
///
/// Range: any input. Cost: O(1). Deterministic.
public enum SteppedDrag {
    /// The whole steps of `travel` points at `stepTravel` points per step: round(travel ÷ stepTravel) half away from
    /// zero, clamped to −limit … +limit.
    ///
    /// Range: 0 for a non-finite `travel`, a `stepTravel` that is not finite and positive, a `limit` below 1, or a
    /// quotient that overflows to infinity; otherwise −limit … +limit. Cost: O(1). Deterministic.
    public static func steps(travel: Double, stepTravel: Double, limit: Int) -> Int {
        guard limit >= 1, travel.isFinite, stepTravel.isFinite, stepTravel > 0 else { return 0 }
        let raw: Double = (travel / stepTravel).rounded(.toNearestOrAwayFromZero)
        guard raw.isFinite else { return 0 }
        let bound: Double = Double(limit)
        return Int(min(max(raw, -bound), bound))
    }
}

/// The screen direction of a world vector at a world point.
///
/// Range: any input; the result has unit length. Cost: O(1). Deterministic.
public enum ScreenAxis {
    /// The default foreshortening limit: below 0.25 × the image of the reference vector, screen +x is used.
    ///
    /// Range: 0.25. Cost: O(1). Deterministic.
    public static let foreshortening: Double = 0.25

    /// The unit screen direction of `vector` at `point`, or (1, 0) when it is foreshortened.
    ///
    /// Projects `point`, `point + vector` and `point + reference` to screen points through `viewProjection`. The
    /// result is the normalized image of the `vector` step; it is (1, 0) when that image is shorter than
    /// `foreshortening` × the image of the `reference` step, when it has zero length, when any of the three points
    /// lies behind the camera (clip w ≤ 0), or for non-finite input or a viewport that is not finite and positive.
    /// Screen y grows downwards, so a vector pointing up on screen gives a direction with negative y. With `vector`
    /// (0, 0, 1) and `reference` (1, 0, 0) this is Harmonic Helix's drag direction (research D1).
    ///
    /// Range: any input; the result has unit length. Cost: three projections, O(1). Deterministic.
    public static func direction(of vector: Vec3, at point: Vec3, viewport: Vec2, viewProjection: Mat4,
                                 reference: Vec3, foreshortening: Double = ScreenAxis.foreshortening) -> Vec2 {
        let fallback: Vec2 = Vec2(1, 0)
        guard point.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return fallback }
        guard let base = ScreenProjection.project(point, viewProjection: viewProjection, viewport: viewport),
              let image = ScreenProjection.project(point + vector, viewProjection: viewProjection,
                                                   viewport: viewport),
              let across = ScreenProjection.project(point + reference, viewProjection: viewProjection,
                                                    viewport: viewport) else { return fallback }
        let axis: Vec2 = image.point - base.point
        let unit: Vec2 = across.point - base.point
        let axisLength: Double = axis.length
        guard axis.isFinite, unit.isFinite, axisLength > 0,
              axisLength >= foreshortening * unit.length else { return fallback }
        return axis / axisLength
    }
}

/// The twist of a finger around the screen image of a ring (research D3).
///
/// The screen centre `centre` is the projected ring centre; `extent` is the largest distance from it of the projected
/// points centre ± radius · u and centre ± radius · w (u, w orthonormal in the ring plane); `sense` is
/// sign(n · (eye − centre)): +1 when the ring's normal faces the camera, −1 when the camera sees it from behind. A
/// finger move by Δp at p travels sense · Δp · perp(p − c) ÷ |p − c| with perp(x, y) = (y, −x), the anticlockwise
/// tangent on a y-down screen; so an anticlockwise finger motion seen from +n gives positive travel, and a full turn
/// at radius ρ points travels 2πρ.
///
/// Range: `sense` is ±1; `extent` ≥ `minimumExtent`; every value finite. Cost: O(1). Deterministic.
public struct RingTwist: Sendable, Equatable {
    /// The cosine below which the ring counts as edge-on and has no sense: |n̂ · (eye − centre)̂| ≤ 1e-9.
    ///
    /// Range: 1e-9. Cost: O(1). Deterministic.
    public static let edgeOnCosine: Double = 1e-9

    /// The projected ring centre, screen points (origin top left, y down).
    public let centre: Vec2
    /// +1 when the ring's normal faces the camera, −1 when it faces away.
    public let sense: Double
    /// The largest distance from ``centre`` of the projected rim points along two orthonormal in-plane directions,
    /// screen points.
    public let extent: Double
    /// The finger distance from ``centre`` below which a move travels 0, screen points (the touch radius).
    public let minimumExtent: Double

    /// The twist of the ring of `radius` world units around `centre` with normal `axis`, seen through
    /// `viewProjection` from `eye` in a `viewport` of w × h points.
    ///
    /// Nil when any input is not finite, `radius` or `minimumExtent` is negative or `radius` is 0, `axis` has zero
    /// length, the eye coincides with the centre, the ring is edge-on (|n̂ · (eye − centre)̂| ≤ ``edgeOnCosine``), the
    /// centre lies behind the camera (clip w ≤ 0) or the viewport is not finite and positive, or when the extent is
    /// below `minimumExtent`. A rim point behind the camera is left out of the extent.
    ///
    /// Range: any input. Cost: five projections, O(1). Deterministic.
    public init?(centre: Vec3, axis: Vec3, radius: Double, viewport: Vec2, viewProjection: Mat4, eye: Vec3,
                 minimumExtent: Double) {
        guard centre.isFinite, axis.isFinite, eye.isFinite, radius.isFinite, radius > 0,
              minimumExtent.isFinite, minimumExtent >= 0 else { return nil }
        let axisLength: Double = axis.length
        guard axisLength > 0, axisLength.isFinite else { return nil }
        let normal: Vec3 = axis / axisLength
        let toEye: Vec3 = eye - centre
        let toEyeLength: Double = toEye.length
        guard toEyeLength > 0, toEyeLength.isFinite else { return nil }
        let cosine: Double = normal.dot(toEye) / toEyeLength
        guard cosine.isFinite, abs(cosine) > Self.edgeOnCosine else { return nil }
        guard let projected = ScreenProjection.project(centre, viewProjection: viewProjection,
                                                       viewport: viewport) else { return nil }
        let (u, w): (Vec3, Vec3) = Self.planeBasis(normal)
        var extent: Double = 0
        let rim: [Vec3] = [centre + u * radius, centre - u * radius, centre + w * radius, centre - w * radius]
        for point in rim {
            guard let image = ScreenProjection.project(point, viewProjection: viewProjection,
                                                       viewport: viewport) else { continue }
            let distance: Double = (image.point - projected.point).length
            if distance.isFinite { extent = max(extent, distance) }
        }
        guard extent >= minimumExtent, extent > 0 else { return nil }
        self.centre = projected.point
        self.sense = cosine > 0 ? 1 : -1
        self.extent = extent
        self.minimumExtent = minimumExtent
    }

    /// The signed tangential travel of a finger move by `delta` that ends at `point`: sense · delta ·
    /// perp(point − centre) ÷ |point − centre| with perp(x, y) = (y, −x).
    ///
    /// Range: 0 for non-finite input or when `point` lies closer than ``minimumExtent`` to ``centre`` (or on it);
    /// otherwise |travel| ≤ |delta|. Cost: O(1). Deterministic.
    public func travel(at point: Vec2, delta: Vec2) -> Double {
        guard point.isFinite, delta.isFinite else { return 0 }
        let offset: Vec2 = point - centre
        let distance: Double = offset.length
        guard distance.isFinite, distance > 0, distance >= minimumExtent else { return 0 }
        let tangent: Vec2 = Vec2(offset.y, -offset.x) / distance
        let result: Double = sense * delta.dot(tangent)
        return result.isFinite ? result : 0
    }

    /// Two orthonormal directions u, w spanning the plane with unit `normal`: u = normalize(normal × a) with a the
    /// world x axis, or the world y axis when |normal.x| ≥ 0.9; w = normal × u. Cost: O(1). Deterministic.
    static func planeBasis(_ normal: Vec3) -> (Vec3, Vec3) {
        let helper: Vec3 = abs(normal.x) < 0.9 ? Vec3(1, 0, 0) : Vec3(0, 1, 0)
        let u: Vec3 = normal.cross(helper).normalized
        let w: Vec3 = normal.cross(u)
        return (u, w)
    }
}

extension RingTwist {
    /// The twist of the ring of `radius` world units around `centre` with normal `axis`, seen through `camera` in a
    /// `viewport` of w × h points (R03-G06-06 research D8, lift L1, from the `twist` functions of Prism Symphony's,
    /// Ripple Clockwork's and Harmonic Archipelago's picking).
    ///
    /// Equal to ``init(centre:axis:radius:viewport:viewProjection:eye:minimumExtent:)`` called with
    /// `camera.viewProjection(aspect: viewport.x / viewport.y)` and `camera.eye`; nil, in addition to that
    /// initializer's cases, when the viewport is not finite or a side is 0 or negative.
    ///
    /// Range: any input; `minimumExtent` is the touch radius (22 … 44 points) in the games. Cost: five projections,
    /// O(1). Deterministic.
    public init?(centre: Vec3, axis: Vec3, radius: Double, camera: OrbitCamera, viewport: Vec2,
                 minimumExtent: Double) {
        guard viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return nil }
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        self.init(centre: centre, axis: axis, radius: radius, viewport: viewport, viewProjection: viewProjection,
                  eye: camera.eye, minimumExtent: minimumExtent)
    }

    /// This twist, or nil when a finger down at `touch` lies within `touchRadius` of ``centre`` (|touch − centre| <
    /// touchRadius): a finger that close cannot read a twist, and the caller uses screen +x travel instead (R03-G06-06
    /// research D3 and D8, lift L1, the near-centre line of the twist games' `touchTarget`).
    ///
    /// Range: any input; a NaN in `touch` or `touchRadius` compares false and keeps the twist. Cost: O(1).
    /// Deterministic.
    public func usable(at touch: Vec2, touchRadius: Double) -> RingTwist? {
        (touch - centre).length < touchRadius ? nil : self
    }
}

/// The modifier keys of a key binding, as plain flags (the iOS bridge maps them to `UIKeyModifierFlags`).
///
/// Range: any combination of shift (bit 1) and command (bit 2). Cost: O(1). Deterministic.
public struct SceneKeyModifiers: OptionSet, Sendable, Hashable {
    /// The raw flag bits: 1 shift, 2 command.
    public let rawValue: Int

    /// Flags from raw bits.
    ///
    /// Range: any integer; only bits 1 and 2 have a meaning. Cost: O(1). Deterministic.
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    /// The Shift key (bit 1).
    public static let shift: SceneKeyModifiers = SceneKeyModifiers(rawValue: 1)
    /// The Command key (bit 2).
    public static let command: SceneKeyModifiers = SceneKeyModifiers(rawValue: 2)
}

/// The UIKit input strings of the special keys a scene binds (the values of `UIKeyCommand.inputRightArrow` and
/// friends, kept as plain strings so the table stays free of UIKit).
///
/// Range: five fixed strings. Cost: O(1). Deterministic.
public enum SceneKeyInput {
    /// The right arrow key: "UIKeyInputRightArrow".
    public static let rightArrow: String = "UIKeyInputRightArrow"
    /// The left arrow key: "UIKeyInputLeftArrow".
    public static let leftArrow: String = "UIKeyInputLeftArrow"
    /// The up arrow key: "UIKeyInputUpArrow".
    public static let upArrow: String = "UIKeyInputUpArrow"
    /// The down arrow key: "UIKeyInputDownArrow".
    public static let downArrow: String = "UIKeyInputDownArrow"
    /// The Escape key: "UIKeyInputEscape".
    public static let escape: String = "UIKeyInputEscape"
}

/// One row of a key table: an input string, its modifiers and the command it sends.
///
/// Range: any input string (a character such as "\t", "\r", " ", "z", or a ``SceneKeyInput`` constant) and any
/// modifiers. Cost: O(1). Deterministic.
public struct SceneKeyBinding<Command: Sendable & Equatable>: Sendable, Equatable {
    /// The key's input string.
    public let input: String
    /// The modifier keys held with it.
    public let modifiers: SceneKeyModifiers
    /// The command the key sends.
    public let command: Command

    /// A binding.
    ///
    /// Range: any values. Cost: O(1). Deterministic.
    public init(input: String, modifiers: SceneKeyModifiers, command: Command) {
        self.input = input
        self.modifiers = modifiers
        self.command = command
    }

    /// The command of the first row of `table` whose input and modifiers both equal the key press, or nil when no
    /// row matches. Matching is exact: every modifier flag must be equal.
    ///
    /// Range: any table and key press. Cost: O(table rows). Deterministic.
    public static func command(in table: [SceneKeyBinding<Command>], input: String,
                               modifiers: SceneKeyModifiers) -> Command? {
        for binding in table where binding.input == input && binding.modifiers == modifiers {
            return binding.command
        }
        return nil
    }
}

/// The fixed announcement texts of refused actions and ended levels shared by the stepped-dial games.
///
/// Range: seven fixed, non-empty strings. Cost: O(1). Deterministic.
public enum SceneAnnouncements {
    /// The move budget is spent: "No moves left — undo or restart".
    public static let noMovesLeft: String = "No moves left \u{2014} undo or restart"
    /// The undo history is empty: "Nothing to undo".
    public static let nothingToUndo: String = "Nothing to undo"
    /// The redo history is empty: "Nothing to redo".
    public static let nothingToRedo: String = "Nothing to redo"
    /// The action names an unknown control or an amount out of range: "That move is not possible".
    public static let notPossible: String = "That move is not possible"
    /// An action after a solved level: "Solved — undo or restart to keep playing".
    public static let solved: String = "Solved \u{2014} undo or restart to keep playing"
    /// An action after a solved level whose rules refuse undo and restart: "Solved — this level is finished".
    public static let finished: String = "Solved \u{2014} this level is finished"
    /// An action after a failed level: "Out of moves — undo or restart to keep playing".
    public static let outOfMoves: String = GuideSentences.outOfMoves
}

extension SceneElement {
    /// This element with its frame grown about its centre to at least `minimum` × `minimum` points and shifted inside
    /// `viewport` where it fits (R03-G02-06 research D1, lifted from Harmonic Helix's input view so every game's
    /// accessibility frames reach the HUD touch target the same way); a hidden element, or one already at least
    /// `minimum` in both sides, is returned unchanged.
    ///
    /// Range: any element, `minimum` ≥ 0 and viewport in points. Cost: O(1). Deterministic.
    public func grown(minimum: Double, viewport: Vec2) -> SceneElement {
        guard !isHidden else { return self }
        guard frame.width < minimum || frame.height < minimum else { return self }
        let width: Double = max(frame.width, minimum)
        let height: Double = max(frame.height, minimum)
        func place(_ origin: Double, _ size: Double, _ grown: Double, _ limit: Double) -> Double {
            let start: Double = origin + size / 2 - grown / 2
            guard limit >= grown else { return start }
            return min(max(start, 0), limit - grown)
        }
        let grownFrame: SceneFrame = SceneFrame(x: place(frame.x, frame.width, width, viewport.x),
                                                y: place(frame.y, frame.height, height, viewport.y),
                                                width: width, height: height)
        return SceneElement(id: id, label: label, value: value, kind: kind, actions: actions, hint: hint,
                            frame: grownFrame, isHidden: false)
    }
}

extension GestureDeclaration {
    /// The four declarations every orbiting dial scene uses (R03-G02-06 research D1, lifted from Harmonic Helix and
    /// Ripple Clockwork): pinch (priority 4, two pointers), double tap (3, one), tap (2, one) and drag (1, one), with
    /// the ids "pinch", "double", "tap" and "drag" that `CameraGestureMap.kind(ofDeclaration:)` reads.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let sceneDefaults: [GestureDeclaration] = [
        GestureDeclaration(id: "pinch", kind: .pinch, priority: 4, pointers: 2),
        GestureDeclaration(id: "double", kind: .doubleTap, priority: 3, pointers: 1),
        GestureDeclaration(id: "tap", kind: .tap, priority: 2, pointers: 1),
        GestureDeclaration(id: "drag", kind: .drag, priority: 1, pointers: 1),
    ]
}

extension CameraGestureMap {
    /// The map with its default parameters (R03-G02-06 research D1); the force-try cannot trap because the
    /// defaults are finite and positive.
    ///
    /// Range: fixed. Cost: O(1). Deterministic.
    public static let standard: CameraGestureMap = try! CameraGestureMap()

    /// The camera gesture of a `GestureDeclaration.sceneDefaults` id: "drag", "pinch" and "double" map to their
    /// gestures; any other id, the tap included, gives nil.
    ///
    /// Range: any string. Cost: O(1). Deterministic.
    public static func kind(ofDeclaration id: String) -> CameraGesture? {
        switch id {
        case "drag": .drag
        case "pinch": .pinch
        case "double": .doubleTap
        default: nil
        }
    }
}

extension PickShape {
    /// A tube pick shape of `radius` along `points` (closed or open), or nil when a point is not finite, the points
    /// merge to too few samples or the radius is not finite and positive (R03-G02-06 research D1, lifted from
    /// Harmonic Helix and Ripple Clockwork picking).
    ///
    /// Range: any input. Cost: O(points). Deterministic.
    public static func curve(_ points: [Vec3], closed: Bool, radius: Double) -> PickShape? {
        guard radius.isFinite, radius > 0, points.allSatisfy(\.isFinite) else { return nil }
        do throws(MeshError) {
            let samples: CurveSamples = try CurveSamples(positions: points, closed: closed)
            return .tube(samples, radius: radius)
        } catch {
            return nil
        }
    }
}
