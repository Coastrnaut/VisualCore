// StarlightSurveyorsViewOrbitTests — feature 544 (R02-G25-04) T-R02G2504-002 (FR-R02G2504-002, 005, 006, 008, 013,
// 014; SC-R02G2504-003, 004; clarifications Q2–Q4; research R9, R14, R16–R18, R21). The view orbit, the presentation
// state of the snapshot and the adapter, and the previews: the orbit clamped to yaw ±60° and pitch −20° … +35°; the
// authored orbit's camera equal to R02-G25-03's bit for bit; every orbit camera of the grid (yaw −60 … 60 by 30 × pitch
// −20, −10, 0, 17.5, 35, and the four corners) holding feature 543's box inside the view with a margin of at least 5 %
// at every aspect 0.4 … 2.5, checked against an independent projection, and its backdrop filling the view; 200 seeded
// previews (seed 2_544) on certified levels (turns of turnable and fixed gimbals, zooms, locks, unlocks, runs past the
// budget, plays outside stage playing) equal to what the kernel's own play makes of the single steps applied in turn
// to a copy (pose, locks, actions left, report, the next checkpoint's pair verdicts and words, or the stopping
// refusal) through `StarlightSurveyorsPreview.of`, the adapter's `preview(_:)` and the snapshot; the digest, `==` and
// the payload unchanged by orbit, previews, grab and inspection; the presentation state back to its defaults at an
// opening, `level.next`, reset and restore, an accepted action clearing only the preview; the inspection's words from
// the level's descriptions; the ghost ring, hollow stars and outlines drawn only with a preview, grab or inspection,
// finite and within feature 543's mesh budgets on the extreme level at every tier and orbit corner; feature 543's
// meshes unchanged at the authored view without preview, grab and inspection. Host-run (`swift test`); explicit
// types, plain loops (CI type-check rule); no wall-clock assertion. Modelled on `CrystalQuarryViewOrbitTests`
// (feature 534). Feature 545 (R02-G25-05) T-R02G2505-004 (research R11): `level.next` needs the next level open, so the
// presentation test first wins the opening level's certified plan and the commit (an unwon level opens nothing).
import Foundation
@testable import StarlightSurveyorsCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The id of the experience.
private let orbitCoreID: ExperienceID = ExperienceID(rawValue: StarlightSurveyorsExperienceCore.experienceID)!

/// The digest of `core` as the engine writes it.
private func orbitDigest(of core: StarlightSurveyorsExperienceCore) throws -> String {
    var builder: DigestBuilder = DigestBuilder(domain: orbitCoreID.rawValue)
    try core.writeDigest(into: &builder)
    return builder.finish().hex
}

@Suite struct StarlightSurveyorsViewOrbitTests {
    typealias Core = StarlightSurveyorsExperienceCore
    typealias Orbit = StarlightSurveyorsViewOrbit
    typealias G = StarlightSurveyorsSceneGeometry
    typealias T = StarlightSurveyorsSceneGeometryTests
    typealias Preview = StarlightSurveyorsPreview
    typealias Snapshot = StarlightSurveyorsSceneSnapshot
    typealias Action = StarlightSurveyorsAction
    typealias Material = StarlightSurveyorsMaterial
    typealias Inspection = StarlightSurveyorsInspection

    /// The seed of the seeded tests of this file.
    static let seed: UInt64 = 2_544

    /// The aspects checked.
    static let aspects: [Double] = [0.4, 0.6, 0.8, 1.0, 1.5, 2.0, 2.5]

    /// The certified levels the seeded tests play.
    static let numbers: [Int] = [1, 21, 41, 61, 81]

    /// Degrees in radians.
    static func radians(_ degrees: Double) -> Double { degrees * Double.pi / 180 }

    /// The orbits checked: yaw −60 … 60 by 30 × pitch −20, −10, 0, 17.5, 35 (degrees), then the four corners.
    static func orbits() -> [Orbit] {
        var list: [Orbit] = []
        let yaws: [Double] = [-60, -30, 0, 30, 60]
        let pitches: [Double] = [-20, -10, 0, 17.5, 35]
        for yaw in yaws {
            for pitch in pitches { list.append(Orbit(yaw: radians(yaw), pitch: radians(pitch))) }
        }
        for corner in Orbit.corners { list.append(corner) }
        return list
    }

    /// `camera`'s unit forward, right and up vectors from its eye and target (no roll: right = forward × +z).
    static func basis(_ camera: StarlightSurveyorsViewCamera)
        -> (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) {
        let forward: SIMD3<Double> = G.unit(camera.target - camera.eye)
        let right: SIMD3<Double> = G.unit(G.cross(forward, SIMD3(0, 0, 1)))
        return (forward, right, G.cross(right, forward))
    }

    /// `point` in view coordinates 0 … 1 (x right, y down) through `camera`, computed independently of the projection
    /// matrix: the depth along the forward axis and the lens tangent; nil behind the eye.
    static func independentView(_ point: SIMD3<Double>, _ camera: StarlightSurveyorsViewCamera) -> SIMD2<Double>? {
        let b: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = basis(camera)
        let d: SIMD3<Double> = point - camera.eye
        let depth: Double = G.dot(d, b.forward)
        guard depth > 0 else { return nil }
        let tanHalf: Double = tan(camera.fovY / 2)
        let x: Double = 0.5 + 0.5 * G.dot(d, b.right) / (depth * tanHalf * camera.aspect)
        let y: Double = 0.5 - 0.5 * G.dot(d, b.up) / (depth * tanHalf)
        return SIMD2(x, y)
    }

    /// The control and values of a kernel action.
    static func control(_ action: Action) -> (id: String, values: [Double]) {
        switch action {
        case .turn(let axis, let step): return ("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step): return ("zoom.step", [Double(step.rawValue)])
        case .lock: return ("checkpoint.lock", [])
        case .unlock: return ("checkpoint.unlock", [])
        case .commit: return ("alignment.commit", [])
        }
    }

    /// `core` after `action` (accepted or not); whether it was accepted.
    static func applied(_ core: inout Core, _ action: Action) -> Bool {
        let c: (id: String, values: [Double]) = control(action)
        return core.apply(ExperienceAction(control: c.id, values: c.values, step: 0)).isAccepted
    }

    /// What the kernel's own play makes of `actions` applied one after the other to a copy: the copy after the
    /// accepted steps, how many were accepted and the first refusal.
    static func kernel(_ play: StarlightSurveyorsPlay, _ actions: [Action])
        -> (play: StarlightSurveyorsPlay, accepted: Int, refusal: StarlightSurveyorsError?) {
        var copy: StarlightSurveyorsPlay = play
        var accepted: Int = 0
        for action in actions {
            do throws(StarlightSurveyorsError) {
                try copy.apply(action, expecting: copy.fingerprint)
            } catch {
                return (copy, accepted, error)
            }
            accepted += 1
        }
        return (copy, accepted, nil)
    }

    /// A single step from `random`: turns of any axis (fixed ones included), zooms, locks and unlocks.
    static func someStep(_ random: inout SeededRandom) -> Action {
        let axes: [StarlightSurveyorsAxis] = [.x, .y, .z]
        let step: StarlightSurveyorsStep = random.int(0...1) == 0 ? .down : .up
        switch random.int(0...9) {
        case 0...5: return .turn(axes[random.int(0...2)], step)
        case 6, 7: return .zoom(step)
        case 8: return .lock
        default: return .unlock
        }
    }

    /// Single steps from `random`: mostly a short run, sometimes one long enough to pass the budget, sometimes none.
    static func someSteps(_ random: inout SeededRandom) -> [Action] {
        let kind: Int = random.int(0...9)
        if kind == 0 { return [] }
        if kind == 1 {
            let axes: [StarlightSurveyorsAxis] = [.x, .y, .z]
            let axis: StarlightSurveyorsAxis = axes[random.int(0...2)]
            let step: StarlightSurveyorsStep = random.int(0...1) == 0 ? .down : .up
            var run: [Action] = []
            for _ in 0..<30 { run.append(.turn(axis, step)) }
            return run
        }
        var steps: [Action] = []
        let count: Int = random.int(1...6)
        for _ in 0..<count { steps.append(someStep(&random)) }
        return steps
    }

    /// The pair words of a checkpoint report (nil: none).
    static func words(_ level: StarlightSurveyorsLevel, _ report: StarlightSurveyorsCheckpointReport?) -> [String] {
        guard let checkpoint = report else { return [] }
        var list: [String] = []
        for pair in checkpoint.pairs { list.append(level.pairDescription(pair)) }
        return list
    }

    /// The number of vertices of `mesh` whose material is `material`.
    static func count(_ mesh: Mesh, _ material: Material) -> Int {
        var n: Int = 0
        for uv in mesh.uvs where Material.decode(uv.x).material == material { n += 1 }
        return n
    }

    /// Whether every position, normal and uv of `mesh` is finite.
    static func isFinite(_ mesh: Mesh) -> Bool {
        for p in mesh.positions where !(p.x.isFinite && p.y.isFinite && p.z.isFinite) { return false }
        for n in mesh.normals where !(n.x.isFinite && n.y.isFinite && n.z.isFinite) { return false }
        for uv in mesh.uvs where !(uv.x.isFinite && uv.y.isFinite) { return false }
        return true
    }

    // MARK: The orbit

    @Test func theOrbitClampsAndNamesItsBounds() {
        #expect(Orbit.authored == Orbit(yaw: 0, pitch: 0) && Orbit.authored.isAuthored)
        #expect(abs(Orbit.yawLimit - Double.pi / 3) < 1e-15)
        #expect(Orbit.yawRange == (-Orbit.yawLimit)...Orbit.yawLimit)
        #expect(abs(Orbit.pitchRange.lowerBound - Self.radians(-20)) < 1e-15)
        #expect(abs(Orbit.pitchRange.upperBound - Self.radians(35)) < 1e-15)
        #expect(Orbit.corners.count == 4)
        for corner in Orbit.corners {
            #expect(corner.isWithinBounds && !corner.isAuthored && corner.clamped() == corner)
        }
        let wild: Orbit = Orbit(yaw: 9, pitch: -9)
        #expect(!wild.isWithinBounds)
        #expect(wild.clamped() == Orbit(yaw: Orbit.yawLimit, pitch: Orbit.pitchRange.lowerBound))
        let broken: Orbit = Orbit(yaw: Double.nan, pitch: Double.infinity)
        #expect(!broken.isWithinBounds && broken.isAuthored && broken.clamped() == Orbit.authored)
        #expect(Orbit(yaw: -0.0, pitch: 0).isAuthored)
    }

    @Test func theAuthoredOrbitIsFeature543sCameraBitForBit() {
        var aspects: [Double] = Self.aspects
        aspects.append(contentsOf: [0.25, 4, 0, -1, Double.nan, Double.infinity])
        for aspect in aspects {
            let authored: StarlightSurveyorsViewCamera = G.camera(aspect: aspect)
            #expect(Orbit.authored.camera(aspect: aspect) == authored, "aspect \(aspect)")
            #expect(G.camera(aspect: aspect, orbit: Orbit(yaw: -0.0, pitch: 0)) == authored, "aspect \(aspect)")
            #expect(G.camera(aspect: aspect, orbit: Orbit(yaw: .nan, pitch: .nan)) == authored, "aspect \(aspect)")
        }
        #expect(G.orbitFrame(.authored).target == G.lookAt)
        #expect(G.drawnForward(.authored) == G.viewBasis().forward)
    }

    @Test func everyOrbitHoldsTheBoxWithAFivePercentMarginAtEveryAspect() {
        let authoredDistance: Double = G.length(G.eye - G.lookAt)
        for orbit in Self.orbits() {
            for aspect in Self.aspects {
                let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: aspect)
                let label: String = "orbit \(orbit.yaw), \(orbit.pitch) aspect \(aspect)"
                #expect(camera.fovY == G.camera(aspect: aspect).fovY, "\(label): the authored lens")
                #expect(camera.target == G.lookAt, "\(label): the authored target")
                #expect(G.length(camera.eye - camera.target) >= authoredDistance - 1e-9, "\(label): eye moved back")
                #expect(G.length(camera.eye - camera.target) >= 5.6 - 1e-9, "\(label)")
                for index in 0..<8 {
                    let corner: SIMD3<Double> = G.corner(index)
                    guard let view = Self.independentView(corner, camera) else {
                        Issue.record("\(label): corner \(index) behind the eye")
                        continue
                    }
                    #expect(view.x >= 0.05 && view.x <= 0.95 && view.y >= 0.05 && view.y <= 0.95,
                            "\(label): corner \(index) at \(view)")
                    if let projected = G.project(corner, camera: camera) {
                        #expect(abs(projected.x - view.x) < 1e-6 && abs(projected.y - view.y) < 1e-6,
                                "\(label): corner \(index) projected \(projected) vs \(view)")
                    } else {
                        Issue.record("\(label): corner \(index) not projected")
                    }
                    let depth: Double = G.dot(corner - camera.eye, Self.basis(camera).forward)
                    #expect(depth > camera.near && depth < camera.far, "\(label): corner \(index) clipped")
                }
            }
        }
    }

    @Test func everyOrbitBackdropFillsTheViewBeyondTheBox() throws {
        let play: StarlightSurveyorsPlay = try Core.opening(number: 1).play
        let base: Snapshot = Snapshot(play: play, crystalFraction: 0, levelNumber: 1, time: 0)
        let authored: (centre: SIMD3<Double>, half: SIMD2<Double>) = G.backdropFrame(base)
        #expect(authored.centre == G.backdropCentre() && authored.half == G.backdropHalf())
        #expect(G.drawnEye(base) == G.eye)
        let wide: [Double] = [0.25, 0.4, 1.0, 2.5, 4]
        for orbit in Self.orbits() where !orbit.isAuthored {
            let snapshot: Snapshot = base.orbiting(orbit)
            let frame: (centre: SIMD3<Double>, half: SIMD2<Double>) = G.backdropFrame(snapshot)
            let axis: SIMD3<Double> = G.drawnForward(orbit)
            #expect(G.length(G.unit(frame.centre - G.lookAt) - axis) < 1e-9, "backdrop on the view axis")
            #expect(G.drawnEye(snapshot) == orbit.camera(aspect: 1).eye)
            for aspect in wide {
                let camera: StarlightSurveyorsViewCamera = orbit.camera(aspect: aspect)
                let b: (forward: SIMD3<Double>, right: SIMD3<Double>, up: SIMD3<Double>) = Self.basis(camera)
                let depth: Double = G.dot(frame.centre - camera.eye, b.forward)
                #expect(depth < camera.far, "orbit \(orbit) aspect \(aspect): backdrop inside the far plane")
                for index in 0..<8 {
                    #expect(G.dot(G.corner(index) - camera.eye, b.forward) < depth, "box in front of the backdrop")
                }
                let tanHalf: Double = tan(camera.fovY / 2)
                #expect(depth * tanHalf <= frame.half.y, "orbit \(orbit) aspect \(aspect): tall enough")
                #expect(depth * tanHalf * camera.aspect <= frame.half.x, "orbit \(orbit) aspect \(aspect): wide")
            }
        }
    }

    // MARK: Previews

    @Test func twoHundredSeededPreviewsAreWhatTheKernelMakesOfTheSteps() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        var openings: [Core] = []
        for number in Self.numbers { openings.append(try Core.opening(number: number)) }
        var refusals: Set<String> = []
        var partial: Int = 0
        var whole: Int = 0
        for sample in 0..<200 {
            var core: Core = openings[sample % openings.count]
            let moves: Int = random.int(0...8)
            for _ in 0..<moves {
                let legal: [Action] = Core.legalActions(core.play)
                guard !legal.isEmpty else { break }
                _ = Self.applied(&core, legal[random.int(0...(legal.count - 1))])
            }
            if random.int(0...9) == 0 { _ = Self.applied(&core, .commit) }
            let steps: [Action] = Self.someSteps(&random)
            let label: String = "sample \(sample)"
            let before: String = try orbitDigest(of: core)
            let play: StarlightSurveyorsPlay = core.play
            let expected: (play: StarlightSurveyorsPlay, accepted: Int, refusal: StarlightSurveyorsError?) =
                Self.kernel(play, steps)
            let preview: Preview = Preview.of(steps, play: play)
            #expect(preview.actions == steps && preview.accepted == expected.accepted, "\(label)")
            #expect(preview.acceptedActions == Array(steps.prefix(expected.accepted)), "\(label)")
            #expect(preview.pose == expected.play.pose && preview.locks == expected.play.locks, "\(label)")
            #expect(preview.actionsLeft == expected.play.actionsLeft, "\(label)")
            #expect(preview.report == expected.play.report && preview.refusal == expected.refusal, "\(label)")
            let level: StarlightSurveyorsLevel = play.level
            #expect(Self.words(level, preview.report.preview) == Self.words(level, expected.play.report.preview),
                    "\(label)")
            #expect(core.preview(steps) == preview, "\(label)")
            var shown: Core = core
            shown.setPreview(steps)
            #expect(shown.previewed == preview, "\(label)")
            #expect(shown.snapshot(time: 1, reduceMotion: false).preview == preview, "\(label)")
            #expect(shown.snapshotForRendering.preview == preview, "\(label)")
            #expect(shown == core && shown.play == play, "\(label): the play is not changed")
            #expect(try orbitDigest(of: shown) == before, "\(label)")
            #expect(try shown.snapshotPayload() == core.snapshotPayload(), "\(label)")
            shown.clearPreview()
            #expect(shown.previewed == nil, "\(label)")
            if let refusal = expected.refusal {
                refusals.insert(refusal.reasonCode + " " + String(describing: refusal))
                if expected.accepted > 0 { partial += 1 }
            } else if !steps.isEmpty {
                whole += 1
            }
        }
        #expect(refusals.contains(StarlightSurveyorsError.budget.reasonCode + " budget"), "\(refusals)")
        #expect(refusals.contains(StarlightSurveyorsError.stage.reasonCode + " stage"), "\(refusals)")
        #expect(refusals.count >= 4, "the samples reach many refusals: \(refusals)")
        #expect(partial > 0 && whole > 20, "partial \(partial), whole \(whole)")
    }

    // MARK: Presentation state

    @Test func orbitPreviewsGrabAndInspectionChangeNeitherDigestNorPayloadNorEquality() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed &+ 1)
        for number in Self.numbers {
            let core: Core = try Core.opening(number: number)
            let digest: String = try orbitDigest(of: core)
            let payload: Data = try core.snapshotPayload()
            var varied: Core = core
            let orbits: [Orbit] = Self.orbits()
            for round in 0..<12 {
                varied.setOrbit(orbits[random.int(0...(orbits.count - 1))])
                varied.setPreview(Self.someSteps(&random))
                let axes: [StarlightSurveyorsAxis?] = [nil, .x, .y, .z]
                varied.grab(axes[random.int(0...3)])
                let targets: [Inspection?] = [nil, .star(random.int(0...30)), .lens(random.int(0...9)),
                                              .gimbal(.y), .checkpoint(random.int(0...7))]
                varied.inspect(targets[random.int(0...(targets.count - 1))])
                let label: String = "level \(number) round \(round)"
                #expect(try orbitDigest(of: varied) == digest, "\(label)")
                #expect(try varied.snapshotPayload() == payload, "\(label)")
                #expect(varied == core, "\(label)")
                let snapshot: Snapshot = varied.snapshot(time: 2, reduceMotion: false)
                #expect(snapshot.orbit == varied.orbit && snapshot.grabbed == varied.grabbed, "\(label)")
                #expect(snapshot.inspected == varied.inspected && snapshot.preview == varied.previewed, "\(label)")
                #expect(varied.orbit.isWithinBounds, "\(label)")
                if let target = varied.inspected { #expect(target.exists(in: core.play.level), "\(label)") }
            }
            varied.resetView()
            #expect(varied.orbit == Orbit.authored)
        }
    }

    @Test func thePresentationStateReturnsToItsDefaults() throws {
        let opening: Core = try Core.opening(number: 1)
        #expect(opening.previewed == nil && opening.grabbed == nil && opening.inspected == nil)
        #expect(opening.orbit == Orbit.authored)
        let plain: Snapshot = Snapshot(play: opening.play, crystalFraction: 0, levelNumber: 1, time: 0)
        #expect(plain.preview == nil && plain.grabbed == nil && plain.inspected == nil && plain.orbit == .authored)
        #expect(opening.snapshotForRendering == plain)
        let first: Action = Core.certifiedActions(1)[0]
        var busy: Core = opening
        busy.setOrbit(Orbit.corners[3])
        busy.setPreview([first])
        busy.grab(.z)
        busy.inspect(.star(0))
        // A refused action changes nothing, the presentation state included.
        var refused: Core = busy
        let zero: ActionResult = refused.apply(ExperienceAction(control: "zoom.step", values: [0], step: 0))
        #expect(!zero.isAccepted && refused.previewed == busy.previewed && refused.orbit == busy.orbit)
        // An accepted action clears only the preview.
        var accepted: Core = busy
        #expect(Self.applied(&accepted, first))
        #expect(accepted.previewed == nil && accepted.grabbed == .z && accepted.inspected == .star(0))
        #expect(accepted.orbit == Orbit.corners[3])
        var undone: Core = accepted
        undone.setPreview([first])
        #expect(undone.apply(ExperienceAction(control: "play.undo", values: [], step: 0)).isAccepted)
        #expect(undone.previewed == nil && undone.inspected == .star(0))
        // Reset, level.next and restore return every part to its default.
        var reset: Core = busy
        reset.reset()
        #expect(reset.previewed == nil && reset.grabbed == nil && reset.inspected == nil && reset.orbit == .authored)
        // Feature 545: `level.next` needs level 2 open, so level 1 is first won (its certified plan and the commit);
        // the accepted actions keep the grabbed ring, the inspection and the orbit, and the preview is shown again.
        var next: Core = busy
        for action in Core.certifiedActions(1) + [.commit] { #expect(Self.applied(&next, action)) }
        #expect(next.play.stage == .won && next.progress.isOpen(2))
        next.setPreview([first])
        #expect(next.previewed != nil && next.grabbed == .z && next.inspected == .star(0))
        #expect(next.orbit == Orbit.corners[3])
        #expect(next.apply(ExperienceAction(control: "level.next", values: [], step: 0)).isAccepted)
        #expect(next.levelNumber == 2)
        #expect(next.previewed == nil && next.grabbed == nil && next.inspected == nil && next.orbit == .authored)
        let restored: Core = try Core.restore(payload: try accepted.snapshotPayload(), seed: 0)
        #expect(restored == accepted)
        #expect(restored.previewed == nil && restored.grabbed == nil && restored.inspected == nil)
        #expect(restored.orbit == Orbit.authored)
        // A target the level lacks clears the inspection; the snapshot validates the same way.
        var missing: Core = busy
        missing.inspect(.lens(99))
        #expect(missing.inspected == nil)
        #expect(plain.inspecting(.checkpoint(-1)).inspected == nil && plain.inspecting(.gimbal(.x)).inspected != nil)
        #expect(plain.orbiting(Orbit(yaw: 5, pitch: 5)).orbit == Orbit(yaw: 5, pitch: 5).clamped())
        #expect(plain.grabbing(.y).grabbed == .y && plain.grabbing(.y).grabbing(nil).grabbed == nil)
        #expect(plain.previewing(busy.previewed).clearingPreview() == plain)
    }

    @Test func theInspectionSpeaksTheLevelsWordsAndFollowsLaterActions() throws {
        var core: Core = try Core.opening(number: 21)
        let level: StarlightSurveyorsLevel = core.play.level
        var snapshot: Snapshot = core.snapshotForRendering
        let star: Inspection = .star(0)
        #expect(star.words(in: snapshot) == level.starDescription(0, pose: snapshot.pose, locks: snapshot.locks))
        #expect(Inspection.lens(0).words(in: snapshot)
            == level.lensDescription(0, pose: snapshot.pose, locks: snapshot.locks))
        for axis in StarlightSurveyorsAxis.allCases {
            let text: String = Inspection.gimbal(axis).words(in: snapshot)
            let tail: String = level.turnable.contains(axis) ? ", turns" : ", fixed in this level"
            #expect(text == axis.words + " at " + StarlightSurveyorsPose.degrees(snapshot.pose.angle(axis)) + tail)
        }
        var next: [String] = []
        for pair in snapshot.report.preview?.pairs ?? [] { next.append(level.pairDescription(pair)) }
        #expect(Inspection.checkpoint(0).words(in: snapshot) == next.joined(separator: "; "))
        if level.checkpoints.count > 1 {
            #expect(Inspection.checkpoint(1).words(in: snapshot).hasSuffix("; not locked yet"))
        }
        #expect(Inspection.star(999).words(in: snapshot).hasSuffix("not in this level"))
        #expect(Inspection.checkpoint(99).words(in: snapshot) == "checkpoint 100: not in this level")
        // The inspection names a target, so its words follow later actions.
        core.inspect(star)
        for action in Core.certifiedActions(21) { _ = Self.applied(&core, action) }
        snapshot = core.snapshotForRendering
        #expect(snapshot.inspected == star)
        #expect(star.words(in: snapshot) == level.starDescription(0, pose: core.play.pose, locks: core.play.locks))
        if !core.play.locks.isEmpty {
            var locked: [String] = []
            for pair in core.play.report.checkpoints[0].pairs { locked.append(level.pairDescription(pair)) }
            #expect(Inspection.checkpoint(0).words(in: snapshot) == locked.joined(separator: "; "))
        }
    }

    // MARK: Ghosts and outlines

    @Test func feature543sMeshesAreUnchangedAtTheAuthoredViewWithoutPresentation() throws {
        for number in T.catalogNumbers {
            // The opening and the won play of the certified level (one level certified, not the whole catalog).
            let opening: Core = try Core.opening(number: number)
            var won: Core = opening
            for action in Core.certifiedActions(number) { _ = Self.applied(&won, action) }
            _ = Self.applied(&won, .commit)
            #expect(won.play.stage == .won, "level \(number)")
            for play in [opening.play, won.play] {
                let plain: Snapshot = Snapshot(play: play, crystalFraction: 1, levelNumber: number, time: 0)
                let refused: Preview = Preview(actions: [.zoom(.up)], accepted: 0, pose: play.pose, locks: play.locks,
                                               report: play.report, actionsLeft: play.actionsLeft, refusal: .budget)
                var variants: [Snapshot] = [
                    plain.orbiting(.authored), plain.orbiting(Orbit(yaw: -0.0, pitch: 0)),
                    plain.previewing(refused), plain.orbiting(Orbit.corners[0]).orbiting(.authored),
                ]
                variants.append(plain.grabbing(.x).grabbing(nil).inspecting(.lens(0)).inspecting(nil))
                for variant in variants {
                    #expect(G.paintOrder(variant) == G.paintOrder(plain), "level \(number)")
                    #expect(G.fallback(variant) == G.fallback(plain), "level \(number)")
                    for tier in StarlightSurveyorsTier.all {
                        let camera: StarlightSurveyorsViewCamera = G.camera(aspect: 1.5)
                        #expect(G.instrument(variant, tier: tier) == G.instrument(plain, tier: tier), "level \(number)")
                        #expect(G.sprites(variant, tier: tier, camera: camera)
                            == G.sprites(plain, tier: tier, camera: camera), "level \(number)")
                        #expect(G.glow(variant, tier: tier) == G.glow(plain, tier: tier), "level \(number)")
                    }
                }
                // Grab, preview and inspection add cues but never change the element list.
                let cued: Snapshot = plain.grabbing(.z).inspecting(.checkpoint(0))
                #expect(G.paintOrder(cued) == G.paintOrder(plain))
            }
        }
    }

    @Test func ghostsAndOutlinesAreDrawnOnlyWhenAskedAndAsStated() throws {
        let core: Core = try Core.opening(number: 1)
        let play: StarlightSurveyorsPlay = core.play
        let plain: Snapshot = core.snapshotForRendering
        let tier: StarlightSurveyorsTier = StarlightSurveyorsTier.of(0)
        let base: Mesh = G.instrument(plain, tier: tier)
        var axis: StarlightSurveyorsAxis = .z
        for candidate in play.level.turnable { axis = candidate }
        let turns: Preview = Preview.of([.turn(axis, .up), .turn(axis, .up)], play: play)
        #expect(turns.accepted > 0)
        // The grabbed ring: two tick circles of ringSegments quads each.
        let grabbed: Mesh = G.instrument(plain.grabbing(axis), tier: tier)
        #expect(Self.count(grabbed, .tick) > Self.count(base, .tick))
        #expect(Self.count(grabbed, .lensRing) == Self.count(base, .lensRing))
        // The ghost ring needs the grab and an accepted step; it is dashed lens-ring line.
        let ghost: Mesh = G.instrument(plain.grabbing(axis).previewing(turns), tier: tier)
        #expect(Self.count(ghost, .lensRing) > Self.count(base, .lensRing))
        let refused: Preview = Preview(actions: turns.actions, accepted: 0, pose: play.pose, locks: play.locks,
                                       report: play.report, actionsLeft: play.actionsLeft, refusal: .budget)
        #expect(G.instrument(plain.grabbing(axis).previewing(refused), tier: tier) == grabbed)
        #expect(G.previewStarPoints(plain.previewing(refused)).isEmpty)
        // The previewed designated stars: the next checkpoint's pairs inside the viewport at the previewed pose.
        var inside: [SIMD3<Double>] = []
        for pair in turns.report.preview?.pairs ?? [] where pair.insideViewport {
            if let u = pair.u, let v = pair.v { inside.append(G.platePoint(u: u, v: v)) }
        }
        #expect(G.previewStarPoints(plain.previewing(turns)) == inside)
        #expect(G.previewStarPoints(plain).isEmpty)
        // A lock preview shows the checkpoint it locks.
        let lock: Preview = Preview.of([.lock], play: play)
        var locked: [SIMD3<Double>] = []
        for pair in lock.report.checkpoints.last?.pairs ?? [] where pair.insideViewport {
            if let u = pair.u, let v = pair.v { locked.append(G.platePoint(u: u, v: v)) }
        }
        #expect(lock.accepted == 1 && G.previewStarPoints(plain.previewing(lock)) == locked)
        // Inspections outline with the hollow pip ring; the gimbal with tick circles.
        let pips: Int = Self.count(base, .pipHollow)
        let targets: [Inspection] = [.checkpoint(0), .lens(0), .star(play.level.checkpoints[0][0].star)]
        for target in targets {
            let outlined: Mesh = G.instrument(plain.inspecting(target), tier: tier)
            #expect(Self.count(outlined, .pipHollow) == pips + 4, "\(target)")
        }
        let gimbal: Mesh = G.instrument(plain.inspecting(.gimbal(axis)), tier: tier)
        #expect(Self.count(gimbal, .tick) == Self.count(grabbed, .tick))
        // A zoom preview outlines the previewed dial segment.
        let zoom: Preview = Preview.of([.zoom(.up)], play: play)
        let zoomDown: Preview = Preview.of([.zoom(.down)], play: play)
        let moved: Preview = zoom.accepted > 0 ? zoom : zoomDown
        if moved.accepted > 0 {
            let dial: Mesh = G.instrument(plain.previewing(moved), tier: tier)
            #expect(Self.count(dial, .pipHollow) == pips + 4)
        }
    }

    @Test func ghostsAndOutlinesStayFiniteAndWithinFeature543sBudgets() throws {
        var snapshots: [Snapshot] = []
        for variant in [(near: 1, y: 17), (near: 256, y: -17)] {
            let level: StarlightSurveyorsLevel = try T.extremeLevel(near: variant.near, startY: variant.y)
            for locks in [0, 5] {
                let play: StarlightSurveyorsPlay = try T.locked(level, locks: locks)
                let base: Snapshot = T.snapshot(play, f: 1)
                let turns: Preview = Preview.of([.turn(.x, .up), .turn(.x, .up), .zoom(.up)], play: play)
                let lock: Preview = Preview.of([.turn(.z, .down), .lock], play: play)
                for orbit in Orbit.corners {
                    snapshots.append(base.orbiting(orbit).grabbing(.x).previewing(turns).inspecting(.lens(0)))
                    snapshots.append(base.orbiting(orbit).grabbing(.z).previewing(lock).inspecting(.gimbal(.y)))
                    snapshots.append(base.orbiting(orbit).grabbing(.y).previewing(turns).inspecting(.star(1)))
                }
                snapshots.append(base.grabbing(.y).previewing(lock).inspecting(.checkpoint(locks)))
            }
        }
        for snapshot in snapshots {
            for tier in StarlightSurveyorsTier.all {
                let camera: StarlightSurveyorsViewCamera = snapshot.orbit.camera(aspect: 1)
                let instrument: Mesh = G.instrument(snapshot, tier: tier)
                let sprites: Mesh = G.sprites(snapshot, tier: tier, camera: camera)
                let glow: Mesh = G.glow(snapshot, tier: tier)
                #expect(instrument.positions.count < T.limits[tier.index], "\(tier.name)")
                #expect(sprites.positions.count <= T.spriteLimit && glow.positions.count <= T.glowLimit)
                #expect(Self.isFinite(instrument) && Self.isFinite(sprites) && Self.isFinite(glow), "\(tier.name)")
                #expect(G.fallback(snapshot).mesh.positions.count > 0)
            }
        }
    }
}
