// SteppedControlsTests — feature R03-G02-06 T-R03G0206-003 (agent A) (FR-R03G0206-012; SC-R03G0206-006; research
// D1, D3). The shared stepped-control kit: `SteppedDrag.steps` rounds half away from zero and clamps; `ScreenAxis`
// gives a standing axis an upward screen direction, falls back to (1, 0) when foreshortened or behind the camera, and
// reproduces Harmonic Helix's drag-direction algorithm bit for bit on 16 fixed points (the reference is a copy of
// the algorithm, since VisualCore tests cannot import the game); `RingTwist` has sense +1 facing the camera and −1
// from behind, a quarter anticlockwise arc at 100 pt travels ≈ +157, an edge-on or tiny ring has no twist and a
// finger near the centre travels 0; the key table matches exactly; the announcement texts are fixed. Fixed inputs
// only, no randomness, no wall-clock asserts; plain loops and explicit types (CI type-check rule).
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct SteppedControlsTests {
    // MARK: - Fixtures

    private static let viewport: Vec2 = Vec2(400, 400)

    /// A camera on +z (yaw 0, pitch 0) five units from the origin, field of view π/3.
    private static let front: OrbitCamera = OrbitCamera(target: Vec3.zero, distance: 5, yaw: 0, pitch: 0)

    /// The same camera orbited by π around +y: on −z, looking at the origin from behind.
    private static let back: OrbitCamera = OrbitCamera(target: Vec3.zero, distance: 5, yaw: Double.pi, pitch: 0)

    private func viewProjection(_ camera: OrbitCamera) -> Mat4 {
        camera.viewProjection(aspect: Self.viewport.x / Self.viewport.y)
    }

    private func twist(_ camera: OrbitCamera, centre: Vec3 = Vec3.zero, axis: Vec3 = Vec3(0, 0, 1),
                       radius: Double = 1) -> RingTwist? {
        RingTwist(centre: centre, axis: axis, radius: radius, viewport: Self.viewport,
                  viewProjection: viewProjection(camera), eye: camera.eye, minimumExtent: 22)
    }

    /// The summed travel of a quarter arc of radius 100 pt around `twist.centre`, anticlockwise on a y-down screen
    /// (from the right of the centre up to above it), in 90 moves of 1°.
    private func quarterArcTravel(_ twist: RingTwist) -> Double {
        let degree: Double = Double.pi / 180
        var previous: Vec2 = twist.centre + Vec2(100, 0)
        var total: Double = 0
        for k in 1...90 {
            let angle: Double = Double(k) * degree
            let point: Vec2 = twist.centre + Vec2(100 * cos(angle), -100 * sin(angle))
            total += twist.travel(at: point, delta: point - previous)
            previous = point
        }
        return total
    }

    /// Harmonic Helix's drag direction (R03-G01-06 research D3), copied as the reference: the unit image of world +z
    /// at `point`, or (1, 0) when shorter than 0.25 × the image of world +x, behind the camera or non-finite.
    private func helixReference(at point: Vec3, viewport: Vec2, camera: OrbitCamera) -> Vec2 {
        let fallback: Vec2 = Vec2(1, 0)
        guard point.isFinite, viewport.isFinite, viewport.x > 0, viewport.y > 0 else { return fallback }
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        guard let base = ScreenProjection.project(point, viewProjection: viewProjection, viewport: viewport),
              let up = ScreenProjection.project(point + Vec3(0, 0, 1), viewProjection: viewProjection,
                                                viewport: viewport),
              let across = ScreenProjection.project(point + Vec3(1, 0, 0), viewProjection: viewProjection,
                                                    viewport: viewport) else { return fallback }
        let axis: Vec2 = up.point - base.point
        let unit: Vec2 = across.point - base.point
        let axisLength: Double = axis.length
        guard axis.isFinite, unit.isFinite, axisLength > 0, axisLength >= 0.25 * unit.length else { return fallback }
        return axis / axisLength
    }

    private enum TestCommand: String, Sendable, Equatable {
        case next, previous, up, down, clear, undo, redo
    }

    private typealias Binding = SceneKeyBinding<TestCommand>

    private static let table: [SceneKeyBinding<TestCommand>] = [
        SceneKeyBinding(input: "\t", modifiers: [], command: .next),
        SceneKeyBinding(input: "\t", modifiers: [.shift], command: .previous),
        SceneKeyBinding(input: SceneKeyInput.rightArrow, modifiers: [], command: .up),
        SceneKeyBinding(input: SceneKeyInput.leftArrow, modifiers: [], command: .down),
        SceneKeyBinding(input: SceneKeyInput.escape, modifiers: [], command: .clear),
        SceneKeyBinding(input: "z", modifiers: [.command], command: .undo),
        SceneKeyBinding(input: "z", modifiers: [.shift, .command], command: .redo),
    ]

    // MARK: - SteppedDrag

    @Test func stepsRoundHalfAwayFromZero() {
        #expect(SteppedDrag.steps(travel: 35.9, stepTravel: 24, limit: 15) == 1)
        #expect(SteppedDrag.steps(travel: 36, stepTravel: 24, limit: 15) == 2)
        #expect(SteppedDrag.steps(travel: -36, stepTravel: 24, limit: 15) == -2)
        #expect(SteppedDrag.steps(travel: -35.9, stepTravel: 24, limit: 15) == -1)
        #expect(SteppedDrag.steps(travel: 11.9, stepTravel: 24, limit: 15) == 0)
        #expect(SteppedDrag.steps(travel: 12, stepTravel: 24, limit: 15) == 1)
        #expect(SteppedDrag.steps(travel: 0, stepTravel: 24, limit: 15) == 0)
    }

    @Test func stepsClampToTheLimit() {
        #expect(SteppedDrag.steps(travel: 5_000, stepTravel: 24, limit: 15) == 15)
        #expect(SteppedDrag.steps(travel: -5_000, stepTravel: 24, limit: 15) == -15)
        #expect(SteppedDrag.steps(travel: 1e300, stepTravel: 1e-300, limit: 3) == 0)
    }

    @Test func stepsRefuseInvalidInput() {
        #expect(SteppedDrag.steps(travel: Double.nan, stepTravel: 24, limit: 15) == 0)
        #expect(SteppedDrag.steps(travel: Double.infinity, stepTravel: 24, limit: 15) == 0)
        #expect(SteppedDrag.steps(travel: 100, stepTravel: 24, limit: 0) == 0)
        #expect(SteppedDrag.steps(travel: 100, stepTravel: 24, limit: -3) == 0)
        #expect(SteppedDrag.steps(travel: 100, stepTravel: 0, limit: 15) == 0)
        #expect(SteppedDrag.steps(travel: 100, stepTravel: -24, limit: 15) == 0)
        #expect(SteppedDrag.steps(travel: 100, stepTravel: Double.nan, limit: 15) == 0)
    }

    // MARK: - ScreenAxis

    @Test func standingAxisPointsUpOnScreen() {
        let camera: OrbitCamera = OrbitCamera(target: Vec3.zero, distance: 5, yaw: 0.6, pitch: 0.35)
        let direction: Vec2 = ScreenAxis.direction(of: Vec3(0, 1, 0), at: Vec3.zero, viewport: Self.viewport,
                                                   viewProjection: viewProjection(camera), reference: Vec3(1, 0, 0))
        #expect(direction.y < -0.9)
        #expect(abs(direction.length - 1) < 1e-12)
        #expect(ScreenAxis.foreshortening == 0.25)
    }

    @Test func foreshortenedAxisFallsBackToScreenX() {
        // +z points at the front camera: its image at (0, 0.1, 0) is a short upward step (≈ 1.7 pt), under 0.25 of
        // the image of +x (≈ 69 pt).
        let point: Vec3 = Vec3(0, 0.1, 0)
        let short: Vec2 = ScreenAxis.direction(of: Vec3(0, 0, 1), at: point, viewport: Self.viewport,
                                               viewProjection: viewProjection(Self.front), reference: Vec3(1, 0, 0))
        #expect(short == Vec2(1, 0))
        // With no foreshortening limit the same short image is returned, normalized: up the screen (y down).
        let unlimited: Vec2 = ScreenAxis.direction(of: Vec3(0, 0, 1), at: point, viewport: Self.viewport,
                                                   viewProjection: viewProjection(Self.front),
                                                   reference: Vec3(1, 0, 0), foreshortening: 0)
        #expect(unlimited.y < -0.99)
        // At the image centre the +z step has zero length.
        let centre: Vec2 = ScreenAxis.direction(of: Vec3(0, 0, 1), at: Vec3.zero, viewport: Self.viewport,
                                                viewProjection: viewProjection(Self.front),
                                                reference: Vec3(1, 0, 0), foreshortening: 0)
        #expect(centre == Vec2(1, 0))
    }

    @Test func pointBehindTheCameraOrInvalidInputFallsBack() {
        let vp: Mat4 = viewProjection(Self.front)
        let behind: Vec2 = ScreenAxis.direction(of: Vec3(0, 1, 0), at: Vec3(0, 0, 10), viewport: Self.viewport,
                                                viewProjection: vp, reference: Vec3(1, 0, 0))
        #expect(behind == Vec2(1, 0))
        let nonFinite: Vec2 = ScreenAxis.direction(of: Vec3(0, 1, 0), at: Vec3(Double.nan, 0, 0),
                                                   viewport: Self.viewport, viewProjection: vp,
                                                   reference: Vec3(1, 0, 0))
        #expect(nonFinite == Vec2(1, 0))
        let badViewport: Vec2 = ScreenAxis.direction(of: Vec3(0, 1, 0), at: Vec3.zero, viewport: Vec2(0, 400),
                                                     viewProjection: vp, reference: Vec3(1, 0, 0))
        #expect(badViewport == Vec2(1, 0))
        let badVector: Vec2 = ScreenAxis.direction(of: Vec3(Double.infinity, 0, 0), at: Vec3.zero,
                                                   viewport: Self.viewport, viewProjection: vp,
                                                   reference: Vec3(1, 0, 0))
        #expect(badVector == Vec2(1, 0))
    }

    @Test func helixDragDirectionIsReproducedBitForBit() {
        let camera: OrbitCamera = OrbitCamera(target: Vec3(0.5, 1, -0.25), distance: 7.5, yaw: 0.6, pitch: 0.35,
                                              fovY: Double.pi / 3, near: 0.25, far: 20)
        let viewport: Vec2 = Vec2(390, 844)
        let vp: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        var compared: Int = 0
        for i in 0..<16 {
            let t: Double = Double(i)
            let point: Vec3 = Vec3(-1.5 + 0.2 * t, -1 + 0.15 * t, -2 + 0.3 * t)
            let expected: Vec2 = helixReference(at: point, viewport: viewport, camera: camera)
            let actual: Vec2 = ScreenAxis.direction(of: Vec3(0, 0, 1), at: point, viewport: viewport,
                                                    viewProjection: vp, reference: Vec3(1, 0, 0))
            #expect(actual.x.bitPattern == expected.x.bitPattern)
            #expect(actual.y.bitPattern == expected.y.bitPattern)
            compared += 1
        }
        #expect(compared == 16)
    }

    // MARK: - RingTwist

    @Test func ringFacingTheCameraHasPositiveSense() throws {
        let facing: RingTwist = try #require(twist(Self.front))
        #expect(facing.sense == 1)
        #expect(abs(facing.centre.x - 200) < 1e-9)
        #expect(abs(facing.centre.y - 200) < 1e-9)
        // A unit ring five units away with a field of view of π/3: 200 ÷ (5 tan 30°) ≈ 69.28 pt.
        let expected: Double = 200 / (5 * tan(Double.pi / 6))
        #expect(abs(facing.extent - expected) < 1e-6)
        #expect(facing.minimumExtent == 22)
        let behind: RingTwist = try #require(twist(Self.back))
        #expect(behind.sense == -1)
    }

    @Test func quarterAnticlockwiseArcTravelsPlusOneFiftySeven() throws {
        let facing: RingTwist = try #require(twist(Self.front))
        let travel: Double = quarterArcTravel(facing)
        #expect(abs(travel - 157) <= 0.5)
        let behind: RingTwist = try #require(twist(Self.back))
        let reversed: Double = quarterArcTravel(behind)
        #expect(abs(reversed + 157) <= 0.5)
    }

    @Test func singleMovesFollowTheTangent() throws {
        let facing: RingTwist = try #require(twist(Self.front))
        // Right of the centre, moving up the screen (y down): anticlockwise, positive.
        #expect(facing.travel(at: facing.centre + Vec2(100, 0), delta: Vec2(0, -5)) == 5)
        // Above the centre, moving left: anticlockwise, positive.
        #expect(facing.travel(at: facing.centre + Vec2(0, -100), delta: Vec2(-5, 0)) == 5)
        // A radial move travels 0.
        #expect(facing.travel(at: facing.centre + Vec2(100, 0), delta: Vec2(5, 0)) == 0)
        // Clockwise is negative.
        #expect(facing.travel(at: facing.centre + Vec2(100, 0), delta: Vec2(0, 5)) == -5)
    }

    @Test func fingerNearTheCentreTravelsZero() throws {
        let facing: RingTwist = try #require(twist(Self.front))
        #expect(facing.travel(at: facing.centre + Vec2(10, 0), delta: Vec2(0, -5)) == 0)
        #expect(facing.travel(at: facing.centre + Vec2(21.9, 0), delta: Vec2(0, -5)) == 0)
        #expect(facing.travel(at: facing.centre, delta: Vec2(0, -5)) == 0)
        #expect(facing.travel(at: facing.centre + Vec2(23, 0), delta: Vec2(0, -5)) == 5)
        #expect(facing.travel(at: facing.centre + Vec2(100, 0), delta: Vec2(Double.nan, 0)) == 0)
    }

    @Test func edgeOnSmallBehindOrInvalidRingsHaveNoTwist() {
        // Edge-on: the normal is perpendicular to the view direction, so the sense is 0.
        #expect(twist(Self.front, axis: Vec3(1, 0, 0)) == nil)
        // A ring of 0.1 units projects to ≈ 6.9 pt < 22.
        #expect(twist(Self.front, radius: 0.1) == nil)
        // The centre behind the camera.
        #expect(twist(Self.front, centre: Vec3(0, 0, 10)) == nil)
        // Invalid input.
        #expect(twist(Self.front, axis: Vec3.zero) == nil)
        #expect(twist(Self.front, radius: 0) == nil)
        #expect(twist(Self.front, radius: Double.nan) == nil)
        #expect(twist(Self.front, centre: Vec3(Double.infinity, 0, 0)) == nil)
        let badViewport: RingTwist? = RingTwist(centre: Vec3.zero, axis: Vec3(0, 0, 1), radius: 1,
                                                viewport: Vec2(-1, 400), viewProjection: viewProjection(Self.front),
                                                eye: Self.front.eye, minimumExtent: 22)
        #expect(badViewport == nil)
    }

    @Test func tiltedRingKeepsItsSense() throws {
        // A ring tilted 60° from the view axis still faces the front camera.
        let tilted: RingTwist = try #require(twist(Self.front, axis: Vec3(0, sin(Double.pi / 3), cos(Double.pi / 3))))
        #expect(tilted.sense == 1)
        #expect(tilted.extent >= 22)
        let flipped: RingTwist = try #require(twist(Self.front, axis: Vec3(0, -sin(Double.pi / 3),
                                                                           -cos(Double.pi / 3))))
        #expect(flipped.sense == -1)
    }

    // MARK: - Keys and texts

    @Test func keyModifierBits() {
        #expect(SceneKeyModifiers.shift.rawValue == 1)
        #expect(SceneKeyModifiers.command.rawValue == 2)
        let both: SceneKeyModifiers = [.shift, .command]
        #expect(both.rawValue == 3)
    }

    @Test func keyInputStrings() {
        #expect(SceneKeyInput.rightArrow == "UIKeyInputRightArrow")
        #expect(SceneKeyInput.leftArrow == "UIKeyInputLeftArrow")
        #expect(SceneKeyInput.upArrow == "UIKeyInputUpArrow")
        #expect(SceneKeyInput.downArrow == "UIKeyInputDownArrow")
        #expect(SceneKeyInput.escape == "UIKeyInputEscape")
    }

    @Test func keyBindingMatchesExactly() {
        let table: [SceneKeyBinding<TestCommand>] = Self.table
        #expect(Binding.command(in: table, input: "\t", modifiers: []) == .next)
        #expect(Binding.command(in: table, input: "\t", modifiers: [.shift]) == .previous)
        #expect(Binding.command(in: table, input: SceneKeyInput.rightArrow, modifiers: []) == .up)
        #expect(Binding.command(in: table, input: SceneKeyInput.leftArrow, modifiers: []) == .down)
        #expect(Binding.command(in: table, input: SceneKeyInput.escape, modifiers: []) == .clear)
        #expect(Binding.command(in: table, input: "z", modifiers: [.command]) == .undo)
        #expect(Binding.command(in: table, input: "z", modifiers: [.shift, .command]) == .redo)
        #expect(Binding.command(in: table, input: "z", modifiers: []) == nil)
        #expect(Binding.command(in: table, input: "z", modifiers: [.shift]) == nil)
        #expect(Binding.command(in: table, input: SceneKeyInput.rightArrow, modifiers: [.shift]) == nil)
        #expect(Binding.command(in: table, input: "Z", modifiers: [.command]) == nil)
        #expect(Binding.command(in: [], input: "\t", modifiers: []) == nil)
        let row: SceneKeyBinding<TestCommand> = SceneKeyBinding(input: "\t", modifiers: [], command: .next)
        #expect(row == table[0])
        #expect(row != table[1])
    }

    @Test func announcementTexts() {
        #expect(SceneAnnouncements.noMovesLeft == "No moves left \u{2014} undo or restart")
        #expect(SceneAnnouncements.nothingToUndo == "Nothing to undo")
        #expect(SceneAnnouncements.nothingToRedo == "Nothing to redo")
        #expect(SceneAnnouncements.notPossible == "That move is not possible")
        #expect(SceneAnnouncements.solved == "Solved \u{2014} undo or restart to keep playing")
        #expect(SceneAnnouncements.finished == "Solved \u{2014} this level is finished")
        #expect(SceneAnnouncements.outOfMoves == "Out of moves \u{2014} undo or restart to keep playing")
    }
}

@Suite("Shared scene gesture defaults and curve picks")
struct SceneGestureDefaultsTests {
    @Test func defaultsHoldTheFourDeclarationsAndTheirCameraKinds() {
        let ids: [String] = GestureDeclaration.sceneDefaults.map(\.id)
        #expect(ids == ["pinch", "double", "tap", "drag"])
        #expect(GestureDeclaration.sceneDefaults.map(\.priority) == [4, 3, 2, 1])
        #expect(CameraGestureMap.kind(ofDeclaration: "drag") == .drag)
        #expect(CameraGestureMap.kind(ofDeclaration: "pinch") == .pinch)
        #expect(CameraGestureMap.kind(ofDeclaration: "double") == .doubleTap)
        #expect(CameraGestureMap.kind(ofDeclaration: "tap") == nil)
        #expect(CameraGestureMap.standard == (try? CameraGestureMap()))
    }

    @Test func curveShapeRefusesBadInputAndBuildsATube() {
        let ring: [Vec3] = (0 ..< 16).map { index in
            let angle: Double = Double(index) * Double.pi / 8
            return Vec3(cos(angle), sin(angle), 0)
        }
        #expect(PickShape.curve(ring, closed: true, radius: 0.05) != nil)
        #expect(PickShape.curve(ring, closed: true, radius: 0) == nil)
        #expect(PickShape.curve(ring, closed: true, radius: .nan) == nil)
        #expect(PickShape.curve([Vec3(.nan, 0, 0), Vec3(1, 0, 0)], closed: false, radius: 0.1) == nil)
    }
}
