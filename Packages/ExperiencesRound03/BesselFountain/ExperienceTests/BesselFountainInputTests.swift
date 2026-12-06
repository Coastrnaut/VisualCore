// BesselFountainInputTests — feature R03-G07-06 T-R03G0706-026 (agent G) (FR-R03G0706-001 … 010, 012;
// SC-R03G0706-001, 004, 007, 008; US1 … US4; research D1 … D7, D10; data-model.md §FountainKeyCommand,
// §Accessibility elements, §Highlight coverage (drawing); contracts/interaction.md §BesselFountainExperience (iOS)).
// The iOS bridge of the pure controller and the highlighted and previewed frames, modelled on
// GradientLocksmithInputTests (R03-G06-06):
//   - inputViewMatchesThePureController (FR-007 … 010; SC-004): `BesselFountainInputView` (the shared
//     `SceneInteractionView<BesselFountainInteraction>`) over bf-001 and bf-081 at their start states, 390 × 844
//     points:
//       - `update(level:snapshot:state:tick:)` stamps the state's last tick, or the given tick;
//       - 16 key commands in table order with the inputs and modifier flags of `BesselFountainInputMap.bindings`
//         and of research D7's table spelled with the UIKit constants (Tab, ⇧Tab, C, ⇧C, L, ⇧L, → ← ↑ ↓, Escape,
//         ⌘Z, ⇧⌘Z, ⌘R, Space, 0), 16 distinct non-empty titles, each routed back by `SceneKeyCommands.command(of:in:)`
//         and by the input map; a sequence that uses all 13 command kinds, each sent through `perform(_:)` after
//         resolving its key, gives the outputs, selection, pending step and camera of the pure
//         `command(_:state:tick:)`;
//       - the accessibility elements of data-model.md: per slot s the mode dial 1000 + 2s and, unless the slot is
//         fixed, the level dial 1001 + 2s (adjustable; a fixed slot's one element is static text), labelled
//         "Slot s + 1 mode" and "Slot s + 1 level"; per crown c the id 2000 + c ("Crown at ring …"), per slab l the
//         id 3000 + l ("Lid over rings …") and the pump 400 ("Pump"), all static text; values `slotValue`,
//         `crownAccessibilityValue` (R03-G07-07), `slabValue` and `pumpValue` of the start setting; frames at least the 44-pt touch target
//         holding the view's own model frame; no "Reset view" until a camera drag on empty space, then
//         "Reset view", which returns the authored camera;
//       - by the UIKit element and by `performAccessibility(id:action:)`: increment, decrement, increment of a dial
//         that steps both ways at the start setting (one action each), increment of a locked dial (none), activate
//         of crown 0 and of the pump, and every named action of the stepping dial's control: each the pure
//         `accessibility(_:control:state:tick:)` outputs;
//       - synthetic pointer events through `send(_:)` (the path the touch handlers forward to): a tap on the first
//         dial and on the first crown a view point picks (the double-tap window run out through `time(now:)`), a
//         sweep of 1.5 step travels on a steppable dial (around its mode ring when the ring is usable, else to the
//         right for +1 and to the left for −1, research D3; before release the pending step (s, d, ±1) and
//         `previewSetting` = `BesselFountainPlay.stepped(…)`; on release one `.step(slot:dial:direction:…)`), the
//         same sweep cancelled by `cancelGesture()` before release (no action, nothing pending), and a camera drag on
//         empty space: each the pure `handle(_:viewport:snapshot:state:tick:)` and `cancel()` outputs.
//     Prints `PROBE input-view <id> keys=<n> elements=<n> slots=<n> crowns=<n> slabs=<n> tap=<selection>
//     crown=<selection> sweep=<actions> reset=<bool>`.
//   - highlightOnTheFallbackChangesNothing (spec edge case "Lit drawing fell back to unlit"): with the lit program
//     forced to fail, `setHighlight` leaves the flat frame byte-equal.
//   - selectionStills (FR-006, FR-012; SC-007, SC-008): bf-001, bf-041 and bf-081 at their start settings (the play's
//     first picture), tier 0, beat 0, 512 × 512 px. On the lit drawing alone (no glow): a dial selection draws the
//     selected slot's emitter in the emitter variant (class 7) and every other part in its base class, a crown
//     selection the crowns part in class 8, a slab selection (when the level has lids) the lids part in class 9;
//     each highlight changes the frame, no mesh is recoded, one variant program is built per variant used, and
//     clearing restores the plain frame with every part back in its base class. The pure controller at 512 × 512
//     sweeping a steppable dial previews `BesselFountainPlay.stepped(…)`. Through the presentation (the drawing
//     wrapped in the tier's glow, as `effectScene(...)` builds it) three stills are drawn: the dial selection, the
//     crown selection and the pending-step preview (that dial selected and `update(setting:)` at the preview
//     setting); each prints `PROBE input-still <id>-<kind> sha256=<hex>` (kind dial, crown or preview) and, when
//     `VC_WRITE_STILLS` names a folder (`RegressionFixtures.stillsFolder`; the runner passes
//     `TEST_RUNNER_VC_WRITE_STILLS`), is written there as <id>-<kind>.png.
// The SC-007 check that the five R03-G07-05 lit stills are unchanged with nothing selected is
// `BesselFountainLookParityTests.unselectedLitStillsAreUnchanged` (it reuses `BesselFountainLitStillTests.measure`).
// Every host is destroyed with no leaked GPU object. No wall-clock assertion. Explicit types, plain loops. Every use
// of an API drafted in parallel (the input view and `setHighlight`) goes through one helper of the "Seams" section,
// so a renamed entry point changes one line. The pointer scripts, pickable sampling, accessibility probes, output
// log and still publishing are the shared kits (`ScenePointerScript`, `PickableSampling`, `SceneOutputLog` in
// VisualCoreScenes; `SceneAccessibilityProbe`, `mountForTesting`, `deliveredTime` in VisualCoreUI; `StillProbe`).
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import BesselFountainExperience
@testable import BesselFountainScene

/// Collects every output the input view hands to `onOutput` (test only; the shared `SceneOutputLog`).
typealias FountainOutputLog = SceneOutputLog<FountainInteractionOutput>

@Suite(.serialized) @MainActor struct BesselFountainInputTests {
    /// The input view's viewport, points (portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The levels of the input-view checks: the smallest and the largest band.
    static let inputIDs: [String] = ["bf-001", "bf-081"]
    /// The rows of the key table (13 kinds in 16 bindings, research D7).
    static let keyRows: Int = 16
    /// The command kinds of the key table.
    static let keyKinds: Int = 13
    /// The still edge in pixels.
    static let size: Int = 512
    /// The levels drawn as selection stills (SC-008).
    static let stillIDs: [String] = ["bf-001", "bf-041", "bf-081"]
    /// The largest frame difference between the view's elements and its model, points.
    static let frameTolerance: Double = 0.5
    /// The least element edge: the shared touch target.
    static let touchTarget: Double = 44
    /// The edge margin of a usable view point, points.
    static let margin: Double = 20
    /// The least distance of a sweep's touch-down from the projected ring centre, points (above the touch radius).
    static let twistClearance: Double = 30
    /// The most mesh vertices tried per part when resolving a view point.
    static let vertexLimit: Int = 400
    /// The moves of a synthetic sweep or camera drag.
    static let dragMoves: Int = 6
    /// The step travel share of one sweep move: 6 × 0.25 = 1.5 step travels (count clamped to ±1).
    static let travelShare: Double = 0.25
    /// The accessibility id bases (data-model.md §Accessibility elements; contract `BesselFountainPicking`).
    static let dialElementBase: Int = 1000
    static let crownElementBase: Int = 2000
    static let slabElementBase: Int = 3000
    static let pumpElementID: Int = 400
    /// The pickable id of the crowns part (contract `BesselFountainPicking.crownsID`).
    static let crownsID: Int = 100
    /// The highlight variant program classes (contract: 7 emitter, 8 crowns, 9 lids).
    static let emitterVariant: Int = 7
    static let crownsVariant: Int = 8
    static let lidsVariant: Int = 9

    /// The curriculum entry, level, start state, start snapshot and pickables of one case.
    struct Fixture {
        let entry: FountainCurriculumEntry
        let level: BesselFountainLevel
        let state: BesselFountainState
        let snapshot: FountainSceneSnapshot
        let pickables: [Pickable]
    }

    /// A dial of the level that steps in `direction` at a setting, with the setting the step gives.
    struct DialStep {
        let slot: Int
        let dial: FountainDial
        let direction: Int
        let setting: FountainSetting
    }

    // MARK: - Seams (the only uses of the APIs drafted in parallel)

    /// A fresh input view (contract: `init(settings: .standard)`).
    static func newView() -> BesselFountainInputView {
        BesselFountainInputView()
    }

    /// Hands `fixture` to `view` (contract: `update(level:snapshot:state:tick:)`).
    static func update(_ view: BesselFountainInputView, _ fixture: Fixture, tick: Int? = nil) {
        view.update(level: fixture.level, snapshot: fixture.snapshot, state: fixture.state, tick: tick)
    }

    /// The view's controller (contract: `SceneInteractionView.driver`).
    static func controller(_ view: BesselFountainInputView) -> BesselFountainInteraction? {
        view.driver
    }

    /// The view's own element model (contract: `SceneInteractionView.elementModel()`).
    static func viewModel(_ view: BesselFountainInputView) -> [SceneElement] {
        view.elementModel()
    }

    /// The lit drawing's highlight (contract: `setHighlight(_:gain:)`).
    static func highlight(_ drawing: BesselFountainLitDrawing, _ selection: FountainSelection?,
                          gain: Double = FountainInputSettings.standard.highlightGain) {
        drawing.setHighlight(selection, gain: gain)
    }

    /// The program class the shared drawing built for part (`kind`, `index`), nil when none is built.
    static func programClass(_ drawing: BesselFountainLitDrawing, _ kind: FountainPartKind, _ index: Int) -> Int? {
        drawing.programClass(kind, index)
    }

    // MARK: - Helpers

    /// `id` at its start state, compiled at its start setting and tier 0, with its pickables.
    static func fixture(_ id: String, curriculum: FountainCurriculum) throws -> Fixture {
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(id, in: curriculum)
        let play: BesselFountainPlay = BesselFountainPlay(level: entry.level)
        let snapshot: FountainSceneSnapshot = try BesselFountainLitStillTests.scene(entry, setting: play.state.setting,
                                                                                   tier: 0)
        return Fixture(entry: entry, level: entry.level, state: play.state, snapshot: snapshot,
                       pickables: BesselFountainPicking.pickables(snapshot))
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: BesselFountainInputView, log: FountainOutputLog) {
        let view: BesselFountainInputView = newView()
        let log: FountainOutputLog = view.mountForTesting(viewport: viewport)
        update(view, fixture)
        return (view, log)
    }

    /// A fresh pure controller over `fixture` framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture, view: Vec2 = BesselFountainInputTests.viewport)
        -> BesselFountainInteraction {
        BesselFountainInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                                  aspect: view.x / view.y)
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [FountainInteractionOutput]) -> [BesselFountainAction] {
        var out: [BesselFountainAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// Checks that the view and the pure controller agree on every output, the selection, the pending step and the
    /// camera.
    static func expectParity(_ label: String, view: BesselFountainInputView, log: FountainOutputLog,
                             pure: BesselFountainInteraction, pureOutputs: [FountainInteractionOutput]) {
        #expect(actions(log.outputs) == actions(pureOutputs),
                "\(label): actions \(actions(log.outputs)) vs \(actions(pureOutputs))")
        #expect(log.outputs == pureOutputs, "\(label): outputs equal the pure controller's")
        let mine: BesselFountainInteraction? = controller(view)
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
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera, view: Vec2) -> FountainPick {
        BesselFountainPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                   level: fixture.level, touchRadius: FountainInputSettings.standard.touchRadius)
    }

    /// A view point of pickable `id` that `BesselFountainPicking.pick` names as `wanted` at `camera` in `view`
    /// (with `twist`, at least `twistClearance` from its projected centre), or nil.
    static func partPoint(_ fixture: Fixture, id: Int, wanted: FountainPick, camera: OrbitCamera,
                          view: Vec2 = BesselFountainInputTests.viewport, twist: RingTwist? = nil) -> Vec2? {
        PickableSampling.point(
            among: PickableSampling.points(of: id, in: fixture.pickables, limit: vertexLimit), viewport: view,
            margin: margin, clearOf: twist?.centre, clearance: twistClearance,
            project: { (world: Vec3) -> Vec2? in screen(world, camera: camera, view: view) },
            accepts: { (point: Vec2) -> Bool in pick(fixture, point, camera: camera, view: view) == wanted })
    }

    /// The first dial (slot s, dial d) and a view point that picks it at `camera` in `view`, or nil (the emitters
    /// in slot order; the emitter pickable of slot s has id s).
    static func dialPoint(_ fixture: Fixture, camera: OrbitCamera,
                          view: Vec2 = BesselFountainInputTests.viewport)
        -> (slot: Int, dial: FountainDial, point: Vec2)? {
        for slot in 0..<fixture.level.slots.count {
            let found: (point: Vec2, hit: FountainDial)? = PickableSampling.firstPoint(
                among: PickableSampling.points(of: slot, in: fixture.pickables, limit: vertexLimit), viewport: view,
                margin: margin, project: { (world: Vec3) -> Vec2? in screen(world, camera: camera, view: view) },
                hit: { (point: Vec2) -> FountainDial? in
                    if case .dial(let s, let d) = pick(fixture, point, camera: camera, view: view), s == slot {
                        return d
                    }
                    return nil
                })
            if let found { return (slot, found.hit, found.point) }
        }
        return nil
    }

    /// The first crown c and a view point that picks it at `camera` in `view`, or nil.
    static func crownPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = BesselFountainInputTests.viewport) -> (crown: Int, point: Vec2)? {
        let found: (point: Vec2, hit: Int)? = PickableSampling.firstPoint(
            among: PickableSampling.points(of: crownsID, in: fixture.pickables, limit: vertexLimit), viewport: view,
            margin: margin, project: { (world: Vec3) -> Vec2? in screen(world, camera: camera, view: view) },
            hit: { (point: Vec2) -> Int? in
                if case .crown(let crown) = pick(fixture, point, camera: camera, view: view) { return crown }
                return nil
            })
        guard let found else { return nil }
        return (found.hit, found.point)
    }

    /// The first point of a coarse scan of `view` that picks nothing at `camera`, or nil.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = BesselFountainInputTests.viewport) -> Vec2? {
        PickableSampling.gridPoint(viewport: view, margin: margin, steps: 8, accepts: { (point: Vec2) -> Bool in
            pick(fixture, point, camera: camera, view: view) == .none
        })
    }

    /// The mode ring of slot `slot` at `camera` in `view` (contract `BesselFountainPicking.twist`), nil when the
    /// shared ring refuses (the sweep then travels along screen x).
    static func twist(_ fixture: Fixture, slot: Int, camera: OrbitCamera,
                      view: Vec2 = BesselFountainInputTests.viewport) -> RingTwist? {
        BesselFountainPicking.twist(slot: slot, level: fixture.level, viewport: view, camera: camera,
                                    minimumExtent: FountainInputSettings.standard.touchRadius)
    }

    /// The events of a sweep of 1.5 step travels from `start` in `direction` (±1): around `ring` when there is one,
    /// else along screen x (right for +1, left for −1; research D3); no up when `release` is false.
    static func sweep(from start: Vec2, ring: RingTwist?, direction: Int, t0: Double,
                      release: Bool) -> [PointerEvent] {
        let arc: Double = FountainInputSettings.standard.stepTravel * travelShare
        guard ring != nil else {
            let dx: Double = direction < 0 ? -arc : arc
            return ScenePointerScript.drag(from: start, step: Vec2(dx, 0), moves: dragMoves, t0: t0, release: release)
        }
        return ScenePointerScript.twist(from: start, twist: ring, arc: arc, moves: dragMoves, t0: t0,
                                        release: release, direction: direction).events
    }

    /// Whether dial `dial` of slot `slot` can step (research D1): both dials of a full slot, the level dial of an
    /// amplitude slot; never a fixed slot.
    static func isSteppable(_ level: BesselFountainLevel, slot: Int, dial: FountainDial) -> Bool {
        guard slot >= 0, slot < level.slots.count else { return false }
        switch level.slots[slot].kind {
        case .fixed: return false
        case .amplitude: return dial == .level
        case .full: return true
        }
    }

    /// The steppable dials of `level` with a direction the rules accept at `setting`, in slot order, the mode dial
    /// before the level dial and +1 before −1 (one entry per dial).
    static func dialSteps(_ level: BesselFountainLevel, setting: FountainSetting) -> [DialStep] {
        var out: [DialStep] = []
        for slot in 0..<level.slots.count {
            for dial in [FountainDial.mode, FountainDial.level] where isSteppable(level, slot: slot, dial: dial) {
                for direction in [1, -1] {
                    let result: Result<FountainSetting, FountainRejectReason> = BesselFountainPlay.stepped(
                        level, setting: setting, slot: slot, dial: dial, direction: direction)
                    if case .success(let next) = result {
                        out.append(DialStep(slot: slot, dial: dial, direction: direction, setting: next))
                        break
                    }
                }
            }
        }
        return out
    }

    /// Whether dial `dial` of slot `slot` steps both +1 and −1 at `setting`.
    static func stepsBothWays(_ level: BesselFountainLevel, setting: FountainSetting, slot: Int,
                              dial: FountainDial) -> Bool {
        for direction in [1, -1] {
            let result: Result<FountainSetting, FountainRejectReason> = BesselFountainPlay.stepped(
                level, setting: setting, slot: slot, dial: dial, direction: direction)
            guard case .success = result else { return false }
        }
        return true
    }

    /// Research D7's key table spelled with the UIKit constants: 16 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("c", []), ("c", .shift), ("l", []), ("l", .shift),
            (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputUpArrow, []),
            (UIKeyCommand.inputDownArrow, []), (UIKeyCommand.inputEscape, []), ("z", .command), ("z", shiftCommand),
            ("r", .command), (" ", []), ("0", []),
        ]
        return SceneAccessibilityProbe.keyNames(table)
    }

    /// The command of a UIKit key command made from the input map's table (the shared `SceneKeyCommands`).
    static func command(of key: UIKeyCommand) -> FountainKeyCommand? {
        SceneKeyCommands.command(of: key, in: BesselFountainInputMap.bindings)
    }

    /// The view's key command of `command`, or nil.
    static func key(for command: FountainKeyCommand, in keys: [UIKeyCommand]) -> UIKeyCommand? {
        SceneAccessibilityProbe.key(for: command, in: keys, bindings: BesselFountainInputMap.bindings)
    }

    /// The name of a command's kind (13 kinds, research D7).
    static func kindName(_ command: FountainKeyCommand) -> String {
        switch command {
        case .nextSlot: return "nextSlot"
        case .previousSlot: return "previousSlot"
        case .nextCrown: return "nextCrown"
        case .previousCrown: return "previousCrown"
        case .nextSlab: return "nextSlab"
        case .previousSlab: return "previousSlab"
        case .step: return "step"
        case .clearSelection: return "clearSelection"
        case .undo: return "undo"
        case .redo: return "redo"
        case .restart: return "restart"
        case .check: return "check"
        case .resetView: return "resetView"
        }
    }

    /// The element id of dial `dial` of slot `slot`: 1000 + 2 · slot for the mode dial (and a fixed slot's one
    /// element), 1001 + 2 · slot for the level dial (data-model.md §Accessibility elements).
    static func elementID(slot: Int, dial: FountainDial) -> Int {
        dialElementBase + 2 * slot + (dial == .level ? 1 : 0)
    }

    /// The expected element ids of `level` (data-model.md §Accessibility elements).
    static func expectedIDs(_ level: BesselFountainLevel) -> Set<Int> {
        var ids: Set<Int> = [pumpElementID]
        for slot in 0..<level.slots.count {
            ids.insert(dialElementBase + 2 * slot)
            if level.slots[slot].kind != .fixed { ids.insert(dialElementBase + 2 * slot + 1) }
        }
        for crown in 0..<level.crowns.count { ids.insert(crownElementBase + crown) }
        let slabs: Int = BesselFountainSceneCompiler.lidSlabs(level.lids).count
        for slab in 0..<slabs { ids.insert(slabElementBase + slab) }
        return ids
    }

    /// The expected traits of `control` of `level`: a dial of a non-fixed slot is adjustable, everything else static
    /// text.
    static func expectedTraits(_ control: ObjectControl, level: BesselFountainLevel) -> UIAccessibilityTraits {
        let slot: Int = (control.id - dialElementBase) / 2
        let isDial: Bool = control.id >= dialElementBase && control.id < dialElementBase + 2 * level.slots.count
        return isDial && level.slots[slot].kind != .fixed ? .adjustable : .staticText
    }

    /// The label and value data-model.md gives control `control` of `level` at `setting`, or nil for an unknown id.
    static func expectedText(_ control: ObjectControl, level: BesselFountainLevel,
                             setting: FountainSetting) -> (label: String?, prefix: String?, value: String)? {
        let id: Int = control.id
        if id == pumpElementID {
            return ("Pump", nil, BesselFountainInputMap.pumpValue(level: level, setting: setting))
        }
        if id >= dialElementBase && id < dialElementBase + 2 * level.slots.count {
            let slot: Int = (id - dialElementBase) / 2
            let dial: String = (id - dialElementBase) % 2 == 0 ? "mode" : "level"
            return ("Slot \(slot + 1) \(dial)", nil,
                    BesselFountainInputMap.slotValue(slot, level: level, setting: setting))
        }
        if id >= crownElementBase && id < crownElementBase + level.crowns.count {
            // R03-G07-07 (FR-R03G0707-009): the VoiceOver value adds the direction clause to the tap reading.
            return (nil, "Crown at ring ",
                    BesselFountainInputMap.crownAccessibilityValue(id - crownElementBase, level: level,
                                                                   setting: setting))
        }
        let slabs: Int = BesselFountainSceneCompiler.lidSlabs(level.lids).count
        if id >= slabElementBase && id < slabElementBase + slabs {
            return (nil, "Lid over rings ",
                    BesselFountainInputMap.slabValue(id - slabElementBase, level: level, setting: setting))
        }
        return nil
    }

    /// The printed name of a selection.
    static func name(_ selection: FountainSelection?) -> String {
        switch selection {
        case .dial(let slot, let dial)?: return "slot\(slot)-\(dial.rawValue)"
        case .crown(let crown)?: return "crown\(crown)"
        case .slab(let slab)?: return "slab\(slab)"
        case nil: return "none"
        }
    }

    // MARK: - Input view (FR-007 … 010; SC-001, SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        for id in Self.inputIDs {
            try Self.checkInputView(try Self.fixture(id, curriculum: curriculum))
        }
    }

    /// The input-view checks of the file header on `fixture`.
    static func checkInputView(_ fixture: Fixture) throws {
        let level: BesselFountainLevel = fixture.level
        let state: BesselFountainState = fixture.state
        let id: String = level.id
        let tick: Int = state.lastTick
        let steps: [DialStep] = dialSteps(level, setting: state.setting)
        #expect(!steps.isEmpty && !level.crowns.isEmpty, "\(id): a steppable dial and a crown")

        // Update: the view stamps the state's last tick, or the tick it is given.
        let stamped: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
        #expect(stamped.view.tick == tick, "\(id): the view stamps the state's last tick")
        update(stamped.view, fixture, tick: tick + 7)
        #expect(stamped.view.tick == tick + 7, "\(id): the view stamps the given tick")
        #expect(controller(stamped.view) != nil, "\(id): the view made its interaction on update")

        // Key commands: the table in order, titles, routing, and every kind through its key equals the pure path.
        let keyed: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        let bindings: [SceneKeyBinding<FountainKeyCommand>] = BesselFountainInputMap.bindings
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
            let binding: SceneKeyBinding<FountainKeyCommand> = bindings[row]
            kinds.insert(kindName(binding.command))
            let want: String = SceneAccessibilityProbe.keyName(binding.input,
                                                               SceneKeyCommands.modifierFlags(binding.modifiers))
            #expect(SceneAccessibilityProbe.keyName(command.input ?? "", command.modifierFlags) == want,
                    "row \(row): key \(want)")
            #expect(Self.command(of: command) == binding.command, "row \(row): the key routes to its command")
            #expect(BesselFountainInputMap.command(input: binding.input, modifiers: binding.modifiers)
                    == binding.command, "row \(row): the input map routes its own row")
        }
        #expect(keys.count == commands.count, "every key command is unique")
        #expect(keys == expectedKeys(), "key table: \(keys.sorted())")
        #expect(titles.count == keyRows, "\(titles.count) distinct titles")
        #expect(kinds.count == keyKinds, "\(keyKinds) command kinds: \(kinds.sorted())")
        let sequence: [FountainKeyCommand] = [
            .nextSlot, .previousSlot, .nextCrown, .previousCrown, .nextSlab, .previousSlab, .clearSelection,
            .nextSlot, .step(dial: .mode, direction: 1), .step(dial: .mode, direction: -1),
            .step(dial: .level, direction: 1), .step(dial: .level, direction: -1), .undo, .redo, .restart, .check,
            .resetView,
        ]
        var pureKeys: BesselFountainInteraction = makePure(fixture)
        var pureKeyOutputs: [FountainInteractionOutput] = []
        var unbound: [FountainKeyCommand] = []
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

        // Accessibility elements: one per dial, crown, slab and the pump, labelled, valued, traited and framed.
        let fresh: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
        guard let interaction = controller(fresh.view) else {
            Issue.record("\(id): the view made no interaction on update")
            return
        }
        let authored: OrbitCamera = interaction.camera
        let controls: [ObjectControl] = BesselFountainInputMap.controls(level: level, state: state)
        var ids: Set<Int> = []
        for control in controls { ids.insert(control.id) }
        #expect(ids == expectedIDs(level), "\(id): control ids \(ids.sorted())")
        #expect(ids.count == controls.count, "\(id): every control id is unique")
        for control in controls {
            guard let text = expectedText(control, level: level, setting: state.setting) else {
                Issue.record("\(id): control \(control.id) is not in the data model")
                continue
            }
            if let label = text.label { #expect(control.label == label, "\(id): \(control.id) label \(control.label)") }
            if let prefix = text.prefix {
                #expect(control.label.hasPrefix(prefix), "\(id): \(control.id) label \(control.label)")
            }
            #expect(control.value == text.value, "\(id): \(control.label) value \(control.value)")
        }
        let before: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: fresh.view)
        let model: [SceneElement] = viewModel(fresh.view)
        var visibleIDs: Set<Int> = []
        for entry in model where !entry.isHidden { visibleIDs.insert(entry.id) }
        #expect(Set(before.keys) == visibleIDs, "\(id): one UIKit element per visible model entry")
        #expect(visibleIDs.isSubset(of: ids), "\(id): every visible element is a control")
        var visibleDials: Int = 0
        for element in visibleIDs where element >= dialElementBase && element < crownElementBase { visibleDials += 1 }
        #expect(visibleDials > 0, "\(id): a dial element is visible at the authored view")
        #expect(!SceneAccessibilityProbe.containerNames(of: fresh.view).contains(SceneAccessibility.resetViewName),
                "\(id): no Reset view action")
        let elementFailures: [String] = SceneAccessibilityProbe.elementFailures(
            id, controls: controls, elements: before, model: model, visible: visibleIDs,
            traits: { (control: ObjectControl) -> UIAccessibilityTraits in expectedTraits(control, level: level) },
            touchTarget: touchTarget, tolerance: frameTolerance)
        for failure in elementFailures { Issue.record(Comment(rawValue: failure)) }

        // Element actions: the UIKit element and the view entry give the pure accessibility outputs.
        var both: DialStep? = nil
        for step in steps where both == nil {
            if stepsBothWays(level, setting: state.setting, slot: step.slot, dial: step.dial) { both = step }
        }
        var accessCases: [(name: String, control: Int, steps: [ControlAction], acts: Int?)] = [
            ("pump", pumpElementID, [.activate], 0),
        ]
        if !level.crowns.isEmpty { accessCases.append(("crown", crownElementBase, [.activate], 0)) }
        if let both {
            let control: Int = elementID(slot: both.slot, dial: both.dial)
            accessCases.append(("dial both ways", control, [.increment, .decrement, .increment], 3))
            for entry in controls where entry.id == control {
                for name in entry.actions { accessCases.append(("action \(name)", control, [.named(name)], nil)) }
            }
        } else if let first = steps.first {
            let control: Int = elementID(slot: first.slot, dial: first.dial)
            accessCases.append(("dial one way", control, [first.direction > 0 ? .increment : .decrement], 1))
        }
        for slot in 0..<level.slots.count where !isSteppable(level, slot: slot, dial: .mode) {
            accessCases.append(("locked dial", dialElementBase + 2 * slot, [.increment], 0))
            break
        }
        for access in accessCases {
            let byElement: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
            let byEntry: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
            var pure: BesselFountainInteraction = makePure(fixture)
            let driven: (outputs: [FountainInteractionOutput], trace: [AccessibilityStepTrace]) =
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
            let pureOutputs: [FountainInteractionOutput] = driven.outputs
            expectParity("\(id) accessibility \(access.name) element", view: byElement.view, log: byElement.log,
                         pure: pure, pureOutputs: pureOutputs)
            expectParity("\(id) accessibility \(access.name) entry", view: byEntry.view, log: byEntry.log,
                         pure: pure, pureOutputs: pureOutputs)
            if let acts = access.acts {
                #expect(actions(pureOutputs).count == acts,
                        "\(id) \(access.name): \(acts) actions: \(actions(pureOutputs))")
            }
        }

        // A tap on the first dial a view point picks: selected once the double-tap window ran out.
        var tapped: String = "none"
        let dialTap: (slot: Int, dial: FountainDial, point: Vec2)? = dialPoint(fixture, camera: authored)
        #expect(dialTap != nil, "\(id): a view point picks a dial")
        if let dialTap {
            let view: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
            var pure: BesselFountainInteraction = makePure(fixture)
            var pureOutputs: [FountainInteractionOutput] = []
            for event in ScenePointerScript.tap(at: dialTap.point, t0: 1) {
                view.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            view.view.time(now: 3)
            if let timed = pure.deliveredTime(now: 3) { pureOutputs.append(timed) }
            #expect(pure.selection == .dial(slot: dialTap.slot, dial: dialTap.dial),
                    "\(id): the tap selects \(dialTap.dial) of slot \(dialTap.slot + 1)")
            #expect(actions(pureOutputs).isEmpty, "\(id): a tap sends no action")
            expectParity("\(id) dial tap", view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            tapped = Self.name(pure.selection)
        }

        // A tap on the first crown a view point picks.
        var crowned: String = "none"
        let crownTap: (crown: Int, point: Vec2)? = crownPoint(fixture, camera: authored)
        #expect(crownTap != nil, "\(id): a view point picks a crown")
        if let crownTap {
            let view: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
            var pure: BesselFountainInteraction = makePure(fixture)
            var pureOutputs: [FountainInteractionOutput] = []
            for event in ScenePointerScript.tap(at: crownTap.point, t0: 1) {
                view.view.send(event)
                pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot, state: state,
                                               tick: tick))
            }
            view.view.time(now: 3)
            if let timed = pure.deliveredTime(now: 3) { pureOutputs.append(timed) }
            #expect(pure.selection == .crown(crownTap.crown), "\(id): the tap selects crown \(crownTap.crown)")
            #expect(actions(pureOutputs).isEmpty, "\(id): a crown tap sends no action")
            expectParity("\(id) crown tap", view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
            crowned = Self.name(pure.selection)
        }

        // A sweep of 1.5 step travels on a steppable dial: pending (s, d, ±1) and its preview, then one step; the
        // same sweep cancelled before release sends nothing.
        var swept: String = "none"
        var found: (step: DialStep, ring: RingTwist?, start: Vec2)? = nil
        for step in steps where found == nil {
            let ring: RingTwist? = twist(fixture, slot: step.slot, camera: authored)
            if let start = partPoint(fixture, id: step.slot, wanted: .dial(slot: step.slot, dial: step.dial),
                                     camera: authored, twist: ring) {
                found = (step, ring, start)
            }
        }
        #expect(found != nil, "\(id): a usable view point on a steppable dial")
        if let found {
            let step: DialStep = found.step
            for cancelled in [false, true] {
                let view: (view: BesselFountainInputView, log: FountainOutputLog) = makeView(fixture)
                var pure: BesselFountainInteraction = makePure(fixture)
                var pureOutputs: [FountainInteractionOutput] = []
                let events: [PointerEvent] = sweep(from: found.start, ring: found.ring, direction: step.direction,
                                                   t0: 10, release: !cancelled)
                for (i, event) in events.enumerated() {
                    view.view.send(event)
                    pureOutputs.append(pure.handle(event, viewport: viewport, snapshot: fixture.snapshot,
                                                   state: state, tick: tick))
                    if i == dragMoves {
                        let pending: FountainPendingStep? = pure.pending
                        let shown: String = String(describing: pending)
                        let want: String = "(\(step.slot), \(step.dial), \(step.direction))"
                        #expect(pending?.slot == step.slot && pending?.dial == step.dial
                                && pending?.count == step.direction, "\(id): the sweep is pending \(want): \(shown)")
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
                    let sent: [BesselFountainAction] = actions(pureOutputs)
                    let control: String = BesselFountainAction.controlID(slot: step.slot, dial: step.dial)
                    let wanted: BesselFountainAction = .step(slot: step.slot, dial: step.dial,
                                                             direction: step.direction, control: control, tick: tick)
                    #expect(sent == [wanted], "\(label): one step: \(sent)")
                    #expect(pure.pending == nil, "\(label): nothing pending after release")
                    #expect(pure.previewSetting(state) == nil, "\(label): no preview after release")
                    swept = "\(step.slot)-\(step.dial.rawValue)\(step.direction > 0 ? "+" : "-")1x\(sent.count)"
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
                hasAction: { (output: FountainInteractionOutput) -> Bool in !output.actions.isEmpty })
            for failure in dragged.failures { Issue.record(Comment(rawValue: failure)) }
            reset = dragged.reset
        }
        let slabs: Int = BesselFountainSceneCompiler.lidSlabs(level.lids).count
        print("PROBE input-view \(id) keys=\(commands.count) elements=\(before.count) slots=\(level.slots.count) "
              + "crowns=\(level.crowns.count) slabs=\(slabs) tap=\(tapped) crown=\(crowned) sweep=\(swept) "
              + "reset=\(reset)")
    }

    // MARK: - Fallback (spec edge case "Lit drawing fell back to unlit")

    @Test func highlightOnTheFallbackChangesNothing() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry("bf-021", in: curriculum)
        let drawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(entry)
        drawing.failSetupForTesting = true
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = BesselFountainLitStillTests.workSize
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.highlight(drawing, .dial(slot: 0, dial: .mode))
        let dial: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        Self.highlight(drawing, .crown(0))
        let crown: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(drawing.fallbackReason != nil, "the forced failure falls back")
        #expect(host.lastError == nil, "the host keeps presenting")
        #expect(StillProbe.litPixels(plain) > 0, "the flat fallback draws the scene")
        #expect(dial == plain, "a dial highlight on the fallback changes nothing")
        #expect(crown == plain, "a crown highlight on the fallback changes nothing")
        BesselFountainLitStillTests.finish(host, "fallback highlight")
    }

    // MARK: - Selection stills (FR-006, FR-012; SC-007, SC-008)

    @Test func selectionStills() throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let gain: Double = FountainInputSettings.standard.highlightGain
        let still: Vec2 = Vec2(Double(Self.size), Double(Self.size))
        let size: Int = Self.size
        var coveredLevels: [String] = []
        for id in Self.stillIDs {
            let fixture: Fixture = try Self.fixture(id, curriculum: curriculum)
            let level: BesselFountainLevel = fixture.level
            let state: BesselFountainState = fixture.state
            let start: FountainSetting = state.setting
            let snapshot: FountainSceneSnapshot = fixture.snapshot
            let steps: [DialStep] = Self.dialSteps(level, setting: start)
            let hasSlab: Bool = !BesselFountainSceneCompiler.lidSlabs(level.lids).isEmpty
            guard let step = steps.first, !level.crowns.isEmpty else {
                Issue.record("\(id): a steppable dial (\(steps.count)) and a crown (\(level.crowns.count))")
                continue
            }
            let dialSelection: FountainSelection = .dial(slot: step.slot, dial: step.dial)

            // The pure controller sweeping that dial at the still's viewport previews the stepped setting.
            var pure: BesselFountainInteraction = Self.makePure(fixture, view: still)
            let camera: OrbitCamera = pure.camera
            let ring: RingTwist? = Self.twist(fixture, slot: step.slot, camera: camera, view: still)
            if let from = Self.partPoint(fixture, id: step.slot, wanted: .dial(slot: step.slot, dial: step.dial),
                                         camera: camera, view: still, twist: ring) {
                for event in Self.sweep(from: from, ring: ring, direction: step.direction, t0: 1, release: false) {
                    _ = pure.handle(event, viewport: still, snapshot: snapshot, state: state, tick: state.lastTick)
                }
                #expect(pure.previewSetting(state) == step.setting,
                        "\(id): the sweep previews \(step.direction) on \(step.dial) of slot \(step.slot + 1)")
                _ = pure.cancel()
            } else {
                Issue.record("\(id): no usable view point of \(step.dial) of slot \(step.slot + 1) at \(Self.size) px")
            }

            // (1) The lit drawing alone: plain, dial, crown, slab, cleared.
            let drawing: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(fixture.entry,
                                                                                           setting: start)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let codings: Int = drawing.codings
            let builds: Int = drawing.programBuilds
            Self.highlight(drawing, dialSelection, gain: gain)
            let litDial: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let emitterClass: Int? = Self.programClass(drawing, .emitter, step.slot)
            let crownsWhileDial: Int? = Self.programClass(drawing, .crowns, 0)
            // The first crown whose highlight shows: a crown inside the water column (bf-041's crowns 0 and 1) is
            // covered from the authored camera and changes no pixel.
            var visibleCrown: Int = 0
            var litCrown: StillImage = plain
            for crown in 0..<level.crowns.count {
                Self.highlight(drawing, .crown(crown), gain: gain)
                visibleCrown = crown
                litCrown = try host.renderOffscreen(width: size, height: size, time: 0)
                if litCrown != plain { break }
            }
            let crownsClass: Int? = Self.programClass(drawing, .crowns, 0)
            let emitterWhileCrown: Int? = Self.programClass(drawing, .emitter, step.slot)
            var litSlab: StillImage? = nil
            var lidsClass: Int? = nil
            if hasSlab {
                Self.highlight(drawing, .slab(0), gain: gain)
                litSlab = try host.renderOffscreen(width: size, height: size, time: 0)
                lidsClass = Self.programClass(drawing, .lids, 0)
            }
            Self.highlight(drawing, nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(drawing.codings == codings, "\(id): no mesh recoded by the highlight (\(drawing.codings))")
            let variants: Int = drawing.programBuilds - builds
            let used: Int = hasSlab ? 3 : 2
            print("PROBE highlight-rebuild \(id) codings=\(drawing.codings - codings) variant-programs=\(variants)")
            #expect(variants == used, "\(id): \(variants) variant programs built (\(used) used)")
            #expect(emitterClass == Self.emitterVariant, "\(id): the selected emitter's variant class")
            #expect(crownsWhileDial == BesselFountainShaders.program(of: .crowns),
                    "\(id): the crowns stay in their base class while a dial is selected")
            #expect(crownsClass == Self.crownsVariant, "\(id): the crowns' variant class")
            #expect(emitterWhileCrown == BesselFountainShaders.program(of: .emitter),
                    "\(id): the emitter is back in its base class while a crown is selected")
            if hasSlab { #expect(lidsClass == Self.lidsVariant, "\(id): the lids' variant class") }
            for part in snapshot.parts {
                let built: Int? = Self.programClass(drawing, part.kind, part.index)
                #expect(built == BesselFountainShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is back in its base class: \(String(describing: built))")
            }
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(litDial != plain, "\(id): the dial highlight changes the lit frame")
            // bf-041's two crowns sit inside the water column at its start setting, covered from the authored camera.
            let crownsCovered: Bool = litCrown == plain
            if crownsCovered { coveredLevels.append(id) }
            if let litSlab { #expect(litSlab != plain, "\(id): the slab highlight changes the lit frame") }
            #expect(cleared == plain, "\(id): clearing the highlight restores the plain frame")

            // (2) The presentation with the glow: the three stills.
            let shown: BesselFountainLitDrawing = try BesselFountainLitStillTests.drawing(fixture.entry,
                                                                                         setting: start)
            shown.setBeat(0)
            let scene: EffectScene = try BesselFountainLitStillTests.glowing(shown, tier: 0)
            host.replaceScene(scene)
            let noneStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, dialSelection, gain: gain)
            let dialStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, .crown(visibleCrown), gain: gain)
            let crownStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, dialSelection, gain: gain)
            let selectedStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            shown.update(setting: step.setting)
            let previewStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(shown.sceneReason == nil, "\(id): \(shown.sceneReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            BesselFountainLitStillTests.finish(host, id)

            print("PROBE input-selection \(id) dial=\(Self.name(dialSelection)) crown=\(visibleCrown) slab=\(hasSlab) "
                  + "preview=\(step.slot)-\(step.dial.rawValue)\(step.direction > 0 ? "+" : "-")1")
            #expect(dialStill != noneStill, "\(id): the dial highlight changes the presented frame")
            #expect(crownsCovered || crownStill != noneStill, "\(id): the crown highlight changes the presented frame")
            #expect(previewStill != selectedStill, "\(id): the preview changes the presented frame")
            try StillProbe.publish(dialStill, probe: "input-still", id: "\(id)-dial", folder: folder)
            try StillProbe.publish(crownStill, probe: "input-still", id: "\(id)-crown", folder: folder)
            try StillProbe.publish(previewStill, probe: "input-still", id: "\(id)-preview", folder: folder)
        }
        print("PROBE input-crowns-covered \(coveredLevels)")
        #expect(coveredLevels.count < Self.stillIDs.count, "a crown highlight shows in at least one level")
    }
}
#endif
