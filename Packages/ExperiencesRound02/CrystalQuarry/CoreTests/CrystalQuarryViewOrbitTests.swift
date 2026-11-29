// CrystalQuarryViewOrbitTests — feature 534 (R02-G24-04) T-R02G2404-002 (FR-R02G2404-002, 004, 005, 006, 008, 013,
// 014; SC-R02G2404-003, 004, 006; clarifications Q2–Q5; research R6–R9). The view orbit, the presentation state of the
// snapshot and the adapter, and the previews: the orbit clamped to yaw ±60° and pitch −20° … +35°, the authored orbit's
// camera equal to R02-G24-03's bit for bit, every orbit camera of the grid (yaw −60 … 60 by 30 × pitch −20, −10, 0,
// 17.5, 35, and the four corners) holding feature 533's box (the slab, lifted pieces at their highest, the gauges)
// inside the view with a margin of at least 5 % at every aspect 0.4 … 2.5, checked against an independent projection,
// and its backdrop filling the view; 200 seeded previews on certified levels (strokes as a select and a split, lifts,
// unlifts, refused cases) equal to what the kernel's own play makes of the actions applied in turn to a copy (the
// report and the split's record, or the first refusal) through `preview(_:)`, the shown preview and the snapshot's;
// the digest, `==` and the payload unchanged by previews, inspection and orbit; the presentation state back to its
// defaults at an opening, `level.next`, reset and restore; the ghost fractures dashed (two fracture-ghost dashes per
// added edge, the edges equal to the changed report's new fracture edges), the ghost lifts dashed outlines, nothing
// ghostly for a refused preview, the inspection ring, and the ghost and ring geometry finite, inside the box and within
// the vertex budgets on the 12 × 10 extreme. Host-run (`swift test`); explicit types, plain loops (CI type-check rule);
// seed 2_524; no wall-clock assertion. Feature 535 (R02-G24-05) T-R02G2405-004 (clarification Q5): schema 2, and
// `level.next` needs the next level open, so the presentation test first wins the opening level's certified plan and
// the commit (an unwon level opens nothing). Feature 537 (R02-G24-07) T-R02G2407-003 (clarification Q5): schema 3 (the
// presentation state stays out of the schema-3 payload and the v3 digest).
import Foundation
@testable import CrystalQuarryCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The id of the experience.
private let orbitCoreID: ExperienceID = ExperienceID(rawValue: CrystalQuarryExperienceCore.experienceID)!

/// The digest of `core` as the engine writes it.
private func orbitDigest(of core: CrystalQuarryExperienceCore) throws -> String {
    var builder: DigestBuilder = DigestBuilder(domain: orbitCoreID.rawValue)
    try core.writeDigest(into: &builder)
    return builder.finish().hex
}

@Suite struct CrystalQuarryViewOrbitTests {
    typealias Core = CrystalQuarryExperienceCore
    typealias Cell = CrystalQuarryCell
    typealias Orbit = CrystalQuarryViewOrbit
    typealias G = CrystalQuarrySceneGeometry
    typealias T = CrystalQuarrySceneGeometryTests
    typealias Preview = CrystalQuarryPreview
    typealias Snapshot = CrystalQuarrySceneSnapshot
    typealias Action = CrystalQuarryAction
    typealias Material = CrystalQuarryMaterial

    /// The seed of the seeded tests of this file.
    static let seed: UInt64 = 2_524

    /// The aspects checked.
    static let aspects: [Double] = [0.4, 0.6, 0.8, 1.0, 1.5, 2.0, 2.5]

    /// Degrees in radians.
    static func radians(_ degrees: Double) -> Double { degrees * Double.pi / 180 }

    /// The orbits checked: yaw −60 … 60 by 30 × pitch −20, −10, 0, 17.5, 35 (degrees).
    static func orbits() -> [Orbit] {
        var list: [Orbit] = []
        let yaws: [Double] = [-60, -30, 0, 30, 60]
        let pitches: [Double] = [-20, -10, 0, 17.5, 35]
        for yaw in yaws {
            for pitch in pitches { list.append(Orbit(yaw: radians(yaw), pitch: radians(pitch))) }
        }
        return list
    }

    /// `point` in view coordinates 0 … 1 (x right, y down) through `camera`, computed independently of the projection
    /// matrix: the camera's basis from its view matrix, the depth along its forward axis and the lens tangent; nil
    /// behind the eye.
    static func independentView(_ point: SIMD3<Double>, _ camera: CrystalQuarryCamera) -> SIMD2<Double>? {
        let basis: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = G.viewBasis(camera)
        let d: SIMD3<Double> = point - camera.eye
        let depth: Double = G.dot(d, basis.forward)
        guard depth > 0 else { return nil }
        let tanHalf: Double = tan(camera.fovY / 2)
        let x: Double = 0.5 + 0.5 * G.dot(d, basis.right) / (depth * tanHalf * camera.aspect)
        let y: Double = 0.5 - 0.5 * G.dot(d, basis.up) / (depth * tanHalf)
        return SIMD2(x, y)
    }

    /// The control and values of a planning action of `level`.
    static func control(_ action: Action, _ level: CrystalQuarryLevel) -> (id: String, values: [Double]) {
        switch action {
        case .select(let plane): return ("plane.select", [Double(level.planes.firstIndex(of: plane) ?? 0)])
        case .rotate: return ("plane.rotate", [])
        case .split(let c): return ("cell.split", [Double(c.column), Double(c.row)])
        case .unsplit: return ("plan.unsplit", [])
        case .lift(let c): return ("cell.lift", [Double(c.column), Double(c.row)])
        case .unlift(let c): return ("cell.unlift", [Double(c.column), Double(c.row)])
        case .commit: return ("quarry.commit", [])
        }
    }

    /// `core` after `id` with `values` (accepted or not); whether it was accepted.
    static func applied(_ core: inout Core, _ id: String, _ values: [Double] = []) -> Bool {
        core.apply(ExperienceAction(control: id, values: values, step: 0)).isAccepted
    }

    /// What the kernel's own play makes of `actions` applied one after the other to a copy: the report after them all
    /// with the last split's record, or the first refusal.
    static func kernel(_ play: CrystalQuarryPlay, _ actions: [Action])
        -> (outcome: Result<CrystalQuarryReport, CrystalQuarryError>, step: CrystalQuarryStep?) {
        var copy: CrystalQuarryPlay = play
        var step: CrystalQuarryStep? = nil
        for action in actions {
            do throws(CrystalQuarryError) {
                try copy.apply(action, expecting: copy.fingerprint)
            } catch {
                return (.failure(error), nil)
            }
            if case .split = action { step = copy.report.steps[copy.report.steps.count - 1] }
        }
        return (.success(copy.report), step)
    }

    /// A cell of `level` from `random`: mostly on the lattice, rarely one off it.
    static func someCell(_ random: inout SeededRandom, _ level: CrystalQuarryLevel) -> Cell {
        if random.int(0...19) == 0 {
            return Cell(column: random.int(-2...(level.width + 1)), row: random.int(-2...(level.height + 1)))
        }
        return Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
    }

    /// A random preview of `play`: a stroke (the select it needs, then the split), a lift, an unlift (mostly of a
    /// lifted piece) or a select of the selected plane alone.
    static func randomActions(_ random: inout SeededRandom, play: CrystalQuarryPlay) -> [Action] {
        let level: CrystalQuarryLevel = play.level
        switch random.int(0...9) {
        case 0, 1, 2, 3, 4:
            let plane: CrystalQuarryPlane = level.planes[random.int(0...(level.planes.count - 1))]
            let cell: Cell = someCell(&random, level)
            return plane == play.selected ? [.split(cell)] : [.select(plane), .split(cell)]
        case 5, 6, 7:
            return [.lift(someCell(&random, level))]
        case 8:
            let lifts: [Cell] = play.plan.lifts
            if !lifts.isEmpty, random.int(0...3) > 0 { return [.unlift(lifts[random.int(0...(lifts.count - 1))])] }
            return [.unlift(someCell(&random, level))]
        default:
            return [.select(play.selected)]
        }
    }

    // MARK: Orbit

    @Test func theOrbitIsClampedToItsBounds() {
        #expect(Orbit.authored == Orbit(yaw: 0, pitch: 0) && Orbit.authored.isAuthored)
        #expect(abs(Orbit.yawRange.lowerBound + Self.radians(60)) < 1e-12)
        #expect(abs(Orbit.yawRange.upperBound - Self.radians(60)) < 1e-12)
        #expect(abs(Orbit.pitchRange.lowerBound - Self.radians(-20)) < 1e-12)
        #expect(abs(Orbit.pitchRange.upperBound - Self.radians(35)) < 1e-12)
        let far: Orbit = Orbit(yaw: 5, pitch: -5).clamped()
        #expect(far == Orbit(yaw: Orbit.yawRange.upperBound, pitch: Orbit.pitchRange.lowerBound))
        let other: Orbit = Orbit(yaw: -5, pitch: 5).clamped()
        #expect(other == Orbit(yaw: Orbit.yawRange.lowerBound, pitch: Orbit.pitchRange.upperBound))
        let inside: Orbit = Orbit(yaw: 0.3, pitch: -0.1)
        #expect(inside.clamped() == inside && inside.isWithinBounds && !inside.isAuthored)
        #expect(Orbit(yaw: Double.nan, pitch: Double.infinity).clamped() == Orbit.authored)
        #expect(!Orbit(yaw: Double.nan, pitch: 0).isWithinBounds && !Orbit(yaw: 2, pitch: 0).isWithinBounds)
        #expect(Orbit.corners.count == 4)
        for corner in Orbit.corners { #expect(corner.isWithinBounds && corner.clamped() == corner) }
    }

    @Test func theAuthoredOrbitIsTheFixedCameraBitForBit() {
        for aspect in Self.aspects + [Double.nan, 0, -1, 9] {
            #expect(Orbit.authored.camera(aspect: aspect) == G.camera(aspect: aspect), "aspect \(aspect)")
        }
        #expect(G.drawnEye(.authored) == G.eye && G.drawnForward(.authored) == G.viewBasis().forward)
        #expect(G.backdropCentre(orbit: .authored) == G.backdropCentre())
        #expect(G.refitMargin == G.fitMargin)
        let basis: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = G.viewBasis(G.camera(aspect: 1))
        let delta: SIMD3<Double> = basis.forward - G.viewBasis().forward
        #expect(G.length(delta) < 1e-9)
    }

    @Test func everyOrbitKeepsTheBoxInsideWithFivePercent() throws {
        var points: [SIMD3<Double>] = []
        for index in 0..<8 { points.append(G.corner(index)) }
        // The slab's front and back corners, a lifted piece at its highest and the gauge plate's corners.
        let named: [SIMD3<Double>] = [SIMD3(-0.95, -0.2, 0.1), SIMD3(0.95, -0.2, 0.1), SIMD3(-0.95, -0.2, 1.6),
                                      SIMD3(0.95, 0.2, 1.6), SIMD3(-0.95, -0.2, 2.05), SIMD3(0.95, -0.2, 2.05),
                                      SIMD3(-0.95, -0.34, -0.36), SIMD3(0.95, -0.34, 0), SIMD3(-1.05, 0.32, 0.1),
                                      SIMD3(1.05, -0.32, 0)]
        points.append(contentsOf: named)
        var cameras: Int = 0
        for orbit in Self.orbits() + Orbit.corners {
            for aspect in Self.aspects {
                let camera: CrystalQuarryCamera = orbit.camera(aspect: aspect)
                cameras += 1
                #expect(camera.fovY.isFinite && camera.fovY > 0 && camera.near > 0 && camera.far > camera.near)
                #expect(camera.target == G.lookAt && camera.aspect == aspect)
                #expect(camera.viewProjection == camera.projection * camera.view)
                for point in points {
                    let v: SIMD2<Double> = try #require(G.project(point, camera: camera))
                    let w: SIMD2<Double> = try #require(Self.independentView(point, camera))
                    #expect(abs(v.x - w.x) < 1e-9 && abs(v.y - w.y) < 1e-9, "orbit \(orbit) aspect \(aspect)")
                    #expect(w.x >= 0.05 && w.x <= 0.95 && w.y >= 0.05 && w.y <= 0.95,
                            "orbit \(orbit) aspect \(aspect) point \(point) at \(w)")
                }
                let d: SIMD3<Double> = camera.eye - camera.target
                #expect(G.dot(d, d).squareRoot() >= G.authoredDistance - 1e-9)
            }
        }
        #expect(cameras == 203)
        for aspect in [Double.nan, 0, -3, Double.infinity] {
            let camera: CrystalQuarryCamera = Orbit.corners[3].camera(aspect: aspect)
            #expect(camera.aspect == 1 && camera.fovY.isFinite && camera.eye.x.isFinite)
        }
        // An unclamped orbit is drawn clamped.
        #expect(Orbit(yaw: 9, pitch: 9).camera(aspect: 1) == Orbit.corners[3].camera(aspect: 1))
    }

    @Test func theOrbitPitchRaisesTheEyeAndTheYawTurnsIt() {
        let authored: SIMD3<Double> = G.camera(aspect: 1).eye
        let raised: SIMD3<Double> = Orbit(yaw: 0, pitch: Self.radians(20)).camera(aspect: 1).eye
        let lowered: SIMD3<Double> = Orbit(yaw: 0, pitch: Self.radians(-20)).camera(aspect: 1).eye
        let turned: SIMD3<Double> = Orbit(yaw: Self.radians(45), pitch: 0).camera(aspect: 1).eye
        func elevation(_ eye: SIMD3<Double>) -> Double {
            let d: SIMD3<Double> = eye - G.lookAt
            return atan2(d.z, (d.x * d.x + d.y * d.y).squareRoot())
        }
        #expect(elevation(raised) > elevation(authored) && elevation(lowered) < elevation(authored))
        #expect(turned.x > 0.5 && abs(elevation(turned) - elevation(authored)) < 1e-9)
    }

    @Test func theOrbitBackdropFillsTheViewAndTheMeshStaysFinite() throws {
        let core: Core = try Core.opening(number: 1)
        for orbit in Orbit.corners + [Orbit(yaw: Self.radians(30), pitch: Self.radians(10))] {
            let frame: (centre: SIMD3<Double>, forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>,
                        half: SIMD2<Double>) = G.backdropFrame(orbit)
            let w: SIMD3<Double> = frame.right * frame.half.x
            let h: SIMD3<Double> = frame.up * frame.half.y
            let quad: [SIMD3<Double>] = [frame.centre - w - h, frame.centre + w - h, frame.centre + w + h,
                                         frame.centre - w + h]
            for aspect in [0.25] + Self.aspects + [4.0] {
                let camera: CrystalQuarryCamera = orbit.camera(aspect: aspect)
                var low: SIMD2<Double> = SIMD2(Double.infinity, Double.infinity)
                var high: SIMD2<Double> = SIMD2(-Double.infinity, -Double.infinity)
                for corner in quad {
                    let v: SIMD2<Double> = try #require(G.project(corner, camera: camera))
                    low = SIMD2(min(low.x, v.x), min(low.y, v.y))
                    high = SIMD2(max(high.x, v.x), max(high.y, v.y))
                }
                #expect(low.x <= 0 && low.y <= 0 && high.x >= 1 && high.y >= 1, "orbit \(orbit) aspect \(aspect)")
                let depth: Double = G.dot(frame.centre - camera.eye, G.viewBasis(camera).forward)
                #expect(depth < camera.far)
            }
            let snapshot: Snapshot = core.snapshotForRendering.orbiting(orbit)
            #expect(G.paintOrder(snapshot)[0].centre == frame.centre)
            for tier in CrystalQuarryTier.all {
                let mesh: Mesh = G.board(snapshot, tier: tier)
                for p in mesh.positions { #expect(p.x.isFinite && p.y.isFinite && p.z.isFinite) }
                #expect(mesh.positions.count == G.board(core.snapshotForRendering, tier: tier).positions.count)
            }
        }
    }

    // MARK: Previews

    @Test func twoHundredPreviewsEqualTheKernel() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var cores: [Core] = []
        for number in [1, 2, 3, 4, 5] { cores.append(try Core.opening(number: number)) }
        var accepted: Int = 0
        var strokes: Int = 0
        var refused: Set<String> = []
        for index in 0..<200 {
            let slot: Int = random.int(0...(cores.count - 1))
            var core: Core = cores[slot]
            if index % 40 == 39 {
                // A play that is not being played: the commit ends it, so every action is refused with the stage.
                _ = Self.applied(&core, "quarry.commit")
            }
            let actions: [Action] = Self.randomActions(&random, play: core.play)
            let expected: (outcome: Result<CrystalQuarryReport, CrystalQuarryError>, step: CrystalQuarryStep?) =
                Self.kernel(core.play, actions)
            let before: String = try orbitDigest(of: core)
            let preview: Preview = core.preview(actions)
            #expect(preview == Preview(actions: actions, outcome: expected.outcome, step: expected.step),
                    "case \(index) \(actions)")
            #expect(preview == Preview.of(actions, play: core.play))
            switch expected.outcome {
            case .success(let report):
                accepted += 1
                #expect(preview.report == report && preview.wins == report.wins && preview.failure == report.failure)
                #expect(preview.refusal == nil && preview.isAccepted)
                if case .split(let cell) = actions[actions.count - 1] {
                    strokes += 1
                    let step: CrystalQuarryStep = try #require(preview.step)
                    let plane: CrystalQuarryPlane
                    if case .select(let chosen) = actions[0] { plane = chosen } else { plane = core.play.selected }
                    #expect(step.split == CrystalQuarrySplit(piece: core.play.report.pieces[cell.row][cell.column],
                                                             plane: plane))
                    let energyLeft: Int = core.play.report.energyLeft
                    #expect(step.index == core.play.plan.splits.count && step.energyBefore == energyLeft)
                    #expect(report.energyLeft == step.energyBefore - step.cost)
                } else {
                    #expect(preview.step == nil)
                }
            case .failure(let error):
                refused.insert(error.reasonCode)
                #expect(preview.refusal == error && preview.report == nil && preview.wins == nil)
                #expect(preview.step == nil && !preview.isAccepted)
            }
            var shown: Core = core
            shown.setPreview(actions)
            #expect(shown.previewed == preview)
            #expect(shown.snapshot(time: 1, reduceMotion: false).preview == preview)
            #expect(shown.snapshotForRendering.preview == preview)
            #expect(core.snapshotForRendering.previewing(preview).preview == preview)
            let shownDigest: String = try orbitDigest(of: shown)
            #expect(shown == core && shownDigest == before)
            #expect(try shown.snapshotPayload() == core.snapshotPayload())
            // Advance the explored state: send the actions when the kernel accepts them (often), or undo / reset.
            if index % 40 == 39 {
                var back: Core = core
                if !Self.applied(&back, "play.undo") { back.reset() }
                cores[slot] = back
            } else if case .success(let report) = expected.outcome, random.int(0...3) > 0 {
                for action in actions {
                    let issued: (id: String, values: [Double]) = Self.control(action, core.play.level)
                    #expect(Self.applied(&core, issued.id, issued.values))
                }
                #expect(core.play.report == report && core.previewed == nil)
                cores[slot] = core.play.actionsLeft == 0 ? try Core.opening(number: core.levelNumber) : core
            }
        }
        #expect(accepted >= 20 && strokes >= 5)
        #expect(refused.contains("r02-g24.action") && refused.contains("r02-g24.stage"))
    }

    @Test func noActionsPreviewTheCurrentReport() throws {
        let opening: Core = try Core.opening(number: 1)
        #expect(opening.preview([]) == Preview(actions: [], outcome: .success(opening.play.report), step: nil))
        #expect(opening.preview([.select(opening.play.selected)]).refusal == .action("selected"))
        #expect(opening.preview([.unlift(Cell(column: 0, row: 0))]).refusal == .action("not lifted"))
        #expect(opening.preview([.lift(Cell(column: -1, row: 0))]).refusal == .action("cell"))
    }

    // MARK: Presentation state

    @Test func presentationStateNeverChangesTheDigest() throws {
        let core: Core = try Core.opening(number: 2)
        let digest: String = try orbitDigest(of: core)
        let payload: Data = try core.snapshotPayload()
        let cell: Cell = Cell(column: 0, row: 0)
        var shown: Core = core
        shown.inspect(cell)
        shown.setOrbit(Orbit(yaw: 9, pitch: -9))
        shown.setPreview([.lift(cell)])
        #expect(shown.inspected == cell)
        #expect(shown.orbit == Orbit(yaw: Orbit.yawRange.upperBound, pitch: Orbit.pitchRange.lowerBound))
        #expect(shown.previewed != nil)
        let shownDigest: String = try orbitDigest(of: shown)
        let shownPayload: Data = try shown.snapshotPayload()
        #expect(shown == core && shownDigest == digest && shownPayload == payload)
        let snapshot: Snapshot = shown.snapshot(time: 0, reduceMotion: false)
        #expect(snapshot.inspected == cell && snapshot.orbit == shown.orbit && snapshot.preview == shown.previewed)
        #expect(Core.schemaVersion == 3)
        shown.inspect(Cell(column: -1, row: 0))
        #expect(shown.inspected == nil)
        shown.inspect(Cell(column: core.play.level.width, row: 0))
        #expect(shown.inspected == nil)
        shown.resetView()
        #expect(shown.orbit == .authored)
        shown.clearPreview()
        #expect(shown.previewed == nil)
        // The snapshot's own presentation helpers change nothing else.
        let plain: Snapshot = core.snapshotForRendering
        let dressed: Snapshot = plain.inspecting(cell).orbiting(Orbit(yaw: 0.2, pitch: 0.1))
            .previewing(core.preview([.lift(cell)])).clearingPreview()
        #expect(dressed.report == plain.report && dressed.plan == plain.plan && dressed.stage == plain.stage)
        #expect(dressed.inspecting(nil).orbiting(.authored) == plain)
        #expect(plain.inspecting(Cell(column: 0, row: core.play.level.height)).inspected == nil)
    }

    /// `core` with every presentation state away from its default.
    static func dressed(_ core: Core) -> Core {
        var shown: Core = core
        let cell: Cell = Cell(column: 0, row: 0)
        shown.inspect(cell)
        shown.setOrbit(Orbit(yaw: 0.3, pitch: 0.2))
        shown.setPreview([.lift(cell)])
        return shown
    }

    /// Whether every presentation state of `core` is at its default.
    static func isPlain(_ core: Core) -> Bool {
        core.previewed == nil && core.inspected == nil && core.orbit == .authored
    }

    @Test func presentationStateReturnsToItsDefaults() throws {
        let opening: Core = try Core.opening(number: 3)
        #expect(Self.isPlain(opening))
        // Feature 535: `level.next` needs level 4 open, so level 3 is first won (its certified plan and the commit).
        var won: Core = opening
        let levelThree: CrystalQuarryLevel = opening.play.level
        for action in try Core.generated(number: 3).solution.actions {
            switch action {
            case .select(let plane):
                let index: Int = try #require(levelThree.planes.firstIndex(of: plane))
                #expect(Self.applied(&won, "plane.select", [Double(index)]))
            case .split(let cell):
                #expect(Self.applied(&won, "cell.split", [Double(cell.column), Double(cell.row)]))
            case .lift(let cell):
                #expect(Self.applied(&won, "cell.lift", [Double(cell.column), Double(cell.row)]))
            case .commit:
                #expect(Self.applied(&won, "quarry.commit"))
            case .rotate, .unsplit, .unlift:
                Issue.record("a certified plan holds no \(action)")
            }
        }
        #expect(won.play.stage == .won && won.progress.isOpen(4))
        var next: Core = Self.dressed(won)
        #expect(Self.applied(&next, "level.next"))
        #expect(Self.isPlain(next) && next.levelNumber == 4)
        var reset: Core = Self.dressed(next)
        reset.reset()
        #expect(Self.isPlain(reset) && reset.levelNumber == 3)
        let payload: Data = try Self.dressed(opening).snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 2)
        #expect(Self.isPlain(restored))
        // An accepted action clears the preview only; a refusal keeps it.
        var moved: Core = Self.dressed(opening)
        var changed: Bool = false
        let level: CrystalQuarryLevel = opening.play.level
        for row in 0..<level.height where !changed {
            for column in 0..<level.width where !changed {
                changed = Self.applied(&moved, "cell.lift", [Double(column), Double(row)])
            }
        }
        #expect(changed)
        #expect(moved.previewed == nil && moved.inspected != nil && moved.orbit != .authored)
        var refusedCore: Core = Self.dressed(opening)
        let previewBefore: Preview? = refusedCore.previewed
        #expect(!Self.applied(&refusedCore, "play.redo"))
        #expect(refusedCore.previewed == previewBefore && previewBefore != nil)
    }

    // MARK: Ghosts and inspection

    /// The vertices of `mesh` whose a_uv.x decodes to `material` (and, when given, to `value`).
    static func count(_ mesh: Mesh, _ material: Material, value: Double? = nil) -> Int {
        var total: Int = 0
        for uv in mesh.uvs {
            let decoded: (material: Material, value: Double, broken: Bool) = Material.decode(uv.x)
            if decoded.material == material && (value == nil || abs(decoded.value - (value ?? 0)) < 1e-9) {
                total += 1
            }
        }
        return total
    }

    /// The perimeter edges of the piece holding `cell` in `report` (each cell edge toward another piece or off the
    /// lattice), counted independently.
    static func perimeter(_ cell: Cell, _ report: CrystalQuarryReport) -> Int {
        let name: Cell = report.pieces[cell.row][cell.column]
        var edges: Int = 0
        for row in report.pieces.indices {
            for column in report.pieces[row].indices where report.pieces[row][column] == name {
                let around: [Cell] = [Cell(column: column + 1, row: row), Cell(column: column - 1, row: row),
                                      Cell(column: column, row: row + 1), Cell(column: column, row: row - 1)]
                for next in around {
                    let inside: Bool = report.pieces.indices.contains(next.row)
                        && report.pieces[next.row].indices.contains(next.column)
                    if !inside || report.pieces[next.row][next.column] != name { edges += 1 }
                }
            }
        }
        return edges
    }

    @Test func ghostFracturesAreDashedZigzagsAndARefusedPreviewDrawsNothingGhostly() throws {
        let core: Core = try Core.opening(number: 1)
        let plain: Snapshot = core.snapshotForRendering
        let tier: CrystalQuarryTier = CrystalQuarryTier.of(0)
        let plainMesh: CrystalQuarryColouredMesh = G.boardPart(plain, tier: tier)
        let level: CrystalQuarryLevel = core.play.level
        var found: Bool = false
        for plane in level.planes where !found {
            for row in 0..<level.height where !found {
                for column in 0..<level.width where !found {
                    let cell: Cell = Cell(column: column, row: row)
                    let actions: [Action] = plane == core.play.selected ? [.split(cell)]
                        : [.select(plane), .split(cell)]
                    let preview: Preview = core.preview(actions)
                    guard preview.isAccepted else { continue }
                    found = true
                    let snapshot: Snapshot = plain.previewing(preview)
                    let edges: [CrystalQuarryEdge] = G.previewFractures(snapshot)
                    // The edges equal the changed plan's new fracture edges, computed from the kernel's own play.
                    var copy: CrystalQuarryPlay = core.play
                    for action in actions { try copy.apply(action, expecting: copy.fingerprint) }
                    let after: Snapshot = Snapshot(play: copy, liftFraction: 0, levelNumber: 1, time: 0)
                    var added: Set<CrystalQuarryEdge> = Set(after.fractureEdges)
                    for edge in plain.fractureEdges { added.remove(edge) }
                    #expect(Set(edges) == added && !edges.isEmpty && edges.count == added.count)
                    let mesh: CrystalQuarryColouredMesh = G.boardPart(snapshot, tier: tier)
                    let ghosts: Int = Self.count(mesh.mesh, .fractureGhost) - Self.count(plainMesh.mesh, .fractureGhost)
                    #expect(ghosts == edges.count * G.previewDashes * 4, "\(ghosts) ghost vertices")
                    #expect(mesh.mesh.positions.count == plainMesh.mesh.positions.count + ghosts)
                    let shares: [(start: Double, end: Double)] = G.previewDashShares()
                    #expect(shares.count == 2 && shares[0].start > 0 && shares[1].end < 1)
                    var lastSlate: Int = 0
                    var firstGhost: Int = mesh.mesh.positions.count
                    for k in mesh.mesh.positions.indices {
                        let material: Material = Material.decode(mesh.mesh.uvs[k].x).material
                        if material == .slate || material == .bevel { lastSlate = k }
                        if material == .fractureGhost && k < firstGhost {
                            firstGhost = k
                            let y: Double = mesh.mesh.uvs[k].y
                            var onShare: Bool = false
                            for share in shares where abs(y - share.start) < 1e-12 || abs(y - share.end) < 1e-12 {
                                onShare = true
                            }
                            #expect(onShare)
                            #expect(abs(mesh.mesh.positions[k].y - (G.frontY - G.previewFractureLift)) < 1e-12)
                        }
                    }
                    #expect(lastSlate < firstGhost)
                }
            }
        }
        #expect(found)
        let refused: Preview = core.preview([.split(Cell(column: -1, row: 0))])
        #expect(refused.refusal == .action("cell"))
        let refusedSnapshot: Snapshot = plain.previewing(refused)
        #expect(G.previewFractures(refusedSnapshot).isEmpty && G.previewLifts(refusedSnapshot).isEmpty)
        #expect(G.boardPart(refusedSnapshot, tier: tier) == plainMesh)
        #expect(G.paintOrder(refusedSnapshot) == G.paintOrder(plain))
    }

    @Test func ghostLiftsAreDashedOutlines() throws {
        let opening: Core = try Core.opening(number: 1)
        let tier: CrystalQuarryTier = CrystalQuarryTier.of(2)
        let level: CrystalQuarryLevel = opening.play.level
        var liftedCell: Cell? = nil
        for row in 0..<level.height where liftedCell == nil {
            for column in 0..<level.width where liftedCell == nil {
                let cell: Cell = Cell(column: column, row: row)
                if opening.preview([.lift(cell)]).isAccepted { liftedCell = cell }
            }
        }
        let cell: Cell = try #require(liftedCell)
        let edges: Int = Self.perimeter(cell, opening.play.report)
        // A lift: the dashed outline of the piece, raised where the planned lift would raise it.
        let plain: Snapshot = opening.snapshotForRendering
        let lift: Snapshot = plain.previewing(opening.preview([.lift(cell)]))
        let ghosts: [(cells: [Cell], lift: Double)] = G.previewLifts(lift)
        #expect(ghosts.count == 1 && ghosts[0].lift == G.ghostLift)
        let liftMesh: Mesh = G.board(lift, tier: tier)
        let plainMesh: Mesh = G.board(plain, tier: tier)
        #expect(Self.count(liftMesh, .liftOutline, value: 0)
            == Self.count(plainMesh, .liftOutline, value: 0) + 4 * edges)
        #expect(liftMesh.positions.count == plainMesh.positions.count + 4 * edges)
        // An unlift: the dashed outline at rest under the lifted piece.
        var lifted: Core = opening
        #expect(Self.applied(&lifted, "cell.lift", [Double(cell.column), Double(cell.row)]))
        let raised: Snapshot = lifted.snapshotForRendering
        let unlift: Snapshot = raised.previewing(lifted.preview([.unlift(cell)]))
        let back: [(cells: [Cell], lift: Double)] = G.previewLifts(unlift)
        #expect(back.count == 1 && back[0].lift == 0 && Set(back[0].cells) == Set(ghosts[0].cells))
        let raisedMesh: Mesh = G.board(raised, tier: tier)
        let unliftMesh: Mesh = G.board(unlift, tier: tier)
        #expect(Self.count(unliftMesh, .liftOutline, value: 0)
            == Self.count(raisedMesh, .liftOutline, value: 0) + 4 * edges)
    }

    @Test func theInspectedCellIsRinged() throws {
        let core: Core = try Core.opening(number: 1)
        let plain: Snapshot = core.snapshotForRendering
        let tier: CrystalQuarryTier = CrystalQuarryTier.of(2)
        let plainMesh: Mesh = G.board(plain, tier: tier)
        let level: CrystalQuarryLevel = core.play.level
        let cell: Cell = Cell(column: level.width - 1, row: 0)
        let ringed: Snapshot = plain.inspecting(cell)
        #expect(ringed.inspected == cell)
        let mesh: Mesh = G.board(ringed, tier: tier)
        #expect(Self.count(mesh, .pipHollow) == Self.count(plainMesh, .pipHollow) + 4)
        #expect(mesh.positions.count == plainMesh.positions.count + 4)
        let front: SIMD3<Double> = G.centre(cell, width: level.width, height: level.height, scale: plain.fitScale)
        let centre: SIMD3<Double> = try #require(G.inspectionCentre(ringed))
        #expect(T.near(centre, front + SIMD3(0, -G.inspectLift, 0)))
        let half: Double = G.inspectRing * ringed.fitScale
        var corners: Int = 0
        for k in mesh.positions.indices where Material.decode(mesh.uvs[k].x).material == .pipHollow {
            let p: Vec3 = mesh.positions[k]
            if abs(abs(p.x - centre.x) - half) < 1e-9 && abs(abs(p.z - centre.z) - half) < 1e-9
                && abs(p.y - centre.y) < 1e-12 {
                corners += 1
            }
        }
        #expect(corners == 4)
        #expect(plain.inspecting(Cell(column: level.width, row: 0)).inspected == nil)
        #expect(G.inspectionCentre(plain) == nil)
        #expect(G.board(plain.inspecting(nil), tier: tier) == plainMesh)
    }

    @Test func ghostAndRingGeometryIsFiniteInsideTheBoxAndWithinTheBudgets() throws {
        let extremes: [Snapshot] = try T.extremes()
        var checked: Int = 0
        for snapshot in [extremes[0], extremes[2]] {
            // The split with the most new edges over every remaining piece and plane, with the largest piece's lift
            // or unlift previewed too (more than one gesture ever shows), inspected at a corner.
            let level: CrystalQuarryLevel = snapshot.level
            var best: CrystalQuarryStep? = nil
            var bestEdges: Int = -1
            for name in snapshot.report.pieceNames where !snapshot.isLifted(name) {
                for plane in level.planes {
                    let step: CrystalQuarryStep = CrystalQuarryStep(
                        index: snapshot.plan.splits.count, split: CrystalQuarrySplit(piece: name, plane: plane),
                        cost: 0, energyBefore: 0, crossedSeams: [])
                    let trial: Preview = Preview(actions: [.split(name)], outcome: .success(snapshot.report),
                                                 step: step)
                    let edges: Int = G.previewFractures(snapshot.previewing(trial)).count
                    if edges > bestEdges {
                        bestEdges = edges
                        best = step
                    }
                }
            }
            #expect(bestEdges > 0)
            var largest: Cell = snapshot.report.pieceNames[0]
            var largestCells: Int = 0
            for name in snapshot.report.pieceNames {
                var cells: Int = 0
                for line in snapshot.report.pieces {
                    for piece in line where piece == name { cells += 1 }
                }
                if cells > largestCells {
                    largestCells = cells
                    largest = name
                }
            }
            let actions: [Action] = [.split(largest), snapshot.isLifted(largest) ? .unlift(largest) : .lift(largest)]
            let preview: Preview = Preview(actions: actions, outcome: .success(snapshot.report), step: best)
            for orbit in [Orbit.authored, Orbit.corners[0], Orbit.corners[3]] {
                let dressed: Snapshot = snapshot.presenting(preview: preview, inspected: Cell(column: 11, row: 0),
                                                            orbit: orbit)
                #expect(G.previewFractures(dressed).count == bestEdges)
                #expect(G.previewLifts(dressed).count == 1)
                for tier in CrystalQuarryTier.all {
                    let mesh: Mesh = G.board(dressed, tier: tier)
                    #expect(mesh.positions.count <= T.limits[tier.index], "\(tier.name) \(mesh.positions.count)")
                    for k in mesh.positions.indices {
                        let p: Vec3 = mesh.positions[k]
                        #expect(p.x.isFinite && p.y.isFinite && p.z.isFinite)
                        if Material.decode(mesh.uvs[k].x).material != .backdrop {
                            #expect(T.inBox(SIMD3(p.x, p.y, p.z)))
                        }
                    }
                    checked += 1
                }
            }
        }
        #expect(checked == 18)
    }
}
