// BesselFountainFirstViewTests — feature R03-G07-07 T-R03G0707-019 (agent E) (research D1, D11; SC-R03G0707-008;
// FR-R03G0707-009; US5; spec clarifications 2 and 4; contracts `BesselFountainInputMap.crownDirection` and
// `crownAccessibilityValue`). Host tests of the first view of `BesselFountainInteraction` and of the direction clause
// of the crown accessibility values, modelled on GradientLocksmithFirstViewTests (R03-G06-07).
//
// Checked:
//   - firstViewKeepsEveryControlInside: on all 100 curriculum levels (start setting, tier 0) at a 390 × 844 portrait
//     and an 844 × 390 landscape viewport, the controller built with aspect w ÷ h projects, from the start snapshot's
//     records (clarification 4): every crown's sleeve at mid-height (y of (low + high) ÷ 2) at its ring radius in the
//     four directions θ = 0, π/2, π, 3π/2 (the axis point for a crown on ring 0), the top centre of every emitter's
//     plinth (the slot centre at the plinth height of its kind) and the top centre of every pump tile (used tiles
//     0.40 tall, the rest 0.12), at least 22 points inside every edge of the viewport; its camera shares target,
//     distance, yaw, pitch and field of view bit for bit with `SphereFraming.authoredCamera(centre:radius:aspect:)`;
//     `PROBE first-view <passed>/200` counts the level-viewport pairs that pass.
//   - squareViewKeepsTheAuthoredCamera: on bf-001, bf-021, bf-041, bf-061 and bf-081 the camera at aspect 1 and at
//     the default aspect equals `SphereFraming.camera(orbit: BoundedOrbit(limits: orbitLimits(centre:radius:)),
//     radius:)` bit for bit, and its target, distance, yaw, pitch and field of view equal
//     `SphereFraming.authoredCamera(centre:radius:)`'s bit for bit (only near and far may differ by design).
//   - resetViewReturnsToTheFirstView: on bf-021 and bf-081 in portrait and landscape an orbit drag from an empty point
//     moves the camera; the reset-view command reports the change, sends nothing and returns exactly to the first
//     view.
//   - crownValuesCarryTheDirection: on bf-002 at its start, every crown element's value is the crown's tap reading
//     (`crownValue`, unchanged from R03-G07-06: it ends ", reached" or ", not reached") followed, for an unmet crown,
//     by ", raise by <d>" (d = low − height) or ", lower by <d>" (d = height − high), d in units ÷ 1,024 with two
//     decimals, computed here from `BesselFountainBasin.judge` (clarification 2); a reached crown carries none. At
//     the curriculum target every crown is reached and carries no clause.
//
// Every call of the controller and input map goes through `API` below, so names are aligned in one place. The
// geometry comes from the compiler's public placement functions and the snapshot's records; only the pump tile
// heights are read through `@testable`. Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
import BesselFountainCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import BesselFountainScene

@Suite struct BesselFountainFirstViewTests {
    typealias Level = BesselFountainLevel
    typealias Snapshot = FountainSceneSnapshot
    typealias Interaction = BesselFountainInteraction
    typealias State = BesselFountainState
    typealias Output = FountainInteractionOutput
    typealias Entry = FountainCurriculumEntry
    typealias Compiler = BesselFountainSceneCompiler

    /// The portrait and landscape viewports of SC-008, points.
    static let portrait: Vec2 = Vec2(390, 844)
    static let landscape: Vec2 = Vec2(844, 390)
    /// The touch radius a control point keeps from every edge (clarification 4), points.
    static let edgeMargin: Double = 22
    /// The levels of the square-view check, and of the reset check.
    static let squareLevels: [String] = ["bf-001", "bf-021", "bf-041", "bf-061", "bf-081"]
    static let resetLevels: [String] = ["bf-021", "bf-081"]
    /// The level of the direction clause (clarification 2).
    static let directionLevel: String = "bf-002"
    /// Height units per spoken unit.
    static let unitsPerSpoken: Double = 1024

    /// A missing level or fixture precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: API (the lead aligns names here)

    enum API {
        /// The controller of `level` at the first view of a view of aspect `aspect`.
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            BesselFountainInteraction(level: level, snapshot: snapshot, settings: .standard, aspect: aspect)
        }

        /// The R03-G07-06 controller (aspect defaulted).
        static func defaultInteraction(level: Level, snapshot: Snapshot) -> Interaction {
            BesselFountainInteraction(level: level, snapshot: snapshot)
        }

        static func resetView(_ interaction: inout Interaction, state: State, tick: Int) -> Output {
            interaction.command(.resetView, state: state, tick: tick)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, state: State, tick: Int) -> Output {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state, tick: tick)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level) -> FountainPick {
            BesselFountainPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                       level: level, touchRadius: BesselFountainFirstViewTests.edgeMargin)
        }

        static func crownValue(_ crown: Int, level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.crownValue(crown, level: level, setting: setting)
        }

        static func crownDirection(_ crown: Int, level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.crownDirection(crown, level: level, setting: setting)
        }

        static func crownAccessibilityValue(_ crown: Int, level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.crownAccessibilityValue(crown, level: level, setting: setting)
        }

        static func controls(level: Level, state: State) -> [ObjectControl] {
            BesselFountainInputMap.controls(level: level, state: state)
        }

        static var crownElementBase: Int { BesselFountainPicking.crownElementBase }
        static var usedTileHeight: Double { Compiler.usedTileHeight }
        static var unusedTileHeight: Double { Compiler.unusedTileHeight }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = loadCatalog()

    static func loadCatalog() -> Result<FountainCurriculum, FountainCurriculumError> {
        do {
            return .success(try FountainCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: FountainCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The snapshot of `level` at its start setting, tier 0.
    static func startSnapshot(_ level: Level) throws -> Snapshot {
        try Compiler.compile(level, setting: level.startSetting, tier: 0)
    }

    /// A playing state of `level` at `setting` (no move spent).
    static func state(_ level: Level, setting: FountainSetting) -> State {
        State(levelFingerprint: level.fingerprint, setting: setting, movesSpent: 0, lastTick: 0, status: .playing)
    }

    // MARK: Geometry (clarification 4, from the snapshot's records and the compiler's placement)

    /// The named points of clarification 4: every crown's four mid-height sleeve points (one axis point on ring 0),
    /// every emitter plinth's top centre, then every pump tile's top centre.
    static func firstViewPoints(_ level: Level, snapshot: Snapshot) -> [(name: String, world: Vec3)] {
        var points: [(name: String, world: Vec3)] = []
        for record in snapshot.crowns {
            let radius: Double = Compiler.ringRadius(record.ring)
            let y: Double = (Compiler.worldHeight(record.low) + Compiler.worldHeight(record.high)) / 2
            if record.ring == 0 {
                points.append(("crown \(record.crown) axis", Vec3(0, y, 0)))
                continue
            }
            for quarter in 0..<4 {
                let theta: Double = Double(quarter) * Double.pi / 2
                points.append(("crown \(record.crown) θ\(quarter)",
                               Vec3(radius * sin(theta), y, -radius * cos(theta))))
            }
        }
        for slot in 0..<level.slots.count {
            let centre: Vec3 = Compiler.slotCentre(slot)
            let top: Double = Compiler.plinthHeight(level.slots[slot].kind)
            points.append(("plinth \(slot)", Vec3(centre.x, top, centre.z)))
        }
        for tile in 0..<snapshot.pump {
            let centre: Vec3 = Compiler.pumpTileCentre(tile, pump: snapshot.pump)
            let top: Double = tile < snapshot.pumpUsed ? API.usedTileHeight : API.unusedTileHeight
            points.append(("pump tile \(tile)", Vec3(centre.x, top, centre.z)))
        }
        return points
    }

    /// The screen point of `world` through `camera` in `viewport`, or nil behind the camera.
    static func screen(_ world: Vec3, _ camera: OrbitCamera, _ viewport: Vec2) -> Vec2? {
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        return ScreenProjection.project(world, viewProjection: viewProjection, viewport: viewport)?.point
    }

    /// Whether `point` lies at least `margin` inside every edge of `viewport`.
    static func inside(_ point: Vec2, _ viewport: Vec2, margin: Double) -> Bool {
        point.x >= margin && point.x <= viewport.x - margin && point.y >= margin && point.y <= viewport.y - margin
    }

    /// Whether two cameras share target, distance, yaw, pitch and field of view bit for bit.
    static func sameView(_ a: OrbitCamera, _ b: OrbitCamera) -> Bool {
        a.target == b.target && a.distance == b.distance && a.yaw == b.yaw && a.pitch == b.pitch && a.fovY == b.fovY
    }

    /// The first point of a 14 × 24 lattice (30 points from the edges) that the picker names empty.
    static func emptyPoint(_ level: Level, snapshot: Snapshot, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let pickables: [Pickable] = BesselFountainPicking.pickables(snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 23
        for row in 0..<24 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: FountainPick = API.pick(at: p, viewport: viewport, camera: camera, pickables: pickables,
                                                 level: level)
                if case .none = hit { return p }
            }
        }
        return nil
    }

    /// An orbit drag of 96 points along screen +x (or −x when that leaves the view) from an empty point, in 8 moved
    /// events 0.02 s apart from time `start`.
    static func drag(_ interaction: inout Interaction, level: Level, snapshot: Snapshot, state: State,
                     viewport: Vec2, start: Double) throws {
        guard let from = emptyPoint(level, snapshot: snapshot, camera: interaction.camera, viewport: viewport) else {
            throw FixtureError.missing("\(level.id): no empty point for the drag")
        }
        let step: Double = from.x + 96 <= viewport.x - 10 ? 12 : -12
        var time: Double = start
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .began, location: from, timestamp: time),
                       viewport: viewport, snapshot: snapshot, state: state, tick: 1)
        for k in 1...8 {
            time += 0.02
            let p: Vec2 = from + Vec2(step * Double(k), 0)
            _ = API.handle(&interaction, PointerEvent(id: 1, phase: .moved, location: p, timestamp: time),
                           viewport: viewport, snapshot: snapshot, state: state, tick: 1)
        }
        time += 0.02
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .ended, location: from + Vec2(step * 8, 0),
                                                  timestamp: time),
                       viewport: viewport, snapshot: snapshot, state: state, tick: 1)
    }

    // MARK: SC-008, clarification 4, research D1

    @Test func firstViewKeepsEveryControlInside() throws {
        let curriculum: FountainCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let viewports: [Vec2] = [Self.portrait, Self.landscape]
        var passed: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let points: [(name: String, world: Vec3)] = Self.firstViewPoints(level, snapshot: snapshot)
            #expect(!points.isEmpty, "\(level.id): points to check")
            for viewport in viewports {
                let aspect: Double = viewport.x / viewport.y
                let tag: String = "\(level.id) \(viewport.x)x\(viewport.y)"
                let camera: OrbitCamera = API.interaction(level: level, snapshot: snapshot, aspect: aspect).camera
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                         radius: snapshot.boundsRadius,
                                                                         aspect: aspect)
                var all: Bool = Self.sameView(camera, authored)
                #expect(all, "\(tag): the first view is the authored view")
                for point in points {
                    guard let p = Self.screen(point.world, camera, viewport) else {
                        all = false
                        Issue.record("\(tag): \(point.name) behind the camera")
                        continue
                    }
                    let ok: Bool = Self.inside(p, viewport, margin: Self.edgeMargin)
                    #expect(ok, "\(tag): \(point.name) at \(p)")
                    if !ok { all = false }
                }
                if all { passed += 1 }
            }
        }
        print("PROBE first-view \(passed)/200")
        #expect(passed == 200)
    }

    // MARK: Square and default views keep the R03-G07-04 camera bit for bit

    @Test func squareViewKeepsTheAuthoredCamera() throws {
        for id in Self.squareLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let limits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                                radius: snapshot.boundsRadius)
            let expected: OrbitCamera = SphereFraming.camera(orbit: BoundedOrbit(limits: limits),
                                                             radius: snapshot.boundsRadius)
            let square: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: 1)
            let plain: Interaction = API.defaultInteraction(level: level, snapshot: snapshot)
            #expect(square.camera == expected, "\(id): square camera")
            #expect(plain.camera == expected, "\(id): default-aspect camera")
            #expect(!square.orbit.isMoved, "\(id): starts at the authored view")
            let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                     radius: snapshot.boundsRadius)
            let camera: OrbitCamera = square.camera
            #expect(camera.target == authored.target, "\(id): target")
            #expect(camera.distance == authored.distance, "\(id): distance")
            #expect(camera.yaw == authored.yaw, "\(id): yaw")
            #expect(camera.pitch == authored.pitch, "\(id): pitch")
            #expect(camera.fovY == authored.fovY, "\(id): field of view")
            #expect(Self.sameView(camera, Compiler.camera(snapshot)), "\(id): stills camera")
        }
    }

    // MARK: US5: reset view returns to the first view

    @Test func resetViewReturnsToTheFirstView() throws {
        for id in Self.resetLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let state: State = Self.state(level, setting: level.startSetting)
            for viewport in [Self.portrait, Self.landscape] {
                let aspect: Double = viewport.x / viewport.y
                let tag: String = "\(id) \(viewport.x)x\(viewport.y)"
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                         radius: snapshot.boundsRadius,
                                                                         aspect: aspect)
                var interaction: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: aspect)
                let firstView: OrbitCamera = interaction.camera
                #expect(Self.sameView(firstView, authored), "\(tag): authored first view")
                try Self.drag(&interaction, level: level, snapshot: snapshot, state: state, viewport: viewport,
                              start: 1)
                #expect(interaction.orbit.isMoved, "\(tag): the drag orbits")
                #expect(interaction.camera != firstView, "\(tag): the camera moved")
                let reset: Output = API.resetView(&interaction, state: state, tick: 1)
                #expect(reset.cameraChanged, "\(tag): reset reports the change")
                #expect(reset.actions.isEmpty, "\(tag): reset sends no action")
                #expect(interaction.camera == firstView, "\(tag): back at the first view")
                #expect(!interaction.orbit.isMoved, "\(tag): unmoved after reset")
            }
        }
    }

    // MARK: Clarification 2, research D11: crown values carry the direction

    /// Units ÷ 1,024 with two decimals, locale-free (distances are never negative).
    static func spoken(_ units: Int) -> String {
        String(format: "%.2f", locale: nil, Double(units) / unitsPerSpoken)
    }

    /// The clause of clarification 2 for `crown` from the judgement: "raise by d" below the window, "lower by d"
    /// above it, "" when reached.
    static func clause(_ level: Level, _ crown: Int, judgement: FountainJudgement) -> String {
        let record: FountainCrown = level.crowns[crown]
        let state: FountainCrownState = judgement.crowns[crown]
        if state.passed { return "" }
        if state.height < record.low { return "raise by " + spoken(record.low - state.height) }
        if state.height > record.high { return "lower by " + spoken(state.height - record.high) }
        return ""
    }

    /// Checks every crown's reading, direction, accessibility value and element value at `setting`; returns how
    /// many crowns carry a clause.
    static func checkCrowns(_ level: Level, setting: FountainSetting, tag: String) -> Int {
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
        var elements: [Int: String] = [:]
        for control in API.controls(level: level, state: state(level, setting: setting)) {
            elements[control.id] = control.value
        }
        var carrying: Int = 0
        for crown in 0..<level.crowns.count {
            let name: String = "\(tag) crown \(crown)"
            let passed: Bool = judgement.crowns[crown].passed
            let reading: String = API.crownValue(crown, level: level, setting: setting)
            let tail: String = passed ? ", reached" : ", not reached"
            #expect(reading.hasSuffix(tail), "\(name): the tap reading keeps its R03-G07-06 form: \(reading)")
            #expect(reading.hasPrefix("Crown at ring \(level.crowns[crown].ring): needs "), "\(name): \(reading)")
            let expectedClause: String = clause(level, crown, judgement: judgement)
            let expected: String = expectedClause.isEmpty ? reading : reading + ", " + expectedClause
            #expect(API.crownDirection(crown, level: level, setting: setting) == expectedClause, "\(name): direction")
            #expect(API.crownAccessibilityValue(crown, level: level, setting: setting) == expected, "\(name): value")
            #expect(elements[API.crownElementBase + crown] == expected, "\(name): element value")
            if passed {
                #expect(expectedClause.isEmpty, "\(name): a reached crown carries no clause")
                #expect(!expected.contains("raise by") && !expected.contains("lower by"), "\(name): no clause")
            } else {
                #expect(!expectedClause.isEmpty, "\(name): an unmet crown carries a clause")
                carrying += 1
            }
        }
        return carrying
    }

    @Test func crownValuesCarryTheDirection() throws {
        let entry: Entry = try Self.entry(Self.directionLevel)
        let level: Level = entry.level
        let start: FountainSetting = level.startSetting
        let judgement: FountainJudgement = BesselFountainBasin.judge(level, setting: start)
        var below: Int = 0
        for crown in 0..<level.crowns.count where judgement.crowns[crown].height < level.crowns[crown].low {
            below += 1
        }
        #expect(below >= 1, "\(level.id): at least one crown below its window at the start")
        let carrying: Int = Self.checkCrowns(level, setting: start, tag: "\(level.id) start")
        #expect(carrying >= 1, "\(level.id): an unmet crown at the start carries a clause")
        var raised: Bool = false
        for crown in 0..<level.crowns.count
        where API.crownAccessibilityValue(crown, level: level, setting: start).contains(", not reached, raise by ") {
            raised = true
        }
        #expect(raised == (below >= 1), "\(level.id): the wording \", not reached, raise by <d>\"")

        // The curriculum target rises: every crown is reached, so no value carries a clause.
        #expect(BesselFountainBasin.judge(level, setting: entry.target).rises, "\(level.id): the target rises")
        let none: Int = Self.checkCrowns(level, setting: entry.target, tag: "\(level.id) target")
        #expect(none == 0, "\(level.id): reached crowns carry no clause")
    }
}
