// PhasePrismFirstViewTests — feature R03-G08-07 T-R03G0807-019 (agent E) (SC-R03G0807-008; FR-R03G0807-009,
// FR-R03G0807-012; US4 scenario 4, US5; spec clarifications 2 and 4; plan amendments A1 and A6; contract
// `PhasePrismInputMap.ringHint`). Host tests of the first view of `PhasePrismInteraction` and of the ring element's
// shortfall hint, modelled on BesselFountainFirstViewTests (R03-G07-07).
//
// Checked:
//   - firstViewKeepsEveryControlInside: on all 100 curriculum levels (start setting, tier 0) at a 390 × 844 portrait
//     and an 844 × 390 landscape viewport, the controller built with aspect w ÷ h projects, at the places the
//     R03-G08-04 compiler gives them (clarification 4), the centre of every chamber body
//     (`PhasePrismSceneCompiler.chamberCentre`), every source emitter (lane x of its source, row 0, its packet's z),
//     every target ring (`facetCentre` of its bead at its packet's depth) and every trap cage (lane x, row y of its
//     facet, z 0: the middle of its four bars), at least 22 points inside every edge of the viewport; its camera
//     shares target, distance, yaw, pitch and field of view bit for bit with
//     `SphereFraming.authoredCamera(centre:radius:aspect:)`; `PROBE first-view <passed>/200` counts the
//     level-viewport pairs that pass.
//   - squareViewKeepsTheAuthoredCamera: on pp-001, pp-021, pp-041, pp-061 and pp-081 the camera at aspect 1 and at
//     the default aspect equals `SphereFraming.camera(orbit: BoundedOrbit(limits: orbitLimits(centre:radius:)),
//     radius:)` bit for bit, and its target, distance, yaw, pitch and field of view equal both
//     `SphereFraming.authoredCamera(centre:radius:aspect: 1)`'s and `authoredCamera(centre:radius:)`'s bit for bit
//     (only near and far may differ by design).
//   - resetViewReturnsToTheFirstView: on pp-021 and pp-081 in portrait and landscape an orbit drag from an empty point
//     moves the camera; the reset-view command reports the change, sends nothing and returns exactly to the first
//     view.
//   - ringHintNamesTheShortfall: pp-001 at its catalog contrast setting (the witness to the target, then the
//     curriculum entry's contrast move, judged `beadDim:0,2,0,8/16`, amendment A6): the ring element of that bead
//     has the hint "Short by 8 of 16." (clarification 2, amendment A1), its value equals `ringValue` and keeps the
//     R03-G08-06 text "needs full, has 8 of 16, dim"; at the target the full ring has hint nil and the value "needs
//     full, has full, lit". Every ring's hint equals `ringHint`, nil exactly when the ring is full.
//
// Every call of the controller and input map goes through `API` below, so names are aligned in one place. The
// geometry comes from the compiler's placement functions (`@testable`) and the level's records. Explicit types,
// plain loops, synthetic timestamps, no wall clock, no long runs.
import Foundation
import PhasePrismCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PhasePrismScene

@Suite struct PhasePrismFirstViewTests {
    typealias Level = PhasePrismLevel
    typealias Snapshot = PrismSceneSnapshot
    typealias Setting = PrismSetting
    typealias Action = PhasePrismAction
    typealias State = PrismPlayState
    typealias Play = PhasePrismPlay
    typealias Interaction = PhasePrismInteraction
    typealias Output = PrismInteractionOutput
    typealias Entry = PrismCurriculumEntry
    typealias Compiler = PhasePrismSceneCompiler

    /// The portrait and landscape viewports of SC-008, points.
    static let portrait: Vec2 = Vec2(390, 844)
    static let landscape: Vec2 = Vec2(844, 390)
    /// The touch radius a control point keeps from every edge (clarification 4), points.
    static let edgeMargin: Double = 22
    /// The levels of the square-view check, and of the reset check.
    static let squareLevels: [String] = ["pp-001", "pp-021", "pp-041", "pp-061", "pp-081"]
    static let resetLevels: [String] = ["pp-021", "pp-081"]
    /// The level of the shortfall hint (amendment A6) and its catalog contrast judgement.
    static let hintLevel: String = "pp-001"
    static let hintJudgement: String = "beadDim:0,2,0,8/16"
    static let hintText: String = "Short by 8 of 16."
    static let dimValue: String = "needs full, has 8 of 16, dim"
    static let fullValue: String = "needs full, has full, lit"

    /// A missing level or fixture precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: API (the lead aligns names here)

    enum API {
        /// The controller of `level` at the first view of a view of aspect `aspect`.
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            PhasePrismInteraction(level: level, snapshot: snapshot, settings: .standard, aspect: aspect)
        }

        /// The R03-G08-06 controller (aspect defaulted).
        static func defaultInteraction(level: Level, snapshot: Snapshot) -> Interaction {
            PhasePrismInteraction(level: level, snapshot: snapshot)
        }

        static func resetView(_ interaction: inout Interaction, state: State, tick: Int) -> Output {
            interaction.command(.resetView, state: state, tick: tick)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, state: State, tick: Int) -> Output {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state, tick: tick)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level, snapshot: Snapshot) -> PrismPick {
            PhasePrismPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                   level: level, snapshot: snapshot, touchRadius: PhasePrismFirstViewTests.edgeMargin)
        }

        static func ringValue(_ ring: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.ringValue(ring, level: level, setting: setting)
        }

        static func ringHint(_ ring: Int, level: Level, setting: Setting) -> String? {
            PhasePrismInputMap.ringHint(ring, level: level, setting: setting)
        }

        static func controls(level: Level, state: State) -> [ObjectControl] {
            PhasePrismInputMap.controls(level: level, state: state)
        }

        static var ringElementBase: Int { PhasePrismPicking.ringElementBase }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The snapshot of `level` at its start setting, tier 0.
    static func startSnapshot(_ level: Level) throws -> Snapshot {
        try Compiler.compile(level, setting: level.startSetting, tier: 0)
    }

    /// The play action of `move` on `tick`.
    static func action(_ move: PrismMove, tick: Int) -> Action {
        switch move.variable {
        case .chamber(let chamber):
            return .phase(chamber: chamber, direction: move.direction, tick: tick)
        case .harmonic(let packet):
            return .harmonic(packet: packet, direction: move.direction, tick: tick)
        }
    }

    /// The state after applying `moves` on ticks 1, 2, … (no commit); throws on a refused move.
    static func played(_ level: Level, _ moves: [PrismMove]) throws -> State {
        var play: Play = Play(level: level)
        var tick: Int = 0
        for move in moves {
            tick += 1
            if case .failure(let rejection) = play.apply(action(move, tick: tick)) {
                throw FixtureError.missing("\(level.id): move \(tick) refused: \(rejection)")
            }
        }
        return play.state
    }

    // MARK: Geometry (clarification 4, at the compiler's places)

    /// The named points of clarification 4: every chamber body's centre, every source emitter's centre, every
    /// target ring's centre (packet then bead order) and every trap cage's centre.
    static func firstViewPoints(_ level: Level) -> [(name: String, world: Vec3)] {
        var points: [(name: String, world: Vec3)] = []
        let packets: Int = level.packets.count
        for index in 0..<level.chambers.count {
            points.append(("chamber \(index)", Compiler.chamberCentre(level, chamber: level.chambers[index])))
        }
        for packet in 0..<packets {
            let source: Vec3 = Vec3(Compiler.laneX(level.packets[packet].source, lanes: level.lanes),
                                    Compiler.rowY(0, layers: level.layers),
                                    Compiler.packetZ(packet, packets: packets))
            points.append(("source \(packet)", source))
        }
        var ring: Int = 0
        for packet in 0..<packets {
            for bead in level.packets[packet].beads {
                points.append(("ring \(ring)",
                               Compiler.facetCentre(level, layer: bead.layer, lane: bead.lane, packet: packet)))
                ring += 1
            }
        }
        for trap in 0..<level.traps.count {
            let facet: PrismFacet = level.traps[trap]
            points.append(("cage \(trap)", Vec3(Compiler.laneX(facet.lane, lanes: level.lanes),
                                                Compiler.rowY(facet.layer, layers: level.layers), 0)))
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
        let pickables: [Pickable] = PhasePrismPicking.pickables(snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 23
        for row in 0..<24 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: PrismPick = API.pick(at: p, viewport: viewport, camera: camera, pickables: pickables,
                                              level: level, snapshot: snapshot)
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

    // MARK: SC-008, clarification 4

    @Test func firstViewKeepsEveryControlInside() throws {
        let curriculum: PrismCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let viewports: [Vec2] = [Self.portrait, Self.landscape]
        var passed: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let points: [(name: String, world: Vec3)] = Self.firstViewPoints(level)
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

    // MARK: Square and default views keep the R03-G08-06 camera bit for bit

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
            #expect(Self.sameView(camera, authored), "\(id): the aspect-free authored camera")
            #expect(Self.sameView(camera, Compiler.camera(snapshot)), "\(id): stills camera")
        }
    }

    // MARK: US5: reset view returns to the first view

    @Test func resetViewReturnsToTheFirstView() throws {
        for id in Self.resetLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let state: State = Play(level: level).state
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

    // MARK: Clarification 2, amendments A1 and A6: the ring element's hint names the shortfall

    /// The hint of clarification 2 computed here: nil for a full ring, else "Short by <4^k − n> of <4^k>.".
    static func expectedHint(_ level: Level, ring: Int, setting: Setting) -> String? {
        var index: Int = 0
        for packet in 0..<level.packets.count {
            for bead in level.packets[packet].beads {
                if index == ring {
                    let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: packet)
                    let numerator: Int = readout.numerator(layer: bead.layer, lane: bead.lane)
                    let denominator: Int = readout.denominator(layer: bead.layer)
                    if numerator == denominator { return nil }
                    return "Short by \(denominator - numerator) of \(denominator)."
                }
                index += 1
            }
        }
        return nil
    }

    /// The ring elements of `state`, by ring index.
    static func ringElements(_ level: Level, state: State) -> [Int: ObjectControl] {
        var elements: [Int: ObjectControl] = [:]
        for control in API.controls(level: level, state: state) {
            let ring: Int = control.id - API.ringElementBase
            if ring >= 0, ring < API.ringElementBase { elements[ring] = control }
        }
        return elements
    }

    /// Checks every ring element of `state`: value equals `ringValue`, hint equals `ringHint` and the hint of
    /// clarification 2 (nil exactly when the ring reads full). Returns the ring elements by ring index.
    static func checkRings(_ level: Level, state: State, tag: String) -> [Int: ObjectControl] {
        let elements: [Int: ObjectControl] = ringElements(level, state: state)
        var rings: Int = 0
        for packet in level.packets { rings += packet.beads.count }
        #expect(elements.count == rings, "\(tag): one element per ring")
        for ring in 0..<rings {
            let name: String = "\(tag) ring \(ring)"
            guard let element = elements[ring] else {
                Issue.record("\(name): no element")
                continue
            }
            let value: String = API.ringValue(ring, level: level, setting: state.setting)
            let hint: String? = API.ringHint(ring, level: level, setting: state.setting)
            #expect(element.value == value, "\(name): element value is ringValue")
            #expect(element.hint == hint, "\(name): element hint is ringHint")
            #expect(hint == expectedHint(level, ring: ring, setting: state.setting), "\(name): shortfall")
            #expect((hint == nil) == value.hasSuffix(", lit"), "\(name): no hint exactly when full")
        }
        return elements
    }

    @Test func ringHintNamesTheShortfall() throws {
        let entry: Entry = try Self.entry(Self.hintLevel)
        let level: Level = entry.level
        guard let contrast = entry.contrast else {
            throw FixtureError.missing("\(level.id): a catalog contrast")
        }
        #expect(contrast.reason.canonicalText == Self.hintJudgement, "\(level.id): the catalog contrast")
        guard case .beadDim(let packet, let layer, let lane, _, _) = contrast.reason else {
            throw FixtureError.missing("\(level.id): a dim-bead contrast")
        }
        var ring: Int? = nil
        var index: Int = 0
        for p in 0..<level.packets.count {
            for bead in level.packets[p].beads {
                if p == packet && bead.layer == layer && bead.lane == lane && ring == nil { ring = index }
                index += 1
            }
        }
        guard let dimRing = ring else { throw FixtureError.missing("\(level.id): the contrast's ring") }

        // The target (witness played): every ring full, no hint, the R03-G08-06 value.
        let target: State = try Self.played(level, entry.moves)
        #expect(target.setting == entry.target, "\(level.id): the witness reaches the target")
        let full: [Int: ObjectControl] = Self.checkRings(level, state: target, tag: "\(level.id) target")
        #expect(full[dimRing]?.hint == nil, "\(level.id): a full ring has no hint")
        #expect(full[dimRing]?.value == Self.fullValue, "\(level.id): full value")

        // The contrast setting: one turn past the target.
        let dim: State = try Self.played(level, entry.moves + [contrast.move])
        let expected: Setting? = PhasePrismCrystal.stepped(level, entry.target, variable: contrast.move.variable,
                                                          direction: contrast.move.direction)
        #expect(dim.setting == expected, "\(level.id): the contrast setting")
        let short: [Int: ObjectControl] = Self.checkRings(level, state: dim, tag: "\(level.id) contrast")
        #expect(short[dimRing]?.hint == Self.hintText, "\(level.id): the shortfall hint")
        #expect(API.ringHint(dimRing, level: level, setting: dim.setting) == Self.hintText, "\(level.id): ringHint")
        #expect(short[dimRing]?.value == Self.dimValue, "\(level.id): the R03-G08-06 value")
        #expect(API.ringValue(dimRing, level: level, setting: dim.setting) == Self.dimValue, "\(level.id): ringValue")
        let reading: String = PhasePrismInputMap.ringReading(dimRing, level: level, setting: dim.setting)
        #expect(!reading.contains("Short by"), "\(level.id): the tap reading carries no hint")
    }
}
