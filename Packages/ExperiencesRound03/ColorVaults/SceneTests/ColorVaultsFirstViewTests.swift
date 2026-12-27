// ColorVaultsFirstViewTests — feature R03-G16-07 T-R03G1607-025 (agent D) (US5; FR-R03G1607-009, FR-R03G1607-012;
// SC-R03G1607-008). Host tests of what a player sees and reaches when a level opens, through `ColorVaultsInteraction`:
//   - 200 first views (100 levels, 390 × 844 and 844 × 390 points) keep every room's floor centre, every gate's
//     pointer and every beacon's centre at least 22 points inside the view. The world points are the written layout
//     rules (`beacon`, `pointer` below), projected by the shared `ScreenProjection`. The planning model gives 43.8
//     points at cv-072 pointer 2 and 110.9 points at cv-054 pointer 3 as the smallest margins;
//   - the square view is the authored camera, and "Reset view" returns the first view;
//   - the elements of the fixture levels are ordered and, grown, large enough, so no turn needs a drag.
// The camera of a level is the game's own; nothing here moves it to pass. No clock, no random source.
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import ColorVaultsScene

@Suite("ColorVaultsFirstView")
struct ColorVaultsFirstViewTests {
    typealias Level = ColorVaultsLevel

    static let phone: Vec2 = Vec2(390, 844)
    static let wide: Vec2 = Vec2(844, 390)
    /// The least distance from an edge of the view, points.
    static let margin: Double = 22
    /// The least side of a touch target, points.
    static let target: Double = 44
    static let fixtureLevels: [String] = ["cv-001", "cv-021", "cv-041", "cv-061", "cv-081"]

    /// Something the catalog or a view lacks.
    struct Missing: Error {
        let what: String
    }

    // MARK: Helpers

    static func level(_ id: String) throws -> Level {
        for entry in try ColorVaultsCurriculum.load().entries where entry.level.id == id { return entry.level }
        throw Missing(what: id)
    }

    static func start(_ level: Level) throws -> VaultSceneSnapshot {
        try ColorVaultsSceneCompiler.compile(level, setting: level.startSetting, tier: 0)
    }

    static func interaction(_ level: Level, _ snapshot: VaultSceneSnapshot,
                            _ viewport: Vec2) -> ColorVaultsInteraction {
        ColorVaultsInteraction(level: level, snapshot: snapshot, aspect: viewport.x / viewport.y)
    }

    /// The pointer of gate `k` showing `hue`: 1.08 r out at hue · 30° clockwise from north, 0.07 r above its tile
    /// (0.18 r high on the filter arc, 0.06 r beside it).
    static func pointer(_ level: Level, _ room: VaultRoom, hue: Int) -> Vec3 {
        let k: Int = room.chamber
        let onArc: Bool = (hue - level.filterStarts[k] + 12) % 12 < level.filterWidths[k]
        let angle: Double = 2 * Double.pi * Double(hue) / 12
        let r: Double = room.radius
        return Vec3(room.x + 1.08 * r * sin(angle), room.bottom + ((onArc ? 0.18 : 0.06) + 0.07) * r,
                    room.z - 1.08 * r * cos(angle))
    }

    /// The named world points of the first view of `level`.
    static func points(_ level: Level, _ snapshot: VaultSceneSnapshot) -> [(name: String, world: Vec3)] {
        var out: [(name: String, world: Vec3)] = []
        for room in ColorVaultsSceneCompiler.layout(level) {
            let c: Int = room.chamber
            out.append((name: "floor \(c)", world: Vec3(room.x, room.top, room.z)))
            if c > 0 {
                out.append((name: "pointer \(c)", world: pointer(level, room, hue: snapshot.chambers[c].hue)))
            }
            if level.targets[c] >= 0 {
                out.append((name: "beacon \(c)", world: Vec3(room.x, room.top + 0.40 * room.radius, room.z)))
            }
        }
        return out
    }

    /// Whether two cameras share target, distance, yaw, pitch and field of view bit for bit.
    static func sameView(_ a: OrbitCamera, _ b: OrbitCamera) -> Bool {
        a.target == b.target && a.distance == b.distance && a.yaw == b.yaw && a.pitch == b.pitch && a.fovY == b.fovY
    }

    /// A screen point that picks nothing, on a 17 × 17 lattice 30 points inside the view.
    static func emptyPoint(_ level: Level, _ snapshot: VaultSceneSnapshot, _ camera: OrbitCamera,
                           _ viewport: Vec2) throws -> Vec2 {
        let pickables: [Pickable] = ColorVaultsPicking.pickables(snapshot, level: level)
        for i in 0..<289 {
            let u: Double = Double(i % 17) / 16
            let v: Double = Double(i / 17) / 16
            let p: Vec2 = Vec2(30 + (viewport.x - 60) * u, 30 + (viewport.y - 60) * v)
            let pick: VaultPick = ColorVaultsPicking.pick(at: p, viewport: viewport, camera: camera,
                                                          pickables: pickables, level: level, snapshot: snapshot,
                                                          touchRadius: 22)
            if pick == .none { return p }
        }
        throw Missing(what: "an empty point of \(level.id)")
    }

    /// A level at its start with its controller, fed with synthetic pointer events 0.02 s apart.
    struct Hand {
        let level: Level
        let snapshot: VaultSceneSnapshot
        let viewport: Vec2
        let play: ColorVaultsPlay
        var controller: ColorVaultsInteraction
        var clock: Double = 0
        var actions: Int = 0

        init(_ level: Level, _ viewport: Vec2) throws {
            self.level = level
            self.viewport = viewport
            snapshot = try ColorVaultsFirstViewTests.start(level)
            play = ColorVaultsPlay(level: level)
            controller = ColorVaultsFirstViewTests.interaction(level, snapshot, viewport)
        }

        mutating func touch(_ phase: PointerPhase, _ p: Vec2, id: Int = 1) {
            clock += 0.02
            let event: PointerEvent = PointerEvent(id: id, phase: phase, location: p, timestamp: clock)
            actions += controller.handle(event, viewport: viewport, snapshot: snapshot, play: play, tick: 0)
                .actions.count
        }

        /// One finger from `from` by `delta` in ten moves.
        mutating func drag(_ from: Vec2, _ delta: Vec2) {
            touch(.began, from)
            for i in 1...10 { touch(.moved, from + delta * (Double(i) / 10)) }
            touch(.ended, from + delta)
        }

        /// Two fingers `from` points apart, spread to `to` points.
        mutating func pinch(_ at: Vec2, from: Double, to: Double) {
            touch(.began, at)
            touch(.began, at + Vec2(0, from), id: 2)
            for i in 1...10 { touch(.moved, at + Vec2(0, from + (to - from) * Double(i) / 10), id: 2) }
            touch(.ended, at + Vec2(0, to), id: 2)
            touch(.ended, at)
        }
    }

    // MARK: Tests

    @Test func twoHundredFirstViewsKeepTheMargin() throws {
        let entries: [VaultCurriculumEntry] = try ColorVaultsCurriculum.load().entries
        let viewports: [(name: String, size: Vec2)] = [(name: "390x844", size: Self.phone),
                                                       (name: "844x390", size: Self.wide)]
        var passed: Int = 0
        var views: Int = 0
        var missed: [String] = []
        var worst: [(margin: Double, place: String)] = [(margin: Double.infinity, place: ""),
                                                        (margin: Double.infinity, place: "")]
        for entry in entries {
            let level: Level = entry.level
            let snapshot: VaultSceneSnapshot = try Self.start(level)
            let points: [(name: String, world: Vec3)] = Self.points(level, snapshot)
            for (slot, viewport) in viewports.enumerated() {
                let size: Vec2 = viewport.size
                let camera: OrbitCamera = Self.interaction(level, snapshot, size).camera
                let matrix: Mat4 = camera.viewProjection(aspect: size.x / size.y)
                var least: Double = Double.infinity
                for point in points {
                    var inside: Double = -Double.infinity
                    if let p = ScreenProjection.project(point.world, viewProjection: matrix, viewport: size)?.point {
                        inside = min(min(p.x, size.x - p.x), min(p.y, size.y - p.y))
                    }
                    least = min(least, inside)
                    if inside < worst[slot].margin {
                        worst[slot] = (margin: inside, place: "\(level.id) \(point.name)")
                    }
                }
                views += 1
                if least >= Self.margin {
                    passed += 1
                } else {
                    missed.append("\(level.id) \(viewport.name): \(least)")
                }
            }
        }
        print("PROBE first-view \(passed)/\(views)")
        for (slot, viewport) in viewports.enumerated() {
            let text: String = String(format: "%.1f", worst[slot].margin)
            print("PROBE first-view-margin \(viewport.name) \(text) \(worst[slot].place)")
        }
        #expect(views == 200)
        #expect(passed == views, "\(missed.count) views miss the margin: \(missed.prefix(5))")
    }

    @Test func squareViewIsTheAuthoredCamera() throws {
        for id in Self.fixtureLevels {
            let level: Level = try Self.level(id)
            let snapshot: VaultSceneSnapshot = try Self.start(level)
            let camera: OrbitCamera = Self.interaction(level, snapshot, Vec2(500, 500)).camera
            #expect(Self.sameView(camera, ColorVaultsSceneCompiler.camera(snapshot)), "\(id): \(camera)")
            #expect(camera.yaw == 0.6 && camera.pitch == 0.35, "\(id): the authored angles")
            let distance: Double = 2.2 * snapshot.boundsRadius
            #expect(abs(camera.distance - distance) < 1e-9 && camera.target == snapshot.boundsCentre, "\(id): place")
        }
    }

    @Test func resetViewReturns() throws {
        for viewport in [Self.phone, Self.wide] {
            for id in ["cv-001", "cv-081"] {
                var hand: Hand = try Hand(try Self.level(id), viewport)
                let first: OrbitCamera = hand.controller.camera
                let from: Vec2 = try Self.emptyPoint(hand.level, hand.snapshot, first, viewport)
                let inward: Double = from.x < viewport.x / 2 ? 1 : -1
                hand.drag(from, Vec2(90 * inward, 20))
                let turned: OrbitCamera = hand.controller.camera
                #expect(turned.yaw != first.yaw, "\(id): the drag orbits")
                hand.pinch(viewport * 0.5 - Vec2(0, 100), from: 60, to: 180)
                #expect(hand.controller.camera.distance < turned.distance, "\(id): the spread comes closer")
                #expect(hand.controller.orbit.isMoved, "\(id): the view reads moved")
                let output: VaultInteractionOutput = hand.controller.command(.resetView, play: hand.play, tick: 0)
                #expect(output.cameraChanged && output.actions.isEmpty, "\(id): only the camera changes")
                #expect(hand.controller.camera == first && !hand.controller.orbit.isMoved, "\(id): the first view")
                #expect(hand.actions == 0, "\(id): no camera gesture turns a gate")
            }
        }
    }

    @Test func fixtureElementsAreLargeAndOrdered() throws {
        var deepGates: Int = 0
        var grownGates: Int = 0
        for id in Self.fixtureLevels {
            let level: Level = try Self.level(id)
            let n: Int = level.chamberCount
            var ids: [Int] = []
            for k in 1..<n { ids.append(200 + k) }
            for c in 0..<n { ids.append(100 + c) }
            for viewport in [Self.phone, Self.wide] {
                var hand: Hand = try Hand(level, viewport)
                let camera: OrbitCamera = hand.controller.camera
                let controls: SceneControls = try SceneControls(ColorVaultsInputMap.controls(level: level,
                                                                                             play: hand.play))
                let elements: [SceneElement] = controls.elements(
                    pickables: ColorVaultsPicking.elementPickables(hand.snapshot, level: level),
                    viewProjection: camera.viewProjection(aspect: viewport.x / viewport.y), viewport: viewport)
                var order: [Int] = []
                for element in elements {
                    order.append(element.id)
                    let name: String = "\(id) \(viewport.x) × \(viewport.y) element \(element.id)"
                    #expect(!element.isHidden, "\(name): visible at the first view")
                    #expect(element.actions == ["Undo", "Redo", "Restart", "Check"], "\(name): history actions")
                    let frame: SceneFrame = element.grown(minimum: Self.target, viewport: viewport).frame
                    #expect(frame.width >= Self.target && frame.height >= Self.target,
                            "\(name): \(frame.width) × \(frame.height)")
                    guard element.id > 200 else { continue }
                    let gate: Int = element.id - 200
                    #expect(element.kind == .adjustable, "\(name): adjustable")
                    if hand.snapshot.chambers[gate].depth == 3 {
                        deepGates += 1
                        if element.frame.height < Self.target { grownGates += 1 }
                    }
                }
                #expect(order == ids, "\(id): gates, outer vault, rooms: \(order)")

                // Every turnable gate turns without a drag.
                for gate in level.turnableGates {
                    var fresh: Hand = try Hand(level, viewport)
                    let output: VaultInteractionOutput = fresh.controller.accessibility(
                        .increment, control: 200 + gate, play: fresh.play, tick: 0)
                    #expect(output.actions == [.turn(gate: "g\(gate)", direction: 1, tick: 0)], "\(id) gate \(gate)")
                }

                // "Reset view" belongs to the view: it is offered while the orbit reads moved.
                #expect(!hand.controller.orbit.isMoved, "\(id): the first view is not moved")
                let from: Vec2 = try Self.emptyPoint(level, hand.snapshot, camera, viewport)
                hand.drag(from, Vec2(from.x < viewport.x / 2 ? 60 : -60, 0))
                #expect(hand.controller.orbit.isMoved, "\(id): a drag moves it")
            }
        }
        #expect(deepGates > 0 && grownGates > 0, "\(deepGates) gates at depth 3, \(grownGates) grown to size")
    }
}
