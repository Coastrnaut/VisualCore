// ErosionPainterViewOrbitTests — feature 524 (R02-G23-04) T-R02G2304-002 (FR-R02G2304-002, 003, 005, 006, 008, 013,
// 014; SC-R02G2304-003, 004, 006; clarifications Q2–Q5; research R4, R5, R6, R7). The view orbit, the presentation
// state of the snapshot and the adapter, and the previews: the orbit clamped to yaw ±60° and pitch −20° … +35°, the
// authored orbit's camera equal to R02-G23-03's bit for bit, every orbit camera within bounds holding the authored box
// (board with its relief, clouds at z 1.42, gauge, pips, actions bars) inside the view with a margin of at least 5 % at
// every aspect 0.4 … 2.5 and its backdrop filling the view; 200 seeded previews on certified levels (single changes and
// clear-then-rain pairs) equal to what the kernel's own play makes of the actions sent in turn (the report of the
// changed arrangement, or the first refusal) through `previewReport(_:)`, the adapter's preview and the snapshot's, with
// the budget refusal of a pair with one action left; the digest, `==` and the payload unchanged by previews,
// inspection, orbit and tool; the presentation state back to its defaults at an opening, `level.next`, reset and
// restore; the ghost streaks dashed (two marked water dashes per previewed streak, one on an outlet half), nothing
// ghostly for a refused preview, the inspection ring, and the ghost and ring geometry finite and inside the box within
// the vertex budgets on the 16 × 16 extreme. Host-run (`swift test`); explicit types, plain loops (CI type-check rule).
// Seed 2_524. Feature 525 (R02-G23-05) T-R02G2305-004 (clarification Q5): schema 2, and `level.next` needs the next
// level open, so the presentation test first wins the opening level's certified plan and the run (an unwon level opens
// nothing). Feature 527 (R02-G23-07) T-R02G2307-003 (clarification Q5): schema 3 (the presentation state stays out
// of the schema-3 payload and the v3 digest).
import Foundation
@testable import ErosionPainterCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation

/// The id of the experience.
private let orbitCoreID: ExperienceID = ExperienceID(rawValue: ErosionPainterExperienceCore.experienceID)!

/// The digest of `core` as the engine writes it.
private func orbitDigest(of core: ErosionPainterExperienceCore) throws -> String {
    var builder: DigestBuilder = DigestBuilder(domain: orbitCoreID.rawValue)
    try core.writeDigest(into: &builder)
    return builder.finish().hex
}

@Suite struct ErosionPainterViewOrbitTests {
    typealias Core = ErosionPainterExperienceCore
    typealias Cell = ErosionPainterCell
    typealias Orbit = ErosionPainterViewOrbit
    typealias G = ErosionPainterSceneGeometry
    typealias Preview = ErosionPainterPreview
    typealias Snapshot = ErosionPainterSceneSnapshot
    typealias Action = ErosionPainterAction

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

    /// The control and values of an arrangement action or the run.
    static func control(_ action: Action) -> (id: String, values: [Double]) {
        switch action {
        case .raise(let c): return ("cell.raise", [Double(c.column), Double(c.row)])
        case .lower(let c): return ("cell.lower", [Double(c.column), Double(c.row)])
        case .spillway(let c): return ("cell.spillway", [Double(c.column), Double(c.row)])
        case .rain(let c): return ("cell.rain", [Double(c.column), Double(c.row)])
        case .clearRain(let c): return ("cell.clear", [Double(c.column), Double(c.row)])
        case .run: return ("erosion.run", [])
        }
    }

    /// `core` after `id` with `values` (accepted or not); whether it was accepted.
    static func applied(_ core: inout Core, _ id: String, _ values: [Double] = []) -> Bool {
        core.apply(ExperienceAction(control: id, values: values, step: 0)).isAccepted
    }

    /// What the kernel's own play makes of `actions` sent one after the other: the report after applying them all to
    /// a copy, or the first refusal.
    static func kernel(_ play: ErosionPainterPlay, _ actions: [Action]) -> Result<ErosionPainterReport,
                                                                                    ErosionPainterError> {
        var copy: ErosionPainterPlay = play
        for action in actions {
            do throws(ErosionPainterError) {
                try copy.apply(action, expecting: copy.fingerprint)
            } catch {
                return .failure(error)
            }
        }
        return .success(copy.report)
    }

    /// A cell of `level` from `random`: mostly an editable cell or a rain site as `preferred` asks, sometimes any cell
    /// on the board, rarely one off it.
    static func someCell(_ random: inout SeededRandom, _ level: ErosionPainterLevel, preferred: [Cell]) -> Cell {
        let roll: Int = random.int(0...9)
        if roll < 6, !preferred.isEmpty { return preferred[random.int(0...(preferred.count - 1))] }
        if roll == 9 {
            return Cell(column: random.int(-2...(level.width + 1)), row: random.int(-2...(level.height + 1)))
        }
        return Cell(column: random.int(0...(level.width - 1)), row: random.int(0...(level.height - 1)))
    }

    /// The rain sites of `level`: its declared sites, else every cell on the board.
    static func sites(_ level: ErosionPainterLevel) -> [Cell] {
        if let declared = level.rainSites { return declared }
        var cells: [Cell] = []
        for row in 0..<level.height {
            for column in 0..<level.width { cells.append(Cell(column: column, row: row)) }
        }
        return cells
    }

    /// A random preview of `play`: one terrain change, one rain, one clear, or a clear then a rain (the cloud drag).
    static func randomActions(_ random: inout SeededRandom, play: ErosionPainterPlay) -> [Action] {
        let level: ErosionPainterLevel = play.level
        let sites: [Cell] = Self.sites(level)
        let placed: [Cell] = play.arrangement.clouds
        func source(_ random: inout SeededRandom) -> Cell {
            if !placed.isEmpty, random.int(0...3) > 0 { return placed[random.int(0...(placed.count - 1))] }
            return someCell(&random, level, preferred: sites)
        }
        switch random.int(0...6) {
        case 0: return [.raise(someCell(&random, level, preferred: level.editable))]
        case 1: return [.lower(someCell(&random, level, preferred: level.editable))]
        case 2: return [.spillway(someCell(&random, level, preferred: level.editable))]
        case 3: return [.rain(someCell(&random, level, preferred: sites))]
        case 4: return [.clearRain(source(&random))]
        default: return [.clearRain(source(&random)), .rain(someCell(&random, level, preferred: sites))]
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
        let basis = G.viewBasis(G.camera(aspect: 1))
        #expect(G.length(basis.forward - G.viewBasis().forward) < 1e-9)
    }

    @Test func everyOrbitKeepsTheSceneInsideWithFivePercent() throws {
        var points: [SIMD3<Double>] = []
        for index in 0..<8 { points.append(G.corner(index)) }
        // Board corners at the height cap, clouds at their altitude, the gauge plate, the pips and the actions bars.
        let named: [SIMD3<Double>] = [SIMD3(-0.95, -0.9, 1.3), SIMD3(0.95, 1.0, 1.3), SIMD3(-0.95, 1.0, 0),
                                      SIMD3(0.95, -0.9, 0), SIMD3(-0.7125, 0.7625, 1.5), SIMD3(0.7125, -0.6625, 1.5),
                                      SIMD3(-0.95, -1.165, 0), SIMD3(0.95, -1.075, 0), SIMD3(0, -1.24, 0),
                                      SIMD3(-0.95, -1.3575, 0), SIMD3(0.95, -1.3225, 0)]
        points.append(contentsOf: named)
        var cameras: Int = 0
        for orbit in Self.orbits() + Orbit.corners {
            for aspect in Self.aspects {
                let camera: ErosionPainterCamera = orbit.camera(aspect: aspect)
                cameras += 1
                #expect(camera.fovY.isFinite && camera.fovY > 0 && camera.near > 0 && camera.far > camera.near)
                #expect(camera.target == G.lookAt && camera.aspect == aspect)
                for point in points {
                    let v: SIMD2<Double> = try #require(G.project(point, camera: camera))
                    #expect(v.x >= 0.05 && v.x <= 0.95 && v.y >= 0.05 && v.y <= 0.95,
                            "orbit \(orbit) aspect \(aspect) point \(point) at \(v)")
                }
                let d: SIMD3<Double> = camera.eye - camera.target
                #expect(G.dot(d, d).squareRoot() >= G.authoredDistance - 1e-9)
            }
        }
        #expect(cameras == 203)
        for aspect in [Double.nan, 0, -3, Double.infinity] {
            let camera: ErosionPainterCamera = Orbit.corners[3].camera(aspect: aspect)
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
                let camera: ErosionPainterCamera = orbit.camera(aspect: aspect)
                var low: SIMD2<Double> = SIMD2(Double.infinity, Double.infinity)
                var high: SIMD2<Double> = SIMD2(-Double.infinity, -Double.infinity)
                for corner in quad {
                    let v: SIMD2<Double> = try #require(G.project(corner, camera: camera))
                    low = SIMD2(min(low.x, v.x), min(low.y, v.y))
                    high = SIMD2(max(high.x, v.x), max(high.y, v.y))
                }
                #expect(low.x <= 0 && low.y <= 0 && high.x >= 1 && high.y >= 1, "orbit \(orbit) aspect \(aspect)")
            }
            let snapshot: Snapshot = core.snapshotForRendering.orbiting(orbit)
            #expect(G.paintOrder(snapshot)[0].centre == frame.centre)
            for tier in ErosionPainterTier.all {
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
        var pairs: Int = 0
        var refused: Set<String> = []
        for index in 0..<200 {
            let slot: Int = random.int(0...(cores.count - 1))
            var core: Core = cores[slot]
            if index % 40 == 39 {
                // A play that is not being played: the run ends it, so every change is refused with the stage.
                _ = Self.applied(&core, "erosion.run")
            }
            let actions: [Action] = Self.randomActions(&random, play: core.play)
            if actions.count == 2 { pairs += 1 }
            let expected: Result<ErosionPainterReport, ErosionPainterError> = Self.kernel(core.play, actions)
            let before: String = try orbitDigest(of: core)
            #expect(core.previewReport(actions) == expected, "case \(index) \(actions)")
            var shown: Core = core
            shown.setPreview(actions)
            let preview: Preview = try #require(shown.preview)
            #expect(preview == Preview.of(actions, level: core.play.level, arrangement: core.play.arrangement,
                                          stage: core.play.stage, actionsLeft: core.play.actionsLeft))
            #expect(preview.actions == actions)
            switch expected {
            case .success(let report):
                accepted += 1
                #expect(preview.report == report && preview.wins == report.wins && preview.failure == report.failure)
                #expect(preview.refusal == nil && preview.arrangement != nil)
            case .failure(let error):
                refused.insert(error.reasonCode)
                #expect(preview.refusal == error && preview.report == nil && preview.wins == nil)
            }
            #expect(shown.snapshot(time: 1).preview == preview)
            #expect(core.snapshot(time: 1).previewing(actions).preview == preview)
            let shownDigest: String = try orbitDigest(of: shown)
            #expect(shown == core && shownDigest == before)
            #expect(try shown.snapshotPayload() == core.snapshotPayload())
            // Advance the explored state: send the actions when the kernel accepts them (often), or undo / reset.
            if index % 40 == 39 {
                var back: Core = core
                if !Self.applied(&back, "play.undo") { back.reset() }
                cores[slot] = back
            } else if case .success = expected, random.int(0...3) > 0 {
                for action in actions {
                    let issued: (id: String, values: [Double]) = Self.control(action)
                    #expect(Self.applied(&core, issued.id, issued.values))
                }
                #expect(core.play.report == (try? expected.get()))
                cores[slot] = core.play.actionsLeft == 0 ? try Core.opening(number: core.levelNumber) : core
            }
        }
        #expect(accepted >= 40 && pairs >= 30)
        #expect(refused.contains("r02-g23.action") && refused.contains("r02-g23.stage"))
    }

    @Test func aPairNeedsTwoActionsAndARunIsRefusedByTheChangeRule() throws {
        let opening: Core = try Core.opening(number: 1)
        #expect(opening.previewReport([.run]) == .failure(.action("run")))
        #expect(opening.previewReport([]) == .success(opening.play.report))
        // Place a cloud, then spend actions until one is left: the pair is refused for the budget, as the kernel
        // refuses its rain; the clear alone is still accepted.
        let level: ErosionPainterLevel = opening.play.level
        var core: Core = opening
        var placed: Cell? = nil
        for site in Self.sites(level) where placed == nil {
            if Self.applied(&core, "cell.rain", [Double(site.column), Double(site.row)]) { placed = site }
        }
        let source: Cell = try #require(placed)
        var other: Cell? = nil
        for site in Self.sites(level) where other == nil && site != source {
            if case .success = core.previewReport([.clearRain(source), .rain(site)]) { other = site }
        }
        let target: Cell = try #require(other)
        while core.play.actionsLeft > 1 {
            var spent: Bool = false
            for cell in level.editable where !spent {
                for id in ["cell.raise", "cell.lower"] where !spent {
                    spent = Self.applied(&core, id, [Double(cell.column), Double(cell.row)])
                }
            }
            if !spent {
                // No terrain change left: place and clear another cloud instead.
                for site in Self.sites(level) where !spent && site != source && site != target {
                    spent = Self.applied(&core, "cell.rain", [Double(site.column), Double(site.row)])
                }
            }
            try #require(spent)
        }
        let pair: [Action] = [.clearRain(source), .rain(target)]
        if core.play.arrangement.clouds.contains(source) {
            #expect(core.previewReport(pair) == .failure(.budget))
            #expect(core.previewReport(pair) == Self.kernel(core.play, pair))
            #expect(core.previewReport([.clearRain(source)]) == Self.kernel(core.play, [.clearRain(source)]))
            if case .failure = core.previewReport([.clearRain(source)]) { Issue.record("the clear alone is refused") }
        }
        var empty: Core = core
        var rounds: Int = 0
        while empty.play.actionsLeft > 0 && rounds < 30 {
            rounds += 1
            let toggled: Bool = Self.applied(&empty, "cell.clear", [Double(source.column), Double(source.row)])
                || Self.applied(&empty, "cell.rain", [Double(source.column), Double(source.row)])
            try #require(toggled)
        }
        #expect(empty.play.actionsLeft == 0)
        let single: [Action] = empty.play.arrangement.clouds.contains(source) ? [.clearRain(source)] : [.rain(source)]
        #expect(empty.previewReport(single) == .failure(.budget))
        #expect(empty.previewReport(single) == Self.kernel(empty.play, single))
    }

    // MARK: Presentation state

    @Test func presentationStateNeverChangesTheDigest() throws {
        let core: Core = try Core.opening(number: 2)
        let digest: String = try orbitDigest(of: core)
        let payload: Data = try core.snapshotPayload()
        let cell: Cell = core.play.level.editable.first ?? Cell(column: 0, row: 0)
        var shown: Core = core
        shown.setTool(.spillway)
        shown.inspect(cell)
        shown.setOrbit(Orbit(yaw: 9, pitch: -9))
        shown.setPreview([.raise(cell)])
        #expect(shown.tool == .spillway && shown.inspected == cell)
        #expect(shown.orbit == Orbit(yaw: Orbit.yawRange.upperBound, pitch: Orbit.pitchRange.lowerBound))
        #expect(shown.preview != nil)
        let shownDigest: String = try orbitDigest(of: shown)
        let shownPayload: Data = try shown.snapshotPayload()
        #expect(shown == core && shownDigest == digest && shownPayload == payload)
        let snapshot: Snapshot = shown.snapshot(time: 0)
        #expect(snapshot.tool == .spillway && snapshot.inspected == cell)
        #expect(snapshot.orbit == shown.orbit && snapshot.preview == shown.preview)
        #expect(Core.schemaVersion == 3)
        shown.inspect(Cell(column: -1, row: 0))
        #expect(shown.inspected == nil)
        shown.resetView()
        #expect(shown.orbit == .authored)
        shown.clearPreview()
        #expect(shown.preview == nil)
        #expect(ErosionPainterTool.allCases == [.raise, .lower, .spillway, .rain])
        let controls: [String] = ErosionPainterTool.allCases.map { $0.controlID }
        #expect(controls == ["cell.raise", "cell.lower", "cell.spillway", "cell.rain"])
        let c: Cell = Cell(column: 1, row: 2)
        #expect(ErosionPainterTool.raise.action(c) == .raise(c) && ErosionPainterTool.lower.action(c) == .lower(c))
        #expect(ErosionPainterTool.spillway.action(c) == .spillway(c) && ErosionPainterTool.rain.action(c) == .rain(c))
        #expect(ErosionPainterTool.raise.isTerrain && !ErosionPainterTool.rain.isTerrain)
        // The snapshot's own presentation helpers change nothing else.
        let plain: Snapshot = core.snapshotForRendering
        let dressed: Snapshot = plain.choosing(.rain).inspecting(cell).orbiting(Orbit(yaw: 0.2, pitch: 0.1))
            .previewing([.raise(cell)]).clearingPreview()
        #expect(dressed.shownHeights == plain.shownHeights && dressed.report == plain.report)
        #expect(dressed.choosing(.raise).inspecting(nil).orbiting(.authored) == plain)
    }

    /// `core` with every presentation state away from its default.
    static func dressed(_ core: Core) -> Core {
        var shown: Core = core
        let cell: Cell = core.play.level.editable.first ?? Cell(column: 0, row: 0)
        shown.setTool(.lower)
        shown.inspect(cell)
        shown.setOrbit(Orbit(yaw: 0.3, pitch: 0.2))
        shown.setPreview([.raise(cell)])
        return shown
    }

    /// Whether every presentation state of `core` is at its default.
    static func isPlain(_ core: Core) -> Bool {
        core.tool == .raise && core.preview == nil && core.inspected == nil && core.orbit == .authored
    }

    @Test func presentationStateReturnsToItsDefaults() throws {
        let opening: Core = try Core.opening(number: 3)
        #expect(Self.isPlain(opening))
        // Feature 525: `level.next` needs level 4 open, so level 3 is first won (its certified plan and the run).
        var won: Core = opening
        for action in opening.certifiedPlan + [.run] {
            let scripted: ScriptedAction = Core.scripted(action)
            #expect(Self.applied(&won, scripted.control, scripted.values))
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
        #expect(Self.isPlain(restored) && restored.shownEpoch == restored.play.report.epochs.count)
        // An accepted action clears the preview only; erosion.show and a refusal keep it.
        var kept: Core = Self.dressed(opening)
        #expect(Self.applied(&kept, "erosion.show", [0]))
        #expect(kept.preview != nil && kept.shownEpoch == 0)
        var moved: Core = Self.dressed(opening)
        var changed: Bool = false
        for cell in opening.play.level.editable where !changed {
            for id in ["cell.raise", "cell.lower", "cell.spillway"] where !changed {
                changed = Self.applied(&moved, id, [Double(cell.column), Double(cell.row)])
            }
        }
        for site in Self.sites(opening.play.level) where !changed {
            changed = Self.applied(&moved, "cell.rain", [Double(site.column), Double(site.row)])
        }
        #expect(changed)
        #expect(moved.preview == nil && moved.tool == .lower && moved.inspected != nil && moved.orbit != .authored)
        var refusedCore: Core = Self.dressed(opening)
        let previewBefore: Preview? = refusedCore.preview
        #expect(!Self.applied(&refusedCore, "play.redo"))
        #expect(refusedCore.preview == previewBefore)
    }

    // MARK: Ghosts and inspection

    /// The vertices of `mesh` carrying the ghost mark (a water ribbon with a_normal.y ``G/ghostMark``).
    static func ghostVertices(_ mesh: Mesh) -> [Int] {
        var list: [Int] = []
        for k in mesh.positions.indices {
            let material: ErosionPainterMaterial = ErosionPainterMaterial.decode(mesh.uvs[k].x).material
            if material == .water && mesh.normals[k].y == G.ghostMark { list.append(k) }
        }
        return list
    }

    /// The vertices of `mesh` whose a_uv.x decodes to `material`.
    static func count(_ mesh: Mesh, _ material: ErosionPainterMaterial) -> Int {
        var total: Int = 0
        for uv in mesh.uvs where ErosionPainterMaterial.decode(uv.x).material == material { total += 1 }
        return total
    }

    /// The dashes `snapshot`'s ghost streaks are cut into.
    static func dashes(_ snapshot: Snapshot) -> Int {
        var total: Int = 0
        for streak in G.ghostStreaks(snapshot) { total += streak.outlet ? 1 : G.ghostDashes }
        return total
    }

    @Test func ghostStreaksAreDashedAndARefusedPreviewDrawsNothingGhostly() throws {
        let core: Core = try Core.opening(number: 1)
        let plain: Snapshot = core.snapshotForRendering
        let tier: ErosionPainterTier = ErosionPainterTier.of(0)
        let plainMesh: ErosionPainterColouredMesh = G.boardPart(plain, tier: tier)
        #expect(Self.ghostVertices(plainMesh.mesh).isEmpty)
        #expect(G.boardPart(plain.choosing(.rain), tier: tier) == plainMesh)
        var found: Bool = false
        var candidates: [[Action]] = []
        for cell in core.play.level.editable {
            candidates.append([.raise(cell)])
            candidates.append([.lower(cell)])
        }
        for site in Self.sites(core.play.level) { candidates.append([.rain(site)]) }
        for actions in candidates where !found {
            let snapshot: Snapshot = plain.previewing(actions)
            guard snapshot.preview?.report != nil, !G.ghostStreaks(snapshot).isEmpty else { continue }
            found = true
            let mesh: ErosionPainterColouredMesh = G.boardPart(snapshot, tier: tier)
            let ghosts: [Int] = Self.ghostVertices(mesh.mesh)
            #expect(ghosts.count == Self.dashes(snapshot) * 4, "\(ghosts.count) ghost vertices")
            #expect(mesh.mesh.positions.count == plainMesh.mesh.positions.count + ghosts.count)
            for k in ghosts {
                #expect(abs(mesh.mesh.normals[k].x) == 1 && mesh.mesh.normals[k].z == 0)
                #expect(mesh.mesh.uvs[k].y == 0 || mesh.mesh.uvs[k].y == 1)
            }
            for streak in G.ghostStreaks(snapshot) {
                let pieces: [(from: SIMD3<Double>, to: SIMD3<Double>)] = G.ghostDashSegments(
                    from: streak.from, to: streak.to, count: streak.outlet ? 1 : G.ghostDashes)
                #expect(pieces.count == (streak.outlet ? 1 : 2))
                #expect(pieces[0].from != streak.from && pieces[pieces.count - 1].to != streak.to)
                #expect(streak.from.z >= G.ghostLift + G.heightBase - 1e-12)
            }
            // The ghosts come right after the terrain: no ghost vertex is followed by a top vertex.
            let lastGhost: Int = ghosts.max() ?? 0
            var topAfter: Int = 0
            for k in mesh.mesh.positions.indices where k > lastGhost {
                if ErosionPainterMaterial.decode(mesh.mesh.uvs[k].x).material == .top { topAfter += 1 }
            }
            #expect(topAfter == 0)
        }
        #expect(found)
        let refusedSnapshot: Snapshot = plain.previewing([.clearRain(Cell(column: -1, row: 0))])
        #expect(refusedSnapshot.preview?.refusal == .action("clear rain"))
        #expect(G.boardPart(refusedSnapshot, tier: tier) == plainMesh)
        #expect(G.paintOrder(refusedSnapshot) == G.paintOrder(plain))
    }

    @Test func theInspectedCellIsRinged() throws {
        let core: Core = try Core.opening(number: 1)
        let plain: Snapshot = core.snapshotForRendering
        let tier: ErosionPainterTier = ErosionPainterTier.of(2)
        let plainMesh: Mesh = G.board(plain, tier: tier)
        let level: ErosionPainterLevel = core.play.level
        let cell: Cell = Cell(column: level.width - 1, row: 0)
        let ringed: Snapshot = plain.inspecting(cell)
        #expect(ringed.inspected == cell)
        let mesh: Mesh = G.board(ringed, tier: tier)
        #expect(Self.count(mesh, .pipHollow) == Self.count(plainMesh, .pipHollow) + 4)
        #expect(mesh.positions.count == plainMesh.positions.count + 4)
        let top: SIMD3<Double> = G.topCentre(cell, ringed)
        let half: Double = G.inspectRing * ringed.fitScale
        var corners: Int = 0
        for k in mesh.positions.indices where ErosionPainterMaterial.decode(mesh.uvs[k].x).material == .pipHollow {
            let p: Vec3 = mesh.positions[k]
            if abs(abs(p.x - top.x) - half) < 1e-9 && abs(abs(p.y - top.y) - half) < 1e-9
                && abs(p.z - (top.z + G.inspectLift)) < 1e-12 {
                corners += 1
            }
        }
        #expect(corners == 4)
        #expect(plain.inspecting(Cell(column: level.width, row: 0)).inspected == nil)
        #expect(G.board(plain.inspecting(nil), tier: tier) == plainMesh)
    }

    @Test func ghostAndRingGeometryIsFiniteInsideTheBoxAndWithinTheBudgets() throws {
        typealias T = ErosionPainterSceneGeometryTests
        // The 16 × 16 extreme with every cell streaming previewed as its own report, inspected at a corner.
        let large: Snapshot = try T.large()
        let preview: Preview = Preview(actions: [],
                                       outcome: .accepted(arrangement: large.arrangement, report: large.report))
        var checked: Int = 0
        for orbit in [Orbit.authored] + Orbit.corners {
            let dressed: Snapshot = large.presenting(tool: .rain, preview: preview,
                                                     inspected: Cell(column: 15, row: 0), orbit: orbit)
            #expect(G.ghostStreaks(dressed).count == 256)
            for tier in ErosionPainterTier.all {
                let mesh: Mesh = G.board(dressed, tier: tier)
                #expect(mesh.positions.count <= T.limits[tier.index], "\(tier.name) \(mesh.positions.count)")
                let ghosts: [Int] = Self.ghostVertices(mesh)
                #expect(ghosts.count == Self.dashes(dressed) * 4)
                for k in ghosts {
                    let p: Vec3 = mesh.positions[k]
                    #expect(p.x.isFinite && p.y.isFinite && p.z.isFinite && T.inBox(SIMD3(p.x, p.y, p.z)))
                }
                for k in mesh.positions.indices
                where ErosionPainterMaterial.decode(mesh.uvs[k].x).material != .backdrop {
                    let p: Vec3 = mesh.positions[k]
                    #expect(T.inBox(SIMD3(p.x, p.y, p.z)))
                }
                checked += 1
            }
        }
        #expect(checked == 15)
        // Seeded snapshots with their own reports previewed and a seeded cell inspected stay finite and bounded.
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        for _ in 0..<6 {
            let snapshot: Snapshot = try T.seeded(&random)
            let own: Preview = Preview(actions: [],
                                       outcome: .accepted(arrangement: snapshot.arrangement, report: snapshot.report))
            let cell: Cell = Cell(column: random.int(0...(snapshot.level.width - 1)),
                                  row: random.int(0...(snapshot.level.height - 1)))
            let dressed: Snapshot = snapshot.presenting(tool: .raise, preview: own, inspected: cell,
                                                        orbit: Orbit(yaw: 0.4, pitch: 0.3))
            let mesh: Mesh = G.board(dressed, tier: ErosionPainterTier.of(0))
            for k in mesh.positions.indices {
                let p: Vec3 = mesh.positions[k]
                #expect(p.x.isFinite && p.y.isFinite && p.z.isFinite)
                if ErosionPainterMaterial.decode(mesh.uvs[k].x).material != .backdrop {
                    #expect(T.inBox(SIMD3(p.x, p.y, p.z)))
                }
            }
        }
    }
}
