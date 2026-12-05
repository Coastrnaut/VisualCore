// ColorAlchemySpiresFirstViewTests — feature R03-G05-07 T-R03G0507-017 (agent E) (SC-008; US3 scenario 3; US5
// scenario 5; spec clarifications 4 and 5; research D11; contracts/guide.md §Scene). Host tests of the first view of
// `ColorAlchemySpiresInteraction` and of the beam clause of the cell accessibility values, modelled on
// HarmonicArchipelagoFirstViewTests (R03-G04-07). Written before the code (the lead's `beamPassages`).
//
// Checked:
//   - firstViewKeepsEveryBaseAndPadInside: on all 100 curriculum levels (start stacks, tier 0) at a 390 × 844
//     portrait and an 844 × 390 landscape viewport, the controller built with aspect w ÷ h projects the centre of
//     every cell's base top (x = c − (C − 1) ÷ 2, y 0.10, z = r − (R − 1) ÷ 2) and of every tray pad top
//     (x = (k − (K − 1) ÷ 2) · 0.90, y 0.04, z = (R − 1) ÷ 2 + 1.10), computed here independently, at least 22
//     points (the touch radius) inside every edge of the viewport (clarification 5); its camera shares target,
//     distance, yaw, pitch and field of view bit for bit with `SphereFraming.authoredCamera(centre:radius:aspect:)`;
//     `PROBE first-view <passed>/200` counts the level-viewport pairs that pass.
//   - squareViewKeepsTheAuthoredCamera: on cas-001, cas-021, cas-061 and cas-081 the camera at aspect 1, at the
//     default aspect and at 844 ÷ 390 equals `SphereFraming.camera(orbit: BoundedOrbit(limits:
//     orbitLimits(centre:radius:)), radius:)` bit for bit, and its target, distance, yaw, pitch and field of view
//     equal `SphereFraming.authoredCamera(centre:radius:)`'s bit for bit (only near and far differ by design).
//   - resetViewReturnsToTheFirstView: on cas-021 and cas-061 in portrait and landscape an orbit drag moves the
//     camera; the reset-view command (key "0") reports a camera change and returns exactly to the first view.
//   - cellValuesCarryTheBeamClause: every cell of cas-021 and cas-061, at the start stacks and at the curriculum
//     target, reads its R03-G05-06 value, then "; beams: " and, for each beam whose line contains the cell in beam
//     order, "<b> enters hue <x>, leaves hue <y>" (b, x and y numbered from 1; x the trace hue before the cell or the
//     source for the first cell, y the trace hue after it), joined by "; " (clarification 4, research D11); the
//     clause is computed here from the level's beams and `ColorAlchemySpiresField.trace`, and also checked against
//     an independent hue walk; `beamPassages` is the clause without its leading "; ", and `cellReading` and the
//     element values agree. Exact literals pin a centre plinth, a wrapping corner and two rocks.
//
// Every call of the API the lead adds goes through `API` below, so names are aligned in one place.
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene

@Suite struct ColorAlchemySpiresFirstViewTests {
    typealias Level = ColorAlchemySpiresLevel
    typealias Snapshot = SpireSceneSnapshot
    typealias Interaction = ColorAlchemySpiresInteraction
    typealias State = ColorAlchemySpiresState
    typealias Output = SpireInteractionOutput
    typealias Entry = SpireCurriculumEntry
    typealias Field = ColorAlchemySpiresField

    /// The portrait and landscape viewports of SC-008, points.
    static let portrait: Vec2 = Vec2(390, 844)
    static let landscape: Vec2 = Vec2(844, 390)
    /// The touch radius a base or pad centre keeps from every edge (clarification 5), points.
    static let edgeMargin: Double = 22
    /// The height of a base top (R03-G05-04: the base spans y 0 … 0.10).
    static let baseTop: Double = 0.10
    /// The height of a tray pad top (R03-G05-04: the pad spans y 0 … 0.04).
    static let padTop: Double = 0.04
    /// The tray slot pitch (R03-G05-04), world units.
    static let traySpacing: Double = 0.90
    /// The distance of the tray row south of the last board row (R03-G05-04), world units.
    static let trayGap: Double = 1.10
    /// The levels of the square-view check.
    static let squareLevels: [String] = ["cas-001", "cas-021", "cas-061", "cas-081"]
    /// The levels of the reset and accessibility checks.
    static let clauseLevels: [String] = ["cas-021", "cas-061"]
    /// The hue count of the ring (`HueStep.count`), written here for the independent walk.
    static let hues: Int = 12

    /// A missing level or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: API (the lead aligns names here)

    enum API {
        /// The controller of `level` at the first view of a view of aspect `aspect`.
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            ColorAlchemySpiresInteraction(level: level, snapshot: snapshot, settings: .standard, aspect: aspect)
        }

        /// The R03-G05-06 controller (aspect defaulted).
        static func defaultInteraction(level: Level, snapshot: Snapshot) -> Interaction {
            ColorAlchemySpiresInteraction(level: level, snapshot: snapshot)
        }

        /// The reset-view command (key "0", the container's reset action).
        static func resetView(_ interaction: inout Interaction, state: State, tick: Int) -> Output {
            interaction.command(.resetView, state: state, tick: tick)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, state: State, tick: Int) -> Output {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state, tick: tick)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level) -> SpirePick {
            ColorAlchemySpiresPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                           level: level, touchRadius: ColorAlchemySpiresFirstViewTests.edgeMargin)
        }

        /// The beam clause of `cell` at `stacks` without its leading "; " ("beams: …", or "" on no beam line).
        static func beamPassages(_ cell: Int, level: Level, stacks: SpireStacks) -> String {
            ColorAlchemySpiresInputMap.beamPassages(cell, level: level, stacks: stacks)
        }

        static func cellValue(_ cell: Int, level: Level, state: State) -> String {
            ColorAlchemySpiresInputMap.cellValue(cell, level: level, state: state)
        }

        static func cellReading(_ cell: Int, level: Level, stacks: SpireStacks) -> String {
            ColorAlchemySpiresInputMap.cellReading(cell, level: level, stacks: stacks)
        }

        static func controls(level: Level, state: State) -> [ObjectControl] {
            ColorAlchemySpiresInputMap.controls(level: level, state: state, armed: nil)
        }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = loadCatalog()

    static func loadCatalog() -> Result<SpireCurriculum, SpireCurriculumError> {
        do {
            return .success(try SpireCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: SpireCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The snapshot of `level` at its start stacks, tier 0.
    static func startSnapshot(_ level: Level) throws -> Snapshot {
        try ColorAlchemySpiresSceneCompiler.compile(level, stacks: level.startStacks, tier: 0)
    }

    /// A playing state of `level` at `stacks` (no move spent).
    static func state(_ level: Level, stacks: SpireStacks) -> State {
        ColorAlchemySpiresState(levelFingerprint: level.fingerprint, stacks: stacks,
                                trayLeft: Field.trayLeft(level, stacks: stacks), movesSpent: 0, lastTick: 0,
                                status: .playing)
    }

    // MARK: Geometry (written independently of the compiler and the picker)

    /// The world centre of cell `cell`'s base top: (c − (C − 1) ÷ 2, 0.10, r − (R − 1) ÷ 2).
    static func baseTopCentre(_ level: Level, _ cell: Int) -> Vec3 {
        let row: Int = cell / level.columns
        let column: Int = cell % level.columns
        return Vec3(Double(column) - Double(level.columns - 1) / 2, baseTop,
                    Double(row) - Double(level.rows - 1) / 2)
    }

    /// The world centre of tray pad `slot`'s top: ((k − (K − 1) ÷ 2) · 0.90, 0.04, (R − 1) ÷ 2 + 1.10).
    static func padTopCentre(_ level: Level, _ slot: Int) -> Vec3 {
        let x: Double = (Double(slot) - Double(level.tray.count - 1) / 2) * traySpacing
        return Vec3(x, padTop, Double(level.rows - 1) / 2 + trayGap)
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
        let pickables: [Pickable] = ColorAlchemySpiresPicking.pickables(snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 23
        for row in 0..<24 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: SpirePick = API.pick(at: p, viewport: viewport, camera: camera, pickables: pickables,
                                              level: level)
                if case .none = hit { return p }
            }
        }
        return nil
    }

    /// An orbit drag of 96 points along screen +x from an empty point, in 8 moved events from time `start`.
    static func drag(_ interaction: inout Interaction, level: Level, snapshot: Snapshot, state: State,
                     viewport: Vec2, start: Double) throws {
        guard let from = emptyPoint(level, snapshot: snapshot, camera: interaction.camera, viewport: viewport) else {
            throw FixtureError.missing("\(level.id): no empty point for the drag")
        }
        let to: Vec2 = from + Vec2(96, 0)
        var time: Double = start
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .began, location: from, timestamp: time),
                       viewport: viewport, snapshot: snapshot, state: state, tick: 1)
        for k in 1...8 {
            time += 0.02
            let p: Vec2 = from + Vec2(12 * Double(k), 0)
            _ = API.handle(&interaction, PointerEvent(id: 1, phase: .moved, location: p, timestamp: time),
                           viewport: viewport, snapshot: snapshot, state: state, tick: 1)
        }
        time += 0.02
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .ended, location: to, timestamp: time),
                       viewport: viewport, snapshot: snapshot, state: state, tick: 1)
    }

    // MARK: US5 scenario 5, SC-008, clarification 5

    @Test func firstViewKeepsEveryBaseAndPadInside() throws {
        let curriculum: SpireCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let viewports: [Vec2] = [Self.portrait, Self.landscape]
        var passed: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            var points: [(name: String, world: Vec3)] = []
            for cell in 0..<level.cells.count { points.append(("cell \(cell + 1)", Self.baseTopCentre(level, cell))) }
            for slot in 0..<level.tray.count { points.append(("pad \(slot + 1)", Self.padTopCentre(level, slot))) }
            for viewport in viewports {
                let aspect: Double = viewport.x / viewport.y
                let interaction: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: aspect)
                let camera: OrbitCamera = interaction.camera
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                         radius: snapshot.boundsRadius,
                                                                         aspect: aspect)
                var all: Bool = Self.sameView(camera, authored)
                #expect(all, "\(level.id) \(viewport.x)x\(viewport.y): the first view is the authored view")
                for point in points {
                    guard let p = Self.screen(point.world, camera, viewport) else {
                        all = false
                        Issue.record("\(level.id) \(viewport.x)x\(viewport.y): \(point.name) behind the camera")
                        continue
                    }
                    let ok: Bool = Self.inside(p, viewport, margin: Self.edgeMargin)
                    #expect(ok, "\(level.id) \(viewport.x)x\(viewport.y): \(point.name) at \(p)")
                    if !ok { all = false }
                }
                if all { passed += 1 }
            }
        }
        print("PROBE first-view \(passed)/200")
        #expect(passed == 200)
    }

    // MARK: Square and wide views keep the R03-G05-06 camera bit for bit

    @Test func squareViewKeepsTheAuthoredCamera() throws {
        for id in Self.squareLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let limits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                                radius: snapshot.boundsRadius)
            let expected: OrbitCamera = SphereFraming.camera(orbit: BoundedOrbit(limits: limits),
                                                             radius: snapshot.boundsRadius)
            let square: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: 1)
            let wide: Interaction = API.interaction(level: level, snapshot: snapshot,
                                                    aspect: Self.landscape.x / Self.landscape.y)
            let plain: Interaction = API.defaultInteraction(level: level, snapshot: snapshot)
            #expect(square.camera == expected, "\(id): square camera")
            #expect(wide.camera == expected, "\(id): 844 x 390 camera")
            #expect(plain.camera == expected, "\(id): default-aspect camera")
            #expect(square.orbit == BoundedOrbit(limits: limits), "\(id): square orbit")
            #expect(!square.orbit.isMoved, "\(id): starts at the authored view")
            let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                     radius: snapshot.boundsRadius)
            let camera: OrbitCamera = square.camera
            #expect(camera.target == authored.target, "\(id): target")
            #expect(camera.distance == authored.distance, "\(id): distance")
            #expect(camera.yaw == authored.yaw, "\(id): yaw")
            #expect(camera.pitch == authored.pitch, "\(id): pitch")
            #expect(camera.fovY == authored.fovY, "\(id): field of view")
            #expect(Self.sameView(camera, ColorAlchemySpiresSceneCompiler.camera(snapshot)), "\(id): stills camera")
        }
    }

    // MARK: US5 scenario 5: reset view returns to the first view

    @Test func resetViewReturnsToTheFirstView() throws {
        for id in Self.clauseLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let state: State = ColorAlchemySpiresPlay(level: level).state
            for viewport in [Self.portrait, Self.landscape] {
                let aspect: Double = viewport.x / viewport.y
                let limits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                                    radius: snapshot.boundsRadius, aspect: aspect)
                let firstView: OrbitCamera = SphereFraming.camera(orbit: BoundedOrbit(limits: limits),
                                                                  radius: snapshot.boundsRadius)
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                         radius: snapshot.boundsRadius,
                                                                         aspect: aspect)
                var interaction: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: aspect)
                #expect(interaction.camera == firstView, "\(id) \(viewport.x)x\(viewport.y): first view")
                #expect(Self.sameView(interaction.camera, authored), "\(id) \(viewport.x)x\(viewport.y): authored")
                try Self.drag(&interaction, level: level, snapshot: snapshot, state: state, viewport: viewport,
                              start: 1)
                #expect(interaction.orbit.isMoved, "\(id) \(viewport.x)x\(viewport.y): the drag orbits")
                #expect(interaction.camera != firstView, "\(id) \(viewport.x)x\(viewport.y): the camera moved")
                let reset: Output = API.resetView(&interaction, state: state, tick: 1)
                #expect(reset.cameraChanged, "\(id) \(viewport.x)x\(viewport.y): reset reports the change")
                #expect(reset.actions.isEmpty, "\(id) \(viewport.x)x\(viewport.y): reset sends no action")
                #expect(interaction.camera == firstView, "\(id) \(viewport.x)x\(viewport.y): back at the first view")
                #expect(!interaction.orbit.isMoved, "\(id) \(viewport.x)x\(viewport.y): unmoved after reset")
            }
        }
    }

    // MARK: Clarification 4, research D11: cell values carry the beam clause

    /// "row r column c" of `cell` (1-based).
    static func position(_ level: Level, _ cell: Int) -> String {
        "row \(cell / level.columns + 1) column \(cell % level.columns + 1)"
    }

    /// The R03-G05-06 value of `cell` at `stacks`: its discs bottom to top or "empty", the free slots of a plinth,
    /// then every conflict naming it, groups joined by "; "; a rock reads "empty".
    static func baseValue(_ level: Level, _ cell: Int, stacks: SpireStacks) -> String {
        if level.cells[cell].kind == .rock { return "empty" }
        let stack: [Int] = stacks.cells[cell]
        var groups: [String] = []
        if stack.isEmpty {
            groups.append("empty")
        } else {
            var discs: [String] = []
            for disc in stack { discs.append("kind \(disc + 1)") }
            groups.append(discs.joined(separator: ", "))
        }
        if level.cells[cell].kind == .plinth { groups.append("\(level.heights - stack.count) free") }
        for conflict in Field.conflicts(level, stacks: stacks) {
            let pair: CellPair = conflict.pair
            guard pair.first == cell || pair.second == cell else { continue }
            let other: Int = pair.first == cell ? pair.second : pair.first
            groups.append("clashes with \(position(level, other)) at level \(conflict.height + 1)")
        }
        return groups.joined(separator: "; ")
    }

    /// The cells of beam `beam`'s line in travel order: a row west to east, a column north to south.
    static func line(_ level: Level, _ beam: Int) -> [Int] {
        let light: SpireBeam = level.beams[beam]
        var cells: [Int] = []
        if light.axis == .row {
            for column in 0..<level.columns { cells.append(light.index * level.columns + column) }
        } else {
            for row in 0..<level.rows { cells.append(row * level.columns + light.index) }
        }
        return cells
    }

    /// The raw hue of beam `beam` after each cell of its line, walked here independently of the field: a disc at
    /// the beam's height (a rock holds none) turns the hue by its kind's transfer, modulo 12.
    static func walk(_ level: Level, _ beam: Int, stacks: SpireStacks) -> [Int] {
        let light: SpireBeam = level.beams[beam]
        var hue: Int = light.source.rawValue
        var result: [Int] = []
        for cell in line(level, beam) {
            let stack: [Int] = stacks.cells[cell]
            if level.cells[cell].kind != .rock, light.height < stack.count {
                hue = (hue + level.tray[stack[light.height]].transfer) % hues
            }
            result.append(hue)
        }
        return result
    }

    /// The clause of `cell` without its leading "; ": "beams: " then "<b + 1> enters hue <x + 1>, leaves hue <y + 1>"
    /// per beam whose line contains the cell, in beam order, joined by "; "; "" when no beam crosses the cell. x is the
    /// trace hue before the cell (the source for the first cell), y the trace hue after it.
    static func passages(_ level: Level, _ cell: Int, stacks: SpireStacks) -> String {
        var parts: [String] = []
        for beam in 0..<level.beams.count {
            let cells: [Int] = line(level, beam)
            guard let at = cells.firstIndex(of: cell) else { continue }
            let trace: [HueStep] = Field.trace(level, stacks: stacks, beam: beam)
            let walked: [Int] = walk(level, beam, stacks: stacks)
            var traced: [Int] = []
            for hue in trace { traced.append(hue.rawValue) }
            #expect(traced == walked, "\(level.id): beam \(beam + 1) trace")
            guard at < trace.count else { continue }
            let enters: Int = at == 0 ? level.beams[beam].source.rawValue : trace[at - 1].rawValue
            let leaves: Int = trace[at].rawValue
            parts.append("\(beam + 1) enters hue \(enters + 1), leaves hue \(leaves + 1)")
        }
        guard !parts.isEmpty else { return "" }
        return "beams: \(parts.joined(separator: "; "))"
    }

    /// The full expected value of `cell` at `stacks`: the R03-G05-06 value, then "; " and the clause when not empty.
    static func expectedValue(_ level: Level, _ cell: Int, stacks: SpireStacks) -> String {
        let base: String = baseValue(level, cell, stacks: stacks)
        let clause: String = passages(level, cell, stacks: stacks)
        return clause.isEmpty ? base : "\(base); \(clause)"
    }

    /// The label of `cell` (R03-G05-06), for the reading.
    static func cellLabel(_ level: Level, _ cell: Int) -> String {
        switch level.cells[cell].kind {
        case .plinth: return "Plinth \(position(level, cell))"
        case .rock: return "Rock \(position(level, cell))"
        case .fixed: return "Fixed spire \(position(level, cell))"
        }
    }

    @Test func cellValuesCarryTheBeamClause() throws {
        for id in Self.clauseLevels {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            let boards: [(name: String, stacks: SpireStacks)] = [("start", level.startStacks),
                                                                  ("target", entry.target)]
            for board in boards {
                let state: State = Self.state(level, stacks: board.stacks)
                var elements: [Int: String] = [:]
                for control in API.controls(level: level, state: state) where control.id < level.cells.count {
                    elements[control.id] = control.value
                }
                for cell in 0..<level.cells.count {
                    let clause: String = Self.passages(level, cell, stacks: board.stacks)
                    let expected: String = Self.expectedValue(level, cell, stacks: board.stacks)
                    let tag: String = "\(id) \(board.name) cell \(cell + 1)"
                    #expect(!clause.isEmpty, "\(tag): every cell of this level lies on a beam line")
                    #expect(API.beamPassages(cell, level: level, stacks: board.stacks) == clause, "\(tag): passages")
                    #expect(API.cellValue(cell, level: level, state: state) == expected, "\(tag): value")
                    #expect(elements[cell] == expected, "\(tag): element value")
                    let reading: String = API.cellReading(cell, level: level, stacks: board.stacks)
                    #expect(reading == "\(Self.cellLabel(level, cell)): \(expected)", "\(tag): reading")
                }
            }
        }

        // Exact literals at the start stacks (computed by hand from the bundled curriculum).
        let cas021: Level = try Self.entry("cas-021").level
        let start021: State = Self.state(cas021, stacks: cas021.startStacks)
        #expect(API.cellValue(4, level: cas021, state: start021)
                == "kind 2; 0 free; beams: 2 enters hue 8, leaves hue 11")
        #expect(API.cellValue(0, level: cas021, state: start021)
                == "kind 2; 0 free; beams: 1 enters hue 2, leaves hue 5; 4 enters hue 10, leaves hue 1")
        let cas061: Level = try Self.entry("cas-061").level
        let start061: State = Self.state(cas061, stacks: cas061.startStacks)
        #expect(API.cellValue(4, level: cas061, state: start061) == "empty; beams: 3 enters hue 2, leaves hue 2")
        #expect(API.cellValue(7, level: cas061, state: start061) == "empty; beams: 3 enters hue 6, leaves hue 6")
        #expect(API.beamPassages(7, level: cas061, stacks: cas061.startStacks)
                == "beams: 3 enters hue 6, leaves hue 6")
    }
}
