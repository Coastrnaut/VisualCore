// PolarWaveglassInputTests — feature R03-G09-06 T-R03G0906-024 (agent G), still path of T-R03G0906-026
// (FR-R03G0906-001 … 012; SC-R03G0906-001, 004, 007, 008; US1 … US4; research D1 … D7, D10; data-model.md
// §PolarKeyCommand, §Accessibility elements, §Highlight coverage (drawing); contracts/interaction.md
// §PolarWaveglassExperience (iOS)). The iOS bridge of the pure controller and the highlighted and previewed frames,
// modelled on PhasePrismInputTests (R03-G08-06):
//   - inputViewMatchesThePureController (FR-007 … 010; SC-004): `PolarWaveglassInputView` (the shared
//     `SceneInteractionView<PolarWaveglassInteraction>`, driver state `PolarWaveglassViewState`) over pw-001 and pw-081
//     at their start plays, 390 × 844 points:
//       - the view is named "polar-waveglass-input"; `update(level:snapshot:play:tick:)` stamps the play's tick (0
//         before its first action), or the given tick;
//       - 16 key commands in table order with the inputs and modifier flags of `PolarWaveglassInputMap.bindings` and
//         of research D7's table spelled with the UIKit constants (Tab, ⇧Tab, C, ⇧C, G, ⇧G, S, ⇧S, → ←, Escape, ⌘Z,
//         ⇧⌘Z, ⌘R, Space, 0), 16 distinct titles equal to `PolarWaveglassInputView.title(_:)` ("Next dial" and
//         "Previous dial" among them), each routed back by `SceneKeyCommands.command(of:in:)` and by the input map; a
//         sequence that uses all 15 command kinds, each sent through `perform(_:)` after resolving its key, gives the
//         outputs, selection, pending step and camera of the pure `command(_:play:snapshot:tick:)`;
//       - the accessibility elements of data-model.md: per lens i three adjustable dials 100 + 10 i + d (d = 0 twist,
//         1 petals, 2 amplitude; fixed ones too), labelled `dialLabel` and valued `dialValue`; per crest c the static
//         element 20 + c ("Crest at spoke …", `crestValue`), per gate g 200 + g ("Gate g + 1", `gateValue`) and per
//         shard s 300 + s ("Shard s + 1", `shardValue`); the custom actions of `SceneHistoryCommand.actionNames`;
//         frames at least the 44-pt touch target holding the view's own model frame; no "Reset view" until a camera
//         drag on empty space, then "Reset view", which returns the authored camera;
//       - by the UIKit element and by `performAccessibility(id:action:)`: increment, decrement, increment of a dial
//         that steps both ways at the start setting (three actions), every named action of that dial's control,
//         increment of a fixed dial (none), activate of crest 0, gate 0 and shard 0 when the level has them (none):
//         each the pure `accessibility(_:control:play:snapshot:tick:)` outputs;
//       - synthetic pointer events through `send(_:)`: a tap on the first dial, crest, gate and shard a view point
//         picks (the double-tap window run out through `time(now:)`) selects it and sends nothing; a sweep of 1.5 step
//         travels on a steppable dial (round its lens's hub when that is a twist dial and the ring is usable at the
//         touch-down point, else to the right for +1 and to the left for −1, research D3; before release the pending
//         step (v, ±1) and `previewSetting` = `PolarWaveglassRim.stepped(…)`; on release one
//         `.step(control:direction:tick:)`), the same sweep cancelled by `cancelGesture()` before release (no action,
//         nothing pending), and a camera drag on empty space: each the pure `handle(_:viewport:snapshot:play:tick:)`
//         and `cancel()` outputs.
//     Prints `PROBE input-view <id> keys=<n> elements=<n> lenses=<n> crests=<n> gates=<n> shards=<n> dial=<selection>
//     crest=<selection> gate=<selection> shard=<selection> sweep=<action> reset=<bool>`.
//   - highlightOnTheFallbackChangesNothing (plan §Failure "Lit drawing in fallback"): with the lit program forced to
//     fail, `setHighlight` of a dial, a crest, a gate and a shard leaves the flat frame byte-equal.
//   - selectionStills (FR-006, FR-012; SC-007, SC-008; T-024 and the still path of T-026): pw-001, pw-041 and pw-081 at
//     their start settings (the play's first picture), tier 0, beat 0, 512 × 512 px. On the lit drawing alone (no
//     glow): the twist, petals and amplitude of the first steppable dial's lens draw that lens in its highlight
//     variant (a class 7 … 10 whose `PW_PROGRAM` is the lenses program) and every other lens in its base class; a
//     crest selection the rim part, a gate selection the gates part and a shard selection the shards part in their
//     variants (a crest, gate or shard hidden from the authored camera is skipped for the next); each highlight
//     changes the frame, no mesh is recoded, one variant program is built per variant used, and clearing restores the
//     plain frame with every part back in its base class. Each selection's rise over the plain frame on the pixels it
//     changes: the mean encoded luminance rises by ≥ 0.05, or, for a white-fitted class (a held crest bead), the mean
//     HSV saturation by ≥ 0.05; printed as `PROBE input-highlight <id> twist-rise=… petals-rise=… amplitude-rise=…
//     crest-rise=… crest-held=<bool> crest-saturation-rise=… gate-rise=… shard-rise=…`. The pure controller at
//     512 × 512 sweeping a steppable dial previews `PolarWaveglassRim.stepped(…)`. Through the presentation (the
//     drawing wrapped in the tier's glow, as `effectScene(...)` builds it) three stills are drawn: the dial selection,
//     the crest selection and the pending-step preview (that dial selected and `update(setting:)` at the preview
//     setting); each prints `PROBE input-still <id>-<kind> sha256=<hex>` (kind dial, crest or preview) and, only when
//     `VC_WRITE_STILLS` names an absolute folder (`RegressionFixtures.stillsFolder`; the runner passes
//     `TEST_RUNNER_VC_WRITE_STILLS`; by convention docs/apps/polar-waveglass/stills-input/<runtime>/), is written there
//     as <id>-<kind>.png.
//   - unselectedLitStillsAreUnchanged (SC-007): the five R03-G09-05 lit stills, drawn exactly as
//     `PolarWaveglassLitStillTests.measure` draws the stored stills (reused, not copied), keep the SHA-256 of the
//     committed PNGs of docs/apps/polar-waveglass/stills-lit (their SHA256SUMS, identical on iOS 27 and iOS 26;
//     `pinnedLitStills`); and on one glowing presentation a dial, a crest, a gate and a shard highlight (each when the
//     level has one) set and cleared (and a dial at gain 0) draw the frame of a presentation that never had one, with
//     every part back in its base class. Prints `PROBE input-unselected <id> sha256=<hex> equal=<bool> cleared=<bool>`.
// The SC-007 GPU-against-twin check of a highlighted twist, petal and amplitude dial, crest, gate and shard is
// `PolarWaveglassLookParityTests.highlightGridsMatchTheTwin`. Every host is destroyed with no leaked GPU object. No
// wall-clock assertion. Explicit types, plain loops. Every use of an API drafted in parallel (the input view, the
// controller and `setHighlight`) goes through one helper of the "Seams" section where it can, so a renamed entry point
// changes one line. The pointer scripts, pickable sampling, accessibility probes, output log and still publishing are
// the shared kits (`ScenePointerScript`, `PickableSampling`, `SceneOutputLog` in VisualCoreScenes;
// `SceneAccessibilityProbe`, `mountForTesting`, `deliveredTime` in VisualCoreUI; `StillProbe`).
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import VisualCoreUI
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

/// Collects every output the input view hands to `onOutput` (test only; the shared `SceneOutputLog`).
typealias PolarOutputLog = SceneOutputLog<PolarInteractionOutput>

@Suite(.serialized) @MainActor struct PolarWaveglassInputTests {
    /// The input view's viewport, points (portrait phone).
    static let viewport: Vec2 = Vec2(390, 844)
    /// The levels of the input-view checks: the smallest and the largest band.
    static let inputIDs: [String] = ["pw-001", "pw-081"]
    /// The input view's accessibility identifier (agent E's view).
    static let viewIdentifier: String = "polar-waveglass-input"
    /// The least encoded-luminance rise, or for a white-fitted class the least saturation rise, of a highlight
    /// (SC-007).
    static let leastRise: Double = 0.05
    /// The rows of the key table (15 kinds in 16 bindings, research D7).
    static let keyRows: Int = 16
    /// The command kinds of the key table.
    static let keyKinds: Int = 15
    /// The still edge in pixels.
    static let size: Int = 512
    /// The levels drawn as selection stills (SC-008).
    static let stillIDs: [String] = ["pw-001", "pw-041", "pw-081"]
    /// The largest frame difference between the view's elements and its model, points.
    static let frameTolerance: Double = 0.5
    /// The least element edge: the shared touch target.
    static let touchTarget: Double = 44
    /// The edge margin of a usable view point, points.
    static let margin: Double = 20
    /// The least distance of a sweep's touch-down from the projected hub centre, points (above the touch radius).
    static let twistClearance: Double = 30
    /// The most mesh vertices tried per pickable when resolving a view point.
    static let vertexLimit: Int = 400
    /// The moves of a synthetic sweep or camera drag.
    static let dragMoves: Int = 6
    /// The step travel share of one sweep move: 6 × 0.25 = 1.5 step travels (count clamped to ±1).
    static let travelShare: Double = 0.25
    /// The highlight variant classes (contract: 7 … 10 under `#define PW_HIGHLIGHT`).
    static let variantClasses: ClosedRange<Int> = 7...10
    /// The define of the highlight variants.
    static let highlightDefine: String = "#define PW_HIGHLIGHT"
    /// The dials of one lens in research D7's cycle order (petals, amplitude, twist).
    static let dialOrder: [PolarDial] = [.petals, .amplitude, .twist]
    /// The R03-G09-05 lit stills' SHA-256: docs/apps/polar-waveglass/stills-lit/ios27/SHA256SUMS and ios26/SHA256SUMS
    /// (byte-identical), as `StillProbe.record` hashes them.
    static let pinnedLitStills: [String: String] = [
        "pw-001": "efeeacd85f5dd450673f106172c3f462421b99d301e91e5d50d445c691c8ac00",
        "pw-021": "b96b2dc3f6994ef6506626a0e6e20864b0e87c0d004a5fa1fab9b7f8223adca9",
        "pw-041": "3f769e0d30ca2e67400e2141491964b75407e6b980c7450451cc6479e23d22f9",
        "pw-061": "e0da586a7543e477a023c963e3c270402bc7cd6c8052ac08a12848a601d4771f",
        "pw-081": "be29a4666e6d88aaa578ed8945b23e7e3ab0df9772e72ee2d0dad564783c0340",
    ]

    /// The curriculum entry, level, start play, start snapshot, pickables and event tick of one case.
    struct Fixture {
        let entry: PolarCurriculumEntry
        let level: PolarWaveglassLevel
        let play: PolarWaveglassPlay
        let snapshot: PolarSceneSnapshot
        let pickables: [Pickable]
        /// The tick of the events: the play's tick, 0 before its first action (the view's own default).
        let tick: Int
        /// The driver state the view hands its controller.
        var viewState: PolarWaveglassViewState { PolarWaveglassViewState(play: play, snapshot: snapshot) }
    }

    /// A dial of the level that steps in `direction` at a setting, with the setting the step gives.
    struct DialStep {
        let variable: PolarVariable
        let direction: Int
        let setting: PolarSetting
    }

    // MARK: - Seams (the only uses of the APIs drafted in parallel, where they can be one)

    /// A fresh input view (contract: `init(settings: .standard)`).
    static func newView() -> PolarWaveglassInputView {
        PolarWaveglassInputView()
    }

    /// Hands `fixture` to `view` (contract: `update(level:snapshot:play:tick:)`).
    static func update(_ view: PolarWaveglassInputView, _ fixture: Fixture, tick: Int? = nil) {
        view.update(level: fixture.level, snapshot: fixture.snapshot, play: fixture.play, tick: tick)
    }

    /// The view's controller (contract: `SceneInteractionView.driver`).
    static func controller(_ view: PolarWaveglassInputView) -> PolarWaveglassInteraction? {
        view.driver
    }

    /// The view's own element model (contract: `SceneInteractionView.elementModel()`).
    static func viewModel(_ view: PolarWaveglassInputView) -> [SceneElement] {
        view.elementModel()
    }

    /// A key command's expected title (agent E: `PolarWaveglassInputView.title(_:)`).
    static func title(_ command: PolarKeyCommand) -> String {
        PolarWaveglassInputView.title(command)
    }

    /// The pure controller's output for `event` (contract: `handle(_:viewport:snapshot:play:tick:)`).
    static func handle(_ pure: inout PolarWaveglassInteraction, _ event: PointerEvent, _ fixture: Fixture,
                       viewport view: Vec2 = PolarWaveglassInputTests.viewport) -> PolarInteractionOutput {
        pure.handle(event, viewport: view, snapshot: fixture.snapshot, play: fixture.play, tick: fixture.tick)
    }

    /// The pure controller's output for `command` (contract: `command(_:play:snapshot:tick:)`).
    static func command(_ pure: inout PolarWaveglassInteraction, _ command: PolarKeyCommand,
                        _ fixture: Fixture) -> PolarInteractionOutput {
        pure.command(command, play: fixture.play, snapshot: fixture.snapshot, tick: fixture.tick)
    }

    /// The lit drawing's highlight (contract: `PolarWaveglassLitDrawing.setHighlight(_:gain:)`).
    static func highlight(_ drawing: PolarWaveglassLitDrawing, _ selection: PolarSelection?,
                          gain: Double = PolarInputSettings.standard.highlightGain) {
        drawing.setHighlight(selection, gain: gain)
    }

    /// The program class the shared drawing built for part (`kind`, `index`), nil when none is built.
    static func programClass(_ drawing: PolarWaveglassLitDrawing, _ kind: PolarPartKind, _ index: Int) -> Int? {
        drawing.programClass(kind, index)
    }

    // MARK: - Helpers

    /// `id` at its start play, compiled at its start setting and tier 0, with its pickables.
    static func fixture(_ id: String, curriculum: PolarCurriculum) throws -> Fixture {
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(id, in: curriculum)
        let play: PolarWaveglassPlay = PolarWaveglassPlay(level: entry.level)
        let snapshot: PolarSceneSnapshot = try PolarWaveglassLitStillTests.scene(entry, setting: play.setting, tier: 0)
        return Fixture(entry: entry, level: entry.level, play: play, snapshot: snapshot,
                       pickables: PolarWaveglassPicking.pickables(snapshot, level: entry.level), tick: play.tick ?? 0)
    }

    /// A fresh input view over `fixture` at `viewport`, and the log of its outputs.
    static func makeView(_ fixture: Fixture) -> (view: PolarWaveglassInputView, log: PolarOutputLog) {
        let view: PolarWaveglassInputView = newView()
        let log: PolarOutputLog = view.mountForTesting(viewport: viewport)
        update(view, fixture)
        return (view, log)
    }

    /// A fresh pure controller over `fixture` framed for `view` (width ÷ height).
    static func makePure(_ fixture: Fixture,
                         view: Vec2 = PolarWaveglassInputTests.viewport) -> PolarWaveglassInteraction {
        PolarWaveglassInteraction(level: fixture.level, snapshot: fixture.snapshot, settings: .standard,
                                  aspect: view.x / view.y)
    }

    /// The actions of `outputs`, in order.
    static func actions(_ outputs: [PolarInteractionOutput]) -> [PolarWaveglassAction] {
        var out: [PolarWaveglassAction] = []
        for output in outputs { out.append(contentsOf: output.actions) }
        return out
    }

    /// Checks that the view and the pure controller agree on every output, the selection, the pending step and the
    /// camera.
    static func expectParity(_ label: String, view: PolarWaveglassInputView, log: PolarOutputLog,
                             pure: PolarWaveglassInteraction, pureOutputs: [PolarInteractionOutput]) {
        #expect(actions(log.outputs) == actions(pureOutputs),
                "\(label): actions \(actions(log.outputs)) vs \(actions(pureOutputs))")
        #expect(log.outputs == pureOutputs, "\(label): outputs equal the pure controller's")
        let mine: PolarWaveglassInteraction? = controller(view)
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
    static func pick(_ fixture: Fixture, _ point: Vec2, camera: OrbitCamera, view: Vec2) -> PolarPick {
        PolarWaveglassPicking.pick(at: point, viewport: view, camera: camera, pickables: fixture.pickables,
                                   level: fixture.level, snapshot: fixture.snapshot,
                                   touchRadius: PolarInputSettings.standard.touchRadius)
    }

    /// The pick and element id of `variable`'s dial (100 + 10 i + d).
    static func dialID(_ variable: PolarVariable) -> Int {
        PolarWaveglassPicking.id(.dial(variable))
    }

    /// The hub ring of `variable` at `camera` in `view` (contract `PolarWaveglassPicking.twist`; petals and amplitude
    /// never have one, research D3), nil when the shared ring refuses (the sweep then travels along screen x).
    static func twist(_ fixture: Fixture, _ variable: PolarVariable, camera: OrbitCamera,
                      view: Vec2 = PolarWaveglassInputTests.viewport) -> RingTwist? {
        guard variable.dial == .twist else { return nil }
        return PolarWaveglassPicking.twist(lens: variable.lens, level: fixture.level, viewport: view, camera: camera,
                                           minimumExtent: PolarInputSettings.standard.touchRadius)
    }

    /// A view point of `variable`'s dial that `PolarWaveglassPicking.pick` names as that dial at `camera` in `view`
    /// (with `ring`, at least `twistClearance` from its projected centre), or nil.
    static func dialPoint(_ fixture: Fixture, _ variable: PolarVariable, camera: OrbitCamera,
                          view: Vec2 = PolarWaveglassInputTests.viewport, ring: RingTwist? = nil) -> Vec2? {
        let wanted: PolarPick = .control(.dial(variable))
        return PickableSampling.point(
            among: PickableSampling.points(of: dialID(variable), in: fixture.pickables, limit: vertexLimit),
            viewport: view, margin: margin, clearOf: ring?.centre, clearance: twistClearance,
            project: { (world: Vec3) -> Vec2? in screen(world, camera: camera, view: view) },
            accepts: { (point: Vec2) -> Bool in pick(fixture, point, camera: camera, view: view) == wanted })
    }

    /// The first selection `hit` names among the points of pickable `id` at `camera` in `view`, with its view
    /// point, or nil.
    static func firstSelection(_ fixture: Fixture, id: Int, camera: OrbitCamera,
                               view: Vec2 = PolarWaveglassInputTests.viewport,
                               hit: (PolarPick) -> PolarSelection?) -> (selection: PolarSelection, point: Vec2)? {
        let found: (point: Vec2, hit: PolarSelection)? = PickableSampling.firstPoint(
            among: PickableSampling.points(of: id, in: fixture.pickables, limit: vertexLimit), viewport: view,
            margin: margin, project: { (world: Vec3) -> Vec2? in screen(world, camera: camera, view: view) },
            hit: { (point: Vec2) -> PolarSelection? in hit(pick(fixture, point, camera: camera, view: view)) })
        guard let found else { return nil }
        return (found.hit, found.point)
    }

    /// The first control of `controls` (dial, crest, gate or shard, in order) a view point picks at `camera`, as the
    /// selection a tap makes, with that point, or nil.
    static func controlPoint(_ fixture: Fixture, _ controls: [PolarControl],
                             camera: OrbitCamera) -> (selection: PolarSelection, point: Vec2)? {
        for control in controls {
            guard let selection: PolarSelection = Self.selection(of: control) else { continue }
            let found: (selection: PolarSelection, point: Vec2)? = firstSelection(
                fixture, id: PolarWaveglassPicking.id(control), camera: camera,
                hit: { (pick: PolarPick) -> PolarSelection? in pick == .control(control) ? selection : nil })
            if let found { return found }
        }
        return nil
    }

    /// The selection a tap on `control` makes; nil for the rim tube, which a tap reads without selecting.
    static func selection(of control: PolarControl) -> PolarSelection? {
        switch control {
        case .spoke: return nil
        case .dial(let variable): return .dial(variable)
        case .crest(let crest): return .crest(crest)
        case .gate(let gate): return .gate(gate)
        case .shard(let shard): return .shard(shard)
        }
    }

    /// The first point of a coarse scan of `view` that picks nothing at `camera`, or nil.
    static func emptyPoint(_ fixture: Fixture, camera: OrbitCamera,
                           view: Vec2 = PolarWaveglassInputTests.viewport) -> Vec2? {
        PickableSampling.gridPoint(viewport: view, margin: margin, steps: 8, accepts: { (point: Vec2) -> Bool in
            pick(fixture, point, camera: camera, view: view) == .none
        })
    }

    /// The events of a sweep of 1.5 step travels from `start` in `direction` (±1): around `ring` when there is one,
    /// else along screen x (right for +1, left for −1; research D3); no up when `release` is false.
    static func sweep(from start: Vec2, ring: RingTwist?, direction: Int, t0: Double,
                      release: Bool) -> [PointerEvent] {
        let arc: Double = PolarInputSettings.standard.stepTravel * travelShare
        guard ring != nil else {
            let dx: Double = direction < 0 ? -arc : arc
            return ScenePointerScript.drag(from: start, step: Vec2(dx, 0), moves: dragMoves, t0: t0, release: release)
        }
        return ScenePointerScript.twist(from: start, twist: ring, arc: arc, moves: dragMoves, t0: t0,
                                        release: release, direction: direction).events
    }

    /// The dials of `level`: per lens in lens order, petals, amplitude and twist (research D7's cycle order).
    static func dials(_ level: PolarWaveglassLevel) -> [PolarVariable] {
        var out: [PolarVariable] = []
        for lens in level.lenses.indices {
            for dial in dialOrder { out.append(PolarVariable(lens: lens, dial: dial)) }
        }
        return out
    }

    /// The dials of `level` with a direction `PolarWaveglassRim.stepped` accepts at `setting`, in dial order and +1
    /// before −1 (one entry per dial).
    static func dialSteps(_ level: PolarWaveglassLevel, setting: PolarSetting) -> [DialStep] {
        var out: [DialStep] = []
        for variable in dials(level) {
            for direction in [1, -1] {
                if let next = PolarWaveglassRim.stepped(level, setting, variable: variable, direction: direction) {
                    out.append(DialStep(variable: variable, direction: direction, setting: next))
                    break
                }
            }
        }
        return out
    }

    /// Whether `variable` steps both +1 and −1 at `setting`.
    static func stepsBothWays(_ level: PolarWaveglassLevel, setting: PolarSetting, _ variable: PolarVariable) -> Bool {
        for direction in [1, -1] {
            guard PolarWaveglassRim.stepped(level, setting, variable: variable, direction: direction) != nil else {
                return false
            }
        }
        return true
    }

    /// Whether `variable` is fixed by the level (one allowed value, or a fixed twist).
    static func isFixed(_ level: PolarWaveglassLevel, _ variable: PolarVariable) -> Bool {
        guard variable.lens >= 0, variable.lens < level.lenses.count else { return true }
        let lens: PolarWaveglassLevel.Lens = level.lenses[variable.lens]
        switch variable.dial {
        case .petals: return !lens.petalsAdjustable
        case .amplitude: return !lens.amplitudeAdjustable
        case .twist: return !lens.twistAdjustable
        }
    }

    /// The one action a ±1 step of `step` sends at tick `tick`.
    static func stepAction(_ step: DialStep, tick: Int) -> PolarWaveglassAction {
        .step(control: step.variable.controlID, direction: step.direction, tick: tick)
    }

    /// Research D7's key table spelled with the UIKit constants: 16 inputs with their modifier flags.
    static func expectedKeys() -> Set<String> {
        let shiftCommand: UIKeyModifierFlags = [.command, .shift]
        let table: [(String, UIKeyModifierFlags)] = [
            ("\t", []), ("\t", .shift), ("c", []), ("c", .shift), ("g", []), ("g", .shift), ("s", []), ("s", .shift),
            (UIKeyCommand.inputRightArrow, []), (UIKeyCommand.inputLeftArrow, []), (UIKeyCommand.inputEscape, []),
            ("z", .command), ("z", shiftCommand), ("r", .command), (" ", []), ("0", []),
        ]
        return SceneAccessibilityProbe.keyNames(table)
    }

    /// The command of a UIKit key command made from the input map's table (the shared `SceneKeyCommands`).
    static func command(of key: UIKeyCommand) -> PolarKeyCommand? {
        SceneKeyCommands.command(of: key, in: PolarWaveglassInputMap.bindings)
    }

    /// The view's key command of `command`, or nil.
    static func key(for command: PolarKeyCommand, in keys: [UIKeyCommand]) -> UIKeyCommand? {
        SceneAccessibilityProbe.key(for: command, in: keys, bindings: PolarWaveglassInputMap.bindings)
    }

    /// The name of a command's kind (15 kinds, research D7).
    static func kindName(_ command: PolarKeyCommand) -> String {
        switch command {
        case .nextDial: return "nextDial"
        case .previousDial: return "previousDial"
        case .nextCrest: return "nextCrest"
        case .previousCrest: return "previousCrest"
        case .nextGate: return "nextGate"
        case .previousGate: return "previousGate"
        case .nextShard: return "nextShard"
        case .previousShard: return "previousShard"
        case .step: return "step"
        case .clearSelection: return "clearSelection"
        case .undo: return "undo"
        case .redo: return "redo"
        case .restart: return "restart"
        case .check: return "check"
        case .resetView: return "resetView"
        }
    }

    /// The expected element ids of `fixture` (data-model.md §Accessibility elements).
    static func expectedIDs(_ fixture: Fixture) -> Set<Int> {
        var ids: Set<Int> = []
        for variable in dials(fixture.level) { ids.insert(dialID(variable)) }
        for crest in fixture.snapshot.rim.crests.indices { ids.insert(PolarWaveglassPicking.id(.crest(crest))) }
        for gate in fixture.level.gates.indices { ids.insert(PolarWaveglassPicking.id(.gate(gate))) }
        for shard in fixture.level.shards.indices { ids.insert(PolarWaveglassPicking.id(.shard(shard))) }
        return ids
    }

    /// The dial of element `id` of `level`, nil for a crest, gate, shard or unknown id.
    static func dial(ofElement id: Int, level: PolarWaveglassLevel) -> PolarVariable? {
        for variable in dials(level) where dialID(variable) == id { return variable }
        return nil
    }

    /// The expected traits of `control`: every dial is adjustable, crests, gates and shards static text.
    static func expectedTraits(_ control: ObjectControl, level: PolarWaveglassLevel) -> UIAccessibilityTraits {
        dial(ofElement: control.id, level: level) != nil ? .adjustable : .staticText
    }

    /// The label (or, for a crest, the label's prefix: the spoke follows) and value data-model.md gives control
    /// `control` of `fixture`, or nil for an unknown id.
    static func expectedText(_ control: ObjectControl,
                             fixture: Fixture) -> (label: String, exact: Bool, value: String)? {
        let id: Int = control.id
        let level: PolarWaveglassLevel = fixture.level
        let snapshot: PolarSceneSnapshot = fixture.snapshot
        if let variable = dial(ofElement: id, level: level) {
            return (PolarWaveglassInputMap.dialLabel(variable), true,
                    PolarWaveglassInputMap.dialValue(variable, level: level, setting: fixture.play.setting))
        }
        for crest in snapshot.rim.crests.indices where PolarWaveglassPicking.id(.crest(crest)) == id {
            return ("Crest at spoke", false, PolarWaveglassInputMap.crestValue(crest, snapshot: snapshot,
                                                                                 level: level))
        }
        for gate in level.gates.indices where PolarWaveglassPicking.id(.gate(gate)) == id {
            return ("Gate \(gate + 1)", true, PolarWaveglassInputMap.gateValue(gate, snapshot: snapshot))
        }
        for shard in level.shards.indices where PolarWaveglassPicking.id(.shard(shard)) == id {
            return ("Shard \(shard + 1)", true, PolarWaveglassInputMap.shardValue(shard, snapshot: snapshot))
        }
        return nil
    }

    /// The printed name of a selection.
    static func name(_ selection: PolarSelection?) -> String {
        switch selection {
        case .dial(let variable)?: return variable.controlID
        case .crest(let crest)?: return "crest\(crest)"
        case .gate(let gate)?: return "gate\(gate)"
        case .shard(let shard)?: return "shard\(shard)"
        case nil: return "none"
        }
    }

    /// The printed name of a dial step, e.g. "lens0.twist+1".
    static func name(_ step: DialStep) -> String {
        step.variable.controlID + (step.direction > 0 ? "+1" : "-1")
    }

    /// Taps `point` on a fresh view and a fresh pure controller (the double-tap window run out through
    /// `time(now:)`), checks parity and that nothing is sent, and returns the pure selection.
    static func tap(_ fixture: Fixture, at point: Vec2, label: String) -> PolarSelection? {
        let view: (view: PolarWaveglassInputView, log: PolarOutputLog) = makeView(fixture)
        var pure: PolarWaveglassInteraction = makePure(fixture)
        var pureOutputs: [PolarInteractionOutput] = []
        for event in ScenePointerScript.tap(at: point, t0: 1) {
            view.view.send(event)
            pureOutputs.append(handle(&pure, event, fixture))
        }
        view.view.time(now: 3)
        if let timed = pure.deliveredTime(now: 3) { pureOutputs.append(timed) }
        #expect(actions(pureOutputs).isEmpty, "\(label): a tap sends no action")
        expectParity(label, view: view.view, log: view.log, pure: pure, pureOutputs: pureOutputs)
        return pure.selection
    }

    /// The `#define PW_PROGRAM` value of program class `program`'s fragment (the base a variant shades as), or nil.
    static func definedProgram(_ program: Int) -> Int? {
        PolarWaveglassLookParityTests.definedProgram(PolarWaveglassShaders.fragment(program: program))
    }

    /// Whether `built` is a highlight variant (7 … 10, `#define PW_HIGHLIGHT`) of the base program of `kind`.
    static func isVariant(_ built: Int?, of kind: PolarPartKind) -> Bool {
        guard let built, variantClasses.contains(built) else { return false }
        return PolarWaveglassShaders.fragment(program: built).contains(highlightDefine)
            && definedProgram(built) == PolarWaveglassShaders.program(of: kind)
    }

    /// The mean encoded-luminance rise of `lit` over `plain` on the pixels whose colour differs (0 when none does).
    ///
    /// Range: two stills of one size. Cost: O(pixels). Deterministic.
    static func rise(_ lit: StillImage, over plain: StillImage) -> Double {
        let pixels: [Int] = changedPixels(lit, plain)
        guard !pixels.isEmpty else { return 0 }
        return PixelStatistics.encodedLuminance(lit.rgba, pixels: pixels)
            - PixelStatistics.encodedLuminance(plain.rgba, pixels: pixels)
    }

    /// The pixel indices whose colour differs between `a` and `b`.
    ///
    /// Range: two stills of one size. Cost: O(pixels). Deterministic.
    static func changedPixels(_ a: StillImage, _ b: StillImage) -> [Int] {
        var pixels: [Int] = []
        let count: Int = min(a.rgba.count, b.rgba.count) / 4
        for pixel in 0..<count {
            let k: Int = pixel * 4
            if a.rgba[k] != b.rgba[k] || a.rgba[k + 1] != b.rgba[k + 1] || a.rgba[k + 2] != b.rgba[k + 2] {
                pixels.append(pixel)
            }
        }
        return pixels
    }

    /// The mean HSV-saturation rise (encoded channels) of `lit` over `plain` on the pixels whose colour differs (0
    /// when none does): how far a white-fitted part moved towards its role colour.
    ///
    /// Range: two stills of one size. Cost: O(pixels). Deterministic.
    static func saturationRise(_ lit: StillImage, over plain: StillImage) -> Double {
        func saturation(_ rgba: [UInt8], _ k: Int) -> Double {
            let high: Double = Double(max(rgba[k], rgba[k + 1], rgba[k + 2]))
            let low: Double = Double(min(rgba[k], rgba[k + 1], rgba[k + 2]))
            return high > 0 ? (high - low) / high : 0
        }
        let pixels: [Int] = changedPixels(lit, plain)
        guard !pixels.isEmpty else { return 0 }
        var sum: Double = 0
        for pixel in pixels {
            sum += saturation(lit.rgba, pixel * 4) - saturation(plain.rgba, pixel * 4)
        }
        return sum / Double(pixels.count)
    }

    /// `value` with four decimals (a PROBE field).
    ///
    /// Range: any finite value. Cost: O(1). Deterministic.
    static func format(_ value: Double) -> String {
        String(format: "%.4f", value)
    }

    // MARK: - Input view (FR-007 … 010; SC-001, SC-004)

    @Test func inputViewMatchesThePureController() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        for id in Self.inputIDs {
            try Self.checkInputView(try Self.fixture(id, curriculum: curriculum))
        }
    }

    /// The input-view checks of the file header on `fixture`.
    static func checkInputView(_ fixture: Fixture) throws {
        let level: PolarWaveglassLevel = fixture.level
        let play: PolarWaveglassPlay = fixture.play
        let state: PolarWaveglassViewState = fixture.viewState
        let id: String = level.id
        let tick: Int = fixture.tick
        let steps: [DialStep] = dialSteps(level, setting: play.setting)
        let crests: Int = fixture.snapshot.rim.crests.count
        #expect(!steps.isEmpty, "\(id): a steppable dial")

        // Update: the view is named, stamps the play's tick (0 before the first action), or the tick it is given.
        let stamped: (view: PolarWaveglassInputView, log: PolarOutputLog) = makeView(fixture)
        #expect(stamped.view.accessibilityIdentifier == viewIdentifier, "\(id): the view's identifier")
        #expect(stamped.view.tick == tick, "\(id): the view stamps the play's tick \(tick): \(stamped.view.tick)")
        update(stamped.view, fixture, tick: tick + 7)
        #expect(stamped.view.tick == tick + 7, "\(id): the view stamps the given tick")
        #expect(controller(stamped.view) != nil, "\(id): the view made its interaction on update")

        // Key commands: the table in order, titles, routing, and every kind through its key equals the pure path.
        let keyed: (view: PolarWaveglassInputView, log: PolarOutputLog) = makeView(fixture)
        let commands: [UIKeyCommand] = keyed.view.keyCommands ?? []
        let bindings: [SceneKeyBinding<PolarKeyCommand>] = PolarWaveglassInputMap.bindings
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
            let binding: SceneKeyBinding<PolarKeyCommand> = bindings[row]
            kinds.insert(kindName(binding.command))
            #expect(command.title == title(binding.command), "row \(row): title \(command.title)")
            let want: String = SceneAccessibilityProbe.keyName(binding.input,
                                                               SceneKeyCommands.modifierFlags(binding.modifiers))
            #expect(SceneAccessibilityProbe.keyName(command.input ?? "", command.modifierFlags) == want,
                    "row \(row): key \(want)")
            #expect(Self.command(of: command) == binding.command, "row \(row): the key routes to its command")
            #expect(PolarWaveglassInputMap.command(input: binding.input, modifiers: binding.modifiers)
                    == binding.command, "row \(row): the input map routes its own row")
        }
        #expect(keys.count == commands.count, "every key command is unique")
        #expect(keys == expectedKeys(), "key table: \(keys.sorted())")
        #expect(titles.count == keyRows, "\(titles.count) distinct titles")
        #expect(titles.contains("Next dial") && titles.contains("Previous dial"), "dial titles: \(titles.sorted())")
        #expect(kinds.count == keyKinds, "\(keyKinds) command kinds: \(kinds.sorted())")
        let sequence: [PolarKeyCommand] = [
            .nextDial, .previousDial, .nextCrest, .previousCrest, .nextGate, .previousGate, .nextShard,
            .previousShard, .clearSelection, .nextDial, .step(direction: 1), .step(direction: -1), .undo, .redo,
            .restart, .check, .resetView,
        ]
        var pureKeys: PolarWaveglassInteraction = makePure(fixture)
        var pureKeyOutputs: [PolarInteractionOutput] = []
        var unbound: [PolarKeyCommand] = []
        var usedKinds: Set<String> = []
        for command in sequence {
            guard let key = Self.key(for: command, in: commands), let routed = Self.command(of: key) else {
                unbound.append(command)
                continue
            }
            usedKinds.insert(kindName(routed))
            keyed.view.perform(routed)
            pureKeyOutputs.append(Self.command(&pureKeys, command, fixture))
        }
        #expect(unbound.isEmpty, "\(id): every command of the sequence has a key: \(unbound)")
        #expect(usedKinds.count == keyKinds, "\(id): the sequence uses all \(keyKinds) kinds: \(usedKinds.sorted())")
        #expect(!actions(pureKeyOutputs).isEmpty, "\(id): the key sequence sends actions (check sends a commit)")
        expectParity("\(id) keys", view: keyed.view, log: keyed.log, pure: pureKeys, pureOutputs: pureKeyOutputs)

        // Accessibility elements: one per dial, crest, gate and shard, labelled, valued, traited and framed.
        let fresh: (view: PolarWaveglassInputView, log: PolarOutputLog) = makeView(fixture)
        guard let interaction = controller(fresh.view) else {
            Issue.record("\(id): the view made no interaction on update")
            return
        }
        let authored: OrbitCamera = interaction.camera
        let controls: [ObjectControl] = PolarWaveglassInputMap.controls(level: level, play: play,
                                                                         snapshot: fixture.snapshot)
        var ids: Set<Int> = []
        for control in controls { ids.insert(control.id) }
        #expect(ids == expectedIDs(fixture), "\(id): control ids \(ids.sorted())")
        #expect(ids.count == controls.count, "\(id): every control id is unique")
        for control in controls {
            guard let text = expectedText(control, fixture: fixture) else {
                Issue.record("\(id): control \(control.id) is not in the data model")
                continue
            }
            if text.exact {
                #expect(control.label == text.label, "\(id): \(control.id) label \(control.label)")
            } else {
                #expect(control.label.hasPrefix(text.label), "\(id): \(control.id) label \(control.label)")
            }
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
        for element in visibleIDs where dial(ofElement: element, level: level) != nil { visibleDials += 1 }
        #expect(visibleDials > 0, "\(id): a dial element is visible at the authored view")
        #expect(!SceneAccessibilityProbe.containerNames(of: fresh.view).contains(SceneAccessibility.resetViewName),
                "\(id): no Reset view action")
        let elementFailures: [String] = SceneAccessibilityProbe.elementFailures(
            id, controls: controls, elements: before, model: model, visible: visibleIDs,
            traits: { (control: ObjectControl) -> UIAccessibilityTraits in expectedTraits(control, level: level) },
            touchTarget: touchTarget, tolerance: frameTolerance)
        for failure in elementFailures { Issue.record(Comment(rawValue: failure)) }

        // Element actions: the UIKit element and the view entry give the pure accessibility outputs.
        var both: PolarVariable? = nil
        for step in steps where both == nil {
            if stepsBothWays(level, setting: play.setting, step.variable) { both = step.variable }
        }
        var accessCases: [(name: String, control: Int, steps: [ControlAction], acts: Int?)] = []
        if crests > 0 { accessCases.append(("crest", PolarWaveglassPicking.id(.crest(0)), [.activate], 0)) }
        if !level.gates.isEmpty { accessCases.append(("gate", PolarWaveglassPicking.id(.gate(0)), [.activate], 0)) }
        if !level.shards.isEmpty {
            accessCases.append(("shard", PolarWaveglassPicking.id(.shard(0)), [.activate], 0))
        }
        if let both {
            let control: Int = dialID(both)
            accessCases.append(("dial both ways", control, [.increment, .decrement, .increment], 3))
            for entry in controls where entry.id == control {
                for name in entry.actions { accessCases.append(("action \(name)", control, [.named(name)], nil)) }
            }
        } else if let first = steps.first {
            let control: Int = dialID(first.variable)
            accessCases.append(("dial one way", control, [first.direction > 0 ? .increment : .decrement], 1))
        }
        for variable in dials(level) where isFixed(level, variable) {
            accessCases.append(("fixed dial", dialID(variable), [.increment], 0))
            break
        }
        for access in accessCases {
            let byElement: (view: PolarWaveglassInputView, log: PolarOutputLog) = makeView(fixture)
            let byEntry: (view: PolarWaveglassInputView, log: PolarOutputLog) = makeView(fixture)
            var pure: PolarWaveglassInteraction = makePure(fixture)
            let driven: (outputs: [PolarInteractionOutput], trace: [AccessibilityStepTrace]) =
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
            let pureOutputs: [PolarInteractionOutput] = driven.outputs
            expectParity("\(id) accessibility \(access.name) element", view: byElement.view, log: byElement.log,
                         pure: pure, pureOutputs: pureOutputs)
            expectParity("\(id) accessibility \(access.name) entry", view: byEntry.view, log: byEntry.log,
                         pure: pure, pureOutputs: pureOutputs)
            if let acts = access.acts {
                #expect(actions(pureOutputs).count == acts,
                        "\(id) \(access.name): \(acts) actions: \(actions(pureOutputs))")
            }
        }

        // Taps on the first dial, crest, gate and shard a view point picks: each selected once the window ran out.
        var dialControls: [PolarControl] = []
        for variable in dials(level) { dialControls.append(.dial(variable)) }
        var crestControls: [PolarControl] = []
        for crest in 0..<crests { crestControls.append(.crest(crest)) }
        var gateControls: [PolarControl] = []
        for gate in level.gates.indices { gateControls.append(.gate(gate)) }
        var shardControls: [PolarControl] = []
        for shard in level.shards.indices { shardControls.append(.shard(shard)) }
        var tapped: [String] = []
        let groups: [(kind: String, controls: [PolarControl], required: Bool)] = [
            ("dial", dialControls, true), ("crest", crestControls, crests > 0),
            ("gate", gateControls, false), ("shard", shardControls, false),
        ]
        for group in groups {
            var shown: String = "none"
            let found: (selection: PolarSelection, point: Vec2)? = controlPoint(fixture, group.controls,
                                                                                camera: authored)
            if group.required { #expect(found != nil, "\(id): a view point picks a \(group.kind)") }
            if let found {
                let selected: PolarSelection? = tap(fixture, at: found.point, label: "\(id) \(group.kind) tap")
                #expect(selected == found.selection, "\(id): the tap selects \(name(found.selection))")
                shown = name(selected)
            }
            tapped.append("\(group.kind)=\(shown)")
        }

        // A sweep of 1.5 step travels on a steppable dial: pending (v, ±1) and its preview, then one step; the same
        // sweep cancelled before release sends nothing.
        var swept: String = "none"
        var found: (step: DialStep, ring: RingTwist?, start: Vec2)? = nil
        for step in steps where found == nil {
            let hub: RingTwist? = twist(fixture, step.variable, camera: authored)
            if let start = dialPoint(fixture, step.variable, camera: authored, ring: hub) {
                let usable: RingTwist? = hub?.usable(at: start, touchRadius: PolarInputSettings.standard.touchRadius)
                found = (step, usable, start)
            }
        }
        #expect(found != nil, "\(id): a usable view point on a steppable dial")
        if let found {
            let step: DialStep = found.step
            for cancelled in [false, true] {
                let view: (view: PolarWaveglassInputView, log: PolarOutputLog) = makeView(fixture)
                var pure: PolarWaveglassInteraction = makePure(fixture)
                var pureOutputs: [PolarInteractionOutput] = []
                let events: [PointerEvent] = sweep(from: found.start, ring: found.ring, direction: step.direction,
                                                   t0: 10, release: !cancelled)
                for (i, event) in events.enumerated() {
                    view.view.send(event)
                    pureOutputs.append(handle(&pure, event, fixture))
                    if i == dragMoves {
                        let pending: PolarPendingStep? = pure.pending
                        let want: PolarPendingStep = PolarPendingStep(variable: step.variable, count: step.direction)
                        let shown: String = String(describing: pending)
                        #expect(pending == want, "\(id): the sweep is pending \(name(step)): \(shown)")
                        #expect(pure.previewSetting(play) == step.setting, "\(id): the sweep previews the step")
                        #expect(controller(view.view)?.previewSetting(play) == step.setting,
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
                    let sent: [PolarWaveglassAction] = actions(pureOutputs)
                    #expect(sent == [stepAction(step, tick: tick)], "\(label): one step: \(sent)")
                    #expect(pure.pending == nil, "\(label): nothing pending after release")
                    #expect(pure.previewSetting(play) == nil, "\(label): no preview after release")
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
                hasAction: { (output: PolarInteractionOutput) -> Bool in !output.actions.isEmpty })
            for failure in dragged.failures { Issue.record(Comment(rawValue: failure)) }
            reset = dragged.reset
        }
        print("PROBE input-view \(id) keys=\(commands.count) elements=\(before.count) lenses=\(level.lenses.count) "
              + "crests=\(crests) gates=\(level.gates.count) shards=\(level.shards.count) "
              + tapped.joined(separator: " ") + " sweep=\(swept) reset=\(reset)")
    }

    // MARK: - Fallback (plan §Failure "Lit drawing in fallback")

    @Test func highlightOnTheFallbackChangesNothing() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry("pw-021", in: curriculum)
        let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry)
        drawing.failSetupForTesting = true
        drawing.setBeat(0)
        let host: RenderHost = try RenderHost(scene: drawing)
        let size: Int = PolarWaveglassLitStillTests.workSize
        let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        var selections: [PolarSelection] = [.dial(PolarVariable(lens: 0, dial: .twist)),
                                            .dial(PolarVariable(lens: 0, dial: .petals))]
        if !drawing.snapshot.rim.crests.isEmpty { selections.append(.crest(0)) }
        if !entry.level.gates.isEmpty { selections.append(.gate(0)) }
        if !entry.level.shards.isEmpty { selections.append(.shard(0)) }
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
        PolarWaveglassLitStillTests.finish(host, "fallback highlight")
    }

    // MARK: - Selection stills (FR-006, FR-012; SC-007, SC-008)

    /// Highlights each of `candidates` in turn on `drawing` and returns the first whose frame differs from `plain`
    /// (with that frame), else the last tried (nil when there is none).
    static func firstShown(_ candidates: [PolarSelection], drawing: PolarWaveglassLitDrawing, host: RenderHost,
                           plain: StillImage, gain: Double) throws -> (selection: PolarSelection, frame: StillImage)? {
        var last: (selection: PolarSelection, frame: StillImage)? = nil
        for selection in candidates {
            highlight(drawing, selection, gain: gain)
            let frame: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            last = (selection, frame)
            if frame != plain { return last }
        }
        return last
    }

    @Test func selectionStills() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let folder: String? = RegressionFixtures.stillsFolder
        let gain: Double = PolarInputSettings.standard.highlightGain
        let still: Vec2 = Vec2(Double(Self.size), Double(Self.size))
        let size: Int = Self.size
        for id in Self.stillIDs {
            let fixture: Fixture = try Self.fixture(id, curriculum: curriculum)
            let level: PolarWaveglassLevel = fixture.level
            let play: PolarWaveglassPlay = fixture.play
            let start: PolarSetting = play.setting
            let snapshot: PolarSceneSnapshot = fixture.snapshot
            let steps: [DialStep] = Self.dialSteps(level, setting: start)
            guard let step = steps.first, !snapshot.rim.crests.isEmpty else {
                Issue.record("\(id): a steppable dial (\(steps.count)) and a crest")
                continue
            }
            let lens: Int = step.variable.lens
            let dialSelection: PolarSelection = .dial(step.variable)

            // The pure controller sweeping that dial at the still's viewport previews the stepped setting.
            var pure: PolarWaveglassInteraction = Self.makePure(fixture, view: still)
            let camera: OrbitCamera = pure.camera
            let hub: RingTwist? = Self.twist(fixture, step.variable, camera: camera, view: still)
            if let from = Self.dialPoint(fixture, step.variable, camera: camera, view: still, ring: hub) {
                let ring: RingTwist? = hub?.usable(at: from, touchRadius: PolarInputSettings.standard.touchRadius)
                for event in Self.sweep(from: from, ring: ring, direction: step.direction, t0: 1, release: false) {
                    _ = Self.handle(&pure, event, fixture, viewport: still)
                }
                #expect(pure.previewSetting(play) == step.setting, "\(id): the sweep previews \(Self.name(step))")
                _ = pure.cancel()
            } else {
                Issue.record("\(id): no usable view point of \(Self.name(dialSelection)) at \(Self.size) px")
            }

            // (1) The lit drawing alone: plain, the three dials of the lens, a crest, a gate, a shard, cleared.
            let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(fixture.entry,
                                                                                            setting: start)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(scene: drawing)
            let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let codings: Int = drawing.codings
            let builds: Int = drawing.programBuilds
            var dialRises: [String] = []
            for dial in [PolarDial.twist, .petals, .amplitude] {
                let variable: PolarVariable = PolarVariable(lens: lens, dial: dial)
                Self.highlight(drawing, .dial(variable), gain: gain)
                let lit: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
                #expect(Self.isVariant(Self.programClass(drawing, .lens, lens), of: .lens),
                        "\(id): \(variable.controlID) draws lens \(lens) in its highlight variant")
                for other in level.lenses.indices where other != lens {
                    #expect(Self.programClass(drawing, .lens, other) == PolarWaveglassShaders.program(of: .lens),
                            "\(id): lens \(other) stays in its base class")
                }
                #expect(Self.programClass(drawing, .rim, 0) == PolarWaveglassShaders.program(of: .rim),
                        "\(id): the rim stays in its base class while a dial is selected")
                #expect(lit != plain, "\(id): the \(variable.controlID) highlight changes the lit frame")
                let rise: Double = Self.rise(lit, over: plain)
                #expect(rise >= Self.leastRise, "\(id): \(variable.controlID) rises \(rise)")
                dialRises.append("\(dial.rawValue)-rise=\(Self.format(rise))")
            }
            var used: Int = 1

            // A crest: the first whose highlight shows (a crest hidden from the authored camera changes no pixel).
            var crestCandidates: [PolarSelection] = []
            for crest in snapshot.rim.crests.indices { crestCandidates.append(.crest(crest)) }
            let crestShown: (selection: PolarSelection, frame: StillImage)? = try Self.firstShown(
                crestCandidates, drawing: drawing, host: host, plain: plain, gain: gain)
            #expect(Self.isVariant(Self.programClass(drawing, .rim, 0), of: .rim), "\(id): the rim's variant class")
            #expect(Self.programClass(drawing, .lens, lens) == PolarWaveglassShaders.program(of: .lens),
                    "\(id): the lens is back in its base class while a crest is selected")
            used += 1
            var crestSelection: PolarSelection = .crest(0)
            var crestText: String = "crest-rise=none crest-held=false crest-saturation-rise=none"
            if let crestShown {
                crestSelection = crestShown.selection
                var crestIndex: Int = 0
                if case .crest(let c) = crestShown.selection { crestIndex = c }
                // A held bead (state 0) is fitted to white: its highlight shows as a saturation rise (SC-007).
                let held: Bool = crestIndex < drawing.states.beads.count && drawing.states.beads[crestIndex] < 0.5
                let lum: Double = Self.rise(crestShown.frame, over: plain)
                let saturation: Double = Self.saturationRise(crestShown.frame, over: plain)
                #expect(crestShown.frame != plain, "\(id): a crest highlight changes the lit frame")
                if held && lum < Self.leastRise {
                    #expect(saturation >= Self.leastRise, "\(id): the held crest saturates \(saturation)")
                } else {
                    #expect(lum >= Self.leastRise, "\(id): the crest rises \(lum)")
                }
                crestText = "crest-rise=\(Self.format(lum)) crest-held=\(held) "
                    + "crest-saturation-rise=\(Self.format(saturation))"
            }

            // A gate and a shard, when the level has them.
            var elementTexts: [String] = []
            let groups: [(kind: PolarPartKind, name: String, selections: [PolarSelection])] = [
                (.gates, "gate", level.gates.indices.map { (g: Int) -> PolarSelection in .gate(g) }),
                (.shards, "shard", level.shards.indices.map { (s: Int) -> PolarSelection in .shard(s) }),
            ]
            for group in groups {
                guard !group.selections.isEmpty else {
                    elementTexts.append("\(group.name)-rise=none")
                    continue
                }
                let shown: (selection: PolarSelection, frame: StillImage)? = try Self.firstShown(
                    group.selections, drawing: drawing, host: host, plain: plain, gain: gain)
                used += 1
                #expect(Self.isVariant(Self.programClass(drawing, group.kind, 0), of: group.kind),
                        "\(id): the \(group.name)s' variant class")
                #expect(Self.programClass(drawing, .rim, 0) == PolarWaveglassShaders.program(of: .rim),
                        "\(id): the rim is back in its base class while a \(group.name) is selected")
                guard let shown, shown.frame != plain else {
                    Issue.record("\(id): no \(group.name) highlight changes the lit frame")
                    elementTexts.append("\(group.name)-rise=none")
                    continue
                }
                let rise: Double = Self.rise(shown.frame, over: plain)
                #expect(rise >= Self.leastRise, "\(id): \(Self.name(shown.selection)) rises \(rise)")
                elementTexts.append("\(group.name)-rise=\(Self.format(rise))")
            }

            Self.highlight(drawing, nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(drawing.codings == codings, "\(id): no mesh recoded by the highlight (\(drawing.codings))")
            let variants: Int = drawing.programBuilds - builds
            print("PROBE highlight-rebuild \(id) codings=\(drawing.codings - codings) variant-programs=\(variants)")
            #expect(variants == used, "\(id): \(variants) variant programs built (\(used) used)")
            for part in snapshot.parts {
                let built: Int? = Self.programClass(drawing, part.kind, part.index)
                #expect(built == PolarWaveglassShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is back in its base class: \(String(describing: built))")
            }
            #expect(drawing.fallbackReason == nil, "\(id): \(drawing.fallbackReason ?? "")")
            #expect(cleared == plain, "\(id): clearing the highlight restores the plain frame")
            print("PROBE input-highlight \(id) " + dialRises.joined(separator: " ") + " \(crestText) "
                  + elementTexts.joined(separator: " "))

            // (2) The presentation with the glow: the dial, crest and preview stills.
            let shown: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(fixture.entry,
                                                                                          setting: start)
            shown.setBeat(0)
            let scene: EffectScene = try PolarWaveglassLitStillTests.glowing(shown, entry: fixture.entry, tier: 0)
            host.replaceScene(scene)
            let noneStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, dialSelection, gain: gain)
            let dialStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, crestSelection, gain: gain)
            let crestStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            Self.highlight(shown, dialSelection, gain: gain)
            shown.update(setting: step.setting)
            let previewStill: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(shown.sceneReason == nil, "\(id): \(shown.sceneReason ?? "")")
            #expect(scene.lastError == nil, "\(id): \(String(describing: scene.lastError))")
            #expect(host.lastError == nil, "\(id): \(String(describing: host.lastError))")
            PolarWaveglassLitStillTests.finish(host, id)

            print("PROBE input-selection \(id) dial=\(Self.name(dialSelection)) crest=\(Self.name(crestSelection)) "
                  + "preview=\(Self.name(step))")
            #expect(dialStill != noneStill, "\(id): the dial highlight changes the presented frame")
            #expect(crestStill != noneStill, "\(id): the crest highlight changes the presented frame")
            #expect(previewStill != dialStill, "\(id): the preview changes the presented frame")
            try StillProbe.publish(dialStill, probe: "input-still", id: "\(id)-dial", folder: folder)
            try StillProbe.publish(crestStill, probe: "input-still", id: "\(id)-crest", folder: folder)
            try StillProbe.publish(previewStill, probe: "input-still", id: "\(id)-preview", folder: folder)
        }
    }

    // MARK: - The R03-G09-05 lit stills with nothing selected (SC-007)

    /// T-R03G0906-032 (spec §Edge Cases, a crest that vanishes): `update` with a stepped play moves a selected crest
    /// to its spoke's new index or clears it, delivering exactly one output (the new selection, no action, no
    /// feedback); a second `update` with the same play delivers none. Walks witness steps until a shifted and a
    /// cleared crest were both seen (at most 30 levels).
    @Test func updateMovesTheSelectedCrestToItsSpoke() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        var shifted: Int = 0
        var cleared: Int = 0
        var levels: Int = 0
        for entry in curriculum.entries {
            if levels >= 30 || (shifted > 0 && cleared > 0) { break }
            levels += 1
            let level: PolarWaveglassLevel = entry.level
            var cache: PolarSceneCache = PolarSceneCache(level: level)
            var play: PolarWaveglassPlay = PolarWaveglassPlay(level: level)
            for move in entry.moves {
                let action: PolarWaveglassAction = .step(control: move.variable.controlID, direction: move.direction,
                                                         tick: (play.tick ?? 0) + 1)
                var next: PolarWaveglassPlay = play
                guard case .success = next.apply(action) else { break }
                let before: PolarSceneSnapshot = try cache.snapshot(setting: play.setting, tier: 0)
                let after: PolarSceneSnapshot = try cache.snapshot(setting: next.setting, tier: 0)
                for crest in before.rim.crests.indices {
                    let spoke: Int = before.rim.crests[crest]
                    let index: Int? = after.rim.crests.firstIndex(of: spoke)
                    if index == crest { continue }
                    let view: PolarWaveglassInputView = Self.newView()
                    let log: PolarOutputLog = view.mountForTesting(viewport: Self.viewport)
                    view.update(level: level, snapshot: before, play: play)
                    view.apply { (driver: inout PolarWaveglassInteraction,
                                  _: PolarWaveglassViewState) -> PolarInteractionOutput? in
                        driver.selection = .crest(crest)
                        return nil
                    }
                    let start: Int = log.outputs.count
                    view.update(level: level, snapshot: after, play: next)
                    let expected: PolarSelection? = index.map { (i: Int) -> PolarSelection in .crest(i) }
                    #expect(view.interaction?.selection == expected, "\(level.id) crest \(crest) spoke \(spoke)")
                    #expect(log.outputs.count == start + 1, "\(level.id) crest \(crest): one output")
                    if let last = log.outputs.last, log.outputs.count == start + 1 {
                        #expect(last == PolarInteractionOutput(selection: expected), "\(level.id) crest \(crest)")
                    }
                    view.update(level: level, snapshot: after, play: next)
                    #expect(log.outputs.count == start + 1, "\(level.id) crest \(crest): a repeat delivers none")
                    if index == nil { cleared += 1 } else { shifted += 1 }
                }
                play = next
            }
        }
        print("PROBE crest-follow-view levels \(levels) shifted \(shifted) cleared \(cleared)")
        #expect(shifted > 0)
        #expect(cleared > 0)
    }

    /// T-R03G0906-031 (spec §Edge Cases, the preview highlight; SC-R03G0906-007): a crest index at or beyond the
    /// drawn rim's crest count draws no highlight: every part writes strength 0 over the whole part, stays in its
    /// base program class, and the frame equals the unhighlighted frame. Runs on pw-001 and pw-081.
    @Test func outOfRangeCrestDrawsNoHighlight() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let gain: Double = PolarInputSettings.standard.highlightGain
        let size: Int = PolarWaveglassLitStillTests.size
        for id in ["pw-001", "pw-081"] {
            let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(id, in: curriculum)
            let drawing: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry)
            drawing.setBeat(0)
            let host: RenderHost = try RenderHost(
                scene: try PolarWaveglassLitStillTests.glowing(drawing, entry: entry, tier: 0))
            let plain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let count: Int = drawing.snapshot.rim.crests.count
            var checked: Int = 0
            for crest in [count, count + 1, 23, 24] where crest >= count {
                Self.highlight(drawing, .crest(crest), gain: gain)
                for part in drawing.snapshot.parts {
                    let written: (strength: Double, codes: ClosedRange<Int>) =
                        drawing.highlight(kind: part.kind, index: part.index)
                    #expect(written.strength == 0, "\(id) crest \(crest): \(part.kind) \(part.index) is lit")
                    #expect(Self.programClass(drawing, part.kind, part.index)
                            == PolarWaveglassShaders.program(of: part.kind),
                            "\(id) crest \(crest): \(part.kind) \(part.index) left its base class")
                }
                let frame: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
                #expect(frame == plain, "\(id) crest \(crest): the frame changed")
                checked += 1
            }
            Self.highlight(drawing, nil, gain: gain)
            print("PROBE crest-out-of-range \(id) crests \(count) checked \(checked)")
            #expect(checked >= 3)
        }
    }

    @Test func unselectedLitStillsAreUnchanged() throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let gain: Double = PolarInputSettings.standard.highlightGain
        let size: Int = PolarWaveglassLitStillTests.size
        #expect(Set(Self.pinnedLitStills.keys) == Set(PolarWaveglassLitStillTests.stillIDs),
                "a pinned digest per R03-G09-05 lit still")
        for id in PolarWaveglassLitStillTests.stillIDs {
            let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(id, in: curriculum)
            let level: PolarWaveglassLevel = entry.level
            // (1) The stored still, drawn as the R03-G09-05 test draws it (reused): the committed digest.
            let m: PolarWaveglassLitStillTests.LitMeasure = try PolarWaveglassLitStillTests.measure(entry, tier: 0)
            let hex: String = try StillProbe.record(m.withGlow, id: id, folder: nil)
            let pinned: String = Self.pinnedLitStills[id] ?? ""

            // (2) One glowing presentation: never highlighted, then a dial, a crest, a gate and a shard set and
            // cleared.
            let reference: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry)
            reference.setBeat(0)
            let host: RenderHost = try RenderHost(
                scene: try PolarWaveglassLitStillTests.glowing(reference, entry: entry, tier: 0))
            let never: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            let shown: PolarWaveglassLitDrawing = try PolarWaveglassLitStillTests.drawing(entry)
            shown.setBeat(0)
            let scene: EffectScene = try PolarWaveglassLitStillTests.glowing(shown, entry: entry, tier: 0)
            host.replaceScene(scene)
            // Any element of a group counts: an element hidden from the still camera changes no pixel.
            var selections: [[PolarSelection]] = []
            var dialGroup: [PolarSelection] = []
            for variable in Self.dials(level) { dialGroup.append(.dial(variable)) }
            selections.append(dialGroup)
            var crestGroup: [PolarSelection] = []
            for crest in shown.snapshot.rim.crests.indices { crestGroup.append(.crest(crest)) }
            if !crestGroup.isEmpty { selections.append(crestGroup) }
            var gateGroup: [PolarSelection] = []
            for gate in level.gates.indices { gateGroup.append(.gate(gate)) }
            if !gateGroup.isEmpty { selections.append(gateGroup) }
            var shardGroup: [PolarSelection] = []
            for shard in level.shards.indices { shardGroup.append(.shard(shard)) }
            if !shardGroup.isEmpty { selections.append(shardGroup) }
            var changed: Int = 0
            for group in selections {
                for selection in group {
                    Self.highlight(shown, selection, gain: gain)
                    let lit: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
                    if lit != never {
                        changed += 1
                        break
                    }
                }
            }
            Self.highlight(shown, nil, gain: gain)
            let cleared: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            for part in shown.snapshot.parts {
                let built: Int? = Self.programClass(shown, part.kind, part.index)
                #expect(built == PolarWaveglassShaders.program(of: part.kind),
                        "\(id): \(part.kind) \(part.index) is in its base class after clearing")
            }
            Self.highlight(shown, .dial(PolarVariable(lens: 0, dial: .twist)), gain: 0)
            let zeroGain: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(shown.fallbackReason == nil, "\(id): \(shown.fallbackReason ?? "")")
            #expect(scene.lastError == nil && host.lastError == nil, "\(id): the host keeps presenting")
            PolarWaveglassLitStillTests.finish(host, "\(id) unselected")

            print("PROBE input-unselected \(id) sha256=\(hex) equal=\(hex == pinned) cleared=\(cleared == never)")
            #expect(hex == pinned, "\(id): the unselected still is the R03-G09-05 lit still")
            #expect(changed == selections.count, "\(id): \(changed) of \(selections.count) highlights show")
            #expect(cleared == never, "\(id): a cleared highlight draws the never-selected frame")
            #expect(zeroGain == never, "\(id): gain 0 highlights nothing")
        }
    }
}
#endif
