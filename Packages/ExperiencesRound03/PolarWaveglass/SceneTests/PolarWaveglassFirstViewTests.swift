// PolarWaveglassFirstViewTests — feature R03-G09-07 T-R03G0907-019 (agent E) (SC-R03G0907-008; FR-R03G0907-009,
// FR-R03G0907-012; US4, US5; spec clarifications 2 and 4; research D1, D11; analyze amendment A1; contract
// `PolarWaveglassInputMap.gateHint`). Host tests of the first view of `PolarWaveglassInteraction` and of the gate
// element's hint, modelled on PhasePrismFirstViewTests (R03-G08-07).
//
// Checked:
//   - firstViewKeepsEveryControlInside: on all 100 curriculum levels (start setting, tier 0) at a 390 × 844 portrait
//     and an 844 × 390 landscape viewport, the controller built with aspect w ÷ h projects, at the places the
//     R03-G09-04 compiler gives them (clarification 4), the centre of every gate post (its spoke at the window's
//     middle radius, z `postZ` 0.14), every shard band (its sector's middle angle at the band's middle radius, z
//     `bandZ` + `bandZStep` · index) and every lens hub (`hubCentre` with the level's `reach`), at least 22 points
//     inside every edge of the viewport; its camera shares target, distance, yaw, pitch and field of view bit for bit
//     with `SphereFraming.authoredCamera(centre:radius:aspect:)`; `PROBE first-view <passed>/200` counts the
//     level-viewport pairs that pass (the planning probe's closest point was 52.4 points, research D1).
//   - squareViewKeepsTheAuthoredCamera: on pw-001, pw-021, pw-041, pw-061 and pw-081 the camera at aspect 1 and at
//     the default aspect equals `SphereFraming.camera(orbit: BoundedOrbit(limits: orbitLimits(centre:radius:)),
//     radius:)` bit for bit, and its target, distance, yaw, pitch and field of view equal both
//     `SphereFraming.authoredCamera(centre:radius:aspect: 1)`'s and `authoredCamera(centre:radius:)`'s bit for bit
//     (only near and far may differ by design), and the compiler's still camera's.
//   - resetViewReturnsToTheFirstView: on pw-021 and pw-081 in portrait and landscape an orbit drag from an empty point
//     moves the camera; the reset-view command reports the change, sends nothing and returns exactly to the first
//     view.
//   - gateHintNamesTheShortfall: pw-002 at its catalog contrast setting (the target, then the curriculum entry's
//     contrast move, judged `crestOutsideWindow:0,144`): gate 0's element has the hint "Lower the crest by d." with
//     d = 144 − hi (clarification 2, research D11). pw-001 at its catalog contrast setting (judged `gateMissed:0`):
//     gate 0's element has the one sentence D11 derives from its record, computed here from the record (no crest:
//     "Needs a crest on this spoke."; r < lo: "Raise the crest by lo − r."; r > hi: "Lower the crest by r − hi.")
//     and printed as `PROBE gate-hint pw-001 <text>` for the lead to pin (analyze A1). At the targets every gate
//     holds and has hint nil. Every gate element's hint equals `gateHint` and the D11 sentence, nil exactly when the
//     gate holds; its value equals `gateValue` and the R03-G09-06 text, rebuilt here from the record.
//
// Every call of the controller and input map goes through `API` below, so names are aligned in one place. The
// geometry comes from the compiler's placement functions and constants (`@testable`) and the level's records.
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
import Foundation
import PolarWaveglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PolarWaveglassScene

@Suite struct PolarWaveglassFirstViewTests {
    typealias Level = PolarWaveglassLevel
    typealias Snapshot = PolarSceneSnapshot
    typealias Setting = PolarSetting
    typealias Play = PolarWaveglassPlay
    typealias Interaction = PolarWaveglassInteraction
    typealias Output = PolarInteractionOutput
    typealias Entry = PolarCurriculumEntry
    typealias Compiler = PolarWaveglassSceneCompiler

    /// The portrait and landscape viewports of SC-008, points.
    static let portrait: Vec2 = Vec2(390, 844)
    static let landscape: Vec2 = Vec2(844, 390)
    /// The touch radius a control point keeps from every edge (clarification 4), points.
    static let edgeMargin: Double = 22
    /// The levels of the square-view check, and of the reset check.
    static let squareLevels: [String] = ["pw-001", "pw-021", "pw-041", "pw-061", "pw-081"]
    static let resetLevels: [String] = ["pw-021", "pw-081"]
    /// The crest-outside-window hint level, its catalog contrast judgement and the crest radius it names.
    static let lowerLevel: String = "pw-002"
    static let lowerJudgement: String = "crestOutsideWindow:0,144"
    static let lowerRadius: Int = 144
    /// The gate-missed hint level and its catalog contrast judgement.
    static let missedLevel: String = "pw-001"
    static let missedJudgement: String = "gateMissed:0"
    /// D11's sentence for a gate with no crest on its spoke.
    static let needsCrest: String = "Needs a crest on this spoke."
    /// The degrees of one spoke step and the degree sign (the R03-G09-06 readings).
    static let degreesPerSpoke: Int = 15
    static let degree: String = "\u{00B0}"

    /// A missing level or fixture precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: API (the lead aligns names here)

    enum API {
        /// The controller of `level` at the first view of a view of aspect `aspect`.
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            PolarWaveglassInteraction(level: level, snapshot: snapshot, settings: PolarInputSettings.standard,
                                      aspect: aspect)
        }

        /// The R03-G09-06 controller (aspect defaulted).
        static func defaultInteraction(level: Level, snapshot: Snapshot) -> Interaction {
            PolarWaveglassInteraction(level: level, snapshot: snapshot)
        }

        static func resetView(_ interaction: inout Interaction, play: Play, snapshot: Snapshot, tick: Int) -> Output {
            interaction.command(.resetView, play: play, snapshot: snapshot, tick: tick)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, play: Play, tick: Int) -> Output {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, play: play, tick: tick)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level, snapshot: Snapshot) -> PolarPick {
            PolarWaveglassPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                       level: level, snapshot: snapshot,
                                       touchRadius: PolarWaveglassFirstViewTests.edgeMargin)
        }

        static func pickables(_ snapshot: Snapshot, level: Level) -> [Pickable] {
            PolarWaveglassPicking.pickables(snapshot, level: level)
        }

        static func gateValue(_ gate: Int, snapshot: Snapshot) -> String {
            PolarWaveglassInputMap.gateValue(gate, snapshot: snapshot)
        }

        static func gateHint(_ gate: Int, snapshot: Snapshot) -> String? {
            PolarWaveglassInputMap.gateHint(gate, snapshot: snapshot)
        }

        static func gateReading(_ gate: Int, snapshot: Snapshot) -> String {
            PolarWaveglassInputMap.gateReading(gate, snapshot: snapshot)
        }

        static func controls(level: Level, play: Play, snapshot: Snapshot) -> [ObjectControl] {
            PolarWaveglassInputMap.controls(level: level, play: play, snapshot: snapshot)
        }

        static var gateElementBase: Int { PolarWaveglassPicking.gateBase }
        static var shardElementBase: Int { PolarWaveglassPicking.shardBase }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = loadCatalog()

    static func loadCatalog() -> Result<PolarCurriculum, PolarCurriculumError> {
        do {
            return .success(try PolarCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: PolarCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The snapshot of `level` at `setting`, tier 0.
    static func snapshot(_ level: Level, _ setting: Setting) throws -> Snapshot {
        do {
            return try Compiler.compile(level, setting: setting, tier: 0)
        } catch {
            throw FixtureError.missing("\(level.id): compile refused: \(error)")
        }
    }

    /// The snapshot of `level` at its start setting, tier 0.
    static func startSnapshot(_ level: Level) throws -> Snapshot {
        try snapshot(level, level.startSetting)
    }

    // MARK: Geometry (clarification 4, at the compiler's places)

    /// The named points of clarification 4: every gate post's centre, every shard band's centre and every lens hub.
    static func firstViewPoints(_ level: Level) -> [(name: String, world: Vec3)] {
        var points: [(name: String, world: Vec3)] = []
        let units: Double = Compiler.unitsPerWorld
        for index in 0..<level.gates.count {
            let gate: Level.Gate = level.gates[index]
            let middle: Double = Double(gate.lo + gate.hi) / (2 * units)
            points.append(("gate \(index)", Compiler.onSpoke(gate.spoke, distance: middle, z: Compiler.postZ)))
        }
        for index in 0..<level.shards.count {
            let shard: Level.Shard = level.shards[index]
            let middle: Double = Double(shard.lo + shard.hi) / (2 * units)
            let angle: Double = 2 * Double.pi * (Double(shard.sector) + 0.5) / Double(Level.spokes)
            let z: Double = Compiler.bandZ + Compiler.bandZStep * Double(index)
            points.append(("shard \(index)", Vec3(middle * cos(angle), middle * sin(angle), z)))
        }
        let reach: Double = Compiler.reach(level)
        let lenses: Int = level.lenses.count
        for lens in 0..<lenses {
            points.append(("hub \(lens)", Compiler.hubCentre(lens, lenses: lenses, reach: reach)))
        }
        return points
    }

    /// The screen point of `world` through `camera` in `viewport`, or nil behind the camera.
    static func screen(_ world: Vec3, _ camera: OrbitCamera, _ viewport: Vec2) -> Vec2? {
        let viewProjection: Mat4 = camera.viewProjection(aspect: viewport.x / viewport.y)
        return ScreenProjection.project(world, viewProjection: viewProjection, viewport: viewport)?.point
    }

    /// The smallest distance of `point` from an edge of `viewport`.
    static func edgeDistance(_ point: Vec2, _ viewport: Vec2) -> Double {
        min(min(point.x, viewport.x - point.x), min(point.y, viewport.y - point.y))
    }

    /// Whether two cameras share target, distance, yaw, pitch and field of view bit for bit.
    static func sameView(_ a: OrbitCamera, _ b: OrbitCamera) -> Bool {
        a.target == b.target && a.distance == b.distance && a.yaw == b.yaw && a.pitch == b.pitch && a.fovY == b.fovY
    }

    /// The first point of a 14 × 24 lattice (30 points from the edges) that the picker names empty.
    static func emptyPoint(_ level: Level, snapshot: Snapshot, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let pickables: [Pickable] = API.pickables(snapshot, level: level)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 23
        for row in 0..<24 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: PolarPick = API.pick(at: p, viewport: viewport, camera: camera, pickables: pickables,
                                              level: level, snapshot: snapshot)
                if hit == PolarPick.none { return p }
            }
        }
        return nil
    }

    /// An orbit drag of 96 points along screen +x (or −x when that leaves the view) from an empty point, in 8 moved
    /// events 0.02 s apart from time `start`.
    static func drag(_ interaction: inout Interaction, level: Level, snapshot: Snapshot, play: Play,
                     viewport: Vec2, start: Double) throws {
        guard let from = emptyPoint(level, snapshot: snapshot, camera: interaction.camera, viewport: viewport) else {
            throw FixtureError.missing("\(level.id): no empty point for the drag")
        }
        let step: Double = from.x + 96 <= viewport.x - 10 ? 12 : -12
        var time: Double = start
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .began, location: from, timestamp: time),
                       viewport: viewport, snapshot: snapshot, play: play, tick: 1)
        for k in 1...8 {
            time += 0.02
            let p: Vec2 = from + Vec2(step * Double(k), 0)
            _ = API.handle(&interaction, PointerEvent(id: 1, phase: .moved, location: p, timestamp: time),
                           viewport: viewport, snapshot: snapshot, play: play, tick: 1)
        }
        time += 0.02
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .ended, location: from + Vec2(step * 8, 0),
                                                  timestamp: time),
                       viewport: viewport, snapshot: snapshot, play: play, tick: 1)
    }

    // MARK: SC-008, clarification 4

    @Test func firstViewKeepsEveryControlInside() throws {
        let curriculum: PolarCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let viewports: [Vec2] = [Self.portrait, Self.landscape]
        var passed: Int = 0
        var closest: Double = Double.infinity
        var closestTag: String = ""
        for entry in curriculum.entries {
            let level: Level = entry.level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let points: [(name: String, world: Vec3)] = Self.firstViewPoints(level)
            #expect(points.count >= level.gates.count + level.lenses.count, "\(level.id): points to check")
            for viewport in viewports {
                let aspect: Double = viewport.x / viewport.y
                let tag: String = "\(level.id) \(Int(viewport.x))x\(Int(viewport.y))"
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
                    let distance: Double = Self.edgeDistance(p, viewport)
                    if distance < closest {
                        closest = distance
                        closestTag = "\(tag) \(point.name)"
                    }
                    let ok: Bool = distance >= Self.edgeMargin
                    #expect(ok, "\(tag): \(point.name) at \(p)")
                    if !ok { all = false }
                }
                if all { passed += 1 }
            }
        }
        print("PROBE first-view \(passed)/200")
        print("PROBE first-view closest \(closest) at \(closestTag)")
        #expect(passed == 200)
    }

    // MARK: Square and default views keep the R03-G09-04 camera bit for bit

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
            let camera: OrbitCamera = square.camera
            let aspectAuthored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                           radius: snapshot.boundsRadius, aspect: 1)
            #expect(camera.target == aspectAuthored.target, "\(id): target")
            #expect(camera.distance == aspectAuthored.distance, "\(id): distance")
            #expect(camera.yaw == aspectAuthored.yaw, "\(id): yaw")
            #expect(camera.pitch == aspectAuthored.pitch, "\(id): pitch")
            #expect(camera.fovY == aspectAuthored.fovY, "\(id): field of view")
            let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                     radius: snapshot.boundsRadius)
            #expect(aspectAuthored == authored, "\(id): aspect 1 is the aspect-free authored camera")
            #expect(Self.sameView(camera, authored), "\(id): the aspect-free authored camera")
            #expect(Self.sameView(camera, Compiler.camera(snapshot)), "\(id): stills camera")
        }
    }

    // MARK: US5: reset view returns to the first view

    @Test func resetViewReturnsToTheFirstView() throws {
        for id in Self.resetLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let play: Play = Play(level: level)
            let before: String = play.fingerprint
            for viewport in [Self.portrait, Self.landscape] {
                let aspect: Double = viewport.x / viewport.y
                let tag: String = "\(id) \(Int(viewport.x))x\(Int(viewport.y))"
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                         radius: snapshot.boundsRadius,
                                                                         aspect: aspect)
                var interaction: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: aspect)
                let firstView: OrbitCamera = interaction.camera
                #expect(Self.sameView(firstView, authored), "\(tag): authored first view")
                try Self.drag(&interaction, level: level, snapshot: snapshot, play: play, viewport: viewport,
                              start: 1)
                #expect(interaction.orbit.isMoved, "\(tag): the drag orbits")
                #expect(interaction.camera != firstView, "\(tag): the camera moved")
                let reset: Output = API.resetView(&interaction, play: play, snapshot: snapshot, tick: 1)
                #expect(reset.cameraChanged, "\(tag): reset reports the change")
                #expect(reset.actions.isEmpty, "\(tag): reset sends no action")
                #expect(interaction.camera == firstView, "\(tag): back at the first view")
                #expect(!interaction.orbit.isMoved, "\(tag): unmoved after reset")
            }
            #expect(play.fingerprint == before, "\(id): the play is untouched")
        }
    }

    // MARK: Clarification 2, research D11, amendment A1: the gate element's hint names the shortfall

    /// The hint of research D11 computed here from the record: nil when the gate holds; "Needs a crest on this
    /// spoke." with no crest; "Raise the crest by <lo − r>." for r < lo; "Lower the crest by <r − hi>." for r > hi.
    static func expectedHint(_ record: PolarGateRecord) -> String? {
        if record.holds { return nil }
        if !record.crest { return needsCrest }
        if record.radius < record.lo { return "Raise the crest by \(record.lo - record.radius)." }
        if record.radius > record.hi { return "Lower the crest by \(record.radius - record.hi)." }
        return nil
    }

    /// The R03-G09-06 gate value rebuilt here from the record: "at spoke <s>, <15 s>°, window <lo> to <hi>, " then
    /// "holds, crest radius <r>", "no crest here, radius <r>" or "crest radius <r> is outside".
    static func expectedValue(_ record: PolarGateRecord) -> String {
        let state: String
        if record.holds {
            state = "holds, crest radius \(record.radius)"
        } else if !record.crest {
            state = "no crest here, radius \(record.radius)"
        } else {
            state = "crest radius \(record.radius) is outside"
        }
        let degrees: Int = degreesPerSpoke * record.spoke
        var value: String = "at spoke \(record.spoke), \(degrees)\(degree), "
        value += "window \(record.lo) to \(record.hi), " + state
        return value
    }

    /// The gate elements of `snapshot`, by gate index.
    static func gateElements(_ level: Level, play: Play, snapshot: Snapshot) -> [Int: ObjectControl] {
        var elements: [Int: ObjectControl] = [:]
        for control in API.controls(level: level, play: play, snapshot: snapshot) {
            let gate: Int = control.id - API.gateElementBase
            if gate >= 0, control.id < API.shardElementBase { elements[gate] = control }
        }
        return elements
    }

    /// Checks every gate element of `snapshot`: value equals `gateValue` and the R03-G09-06 text, hint equals
    /// `gateHint` and the D11 sentence (nil exactly when the gate holds), and the tap reading carries no hint.
    /// Returns the gate elements by gate index.
    static func checkGates(_ level: Level, snapshot: Snapshot, tag: String) -> [Int: ObjectControl] {
        let play: Play = Play(level: level)
        let elements: [Int: ObjectControl] = gateElements(level, play: play, snapshot: snapshot)
        #expect(elements.count == level.gates.count, "\(tag): one element per gate")
        #expect(snapshot.gates.count == level.gates.count, "\(tag): one record per gate")
        for gate in 0..<snapshot.gates.count {
            let name: String = "\(tag) gate \(gate)"
            let record: PolarGateRecord = snapshot.gates[gate]
            guard let element = elements[gate] else {
                Issue.record("\(name): no element")
                continue
            }
            let value: String = API.gateValue(gate, snapshot: snapshot)
            let hint: String? = API.gateHint(gate, snapshot: snapshot)
            #expect(element.value == value, "\(name): element value is gateValue")
            #expect(value == expectedValue(record), "\(name): the R03-G09-06 value")
            #expect(element.hint == hint, "\(name): element hint is gateHint")
            #expect(hint == expectedHint(record), "\(name): the D11 sentence")
            #expect((hint == nil) == record.holds, "\(name): no hint exactly when the gate holds")
            #expect(element.label == "Gate \(gate + 1)", "\(name): label")
            let reading: String = API.gateReading(gate, snapshot: snapshot)
            #expect(reading == "Gate \(gate + 1) " + value, "\(name): the R03-G09-06 reading")
            #expect(!reading.contains("the crest by") && !reading.contains("Needs a crest"),
                    "\(name): the tap reading carries no hint")
        }
        return elements
    }

    /// The contrast setting of `entry`: the target stepped by the curriculum entry's contrast move.
    static func contrastSetting(_ entry: Entry, judgement: String) throws -> Setting {
        let level: Level = entry.level
        guard let contrast = entry.contrast else {
            throw FixtureError.missing("\(level.id): a catalog contrast")
        }
        #expect(contrast.reason.canonicalText == judgement, "\(level.id): the catalog contrast")
        guard let setting = PolarWaveglassRim.stepped(level, entry.target, variable: contrast.move.variable,
                                                      direction: contrast.move.direction) else {
            throw FixtureError.missing("\(level.id): the contrast move steps the target")
        }
        return setting
    }

    /// The target of `entry`: every gate holds, no gate element has a hint.
    static func checkTarget(_ entry: Entry) throws {
        let level: Level = entry.level
        let target: Snapshot = try Self.snapshot(level, entry.target)
        let full: [Int: ObjectControl] = Self.checkGates(level, snapshot: target, tag: "\(level.id) target")
        for gate in 0..<target.gates.count {
            #expect(target.gates[gate].holds, "\(level.id) target gate \(gate): holds")
            #expect(full[gate]?.hint == nil, "\(level.id) target gate \(gate): a holding gate has no hint")
        }
    }

    @Test func gateHintNamesTheShortfall() throws {
        // pw-002: the crest at gate 0 is outside its window, above it.
        let lowerEntry: Entry = try Self.entry(Self.lowerLevel)
        let lower: Level = lowerEntry.level
        try Self.checkTarget(lowerEntry)
        let raised: Snapshot = try Self.snapshot(lower, try Self.contrastSetting(lowerEntry,
                                                                                judgement: Self.lowerJudgement))
        let lowerElements: [Int: ObjectControl] = Self.checkGates(lower, snapshot: raised,
                                                                  tag: "\(lower.id) contrast")
        guard let lowerRecord = raised.gates.first else {
            throw FixtureError.missing("\(lower.id): gate 0")
        }
        #expect(lowerRecord.crest && !lowerRecord.holds, "\(lower.id): a crest outside the window")
        #expect(lowerRecord.radius == Self.lowerRadius, "\(lower.id): the crest radius of the contrast")
        let lowerText: String = "Lower the crest by \(Self.lowerRadius - lowerRecord.hi)."
        #expect(lowerElements[0]?.hint == lowerText, "\(lower.id): the lower hint")
        #expect(API.gateHint(0, snapshot: raised) == lowerText, "\(lower.id): gateHint")
        #expect(lowerElements[0]?.value == API.gateValue(0, snapshot: raised), "\(lower.id): the value")
        let lowerDegrees: Int = Self.degreesPerSpoke * lowerRecord.spoke
        var lowerValue: String = "at spoke \(lowerRecord.spoke), \(lowerDegrees)\(Self.degree), "
        lowerValue += "window \(lowerRecord.lo) to \(lowerRecord.hi), crest radius 144 is outside"
        #expect(lowerElements[0]?.value == lowerValue, "\(lower.id): the R03-G09-06 value text")
        print("PROBE gate-hint \(lower.id) \(API.gateHint(0, snapshot: raised) ?? "nil")")

        // pw-001: gate 0 is missed; the sentence follows from the record (analyze A1).
        let missedEntry: Entry = try Self.entry(Self.missedLevel)
        let missed: Level = missedEntry.level
        try Self.checkTarget(missedEntry)
        let turned: Snapshot = try Self.snapshot(missed, try Self.contrastSetting(missedEntry,
                                                                                 judgement: Self.missedJudgement))
        let missedElements: [Int: ObjectControl] = Self.checkGates(missed, snapshot: turned,
                                                                   tag: "\(missed.id) contrast")
        guard let missedRecord = turned.gates.first else {
            throw FixtureError.missing("\(missed.id): gate 0")
        }
        #expect(!missedRecord.holds, "\(missed.id): gate 0 does not hold")
        let missedText: String? = Self.expectedHint(missedRecord)
        #expect(missedText != nil, "\(missed.id): a sentence")
        #expect(missedElements[0]?.hint == missedText, "\(missed.id): the derived hint")
        #expect(API.gateHint(0, snapshot: turned) == missedText, "\(missed.id): gateHint")
        #expect(missedElements[0]?.value == API.gateValue(0, snapshot: turned), "\(missed.id): the value")
        // A missed gate has no crest on its spoke (the judgement's meaning), so D11 gives the no-crest sentence.
        #expect(!missedRecord.crest, "\(missed.id): no crest on the gate's spoke")
        #expect(missedText == Self.needsCrest, "\(missed.id): the no-crest sentence")
        print("PROBE gate-hint \(missed.id) \(missedText ?? "nil")")
    }
}
