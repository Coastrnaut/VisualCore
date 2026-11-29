// ErosionPainterGestureControllerTests — feature 524 (R02-G23-04) T-R02G2304-004 (FR-R02G2304-001 … 006, 009, 010,
// 012; SC-R02G2304-001, 002, 003, 006; clarifications Q2–Q5). The gesture controller driven by scripted pointer
// sequences on certified levels at several orbits and view sizes: taps with each tool send the tool's change once
// (previewed at touch-down; a refused change is still sent once and refused by the adapter with its reason code), taps
// on placed clouds clear them, taps on cells the tool cannot change inspect and a second tap clears, longer presses
// commit and 16-point drags cancel, a press released over another cell sends nothing, cloud drags send the clear and
// the rain over an accepted cell, the clear alone off the board and nothing (the refusal named) over a refused cell or
// with one action left, fixed clouds inspect and explain, gauge presses and scrubs show the epoch under the finger and
// never change the digest, a double tap on empty space resets the view, second fingers and cancels clear the preview
// and send nothing, gestures outside playing send no kernel action and give the stage's reason, unusable input is empty
// space, and 200 seeded previews (seed 2_524) equal the kernel's report of the changed arrangement or its refusal.
// Touch points come from the scene geometry (a cell's projected top centre, a cloud's projected centre, points along
// the ledger plate) through the orbit's camera and are confirmed with the picker's contract (`pick`, `cell`, `cast`,
// `epoch`), so the tests hold for any picker satisfying it. Host-run (`swift test`); explicit types, plain loops (CI
// type-check rule). Modelled on `MyceliumArchitectGestureControllerTests` (feature 514).
import Foundation
@testable import ErosionPainterCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreMath
import VisualCoreScenes

/// A deterministic SplitMix64 generator for the seeded cases.
private struct GestureRandom {
    /// The generator state.
    var state: UInt64

    /// The next 64 random bits.
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z: UInt64 = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A whole number 0 ..< `bound` (`bound` > 0).
    mutating func below(_ bound: Int) -> Int { Int(next() % UInt64(bound)) }
}

/// A scripted pointer sequence against one controller.
private struct GestureScript {
    /// The controller under test.
    var controller: ErosionPainterGestureController = ErosionPainterGestureController()
    /// The current event timestamp in seconds.
    var time: Double = 100
    /// The drawn snapshot passed with every event.
    var snapshot: ErosionPainterSceneSnapshot
    /// The view size in points.
    var viewSize: Vec2
    /// The tool passed with every event.
    var tool: ErosionPainterTool
    /// The orbit passed with every event.
    var orbit: ErosionPainterViewOrbit

    /// A script for `snapshot` in a view of `viewSize` with `tool` at `orbit`.
    init(snapshot: ErosionPainterSceneSnapshot, viewSize: Vec2, tool: ErosionPainterTool = .raise,
         orbit: ErosionPainterViewOrbit = .authored) {
        self.snapshot = snapshot
        self.viewSize = viewSize
        self.tool = tool
        self.orbit = orbit
    }

    /// Sends one event of pointer `id` in `phase` at `point`, `dt` seconds after the previous one.
    mutating func event(_ id: Int, _ phase: PointerPhase, _ point: Vec2,
                        dt: Double = 0.02) -> [ErosionPainterGestureAction] {
        time += dt
        let e: PointerEvent = PointerEvent(id: id, phase: phase, location: point, timestamp: time)
        let actions: [ErosionPainterGestureAction] = controller.handle(e, viewSize: viewSize, snapshot: snapshot,
                                                                       tool: tool, orbit: orbit)
        // As the presenter does: a turned orbit is stored and passed with the next event.
        for action in actions {
            if case .orbit(let turned) = action { orbit = turned }
        }
        return actions
    }

    /// A tap at `point` held `held` seconds.
    mutating func tap(_ point: Vec2, held: Double = 0.1) -> [ErosionPainterGestureAction] {
        let down: [ErosionPainterGestureAction] = event(1, .began, point, dt: 0.6)
        return down + event(1, .ended, point, dt: held)
    }

    /// A drag of pointer 1 from `from` to `to` in `steps` moves, released at `to`.
    mutating func drag(_ from: Vec2, _ to: Vec2, steps: Int = 8) -> [ErosionPainterGestureAction] {
        var actions: [ErosionPainterGestureAction] = event(1, .began, from, dt: 0.6)
        for step in 1...steps {
            let t: Double = Double(step) / Double(steps)
            let p: Vec2 = Vec2(from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t)
            actions += event(1, .moved, p)
        }
        actions += event(1, .ended, to)
        return actions
    }
}

@Suite struct ErosionPainterGestureControllerTests {
    typealias Controller = ErosionPainterGestureController
    typealias Action = ErosionPainterGestureAction
    typealias Core = ErosionPainterExperienceCore
    typealias Cell = ErosionPainterCell
    typealias Snapshot = ErosionPainterSceneSnapshot
    typealias Orbit = ErosionPainterViewOrbit
    typealias Geometry = ErosionPainterSceneGeometry

    /// The seed of every seeded test of this feature.
    static let seed: UInt64 = 2_524
    /// A phone-sized portrait view.
    static let phone: Vec2 = Vec2(390, 844)
    /// A tablet-sized landscape view.
    static let tablet: Vec2 = Vec2(1180, 820)
    /// The orbits the tests use: authored and two turned ones within bounds.
    static let orbits: [Orbit] = [.authored, Orbit(yaw: 0.45, pitch: 0.3), Orbit(yaw: -0.6, pitch: -0.2)]

    // MARK: Helpers

    /// The opening of level `number`.
    static func core(_ number: Int) throws -> Core { try Core.opening(number: number) }

    /// `core` after `control` with `values`, which must be accepted.
    static func accepted(_ core: Core, _ control: String, _ values: [Double] = []) -> Core {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        #expect(result.isAccepted, "\(control) \(values): \(result.code)")
        return next
    }

    /// The digest of `core` as the engine writes it.
    static func digest(_ core: Core) throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: Core.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// `world` in view points of a `viewSize` view at `orbit` (the orbit's camera, view coordinates 0 … 1 scaled).
    static func viewPoint(_ world: SIMD3<Double>, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        let camera: ErosionPainterCamera = orbit.camera(aspect: viewSize.x / viewSize.y)
        guard let p = Geometry.project(world, camera: camera) else { return nil }
        return Vec2(p.x * viewSize.x, p.y * viewSize.y)
    }

    /// The projected top centre of `cell` at its shown height when the picker picks that cell there; nil otherwise
    /// (hidden by a cloud, the gauge or a taller cell in front).
    static func cellPoint(_ cell: Cell, _ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        guard let p = viewPoint(Geometry.topCentre(cell, snapshot), viewSize: viewSize, orbit: orbit),
              ErosionPainterPicker.pick(p, viewSize: viewSize, snapshot: snapshot, orbit: orbit) == .cell(cell) else {
            return nil
        }
        return p
    }

    /// The projected top centre of `cell` when the picker's cell rule (clouds skipped) gives that cell there.
    static func dropPoint(_ cell: Cell, _ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        guard let p = viewPoint(Geometry.topCentre(cell, snapshot), viewSize: viewSize, orbit: orbit),
              ErosionPainterPicker.cell(p, viewSize: viewSize, snapshot: snapshot, orbit: orbit) == cell else {
            return nil
        }
        return p
    }

    /// The projected centre of the cloud over `cell` (at the cloud altitude) when the picker picks that cloud there.
    static func cloudPoint(_ cell: Cell, fixed: Bool, _ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        let c: SIMD3<Double> = Geometry.centre(cell, width: snapshot.level.width, height: snapshot.level.height,
                                               scale: snapshot.fitScale)
        let world: SIMD3<Double> = SIMD3(c.x, c.y, Geometry.cloudAltitude)
        guard let p = viewPoint(world, viewSize: viewSize, orbit: orbit),
              ErosionPainterPicker.pick(p, viewSize: viewSize, snapshot: snapshot, orbit: orbit)
                == .cloud(cell, fixed: fixed) else {
            return nil
        }
        return p
    }

    /// The `.send` actions of `actions` as (control, values).
    static func sends(_ actions: [Action]) -> [(control: String, values: [Double])] {
        var result: [(control: String, values: [Double])] = []
        for action in actions {
            if case .send(let control, let values) = action { result.append((control, values)) }
        }
        return result
    }

    /// The previews of `actions`.
    static func previews(_ actions: [Action]) -> [[ErosionPainterAction]] {
        var result: [[ErosionPainterAction]] = []
        for action in actions {
            if case .preview(let change) = action { result.append(change) }
        }
        return result
    }

    /// The values of `cell`.
    static func values(_ cell: Cell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// The kernel's own judgement of `actions` on `core`'s play, computed independently of the adapter and of
    /// `ErosionPainterPreview`: `.stage` outside playing; per action the change rule, then `.budget` when no more than
    /// that many actions are left; else the erosion report of the changed arrangement.
    static func kernelPreview(_ core: Core,
                              _ actions: [ErosionPainterAction]) -> Result<ErosionPainterReport, ErosionPainterError> {
        let play: ErosionPainterPlay = core.play
        guard play.stage == .playing else { return .failure(.stage) }
        var next: ErosionPainterArrangement = play.arrangement
        var index: Int = 0
        for action in actions {
            do throws(ErosionPainterError) {
                next = try ErosionPainterPlay.changed(play.level, next, by: action)
            } catch {
                return .failure(error)
            }
            if play.actionsLeft <= index { return .failure(.budget) }
            index += 1
        }
        return .success(ErosionPainterErosion.report(play.level, arrangement: next))
    }

    /// The expected change of a tap on cell `cell` with `tool` (independent of the controller): a terrain tool on an
    /// editable cell, rain on a cell without a cloud; nil otherwise.
    static func expectedChange(_ cell: Cell, _ snapshot: Snapshot,
                               _ tool: ErosionPainterTool) -> ErosionPainterAction? {
        let level: ErosionPainterLevel = snapshot.level
        switch tool {
        case .raise: return level.editable.contains(cell) ? .raise(cell) : nil
        case .lower: return level.editable.contains(cell) ? .lower(cell) : nil
        case .spillway: return level.editable.contains(cell) ? .spillway(cell) : nil
        case .rain:
            let clouded: Bool = snapshot.arrangement.clouds.contains(cell) || level.fixedRain.contains(cell)
            return clouded ? nil : .rain(cell)
        }
    }

    /// The first cell of `cells` with a visible point (``cellPoint(_:_:viewSize:orbit:)``).
    static func visible(_ cells: [Cell], _ snapshot: Snapshot, viewSize: Vec2,
                        orbit: Orbit) -> (cell: Cell, point: Vec2)? {
        for cell in cells {
            if let p = cellPoint(cell, snapshot, viewSize: viewSize, orbit: orbit) { return (cell, p) }
        }
        return nil
    }

    /// Every cell of `snapshot`'s level in row order.
    static func allCells(_ snapshot: Snapshot) -> [Cell] {
        var cells: [Cell] = []
        for row in 0..<snapshot.level.height {
            for column in 0..<snapshot.level.width { cells.append(Cell(column: column, row: row)) }
        }
        return cells
    }

    /// The cells of `snapshot` that are not editable, not rain sites and carry no cloud (a terrain tap inspects them
    /// and a cloud dropped there is refused).
    static func plainCells(_ snapshot: Snapshot) -> [Cell] {
        var cells: [Cell] = []
        for cell in allCells(snapshot) {
            let level: ErosionPainterLevel = snapshot.level
            if level.editable.contains(cell) || level.isRainSite(cell) || level.fixedRain.contains(cell)
                || snapshot.arrangement.clouds.contains(cell) { continue }
            cells.append(cell)
        }
        return cells
    }

    /// The rain sites of `snapshot` without a placed or fixed cloud.
    static func freeSites(_ snapshot: Snapshot) -> [Cell] {
        var cells: [Cell] = []
        for cell in snapshot.level.rainSites ?? [] {
            if snapshot.arrangement.clouds.contains(cell) || snapshot.level.fixedRain.contains(cell) { continue }
            cells.append(cell)
        }
        return cells
    }

    /// A point that picks empty space (and no cell) in `snapshot` at `orbit`.
    static func emptyPoint(_ snapshot: Snapshot, viewSize: Vec2, orbit: Orbit) -> Vec2? {
        let candidates: [Vec2] = [Vec2(8, 8), Vec2(viewSize.x - 8, 8), Vec2(8, viewSize.y - 8),
                                  Vec2(viewSize.x - 8, viewSize.y - 8)]
        for p in candidates
        where ErosionPainterPicker.pick(p, viewSize: viewSize, snapshot: snapshot, orbit: orbit) == .empty
            && ErosionPainterPicker.cell(p, viewSize: viewSize, snapshot: snapshot, orbit: orbit) == nil {
            return p
        }
        return nil
    }

    // MARK: Constants (FR-010)

    @Test func constantsEqualFeature514() {
        #expect(Controller.tapDistance == 10)
        #expect(Controller.dragDistance == 16)
        #expect(Controller.tapDuration == 0.5)
        #expect(Controller.doubleTapWindow == 0.35)
        #expect(Controller.doubleTapDistance == 22)
        #expect(abs(Controller.yawPerViewWidth - Double.pi / 2) < 1e-15)
        #expect(abs(Controller.pitchPerViewHeight - Double.pi / 3) < 1e-15)
        #expect(Controller.finishedReason == "The play is over: undo or go to the next level")
        #expect(Controller.notRunningReason == "The level is not being played")
        #expect(Controller.fixedCloudReason == "This cloud is fixed by the level")
        #expect(Controller.stageReason(.won) == Controller.finishedReason)
        #expect(Controller.stageReason(.failed) == Controller.finishedReason)
        #expect(Controller.stageReason(.result) == Controller.finishedReason)
        #expect(Controller.stageReason(.paused) == Controller.notRunningReason)
        #expect(Controller.stageReason(.loading) == Controller.notRunningReason)
        #expect(Controller.stageReason(.tutorial) == Controller.notRunningReason)
        let cell: Cell = Cell(column: 2, row: 3)
        #expect(Controller.send(.run) == nil)
        #expect(Controller.send(.raise(cell)) == .send("cell.raise", [2, 3]))
        #expect(Controller.send(.lower(cell)) == .send("cell.lower", [2, 3]))
        #expect(Controller.send(.spillway(cell)) == .send("cell.spillway", [2, 3]))
        #expect(Controller.send(.rain(cell)) == .send("cell.rain", [2, 3]))
        #expect(Controller.send(.clearRain(cell)) == .send("cell.clear", [2, 3]))
        #expect(Controller.refusalReason(.budget).contains("r02-g23.budget"))
        #expect(Controller.refusalReason(.action("not a rain site")).contains("r02-g23.action: not a rain site"))
        // Every declared send is an adapter control.
        for tool in ErosionPainterTool.allCases {
            guard case .send(let control, _) = Controller.send(tool.action(cell)) else {
                Issue.record("\(tool)")
                continue
            }
            #expect(control == tool.controlID && Core.actionIDs.contains(control))
        }
        #expect(Core.actionIDs.contains("cell.clear"))
    }

    // MARK: Taps (FR-001, 002, 005)

    @Test func tapsWithEachToolSendTheToolsChangeOnce() throws {
        let core: Core = try Self.core(1)
        let snapshot: Snapshot = core.snapshot(time: 0)
        for orbit in Self.orbits {
            let editable: (cell: Cell, point: Vec2) = try #require(
                Self.visible(snapshot.level.editable, snapshot, viewSize: Self.phone, orbit: orbit))
            for tool in [ErosionPainterTool.raise, .lower, .spillway] {
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, tool: tool,
                                                          orbit: orbit)
                let change: ErosionPainterAction = tool.action(editable.cell)
                let down: [Action] = script.event(1, .began, editable.point, dt: 1)
                #expect(down == [.preview([change])])
                #expect(script.controller.state == .cellPress)
                let up: [Action] = script.event(1, .ended, editable.point, dt: 0.1)
                #expect(up == [.send(tool.controlID, Self.values(editable.cell)), .clearPreview])
                #expect(script.controller.state == .idle)
                // Sent once: the adapter applies it or refuses it with the kernel's reason code.
                var applied: Core = core
                let result: ActionResult = applied.apply(ExperienceAction(control: tool.controlID,
                                                                          values: Self.values(editable.cell), step: 0))
                switch Self.kernelPreview(core, [change]) {
                case .success(let report):
                    #expect(result.isAccepted && applied.play.report == report && applied.play.actionsSpent == 1)
                case .failure(let error):
                    #expect(!result.isAccepted && result.code == "action.rule." + error.reasonCode)
                }
            }
            // Rain on a free rain site: one cell.rain, accepted.
            let site: (cell: Cell, point: Vec2) = try #require(
                Self.visible(Self.freeSites(snapshot), snapshot, viewSize: Self.phone, orbit: orbit))
            var rain: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, tool: .rain, orbit: orbit)
            #expect(rain.tap(site.point) == [.preview([.rain(site.cell)]), .send("cell.rain", Self.values(site.cell)),
                                             .clearPreview])
            let rained: Core = Self.accepted(core, "cell.rain", Self.values(site.cell))
            #expect(rained.play.arrangement.clouds == [site.cell])
            // Rain off the rain sites is still sent once (the kernel decides) and refused with its reason code.
            let plain: (cell: Cell, point: Vec2) = try #require(
                Self.visible(Self.plainCells(snapshot), snapshot, viewSize: Self.phone, orbit: orbit))
            var off: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, tool: .rain, orbit: orbit)
            #expect(off.tap(plain.point) == [.preview([.rain(plain.cell)]), .send("cell.rain", Self.values(plain.cell)),
                                             .clearPreview])
            #expect(core.previewReport([.rain(plain.cell)]) == .failure(.action("not a rain site")))
            var refused: Core = core
            let result: ActionResult = refused.apply(ExperienceAction(control: "cell.rain",
                                                                      values: Self.values(plain.cell), step: 0))
            #expect(!result.isAccepted && result.code == "action.rule.r02-g23.action")
            #expect(try Self.digest(refused) == Self.digest(core))
            // A terrain tool on a cell that is not editable inspects it.
            var inspect: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, tool: .lower,
                                                       orbit: orbit)
            #expect(inspect.tap(plain.point) == [.inspect(plain.cell)])
        }
    }

    @Test func tapOnAPlacedCloudSendsOneClear() throws {
        let opening: Core = try Self.core(1)
        let site: Cell = try #require(Self.freeSites(opening.snapshot(time: 0)).first)
        let placed: Core = Self.accepted(opening, "cell.rain", Self.values(site))
        let snapshot: Snapshot = placed.snapshot(time: 0)
        var checked: Int = 0
        for orbit in Self.orbits {
            guard let point = Self.cloudPoint(site, fixed: false, snapshot, viewSize: Self.phone, orbit: orbit) else {
                continue
            }
            for tool in ErosionPainterTool.allCases {
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, tool: tool,
                                                          orbit: orbit)
                let down: [Action] = script.event(1, .began, point, dt: 1)
                #expect(down == [.preview([.clearRain(site)])])
                #expect(script.controller.state == .cloudPress)
                #expect(script.event(1, .ended, point, dt: 0.1) == [.send("cell.clear", Self.values(site)),
                                                                    .clearPreview])
            }
            checked += 1
        }
        #expect(checked >= 2)
        let cleared: Core = Self.accepted(placed, "cell.clear", Self.values(site))
        #expect(cleared.play.arrangement.clouds.isEmpty)
    }

    @Test func longPressCommitsAndDragCancelsThePreview() throws {
        let snapshot: Snapshot = try Self.core(1).snapshot(time: 0)
        let editable: (cell: Cell, point: Vec2) = try #require(
            Self.visible(snapshot.level.editable, snapshot, viewSize: Self.tablet, orbit: .authored))
        // A press held 0.9 s with 4 points of travel still commits (under 16 points, over the same cell).
        let nudge: Vec2 = Vec2(editable.point.x + 4, editable.point.y)
        #expect(ErosionPainterPicker.pick(nudge, viewSize: Self.tablet, snapshot: snapshot, orbit: .authored)
                == .cell(editable.cell))
        var held: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.tablet)
        var actions: [Action] = held.event(1, .began, editable.point, dt: 1)
        actions += held.event(1, .moved, nudge, dt: 0.4)
        actions += held.event(1, .ended, nudge, dt: 0.5)
        #expect(actions == [.preview([.raise(editable.cell)]), .send("cell.raise", Self.values(editable.cell)),
                            .clearPreview])
        // Moving 16 points cancels the preview once; the release sends nothing, even back over the cell.
        var moved: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.tablet)
        var drag: [Action] = moved.event(1, .began, editable.point, dt: 1)
        drag += moved.event(1, .moved, Vec2(editable.point.x, editable.point.y + 16))
        #expect(drag == [.preview([.raise(editable.cell)]), .clearPreview])
        drag = moved.event(1, .moved, editable.point)
        drag += moved.event(1, .ended, editable.point)
        #expect(drag.isEmpty)
        #expect(moved.controller.state == .idle)
    }

    /// A press lifted under 16 points away but over a neighbouring cell sends nothing; inside the same cell it sends.
    @Test func pressReleasedOverAnotherCellSendsNothing() throws {
        let snapshot: Snapshot = try Self.core(21).snapshot(time: 0)
        var checked: Int = 0
        for orbit in Self.orbits {
            let editable: (cell: Cell, point: Vec2) = try #require(
                Self.visible(snapshot.level.editable, snapshot, viewSize: Self.phone, orbit: orbit))
            // Walk in each direction from the cell's point to the first point that no longer picks the cell.
            let directions: [Vec2] = [Vec2(1, 0), Vec2(-1, 0), Vec2(0, 1), Vec2(0, -1)]
            var done: Bool = false
            for direction in directions where !done {
                var edge: Double? = nil
                var d: Double = 0
                while d < 12 {
                    let p: Vec2 = Vec2(editable.point.x + direction.x * d, editable.point.y + direction.y * d)
                    if ErosionPainterPicker.pick(p, viewSize: Self.phone, snapshot: snapshot, orbit: orbit)
                        != .cell(editable.cell) {
                        edge = d
                        break
                    }
                    d += 0.25
                }
                guard let boundary = edge, boundary >= 2 else { continue }
                let inside: Vec2 = Vec2(editable.point.x + direction.x * (boundary - 1.5),
                                        editable.point.y + direction.y * (boundary - 1.5))
                let outside: Vec2 = Vec2(editable.point.x + direction.x * (boundary + 1.5),
                                         editable.point.y + direction.y * (boundary + 1.5))
                guard case .cell(let other) = ErosionPainterPicker.pick(outside, viewSize: Self.phone,
                                                                        snapshot: snapshot, orbit: orbit),
                      other != editable.cell else { continue }
                var across: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
                var actions: [Action] = across.event(1, .began, inside, dt: 1)
                actions += across.event(1, .moved, outside)
                actions += across.event(1, .ended, outside)
                #expect(actions == [.preview([.raise(editable.cell)]), .clearPreview])
                #expect(across.controller.state == .idle)
                var within: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
                var kept: [Action] = within.event(1, .began, inside, dt: 1)
                kept += within.event(1, .moved, editable.point)
                kept += within.event(1, .ended, editable.point)
                #expect(kept == [.preview([.raise(editable.cell)]), .send("cell.raise", Self.values(editable.cell)),
                                 .clearPreview])
                done = true
            }
            if done { checked += 1 }
        }
        #expect(checked >= 2)
    }

    @Test func tapInspectsACellAndASecondTapClears() throws {
        let snapshot: Snapshot = try Self.core(1).snapshot(time: 0)
        for orbit in Self.orbits {
            let plain: (cell: Cell, point: Vec2) = try #require(
                Self.visible(Self.plainCells(snapshot), snapshot, viewSize: Self.tablet, orbit: orbit))
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.tablet, orbit: orbit)
            #expect(script.tap(plain.point) == [.inspect(plain.cell)])
            #expect(script.controller.state == .idle)
            script.snapshot = snapshot.inspecting(plain.cell)
            #expect(script.tap(plain.point) == [.inspect(nil)])
            // A long press or a drag on the cell inspects nothing.
            #expect(script.tap(plain.point, held: 0.6).isEmpty)
            #expect(script.drag(plain.point, Vec2(plain.point.x + 30, plain.point.y)).isEmpty)
        }
    }

    // MARK: Clouds (FR-003)

    /// Level 2 (two clouds allowed, two rain sites) with a cloud on its first free site.
    static func cloudLevel() throws -> (core: Core, source: Cell, target: Cell) {
        let opening: Core = try Self.core(2)
        let sites: [Cell] = Self.freeSites(opening.snapshot(time: 0))
        #expect(opening.play.level.maxClouds >= 1 && sites.count >= 2)
        let core: Core = Self.accepted(opening, "cell.rain", Self.values(sites[0]))
        return (core, sites[0], sites[1])
    }

    @Test func cloudDragToAnAcceptedSiteSendsTheClearAndTheRain() throws {
        let setup: (core: Core, source: Cell, target: Cell) = try Self.cloudLevel()
        let snapshot: Snapshot = setup.core.snapshot(time: 0)
        let move: [ErosionPainterAction] = [.clearRain(setup.source), .rain(setup.target)]
        var checked: Int = 0
        for orbit in Self.orbits {
            guard let from = Self.cloudPoint(setup.source, fixed: false, snapshot, viewSize: Self.phone, orbit: orbit),
                  let to = Self.dropPoint(setup.target, snapshot, viewSize: Self.phone, orbit: orbit),
                  (to - from).length >= 40 else { continue }
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
            var actions: [Action] = script.event(1, .began, from, dt: 1)
            for step in 1...10 {
                let t: Double = Double(step) / 10
                actions += script.event(1, .moved, Vec2(from.x + (to.x - from.x) * t, from.y + (to.y - from.y) * t))
            }
            #expect(script.controller.state == .cloudDrag)
            #expect(Self.previews(actions).first == [.clearRain(setup.source)])
            #expect(Self.previews(actions).last == move)
            #expect(Self.sends(actions).isEmpty)
            // Consecutive previews differ (a preview is sent only when it changes).
            let shown: [[ErosionPainterAction]] = Self.previews(actions)
            for index in 1..<max(shown.count, 1) { #expect(shown[index] != shown[index - 1]) }
            let up: [Action] = script.event(1, .ended, to)
            #expect(up == [.send("cell.clear", Self.values(setup.source)),
                           .send("cell.rain", Self.values(setup.target)), .clearPreview])
            #expect(script.controller.state == .idle)
            // The adapter accepts both in turn, ending with exactly the previewed report.
            let previewed: Result<ErosionPainterReport, ErosionPainterError> = setup.core.previewReport(move)
            #expect(previewed == Self.kernelPreview(setup.core, move))
            let cleared: Core = Self.accepted(setup.core, "cell.clear", Self.values(setup.source))
            let moved: Core = Self.accepted(cleared, "cell.rain", Self.values(setup.target))
            #expect(moved.play.arrangement.clouds == [setup.target])
            #expect(previewed == .success(moved.play.report))
            checked += 1
        }
        #expect(checked >= 2)
    }

    @Test func cloudDragOffTheBoardSendsOnlyTheClear() throws {
        let setup: (core: Core, source: Cell, target: Cell) = try Self.cloudLevel()
        let snapshot: Snapshot = setup.core.snapshot(time: 0)
        var checked: Int = 0
        for orbit in Self.orbits {
            guard let from = Self.cloudPoint(setup.source, fixed: false, snapshot, viewSize: Self.phone, orbit: orbit),
                  let empty = Self.emptyPoint(snapshot, viewSize: Self.phone, orbit: orbit) else { continue }
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
            let actions: [Action] = script.drag(from, empty)
            let sent: [(control: String, values: [Double])] = Self.sends(actions)
            #expect(sent.count == 1)
            #expect(sent.first?.control == "cell.clear" && sent.first?.values == Self.values(setup.source))
            #expect(Self.previews(actions).last == [.clearRain(setup.source)])
            #expect(actions.last == .clearPreview)
            // Dragged away and back over the source: nothing is sent.
            var back: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
            let source: Vec2 = try #require(Self.dropPoint(setup.source, snapshot, viewSize: Self.phone, orbit: orbit))
            var round: [Action] = back.event(1, .began, from, dt: 1)
            round += back.event(1, .moved, empty)
            round += back.event(1, .moved, source)
            round += back.event(1, .ended, source)
            #expect(Self.sends(round).isEmpty)
            #expect(round.last == .clearPreview)
            checked += 1
        }
        #expect(checked >= 2)
    }

    @Test func cloudDragToARefusedCellOrWithoutBudgetSendsNothingAndNamesTheRefusal() throws {
        let setup: (core: Core, source: Cell, target: Cell) = try Self.cloudLevel()
        let snapshot: Snapshot = setup.core.snapshot(time: 0)
        // A cell off the rain sites: "not a rain site".
        var refusedChecked: Int = 0
        for orbit in Self.orbits {
            guard let from = Self.cloudPoint(setup.source, fixed: false, snapshot, viewSize: Self.phone,
                                             orbit: orbit) else { continue }
            var target: (cell: Cell, point: Vec2)? = nil
            for cell in Self.plainCells(snapshot) {
                if let p = Self.dropPoint(cell, snapshot, viewSize: Self.phone, orbit: orbit), (p - from).length >= 40 {
                    target = (cell, p)
                    break
                }
            }
            guard let plain = target else { continue }
            let move: [ErosionPainterAction] = [.clearRain(setup.source), .rain(plain.cell)]
            let refusal: ErosionPainterError = .action("not a rain site")
            #expect(Self.kernelPreview(setup.core, move) == .failure(refusal))
            #expect(setup.core.previewReport(move) == .failure(refusal))
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
            let actions: [Action] = script.drag(from, plain.point)
            #expect(Self.sends(actions).isEmpty)
            #expect(Self.previews(actions).last == move)
            #expect(Array(actions.suffix(2)) == [.clearPreview, .explain(Controller.refusalReason(refusal))])
            refusedChecked += 1
        }
        #expect(refusedChecked >= 2)
        // One action left: the move needs two, so the kernel refuses with the budget.
        var spent: Core = setup.core
        let editable: Cell = try #require(spent.play.level.editable.first)
        var raise: Bool = false
        while spent.play.actionsLeft > 1 {
            raise.toggle()
            spent = Self.accepted(spent, raise ? "cell.raise" : "cell.lower", Self.values(editable))
        }
        let poor: Snapshot = spent.snapshot(time: 0)
        let move: [ErosionPainterAction] = [.clearRain(setup.source), .rain(setup.target)]
        #expect(spent.previewReport(move) == .failure(.budget))
        #expect(Self.kernelPreview(spent, move) == .failure(.budget))
        var budgetChecked: Int = 0
        for orbit in Self.orbits {
            guard let from = Self.cloudPoint(setup.source, fixed: false, poor, viewSize: Self.phone, orbit: orbit),
                  let to = Self.dropPoint(setup.target, poor, viewSize: Self.phone, orbit: orbit),
                  (to - from).length >= 40 else { continue }
            var script: GestureScript = GestureScript(snapshot: poor, viewSize: Self.phone, orbit: orbit)
            let actions: [Action] = script.drag(from, to)
            #expect(Self.sends(actions).isEmpty)
            #expect(Array(actions.suffix(2)) == [.clearPreview, .explain(Controller.refusalReason(.budget))])
            budgetChecked += 1
        }
        #expect(budgetChecked >= 2)
    }

    @Test func fixedCloudsInspectAndExplainButNeverMove() throws {
        let snapshot: Snapshot = try Self.core(1).snapshot(time: 0)
        let fixed: Cell = try #require(snapshot.level.fixedRain.first)
        var checked: Int = 0
        for orbit in Self.orbits {
            guard let point = Self.cloudPoint(fixed, fixed: true, snapshot, viewSize: Self.phone, orbit: orbit) else {
                continue
            }
            for tool in ErosionPainterTool.allCases {
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, tool: tool,
                                                          orbit: orbit)
                let down: [Action] = script.event(1, .began, point, dt: 1)
                #expect(down.isEmpty)
                #expect(script.controller.state == .fixedCloudPress)
                #expect(script.event(1, .ended, point, dt: 0.1) == [.inspect(fixed)])
                script.snapshot = snapshot.inspecting(fixed)
                #expect(script.tap(point) == [.inspect(nil)])
                let drag: [Action] = script.drag(point, Vec2(point.x + 60, point.y + 120))
                #expect(drag == [.explain(Controller.fixedCloudReason)])
            }
            checked += 1
        }
        #expect(checked >= 2)
        // The rain tool on the fixed cloud's own cell inspects it.
        let below: Vec2? = Self.cellPoint(fixed, snapshot, viewSize: Self.phone, orbit: .authored)
        if let p = below {
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, tool: .rain)
            #expect(script.tap(p) == [.inspect(fixed)])
        }
    }

    // MARK: Gauge (FR-004)

    @Test func gaugePressesAndScrubsShowTheEpochAndNeverChangeTheDigest() throws {
        let opening: Core = try Self.core(1)
        let site: Cell = try #require(Self.freeSites(opening.snapshot(time: 0)).first)
        let rained: Core = Self.accepted(opening, "cell.rain", Self.values(site))
        var finished: Core = rained
        _ = finished.apply(ExperienceAction(control: "erosion.run", values: [], step: 0))
        #expect(finished.play.stage != .playing)
        for core in [rained, finished] {
            let snapshot: Snapshot = core.snapshot(time: 0)
            #expect(snapshot.epochsRun >= 2)
            for orbit in Self.orbits {
                // Points along the projected plate's axis, left to right.
                var along: [Vec2] = []
                var step: Int = 0
                while step <= 188 {
                    let world: SIMD3<Double> = SIMD3(-0.94 + 0.01 * Double(step), -1.12, 0)
                    step += 1
                    guard let p = Self.viewPoint(world, viewSize: Self.phone, orbit: orbit) else { continue }
                    if ErosionPainterPicker.pick(p, viewSize: Self.phone, snapshot: snapshot, orbit: orbit) == .gauge {
                        along.append(p)
                    }
                }
                #expect(along.count >= 20, "\(along.count) at \(orbit)")
                guard along.count >= 2 else { continue }
                // A tap shows the epoch under the finger.
                let centre: Vec2 = along[along.count / 2]
                var tapper: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
                let plane: Vec2 = try #require(ErosionPainterPicker.cast(centre, viewSize: Self.phone, orbit: orbit))
                let epoch: Int = ErosionPainterPicker.epoch(atPlaneX: plane.x, epochsRun: snapshot.epochsRun)
                #expect(tapper.tap(centre) == [.showEpoch(epoch)])
                #expect(tapper.tap(centre, held: 0.8) == [.showEpoch(epoch)])
                // A scrub from the left end to the right end sends each changed epoch under the finger, nothing else.
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: orbit)
                var actions: [Action] = script.event(1, .began, along[0], dt: 1)
                #expect(script.controller.state == .gaugePress)
                var expected: [Action] = []
                var last: Int? = nil
                for index in 1..<along.count {
                    let p: Vec2 = along[index]
                    actions += script.event(1, .moved, p)
                    guard (p - along[0]).length >= Controller.dragDistance else { continue }
                    let c: Vec2 = try #require(ErosionPainterPicker.cast(p, viewSize: Self.phone, orbit: orbit))
                    let value: Int = ErosionPainterPicker.epoch(atPlaneX: c.x, epochsRun: snapshot.epochsRun)
                    if value != last {
                        expected.append(.showEpoch(value))
                        last = value
                    }
                }
                #expect(script.controller.state == .scrub)
                actions += script.event(1, .ended, along[along.count - 1])
                #expect(actions == expected)
                #expect(expected.count >= 2)
                var shown: Core = core
                for action in actions {
                    guard case .showEpoch(let value) = action else { continue }
                    let result: ActionResult = shown.apply(ExperienceAction(control: "erosion.show",
                                                                            values: [Double(value)], step: 0))
                    #expect(result.isAccepted)
                    #expect(shown.shownEpoch == value)
                }
                #expect(try Self.digest(shown) == Self.digest(core))
            }
        }
    }

    // MARK: View (FR-008)

    @Test func doubleTapOnEmptySpaceResetsTheView() throws {
        let snapshot: Snapshot = try Self.core(1).snapshot(time: 0)
        let turned: Orbit = Orbit(yaw: 0.3, pitch: 0.1)
        let empty: Vec2 = try #require(Self.emptyPoint(snapshot, viewSize: Self.phone, orbit: turned))
        let near: Vec2 = Vec2(empty.x + (empty.x < 100 ? 5 : -5), empty.y)
        #expect(ErosionPainterPicker.pick(near, viewSize: Self.phone, snapshot: snapshot, orbit: turned) == .empty)
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone, orbit: turned)
        var actions: [Action] = script.event(1, .began, empty, dt: 1) + script.event(1, .ended, empty, dt: 0.05)
        #expect(actions.isEmpty)
        #expect(script.controller.state == .idle)
        actions = script.event(1, .began, near, dt: 0.1) + script.event(1, .ended, near, dt: 0.05)
        #expect(actions == [.resetView])
        // A completed double tap starts no new one; a slow or far second tap does nothing.
        actions = script.event(1, .began, empty, dt: 0.05) + script.event(1, .ended, empty, dt: 0.05)
        #expect(actions.isEmpty)
        actions = script.event(1, .began, empty, dt: 0.4) + script.event(1, .ended, empty, dt: 0.05)
        #expect(actions.isEmpty)
        let far: Vec2 = Vec2(empty.x, empty.y + (empty.y < 100 ? 30 : -30))
        if ErosionPainterPicker.pick(far, viewSize: Self.phone, snapshot: snapshot, orbit: turned) == .empty {
            actions = script.event(1, .began, empty, dt: 1) + script.event(1, .ended, empty, dt: 0.05)
                + script.event(1, .began, far, dt: 0.05) + script.event(1, .ended, far, dt: 0.05)
            #expect(actions.isEmpty)
        }
    }

    // MARK: Second fingers, cancels, outside playing (FR-009; SC-002)

    @Test func secondFingerCancelsAndOrbits() throws {
        let snapshot: Snapshot = try Self.core(1).snapshot(time: 0)
        let editable: (cell: Cell, point: Vec2) = try #require(
            Self.visible(snapshot.level.editable, snapshot, viewSize: Self.phone, orbit: .authored))
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        var actions: [Action] = script.event(1, .began, editable.point, dt: 1)
        #expect(actions == [.preview([.raise(editable.cell)])])
        let second: Vec2 = Vec2(editable.point.x + 80, editable.point.y)
        let cancel: [Action] = script.event(2, .began, second)
        #expect(cancel == [.clearPreview])
        #expect(script.controller.state == .orbiting)
        // Both fingers right by a tenth of the width, then up by a twentieth of the height.
        let turn: [Action] = script.event(1, .moved, Vec2(editable.point.x + 39, editable.point.y))
            + script.event(2, .moved, Vec2(second.x + 39, second.y))
        #expect(turn.count == 2)
        #expect(abs(script.orbit.yaw - 0.1 * Double.pi / 2) < 1e-9)
        #expect(script.orbit.pitch == 0)
        let lift: [Action] = script.event(1, .moved, Vec2(editable.point.x + 39, editable.point.y - 42.2))
            + script.event(2, .moved, Vec2(second.x + 39, second.y - 42.2))
        #expect(lift.count == 2)
        #expect(abs(script.orbit.pitch - 0.05 * Double.pi / 3) < 1e-9)
        actions = script.event(1, .ended, editable.point) + script.event(2, .ended, second)
        #expect(actions.isEmpty)
        #expect(script.controller.state == .idle)
        // The orbit stays within bounds however far the fingers go; nothing is ever sent.
        var far: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        let first: [Action] = far.event(1, .began, Vec2(100, 100), dt: 1) + far.event(2, .began, Vec2(200, 100))
        let wild: [Action] = far.event(1, .moved, Vec2(5000, -9000)) + far.event(2, .moved, Vec2(5100, -9000))
        #expect(Self.sends(first + wild).isEmpty)
        var turned: Int = 0
        for action in wild {
            guard case .orbit(let orbit) = action else { continue }
            #expect(orbit == orbit.clamped() && orbit.isWithinBounds)
            turned += 1
        }
        #expect(turned >= 1)
        #expect(far.orbit.yaw == Orbit.yawRange.upperBound)
    }

    @Test func cancelledTouchClearsThePreviewAndSendsNothing() throws {
        let setup: (core: Core, source: Cell, target: Cell) = try Self.cloudLevel()
        let snapshot: Snapshot = setup.core.snapshot(time: 0)
        let editable: (cell: Cell, point: Vec2) = try #require(
            Self.visible(snapshot.level.editable, snapshot, viewSize: Self.phone, orbit: .authored))
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        var actions: [Action] = script.event(1, .began, editable.point, dt: 1)
        actions += script.event(1, .cancelled, editable.point)
        #expect(actions == [.preview([.raise(editable.cell)]), .clearPreview])
        if let from = Self.cloudPoint(setup.source, fixed: false, snapshot, viewSize: Self.phone, orbit: .authored),
           let to = Self.dropPoint(setup.target, snapshot, viewSize: Self.phone, orbit: .authored) {
            actions = script.event(1, .began, from, dt: 1)
            actions += script.event(1, .moved, to)
            actions += script.event(1, .cancelled, to)
            #expect(Self.sends(actions).isEmpty)
            #expect(actions.last == .clearPreview)
        }
        #expect(script.controller.state == .idle)
        _ = script.event(1, .began, editable.point, dt: 1)
        script.controller.cancel()
        #expect(script.controller.state == .idle)
        #expect(script.event(1, .ended, editable.point).isEmpty)
    }

    @Test func gesturesOutsidePlayingSendNoKernelAction() throws {
        let setup: (core: Core, source: Cell, target: Cell) = try Self.cloudLevel()
        var failed: Core = setup.core
        _ = failed.apply(ExperienceAction(control: "erosion.run", values: [], step: 0))
        var pausedPlay: ErosionPainterPlay = setup.core.play
        try pausedPlay.handle(.pause)
        let paused: Snapshot = Snapshot(play: pausedPlay, shownEpoch: 0, levelNumber: 2, time: 0)
        var cases: [Snapshot] = [paused]
        if failed.play.stage != .playing { cases.append(failed.snapshot(time: 0)) }
        var random: GestureRandom = GestureRandom(state: Self.seed)
        for snapshot in cases {
            #expect(snapshot.stage != .playing)
            let reason: String = Controller.stageReason(snapshot.stage)
            let editable: (cell: Cell, point: Vec2) = try #require(
                Self.visible(snapshot.level.editable, snapshot, viewSize: Self.phone, orbit: .authored))
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
            #expect(script.tap(editable.point) == [.inspect(editable.cell), .explain(reason)])
            var targets: [Vec2] = [editable.point]
            if let cloud = Self.cloudPoint(setup.source, fixed: false, snapshot, viewSize: Self.phone,
                                           orbit: .authored) {
                #expect(script.tap(cloud) == [.inspect(setup.source), .explain(reason)])
                #expect(script.drag(cloud, Vec2(cloud.x + 40, cloud.y + 140)) == [.explain(reason)])
                targets.append(cloud)
            }
            for cell in Self.allCells(snapshot) {
                if let p = Self.cellPoint(cell, snapshot, viewSize: Self.phone, orbit: .authored) { targets.append(p) }
            }
            if let fixed = snapshot.level.fixedRain.first,
               let p = Self.cloudPoint(fixed, fixed: true, snapshot, viewSize: Self.phone, orbit: .authored) {
                targets.append(p)
            }
            targets.append(Vec2(8, 8))
            // 100 seeded gestures from every target with every tool: never a kernel action, never a preview.
            for _ in 0..<100 {
                let from: Vec2 = targets[random.below(targets.count)]
                let to: Vec2 = targets[random.below(targets.count)]
                script.tool = ErosionPainterTool.allCases[random.below(ErosionPainterTool.allCases.count)]
                let kind: Int = random.below(3)
                var actions: [Action] = []
                if kind == 0 {
                    actions = script.tap(from)
                } else if kind == 1 {
                    actions = script.drag(from, to)
                } else {
                    actions = script.event(1, .began, from, dt: 1) + script.event(2, .began, to)
                        + script.event(2, .moved, Vec2(to.x + 30, to.y)) + script.event(1, .ended, from)
                        + script.event(2, .ended, to)
                }
                #expect(Self.sends(actions).isEmpty)
                #expect(Self.previews(actions).isEmpty)
            }
        }
        #expect(cases.count == 2)
    }

    @Test func unusableInputIsEmptySpace() throws {
        let snapshot: Snapshot = try Self.core(1).snapshot(time: 0)
        let sizes: [Vec2] = [Vec2(0, 0), Vec2(Double.nan, 800), Vec2(390, Double.infinity), Vec2(-10, 50)]
        for size in sizes {
            var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: size)
            #expect(script.tap(Vec2(100, 100)).isEmpty)
            #expect(script.drag(Vec2(100, 100), Vec2(300, 400)).isEmpty)
        }
        var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: Self.phone)
        #expect(script.tap(Vec2(Double.nan, 10)).isEmpty)
        #expect(script.tap(Vec2(10, Double.infinity)).isEmpty)
    }

    // MARK: Previews (FR-006; SC-006)

    @Test func twoHundredSeededPreviewsEqualTheKernel() throws {
        var random: GestureRandom = GestureRandom(state: Self.seed)
        let numbers: [Int] = [1, 2, 22, 41, 63, 87, 100]
        let views: [Vec2] = [Self.phone, Self.tablet]
        var previewsChecked: Int = 0
        var refusals: Int = 0
        var moves: Int = 0
        var round: Int = 0
        while previewsChecked < 200 && round < 80 {
            let number: Int = numbers[round % numbers.count]
            round += 1
            var core: Core = try Self.core(number)
            let level: ErosionPainterLevel = core.play.level
            // A random reachable arrangement: random arrangement actions (refused ones change nothing).
            let tries: Int = random.below(level.budget)
            for _ in 0..<tries {
                var options: [ErosionPainterAction] = []
                for cell in level.editable { options += [.raise(cell), .lower(cell), .spillway(cell)] }
                for cell in level.rainSites ?? [] { options.append(.rain(cell)) }
                for cell in core.play.arrangement.clouds { options.append(.clearRain(cell)) }
                guard let send = Controller.send(options[random.below(options.count)]),
                      case .send(let control, let values) = send else { continue }
                _ = core.apply(ExperienceAction(control: control, values: values, step: 0))
            }
            let snapshot: Snapshot = core.snapshot(time: 0)
            let orbit: Orbit = Self.orbits[round % Self.orbits.count]
            let view: Vec2 = views[round % views.count]
            // The cells tried: the editable cells, the rain sites, the fixed rain and eight seeded cells.
            let every: [Cell] = Self.allCells(snapshot)
            var sample: [Cell] = level.editable + (level.rainSites ?? []) + level.fixedRain
            for _ in 0..<8 { sample.append(every[random.below(every.count)]) }
            var cellTargets: [(cell: Cell, point: Vec2)] = []
            for cell in sample {
                if let p = Self.cellPoint(cell, snapshot, viewSize: view, orbit: orbit) {
                    cellTargets.append((cell, p))
                }
            }
            var cloudTargets: [(cell: Cell, point: Vec2)] = []
            for cell in snapshot.arrangement.clouds {
                if let p = Self.cloudPoint(cell, fixed: false, snapshot, viewSize: view, orbit: orbit) {
                    cloudTargets.append((cell, p))
                }
            }
            var dropTargets: [(cell: Cell, point: Vec2)] = []
            for cell in sample {
                if let p = Self.dropPoint(cell, snapshot, viewSize: view, orbit: orbit) {
                    dropTargets.append((cell, p))
                }
            }
            guard !cellTargets.isEmpty else { continue }
            for _ in 0..<10 {
                let kind: Int = cloudTargets.isEmpty ? 0 : random.below(3)
                let tool: ErosionPainterTool = ErosionPainterTool.allCases[random.below(4)]
                var script: GestureScript = GestureScript(snapshot: snapshot, viewSize: view, tool: tool, orbit: orbit)
                var actions: [Action] = []
                var expected: [ErosionPainterAction]? = nil
                if kind == 0 {
                    let target: (cell: Cell, point: Vec2) = cellTargets[random.below(cellTargets.count)]
                    actions = script.tap(target.point)
                    if let change = Self.expectedChange(target.cell, snapshot, tool) { expected = [change] }
                } else if kind == 1 {
                    let target: (cell: Cell, point: Vec2) = cloudTargets[random.below(cloudTargets.count)]
                    actions = script.tap(target.point)
                    expected = [.clearRain(target.cell)]
                } else {
                    let source: (cell: Cell, point: Vec2) = cloudTargets[random.below(cloudTargets.count)]
                    let drop: (cell: Cell, point: Vec2) = dropTargets[random.below(dropTargets.count)]
                    guard drop.cell != source.cell, (drop.point - source.point).length >= 40 else { continue }
                    actions = script.drag(source.point, drop.point)
                    expected = [.clearRain(source.cell), .rain(drop.cell)]
                    moves += 1
                }
                guard let change = expected else {
                    #expect(Self.previews(actions).isEmpty && Self.sends(actions).isEmpty)
                    #expect(actions.count == 1)
                    continue
                }
                #expect(Self.previews(actions).last == change, "level \(number) \(change)")
                let previewed: Result<ErosionPainterReport, ErosionPainterError> = core.previewReport(change)
                let kernel: Result<ErosionPainterReport, ErosionPainterError> = Self.kernelPreview(core, change)
                #expect(previewed == kernel, "level \(number) \(change)")
                // The presenter's preview never changes the digest (every eighth case, to keep the test short).
                if previewsChecked % 8 == 0 {
                    var shown: Core = core
                    shown.setPreview(change)
                    #expect(try Self.digest(shown) == Self.digest(core))
                }
                // What is sent: each action once for a tap or an accepted move; nothing for a refused move.
                let sent: [(control: String, values: [Double])] = Self.sends(actions)
                var applied: Core = core
                var expectedSends: Int = change.count
                if change.count == 2, case .failure = kernel { expectedSends = 0 }
                #expect(sent.count == expectedSends, "level \(number) \(change): \(sent)")
                var lastResult: ActionResult = .accepted
                for (index, item) in sent.enumerated() {
                    #expect(Controller.send(change[index]) == .send(item.control, item.values))
                    lastResult = applied.apply(ExperienceAction(control: item.control, values: item.values, step: 0))
                }
                switch kernel {
                case .success(let report):
                    #expect(lastResult.isAccepted && applied.play.report == report, "level \(number) \(change)")
                case .failure(let error):
                    if sent.count == 1 {
                        #expect(!lastResult.isAccepted && lastResult.code == "action.rule." + error.reasonCode)
                        #expect(try Self.digest(applied) == Self.digest(core))
                    } else {
                        #expect(actions.last == .explain(Controller.refusalReason(error)))
                    }
                    refusals += 1
                }
                previewsChecked += 1
            }
        }
        #expect(previewsChecked >= 200)
        #expect(refusals >= 1)
        #expect(moves >= 10)
    }
}
