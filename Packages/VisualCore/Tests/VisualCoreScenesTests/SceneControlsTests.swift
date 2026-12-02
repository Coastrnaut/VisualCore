// SceneControlsTests — feature R03-F08 T-R03F08-005 (FR-R03F08-004 to FR-R03F08-006, FR-R03F08-008,
// FR-R03F08-011; SC-R03F08-002, SC-R03F08-003, SC-R03F08-005; clarifications 2 and 5). A scene of 6 described
// pickables (sphere, box, capsule, polytope, mesh and an instance list): every pick yields its action, coverage names
// undescribed pickables and orphan descriptions, the element model keeps the declared order and its frames match an
// independent projection of hand-written bounding boxes within 0.5 pt, objects behind the camera or off screen are
// hidden, a 12-step dial reaches every value with undo and redo, and every refusal carries its `r3-f08.*` code.
// Fixed inputs only, no randomness, no wall-clock asserts; plain loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct SceneControlsTests {
    // MARK: - Fixture

    private static let viewport: Vec2 = Vec2(300, 200)

    /// Eye (0, 0, 10) looking at the origin, 60° field of view, aspect 1.5.
    private func viewProjection() -> Mat4 {
        OrbitCamera(target: Vec3(0, 0, 0), distance: 10).viewProjection(aspect: 1.5)
    }

    /// The unit cube moved by `offset`.
    private func cube(at offset: Vec3) -> Mesh {
        var mesh: Mesh = Mesh.cube()
        for index in 0..<mesh.positions.count { mesh.positions[index] = mesh.positions[index] + offset }
        return mesh
    }

    private func pickables(sphereCenter: Vec3 = Vec3(-2, 1, 0)) throws -> [Pickable] {
        let polytope: ExactPolytope = try ExactPolytope(boxMin: (0, -2, -1), boxMax: (1, -1, 0))
        let half: Mat4 = Mat4.scale(Vec3(0.5, 0.5, 0.5))
        let models: [Mat4] = [Mat4.translation(Vec3(-0.5, 2, 0)) * half, Mat4.translation(Vec3(0.5, 2, 0)) * half]
        return [
            Pickable(id: 0, shape: .sphere(center: sphereCenter, radius: 0.5)),
            Pickable(id: 1, shape: .box(min: Vec3(0.5, 0.5, -0.5), max: Vec3(1.5, 1.5, 0.5))),
            Pickable(id: 2, shape: .capsule(a: Vec3(-2, -1, 0), b: Vec3(-1, -1, 0), radius: 0.3)),
            Pickable(id: 3, shape: .polytope(polytope)),
            Pickable(id: 4, shape: .mesh(cube(at: Vec3(2, -1, 0)))),
            Pickable(id: 5, shape: .instances(Mesh.cube(), models: models)),
        ]
    }

    /// The bounding boxes written by hand, in id order.
    private let expectedBoxes: [(min: Vec3, max: Vec3)] = [
        (Vec3(-2.5, 0.5, -0.5), Vec3(-1.5, 1.5, 0.5)),
        (Vec3(0.5, 0.5, -0.5), Vec3(1.5, 1.5, 0.5)),
        (Vec3(-2.3, -1.3, -0.3), Vec3(-0.7, -0.7, 0.3)),
        (Vec3(0, -2, -1), Vec3(1, -1, 0)),
        (Vec3(1.5, -1.5, -0.5), Vec3(2.5, -0.5, 0.5)),
        (Vec3(-0.75, 1.75, -0.25), Vec3(0.75, 2.25, 0.25)),
    ]

    private func controls() throws -> SceneControls {
        try SceneControls([
            ObjectControl(id: 0, label: "Moon", value: "full", kind: .button, actions: ["Inspect"]),
            ObjectControl(id: 1, label: "Crate", value: "3 of 5", kind: .adjustable, hint: "Swipe up or down"),
            ObjectControl(id: 2, label: "Lever", value: "on", kind: .toggle(isOn: true)),
            ObjectControl(id: 3, label: "Crystal", value: "cut twice", kind: .button, actions: ["Cut", "Undo cut"]),
            ObjectControl(id: 4, label: "Lamp", value: "off", kind: .toggle(isOn: false)),
            ObjectControl(id: 5, label: "Lattice", value: "2 cells", kind: .button),
        ])
    }

    private func pick(_ id: Int) -> PickResult {
        PickResult(id: id, instance: nil, distance: 1, point: Vec3(0, 0, 0), normal: Vec3(0, 0, 1), kind: .geometric)
    }

    private func refusal(_ body: () throws -> Void) -> SceneControlError? {
        do {
            try body()
            return nil
        } catch let error as SceneControlError {
            return error
        } catch {
            return nil
        }
    }

    /// Independent projection: clip = M · (p, 1) written out column by column, then the screen convention of
    /// `ScreenProjection` (origin top left, y down); corners with w ≤ 1e-9 are skipped, the rectangle is clipped to
    /// the viewport.
    private func expectedFrame(_ low: Vec3, _ high: Vec3, _ m: Mat4) -> SceneFrame {
        var minX: Double = .infinity, minY: Double = .infinity
        var maxX: Double = -.infinity, maxY: Double = -.infinity
        let xs: [Double] = [low.x, high.x], ys: [Double] = [low.y, high.y], zs: [Double] = [low.z, high.z]
        for x in xs {
            for y in ys {
                for z in zs {
                    let cx: Double = m.c0.x * x + m.c1.x * y + m.c2.x * z + m.c3.x
                    let cy: Double = m.c0.y * x + m.c1.y * y + m.c2.y * z + m.c3.y
                    let cw: Double = m.c0.w * x + m.c1.w * y + m.c2.w * z + m.c3.w
                    if cw <= 1e-9 { continue }
                    let sx: Double = (cx / cw + 1) * 0.5 * Self.viewport.x
                    let sy: Double = (1 - cy / cw) * 0.5 * Self.viewport.y
                    minX = min(minX, sx)
                    maxX = max(maxX, sx)
                    minY = min(minY, sy)
                    maxY = max(maxY, sy)
                }
            }
        }
        let left: Double = max(0, minX), right: Double = min(Self.viewport.x, maxX)
        let top: Double = max(0, minY), bottom: Double = min(Self.viewport.y, maxY)
        return SceneFrame(x: left, y: top, width: right - left, height: bottom - top)
    }

    // MARK: - Actions and coverage

    @Test func everyPickYieldsItsAction() throws {
        let scene: SceneControls = try controls()
        for id in 0..<6 {
            let resolved: (id: Int, action: ControlAction)? = scene.action(for: pick(id))
            #expect(resolved?.id == id)
            #expect(resolved?.action == .activate)
        }
        #expect(scene.action(for: nil) == nil)
        #expect(scene.action(for: pick(42)) == nil)
    }

    @Test func coverageReportsUndescribedAndOrphans() throws {
        var scenePickables: [Pickable] = try pickables()
        scenePickables.append(Pickable(id: 9, shape: .sphere(center: Vec3(0, 0, 0), radius: 1)))
        var described: [ObjectControl] = try controls().controls
        described.append(try ObjectControl(id: 7, label: "Ghost"))
        let scene: SceneControls = try SceneControls(described)
        #expect(scene.coverage(pickables: scenePickables) == ControlCoverage(undescribed: [9], orphans: [7]))
        #expect(try controls().coverage(pickables: try pickables()) == ControlCoverage(undescribed: [], orphans: []))
    }

    // MARK: - Elements

    @Test func elementsKeepDeclaredOrderAndFields() throws {
        let scene: SceneControls = try controls()
        let elements: [SceneElement] = scene.elements(pickables: try pickables(), viewProjection: viewProjection(),
                                                      viewport: Self.viewport)
        #expect(elements.count == 6)
        for index in 0..<min(elements.count, 6) {
            let control: ObjectControl = scene.controls[index]
            let element: SceneElement = elements[index]
            #expect(element.id == control.id)
            #expect(element.label == control.label)
            #expect(element.value == control.value)
            #expect(element.kind == control.kind)
            #expect(element.actions == control.actions)
            #expect(element.hint == control.hint)
            #expect(!element.isHidden)
        }
    }

    @Test func framesMatchAnIndependentProjection() throws {
        let m: Mat4 = viewProjection()
        let elements: [SceneElement] = try controls().elements(pickables: try pickables(), viewProjection: m,
                                                               viewport: Self.viewport)
        #expect(elements.count == 6)
        for index in 0..<min(elements.count, expectedBoxes.count) {
            let expected: SceneFrame = expectedFrame(expectedBoxes[index].min, expectedBoxes[index].max, m)
            let frame: SceneFrame = elements[index].frame
            #expect(abs(frame.x - expected.x) <= 0.5, "x of \(index)")
            #expect(abs(frame.y - expected.y) <= 0.5, "y of \(index)")
            #expect(abs(frame.width - expected.width) <= 0.5, "width of \(index)")
            #expect(abs(frame.height - expected.height) <= 0.5, "height of \(index)")
            #expect(expected.width > 1 && expected.height > 1)
        }
    }

    @Test func objectBehindTheCameraIsHidden() throws {
        let elements: [SceneElement] = try controls().elements(pickables: try pickables(sphereCenter: Vec3(0, 0, 30)),
                                                               viewProjection: viewProjection(),
                                                               viewport: Self.viewport)
        #expect(elements.count == 6)
        #expect(elements.first?.isHidden == true)
        #expect(elements.first?.frame == SceneFrame(x: 0, y: 0, width: 0, height: 0))
        #expect(elements.last?.isHidden == false)
    }

    @Test func objectEntirelyOffScreenIsHidden() throws {
        let elements: [SceneElement] = try controls().elements(pickables: try pickables(sphereCenter: Vec3(100, 0, 0)),
                                                               viewProjection: viewProjection(),
                                                               viewport: Self.viewport)
        #expect(elements.first?.isHidden == true)
        var withoutSphere: [Pickable] = try pickables()
        withoutSphere.removeFirst()
        let missing: [SceneElement] = try controls().elements(pickables: withoutSphere,
                                                              viewProjection: viewProjection(),
                                                              viewport: Self.viewport)
        #expect(missing.first?.isHidden == true)
        #expect(missing.count == 6)
    }

    // MARK: - Dial

    private func phaseDial() throws -> DialControl {
        try DialControl(step: try AssistiveStep(name: "phase", start: 0, step: 1, range: 0...11))
    }

    @Test func twelveStepDialReachesEveryValue() throws {
        var dial: DialControl = try phaseDial()
        var reached: [Double] = [dial.value]
        for _ in 0..<11 {
            do { let stepped: Bool = dial.increment(); #expect(stepped) }
            reached.append(dial.value)
        }
        do { let stepped: Bool = dial.increment(); #expect(!stepped) }
        #expect(dial.value == 11)
        var expected: [Double] = []
        for value in 0...11 { expected.append(Double(value)) }
        #expect(reached == expected)
        do { let stepped: Bool = dial.decrement(); #expect(stepped) }
        #expect(dial.value == 10)
    }

    @Test func everyChangeCanBeUndoneAndRedone() throws {
        var dial: DialControl = try phaseDial()
        for _ in 0..<11 { _ = dial.increment() }
        _ = dial.decrement()
        #expect(dial.value == 10)
        do { let stepped: Bool = dial.undo(); #expect(stepped) }
        #expect(dial.value == 11)
        for expected in stride(from: 10, through: 0, by: -1) {
            do { let stepped: Bool = dial.undo(); #expect(stepped) }
            #expect(dial.value == Double(expected))
        }
        do { let stepped: Bool = dial.undo(); #expect(!stepped) }
        for expected in 1...11 {
            do { let stepped: Bool = dial.redo(); #expect(stepped) }
            #expect(dial.value == Double(expected))
        }
        do { let stepped: Bool = dial.redo(); #expect(stepped) }
        #expect(dial.value == 10)
        do { let stepped: Bool = dial.redo(); #expect(!stepped) }
    }

    @Test func setIndexLandsExactlyAndRefusesOutsideTheRange() throws {
        var dial: DialControl = try phaseDial()
        try dial.set(index: 11)
        #expect(dial.value == 11)
        #expect(dial.step.index == 11)
        let outside: SceneControlError? = refusal { try dial.set(index: 12) }
        #expect(outside == .dial("index"))
        #expect(outside?.reasonCode == "r3-f08.dial")
        #expect(dial.value == 11)
        do { let stepped: Bool = dial.undo(); #expect(stepped) }
        #expect(dial.value == 0)
        do { let stepped: Bool = dial.redo(); #expect(stepped) }
        #expect(dial.value == 11)
        let badDepth: SceneControlError? = refusal { _ = try DialControl(step: dial.step, historyDepth: 0) }
        #expect(badDepth == .dial("historyDepth"))
    }

    // MARK: - Refusals

    @Test func refusalsCarryTheirReasonCodes() throws {
        let duplicate: SceneControlError? = refusal {
            _ = try SceneControls([try ObjectControl(id: 3, label: "A"), try ObjectControl(id: 3, label: "B")])
        }
        #expect(duplicate == .duplicate(3))
        #expect(duplicate?.reasonCode == "r3-f08.duplicate")
        let emptyLabel: SceneControlError? = refusal { _ = try ObjectControl(id: 1, label: "") }
        #expect(emptyLabel == .control("label"))
        #expect(emptyLabel?.reasonCode == "r3-f08.control")
        let negativeId: SceneControlError? = refusal { _ = try ObjectControl(id: -1, label: "Moon") }
        #expect(negativeId == .control("id"))
        let emptyAction: SceneControlError? = refusal { _ = try ObjectControl(id: 1, label: "Moon", actions: [""]) }
        #expect(emptyAction == .control("action"))
        var many: [ObjectControl] = []
        for id in 0...SceneControls.maxControls { many.append(try ObjectControl(id: id, label: "Object \(id)")) }
        let tooMany: SceneControlError? = refusal { _ = try SceneControls(many) }
        #expect(tooMany == .control("count"))
        many.removeLast()
        #expect(try SceneControls(many).controls.count == 1_024)
    }
}
