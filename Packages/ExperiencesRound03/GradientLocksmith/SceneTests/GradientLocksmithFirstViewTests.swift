// GradientLocksmithFirstViewTests — feature R03-G06-07 T-R03G0607-021 (agent E) (research D1, D11; SC-008; US5;
// spec clarifications 4 and 5; contracts/guide.md §Scene). Host tests of the first view of
// `GradientLocksmithInteraction` and of the clash clause of the wheel accessibility values, modelled on
// ColorAlchemySpiresFirstViewTests (R03-G05-07).
//
// Checked:
//   - firstViewKeepsEveryBlockAndPegInside: on all 100 curriculum levels (start snapshot, tier 0) at a 390 × 844
//     portrait and an 844 × 390 landscape viewport, the controller built with aspect w ÷ h projects the top-face
//     centre of every glass block (wheel w, spoke q: radius 0.50 + 0.60 w + 0.25 at θ_q, y the kind's height) and
//     the top of every peg head (seam radius 1.05 + 0.60 s at θ_q, y 0.36), computed here independently, at least
//     22 points inside every edge of the viewport (clarification 4); its camera shares target, distance, yaw, pitch
//     and field of view bit for bit with `SphereFraming.authoredCamera(centre:radius:aspect:)`;
//     `PROBE first-view <passed>/200` counts the level-viewport pairs that pass.
//   - squareViewKeepsTheAuthoredCamera: on gl-001, gl-021, gl-061 and gl-081 the camera at aspect 1 and at the
//     default aspect equals `SphereFraming.camera(orbit: BoundedOrbit(limits: orbitLimits(centre:radius:)),
//     radius:)` bit for bit, and its target, distance, yaw, pitch and field of view equal
//     `SphereFraming.authoredCamera(centre:radius:)`'s bit for bit (only near and far may differ by design).
//   - resetViewReturnsToTheFirstView: on gl-021 and gl-061 in portrait and landscape an orbit drag from an empty
//     point moves the camera; the reset-view command reports the change, sends nothing and returns exactly to the
//     first view.
//   - wheelValuesCarryTheClashClause: on gl-021, offsets with a seam clash (the start or the first single free-wheel
//     turn that gives one) make every wheel's value its R03-G06-06 value plus, when it borders a clash, "; " and the
//     clause of clarification 5 ("same hue as wheel k at spoke q" / "… at spokes q1, q2", neighbour w − 1 first,
//     groups joined by "; "), computed here from the judgement; the element values and the readings agree; the
//     curriculum target (open, no clash) carries no clause.
//
// Every call of the controller and input map goes through `API` below, so names are aligned in one place.
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import GradientLocksmithCore
import GradientLocksmithScene

@Suite struct GradientLocksmithFirstViewTests {
    typealias Level = GradientLocksmithLevel
    typealias Snapshot = LockSceneSnapshot
    typealias Interaction = GradientLocksmithInteraction
    typealias State = GradientLocksmithState
    typealias Output = LockInteractionOutput
    typealias Entry = LockCurriculumEntry
    typealias Lock = GradientLocksmithLock

    /// The portrait and landscape viewports of SC-008, points.
    static let portrait: Vec2 = Vec2(390, 844)
    static let landscape: Vec2 = Vec2(844, 390)
    /// The touch radius a block or peg point keeps from every edge (clarification 4), points.
    static let edgeMargin: Double = 22
    /// World geometry of R03-G06-04, written independently: core inner radius, wheel pitch, half the ring width,
    /// seam 0's centre radius and the peg head's top.
    static let coreRadius: Double = 0.50
    static let wheelPitch: Double = 0.60
    static let halfRing: Double = 0.25
    static let seamBase: Double = 1.05
    static let pegTop: Double = 0.36
    /// The levels of the square-view check, and of the reset check.
    static let squareLevels: [String] = ["gl-001", "gl-021", "gl-061", "gl-081"]
    static let resetLevels: [String] = ["gl-021", "gl-061"]
    /// The level of the clash clause (clarification 5).
    static let clashLevel: String = "gl-021"

    /// A missing level or fixture precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: API (the lead aligns names here)

    enum API {
        /// The controller of `level` at the first view of a view of aspect `aspect`.
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            GradientLocksmithInteraction(level: level, snapshot: snapshot, settings: .standard, aspect: aspect)
        }

        /// The R03-G06-06 controller (aspect defaulted).
        static func defaultInteraction(level: Level, snapshot: Snapshot) -> Interaction {
            GradientLocksmithInteraction(level: level, snapshot: snapshot)
        }

        static func resetView(_ interaction: inout Interaction, state: State, tick: Int) -> Output {
            interaction.command(.resetView, state: state, tick: tick)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, state: State, tick: Int) -> Output {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state, tick: tick)
        }

        static func wheelValue(_ wheel: Int, level: Level, offsets: LockOffsets) -> String {
            GradientLocksmithInputMap.wheelValue(wheel, level: level, offsets: offsets)
        }

        static func wheelReading(_ wheel: Int, level: Level, offsets: LockOffsets) -> String {
            GradientLocksmithInputMap.wheelReading(wheel, level: level, offsets: offsets)
        }

        static func clashes(_ wheel: Int, level: Level, offsets: LockOffsets) -> String {
            GradientLocksmithInputMap.clashes(wheel, level: level, offsets: offsets)
        }

        static func controls(level: Level, state: State) -> [ObjectControl] {
            GradientLocksmithInputMap.controls(level: level, state: state)
        }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<LockCurriculum, LockCurriculumError> = loadCatalog()

    static func loadCatalog() -> Result<LockCurriculum, LockCurriculumError> {
        do {
            return .success(try LockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: LockCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The snapshot of `level` at its start offsets, tier 0.
    static func startSnapshot(_ level: Level) throws -> Snapshot {
        try GradientLocksmithSceneCompiler.compile(level, offsets: level.startOffsets, tier: 0)
    }

    /// A playing state of `level` at `offsets` (no move spent).
    static func state(_ level: Level, offsets: LockOffsets) -> State {
        State(levelFingerprint: level.fingerprint, offsets: offsets, movesSpent: 0, lastTick: 0, status: .playing)
    }

    // MARK: Geometry (written independently of the compiler and the picker)

    /// The world point at radius `radius` on spoke `spoke` of `sectors` (θ = 2π q ÷ S clockwise from −z), height y.
    static func spokePoint(radius: Double, spoke: Int, sectors: Int, y: Double) -> Vec3 {
        let theta: Double = 2 * Double.pi * Double(spoke) / Double(sectors)
        return Vec3(radius * sin(theta), y, -radius * cos(theta))
    }

    /// The block height of a wheel kind: fixed 0.10, free 0.18, geared 0.14.
    static func blockTop(_ kind: WheelKind) -> Double {
        switch kind {
        case .fixed: return 0.10
        case .free: return 0.18
        case .geared: return 0.14
        }
    }

    /// The named points of clarification 4: every block's top-face centre, then every peg head's top.
    static func firstViewPoints(_ level: Level) -> [(name: String, world: Vec3)] {
        var points: [(name: String, world: Vec3)] = []
        for wheel in 0..<level.wheels.count {
            let radius: Double = coreRadius + wheelPitch * Double(wheel) + halfRing
            let y: Double = blockTop(level.wheels[wheel].kind)
            for spoke in 0..<level.sectors {
                points.append(("block \(wheel + 1).\(spoke + 1)",
                               spokePoint(radius: radius, spoke: spoke, sectors: level.sectors, y: y)))
            }
        }
        for pin in 0..<level.pins.count {
            let lockPin: LockPin = level.pins[pin]
            let radius: Double = seamBase + wheelPitch * Double(lockPin.seam)
            points.append(("peg \(pin + 1)",
                           spokePoint(radius: radius, spoke: lockPin.spoke, sectors: level.sectors, y: pegTop)))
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
        let pickables: [Pickable] = GradientLocksmithPicking.pickables(snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 23
        for row in 0..<24 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: LockPick = GradientLocksmithPicking.pick(at: p, viewport: viewport, camera: camera,
                                                                  pickables: pickables, level: level,
                                                                  touchRadius: edgeMargin)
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

    @Test func firstViewKeepsEveryBlockAndPegInside() throws {
        let curriculum: LockCurriculum = try Self.loaded.get()
        #expect(curriculum.entries.count == 100)
        let viewports: [Vec2] = [Self.portrait, Self.landscape]
        var passed: Int = 0
        for entry in curriculum.entries {
            let level: Level = entry.level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let points: [(name: String, world: Vec3)] = Self.firstViewPoints(level)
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

    // MARK: Square and default views keep the R03-G06-06 camera bit for bit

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
            #expect(Self.sameView(camera, GradientLocksmithSceneCompiler.camera(snapshot)), "\(id): stills camera")
        }
    }

    // MARK: US5: reset view returns to the first view

    @Test func resetViewReturnsToTheFirstView() throws {
        for id in Self.resetLevels {
            let level: Level = try Self.entry(id).level
            let snapshot: Snapshot = try Self.startSnapshot(level)
            let state: State = Self.state(level, offsets: level.startOffsets)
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

    // MARK: Clarification 5, research D11: wheel values carry the clash clause

    /// The R03-G06-06 value of `wheel` at `offsets` (kind; sector; "shows …" over its seams' pin spokes), written
    /// independently.
    static func baseValue(_ level: Level, _ wheel: Int, offsets: LockOffsets) -> String {
        let lockWheel: LockWheel = level.wheels[wheel]
        var groups: [String] = []
        switch lockWheel.kind {
        case .fixed: groups.append("fixed")
        case .free: groups.append("free")
        case .geared:
            let side: String = lockWheel.sign == -1 ? "against it" : "with it"
            groups.append("geared on wheel \((lockWheel.driver ?? 0) + 1), \(side)")
        }
        groups.append("sector \(offsets.wheels[wheel] + 1) of \(level.sectors)")
        var spokes: Set<Int> = []
        for pin in level.pins where pin.seam == wheel || pin.seam + 1 == wheel { spokes.insert(pin.spoke) }
        if !spokes.isEmpty {
            var parts: [String] = []
            for spoke in spokes.sorted() {
                let hue: HueStep = Lock.shown(level, offsets: offsets, wheel: wheel, spoke: spoke)
                parts.append("\(hue.name) at spoke \(spoke + 1)")
            }
            groups.append("shows " + parts.joined(separator: ", "))
        }
        return groups.joined(separator: "; ")
    }

    /// The clause of clarification 5 for `wheel`, from the judgement's conflicts: per neighbour (w − 1 over seam
    /// w − 1, then w + 1 over seam w) with clashes, "same hue as wheel <k + 1> at spoke <q + 1>" or "… at spokes
    /// <q1 + 1>, <q2 + 1>" (ascending), joined by "; "; "" when there is none.
    static func clause(_ level: Level, _ wheel: Int, offsets: LockOffsets) -> String {
        let conflicts: [LockReason] = Lock.judge(level, offsets: offsets).conflicts
        var groups: [String] = []
        let sides: [(seam: Int, neighbour: Int)] = [(wheel - 1, wheel - 1), (wheel, wheel + 1)]
        for side in sides {
            var numbers: [Int] = []
            for conflict in conflicts {
                guard case .conflict(let seam, let spoke) = conflict, seam == side.seam else { continue }
                numbers.append(spoke + 1)
            }
            guard !numbers.isEmpty else { continue }
            numbers.sort()
            var words: [String] = []
            for number in numbers { words.append(String(number)) }
            let noun: String = numbers.count == 1 ? "spoke" : "spokes"
            groups.append("same hue as wheel \(side.neighbour + 1) at \(noun) \(words.joined(separator: ", "))")
        }
        return groups.joined(separator: "; ")
    }

    /// The offsets of the constructed clash: the start when it clashes, else the first single turn of a free wheel
    /// (free wheels in order, 1 … S − 1 steps) that leaves an unpinned seam place in conflict.
    static func clashOffsets(_ level: Level) -> LockOffsets? {
        if !Lock.judge(level, offsets: level.startOffsets).conflicts.isEmpty { return level.startOffsets }
        for wheel in level.freeWheels {
            for steps in 1..<level.sectors {
                let offsets: LockOffsets = Lock.turned(level, offsets: level.startOffsets, wheel: wheel, by: steps)
                if !Lock.judge(level, offsets: offsets).conflicts.isEmpty { return offsets }
            }
        }
        return nil
    }

    /// Checks every wheel's value, element value and reading at `offsets`; returns how many wheels carry a clause.
    static func checkWheels(_ level: Level, offsets: LockOffsets, tag: String) -> Int {
        var elements: [Int: String] = [:]
        for control in API.controls(level: level, state: state(level, offsets: offsets))
        where control.id < level.wheels.count {
            elements[control.id] = control.value
        }
        var carrying: Int = 0
        for wheel in 0..<level.wheels.count {
            let base: String = baseValue(level, wheel, offsets: offsets)
            let expectedClause: String = clause(level, wheel, offsets: offsets)
            let expected: String = expectedClause.isEmpty ? base : "\(base); \(expectedClause)"
            let value: String = API.wheelValue(wheel, level: level, offsets: offsets)
            #expect(API.clashes(wheel, level: level, offsets: offsets) == expectedClause, "\(tag) wheel \(wheel + 1)")
            #expect(value == expected, "\(tag) wheel \(wheel + 1): value")
            #expect(elements[wheel] == expected, "\(tag) wheel \(wheel + 1): element value")
            #expect(API.wheelReading(wheel, level: level, offsets: offsets) == "Wheel \(wheel + 1), \(expected)",
                    "\(tag) wheel \(wheel + 1): reading")
            if !expectedClause.isEmpty {
                carrying += 1
                #expect(value.contains("; same hue as wheel "), "\(tag) wheel \(wheel + 1): clause wording")
            } else {
                #expect(!value.contains("same hue as"), "\(tag) wheel \(wheel + 1): no clause")
            }
        }
        return carrying
    }

    @Test func wheelValuesCarryTheClashClause() throws {
        let entry: Entry = try Self.entry(Self.clashLevel)
        let level: Level = entry.level
        let clash: LockOffsets = try #require(Self.clashOffsets(level), "\(level.id): a constructed clash")
        let conflicts: Int = Lock.judge(level, offsets: clash).conflicts.count
        #expect(conflicts >= 1)
        // Each conflict names two wheels, so at least two wheels carry a clause.
        let carrying: Int = Self.checkWheels(level, offsets: clash, tag: "\(level.id) clash")
        #expect(carrying >= 2, "\(level.id): both sides of a clash carry the clause")

        // The curriculum target opens the lock: no clash, so no clause on any wheel.
        #expect(Lock.judge(level, offsets: entry.target).conflicts.isEmpty, "\(level.id): the target is open")
        let none: Int = Self.checkWheels(level, offsets: entry.target, tag: "\(level.id) target")
        #expect(none == 0, "\(level.id): a lock without clashes carries no clause")
    }
}
