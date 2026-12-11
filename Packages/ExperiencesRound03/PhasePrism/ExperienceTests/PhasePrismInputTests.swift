// PhasePrismInputTests — feature R03-G08-06 T-R03G0806-026 (agent G), still path of T-R03G0806-028
// (FR-R03G0806-001 … 012; SC-R03G0806-001, 004, 007, 008; US1 … US4; research D1 … D7, D10; data-model.md
// §PrismKeyCommand, §Accessibility elements, §Highlight coverage (drawing); contracts/interaction.md
// §PhasePrismExperience (iOS)). The iOS bridge of the pure controller and the highlighted and previewed frames,
// modelled on BesselFountainInputTests (R03-G07-06):
//   - inputViewMatchesThePureController (FR-007 … 010; SC-004): `PhasePrismInputView` (the shared
//     `SceneInteractionView<PhasePrismInteraction>`) over pp-001 and pp-081 at their start states, 390 × 844 points:
//       - `update(level:snapshot:state:tick:)` stamps the state's last tick, or the given tick;
//       - 16 key commands in table order with the inputs and modifier flags of `PhasePrismInputMap.bindings` and of
//         research D7's table spelled with the UIKit constants (Tab, ⇧Tab, P, ⇧P, B, ⇧B, T, ⇧T, → ←, Escape, ⌘Z,
//         ⇧⌘Z, ⌘R, Space, 0), 16 distinct non-empty titles, each routed back by `SceneKeyCommands.command(of:in:)` and
//         by the input map; a sequence that uses all 15 command kinds, each sent through `perform(_:)` after resolving
//         its key, gives the outputs, selection, pending step and camera of the pure `command(_:state:tick:)`;
//       - the accessibility elements of data-model.md: per chamber i the id i ("Chamber i + 1") and per packet p the
//         id 100 + p ("Packet p + 1"), both adjustable (a locked dial too, so an adjustment answers); per ring r the id
//         1000 + r ("Bead for packet …") and per trap t the id 2000 + t ("Trap at layer …"), static text; values
//         `chamberValue`, `sourceValue`, `ringValue` and `cageValue` of the start setting; the custom actions of
//         `SceneHistoryCommand.actionNames`; frames at least the 44-pt touch target holding the view's own model
//         frame; no "Reset view" until a camera drag on empty space, then "Reset view", which returns the authored
//         camera;
//       - by the UIKit element and by `performAccessibility(id:action:)`: increment, decrement, increment of a dial
//         that steps both ways at the start setting (three actions), every named action of that dial's control,
//         increment of a locked dial (none), activate of chamber 0, ring 0 and (when the level has traps) cage 0
//         (none): each the pure `accessibility(_:control:state:tick:)` outputs;
//       - synthetic pointer events through `send(_:)` (the path the touch handlers forward to): a tap on the first
//         chamber, the first ring and (when there are traps) the first cage a view point picks (the double-tap window
//         run out through `time(now:)`) selects it and sends nothing; a sweep of 1.5 step travels on a steppable dial
//         (around the chamber's hub ring when it is usable at the touch-down point, else to the right for +1 and to the
//         left for −1, research D1; before release the pending step (v, ±1) and `previewSetting` =
//         `PhasePrismCrystal.stepped(…)`; on release one `.phase(chamber:direction:tick:)` or
//         `.harmonic(packet:direction:tick:)`), the same sweep cancelled by `cancelGesture()` before release (no
//         action, nothing pending), and a camera drag on empty space: each the pure `handle(_:viewport:snapshot:state:
//         tick:)` and `cancel()` outputs.
//     Prints `PROBE input-view <id> keys=<n> elements=<n> chambers=<n> packets=<n> rings=<n> cages=<n>
//     tap=<selection> ring=<selection> cage=<selection> sweep=<action> reset=<bool>`.
//   - highlightOnTheFallbackChangesNothing (spec edge case "Lit drawing fell back to unlit"): with the lit program
//     forced to fail, `setHighlight` of a chamber, a ring and a cage leaves the flat frame byte-equal.
//   - selectionStills (FR-006, FR-012; SC-007, SC-008; T-026 and the still path of T-028): pp-001, pp-041 and pp-081
//     at their start settings (the play's first picture), tier 0, beat 0, 512 × 512 px. On the lit drawing alone (no
//     glow): a chamber selection draws that chamber in the chambers variant (class 8) and every other part in its base
//     class, a source selection that source in class 9, a ring selection the rings part in class 10, a cage selection
//     (when the level has traps) the cages part in class 7; each highlight changes the frame (a ring or cage hidden
//     behind a chamber from the authored camera is skipped for the next; a cage need show in only one of the levels
//     with traps, `PROBE input-cages levels=<n> shown=<n>`), no mesh is recoded, one variant program is built per
//     variant used, and clearing restores the plain frame with every part back in its base class. The pure
//     controller at 512 × 512 sweeping a steppable dial previews `PhasePrismCrystal.stepped(…)`. Through the
//     presentation (the drawing wrapped in the tier's glow, as `effectScene(...)` builds it) three stills are drawn:
//     the chamber selection, the ring selection and the pending-step preview (that dial selected and
//     `update(setting:)` at the preview setting); each prints `PROBE input-still <id>-<kind> sha256=<hex>` (kind
//     chamber, ring or preview) and, when `VC_WRITE_STILLS` names a folder (`RegressionFixtures.stillsFolder`; the
//     runner passes `TEST_RUNNER_VC_WRITE_STILLS`; by convention docs/apps/phase-prism/stills-input/<runtime>/), is
//     written there as <id>-<kind>.png.
// The SC-007 checks that a highlighted chamber, source, ring and cage match `PrismShading` within 2/255 and that the
// five R03-G08-05 lit stills are unchanged with nothing selected are `PhasePrismLookParityTests.
// highlightGridsMatchTheTwin` and `unselectedLitStillsAreUnchanged` (they reuse `PhasePrismLitStillTests.measure`).
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops. Every use
// of an API drafted in parallel (the input view and `setHighlight`) goes through one helper of the "Seams" section,
// so a renamed entry point changes one line. The pointer scripts, pickable sampling, accessibility probes, output
// log and still publishing are the shared kits (`ScenePointerScript`, `PickableSampling`, `SceneOutputLog` in
// VisualCoreScenes; `SceneAccessibilityProbe`, `mountForTesting`, `deliveredTime` in VisualCoreUI; `StillProbe`).
#if os(iOS)
import Foundation
import PhasePrismCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import PhasePrismExperience
@testable import PhasePrismScene

/// Collects every output the input view hands to `onOutput` (test only; the shared `SceneOutputLog`).
typealias PrismOutputLog = SceneOutputLog<PrismInteractionOutput>

@Suite(.serialized) @MainActor struct PhasePrismInputTests {
    /// The input view's viewport, points (portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The levels of the input-view checks: the smallest and the largest band.
    static let inputIDs: [String] = ["pp-001", "pp-081"]
    /// The least encoded-luminance rise of a highlighted chamber, source, ring or cage (SC-007).
    static let luminanceRise: Double = 0.05

    /// The mean encoded-luminance rise of `lit` over `plain` on the pixels whose colour differs (0 when none does).
    ///
    /// Range: two stills of one size. Cost: O(pixels). Deterministic.
    static func rise(_ lit: StillImage, over plain: StillImage) -> Double {
        var pixels: [Int] = []
        let count: Int = min(lit.rgba.count, plain.rgba.count) / 4
        for pixel in 0..<count {
            let k: Int = pixel * 4
            if lit.rgba[k] != plain.rgba[k] || lit.rgba[k + 1] != plain.rgba[k + 1]
                || lit.rgba[k + 2] != plain.rgba[k + 2] {
                pixels.append(pixel)
            }
        }
        guard !pixels.isEmpty else { return 0 }
        return PixelStatistics.encodedLuminance(lit.rgba, pixels: pixels)
            - PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
    }

    /// The mean HSV-saturation rise (encoded channels) of `lit` over `plain` on the pixels whose colour differs (0
    /// when none does): how far an over-white part moved towards its role colour.
    ///
    /// Range: two stills of one size. Cost: O(pixels). Deterministic.
    static func saturationRise(_ lit: StillImage, over plain: StillImage) -> Double {
        func saturation(_ rgba: [UInt8], _ k: Int) -> Double {
            let high: Double = Double(max(rgba[k], rgba[k + 1], rgba[k + 2]))
            let low: Double = Double(min(rgba[k], rgba[k + 1], rgba[k + 2]))
            return high > 0 ? (high - low) / high : 0
        }
        var sum: Double = 0
        var changed: Int = 0
        let count: Int = min(lit.rgba.count, plain.rgba.count) / 4
        for pixel in 0..<count {
            let k: Int = pixel * 4
            if lit.rgba[k] != plain.rgba[k] || lit.rgba[k + 1] != plain.rgba[k + 1]
                || lit.rgba[k + 2] != plain.rgba[k + 2] {
                sum += saturation(lit.rgba, k) - saturation(plain.rgba, k)
                changed += 1
            }
        }
        return changed > 0 ? sum / Double(changed) : 0
    }

    /// `value` with four decimals (a PROBE field).
    ///
    /// Range: any finite value. Cost: O(1). Deterministic.
    static func format(_ value: Double) -> String {
        String(format: "%.4f", value)
    }

    /// The rows of the key table (15 kinds in 16 bindings, research D7).
    static let keyRows: Int = 16
    /// The command kinds of the key table.
    static let keyKinds: Int = 15
    /// The still edge in pixels.
    static let size: Int = 512
    /// The levels drawn as selection stills (SC-008).
    static let stillIDs: [String] = ["pp-001", "pp-041", "pp-081"]
    /// The largest frame difference between the view's elements and its model, points.
    static let frameTolerance: Double = 0.5
    /// The least element edge: the shared touch target.
    static let touchTarget: Double = 44
    /// The edge margin of a usable view point, points.
    static let margin: Double = 20
    /// The least distance of a sweep's touch-down from the projected hub centre, points (above the touch radius).
    static let twistClearance: Double = 30
    /// The most mesh vertices tried per part when resolving a view point.
    static let vertexLimit: Int = 400
    /// The moves of a synthetic sweep or camera drag.
    static let dragMoves: Int = 6
    /// The step travel share of one sweep move: 6 × 0.25 = 1.5 step travels (count clamped to ±1).
    static let travelShare: Double = 0.25
    /// The accessibility and pick id bases (contract `PhasePrismPicking`).
    static let sourceBase: Int = PhasePrismPicking.sourceBase
    static let ringElementBase: Int = PhasePrismPicking.ringElementBase
    static let cageElementBase: Int = PhasePrismPicking.cageElementBase
    static let ringsID: Int = PhasePrismPicking.ringsID
    static let cagesID: Int = PhasePrismPicking.cagesID
    /// The highlight variant program classes (contract: 7 cages, 8 chambers, 9 sources, 10 rings).
    static let cagesVariant: Int = 7
    static let chambersVariant: Int = 8
    static let sourcesVariant: Int = 9
    static let ringsVariant: Int = 10

    /// The curriculum entry, level, start state, start snapshot and pickables of one case.
    struct Fixture {
        let entry: PrismCurriculumEntry
        let level: PhasePrismLevel
        let state: PrismPlayState
        let snapshot: PrismSceneSnapshot
        let pickables: [Pickable]
    }

    /// A dial of the level that steps in `direction` at a setting, with the setting the step gives.
    struct DialStep {
        let variable: PrismVariable
        let direction: Int
        let setting: PrismSetting
    }

    // MARK: - Seams (the only uses of the APIs drafted in parallel)

    /// A fresh input view (contract: `init(settings: .standard)`).
    static func newView() -> PhasePrismInputView {
        PhasePrismInputView()
    }

    /// Hands `fixture` to `view` (contract: `update(level:snapshot:state:tick:)`).
    static func update(_ view: PhasePrismInputView, _ fixture: Fixture, tick: Int? = nil) {
        view.update(level: fixture.level, snapshot: fixture.snapshot, state: fixture.state, tick: tick)
    }

    /// The view's controller (contract: `SceneInteractionView.driver`).
    static func controller(_ view: PhasePrismInputView) -> PhasePrismInteraction? {
        view.driver
    }

    /// The view's own element model (contract: `SceneInteractionView.elementModel()`).
    static func viewModel(_ view: PhasePrismInputView) -> [SceneElement] {
        view.elementModel()
    }

    /// The lit drawing's highlight (contract: `PhasePrismLitDrawing.setHighlight(_:gain:)`).
    static func highlight(_ drawing: PhasePrismLitDrawing, _ selection: PrismSelection?,
                          gain: Double = PrismInputSettings.standard.highlightGain) {
        drawing.setHighlight(selection, gain: gain)
    }

    /// The program class the shared drawing built for part (`kind`, `index`), nil when none is built.
    static func programClass(_ drawing: PhasePrismLitDrawing, _ kind: PrismPartKind, _ index: Int) -> Int? {
        drawing.programClass(kind, index)
    }

    // MARK: - Helpers

    /// `id` at its start state, compiled at its start setting and tier 0, with its pickables.
    static func fixture(_ id: String, curriculum: PrismCurriculum) throws -> Fixture {
        let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(id, in: curriculum)
        let play: PhasePrismPlay = PhasePrismPlay(level: entry.level)
        let snapshot: PrismSceneSnapshot = try PhasePrismLitStillTests.scene(entry, setting: play.state.setting,
                                                                             tier: 0)
        return Fixture(entry: entry, level: entry.level, state: play.state, snapshot: snapshot,
                       pickables: PhasePrismPicking.pickables(snapshot))
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: PhasePrismInputView, log: PrismOutputLog) {
        let view: PhasePrismInputView = newView()
        let log: PrismOutputLog = view.mountForTesting(viewport: viewport)
        update(view, fixture)
        return (view, log)
    }

    /// A fresh pure controller over `fixture` framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture, view: Vec2 = PhasePrismInputTests.viewport) -> PhasePrismInteraction {
        PhasePrismInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                              aspect: view.x / view.y)
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [PrismInteractionOutput]) -> [PhasePrismAction] {
        var out: [PhasePrismAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// Checks that the view and the pure controller agree on every output, the selection, the pending step and the
    /// camera.
    static func expectParity(_ label: String, view: PhasePrismInputView, log: PrismOutputLog,
                             pure: PhasePrismInteraction, pureOutputs: [PrismInteractionOutput]) {
        #expect(actions(log.outputs) == actions(pureOutputs),
                "\(label): actions \(actions(log.outputs)) vs \(actions(pureOutputs))")
        #expect(log.outputs == pureOutputs, "\(label): outputs equal the pure controller's")
        let mine: PhasePrismInteraction? = controller(view)
        #expect(mine?.selection == pure.selection, "\(label): selection")
        #expect(mine?.pending == pure.pending, "\(label): pending step")
        #expect(mine?.camera == pure.camera, "\(label): camera")
    }

    /// The view point of `world` at `camera` in `view`, or nil behind the camera.
    static func screen(_ world: Vec3, camera: OrbitCamera, view: Vec2) -> Vec2? {
        ScreenProjection.project(world, viewProjection: camera.viewProjection(aspect: view.x / view.y),
                                 viewport: view)?.point
    }

    /// The pick of `point` at `camera` in `view` with the standard touch radius.
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera, view: Vec2) -> PrismPick {
        PhasePrismPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                               level: fixture.level, snapshot: fixture.snapshot,
                               touchRadius: PrismInputSettings.standard.touchRadius)
    }

    /// The pick id of `variable`'s part: chamber i → i, packet p → 100 + p.
    static func pickID(_ variable: PrismVariable) -> Int {
        switch variable {
        case .chamber(let chamber): return chamber
        case .harmonic(let packet): return sourceBase + packet
        }
    }

    /// The hub ring of `variable` at `camera` in `view` (contract `PhasePrismPicking.twist`; a harmonic never has
    /// one), nil when the shared ring refuses (the sweep then travels along screen x).
    static func twist(_ fixture: Fixture, _ variable: PrismVariable, camera: OrbitCamera,
                      view: Vec2 = PhasePrismInputTests.viewport) -> RingTwist? {
        guard case .chamber(let chamber) = variable else { return nil }
        return PhasePrismPicking.twist(chamber: chamber, level: fixture.level, viewport: view, camera: camera,
                                       minimumExtent: PrismInputSettings.standard.touchRadius)
    }

    /// A view point of `variable`'s part that `PhasePrismPicking.pick` names as that dial at `camera` in `view`
    /// (with `ring`, at least `twistClearance` from its projected centre), or nil.
    static func dialPoint(_ fixture: Fixture, _ variable: PrismVariable, camera: OrbitCamera,
                          view: Vec2 = PhasePrismInputTests.viewport, ring: RingTwist? = nil) -> Vec2? {
        let wanted: PrismPick = .control(.dial(variable))
        return PickableSampling.point(
            among: PickableSampling.points(of: pickID(variable), in: fixture.pickables, limit: vertexLimit),
            viewport: view, margin: margin, clearOf: ring?.centre, clearance: twistClearance,
            project: { (world: Vec3) -> Vec2? in screen(world, camera: camera, view: view) },
            accepts: { (point: Vec2) -> Bool in pick(fixture, point, camera: camera, view: view) == wanted })
    }

    /// The first selection `hit` names among the points of pickable `id` at `camera` in `view`, with its view
    /// point, or nil.
    static func firstSelection(_ fixture: Fixture, id: Int, camera: OrbitCamera,
                               view: Vec2 = PhasePrismInputTests.viewport,
                               hit: (PrismPick) -> PrismSelection?) -> (selection: PrismSelection, point: Vec2)? {
        let found: (point: Vec2, hit: PrismSelection)? = PickableSampling.firstPoint(
            among: PickableSampling.points(of: id, in: fixture.pickables, limit: vertexLimit), viewport: view,
            margin: margin, project: { (world: Vec3) -> Vec2? in screen(world, camera: camera, view: view) },
            hit: { (point: Vec2) -> PrismSelection? in hit(pick(fixture, point, camera: camera, view: view)) })
        guard let found else { return nil }
        return (found.hit, found.point)
    }

    /// The first chamber of the chamber order a view point picks at `camera`, with that point, or nil.
    static func chamberPoint(_ fixture: Fixture, camera: OrbitCamera) -> (selection: PrismSelection, point: Vec2)? {
        for chamber in fixture.level.chambers.indices {
            let found: (selection: PrismSelection, point: Vec2)? = firstSelection(
                fixture, id: chamber, camera: camera, hit: { (pick: PrismPick) -> PrismSelection? in
                    pick == .control(.dial(.chamber(chamber))) ? .dial(.chamber(chamber)) : nil
                })
            if let found { return found }
        }
        return nil
    }

    /// The first ring a view point of the rings part picks at `camera`, with that point, or nil.
    static func ringPoint(_ fixture: Fixture, camera: OrbitCamera) -> (selection: PrismSelection, point: Vec2)? {
        firstSelection(fixture, id: ringsID, camera: camera, hit: { (pick: PrismPick) -> PrismSelection? in
            if case .control(.ring(let ring)) = pick { return .ring(ring) }
            return nil
        })
    }

    /// The first cage a view point of the cages part picks at `camera`, with that point, or nil.
    static func cagePoint(_ fixture: Fixture, camera: OrbitCamera) -> (selection: PrismSelection, point: Vec2)? {
        firstSelection(fixture, id: cagesID, camera: camera, hit: { (pick: PrismPick) -> PrismSelection? in
            if case .control(.cage(let trap)) = pick { return .cage(trap) }
            return nil
        })
    }

    /// The first point of a coarse scan of `view` that picks nothing at `camera`, or nil.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = PhasePrismInputTests.viewport) -> Vec2? {
        PickableSampling.gridPoint(viewport: view, margin: margin, steps: 8, accepts: { (point: Vec2) -> Bool in
            pick(fixture, point, camera: camera, view: view) == .none
        })
    }

    /// The events of a sweep of 1.5 step travels from `start` in `direction` (±1): around `ring` when there is one,
    /// else along screen x (right for +1, left for −1; research D1); no up when `release` is false.
    static func sweep(from start: Vec2, ring: RingTwist?, direction: Int, t0: Double,
                      release: Bool) -> [PointerEvent] {
        let arc: Double = PrismInputSettings.standard.stepTravel * travelShare
        guard ring != nil else {
            let dx: Double = direction < 0 ? -arc : arc
            return ScenePointerScript.drag(from: start, step: Vec2(dx, 0), moves: dragMoves, t0: t0, release: release)
        }
        return ScenePointerScript.twist(from: start, twist: ring, arc: arc, moves: dragMoves, t0: t0,
                                        release: release, direction: direction).events
    }

    /// The dials of `level`: every chamber in index order, then every packet's harmonic.
    static func dials(_ level: PhasePrismLevel) -> [PrismVariable] {
        var out: [PrismVariable] = []
        for chamber in level.chambers.indices { out.append(.chamber(chamber)) }
        for packet in level.packets.indices { out.append(.harmonic(packet: packet)) }
        return out
    }

    /// The dials of `level` with a direction `PhasePrismCrystal.stepped` accepts at `setting`, chambers before
    /// packets and +1 before −1 (one entry per dial).
    static func dialSteps(_ level: PhasePrismLevel, setting: PrismSetting) -> [DialStep] {
        var out: [DialStep] = []
        for variable in dials(level) {
            for direction in [1, -1] {
                if let next = PhasePrismCrystal.stepped(level, setting, variable: variable, direction: direction) {
                    out.append(DialStep(variable: variable, direction: direction, setting: next))
                    break
                }
            }
        }
        return out
    }

    /// Whether `variable` steps both +1 and −1 at `setting`.
    static func stepsBothWays(_ level: PhasePrismLevel, setting: PrismSetting, _ variable: PrismVariable) -> Bool {
        for direction in [1, -1] {
            guard PhasePrismCrystal.stepped(level, setting, variable: variable, direction: direction) != nil else {
                return false
            }
        }
        return true
    }

    /// Whether `variable` is locked by the level (a fixed chamber, a one-harmonic packet).
    static func isLocked(_ level: PhasePrismLevel, _ variable: PrismVariable) -> Bool {
        switch variable {
        case .chamber(let chamber): return !level.chambers[chamber].adjustable
        case .harmonic(let packet): return !level.packets[packet].isAdjustable
        }
    }

    /// The one action a ±1 step of `step` sends at tick `tick`.
    static func stepAction(_ step: DialStep, tick: Int) -> PhasePrismAction {
        switch step.variable {
        case .chamber(let chamber): return .phase(chamber: chamber, direction: step.direction, tick: tick)
        case .harmonic(let packet): return .harmonic(packet: packet, direction: step.direction, tick: tick)
        }
    }

    /// Research D7's key table spelled with the UIKit constants: 16 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("p", []), ("p", .shift), ("b", []), ("b", .shift), ("t", []), ("t", .shift),
            (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputEscape, []),
            ("z", .command), ("z", shiftCommand), ("r", .command), (" ", []), ("0", []),
        ]
        return SceneAccessibilityProbe.keyNames(table)
    }

    /// The command of a UIKit key command made from the input map's table (the shared `SceneKeyCommands`).
    static func command(of key: UIKeyCommand) -> PrismKeyCommand? {
        SceneKeyCommands.command(of: key, in: PhasePrismInputMap.bindings)
    }

    /// The view's key command of `command`, or nil.
    static func key(for command: PrismKeyCommand, in keys: [UIKeyCommand]) -> UIKeyCommand? {
        SceneAccessibilityProbe.key(for: command, in: keys, bindings: PhasePrismInputMap.bindings)
    }

    /// The name of a command's kind (15 kinds, research D7).
    static func kindName(_ command: PrismKeyCommand) -> String {
        switch command {
        case .nextChamber: return "nextChamber"
        case .previousChamber: return "previousChamber"
        case .nextSource: return "nextSource"
        case .previousSource: return "previousSource"
        case .nextRing: return "nextRing"
        case .previousRing: return "previousRing"
        case .nextCage: return "nextCage"
        case .previousCage: return "previousCage"
        case .step: return "step"
        case .clearSelection: return "clearSelection"
        case .undo: return "undo"
        case .redo: return "redo"
        case .restart: return "restart"
        case .check: return "check"
        case .resetView: return "resetView"
        }
    }

    /// The number of target rings of `level` (Σ beads).
    static func ringCount(_ level: PhasePrismLevel) -> Int {
        var count: Int = 0
        for packet in level.packets { count += packet.beads.count }
        return count
    }

    /// The expected element ids of `level` (data-model.md §Accessibility elements).
    static func expectedIDs(_ level: PhasePrismLevel) -> Set<Int> {
        var ids: Set<Int> = []
        for chamber in level.chambers.indices { ids.insert(chamber) }
        for packet in level.packets.indices { ids.insert(sourceBase + packet) }
        for ring in 0..<ringCount(level) { ids.insert(ringElementBase + ring) }
        for trap in level.traps.indices { ids.insert(cageElementBase + trap) }
        return ids
    }

    /// Whether element `id` of `level` is a dial (a chamber or a source).
    static func isDialElement(_ id: Int, level: PhasePrismLevel) -> Bool {
        (id >= 0 && id < level.chambers.count) || (id >= sourceBase && id < sourceBase + level.packets.count)
    }

    /// The expected traits of `control` of `level`: every dial is adjustable, rings and cages static text.
    static func expectedTraits(_ control: ObjectControl, level: PhasePrismLevel) -> UIAccessibilityTraits {
        isDialElement(control.id, level: level) ? .adjustable : .staticText
    }

    /// The label and value data-model.md gives control `control` of `level` at `setting`, or nil for an unknown id.
    static func expectedText(_ control: ObjectControl, level: PhasePrismLevel,
                             setting: PrismSetting) -> (label: String, value: String)? {
        let id: Int = control.id
        if id >= 0 && id < level.chambers.count {
            return (PhasePrismInputMap.chamberLabel(id), PhasePrismInputMap.chamberValue(id, level: level,
                                                                                         setting: setting))
        }
        let packet: Int = id - sourceBase
        if packet >= 0 && packet < level.packets.count {
            return (PhasePrismInputMap.sourceLabel(packet), PhasePrismInputMap.sourceValue(packet, level: level,
                                                                                           setting: setting))
        }
        let ring: Int = id - ringElementBase
        if ring >= 0 && ring < ringCount(level) {
            return (PhasePrismInputMap.ringLabel(ring, level: level),
                    PhasePrismInputMap.ringValue(ring, level: level, setting: setting))
        }
        let trap: Int = id - cageElementBase
        if trap >= 0 && trap < level.traps.count {
            return (PhasePrismInputMap.cageLabel(trap, level: level),
                    PhasePrismInputMap.cageValue(trap, level: level, setting: setting))
        }
        return nil
    }

    /// The printed name of a selection.
    static func name(_ selection: PrismSelection?) -> String {
        switch selection {
        case .dial(.chamber(let chamber))?: return "chamber\(chamber)"
        case .dial(.harmonic(let packet))?: return "source\(packet)"
        case .ring(let ring)?: return "ring\(ring)"
        case .cage(let trap)?: return "cage\(trap)"
        case nil: return "none"
        }
    }

    /// The printed name of a dial step, e.g. "chamber2+1".
    static func name(_ step: DialStep) -> String {
        name(PrismSelection.dial(step.variable)) + (step.direction > 0 ? "+1" : "-1")
    }

    /// Taps `point` on a fresh view and a fresh pure controller (the double-tap window run out through
    /// `time(now:)`), checks parity and that nothing is sent, and returns the pure selection.
    static func tap(_ fixture: Fixture, at point: Vec2, label: String) -> PrismSelection? {
        let view: (view: PhasePrismInputView, log: PrismOutputLog) = makeView(fixture)
        var pure: PhasePrismInteraction = makePure(fixture)
        var pureOutputs: [PrismInteractionOutput] = []
        let tick: Int = fixture.state.lastTick
        for event in ScenePointerScript.tap(at: point, t0: 1) {
            view.view.send(event)
            pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot,
                                           state: fixture.state, tick: tick))
        }
        view.view.time(now: 3)
        if let timed = pure.deliveredTime(now: 3) { pureOutputs.append(timed) }
        #expect(actions(pureOutputs).isEmpty, "\(label): a tap sends no action")
        expectParity(label, view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
        return pure.selection
    }

    // MARK: - Input view (FR-007 … 010; SC-001, SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        for id in Self.inputIDs {
            try Self.checkInputView(try Self.fixture(id, curriculum: curriculum))
        }
    }

    /// The input-view checks of the file header on `fixture`.
    static func checkInputView(_ fixture: Fixture) throws {
        let level: PhasePrismLevel = fixture.level
        let state: PrismPlayState = fixture.state
        let id: String = level.id
        let tick: Int = state.lastTick
        let steps: [DialStep] = dialSteps(level, setting: state.setting)
        let rings: Int = ringCount(level)
        #expect(!steps.isEmpty && rings > 0, "\(id): a steppable dial and a ring")

        // Update: the view stamps the state's last tick, or the tick it is given.
        let stamped: (view: PhasePrismInputView, log: PrismOutputLog) = makeView(fixture)
        #expect(stamped.view.tick == tick, "\(id): the view stamps the state's last tick")
        update(stamped.view, fixture, tick: tick + 7)
        #expect(stamped.view.tick == tick + 7, "\(id): the view stamps the given tick")
        #expect(controller(stamped.view) != nil, "\(id): the view made its interaction on update")

        // Key commands: the table in order, titles, routing, and every kind through its key equals the pure path.
        let keyed: (view: PhasePrismInputView, log: PrismOutputLog) = makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        let bindings: [SceneKeyBinding<PrismKeyCommand>] = PhasePrismInputMap.bindings
        #expect(bindings.count == keyRows, "the key table has \(keyRows) rows: \(bindings.count)")
        #expect(commands.count == bindings.count, "\(id): key commands \(commands.count)")
        var keys: Set<String> = []
        var titles: Set<String> = []
        var kinds: Set<String> = []
        for (row, command) in commands.enumerated() {
            keys.insert(SceneAccessibilityProbe.keyName(command.input ?? "", command.modifierFlags))
            titles.insert(command.title)
            #expect(!command.title.isEmpty, "row \(row): a discoverability title")
            guard row < bindings.count else { continue }
            let binding: SceneKeyBinding<PrismKeyCommand> = bindings[row]
            kinds.insert(kindName(binding.command))
            let want: String = SceneAccessibilityProbe.keyName(binding.input,
                                                               SceneKeyCommands.modifierFlags(binding.modifiers))
            #expect(SceneAccessibilityProbe.keyName(command.input ?? "", command.modifierFlags) == want,
                    "row \(row): key \(want)")
            #expect(Self.command(of: command) == binding.command, "row \(row): the key routes to its command")
            #expect(PhasePrismInputMap.command(input: binding.input, modifiers: binding.modifiers)
                    == binding.command, "row \(row): the input map routes its own row")
        }
        #expect(keys.count == commands.count, "every key command is unique")
        #expect(keys == expectedKeys(), "key table: \(keys.sorted())")
        #expect(titles.count == keyRows, "\(titles.count) distinct titles")
        #expect(kinds.count == keyKinds, "\(keyKinds) command kinds: \(kinds.sorted())")
        let sequence: [PrismKeyCommand] = [
            .nextChamber, .previousChamber, .nextSource, .previousSource, .nextRing, .previousRing, .nextCage,
            .previousCage, .clearSelection, .nextChamber, .step(direction: 1), .step(direction: -1), .nextSource,
            .step(direction: 1), .undo, .redo, .restart, .check, .resetView,
        ]
        var pureKeys: PhasePrismInteraction = makePure(fixture)
        var pureKeyOutputs: [PrismInteractionOutput] = []
        var unbound: [PrismKeyCommand] = []
        var usedKinds: Set<String> = []
        for command in sequence {
            guard let key = Self.key(for: command, in: commands), let routed = Self.command(of: key) else {
                unbound.append(command)
                continue
            }
            usedKinds.insert(kindName(routed))
            keyed.view.perform(routed)
            pureKeyOutputs.append(pureKeys.command(command, state: state, tick: tick))
        }
        #expect(unbound.isEmpty, "\(id): every command of the sequence has a key: \(unbound)")
        #expect(usedKinds.count == keyKinds, "\(id): the sequence uses all \(keyKinds) kinds: \(usedKinds.sorted())")
        #expect(!actions(pureKeyOutputs).isEmpty, "\(id): the key sequence sends actions (check sends a commit)")
        expectParity("\(id) keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per chamber, source, ring and cage, labelled, valued, traited and framed.
        let fresh: (view: PhasePrismInputView, log: PrismOutputLog) = makeView(fixture)
        guard let interaction = controller(fresh.view) else {
            Issue.record("\(id): the view made no interaction on update")
            return
        }
        let authored: OrbitCamera = interaction.camera
        let controls: [ObjectControl] = PhasePrismInputMap.controls(level: level, state: state)
        var ids: Set<Int> = []
        for control in controls { ids.insert(control.id) }
        #expect(ids == expectedIDs(level), "\(id): control ids \(ids.sorted())")
        #expect(ids.count == controls.count, "\(id): every control id is unique")
        for control in controls {
            guard let text = expectedText(control, level: level, setting: state.setting) else {
                Issue.record("\(id): control \(control.id) is not in the data model")
                continue
            }
            #expect(control.label == text.label, "\(id): \(control.id) label \(control.label)")
            #expect(control.value == text.value, "\(id): \(control.label) value \(control.value)")
            #expect(!control.value.isEmpty, "\(id): \(control.label) has a value")
            #expect(control.actions == SceneHistoryCommand.actionNames, "\(id): \(control.label) actions")
        }
        let before: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: fresh.view)
        let model: [SceneElement] = viewModel(fresh.view)
        var visibleIDs: Set<Int> = []
        for entry in model where !entry.isHidden { visibleIDs.insert(entry.id) }
        #expect(Set(before.keys) == visibleIDs, "\(id): one UIKit element per visible model entry")
        #expect(visibleIDs.isSubset(of: ids), "\(id): every visible element is a control")
        var visibleDials: Int = 0
        for element in visibleIDs where isDialElement(element, level: level) { visibleDials += 1 }
        #expect(visibleDials > 0, "\(id): a dial element is visible at the authored view")
        #expect(!SceneAccessibilityProbe.containerNames(of: fresh.view).contains(SceneAccessibility.resetViewName),
                "\(id): no Reset view action")
        let elementFailures: [String] = SceneAccessibilityProbe.elementFailures(
            id, controls: controls, elements: before, model: model, visible: visibleIDs,
            traits: { (control: ObjectControl) -> UIAccessibilityTraits in expectedTraits(control, level: level) },
            touchTarget: touchTarget, tolerance: frameTolerance)
        for failure in elementFailures { Issue.record(Comment(rawValue: failure)) }

        // Element actions: the UIKit element and the view entry give the pure accessibility outputs.
        var both: PrismVariable? = nil
        for step in steps where both == nil {
            if stepsBothWays(level, setting: state.setting, step.variable) { both = step.variable }
        }
        var accessCases: [(name: String, control: Int, steps: [ControlAction], acts: Int?)] = [
            ("chamber activate", 0, [.activate], 0),
        ]
        if rings > 0 { accessCases.append(("ring", ringElementBase, [.activate], 0)) }
        if !level.traps.isEmpty { accessCases.append(("cage", cageElementBase, [.activate], 0)) }
        if let both {
            let control: Int = pickID(both)
            accessCases.append(("dial both ways", control, [.increment, .decrement, .increment], 3))
            for entry in controls where entry.id == control {
                for name in entry.actions { accessCases.append(("action \(name)", control, [.named(name)], nil)) }
            }
        } else if let first = steps.first {
            let control: Int = pickID(first.variable)
            accessCases.append(("dial one way", control, [first.direction > 0 ? .increment : .decrement], 1))
        }
        for variable in dials(level) where isLocked(level, variable) {
            accessCases.append(("locked dial", pickID(variable), [.increment], 0))
            break
        }
        for access in accessCases {
            let byElement: (view: PhasePrismInputView, log: PrismOutputLog) = makeView(fixture)
            let byEntry: (view: PhasePrismInputView, log: PrismOutputLog) = makeView(fixture)
            var pure: PhasePrismInteraction = makePure(fixture)
            let driven: (outputs: [PrismInteractionOutput], trace: [AccessibilityStepTrace]) =
                SceneAccessibilityProbe.driveAccessibility(access.steps, control: access.control,
                                                           byElement: byElement.view, byEntry: byEntry.view,
                                                           pure: &pure, state: state, tick: tick)
            for record in driven.trace {
                if visibleIDs.contains(access.control) {
                    #expect(record.elementFound, "\(id) \(access.name): element \(access.control)")
                }
                if case .named(let name) = record.step, record.elementFound {
                    #expect(record.offered == true, "\(id) \(access.name): offers \(name)")
                }
            }
            let pureOutputs: [PrismInteractionOutput] = driven.outputs
            expectParity("\(id) accessibility \(access.name) element", view: byElement.view, log: byElement.log,
                         pure: pure, pureOutputs: pureOutputs)
            expectParity("\(id) accessibility \(access.name) entry", view: byEntry.view, log: byEntry.log,
                         pure: pure, pureOutputs: pureOutputs)
            if let acts = access.acts {
                #expect(actions(pureOutputs).count == acts,
                        "\(id) \(access.name): \(acts) actions: \(actions(pureOutputs))")
            }
        }

        // Taps on the first chamber, ring and cage a view point picks: each selected once the window ran out.
        var tapped: String = "none"
        let chamberTap: (selection: PrismSelection, point: Vec2)? = chamberPoint(fixture, camera: authored)
        #expect(chamberTap != nil, "\(id): a view point picks a chamber")
        if let chamberTap {
            let selected: PrismSelection? = tap(fixture, at: chamberTap.point, label: "\(id) chamber tap")
            #expect(selected == chamberTap.selection, "\(id): the tap selects \(name(chamberTap.selection))")
            tapped = name(selected)
        }
        var ringed: String = "none"
        let ringTap: (selection: PrismSelection, point: Vec2)? = ringPoint(fixture, camera: authored)
        #expect(ringTap != nil, "\(id): a view point picks a ring")
        if let ringTap {
            let selected: PrismSelection? = tap(fixture, at: ringTap.point, label: "\(id) ring tap")
            #expect(selected == ringTap.selection, "\(id): the tap selects \(name(ringTap.selection))")
            ringed = name(selected)
        }
        var caged: String = "none"
        if !level.traps.isEmpty, let cageTap = cagePoint(fixture, camera: authored) {
            let selected: PrismSelection? = tap(fixture, at: cageTap.point, label: "\(id) cage tap")
            #expect(selected == cageTap.selection, "\(id): the tap selects \(name(cageTap.selection))")
            caged = name(selected)
        }

        // A sweep of 1.5 step travels on a steppable dial: pending (v, ±1) and its preview, then one step; the same
        // sweep cancelled before release sends nothing.
        var swept: String = "none"
        var found: (step: DialStep, ring: RingTwist?, start: Vec2)? = nil
        for step in steps where found == nil {
            let hub: RingTwist? = twist(fixture, step.variable, camera: authored)
            if let start = dialPoint(fixture, step.variable, camera: authored, ring: hub) {
                let usable: RingTwist? = hub?.usable(at: start, touchRadius: PrismInputSettings.standard.touchRadius)
                found = (step, usable, start)
            }
        }
        #expect(found != nil, "\(id): a usable view point on a steppable dial")
        if let found {
            let step: DialStep = found.step
            for cancelled in [false, true] {
                let view: (view: PhasePrismInputView, log: PrismOutputLog) = makeView(fixture)
                var pure: PhasePrismInteraction = makePure(fixture)
                var pureOutputs: [PrismInteractionOutput] = []
                let events: [PointerEvent] = sweep(from: found.start, ring: found.ring, direction: step.direction,
                                                   t0: 10, release: !cancelled)
                for (i, event) in events.enumerated() {
                    view.view.send(event)
                    pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot,
                                                   state: state, tick: tick))
                    if i == dragMoves {
                        let pending: PrismPendingStep? = pure.pending
                        let want: PrismPendingStep = PrismPendingStep(variable: step.variable, count: step.direction)
                        let shown: String = String(describing: pending)
                        #expect(pending == want, "\(id): the sweep is pending \(name(step)): \(shown)")
                        #expect(pure.previewSetting(state) == step.setting, "\(id): the sweep previews the step")
                        #expect(controller(view.view)?.previewSetting(state) == step.setting,
                                "\(id): the view previews the step")
                    }
                }
                let label: String = cancelled ? "\(id) cancelled sweep" : "\(id) sweep"
                if cancelled {
                    view.view.cancelGesture()
                    pureOutputs.append(pure.cancel())
                    #expect(actions(pureOutputs).isEmpty, "\(label): no action")
                    #expect(pure.pending == nil, "\(label): nothing pending")
                } else {
                    let sent: [PhasePrismAction] = actions(pureOutputs)
                    #expect(sent == [stepAction(step, tick: tick)], "\(label): one step: \(sent)")
                    #expect(pure.pending == nil, "\(label): nothing pending after release")
                    #expect(pure.previewSetting(state) == nil, "\(label): no preview after release")
                    swept = "\(name(step))x\(sent.count)"
                }
                expectParity(label, view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            }
        }

        // A camera drag on empty space moves the camera and offers "Reset view"; reset returns the authored view.
        var reset: Bool = false
        let empty: Vec2? = emptyPoint(fixture, camera: authored)
        #expect(empty != nil, "\(id): a point of the view picks nothing")
        if let empty {
            let dx: Double = empty.x < viewport.x / 2 ? 120 : -120
            let events: [PointerEvent] = ScenePointerScript.drag(from: empty, to: Vec2(empty.x + dx, empty.y),
                                                                 moves: dragMoves, t0: 20)
            let dragged: CameraDragResult = SceneAccessibilityProbe.checkCameraDrag(
                id, events: events, view: fresh.view, log: fresh.log, pure: makePure(fixture), viewport: viewport,
                snapshot: fixture.snapshot, state: state, tick: tick, authored: authored,
                hasAction: { (output: PrismInteractionOutput) -> Bool in !output.actions.isEmpty })
            for failure in dragged.failures { Issue.record(Comment(rawValue: failure)) }
            reset = dragged.reset
        }
        print("PROBE input-view \(id) keys=\(commands.count) elements=\(before.count) "
              + "chambers=\(level.chambers.count) packets=\(level.packets.count) rings=\(rings) "
              + "cages=\(level.traps.count) tap=\(tapped) ring=\(ringed) cage=\(caged) sweep=\(swept) reset=\(reset)")
    }

    // MARK: - Fallback (spec edge case "Lit drawing fell back to unlit")

    @Test func highlightOnTheFallbackChangesNothing() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry("pp-021", in: curriculum)
        let drawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(entry)
        drawing.failSetupForTesting = true
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = PhasePrismLitStillTests.workSize
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        var selections: [PrismSelection] = [.dial(.chamber(0)), .dial(.harmonic(packet: 0)), .ring(0)]
        if !entry.level.traps.isEmpty { selections.append(.cage(0)) }
        var frames: [StillImage] = []
        for selection in selections {
            Self.highlight(drawing, selection)
            frames.append(try host.renderOffscreen(width: size, height: size, time: 0))
        }
        #expect(drawing.fallbackReason != nil, "the forced failure falls back")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(StillProbe.litPixels(plain) > 0, "the flat fallback draws the scene")
        for (index, frame) in frames.enumerated() {
            #expect(frame == plain, "\(Self.name(selections[index])) highlight on the fallback changes nothing")
        }
        PhasePrismLitStillTests.finish(host, "fallback highlight")
    }

    // MARK: - Selection stills (FR-006, FR-012; SC-007, SC-008)

    @Test func selectionStills() throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let gain: Double = PrismInputSettings.standard.highlightGain
        let still: Vec2 = Vec2(Double(Self.size), Double(Self.size))
        let size: Int = Self.size
        var cageLevels: Int = 0
        var shownCages: Int = 0
        for id in Self.stillIDs {
            let fixture: Fixture = try Self.fixture(id, curriculum: curriculum)
            let level: PhasePrismLevel = fixture.level
            let state: PrismPlayState = fixture.state
            let start: PrismSetting = state.setting
            let snapshot: PrismSceneSnapshot = fixture.snapshot
            let steps: [DialStep] = Self.dialSteps(level, setting: start)
            let hasCage: Bool = !level.traps.isEmpty
            guard let step = steps.first, Self.ringCount(level) > 0, !level.chambers.isEmpty else {
                Issue.record("\(id): a steppable dial (\(steps.count)), a ring and a chamber")
                continue
            }
            // The chamber of the first steppable chamber step, else chamber 0 (a fixed one highlights as well).
            var chamber: Int = 0
            for candidate in steps {
                if case .chamber(let index) = candidate.variable {
                    chamber = index
                    break
                }
            }
            let chamberSelection: PrismSelection = .dial(.chamber(chamber))
            let previewSelection: PrismSelection = .dial(step.variable)

            // The pure controller sweeping that dial at the still's viewport previews the stepped setting.
            var pure: PhasePrismInteraction = Self.makePure(fixture, view: still)
            let camera: OrbitCamera = pure.camera
            let hub: RingTwist? = Self.twist(fixture, step.variable, camera: camera, view: still)
            if let from = Self.dialPoint(fixture, step.variable, camera: camera, view: still, ring: hub) {
                let ring: RingTwist? = hub?.usable(at: from, touchRadius: PrismInputSettings.standard.touchRadius)
                for event in Self.sweep(from: from, ring: ring, direction: step.direction, t0: 1, release: false) {
                    _ = pure.handle(event, viewport: still, snapshot: snapshot, state: state, tick: state.lastTick)
                }
                #expect(pure.previewSetting(state) == step.setting, "\(id): the sweep previews \(Self.name(step))")
                _ = pure.cancel()
            } else {
                Issue.record("\(id): no usable view point of \(Self.name(previewSelection)) at \(Self.size) px")
            }

            // (1) The lit drawing alone: plain, chamber, source, ring, cage, cleared.
            let drawing: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(fixture.entry, setting: start)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let codings: Int = drawing.codings
            let builds: Int = drawing.programBuilds
            Self.highlight(drawing, chamberSelection, gain: gain)
            let litChamber: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let chamberClass: Int? = Self.programClass(drawing, .chamber, chamber)
            var otherChambers: [Int?] = []
            for other in level.chambers.indices where other != chamber {
                otherChambers.append(Self.programClass(drawing, .chamber, other))
            }
            let ringsWhileChamber: Int? = Self.programClass(drawing, .rings, 0)
            Self.highlight(drawing, .dial(.harmonic(packet: 0)), gain: gain)
            let litSource: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let sourceClass: Int? = Self.programClass(drawing, .source, 0)
            let chamberWhileSource: Int? = Self.programClass(drawing, .chamber, chamber)
            // The first ring whose highlight shows: a ring behind a chamber from the authored camera changes no pixel.
            var visibleRing: Int = 0
            var litRing: StillImage = plain
            for ring in 0..<Self.ringCount(level) {
                Self.highlight(drawing, .ring(ring), gain: gain)
                visibleRing = ring
                litRing = try host.renderOffscreen(width: size, height: size, time: 0)
                if litRing != plain { break }
            }
            let ringsClass: Int? = Self.programClass(drawing, .rings, 0)
            let sourceWhileRing: Int? = Self.programClass(drawing, .source, 0)
            var litCage: StillImage? = nil
            var cagesClass: Int? = nil
            if hasCage {
                for trap in level.traps.indices {
                    Self.highlight(drawing, .cage(trap), gain: gain)
                    let frame: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
                    litCage = frame
                    if frame != plain { break }
                }
                cagesClass = Self.programClass(drawing, .cages, 0)
            }
            Self.highlight(drawing, nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(drawing.codings == codings, "\(id): no mesh recoded by the highlight (\(drawing.codings))")
            let variants: Int = drawing.programBuilds - builds
            let used: Int = hasCage ? 4 : 3
            print("PROBE highlight-rebuild \(id) codings=\(drawing.codings - codings) variant-programs=\(variants)")
            #expect(variants == used, "\(id): \(variants) variant programs built (\(used) used)")
            #expect(chamberClass == Self.chambersVariant, "\(id): the selected chamber's variant class")
            for other in otherChambers {
                #expect(other == PhasePrismShaders.program(of: .chamber),
                        "\(id): another chamber stays in its base class: \(String(describing: other))")
            }
            #expect(ringsWhileChamber == PhasePrismShaders.program(of: .rings),
                    "\(id): the rings stay in their base class while a chamber is selected")
            #expect(sourceClass == Self.sourcesVariant, "\(id): the selected source's variant class")
            #expect(chamberWhileSource == PhasePrismShaders.program(of: .chamber),
                    "\(id): the chamber is back in its base class while a source is selected")
            #expect(ringsClass == Self.ringsVariant, "\(id): the rings' variant class")
            #expect(sourceWhileRing == PhasePrismShaders.program(of: .source),
                    "\(id): the source is back in its base class while a ring is selected")
            if hasCage { #expect(cagesClass == Self.cagesVariant, "\(id): the cages' variant class") }
            for part in snapshot.parts {
                let built: Int? = Self.programClass(drawing, part.kind, part.index)
                #expect(built == PhasePrismShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is back in its base class: \(String(describing: built))")
            }
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(litChamber != plain, "\(id): the chamber highlight changes the lit frame")
            #expect(litSource != plain, "\(id): the source highlight changes the lit frame")
            #expect(litRing != plain, "\(id): a ring highlight changes the lit frame")
            // A cage may sit behind a chamber from the authored camera; at least one level must show one.
            if hasCage { cageLevels += 1 }
            if let litCage, litCage != plain { shownCages += 1 }
            #expect(cleared == plain, "\(id): clearing the highlight restores the plain frame")
            // The encoded-luminance rises on the pixels each highlight changes (SC-007, T-R03G0806-032).
            let chamberRise: Double = Self.rise(litChamber, over: plain)
            let sourceRise: Double = Self.rise(litSource, over: plain)
            let ringRise: Double = Self.rise(litRing, over: plain)
            var cageRise: Double? = nil
            if let litCage, litCage != plain { cageRise = Self.rise(litCage, over: plain) }
            // A full ring already fits to white: its highlight shows as the saturated gold role (lift M7,
            // `saturatedIfWhite`), a saturation rise instead of a luminance rise (implement amendment I9).
            let ringFull: Bool = visibleRing < snapshot.rings.count && snapshot.rings[visibleRing].full
            let ringSaturation: Double = Self.saturationRise(litRing, over: plain)
            print("PROBE input-highlight \(id) chamber-rise=\(Self.format(chamberRise)) "
                  + "source-rise=\(Self.format(sourceRise)) ring-rise=\(Self.format(ringRise)) "
                  + "ring-full=\(ringFull) ring-saturation-rise=\(Self.format(ringSaturation)) "
                  + "cage-rise=\(cageRise.map { Self.format($0) } ?? "none")")
            #expect(chamberRise >= Self.luminanceRise, "\(id): the chamber rises \(chamberRise)")
            #expect(sourceRise >= Self.luminanceRise, "\(id): the source rises \(sourceRise)")
            if ringFull && ringRise < Self.luminanceRise {
                #expect(ringSaturation >= Self.luminanceRise, "\(id): the full ring turns gold \(ringSaturation)")
            } else {
                #expect(ringRise >= Self.luminanceRise, "\(id): the ring rises \(ringRise)")
            }
            if let cageRise { #expect(cageRise >= Self.luminanceRise, "\(id): the cage rises \(cageRise)") }

            // (2) The presentation with the glow: the three stills.
            let shown: PhasePrismLitDrawing = try PhasePrismLitStillTests.drawing(fixture.entry, setting: start)
            shown.setBeat(0)
            let scene: EffectScene = try PhasePrismLitStillTests.glowing(shown, tier: 0)
            host.replaceScene(scene)
            let noneStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, chamberSelection, gain: gain)
            let chamberStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, .ring(visibleRing), gain: gain)
            let ringStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, previewSelection, gain: gain)
            let selectedStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.update(setting: step.setting)
            let previewStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(shown.sceneReason == nil, "\(id): \(shown.sceneReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            PhasePrismLitStillTests.finish(host, id)

            print("PROBE input-selection \(id) chamber=\(chamber) ring=\(visibleRing) cage=\(hasCage) "
                  + "preview=\(Self.name(step))")
            #expect(chamberStill != noneStill, "\(id): the chamber highlight changes the presented frame")
            #expect(ringStill != noneStill, "\(id): the ring highlight changes the presented frame")
            #expect(previewStill != selectedStill, "\(id): the preview changes the presented frame")
            try StillProbe.publish(chamberStill, probe: "input-still", id: "\(id)-chamber", folder: folder)
            try StillProbe.publish(ringStill, probe: "input-still", id: "\(id)-ring", folder: folder)
            try StillProbe.publish(previewStill, probe: "input-still", id: "\(id)-preview", folder: folder)
        }
        print("PROBE input-cages levels=\(cageLevels) shown=\(shownCages)")
        #expect(cageLevels == 0 || shownCages > 0, "a cage highlight shows in at least one level with traps")
    }
}
#endif
