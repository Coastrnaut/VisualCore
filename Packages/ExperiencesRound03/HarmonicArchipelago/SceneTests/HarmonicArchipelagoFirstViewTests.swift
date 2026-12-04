// HarmonicArchipelagoFirstViewTests — feature R03-G04-07 T-R03G0407-020 (agent F) (FR-012; SC-008; US5 scenario 5;
// US4 scenario 3; spec clarifications 2 and 4; research D1 and D9; tasks T-R03G0407-016 and T-R03G0407-019). Host
// tests of the aspect-aware first view of `HarmonicArchipelagoInteraction` and of the bridge clause of the island
// accessibility values. Written before the code (the lead's T-019 and T-016).
//
// Checked:
//   - firstViewKeepsEveryCrownInside: on all 100 curriculum levels (start settings, tick 0, tier 0) at a 390 × 844
//     portrait and an 844 × 390 landscape viewport, the controller built with aspect w ÷ h projects every island's
//     crown centre (world(anchor) + (0, 0.08, 0), computed here independently) at least 22 points (the touch radius)
//     inside every edge of the viewport; `PROBE first-view <passed>/200` counts the level-viewport pairs that pass.
//   - squareAndWideViewsKeepTheR03G0406Camera: on ha-001, ha-041 and ha-081 the camera at aspect 1, at the default
//     aspect and at 844 ÷ 390 equals `SphereFraming.camera(orbit: BoundedOrbit(limits: orbitLimits(centre:radius:)),
//     radius:)` bit for bit (the R03-G04-06 construction), and its target, distance, yaw, pitch and field of view
//     equal `SphereFraming.authoredCamera(centre:radius:)`'s.
//   - portraitFirstViewResetsAndKeepsAMovedCamera: on ha-041 in portrait the orbit distance is
//     `authoredDistance(radius:aspect:)`; an orbit drag then the reset-view command returns exactly to the first view;
//     at the authored view a viewport change to landscape re-frames to the landscape first view; after a drag a
//     viewport change keeps yaw and pitch exactly and the distance clamped into the new limits (research D9: "a moved
//     camera keeps its orbit and gains the new limits").
//   - islandValuesCarryTheBridgeClause: every island element of ha-041 (mode, phase, fixed) at the start settings
//     reads its R03-G04-06 value, then "; bridges: " and, for each bridge touching the island in bridge order, its
//     1-based number, a space and the state words of `HarmonicArchipelagoInputMap.bridgeState(_:level:settings:)`,
//     joined by "; " (clarification 4); the state words also match an independent computation from
//     `ArchipelagoMembraneStates` and `HarmonicArchipelagoField.judge`. Exact literals at the curriculum target (every
//     bridge holds) and at the contrast setting (the target with island 1's mode tuned by −1, whose stored reason is
//     stone.0.0: bridge 1 misses stone 1).
//
// Every call of the API the lead adds (T-019) goes through `API` below, so names are aligned in one place. The
// viewport change is delivered through `handle(_:viewport:snapshot:state:tick:)` as a tap on an empty point of the
// new viewport, long after the drag (no double tap).
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene

@Suite struct HarmonicArchipelagoFirstViewTests {
    typealias Level = HarmonicArchipelagoLevel
    typealias Snapshot = ArchipelagoSceneSnapshot
    typealias Interaction = HarmonicArchipelagoInteraction
    typealias State = HarmonicArchipelagoState
    typealias Settings = ArchipelagoSettings
    typealias Entry = ArchipelagoCurriculumEntry

    /// The portrait and landscape viewports of SC-008, points.
    static let portrait: Vec2 = Vec2(390, 844)
    static let landscape: Vec2 = Vec2(844, 390)
    /// The touch radius a crown centre keeps from every edge (clarification 2), points.
    static let edgeMargin: Double = 22
    /// The crown centre's height above the anchor (R03-G04-04 `crownLift`).
    static let crownLift: Double = 0.08
    /// The levels of the square-view check.
    static let squareLevels: [String] = ["ha-001", "ha-041", "ha-081"]
    /// The level of the portrait, reset and accessibility checks.
    static let portraitLevel: String = "ha-041"

    /// A missing level or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: API (the lead aligns names here)

    enum API {
        /// The controller of `level` at the first view of a view of aspect `aspect` (T-019).
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            HarmonicArchipelagoInteraction(level: level, snapshot: snapshot, settings: .standard, aspect: aspect)
        }

        /// The R03-G04-06 controller (aspect defaulted).
        static func defaultInteraction(level: Level, snapshot: Snapshot) -> Interaction {
            HarmonicArchipelagoInteraction(level: level, snapshot: snapshot)
        }

        /// The reset-view command (key "0", the container's reset action).
        static func resetView(_ interaction: inout Interaction, state: State) -> ArchipelagoInteractionOutput {
            interaction.command(.resetView, state: state, tick: 1)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, state: State) -> ArchipelagoInteractionOutput {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state, tick: 1)
        }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = loadCatalog()

    static func loadCatalog() -> Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> {
        do {
            return .success(try ArchipelagoCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: ArchipelagoCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The snapshot of `level` at its start settings, tick 0, tier 0.
    static func startSnapshot(_ level: Level) throws -> Snapshot {
        try HarmonicArchipelagoSceneCompiler.compile(level, settings: level.startSettings, tick: 0, tier: 0)
    }

    /// A playing state of `level` at `settings` (no move spent).
    static func state(_ level: Level, settings: Settings) -> State {
        HarmonicArchipelagoState(levelFingerprint: level.fingerprint, settings: settings, movesSpent: 0, lastTick: 0,
                                 status: .playing)
    }

    // MARK: Geometry (written independently of the picker)

    /// The world point of a grid point: (x, z, −y) ÷ 16,384 (R03-G04-04 research D1).
    static func worldPoint(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x) / 16_384, Double(point.z) / 16_384, Double(-point.y) / 16_384)
    }

    /// The world crown centre of island `island`: world(anchor) + (0, 0.08, 0).
    static func crownCentre(_ level: Level, _ island: Int) -> Vec3 {
        worldPoint(level.islands[island].anchor) + Vec3(0, crownLift, 0)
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

    /// The drawing camera of the R03-G04-06 construction for `snapshot` and `limits`.
    static func drawingCamera(_ snapshot: Snapshot, limits: OrbitLimits) -> OrbitCamera {
        SphereFraming.camera(orbit: BoundedOrbit(limits: limits), radius: snapshot.boundsRadius)
    }

    /// The first point of a 14 × 24 lattice (30 points from the edges) that the picker names empty.
    static func emptyPoint(_ level: Level, snapshot: Snapshot, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let pickables: [Pickable] = HarmonicArchipelagoPicking.pickables(snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 23
        for row in 0..<24 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: (target: ArchipelagoPickTarget, point: Vec3?) = HarmonicArchipelagoPicking.target(
                    at: p, viewport: viewport, camera: camera, pickables: pickables, level: level,
                    touchRadius: edgeMargin)
                if case .empty = hit.target { return p }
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
        var time: Double = start
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .began, location: from, timestamp: time),
                       viewport: viewport, snapshot: snapshot, state: state)
        for k in 1...8 {
            time += 0.02
            let p: Vec2 = from + Vec2(12 * Double(k), 0)
            _ = API.handle(&interaction, PointerEvent(id: 1, phase: .moved, location: p, timestamp: time),
                           viewport: viewport, snapshot: snapshot, state: state)
        }
        time += 0.02
        _ = API.handle(&interaction, PointerEvent(id: 1, phase: .ended, location: from + Vec2(96, 0),
                                                  timestamp: time),
                       viewport: viewport, snapshot: snapshot, state: state)
    }

    /// A viewport change: one tap on an empty point of `viewport` at time `at` (far from any earlier tap).
    static func viewportChange(_ interaction: inout Interaction, level: Level, snapshot: Snapshot, state: State,
                               viewport: Vec2, at: Double) {
        let point: Vec2 = emptyPoint(level, snapshot: snapshot, camera: interaction.camera, viewport: viewport)
            ?? Vec2(viewport.x - 2, viewport.y - 2)
        _ = API.handle(&interaction, PointerEvent(id: 2, phase: .began, location: point, timestamp: at),
                       viewport: viewport, snapshot: snapshot, state: state)
        _ = API.handle(&interaction, PointerEvent(id: 2, phase: .ended, location: point, timestamp: at + 0.05),
                       viewport: viewport, snapshot: snapshot, state: state)
    }

    // MARK: US5 scenario 5, SC-008

    @Test func firstViewKeepsEveryCrownInside() throws {
        let curriculum: ArchipelagoCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let viewports: [Vec2] = [Self.portrait, Self.landscape]
        var passed: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            for viewport in viewports {
                let interaction: Interaction = API.interaction(level: level, snapshot: snapshot,
                                                               aspect: viewport.x / viewport.y)
                let camera: OrbitCamera = interaction.camera
                var all: Bool = true
                for island in level.islands.indices {
                    let centre: Vec3 = Self.crownCentre(level, island)
                    guard let p = Self.screen(centre, camera, viewport) else {
                        all = false
                        Issue.record("\(level.id) \(viewport.x)x\(viewport.y): island \(island + 1) behind the camera")
                        continue
                    }
                    let ok: Bool = Self.inside(p, viewport, margin: Self.edgeMargin)
                    #expect(ok, "\(level.id) \(viewport.x)x\(viewport.y): island \(island + 1) crown at \(p)")
                    if !ok { all = false }
                }
                if all { passed += 1 }
            }
        }
        print("PROBE first-view \(passed)/200")
        #expect(passed == 200)
    }

    // MARK: Clarification 2: aspect ≥ 1 keeps the R03-G04-06 camera bit for bit

    @Test func squareAndWideViewsKeepTheR03G0406Camera() throws {
        for id in Self.squareLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let limits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                                radius: snapshot.boundsRadius)
            let expected: OrbitCamera = Self.drawingCamera(snapshot, limits: limits)
            let square: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: 1)
            let wide: Interaction = API.interaction(level: level, snapshot: snapshot,
                                                    aspect: Self.landscape.x / Self.landscape.y)
            let plain: Interaction = API.defaultInteraction(level: level, snapshot: snapshot)
            #expect(square.camera == expected, "\(id): square camera")
            #expect(wide.camera == expected, "\(id): 844 x 390 camera")
            #expect(plain.camera == expected, "\(id): default-aspect camera")
            #expect(square.orbit == BoundedOrbit(limits: limits), "\(id): square orbit")
            #expect(wide.orbit == square.orbit, "\(id): wide orbit")
            let authored: OrbitCamera = SphereFraming.authoredCamera(centre: snapshot.boundsCentre,
                                                                     radius: snapshot.boundsRadius)
            let camera: OrbitCamera = square.camera
            #expect(camera.target == authored.target, "\(id): target")
            #expect(camera.distance == authored.distance, "\(id): distance")
            #expect(camera.yaw == authored.yaw, "\(id): yaw")
            #expect(camera.pitch == authored.pitch, "\(id): pitch")
            #expect(camera.fovY == authored.fovY, "\(id): field of view")
        }
    }

    // MARK: Research D9: portrait first view, reset, a moved camera kept

    @Test func portraitFirstViewResetsAndKeepsAMovedCamera() throws {
        let level: Level = try Self.entry(Self.portraitLevel).level
        let snapshot: Snapshot = try Self.startSnapshot(level)
        let state: State = HarmonicArchipelagoPlay(level: level).state
        let aspect: Double = Self.portrait.x / Self.portrait.y
        let portraitLimits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                                    radius: snapshot.boundsRadius, aspect: aspect)
        let landscapeLimits: OrbitLimits = SphereFraming.orbitLimits(centre: snapshot.boundsCentre,
                                                                     radius: snapshot.boundsRadius)
        let firstView: OrbitCamera = Self.drawingCamera(snapshot, limits: portraitLimits)
        let distance: Double = SphereFraming.authoredDistance(radius: snapshot.boundsRadius, aspect: aspect)

        var interaction: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: aspect)
        #expect(interaction.orbit.distance == distance)
        #expect(distance > SphereFraming.distanceFactor * snapshot.boundsRadius, "portrait backs off")
        #expect(interaction.orbit.limits == portraitLimits)
        #expect(interaction.camera == firstView)
        #expect(!interaction.orbit.isMoved)

        // A drag moves the camera; the reset view returns exactly to the first view.
        try Self.drag(&interaction, level: level, snapshot: snapshot, state: state, viewport: Self.portrait,
                      start: 1)
        #expect(interaction.orbit.isMoved, "the drag orbits")
        #expect(interaction.camera != firstView)
        let reset: ArchipelagoInteractionOutput = API.resetView(&interaction, state: state)
        #expect(reset.cameraChanged)
        #expect(interaction.camera == firstView, "reset returns to the portrait first view")
        #expect(!interaction.orbit.isMoved)

        // At the authored view a viewport change to landscape re-frames to the landscape first view.
        var still: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: aspect)
        Self.viewportChange(&still, level: level, snapshot: snapshot, state: state, viewport: Self.landscape, at: 10)
        #expect(still.orbit == BoundedOrbit(limits: landscapeLimits), "an unmoved camera is re-framed")
        #expect(still.camera == Self.drawingCamera(snapshot, limits: landscapeLimits))

        // A moved camera keeps its yaw and pitch on a viewport change, its distance clamped into the new limits.
        var moved: Interaction = API.interaction(level: level, snapshot: snapshot, aspect: aspect)
        try Self.drag(&moved, level: level, snapshot: snapshot, state: state, viewport: Self.portrait, start: 1)
        let before: BoundedOrbit = moved.orbit
        #expect(before.isMoved)
        Self.viewportChange(&moved, level: level, snapshot: snapshot, state: state, viewport: Self.landscape, at: 10)
        let after: BoundedOrbit = moved.orbit
        #expect(after.yaw == before.yaw, "yaw kept")
        #expect(after.pitch == before.pitch, "pitch kept")
        let range: ClosedRange<Double> = after.limits.distance
        let kept: Double = min(max(before.distance, range.lowerBound), range.upperBound)
        #expect(after.distance == kept, "distance kept within the limits")
        #expect(after.limits == landscapeLimits, "the moved camera gains the new limits (research D9)")
        #expect(after.isMoved)
    }

    // MARK: Clarification 4: island values carry the bridge clause

    /// The state words of `bridge` at `settings`, computed independently: "holds" or "unsafe" from
    /// `ArchipelagoMembraneStates`, then the judgement's detail when its reason names the bridge.
    static func stateWords(_ level: Level, _ bridge: Int, settings: Settings) -> String {
        let states: ArchipelagoMembraneStates = ArchipelagoMembraneStates(level: level, settings: settings)
        var text: String = states.held[bridge] ? "holds" : "unsafe"
        let judged: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: settings)
        if let reason = judged.reason {
            switch reason {
            case .missedStone(let b, let stone):
                if b == bridge { text += ", misses stone \(stone + 1)" }
            case .touchedVolume(let b, let volume):
                if b == bridge { text += ", touches storm \(volume + 1)" }
            case .crossing(let first, let second):
                if first == bridge { text += ", crosses bridge \(second + 1)" }
                if second == bridge { text += ", crosses bridge \(first + 1)" }
            }
        }
        return text
    }

    /// The clause of island `island`: "; bridges: " then "<b + 1> <words>" per touching bridge, joined by "; ".
    static func clause(_ level: Level, island: Int, settings: Settings) -> String {
        var parts: [String] = []
        for (index, bridge) in level.bridges.enumerated() where bridge.from == island || bridge.to == island {
            let words: String = HarmonicArchipelagoInputMap.bridgeState(index, level: level, settings: settings)
            #expect(words == stateWords(level, index, settings: settings), "\(level.id): bridge \(index + 1) words")
            parts.append("\(index + 1) " + words)
        }
        guard !parts.isEmpty else { return "" }
        return "; bridges: " + parts.joined(separator: "; ")
    }

    /// The R03-G04-06 values of the island elements (nothing pending), keyed by label.
    static func baseValues(_ level: Level, settings: Settings) -> [String: (island: Int, value: String)] {
        var values: [String: (island: Int, value: String)] = [:]
        for (island, spec) in level.islands.enumerated() {
            let modeIndex: Int = settings.modes[island]
            let step: Int = settings.steps[island]
            guard spec.isAdjustable else {
                values["Island \(island + 1), fixed"] = (island, "mode \(spec.modes[modeIndex]), step \(step + 1)")
                continue
            }
            if spec.hasModeControl {
                values["Island \(island + 1) mode"] =
                    (island, "mode \(spec.modes[modeIndex]), place \(modeIndex + 1) of \(spec.modes.count)")
            }
            if spec.hasPhaseControl {
                values["Island \(island + 1) phase"] = (island, "step \(step + 1) of \(spec.steps)")
            }
        }
        return values
    }

    /// The element values of `level` at `settings` keyed by label.
    static func elementValues(_ level: Level, settings: Settings) -> [String: String] {
        let controls: [ObjectControl] = HarmonicArchipelagoInputMap.controls(level: level,
                                                                             state: state(level, settings: settings),
                                                                             pending: nil)
        var values: [String: String] = [:]
        for control in controls { values[control.label] = control.value }
        return values
    }

    @Test func islandValuesCarryTheBridgeClause() throws {
        let entry: Entry = try Self.entry(Self.portraitLevel)
        let level: Level = entry.level
        #expect(level.bridges.count == 3)

        // Start settings: every island element is its R03-G04-06 value plus the clause.
        let start: Settings = level.startSettings
        let values: [String: String] = Self.elementValues(level, settings: start)
        let base: [String: (island: Int, value: String)] = Self.baseValues(level, settings: start)
        #expect(base.count == 6, "ha-041: two adjustable islands with two controls, two fixed islands")
        for (label, item) in base {
            let expected: String = item.value + Self.clause(level, island: item.island, settings: start)
            #expect(values[label] == expected, "ha-041 start: \(label)")
            #expect(expected.contains("; bridges: "), "ha-041: island \(item.island + 1) is on a bridge")
        }

        // The curriculum target: every bridge holds.
        let target: Settings = Settings(modes: [1, 0, 2, 0], steps: [2, 0, 3, 0])
        #expect(entry.target == target, "ha-041 target as stored")
        let solved: [String: String] = Self.elementValues(level, settings: target)
        #expect(solved["Island 1 mode"] == "mode 3, place 2 of 3; bridges: 1 holds; 2 holds")
        #expect(solved["Island 3 phase"] == "step 4 of 4; bridges: 2 holds; 3 holds")
        #expect(solved["Island 4, fixed"] == "mode 3, step 1; bridges: 3 holds")

        // The contrast: island 1's mode tuned by −1 from the target misses stone 1 of bridge 1 (stored stone.0.0).
        let contrast: Settings = Settings(modes: [0, 0, 2, 0], steps: [2, 0, 3, 0])
        let move: HarmonicArchipelagoPuzzle.Move? = entry.contrast?.move
        #expect(move == HarmonicArchipelagoPuzzle.Move(island: 0, phase: false, by: -1), "ha-041 contrast move")
        #expect(entry.contrast?.reason == .missedStone(bridge: 0, stone: 0), "ha-041 contrast reason")
        let broken: [String: String] = Self.elementValues(level, settings: contrast)
        #expect(broken["Island 2, fixed"] == "mode 1, step 1; bridges: 1 unsafe, misses stone 1")
    }
}
