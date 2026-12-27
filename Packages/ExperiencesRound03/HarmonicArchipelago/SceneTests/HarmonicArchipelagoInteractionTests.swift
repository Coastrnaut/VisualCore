// HarmonicArchipelagoInteractionTests — feature R03-G04-06 T-R03G0406-008, 010, 012, 013, 015, 017 and 019
// (agent D) (FR-R03G0406-001 … 011; SC-R03G0406-001 … 006; spec clarifications 1 … 6, US1 … US5, Edge Cases and
// Counterexamples 1 … 3; research D2 … D8; data-model.md; contracts/interaction.md). Host tests of the pure Harmonic
// Archipelago input controller, modelled on PrismSymphonyInteractionTests (R03-G03-06).
//
// The transcripts are defined in Fixtures/interaction-transcripts.json (schema 1, sorted keys): level, kind, island,
// signed travel in points (`arc`: arc travel for a crown twist, screen +x travel for a rock drag), sub-steps, finish,
// camera values and the expected actions, moves, pending count, final state fingerprint and R03-G04-02 replay digest
// (computed from the curriculum levels alone, independently of the controller).
// Pointer locations are computed, never stored: projected crown centres (world(anchor) + (0, 0.08, 0)), rock points
// (world(anchor) − (0, 0.45, 0)), part triangle centroids and screen scans are projected with the controller's camera
// into the fixed viewport, and the first candidate that an independent brute force (a ray against every part's
// triangles, nearest in depth, the island hit split into crown and rock by its world height against world(anchor).y
// + 0.04; else the 22-point screen distance to the projected island and membrane triangles) names as the wanted part
// is used. A crown twist moves the finger on a screen circle about the projected crown centre c at 24 … 44 points, so
// its tangential travel is the fixture's arc: the finger turns by sense · arc ÷ ρ radians (perp(x, y) = (y, −x) is
// anticlockwise on the y-down screen, sense = sign(ŷ · (eye − centre))), in steps of at most 0.1 rad. When no circle
// start gives a ring twist (a projected extent under 22 points) or the crown is seen edge-on, the finger moves along
// screen +x from a point on the crown within 21 points of its centre (the shared fallback); a rock drag always moves
// along screen +x. The harness plays the presenter: it applies every returned action to `HarmonicArchipelagoPlay` at a
// tick that starts at 1 and grows by 1 per sent action, recompiles the snapshot when the settings change, and reports
// refusals with `rejected(_:action:state:)`.
//
// Viewport (lead, 2026-12-04): the transcripts use a landscape 844 × 390 viewport. At a portrait 390 × 844 viewport the
// authored camera (2.2 radii, vertical field of view π/3, unchanged: the R03-G04-05 look digest and stills stay
// pinned) shows only about ±15° horizontally, so side islands project outside the view (0-based ha-041 island 0 at NDC
// x −1.8 … −1.1, most of ha-001 island 1). In landscape the bounding sphere (27° half-angle) fits both ways, so every
// island and membrane is on screen. The viewport-change transcript turns to portrait mid-twist (the touch-down pick
// stays). No test asserts that every island is pickable at a portrait authored view.
// Element ids (lead): mode element of island i → i, phase element → 400 + i, bridge b → 100 + b; the tests find
// elements by label and check these ids once. The harness never calls `time(now:)` (taps and drags resolve on their
// events), so the input view's rule of dropping a quiet `time(now:)` output does not change any comparison here.
//
// Checked: 16 touch transcripts (4 levels × crown twist one place, crown twist two or more places, rock drag, cancelled
// twist) give exactly their actions (a tune for one place, a set for more), one per gesture and only on release, with
// the pending count, selection and preview (only the touched island's value) before it; a 0-place twist, a system
// cancel, ±5,000-point twists and a 5,000-point rock drag (clamped to ±(S − 1) and ±(n − 1)), a second finger (discards
// and pinches), a viewport change mid-twist, a crown seen from below (pitch < 0: the opposite sense, the key vertex
// still moves with the finger), a crown seen exactly edge-on (no ring twist, screen +x), a rock touched on its upper
// half at pitch 1.2 (counterexample 3: the world-height split picks the rock), a snapshot of another level and a mode
// count discarded by a phase key; a hand-built level with one-control islands (a rock of a mode-fixed island is
// blocked with cue lockIsland, see `oneControlRule`); picking of ha-021, ha-041 and ha-081 agrees on an 8 × 8 lattice
// with the brute force (`PROBE picking <level> <agree>/64`) and drags from anything but an adjustable control never
// act; a membrane in front of a crown picks the membrane (counterexample 1); a point 15 points off an island's
// silhouette selects it; bridge taps on ha-021 and ha-081 read "Bridge b, island x to island y: holds|unsafe[, …]"
// from `ArchipelagoMembraneStates` and the judgement and send nothing; camera transcripts stay within the limits and
// the double tap resets exactly to the compiler's camera; keyboard (arrows and digits) and accessibility transcripts
// equal the 16 touch intents; the key table (23 bindings of 16 kinds) and `controls(…)`; 10 refusals (one per
// `ArchipelagoRejection`); every transcript replayed twice, fed to the replay digest and hashed into
// `PROBE interaction-digest <hex>` (fails while the pin is "RECORD").
//
// Assumed signatures (agent C's pure layer, contracts/interaction.md and data-model.md; drafted before the code
// existed). Every call goes through `API` below, so the lead aligns names in one place:
//   HarmonicArchipelagoInteraction(level:snapshot:) (settings default .standard), a struct;
//     .handle(_:viewport:snapshot:state:tick:) -> ArchipelagoInteractionOutput
//     .command(_ : ArchipelagoKeyCommand, state:tick:) -> ArchipelagoInteractionOutput
//     .accessibility(_ : ControlAction, control: Int, state:tick:) -> ArchipelagoInteractionOutput  [NOT in contract;
//       Prism's shape; `control` is an `ObjectControl.id` from `controls(…)`, found here by label]
//     .cancel() -> ArchipelagoInteractionOutput; .previewSettings(_:) -> ArchipelagoSettings
//     .rejected(_ : ActionRejected, action:state:) -> [ArchipelagoFeedback]
//     .camera: OrbitCamera; .orbit: BoundedOrbit [orbit NOT in contract; Prism has it];
//     .selection: ArchipelagoSelection? (.island(Int) | .bridge(Int), Equatable);
//     .pending: ArchipelagoPendingStep? (.control: ArchipelagoControl, .steps: Int)
//   ArchipelagoInteractionOutput: .actions, .feedback, .cameraChanged
//   ArchipelagoFeedback: .cue(ArchipelagoCue, island: Int?), .announce(String)
//   ArchipelagoControl(island:kind:) with kind .mode | .phase; ArchipelagoPickTarget (Equatable): .control(_),
//     .fixedControl(_), .island(Int), .bridge(Int), .blocker(ArchipelagoPartKind, Int) (storm index 0), .empty
//   HarmonicArchipelagoPicking.pickables(_:), .target(at:viewport:camera:pickables:level:touchRadius:) ->
//     (ArchipelagoPickTarget, Vec3?), .twist(island:level:viewport:camera:minimumExtent:) -> RingTwist?, .crownSplit
//   HarmonicArchipelagoInputMap.bindings, .controls(level:state:pending:), .bridgeReading(_:level:settings:),
//     .refusalText(_:island:level:state:)
//   ArchipelagoKeyCommand: nextIsland, previousIsland, nextBridge, previousBridge, phaseUp, phaseDown, modeUp,
//     modeDown, modePlace(Int), apply, clearPending, undo, redo, restart, check, resetView (Equatable)
//   ArchipelagoInputSettings.standard, init(stepTravel:touchRadius:highlightGain:) throws(ArchipelagoInputError),
//     ArchipelagoInputError.setting(name:value:) (Equatable) with .reasonCode "r3-g04.input"
// Assumed texts (research D7, data-model.md; 1-based numbers): pending counts "+k" and "\u{2212}k" (Prism's form);
// stones and storms numbered from 1 in bridge readings; adjustable controls carry the actions Undo, Redo, Restart and
// Check, static elements none.
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M6): the oracle geometry (view-projection, screen point,
// inside-with-margin, ray-box slab test, two-sided Möller–Trumbore entry) is the shared `SceneTestGeometry`
// (VisualCoreScenes, SceneInputTestKit.swift), whose bodies equal the copies this file kept until then.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

@Suite struct HarmonicArchipelagoInteractionTests {
    typealias Compiler = HarmonicArchipelagoSceneCompiler
    typealias Level = HarmonicArchipelagoLevel
    typealias Snapshot = ArchipelagoSceneSnapshot
    typealias Action = HarmonicArchipelagoAction
    typealias Output = ArchipelagoInteractionOutput
    typealias State = HarmonicArchipelagoState
    typealias Settings = ArchipelagoSettings
    typealias Interaction = HarmonicArchipelagoInteraction
    typealias Feedback = ArchipelagoFeedback
    typealias Key = ArchipelagoKeyCommand
    typealias Target = ArchipelagoPickTarget
    typealias Entry = ArchipelagoCurriculumEntry

    /// The pinned interaction digest (T-R03G0406-019: the lead pins it after two agreeing host runs).
    static let pinnedInteractionDigest: String = "6c8c95e145d77199a200ae269e1d9e0f6e963d2f45f80f95bb071d6523926d89"
    /// The shared picker's minimum touch radius, points.
    static let touchRadius: Double = 22
    /// The crown split of clarification 2: a hit at or above world(anchor).y + 0.04 is the crown.
    static let crownSplit: Double = 0.04
    /// The crown centre's height above the anchor (R03-G04-04 `crownLift`).
    static let crownLift: Double = 0.08
    /// The radius of a crown's key vertex on an island of more than one step (R03-G04-04 `crownKey`).
    static let keyRadius: Double = 0.52
    /// The radius of a crown's outer star vertices (R03-G04-04 `crownOuter`).
    static let crownOuter: Double = 0.42
    /// The depth below the anchor of the rock point a rock drag starts near, world units.
    static let rockDepth: Double = 0.45
    /// The levels of the picking lattice.
    static let pickingLevels: [String] = ["ha-021", "ha-041", "ha-081"]
    /// The levels of the transcripts, the camera and the control checks.
    static let transcriptLevels: [String] = ["ha-001", "ha-021", "ha-041", "ha-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a gesture's start keeps from the viewport edge, points.
    static let edgeMargin: Double = 30
    /// The finger distances from the projected crown centre tried for a ring twist, points (all above 22).
    static let twistRadii: [Double] = [44, 40, 36, 32, 28, 24]
    /// The finger angles tried per radius.
    static let twistAngles: Int = 48
    /// The largest finger turn per moved event of a twist, radians.
    static let twistAngleStep: Double = 0.1
    /// The named actions of every adjustable control.
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The fixture's transcript kinds.
    static let touchKinds: Set<String> = ["twist", "rock", "secondFinger", "viewportChange", "below", "edgeOn",
                                          "steepRock", "otherLevel", "otherControl"]
    static let cameraKinds: Set<String> = ["cameraDrag", "pinch", "doubleTapReset"]
    static let allKinds: Set<String> = touchKinds.union(cameraKinds).union(["surfaceDrag"])

    /// What a hit on the half of an island whose control is fixed gives, when the island's other control is
    /// adjustable (no curriculum level has such an island; the hand-built level of `oneControlIslands` does).
    /// The documents disagree (see the agent D report): US2 scenario 3, T-010's first clause, research D2's last
    /// sentences and the contract's `.fixedControl` say the half is blocked (cue lockIsland, the drag orbits); the
    /// edge case "Crown or rock", research D2's "an island with one control gives that control from either half" and
    /// T-010's second clause say the island's one control is taken from either half. One switch for the lead.
    enum OneControlRule {
        case blocked
        case eitherHalf
    }

    static let oneControlRule: OneControlRule = .blocked

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Assumed API (one place for every call of agent C's pure layer)

    /// Every call of an assumed signature; the lead aligns the names here.
    enum API {
        static func interaction(level: Level, snapshot: Snapshot) -> Interaction {
            HarmonicArchipelagoInteraction(level: level, snapshot: snapshot)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, state: State, tick: Int) -> Output {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, state: state, tick: tick)
        }

        static func command(_ interaction: inout Interaction, _ command: Key, state: State, tick: Int) -> Output {
            interaction.command(command, state: state, tick: tick)
        }

        static func accessibility(_ interaction: inout Interaction, _ action: ControlAction, control: Int,
                                  state: State, tick: Int) -> Output {
            interaction.accessibility(action, control: control, state: state, tick: tick)
        }

        static func cancel(_ interaction: inout Interaction) -> Output {
            interaction.cancel()
        }

        static func rejected(_ interaction: Interaction, _ rejection: ActionRejected, action: Action,
                             state: State) -> [Feedback] {
            interaction.rejected(rejection, action: action, state: state)
        }

        static func preview(_ interaction: Interaction, _ state: State) -> Settings {
            interaction.previewSettings(state)
        }

        static func camera(_ interaction: Interaction) -> OrbitCamera {
            interaction.camera
        }

        static func orbit(_ interaction: Interaction) -> BoundedOrbit {
            interaction.orbit
        }

        /// The selection as text: "island i", "bridge b" or "none" (0-based).
        static func selection(_ interaction: Interaction) -> String {
            guard let selection = interaction.selection else { return "none" }
            switch selection {
            case .island(let island): return "island \(island)"
            case .bridge(let bridge): return "bridge \(bridge)"
            }
        }

        /// The pending count as a value, or nil.
        static func pending(_ interaction: Interaction) -> Pending? {
            guard let pending = interaction.pending else { return nil }
            return Pending(island: pending.control.island, phase: pending.control.kind == .phase,
                           steps: pending.steps)
        }

        static func pendingStep(_ pending: Pending) -> ArchipelagoPendingStep {
            ArchipelagoPendingStep(control: control(pending.island, phase: pending.phase), steps: pending.steps)
        }

        static func control(_ island: Int, phase: Bool) -> ArchipelagoControl {
            ArchipelagoControl(island: island, kind: phase ? .phase : .mode)
        }

        static func actions(_ output: Output) -> [Action] {
            output.actions
        }

        static func feedback(_ output: Output) -> [Feedback] {
            output.feedback
        }

        static func cameraChanged(_ output: Output) -> Bool {
            output.cameraChanged
        }

        /// A feedback item as text: "cue <cue> <island|->" or "announce <text>".
        static func text(_ item: Feedback) -> String {
            switch item {
            case .cue(let cue, let island):
                let named: String = island.map { (i: Int) -> String in String(i) } ?? "-"
                return "cue \(cue.rawValue) \(named)"
            case .announce(let text):
                return "announce " + text
            }
        }

        static func pickables(_ snapshot: Snapshot) -> [Pickable] {
            HarmonicArchipelagoPicking.pickables(snapshot)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level) -> (target: Target, point: Vec3?) {
            let found: (Target, Vec3?) = HarmonicArchipelagoPicking.target(
                at: point, viewport: viewport, camera: camera, pickables: pickables, level: level,
                touchRadius: HarmonicArchipelagoInteractionTests.touchRadius)
            return (found.0, found.1)
        }

        static func twist(island: Int, level: Level, viewport: Vec2, camera: OrbitCamera) -> RingTwist? {
            HarmonicArchipelagoPicking.twist(island: island, level: level, viewport: viewport, camera: camera,
                                             minimumExtent: HarmonicArchipelagoInteractionTests.touchRadius)
        }

        static var crownSplit: Double { HarmonicArchipelagoPicking.crownSplit }

        static var bindings: [SceneKeyBinding<Key>] { HarmonicArchipelagoInputMap.bindings }

        static func controls(level: Level, state: State, pending: Pending?) -> [ObjectControl] {
            let step: ArchipelagoPendingStep? = pending.map { (p: Pending) -> ArchipelagoPendingStep in
                pendingStep(p)
            }
            return HarmonicArchipelagoInputMap.controls(level: level, state: state, pending: step)
        }

        static func bridgeReading(_ bridge: Int, level: Level, settings: Settings) -> String {
            HarmonicArchipelagoInputMap.bridgeReading(bridge, level: level, settings: settings)
        }

        static func refusalText(_ reason: ArchipelagoRejection, island: Int?, level: Level,
                                state: State) -> String? {
            HarmonicArchipelagoInputMap.refusalText(reason, island: island, level: level, state: state)
        }

        static func standardSettings() -> (stepTravel: Double, touchRadius: Double, highlightGain: Double) {
            let standard: ArchipelagoInputSettings = ArchipelagoInputSettings.standard
            return (standard.stepTravel, standard.touchRadius, standard.highlightGain)
        }

        /// nil when accepted, else the refusal's (name, value, reason code).
        static func settingsRefusal(_ stepTravel: Double, _ touchRadius: Double,
                                    _ highlightGain: Double) -> (name: String, value: Double, code: String)? {
            do {
                _ = try ArchipelagoInputSettings(stepTravel: stepTravel, touchRadius: touchRadius,
                                                 highlightGain: highlightGain)
                return nil
            } catch {
                // Typed throws: `error` is an ArchipelagoInputError (an `as` pattern crashed the CI compiler).
                switch error {
                case .setting(let name, let value): return (name, value, error.reasonCode)
                }
            }
        }

        // Key commands (every case of `ArchipelagoKeyCommand` named once here).
        static let nextIsland: Key = .nextIsland
        static let previousIsland: Key = .previousIsland
        static let nextBridge: Key = .nextBridge
        static let previousBridge: Key = .previousBridge
        static let phaseUp: Key = .phaseUp
        static let phaseDown: Key = .phaseDown
        static let modeUp: Key = .modeUp
        static let modeDown: Key = .modeDown
        static func modePlace(_ digit: Int) -> Key { .modePlace(digit) }
        static let apply: Key = .apply
        static let clearPending: Key = .clearPending
        static let undo: Key = .undo
        static let redo: Key = .redo
        static let restart: Key = .restart
        static let check: Key = .check
        static let resetView: Key = .resetView

        // Pick targets (every case of `ArchipelagoPickTarget` built here).
        static func controlTarget(_ island: Int, phase: Bool) -> Target { .control(control(island, phase: phase)) }
        static func fixedControlTarget(_ island: Int, phase: Bool) -> Target {
            .fixedControl(control(island, phase: phase))
        }
        static func islandTarget(_ island: Int) -> Target { .island(island) }
        static func bridgeTarget(_ bridge: Int) -> Target { .bridge(bridge) }
        static func stonesTarget(_ bridge: Int) -> Target { .blocker(.stones, bridge) }
        static let stormTarget: Target = .blocker(.storm, 0)
        static let emptyTarget: Target = .empty

        /// Whether `target` is an adjustable control (the only target a drag may act on).
        static func isControl(_ target: Target) -> Bool {
            if case .control = target { return true }
            return false
        }
    }

    /// A pending count: the island, the control (phase or mode) and the signed places.
    struct Pending: Equatable, Sendable {
        let island: Int
        let phase: Bool
        let steps: Int
    }

    // MARK: Fixture

    /// The transcript fixture (schema 1).
    struct Fixture: Decodable, Sendable {
        let schema: Int
        let stepTravel: Double
        let viewport: [Double]
        let transcripts: [Spec]
    }

    /// One transcript definition; the fields used depend on `kind`.
    struct Spec: Decodable, Sendable {
        let name: String
        let kind: String
        let level: String
        let tick: Int
        let expect: Expect
        let island: Int?
        /// Signed travel in points: arc travel for a crown twist (positive asks for +places: the finger follows the
        /// crown's sense), screen +x travel for a rock drag.
        let arc: Double?
        /// A second, signed travel after `arc` (the 0-place twist goes forward, then back).
        let returnArc: Double?
        let substeps: Int?
        let finish: String?
        let parity: Bool?
        let secondOffset: [Double]?
        let pinchScale: Double?
        let startSpan: Double?
        let viewport2: [Double]?
        let otherLevel: String?
        /// "stones", "storm", "fixedIsland", "membrane" or "empty".
        let surface: String?
        let surfaceIndex: Int?
        let deltaPoints: [Double]?
        /// The camera pitch a "below" or "steepRock" transcript drives to first, radians.
        let pitch: Double?
    }

    /// What a transcript must give.
    struct Expect: Decodable, Sendable {
        /// "tunePhase|tuneMode <island> <by> <tick>", "setPhase <island> <step> <tick>", "setMode <island> <index>
        /// <tick>", "undo|redo|restart|commit <tick>".
        let actions: [String]
        let moves: Int
        /// The SHA-256 state fingerprint after the transcript (computed independently of the play).
        let fingerprint: String
        /// The R03-G04-02 replay digest of the actions sent (computed independently of the play).
        let replayDigest: String
        /// The pending places just before the finishing event (0: none).
        let pending: Int?
        let cameraMoved: Bool?
        /// "yawMax", "yawMin", "pitchMax", "pitchMin", "distanceMax", "distanceMin" or "authored".
        let orbitEnd: String?
        /// The reasons of the refused actions, in order (none when absent).
        let refusals: [String]?
        /// Every feedback item of the transcript (unchecked when absent).
        let feedback: [String]?
    }

    /// The fixture, loaded once per process.
    static let fixture: Result<Fixture, FixtureError> = loadFixture()

    /// Loads Fixtures/interaction-transcripts.json from the test bundle.
    static func loadFixture() -> Result<Fixture, FixtureError> {
        guard let url = Bundle.module.url(forResource: "interaction-transcripts", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(.missing("Fixtures/interaction-transcripts.json"))
        }
        do {
            let data: Data = try Data(contentsOf: url)
            return .success(try JSONDecoder().decode(Fixture.self, from: data))
        } catch {
            return .failure(.missing("unreadable fixture: \(error)"))
        }
    }

    // MARK: Catalog

    /// The bundled curriculum, loaded once per process (the public curriculum API; the Core tests' fixtures are not
    /// reachable from this target).
    static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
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

    /// The witness tunes of `entry` as actions at ticks 1, 2, …, then a commit at the next tick.
    static func witnessActions(_ entry: Entry) -> [Action] {
        var actions: [Action] = []
        var tick: Int = 1
        for move in entry.tunes {
            if move.phase {
                actions.append(.tunePhase(island: move.island, by: move.by, tick: tick))
            } else {
                actions.append(.tuneMode(island: move.island, by: move.by, tick: tick))
            }
            tick += 1
        }
        actions.append(.commit(tick: tick))
        return actions
    }

    /// A hand-built level from ha-001 with one-control islands: island 0 keeps a 4-step phase ring but a fixed mode,
    /// island 1 keeps three modes but a fixed phase.
    static func oneControlLevel() throws -> Level {
        let base: Level = try entry("ha-001").level
        let a: ArchipelagoIsland = base.islands[0]
        let b: ArchipelagoIsland = base.islands[1]
        let phaseOnly: ArchipelagoIsland = ArchipelagoIsland(anchor: a.anchor, amplitude: a.amplitude, modes: [2],
                                                             startMode: 0, steps: 4, startStep: 0, phase: a.phase)
        let modeOnly: ArchipelagoIsland = ArchipelagoIsland(anchor: b.anchor, amplitude: b.amplitude,
                                                            modes: [1, 2, 3], startMode: 0, steps: 1, startStep: 0,
                                                            phase: b.phase)
        do {
            return try Level(id: "ha-one-control", islands: [phaseOnly, modeOnly], bridges: base.bridges,
                             stones: base.stones, volumes: base.volumes, clearance: base.clearance,
                             drift: base.drift, budget: base.budget)
        } catch {
            throw FixtureError.missing("one-control level refused: \(error.field)")
        }
    }

    // MARK: Actions and feedback as text

    /// The action of a fixture text, or nil.
    static func parseAction(_ text: String) -> Action? {
        let words: [Substring] = text.split(separator: " ")
        guard let head = words.first else { return nil }
        var numbers: [Int] = []
        for word in words.dropFirst() {
            guard let number = Int(word) else { return nil }
            numbers.append(number)
        }
        switch (String(head), numbers.count) {
        case ("tunePhase", 3): return .tunePhase(island: numbers[0], by: numbers[1], tick: numbers[2])
        case ("tuneMode", 3): return .tuneMode(island: numbers[0], by: numbers[1], tick: numbers[2])
        case ("setPhase", 3): return .setPhase(island: numbers[0], step: numbers[1], tick: numbers[2])
        case ("setMode", 3): return .setMode(island: numbers[0], index: numbers[1], tick: numbers[2])
        case ("undo", 1): return .undo(tick: numbers[0])
        case ("redo", 1): return .redo(tick: numbers[0])
        case ("restart", 1): return .restart(tick: numbers[0])
        case ("commit", 1): return .commit(tick: numbers[0])
        default: return nil
        }
    }

    /// The fixture text of an action.
    static func describe(_ action: Action) -> String {
        switch action {
        case .tunePhase(let island, let by, let tick): return "tunePhase \(island) \(by) \(tick)"
        case .tuneMode(let island, let by, let tick): return "tuneMode \(island) \(by) \(tick)"
        case .setPhase(let island, let step, let tick): return "setPhase \(island) \(step) \(tick)"
        case .setMode(let island, let index, let tick): return "setMode \(island) \(index) \(tick)"
        case .undo(let tick): return "undo \(tick)"
        case .redo(let tick): return "redo \(tick)"
        case .restart(let tick): return "restart \(tick)"
        case .commit(let tick): return "commit \(tick)"
        }
    }

    /// The fixture texts of actions.
    static func describe(_ actions: [Action]) -> [String] {
        var texts: [String] = []
        for action in actions { texts.append(describe(action)) }
        return texts
    }

    /// The fixture texts of feedback items.
    static func describe(feedback: [Feedback]) -> [String] {
        var texts: [String] = []
        for item in feedback { texts.append(API.text(item)) }
        return texts
    }

    /// The parsed expected actions of a spec (unparsable texts are reported).
    static func expectedActions(_ spec: Spec) -> [Action] {
        var actions: [Action] = []
        for text in spec.expect.actions {
            if let action = parseAction(text) { actions.append(action) } else { Issue.record("\(spec.name): \(text)") }
        }
        return actions
    }

    /// The fingerprint and moves after applying `actions` to a fresh play (independent of the controller).
    static func expectedEnd(_ level: Level, _ actions: [Action]) -> (fingerprint: String, moves: Int) {
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
        for action in actions { _ = play.apply(action) }
        return (play.state.fingerprint, play.state.movesSpent)
    }

    /// The cues of feedback.
    static func cues(_ feedback: [Feedback]) -> [String] {
        var result: [String] = []
        for text in describe(feedback: feedback) where text.hasPrefix("cue ") { result.append(text) }
        return result
    }

    /// The cue names of feedback (without the island).
    static func cueNames(_ feedback: [Feedback]) -> [String] {
        var result: [String] = []
        for text in cues(feedback) {
            let words: [Substring] = text.split(separator: " ")
            if words.count >= 2 { result.append(String(words[1])) }
        }
        return result
    }

    /// The announcements of feedback.
    static func spoken(_ feedback: [Feedback]) -> [String] {
        var result: [String] = []
        for text in describe(feedback: feedback) where text.hasPrefix("announce ") {
            result.append(String(text.dropFirst("announce ".count)))
        }
        return result
    }

    /// `value` wrapped into 0 ..< count.
    static func wrap(_ value: Int, _ count: Int) -> Int {
        ((value % count) + count) % count
    }

    /// The place count of a control: S for a phase, n for a mode.
    static func places(_ level: Level, island: Int, phase: Bool) -> Int {
        phase ? level.islands[island].steps : level.islands[island].modes.count
    }

    /// The current place of a control.
    static func current(_ settings: Settings, island: Int, phase: Bool) -> Int {
        phase ? settings.steps[island] : settings.modes[island]
    }

    /// `settings` with the island's control moved `steps` places round its ring or list.
    static func shifted(_ settings: Settings, island: Int, phase: Bool, steps: Int, level: Level) -> Settings {
        var result: Settings = settings
        let count: Int = places(level, island: island, phase: phase)
        if phase {
            result.steps[island] = wrap(result.steps[island] + steps, count)
        } else {
            result.modes[island] = wrap(result.modes[island] + steps, count)
        }
        return result
    }

    /// The pending count of a travel at `stepTravel`, rounded half away from zero, clamped to ±(count − 1).
    static func placesOf(_ travel: Double, stepTravel: Double, count: Int) -> Int {
        let raw: Int = Int((travel / stepTravel).rounded(.toNearestOrAwayFromZero))
        return min(max(raw, -(count - 1)), count - 1)
    }

    /// "+k" or "\u{2212}k" (assumed: Prism's form).
    static func signed(_ k: Int) -> String {
        k > 0 ? "+\(k)" : "\u{2212}\(-k)"
    }

    // MARK: Expected texts (research D7, clarification 1, data-model.md; written independently)

    /// "Bridge b, island x to island y" (1-based).
    static func bridgeLabel(_ level: Level, _ bridge: Int) -> String {
        let shape: ArchipelagoBridge = level.bridges[bridge]
        return "Bridge \(bridge + 1), island \(shape.from + 1) to island \(shape.to + 1)"
    }

    /// The bridge clause of an island's value (R03-G04-07 clarification 4): "; bridges: " then "<b + 1> " and
    /// `bridgeValue` for every bridge with `from` or `to` equal to the island, in bridge order, joined by "; "; ""
    /// for an island on no bridge.
    static func bridgeClause(_ level: Level, _ island: Int, settings: Settings) -> String {
        var parts: [String] = []
        for bridge in 0..<level.bridges.count {
            let shape: ArchipelagoBridge = level.bridges[bridge]
            if shape.from == island || shape.to == island {
                parts.append("\(bridge + 1) " + bridgeValue(level, bridge, settings: settings))
            }
        }
        return parts.isEmpty ? "" : "; bridges: " + parts.joined(separator: "; ")
    }

    /// The bridge's state words at `settings`: "holds" or "unsafe" from the membrane states the drawing uses, then
    /// ", misses stone s", ", touches storm v" or ", crosses bridge c" when the judgement's reason names the bridge.
    static func bridgeValue(_ level: Level, _ bridge: Int, settings: Settings) -> String {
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

    /// The bridge reading announced on a tap: label, ": ", value.
    static func bridgeReading(_ level: Level, _ bridge: Int, settings: Settings) -> String {
        bridgeLabel(level, bridge) + ": " + bridgeValue(level, bridge, settings: settings)
    }

    /// "Island i is fixed: mode m, step s + 1" (research D7).
    static func fixedText(_ level: Level, island: Int, settings: Settings) -> String {
        let shape: ArchipelagoIsland = level.islands[island]
        let mode: Int = shape.modes[settings.modes[island]]
        return "Island \(island + 1) is fixed: mode \(mode), step \(settings.steps[island] + 1)"
    }

    // MARK: Small helpers

    /// A 2-vector from a fixture pair.
    static func vec(_ values: [Double]) -> Vec2 {
        values.count >= 2 ? Vec2(values[0], values[1]) : Vec2(0, 0)
    }

    /// "(x, y)" with one decimal.
    static func text(_ point: Vec2) -> String {
        String(format: "(%.1f, %.1f)", point.x, point.y)
    }

    /// The sign (−1, 0, +1) of the screen turn from `a` to `b` about the origin (z of the 2-D cross product).
    static func turnSign(_ a: Vec2, _ b: Vec2) -> Double {
        let z: Double = a.x * b.y - a.y * b.x
        return z > 0 ? 1 : (z < 0 ? -1 : 0)
    }

    /// `v` turned by `angle` radians so that a positive angle starts along perp(v) = (v.y, −v.x), anticlockwise on
    /// the y-down screen.
    static func rotate(_ v: Vec2, _ angle: Double) -> Vec2 {
        let c: Double = cos(angle)
        let s: Double = sin(angle)
        return Vec2(v.x * c + v.y * s, -v.x * s + v.y * c)
    }

    // MARK: Island geometry (research D2, D3, written independently)

    /// The world point of a grid point: (x, z, −y) ÷ 16,384 (R03-G04-04 research D1).
    static func worldPoint(_ point: GridPoint) -> Vec3 {
        Vec3(Double(point.x) / 16_384, Double(point.z) / 16_384, Double(-point.y) / 16_384)
    }

    /// The world anchor of island `island`.
    static func anchor(_ level: Level, _ island: Int) -> Vec3 {
        worldPoint(level.islands[island].anchor)
    }

    /// The world crown centre of island `island`: world(anchor) + (0, 0.08, 0).
    static func crownCentre(_ level: Level, _ island: Int) -> Vec3 {
        anchor(level, island) + Vec3(0, crownLift, 0)
    }

    /// The crown's sense seen from `camera`: sign(ŷ · (eye − centre)).
    static func sense(centre: Vec3, camera: OrbitCamera) -> Double {
        let d: Double = camera.eye.y - centre.y
        return d > 0 ? 1 : (d < 0 ? -1 : 0)
    }

    /// The world key vertex of island `island`'s crown at step `step`: radius 0.52 at angle 2π · step ÷ S in the
    /// outline plane, mapped (a, b, c) → (a, c, −b), so (cos θ, 0, −sin θ) about the crown centre.
    static func keyVertex(_ level: Level, island: Int, step: Int) -> Vec3 {
        let angle: Double = 2 * Double.pi * Double(step) / Double(level.islands[island].steps)
        return crownCentre(level, island) + Vec3(keyRadius * cos(angle), 0, -keyRadius * sin(angle))
    }

    /// The target a hit on island `island` gives: crown (`crown` true) or rock, per clarification 2 and research D2.
    static func islandTarget(_ level: Level, island: Int, crown: Bool) -> Target {
        let shape: ArchipelagoIsland = level.islands[island]
        let phase: Bool = shape.steps > 1
        let mode: Bool = shape.modes.count > 1
        if !phase && !mode { return API.islandTarget(island) }
        if crown && phase { return API.controlTarget(island, phase: true) }
        if !crown && mode { return API.controlTarget(island, phase: false) }
        switch oneControlRule {
        case .blocked: return API.fixedControlTarget(island, phase: crown)
        case .eitherHalf: return API.controlTarget(island, phase: !crown)
        }
    }

    /// The target the brute force expects for a pick id and world hit point (data-model.md, written independently):
    /// island i → i (split by height), membrane b → 100 + b, stone part b → 200 + b, storm → 300. A fallback hit on an
    /// island (no point) counts as the crown when the crown is adjustable, else the rock (research D2).
    static func target(of id: Int, point: Vec3?, level: Level) -> Target {
        if id < 100 {
            guard id < level.islands.count else { return API.emptyTarget }
            let crown: Bool
            if let point {
                crown = point.y >= anchor(level, id).y + crownSplit
            } else {
                crown = level.islands[id].steps > 1
            }
            return islandTarget(level, island: id, crown: crown)
        }
        if id < 200 { return id - 100 < level.bridges.count ? API.bridgeTarget(id - 100) : API.emptyTarget }
        if id < 300 { return API.stonesTarget(id - 200) }
        return API.stormTarget
    }

    /// The pick id of a scene part: island i → i, membrane b → 100 + b, stones b → 200 + b, storm → 300.
    static func pickID(_ part: ArchipelagoScenePart) -> Int {
        switch part.kind {
        case .island: return part.index
        case .membrane: return 100 + part.index
        case .stones: return 200 + part.index
        case .storm: return 300
        }
    }

    // MARK: Brute-force depth picking (independent of ScenePicker)

    /// Up to 32 consecutive triangles of a part with their bounding box.
    struct Chunk {
        let low: Vec3
        let high: Vec3
        /// The first corner index (into the part's indices) and one past the last.
        let begin: Int
        let end: Int
    }

    /// One part of the brute force: its pick id, triangles and chunk boxes.
    struct Part {
        let id: Int
        let positions: [Vec3]
        let indices: [UInt32]
        let chunks: [Chunk]
    }

    /// Every part of a snapshot in ascending id order.
    struct Geometry {
        let parts: [Part]

        init(snapshot: Snapshot) {
            var parts: [Part] = []
            for part in snapshot.parts {
                let mesh: Mesh = part.mesh
                var chunks: [Chunk] = []
                var corner: Int = 0
                while corner + 2 < mesh.indices.count {
                    let end: Int = min(mesh.indices.count - mesh.indices.count % 3, corner + 96)
                    var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
                    var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
                    for k in corner..<end {
                        let p: Vec3 = mesh.positions[Int(mesh.indices[k])]
                        low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                        high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
                    }
                    let pad: Vec3 = Vec3(1e-6, 1e-6, 1e-6)
                    chunks.append(Chunk(low: low - pad, high: high + pad, begin: corner, end: end))
                    corner = end
                }
                parts.append(Part(id: HarmonicArchipelagoInteractionTests.pickID(part), positions: mesh.positions,
                                  indices: mesh.indices, chunks: chunks))
            }
            parts.sort { (a: Part, b: Part) -> Bool in a.id < b.id }
            self.parts = parts
        }

        /// The part with pick id `id`, or nil.
        func part(_ id: Int) -> Part? {
            for part in parts where part.id == id { return part }
            return nil
        }
    }

    /// The brute-force answer: the target, whether it was a surface hit, the fallback's screen distance, the hit's
    /// pick id and world point (nil without a surface hit).
    struct BruteHit: Equatable {
        let target: Target
        let geometric: Bool
        let screen: Double
        let id: Int?
        let point: Vec3?
    }

    /// The nearest entry of the ray (unit `d`) into `part`, or nil.
    static func partEntry(_ o: Vec3, _ d: Vec3, _ part: Part) -> Double? {
        var best: Double? = nil
        for chunk in part.chunks where SceneTestGeometry.rayHitsBox(o, d, chunk.low, chunk.high) {
            var k: Int = chunk.begin
            while k + 2 < chunk.end {
                let a: Vec3 = part.positions[Int(part.indices[k])]
                let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                k += 3
                if let t = SceneTestGeometry.triangleEntry(o, d, a, b, c), best == nil || t < best! { best = t }
            }
        }
        return best
    }

    /// The screen distance from `p` to segment a–b.
    static func segmentDistance(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> Double {
        let span: Vec2 = b - a
        let length2: Double = span.dot(span)
        let u: Double = length2 > 0 ? min(1, max(0, (p - a).dot(span) / length2)) : 0
        return (p - (a + span * u)).length
    }

    /// The screen distance from `touch` to the projected triangles of `part` (triangles with a vertex behind the
    /// camera skipped; 0 inside a triangle), or nil when no triangle projects.
    static func screenDistance(_ touch: Vec2, part: Part, viewProjection vp: Mat4, viewport: Vec2) -> Double? {
        var projected: [Vec2?] = []
        projected.reserveCapacity(part.positions.count)
        for position in part.positions {
            projected.append(ScreenProjection.project(position, viewProjection: vp, viewport: viewport)?.point)
        }
        var best: Double? = nil
        var k: Int = 0
        while k + 2 < part.indices.count {
            let ia: Int = Int(part.indices[k])
            let ib: Int = Int(part.indices[k + 1])
            let ic: Int = Int(part.indices[k + 2])
            k += 3
            guard let a = projected[ia], let b = projected[ib], let c = projected[ic] else { continue }
            let area: Double = (b - a).cross(c - a)
            var distance: Double = min(segmentDistance(touch, a, b), segmentDistance(touch, b, c),
                                       segmentDistance(touch, c, a))
            if area != 0 {
                let wa: Double = (b - touch).cross(c - touch) / area
                let wb: Double = (c - touch).cross(a - touch) / area
                if wa >= 0, wb >= 0, 1 - wa - wb >= 0 { distance = 0 }
            }
            if best == nil || distance < best! { best = distance }
        }
        return best
    }

    /// The brute-force pick at `touch`: the nearest triangle along the ray among all parts (ties within
    /// 1e-9 · max(1, d): the lower id), an island hit split by the hit's world height; without a surface hit, the
    /// island or membrane part whose projected triangles come nearest within 22 points (ties: the lower id); else
    /// empty.
    static func bruteForce(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry,
                           level: Level) -> BruteHit {
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        guard let inverse = vp.inverse,
              let ray = ScreenProjection.ray(through: touch, viewport: viewport, inverseViewProjection: inverse) else {
            return BruteHit(target: API.emptyTarget, geometric: false, screen: 0, id: nil, point: nil)
        }
        let o: Vec3 = ray.origin
        let d: Vec3 = ray.direction.normalized
        var best: (id: Int, t: Double)? = nil
        for part in geometry.parts {
            guard let t = partEntry(o, d, part) else { continue }
            if let current = best {
                let tolerance: Double = 1e-9 * max(1, max(t, current.t))
                if t < current.t - tolerance { best = (part.id, t) }
            } else {
                best = (part.id, t)
            }
        }
        if let hit = best {
            let point: Vec3 = o + d * hit.t
            return BruteHit(target: target(of: hit.id, point: point, level: level), geometric: true, screen: 0,
                            id: hit.id, point: point)
        }
        var fallback: (id: Int, screen: Double)? = nil
        for part in geometry.parts where part.id < 200 {
            guard let distance = screenDistance(touch, part: part, viewProjection: vp, viewport: viewport),
                  distance <= touchRadius else { continue }
            if let current = fallback {
                let tolerance: Double = 1e-9 * max(1, max(distance, current.screen))
                if distance < current.screen - tolerance { fallback = (part.id, distance) }
            } else {
                fallback = (part.id, distance)
            }
        }
        if let winner = fallback {
            return BruteHit(target: target(of: winner.id, point: nil, level: level), geometric: false,
                            screen: winner.screen, id: winner.id, point: nil)
        }
        return BruteHit(target: API.emptyTarget, geometric: false, screen: 0, id: nil, point: nil)
    }

    /// The 8 × 8 lattice of cell centres over the screen rectangle of the projected scene box (inside the viewport).
    static func lattice(_ snapshot: Snapshot, camera: OrbitCamera, viewport: Vec2) -> [Vec2] {
        var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        for part in snapshot.parts {
            for p in part.mesh.positions {
                low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
            }
        }
        var minX: Double = viewport.x
        var minY: Double = viewport.y
        var maxX: Double = 0
        var maxY: Double = 0
        for corner in 0..<8 {
            let c: Vec3 = Vec3(corner & 1 == 0 ? low.x : high.x, corner & 2 == 0 ? low.y : high.y,
                               corner & 4 == 0 ? low.z : high.z)
            guard let s = SceneTestGeometry.screen(c, camera, viewport) else { continue }
            minX = min(minX, s.x)
            minY = min(minY, s.y)
            maxX = max(maxX, s.x)
            maxY = max(maxY, s.y)
        }
        minX = max(minX, 1)
        minY = max(minY, 1)
        maxX = min(maxX, viewport.x - 1)
        maxY = min(maxY, viewport.y - 1)
        var points: [Vec2] = []
        let n: Double = Double(latticeSize)
        for row in 0..<latticeSize {
            for column in 0..<latticeSize {
                let x: Double = minX + (Double(column) + 0.5) / n * (maxX - minX)
                let y: Double = minY + (Double(row) + 0.5) / n * (maxY - minY)
                points.append(Vec2(x, y))
            }
        }
        return points
    }

    // MARK: Harness

    /// A refusal the play gave and the controller's feedback for it.
    struct Refusal {
        let rejection: ActionRejected
        let action: Action
        let feedback: [Feedback]
    }

    /// The snapshot and state of another level, for `Step.foreign`.
    struct Foreign {
        let snapshot: Snapshot
        let state: State
    }

    /// The presenter's side: the play, the scene cache and the controller; every returned action is applied at the
    /// rig's tick (1, then one more per sent action) and every refusal reported back with `rejected(_:action:state:)`.
    struct Rig {
        let level: Level
        var play: HarmonicArchipelagoPlay
        var cache: ArchipelagoSceneCache
        var snapshot: Snapshot
        var interaction: Interaction
        /// The tick of the next action.
        var tick: Int
        /// Every feedback item in order, refusal feedback included.
        var feedback: [Feedback] = []
        /// Every action sent to the play (accepted or refused).
        var sent: [Action] = []
        /// The refusals and their feedback.
        var refusals: [Refusal] = []
        /// Contract breaches seen (more than one action per call).
        var problems: [String] = []
        /// The snapshot and state of another level.
        var foreign: Foreign? = nil

        /// A rig at the level's start after `setup` (applied to the play only), with the controller built on the
        /// resulting snapshot at tick 0 and tier 0.
        init(level: Level, setup: [Action] = []) throws {
            self.level = level
            var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
            for action in setup {
                if case .failure(let rejection) = play.apply(action) {
                    throw FixtureError.missing("setup \(action) refused: \(rejection.reason)")
                }
            }
            var cache: ArchipelagoSceneCache = ArchipelagoSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(settings: play.state.settings, tick: 0, tier: 0)
            self.play = play
            self.cache = cache
            self.snapshot = snapshot
            self.interaction = API.interaction(level: level, snapshot: snapshot)
            self.tick = play.state.lastTick + 1
        }

        var camera: OrbitCamera { API.camera(interaction) }
        var orbit: BoundedOrbit { API.orbit(interaction) }
        var selection: String { API.selection(interaction) }
        var pending: Pending? { API.pending(interaction) }

        mutating func pointer(_ event: PointerEvent, viewport: Vec2) throws -> Output {
            let output: Output = API.handle(&interaction, event, viewport: viewport, snapshot: snapshot,
                                            state: play.state, tick: tick)
            try settle(output)
            return output
        }

        mutating func key(_ command: Key) throws -> Output {
            let output: Output = API.command(&interaction, command, state: play.state, tick: tick)
            try settle(output)
            return output
        }

        /// The id of the accessibility element labelled `label` now (nil when there is none).
        func controlID(_ label: String) -> Int? {
            let controls: [ObjectControl] = API.controls(level: level, state: play.state, pending: pending)
            for control in controls where control.label == label { return control.id }
            return nil
        }

        mutating func access(_ action: ControlAction, label: String) throws -> Output {
            guard let id = controlID(label) else { throw FixtureError.missing("no element \"\(label)\"") }
            let output: Output = API.accessibility(&interaction, action, control: id, state: play.state, tick: tick)
            try settle(output)
            return output
        }

        /// Tab until island `island` is selected (at most islands + 1 presses).
        mutating func tabTo(_ island: Int) throws {
            var presses: Int = 0
            while selection != "island \(island)" && presses <= level.islands.count {
                _ = try key(API.nextIsland)
                presses += 1
            }
        }

        mutating func perform(_ step: Step) throws -> Output {
            switch step {
            case .pointer(let event, let viewport):
                return try pointer(event, viewport: viewport)
            case .foreign(let event, let viewport):
                guard let foreign else { throw FixtureError.missing("no foreign snapshot") }
                let output: Output = API.handle(&interaction, event, viewport: viewport, snapshot: foreign.snapshot,
                                                state: foreign.state, tick: tick)
                try settle(output)
                return output
            case .systemCancel:
                let output: Output = API.cancel(&interaction)
                try settle(output)
                return output
            case .key(let command):
                return try key(command)
            case .access(let action, let label):
                return try access(action, label: label)
            }
        }

        /// Sends an action no input produced (a forged or late action) as the presenter would; returns the refusal
        /// feedback, or nil when the play accepted it.
        mutating func forge(_ action: Action) throws -> [Feedback]? {
            sent.append(action)
            tick += 1
            return try apply(action)
        }

        /// Records `output` and applies its actions.
        mutating func settle(_ output: Output) throws {
            feedback += API.feedback(output)
            let actions: [Action] = API.actions(output)
            if actions.count > 1 { problems.append("\(actions.count) actions in one output") }
            for action in actions {
                sent.append(action)
                tick += 1
                _ = try apply(action)
            }
        }

        /// Applies `action`; changed settings recompile the snapshot, a refusal is reported back.
        private mutating func apply(_ action: Action) throws -> [Feedback]? {
            switch play.apply(action) {
            case .success:
                if play.state.settings != snapshot.settings {
                    snapshot = try cache.snapshot(settings: play.state.settings, tick: 0, tier: 0)
                }
                return nil
            case .failure(let rejection):
                let answer: [Feedback] = API.rejected(interaction, rejection, action: action, state: play.state)
                refusals.append(Refusal(rejection: rejection, action: action, feedback: answer))
                feedback += answer
                return answer
            }
        }
    }

    /// One input of a transcript.
    enum Step {
        case pointer(PointerEvent, Vec2)
        case foreign(PointerEvent, Vec2)
        case systemCancel
        case key(Key)
        /// An accessibility action on the element with this label.
        case access(ControlAction, String)
    }

    /// The screen geometry of a gesture: the projected crown centre, the world centre, the independent sense, the
    /// camera at touch-down, the finger's first and last points and whether it is a ring twist (false: screen +x).
    struct GestureGeometry {
        let centre: Vec2
        let world: Vec3
        let sense: Double
        let camera: OrbitCamera
        let start: Vec2
        var end: Vec2
        let ring: Bool
        /// The brute force's world hit point at the start.
        let hit: Vec3?
    }

    /// A transcript's inputs, its marked step indices and the part its first touch must pick.
    struct Plan {
        var steps: [Step] = []
        var marks: [String: Int] = [:]
        var start: Vec2? = nil
        var startTarget: Target? = nil
        var startCamera: OrbitCamera? = nil
        var gesture: GestureGeometry? = nil
        var foreign: Foreign? = nil
    }

    /// Synthetic event timestamps.
    struct Clock {
        var now: Double = 1
        mutating func next(_ gap: Double) -> Double {
            now += gap
            return now
        }
    }

    /// A pointer event at the next synthetic time.
    static func event(_ id: Int, _ phase: PointerPhase, _ at: Vec2, _ clock: inout Clock,
                      gap: Double = 0.02) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: at, timestamp: clock.next(gap))
    }

    /// The finger points of a twist from `start` about `centre`: `arcs` travelled one after the other, each turning
    /// the finger by sense · arc ÷ ρ radians in moves of at most `twistAngleStep` (at least `substeps` per arc).
    static func twistPath(start: Vec2, centre: Vec2, sense: Double, arcs: [Double], substeps: Int) -> [Vec2] {
        let offset: Vec2 = start - centre
        let rho: Double = offset.length
        var points: [Vec2] = []
        var angle: Double = 0
        for arc in arcs where arc != 0 {
            let total: Double = sense * arc / rho
            let count: Int = max(substeps, Int((abs(total) / twistAngleStep).rounded(.up)))
            let begin: Double = angle
            for i in 1...count {
                angle = begin + total * Double(i) / Double(count)
                points.append(centre + rotate(offset, angle))
            }
        }
        return points
    }

    /// The finger points of a screen +x drag: the arcs as x offsets in `substeps` moves each.
    static func linePath(start: Vec2, arcs: [Double], substeps: Int) -> [Vec2] {
        var points: [Vec2] = []
        var x: Double = 0
        for arc in arcs where arc != 0 {
            let begin: Double = x
            for i in 1...substeps {
                x = begin + arc * Double(i) / Double(substeps)
                points.append(start + Vec2(x, 0))
            }
        }
        return points
    }

    /// A ring-twist start on island `island`'s crown: the first point on a screen circle (radius 44 … 24 points, 48
    /// angles) about the projected crown centre whose whole circle fits the viewport, that the brute force names as
    /// the crown's phase control, and at which the controller's pick and `HarmonicArchipelagoPicking.twist` give a
    /// ring twist with the independent centre and sense; nil when none qualifies.
    static func ringStart(_ rig: Rig, island: Int, camera: OrbitCamera, viewport: Vec2) -> GestureGeometry? {
        let world: Vec3 = crownCentre(rig.level, island)
        guard let c = SceneTestGeometry.screen(world, camera, viewport) else { return nil }
        let s: Double = sense(centre: world, camera: camera)
        guard s != 0 else { return nil }
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let pickables: [Pickable] = API.pickables(rig.snapshot)
        let wanted: Target = API.controlTarget(island, phase: true)
        for rho in twistRadii {
            let box: Bool = c.x - rho >= 2 && c.x + rho <= viewport.x - 2 && c.y - rho >= 2
                && c.y + rho <= viewport.y - 2
            guard box else { continue }
            for j in 0..<twistAngles {
                let angle: Double = 2 * Double.pi * Double(j) / Double(twistAngles)
                let start: Vec2 = c + Vec2(rho * cos(angle), rho * sin(angle))
                guard SceneTestGeometry.inside(start, viewport, margin: edgeMargin) else { continue }
                let hit: BruteHit = bruteForce(start, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                guard hit.target == wanted, hit.geometric else { continue }
                let picked: (target: Target, point: Vec3?) = API.pick(at: start, viewport: viewport, camera: camera,
                                                                      pickables: pickables, level: rig.level)
                guard picked.target == wanted,
                      let ring = API.twist(island: island, level: rig.level, viewport: viewport, camera: camera)
                else { continue }
                guard (ring.centre - c).length <= 1e-6 * (1 + c.length), ring.sense == s else { continue }
                return GestureGeometry(centre: c, world: world, sense: s, camera: camera, start: start, end: start,
                                       ring: true, hit: hit.point)
            }
        }
        return nil
    }

    /// A screen +x start near a world point: the first point within 21 points of its projection (vertical offsets
    /// first) that the brute force names as `wanted` by a surface hit.
    static func lineStart(_ rig: Rig, island: Int, near world: Vec3, wanted: Target, camera: OrbitCamera,
                          viewport: Vec2) -> GestureGeometry? {
        guard let c = SceneTestGeometry.screen(world, camera, viewport) else { return nil }
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let directions: [Vec2] = [Vec2(0, -1), Vec2(0, 1), Vec2(-1, 0), Vec2(1, 0)]
        let centre: Vec3 = crownCentre(rig.level, island)
        let crownScreen: Vec2 = SceneTestGeometry.screen(centre, camera, viewport) ?? c
        for step in 0..<8 {
            for direction in directions {
                let start: Vec2 = c + direction * (3 * Double(step))
                guard SceneTestGeometry.inside(start, viewport, margin: edgeMargin) else { continue }
                let hit: BruteHit = bruteForce(start, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                guard hit.target == wanted, hit.geometric else { continue }
                return GestureGeometry(centre: crownScreen, world: centre, sense: sense(centre: centre, camera: camera),
                                       camera: camera, start: start, end: start, ring: false, hit: hit.point)
            }
        }
        return nil
    }

    /// A rock start under the 1.2-pitch camera on the rock's upper half (counterexample 3): a point between the
    /// crown's lobes (the inner star vertex directions at 0.33 … 0.40 world units, just below the anchor) that the
    /// brute force names as island `island` with a hit below world(anchor).y + 0.04, and that lies closer to the
    /// projected crown centre than the projected outer crown radius in its direction (a screen split would say crown).
    static func upperRockStart(_ rig: Rig, island: Int, camera: OrbitCamera, viewport: Vec2) -> GestureGeometry? {
        let level: Level = rig.level
        let centre: Vec3 = crownCentre(level, island)
        let base: Vec3 = anchor(level, island)
        guard let c = SceneTestGeometry.screen(centre, camera, viewport) else { return nil }
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let shape: ArchipelagoIsland = level.islands[island]
        let lobes: Int = shape.modes[rig.play.state.settings.modes[island]] + 2
        let turn: Double = 2 * Double.pi * Double(rig.play.state.settings.steps[island]) / Double(shape.steps)
        let wanted: Target = islandTarget(level, island: island, crown: false)
        let radii: [Double] = [0.33, 0.36, 0.40]
        for lobe in 0..<lobes {
            let angle: Double = 2 * Double.pi * Double(2 * lobe + 1) / Double(2 * lobes) + turn
            let direction: Vec3 = Vec3(cos(angle), 0, -sin(angle))
            guard let outer = SceneTestGeometry.screen(centre + direction * crownOuter, camera, viewport) else {
                continue
            }
            for r in radii {
                let world: Vec3 = base + direction * r + Vec3(0, -0.06, 0)
                guard let p = SceneTestGeometry.screen(world, camera, viewport),
                      SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else { continue }
                let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                               level: level)
                guard hit.geometric, hit.id == island, hit.target == wanted, let point = hit.point,
                      point.y < base.y + crownSplit else { continue }
                guard (p - c).length < (outer - c).length else { continue }
                return GestureGeometry(centre: c, world: centre, sense: sense(centre: centre, camera: camera),
                                       camera: camera, start: p, end: p, ring: false, hit: point)
            }
        }
        return nil
    }

    /// The first point of a coarse 14 × 20 scan of the viewport (30 points in from each edge) that the brute force
    /// names empty.
    static func emptyPoint(_ rig: Rig, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 19
        for row in 0..<20 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                guard SceneTestGeometry.inside(p, viewport, margin: 20) else { continue }
                let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                if hit.target == API.emptyTarget { return p }
            }
        }
        return nil
    }

    /// A screen point that the brute force names as `wanted` by a surface hit: the projected centroids of the part
    /// with pick id `id` (every `stride`-th triangle, then every triangle), first within the edge margin.
    static func partPoint(_ rig: Rig, id: Int, wanted: Target, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        guard let part = geometry.part(id) else { return nil }
        let triangles: Int = part.indices.count / 3
        let sparse: Int = max(1, triangles / 160)
        for stride in sparse > 1 ? [sparse, 1] : [1] {
            var t: Int = 0
            while t < triangles {
                let k: Int = 3 * t
                t += stride
                let a: Vec3 = part.positions[Int(part.indices[k])]
                let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                let centroid: Vec3 = (a + b + c) / 3
                guard let p = SceneTestGeometry.screen(centroid, camera, viewport),
                      SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else { continue }
                let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                if hit.geometric && hit.target == wanted { return p }
            }
        }
        return nil
    }

    /// A two-finger pinch from an empty point that narrows the finger span from 200 to 40 points (zooming out).
    static func pinchOut(_ rig: inout Rig, viewport: Vec2, clock: inout Clock) throws {
        guard let start = emptyPoint(rig, camera: rig.camera, viewport: viewport) else {
            Issue.record("no empty point to pinch from")
            return
        }
        _ = clock.next(1.0)
        _ = try rig.pointer(event(1, .began, start, &clock), viewport: viewport)
        _ = try rig.pointer(event(2, .began, start + Vec2(0, 200), &clock), viewport: viewport)
        for i in 1...8 {
            let at: Vec2 = start + Vec2(0, 200 - 160 * Double(i) / 8)
            _ = try rig.pointer(event(2, .moved, at, &clock), viewport: viewport)
        }
        _ = try rig.pointer(event(2, .ended, start + Vec2(0, 40), &clock), viewport: viewport)
        _ = try rig.pointer(event(1, .ended, start, &clock), viewport: viewport)
    }

    /// The screen point and target of a surface drag's start ("stones", "storm", "fixedIsland", "membrane",
    /// "empty").
    static func surfacePoint(_ surface: String, index: Int, rig: Rig, camera: OrbitCamera,
                             viewport: Vec2) -> (Vec2, Target)? {
        let id: Int
        let wanted: Target
        switch surface {
        case "stones":
            id = 200 + index
            wanted = API.stonesTarget(index)
        case "storm":
            id = 300
            wanted = API.stormTarget
        case "fixedIsland":
            id = index
            wanted = API.islandTarget(index)
        case "membrane":
            id = 100 + index
            wanted = API.bridgeTarget(index)
        default:
            guard let p = emptyPoint(rig, camera: camera, viewport: viewport) else { return nil }
            return (p, API.emptyTarget)
        }
        guard let p = partPoint(rig, id: id, wanted: wanted, camera: camera, viewport: viewport) else { return nil }
        return (p, wanted)
    }

    /// The camera drag steps of `delta` from an empty point in `substeps` moved events, ended at the last point.
    static func cameraDragSteps(_ rig: Rig, delta: Vec2, viewport: Vec2, substeps: Int,
                                clock: inout Clock) -> [Step]? {
        guard let start = emptyPoint(rig, camera: rig.camera, viewport: viewport) else { return nil }
        var steps: [Step] = [.pointer(event(1, .began, start, &clock), viewport)]
        for i in 1...max(1, substeps) {
            let f: Double = Double(i) / Double(max(1, substeps))
            steps.append(.pointer(event(1, .moved, start + delta * f, &clock), viewport))
        }
        steps.append(.pointer(event(1, .ended, start + delta, &clock), viewport))
        return steps
    }

    /// The vertical drag (points) that moves the orbit's pitch to `wanted` at π/600 rad per point (dPitch = −dy ·
    /// rate); ±2,000 points (clamping at the limit) when `wanted` lies on or past a limit.
    static func pitchDrag(_ orbit: BoundedOrbit, to wanted: Double) -> Double {
        if wanted >= orbit.limits.pitch.upperBound { return -2000 }
        if wanted <= orbit.limits.pitch.lowerBound { return 2000 }
        return (orbit.pitch - wanted) / CameraGestureMap.defaultRadiansPerPoint
    }

    /// The pitch at which the eye lies exactly at the height of island `island`'s crown centre (the crown seen
    /// edge-on) at the authored yaw and distance, or nil when out of reach.
    static func edgeOnPitch(_ rig: Rig, island: Int) -> Double? {
        let orbit: BoundedOrbit = rig.orbit
        let rise: Double = (crownCentre(rig.level, island).y - orbit.limits.target.y) / orbit.distance
        guard abs(rise) < 1 else { return nil }
        let pitch: Double = asin(rise)
        return orbit.limits.pitch.contains(pitch) ? pitch : nil
    }

    /// The twist or rock inputs of a gesture spec (a camera move first for "below", "edgeOn" and "steepRock").
    static func makeGesture(_ spec: Spec, rig: Rig, fixture: Fixture, plan: inout Plan, clock: inout Clock) throws {
        let viewport: Vec2 = vec(fixture.viewport)
        let substeps: Int = max(1, spec.substeps ?? 8)
        guard let island = spec.island else { throw FixtureError.missing("\(spec.name): island") }
        let arcs: [Double] = [spec.arc ?? 0, spec.returnArc ?? 0]
        let rock: Bool = spec.kind == "rock" || spec.kind == "steepRock"
        var probe: Rig = rig
        if spec.kind == "below" || spec.kind == "edgeOn" || spec.kind == "steepRock" {
            let wanted: Double
            if spec.kind == "edgeOn" {
                guard let pitch = edgeOnPitch(rig, island: island) else {
                    throw FixtureError.missing("\(spec.name): no edge-on pitch within the limits")
                }
                wanted = pitch
            } else {
                wanted = spec.pitch ?? 0
            }
            let delta: Vec2 = Vec2(0, pitchDrag(rig.orbit, to: wanted))
            guard let drag = cameraDragSteps(rig, delta: delta, viewport: viewport, substeps: 1, clock: &clock) else {
                throw FixtureError.missing("\(spec.name): no empty point for the camera drag")
            }
            for step in drag {
                plan.steps.append(step)
                _ = try probe.perform(step)
            }
            plan.marks["camera"] = plan.steps.count - 1
            _ = clock.next(1.0)
        }
        let camera: OrbitCamera = probe.camera
        plan.startCamera = camera
        var geometry: GestureGeometry? = nil
        let wanted: Target = islandTarget(rig.level, island: island, crown: !rock)
        if spec.kind == "steepRock" {
            geometry = upperRockStart(probe, island: island, camera: camera, viewport: viewport)
        } else if rock {
            geometry = lineStart(probe, island: island, near: anchor(rig.level, island) - Vec3(0, rockDepth, 0),
                                 wanted: wanted, camera: camera, viewport: viewport)
        } else {
            if spec.kind != "edgeOn" {
                geometry = ringStart(probe, island: island, camera: camera, viewport: viewport)
            }
            if geometry == nil {
                geometry = lineStart(probe, island: island, near: crownCentre(rig.level, island), wanted: wanted,
                                     camera: camera, viewport: viewport)
            }
        }
        guard var gesture = geometry else {
            throw FixtureError.missing("\(spec.name): no visible, unoccluded point of island \(island) (\(spec.kind))")
        }
        let path: [Vec2] = gesture.ring
            ? twistPath(start: gesture.start, centre: gesture.centre, sense: gesture.sense, arcs: arcs,
                        substeps: substeps)
            : linePath(start: gesture.start, arcs: arcs, substeps: substeps)
        gesture.end = path.last ?? gesture.start
        plan.gesture = gesture
        plan.start = gesture.start
        plan.startTarget = wanted
        print("PROBE interaction-mode \(spec.name) \(gesture.ring ? "ring" : "screenX") \(text(gesture.start))")
        let late: Vec2 = spec.kind == "viewportChange" ? vec(spec.viewport2 ?? fixture.viewport) : viewport
        plan.steps.append(.pointer(event(1, .began, gesture.start, &clock), viewport))
        for i in 0..<path.count {
            let size: Vec2 = 2 * (i + 1) > path.count ? late : viewport
            plan.steps.append(.pointer(event(1, .moved, path[i], &clock), size))
        }
        let last: Vec2 = path.last ?? gesture.start
        if spec.kind == "secondFinger" {
            let offset: Vec2 = vec(spec.secondOffset ?? [0, 120])
            let scale: Double = spec.pinchScale ?? 0.5
            plan.marks["second"] = plan.steps.count
            plan.steps.append(.pointer(event(2, .began, last + offset, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(2, .moved, last + offset * (1 + (scale - 1) * f), &clock),
                                           viewport))
            }
            plan.steps.append(.pointer(event(2, .ended, last + offset * scale, &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, last, &clock), viewport))
            return
        }
        plan.marks["finish"] = plan.steps.count
        switch spec.finish ?? "ended" {
        case "cancelled":
            plan.steps.append(.pointer(event(1, .cancelled, last, &clock), late))
        case "systemCancel":
            plan.steps.append(.systemCancel)
            plan.steps.append(.pointer(event(1, .ended, last, &clock), late))
        default:
            plan.steps.append(.pointer(event(1, .ended, last, &clock), late))
        }
    }

    /// The keys that Tab from no selection to island `island` (the presses are counted on a probe rig).
    static func tabSteps(_ rig: Rig, island: Int) throws -> [Step] {
        var probe: Rig = rig
        var steps: [Step] = []
        while probe.selection != "island \(island)" && steps.count <= rig.level.islands.count {
            steps.append(.key(API.nextIsland))
            _ = try probe.key(API.nextIsland)
        }
        return steps
    }

    /// The inputs of a fixture transcript on `rig`.
    static func makePlan(_ spec: Spec, rig: Rig, fixture: Fixture) throws -> Plan {
        let viewport: Vec2 = vec(fixture.viewport)
        let substeps: Int = max(1, spec.substeps ?? 4)
        var clock: Clock = Clock()
        var plan: Plan = Plan()
        let camera: OrbitCamera = rig.camera
        switch spec.kind {
        case "twist", "rock", "viewportChange", "secondFinger", "below", "edgeOn", "steepRock":
            try makeGesture(spec, rig: rig, fixture: fixture, plan: &plan, clock: &clock)
        case "surfaceDrag", "cameraDrag":
            guard let found = surfacePoint(spec.surface ?? "empty", index: spec.surfaceIndex ?? 0, rig: rig,
                                           camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no screen point on the \(spec.surface ?? "empty") part")
            }
            plan.start = found.0
            plan.startTarget = found.1
            plan.startCamera = camera
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, found.0, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, found.0 + delta * f, &clock), viewport))
            }
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, found.0 + delta, &clock), viewport))
        case "pinch":
            guard let start = emptyPoint(rig, camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = start
            plan.startTarget = API.emptyTarget
            plan.startCamera = camera
            let span: Double = spec.startSpan ?? 100
            let scale: Double = spec.pinchScale ?? 1
            plan.steps.append(.pointer(event(1, .began, start, &clock), viewport))
            plan.steps.append(.pointer(event(2, .began, start + Vec2(0, span), &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                let at: Vec2 = start + Vec2(0, span * (1 + (scale - 1) * f))
                plan.steps.append(.pointer(event(2, .moved, at, &clock), viewport))
            }
            plan.steps.append(.pointer(event(2, .ended, start + Vec2(0, span * scale), &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, start, &clock), viewport))
        case "doubleTapReset":
            guard let start = emptyPoint(rig, camera: camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point")
            }
            plan.start = start
            plan.startTarget = API.emptyTarget
            plan.startCamera = camera
            let delta: Vec2 = vec(spec.deltaPoints ?? [0, 0])
            plan.steps.append(.pointer(event(1, .began, start, &clock), viewport))
            for i in 1...substeps {
                let f: Double = Double(i) / Double(substeps)
                plan.steps.append(.pointer(event(1, .moved, start + delta * f, &clock), viewport))
            }
            plan.steps.append(.pointer(event(1, .ended, start + delta, &clock), viewport))
            plan.marks["moved"] = plan.steps.count - 1
            plan.steps.append(.pointer(event(1, .began, start, &clock, gap: 1.0), viewport))
            plan.steps.append(.pointer(event(1, .ended, start, &clock, gap: 0.05), viewport))
            plan.steps.append(.pointer(event(1, .began, start, &clock, gap: 0.08), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.pointer(event(1, .ended, start, &clock, gap: 0.05), viewport))
        case "otherLevel":
            guard let otherID = spec.otherLevel else { throw FixtureError.missing("\(spec.name): otherLevel") }
            let other: Rig = try Rig(level: try entry(otherID).level)
            guard let found = emptyPoint(other, camera: other.camera, viewport: viewport) else {
                throw FixtureError.missing("\(spec.name): no empty point in \(otherID)")
            }
            plan.foreign = Foreign(snapshot: other.snapshot, state: other.play.state)
            plan.steps += try tabSteps(rig, island: spec.island ?? 0)
            plan.steps.append(.key(API.phaseUp))
            plan.marks["foreign"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .began, found, &clock), viewport))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.foreign(event(1, .ended, found, &clock), viewport))
        case "otherControl":
            plan.steps += try tabSteps(rig, island: spec.island ?? 0)
            plan.steps.append(.key(API.modeUp))
            plan.marks["mode"] = plan.steps.count - 1
            plan.steps.append(.key(API.phaseUp))
            plan.marks["finish"] = plan.steps.count
            plan.steps.append(.key(API.apply))
        default:
            throw FixtureError.missing("\(spec.name): unknown kind \(spec.kind)")
        }
        return plan
    }

    /// What a transcript run gave, per step and at its end. Equal inputs must give equal results.
    struct RunResult: Equatable {
        var actionCounts: [Int] = []
        var pendings: [Pending?] = []
        var selections: [String] = []
        var orbits: [BoundedOrbit] = []
        var changed: [Bool] = []
        var previews: [Settings] = []
        var states: [Settings] = []
        var sent: [String] = []
        var feedback: [String] = []
        var refusals: [String] = []
        var fingerprint: String = ""
        var moves: Int = 0
        var problems: [String] = []
    }

    /// A run with its plan, level and the limits and settings of its first snapshot.
    struct Run {
        let level: Level
        let plan: Plan
        let limits: OrbitLimits
        let initialFingerprint: String
        let initialSettings: Settings
        let finalCamera: OrbitCamera
        let authoredCamera: OrbitCamera
        let sent: [Action]
        let result: RunResult
    }

    /// Plays a fixture transcript on a fresh rig.
    static func run(_ spec: Spec, fixture: Fixture) throws -> Run {
        let level: Level = try entry(spec.level).level
        var rig: Rig = try Rig(level: level)
        rig.tick = spec.tick
        let limits: OrbitLimits = SphereFraming.orbitLimits(centre: rig.snapshot.boundsCentre,
                                                            radius: rig.snapshot.boundsRadius)
        let initial: String = rig.play.state.fingerprint
        let settings: Settings = rig.play.state.settings
        let authored: OrbitCamera = Compiler.camera(rig.snapshot)
        let plan: Plan = try makePlan(spec, rig: rig, fixture: fixture)
        rig.foreign = plan.foreign
        var result: RunResult = RunResult()
        for step in plan.steps {
            let output: Output = try rig.perform(step)
            result.actionCounts.append(API.actions(output).count)
            result.pendings.append(rig.pending)
            result.selections.append(rig.selection)
            result.orbits.append(rig.orbit)
            result.changed.append(API.cameraChanged(output))
            result.previews.append(API.preview(rig.interaction, rig.play.state))
            result.states.append(rig.play.state.settings)
        }
        result.sent = describe(rig.sent)
        result.feedback = describe(feedback: rig.feedback)
        for refusal in rig.refusals { result.refusals.append(refusal.rejection.reason.rawValue) }
        result.fingerprint = rig.play.state.fingerprint
        result.moves = rig.play.state.movesSpent
        result.problems = rig.problems
        return Run(level: level, plan: plan, limits: limits, initialFingerprint: initial, initialSettings: settings,
                   finalCamera: rig.camera, authoredCamera: authored, sent: rig.sent, result: result)
    }

    /// The checks every transcript shares: actions, fingerprint (fixture and fresh play), moves, refusals, feedback,
    /// one action per call and only on the finishing step, nothing pending at the end, the orbit inside its limits at
    /// every step, and the camera expectations.
    static func checkCommon(_ spec: Spec, _ run: Run) {
        let label: String = spec.name
        let result: RunResult = run.result
        let expected: [Action] = expectedActions(spec)
        #expect(result.sent == spec.expect.actions, "\(label): the actions sent \(result.sent)")
        let end: (fingerprint: String, moves: Int) = expectedEnd(run.level, expected)
        #expect(result.fingerprint == end.fingerprint, "\(label): the final fingerprint")
        #expect(result.fingerprint == spec.expect.fingerprint, "\(label): the fixture's fingerprint")
        #expect(result.moves == spec.expect.moves && end.moves == spec.expect.moves, "\(label): the moves spent")
        #expect(result.refusals == (spec.expect.refusals ?? []), "\(label): refusals \(result.refusals)")
        if let feedback = spec.expect.feedback {
            #expect(result.feedback == feedback, "\(label): feedback \(result.feedback)")
        }
        #expect(result.problems.isEmpty, "\(label): \(result.problems)")
        let finish: Int = run.plan.marks["finish"] ?? -1
        for i in 0..<result.actionCounts.count where i != finish {
            #expect(result.actionCounts[i] == 0, "\(label): no action at step \(i), only on release")
        }
        #expect((result.pendings.last ?? nil) == nil, "\(label): nothing pending at the end")
        let ownLevel: Bool = spec.kind != "otherLevel"
        for i in 0..<result.orbits.count where ownLevel {
            let orbit: BoundedOrbit = result.orbits[i]
            let within: Bool = run.limits.yaw.contains(orbit.yaw) && run.limits.pitch.contains(orbit.pitch)
                && run.limits.distance.contains(orbit.distance)
            #expect(within, "\(label): step \(i) orbit within the limits")
            #expect(orbit.limits == run.limits, "\(label): step \(i) the orbit limits are the snapshot's")
        }
        guard let last = result.orbits.last else { return }
        if let moved = spec.expect.cameraMoved {
            #expect(last.isMoved == moved, "\(label): camera moved \(moved)")
            if moved { #expect(result.changed.contains(true), "\(label): cameraChanged reported") }
        }
        if let orbitEnd = spec.expect.orbitEnd {
            let limits: OrbitLimits = run.limits
            switch orbitEnd {
            case "yawMax": #expect(last.yaw == limits.yaw.upperBound, "\(label): yaw clamps at its maximum")
            case "yawMin": #expect(last.yaw == limits.yaw.lowerBound, "\(label): yaw clamps at its minimum")
            case "pitchMax": #expect(last.pitch == limits.pitch.upperBound, "\(label): pitch clamps at its maximum")
            case "pitchMin": #expect(last.pitch == limits.pitch.lowerBound, "\(label): pitch clamps at its minimum")
            case "distanceMax":
                #expect(last.distance == limits.distance.upperBound, "\(label): distance clamps at its maximum")
            case "distanceMin":
                #expect(last.distance == limits.distance.lowerBound, "\(label): distance clamps at its minimum")
            default:
                let authored: Bool = last.yaw == limits.authoredYaw && last.pitch == limits.authoredPitch
                    && last.distance == limits.authoredDistance
                #expect(authored && !last.isMoved, "\(label): the authored view exactly")
            }
        }
    }

    /// The controller's own pick at the transcript's first touch names the expected part.
    static func checkStartPick(_ spec: Spec, _ run: Run, fixture: Fixture) throws {
        guard let start = run.plan.start, let wanted = run.plan.startTarget, let camera = run.plan.startCamera else {
            return
        }
        let rig: Rig = try Rig(level: run.level)
        let viewport: Vec2 = vec(fixture.viewport)
        let picked: (target: Target, point: Vec3?) = API.pick(at: start, viewport: viewport, camera: camera,
                                                              pickables: API.pickables(rig.snapshot),
                                                              level: rig.level)
        #expect(picked.target == wanted, "\(spec.name): the touch at \(text(start)) picks \(wanted)")
    }

    /// The key vertex of the twisted crown turns about the projected crown centre the way the finger did: the screen
    /// turn from the key vertex before to after has the finger's sign. Only for a ring twist of |k| = 1 on S ≥ 3 (an
    /// unambiguous turn of less than half a revolution).
    static func checkKeyVertexFollowsFinger(_ spec: Spec, _ run: Run, fixture: Fixture) {
        guard let gesture = run.plan.gesture, gesture.ring, let island = spec.island, let k = spec.expect.pending,
              let after = run.result.states.last else { return }
        let count: Int = run.level.islands[island].steps
        guard count >= 3, k != 0, 2 * abs(k) < count else { return }
        let viewport: Vec2 = vec(fixture.viewport)
        let before: Vec3 = keyVertex(run.level, island: island, step: run.initialSettings.steps[island])
        let moved: Vec3 = keyVertex(run.level, island: island, step: after.steps[island])
        guard let r0 = SceneTestGeometry.screen(before, gesture.camera, viewport),
              let r1 = SceneTestGeometry.screen(moved, gesture.camera, viewport) else {
            Issue.record("\(spec.name): the key vertex is behind the camera")
            return
        }
        let finger: Double = turnSign(gesture.start - gesture.centre, gesture.end - gesture.centre)
        let vertexTurn: Double = turnSign(r0 - gesture.centre, r1 - gesture.centre)
        #expect(after.steps[island] != run.initialSettings.steps[island], "\(spec.name): the crown turned")
        #expect(finger != 0 && vertexTurn == finger,
                "\(spec.name): the key vertex turns \(vertexTurn) with the finger \(finger)")
    }

    /// The preview just before release shows the pending place of the touched island's control only.
    static func checkPreview(_ spec: Spec, _ run: Run, phase: Bool, at index: Int) {
        guard index >= 0, index < run.result.previews.count, let island = spec.island else { return }
        var preview: Settings = run.result.states[index]
        if let k = spec.expect.pending, k != 0 {
            preview = shifted(preview, island: island, phase: phase, steps: k, level: run.level)
        }
        #expect(run.result.previews[index] == preview,
                "\(spec.name): the preview shows the pending place of island \(island) only")
    }

    // MARK: Fixture shape and settings

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.stepTravel == API.standardSettings().stepTravel, "the standard step travel")
        #expect(fixture.viewport == [844, 390], "landscape: every island of the four levels is on screen")
        var names: Set<String> = []
        var parity: Int = 0
        var parityLevels: [String: Int] = [:]
        for spec in fixture.transcripts {
            #expect(!names.contains(spec.name), "\(spec.name): unique")
            names.insert(spec.name)
            if spec.parity == true {
                parity += 1
                parityLevels[spec.level, default: 0] += 1
            }
            #expect(Self.allKinds.contains(spec.kind), "\(spec.name): kind \(spec.kind)")
            #expect(Self.transcriptLevels.contains(spec.level), "\(spec.name): level \(spec.level)")
            #expect(spec.tick == 1, "\(spec.name): ticks start at 1")
            #expect(spec.expect.fingerprint.count == 64 && spec.expect.replayDigest.count == 64, "\(spec.name): hex")
            for text in spec.expect.actions { #expect(Self.parseAction(text) != nil, "\(spec.name): \(text)") }
        }
        #expect(fixture.transcripts.count == 40)
        #expect(parity == 16, "4 levels × twist one place, twist more places, rock drag and cancelled twist")
        for id in Self.transcriptLevels { #expect(parityLevels[id] == 4, "\(id): 4 parity intents") }
    }

    @Test func inputSettingsRefuseOutOfRange() throws {
        let standard: (stepTravel: Double, touchRadius: Double, highlightGain: Double) = API.standardSettings()
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5)
        #expect(API.settingsRefusal(8, 44, 0.0) == nil)
        #expect(API.settingsRefusal(64, 22, 1.0) == nil)
        let names: [String] = ["stepTravel", "stepTravel", "touchRadius", "touchRadius", "highlightGain",
                               "highlightGain", "stepTravel", "stepTravel", "touchRadius"]
        let rows: [[Double]] = [[7.9, 22, 0.5], [64.5, 22, 0.5], [24, 21.9, 0.5], [24, 44.5, 0.5],
                                [24, 22, -0.1], [24, 22, 1.1], [Double.infinity, 22, 0.5], [7, 21, 0.5],
                                [7, Double.infinity, 0.5]]
        let bad: [Double] = [7.9, 64.5, 21.9, 44.5, -0.1, 1.1, Double.infinity, 7, Double.infinity]
        for index in 0..<rows.count {
            let values: [Double] = rows[index]
            guard let refusal = API.settingsRefusal(values[0], values[1], values[2]) else {
                Issue.record("\(names[index]) \(bad[index]) was accepted")
                continue
            }
            // Rows 8 and 9: field order ([7, 21, 0.5] names stepTravel), non-finite first ([7, ∞, 0.5] names
            // touchRadius).
            #expect(refusal.name == names[index] && refusal.value == bad[index],
                    "\(names[index]) \(bad[index]): \(refusal.name) \(refusal.value)")
            #expect(refusal.code == "r3-g04.input")
        }
        #expect(API.crownSplit == Self.crownSplit, "the crown split is 0.04 world units above the anchor")
    }

    // MARK: T-R03G0406-008, 010 — twist a crown, drag a rock (US1, US2, edge cases)

    @Test func touchTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var count: Int = 0
        for spec in fixture.transcripts where Self.touchKinds.contains(spec.kind) {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            let result: RunResult = run.result
            let finish: Int = run.plan.marks["finish"] ?? 0
            let island: Int = spec.island ?? 0
            let phase: Bool = !(spec.kind == "rock" || spec.kind == "steepRock")
            switch spec.kind {
            case "twist", "rock", "viewportChange", "below", "edgeOn", "steepRock":
                let before: Pending? = result.pendings[finish - 1]
                let k: Int = spec.expect.pending ?? 0
                let wanted: Pending? = k == 0 ? nil : Pending(island: island, phase: phase, steps: k)
                #expect(before == wanted, "\(spec.name): pending \(String(describing: before)) before release")
                Self.checkPreview(spec, run, phase: phase, at: finish - 1)
                if k != 0 {
                    #expect(result.selections[finish - 1] == "island \(island)", "\(spec.name): island selected")
                }
                if !spec.expect.actions.isEmpty {
                    #expect(result.selections.last == "island \(island)", "\(spec.name): still selected")
                    if phase { Self.checkKeyVertexFollowsFinger(spec, run, fixture: fixture) }
                }
            case "secondFinger":
                let second: Int = run.plan.marks["second"] ?? 1
                let wanted: Pending = Pending(island: island, phase: true, steps: spec.expect.pending ?? 0)
                #expect(result.pendings[second - 1] == wanted, "\(spec.name): pending before the second finger")
                #expect(result.pendings[second] == nil, "\(spec.name): the second finger discards the twist")
            case "otherLevel":
                let foreign: Int = run.plan.marks["foreign"] ?? 2
                let wanted: Pending = Pending(island: island, phase: true, steps: 1)
                #expect(result.pendings[foreign - 1] == wanted, "\(spec.name): a count was pending first")
                #expect(result.selections[foreign] == "none", "\(spec.name): the selection clears")
                #expect(result.pendings[foreign] == nil, "\(spec.name): the pending count clears")
            case "otherControl":
                let mode: Int = run.plan.marks["mode"] ?? 1
                #expect(result.pendings[mode] == Pending(island: island, phase: false, steps: 1),
                        "\(spec.name): a mode count is pending")
                #expect(result.pendings[mode + 1] == Pending(island: island, phase: true, steps: 1),
                        "\(spec.name): a phase key discards the mode count and starts the phase count")
                #expect(result.actionCounts[mode + 1] == 0, "\(spec.name): the discard costs no move")
            default:
                break
            }
            try Self.checkCameraEdgeCases(spec, run, viewport: viewport)
            print("PROBE interaction-transcript \(spec.name) \(result.fingerprint)")
            count += 1
        }
        #expect(count == 28)
    }

    /// The camera-first transcripts: from below the sense flips, edge-on there is no ring twist, at pitch 1.2 the
    /// rock's upper half is the rock.
    static func checkCameraEdgeCases(_ spec: Spec, _ run: Run, viewport: Vec2) throws {
        guard let island = spec.island else { return }
        let cameraStep: Int = run.plan.marks["camera"] ?? 0
        switch spec.kind {
        case "below":
            guard let gesture = run.plan.gesture else { return }
            #expect(run.result.orbits[cameraStep].pitch < 0, "\(spec.name): the camera is below the horizon")
            #expect(gesture.camera.eye.y < crownCentre(run.level, island).y, "\(spec.name): the eye is below")
            if gesture.ring {
                #expect(gesture.sense == -1, "\(spec.name): the crown is seen from below (sense −1)")
                let rig: Rig = try Rig(level: run.level)
                #expect(sense(centre: gesture.world, camera: rig.camera) == 1, "\(spec.name): authored from above")
            } else {
                // At pitch −0.2 the rock hides the crown, so the drag runs on screen +x; the sense flip is then
                // checked on the ring itself: seen from below it is −1, from the authored view +1.
                let centre: Vec3 = crownCentre(run.level, island)
                let rig: Rig = try Rig(level: run.level)
                #expect(sense(centre: centre, camera: gesture.camera) == -1, "\(spec.name): sense −1 from below")
                #expect(sense(centre: centre, camera: rig.camera) == 1, "\(spec.name): authored from above")
                print("PROBE below-sense \(spec.name) ring-hidden sense-below=-1 authored=+1")
            }
        case "edgeOn":
            guard let camera = run.plan.startCamera, let gesture = run.plan.gesture else { return }
            let toEye: Vec3 = camera.eye - gesture.world
            let cosine: Double = abs(toEye.y) / toEye.length
            #expect(cosine <= RingTwist.edgeOnCosine, "\(spec.name): the crown is seen edge-on (|cos| \(cosine))")
            let rig: Rig = try Rig(level: run.level)
            let endOn: RingTwist? = API.twist(island: island, level: rig.level, viewport: viewport, camera: camera)
            #expect(endOn == nil, "\(spec.name): no ring twist edge-on; screen +x travel instead")
            // The authored view is not edge-on (a ring exists with no extent floor; at the 390-point-high landscape
            // view a small crown may still fall under the 22-point floor and use screen +x, as specified).
            let authored: RingTwist? = HarmonicArchipelagoPicking.twist(island: island, level: rig.level,
                                                                        viewport: viewport, camera: rig.camera,
                                                                        minimumExtent: 0)
            #expect(authored != nil, "\(spec.name): the authored view is not edge-on")
        case "steepRock":
            guard let gesture = run.plan.gesture, let point = gesture.hit else { return }
            #expect(run.result.orbits[cameraStep].pitch == run.limits.pitch.upperBound, "\(spec.name): pitch 1.2")
            #expect(point.y < anchor(run.level, island).y + crownSplit, "\(spec.name): the hit is on the rock")
            print("PROBE steep-rock \(spec.name) \(text(gesture.start)) y=" + String(format: "%.4f", point.y))
        default:
            break
        }
    }

    /// Islands with one control (hand-built from ha-001; no curriculum level has one): the half whose control is
    /// fixed follows `oneControlRule`; the other half twists; Tab reaches both islands.
    @Test func oneControlIslands() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let level: Level = try Self.oneControlLevel()
        // Island 0: phase only. A rock drag of +24 points.
        var rig: Rig = try Rig(level: level)
        let rockWanted: Target = Self.islandTarget(level, island: 0, crown: false)
        guard let start = Self.lineStart(rig, island: 0, near: Self.anchor(level, 0) - Vec3(0, Self.rockDepth, 0),
                                         wanted: rockWanted, camera: rig.camera, viewport: viewport) else {
            Issue.record("ha-one-control: no visible rock point of island 1")
            return
        }
        let picked: (target: Target, point: Vec3?) = API.pick(at: start.start, viewport: viewport,
                                                              camera: rig.camera,
                                                              pickables: API.pickables(rig.snapshot), level: level)
        #expect(picked.target == rockWanted, "the rock of a mode-fixed island picks \(rockWanted)")
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, start.start, &clock), viewport: viewport)
        var pendingSeen: Bool = false
        for point in Self.linePath(start: start.start, arcs: [24], substeps: 8) {
            _ = try rig.pointer(Self.event(1, .moved, point, &clock), viewport: viewport)
            if rig.pending != nil { pendingSeen = true }
        }
        _ = try rig.pointer(Self.event(1, .ended, start.start + Vec2(24, 0), &clock), viewport: viewport)
        switch Self.oneControlRule {
        case .blocked:
            #expect(!pendingSeen && rig.sent.isEmpty, "a blocked rock drag previews and sends nothing")
            #expect(Self.cues(rig.feedback) == ["cue lockIsland 0"], "the lock cue once: \(Self.cues(rig.feedback))")
            #expect(rig.orbit.isMoved, "the drag orbits the camera")
        case .eitherHalf:
            #expect(Self.describe(rig.sent) == ["tunePhase 0 1 1"], "the rock takes the island's one control")
        }
        // Island 1: mode only. Tab skips nothing (both are adjustable); a phase key on island 1 leaves nothing
        // pending, a mode key pends +1.
        var keys: Rig = try Rig(level: level)
        try keys.tabTo(1)
        #expect(keys.selection == "island 1", "Tab reaches the mode-only island")
        _ = try keys.key(API.phaseUp)
        #expect(keys.pending == nil, "a phase key on a phase-fixed island leaves nothing pending")
        _ = try keys.key(API.modeUp)
        #expect(keys.pending == Pending(island: 1, phase: false, steps: 1), "a mode key pends +1")
        _ = try keys.key(API.apply)
        #expect(Self.describe(keys.sent) == ["tuneMode 1 1 1"] && keys.refusals.isEmpty, "one accepted tune")
        // The accessibility elements: one adjustable element per adjustable control only.
        let controls: [ObjectControl] = API.controls(level: level, state: keys.play.state, pending: nil)
        var labels: [String] = []
        for control in controls { labels.append(control.label) }
        #expect(labels.contains("Island 1 phase") && !labels.contains("Island 1 mode"), "island 1: phase only")
        #expect(labels.contains("Island 2 mode") && !labels.contains("Island 2 phase"), "island 2: mode only")
    }

    // MARK: T-R03G0406-012 — pick in depth (US3)

    @Test func pickingAgreesWithBruteForce() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in Self.pickingLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            let pickables: [Pickable] = API.pickables(rig.snapshot)
            #expect(pickables.count == rig.snapshot.parts.count && pickables.count <= 25, "\(id): one per part")
            var agree: Int = 0
            var mismatches: [String] = []
            var acted: [String] = []
            let points: [Vec2] = Self.lattice(rig.snapshot, camera: camera, viewport: viewport)
            for index in 0..<points.count {
                let point: Vec2 = points[index]
                let expected: Target = Self.bruteForce(point, viewport: viewport, camera: camera, geometry: geometry,
                                                       level: rig.level).target
                let actual: Target = API.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                              level: rig.level).target
                if actual == expected {
                    agree += 1
                } else {
                    mismatches.append("\(index) \(Self.text(point)): brute force \(expected), picked \(actual)")
                }
                if API.isControl(expected) { continue }
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try probe.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(36, 0), &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .moved, point + Vec2(72, 0), &clock), viewport: viewport)
                _ = try probe.pointer(Self.event(1, .ended, point + Vec2(72, 0), &clock), viewport: viewport)
                if !probe.sent.isEmpty { acted.append("\(index) \(expected): \(Self.describe(probe.sent))") }
            }
            print("PROBE picking \(id) \(agree)/\(points.count)")
            #expect(points.count == 64)
            #expect(agree == points.count, "\(id): \(mismatches.prefix(5))")
            #expect(acted.isEmpty, "\(id): drags off adjustable controls acted \(acted.prefix(5))")
        }
    }

    @Test func surfaceDragsNeverAct() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where spec.kind == "surfaceDrag" {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            #expect(run.result.sent.isEmpty, "\(spec.name): a drag from \(spec.surface ?? "?") sends nothing")
            #expect(run.result.fingerprint == run.initialFingerprint, "\(spec.name): the play state is unchanged")
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 5)
    }

    /// Counterexample 1: a membrane arches in front of a crown; the depth pick chooses the membrane. Searched on
    /// ha-041, then ha-081, then ha-021 (every third membrane triangle's centroid whose ray hits the membrane first and
    /// an island's crown behind it).
    @Test func membraneInFrontOfCrownPicksTheMembrane() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var found: (level: String, point: Vec2, bridge: Int, island: Int)? = nil
        for id in ["ha-041", "ha-081", "ha-021"] where found == nil {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
            guard let inverse = vp.inverse else { continue }
            for bridge in 0..<rig.level.bridges.count where found == nil {
                guard let part = geometry.part(100 + bridge) else { continue }
                var k: Int = 0
                while k + 2 < part.indices.count && found == nil {
                    let a: Vec3 = part.positions[Int(part.indices[k])]
                    let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                    let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                    k += 9
                    guard let p = SceneTestGeometry.screen((a + b + c) / 3, camera, viewport),
                          SceneTestGeometry.inside(p, viewport, margin: Self.edgeMargin),
                          let ray = ScreenProjection.ray(through: p, viewport: viewport, inverseViewProjection: inverse)
                    else { continue }
                    let hit: BruteHit = Self.bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                                        level: rig.level)
                    guard hit.geometric, hit.target == API.bridgeTarget(bridge) else { continue }
                    let d: Vec3 = ray.direction.normalized
                    for island in 0..<rig.level.islands.count where found == nil {
                        guard let islandPart = geometry.part(island),
                              let t = Self.partEntry(ray.origin, d, islandPart) else { continue }
                        let behind: Vec3 = ray.origin + d * t
                        if behind.y >= Self.anchor(rig.level, island).y + Self.crownSplit {
                            found = (id, p, bridge, island)
                        }
                    }
                }
            }
        }
        guard let witness = found else {
            Issue.record("no point where a membrane lies in front of a crown on ha-041, ha-081 or ha-021")
            return
        }
        var rig: Rig = try Rig(level: try Self.entry(witness.level).level)
        let picked: (target: Target, point: Vec3?) = API.pick(at: witness.point, viewport: viewport,
                                                              camera: rig.camera,
                                                              pickables: API.pickables(rig.snapshot),
                                                              level: rig.level)
        #expect(picked.target == API.bridgeTarget(witness.bridge),
                "the membrane in front of island \(witness.island)'s crown is picked")
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, witness.point, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, witness.point, &clock, gap: 0.05), viewport: viewport)
        #expect(rig.selection == "bridge \(witness.bridge)", "the tap selects the bridge, not the island")
        #expect(rig.sent.isEmpty, "a bridge tap sends nothing")
        print("PROBE membrane-in-front \(witness.level) \(Self.text(witness.point)) bridge \(witness.bridge) "
              + "island \(witness.island)")
    }

    @Test func touchFifteenPointsOffIslandSelectsIt() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("ha-001").level)
        let camera: OrbitCamera = rig.camera
        let geometry: Geometry = Geometry(snapshot: rig.snapshot)
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        let island: Int = 0
        guard let part = geometry.part(island),
              let c = SceneTestGeometry.screen(Self.crownCentre(rig.level, island), camera, viewport) else {
            Issue.record("ha-001: island 1 not visible")
            return
        }
        let wanted: Target = Self.target(of: island, point: nil, level: rig.level)
        var found: Vec2? = nil
        for j in 0..<64 where found == nil {
            let angle: Double = 2 * Double.pi * Double(j) / 64
            let direction: Vec2 = Vec2(cos(angle), sin(angle))
            var rho: Double = 1
            while rho < 200 && found == nil {
                let q: Vec2 = c + direction * rho
                rho += 0.5
                guard let distance = Self.screenDistance(q, part: part, viewProjection: vp, viewport: viewport),
                      distance >= 15 else { continue }
                guard distance <= 15.5, SceneTestGeometry.inside(q, viewport, margin: Self.edgeMargin) else { break }
                let hit: BruteHit = Self.bruteForce(q, viewport: viewport, camera: camera, geometry: geometry,
                                                    level: rig.level)
                if hit.target == wanted && !hit.geometric { found = q }
                break
            }
        }
        guard let q = found else {
            Issue.record("ha-001: no point 15 points off island 1's silhouette outside every surface")
            return
        }
        let picked: (target: Target, point: Vec3?) = API.pick(at: q, viewport: viewport, camera: camera,
                                                              pickables: API.pickables(rig.snapshot),
                                                              level: rig.level)
        #expect(picked.target == wanted, "the 22-point fallback picks island 1 at \(Self.text(q))")
        #expect(picked.point != nil, "the fallback gives a point on the island")
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, q, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, q, &clock, gap: 0.05), viewport: viewport)
        #expect(rig.selection == "island \(island)", "a tap 15 points off the island selects it")
        #expect(rig.sent.isEmpty, "a tap sends no action")
        print("PROBE picking-fallback ha-001 \(Self.text(q)) \(picked.target)")
    }

    // MARK: T-R03G0406-013 — read a bridge, look around (US3)

    @Test func bridgeTapsReadTheMembraneStates() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var changedBridges: Int = 0
        for id in ["ha-021", "ha-081"] {
            let entry: Entry = try Self.entry(id)
            var rig: Rig = try Rig(level: entry.level)
            let level: Level = rig.level
            let before: String = rig.play.state.fingerprint
            var clock: Clock = Clock()
            for bridge in 0..<level.bridges.count {
                var seen: Vec2? = Self.surfacePoint("membrane", index: bridge, rig: rig, camera: rig.camera,
                                                    viewport: viewport)?.0
                if seen == nil {
                    // A portrait viewport can leave an outer membrane out of view: the player pinches out.
                    try Self.pinchOut(&rig, viewport: viewport, clock: &clock)
                    seen = Self.surfacePoint("membrane", index: bridge, rig: rig, camera: rig.camera,
                                             viewport: viewport)?.0
                    print("PROBE bridge-reach \(id) \(bridge) pinched-out distance="
                          + String(format: "%.3f", rig.orbit.distance))
                }
                guard let point = seen else {
                    Issue.record("\(id): no visible point of membrane \(bridge), even pinched out")
                    continue
                }
                _ = clock.next(1.0)
                let down: Output = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
                let up: Output = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05), viewport: viewport)
                let settings: Settings = API.preview(rig.interaction, rig.play.state)
                let expected: String = Self.bridgeReading(level, bridge, settings: settings)
                #expect(rig.selection == "bridge \(bridge)", "\(id): the tap selects bridge \(bridge)")
                let heard: [String] = Self.spoken(API.feedback(down) + API.feedback(up))
                #expect(heard == [expected], "\(id) bridge \(bridge): \(heard) is \(expected)")
                #expect(API.bridgeReading(bridge, level: level, settings: settings) == expected)
                print("PROBE bridge-reading \(id) \(bridge) \(expected)")
            }
            #expect(rig.sent.isEmpty && rig.play.state.fingerprint == before, "\(id): bridge taps send nothing")
            // A bridge tap discards a pending count without a move.
            guard let first = level.adjustableIslands.first,
                  let point = Self.surfacePoint("membrane", index: 0, rig: rig, camera: rig.camera,
                                                viewport: viewport)?.0 else { continue }
            try rig.tabTo(first)
            _ = try rig.key(API.phaseUp)
            #expect(rig.pending == Pending(island: first, phase: true, steps: 1), "\(id): pending +1")
            _ = clock.next(1.0)
            _ = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
            _ = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05), viewport: viewport)
            #expect(rig.pending == nil && rig.selection == "bridge 0", "\(id): the bridge tap discards the count")
            #expect(rig.sent.isEmpty && rig.play.state.movesSpent == 0, "\(id): no move spent")
            // After the keyboard sets the target, every bridge value follows the membrane states.
            let start: [String] = Self.bridgeValues(rig)
            try Self.keyboardToTarget(&rig, entry: entry)
            #expect(rig.play.state.settings == entry.target && rig.refusals.isEmpty, "\(id): the target is set")
            let end: [String] = Self.bridgeValues(rig)
            for bridge in 0..<level.bridges.count {
                let expected: String = Self.bridgeValue(level, bridge, settings: rig.play.state.settings)
                #expect(end[bridge] == expected, "\(id) bridge \(bridge): value \(end[bridge]) follows the states")
                if start[bridge] != end[bridge] { changedBridges += 1 }
            }
        }
        #expect(changedBridges >= 1, "at least one bridge changed state and its value followed")
    }

    /// The values of the bridge elements, in bridge order (found by label).
    static func bridgeValues(_ rig: Rig) -> [String] {
        let controls: [ObjectControl] = API.controls(level: rig.level, state: rig.play.state, pending: rig.pending)
        var values: [String] = []
        for bridge in 0..<rig.level.bridges.count {
            let label: String = bridgeLabel(rig.level, bridge)
            var value: String = "<missing>"
            for control in controls where control.label == label { value = control.value }
            values.append(value)
        }
        return values
    }

    /// Sets `entry.target` by keyboard: per adjustable island, Tab to it, digit and Return for the mode, arrows and
    /// Return for the phase (the shorter way round).
    static func keyboardToTarget(_ rig: inout Rig, entry: Entry) throws {
        for island in rig.level.adjustableIslands {
            try rig.tabTo(island)
            let shape: ArchipelagoIsland = rig.level.islands[island]
            if shape.modes.count > 1 && rig.play.state.settings.modes[island] != entry.target.modes[island] {
                _ = try rig.key(API.modePlace(entry.target.modes[island] + 1))
                _ = try rig.key(API.apply)
            }
            let steps: Int = shape.steps
            if steps > 1 {
                var k: Int = wrap(entry.target.steps[island] - rig.play.state.settings.steps[island], steps)
                if 2 * k > steps { k -= steps }
                if k != 0 {
                    for _ in 0..<abs(k) { _ = try rig.key(k > 0 ? API.phaseUp : API.phaseDown) }
                    _ = try rig.key(API.apply)
                }
            }
        }
    }

    /// Clarification 1: on every bridge of the four levels, at the start and the target, the drawn state and the
    /// judgement agree (a reason naming bridge b implies b unsafe), and the input map's reading is the expected one.
    @Test func bridgeReadingsAgreeWithTheJudgement() throws {
        var checked: Int = 0
        for id in Self.transcriptLevels {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            for settings in [level.startSettings, entry.target] {
                let states: ArchipelagoMembraneStates = ArchipelagoMembraneStates(level: level, settings: settings)
                let judged: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: settings)
                for bridge in 0..<level.bridges.count {
                    var named: Bool = false
                    if let reason = judged.reason {
                        switch reason {
                        case .missedStone(let b, _): named = b == bridge
                        case .touchedVolume(let b, _): named = b == bridge
                        case .crossing(let first, let second): named = first == bridge || second == bridge
                        }
                    }
                    if named { #expect(!states.held[bridge], "\(id) bridge \(bridge): named by the judgement") }
                    let expected: String = Self.bridgeReading(level, bridge, settings: settings)
                    #expect(API.bridgeReading(bridge, level: level, settings: settings) == expected,
                            "\(id) bridge \(bridge): \(expected)")
                    checked += 1
                }
                if settings == entry.target { #expect(states.allHeld, "\(id): every membrane holds at the target") }
            }
        }
        #expect(checked == 2 * (1 + 2 + 3 + 5), "every bridge of the four levels, start and target")
    }

    @Test func cameraTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        var count: Int = 0
        for spec in fixture.transcripts where Self.cameraKinds.contains(spec.kind) {
            let run: Run = try Self.run(spec, fixture: fixture)
            Self.checkCommon(spec, run)
            try Self.checkStartPick(spec, run, fixture: fixture)
            #expect(run.result.sent.isEmpty, "\(spec.name): the camera sends no action")
            #expect(run.result.fingerprint == run.initialFingerprint, "\(spec.name): the play state is unchanged")
            if spec.kind == "doubleTapReset" {
                let moved: Int = run.plan.marks["moved"] ?? 0
                #expect(run.result.orbits[moved].isMoved, "\(spec.name): the drag moved the camera first")
                #expect(run.result.changed.last == true, "\(spec.name): the reset reports a camera change")
                let a: OrbitCamera = run.finalCamera
                let b: OrbitCamera = run.authoredCamera
                #expect(a.target == b.target && a.yaw == b.yaw && a.pitch == b.pitch && a.distance == b.distance
                        && a.fovY == b.fovY, "\(spec.name): exactly HarmonicArchipelagoSceneCompiler.camera(_:)")
            }
            print("PROBE interaction-transcript \(spec.name) \(run.result.fingerprint)")
            count += 1
        }
        #expect(count == 7)
    }

    @Test func authoredOrbitCameraEqualsStillCamera() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let still: OrbitCamera = Compiler.camera(rig.snapshot)
            let own: OrbitCamera = rig.camera
            #expect(!rig.orbit.isMoved, "\(id): starts at the authored view")
            #expect(own.target == still.target && own.yaw == still.yaw && own.pitch == still.pitch
                    && own.distance == still.distance && own.fovY == still.fovY,
                    "\(id): the controller's camera is the authored one (near and far may differ)")
        }
    }

    // MARK: T-R03G0406-015 — play without touch (US4)

    /// The non-touch path of a parity intent.
    enum NonTouch {
        case arrows
        case digits
        case accessibility
    }

    /// Drives a keyboard (Tab until the island is selected; →/← or ↑/↓ k times, or digit d) or accessibility (the
    /// control's element, increment or decrement k times) transcript of the intent, then Return / activate, or
    /// Escape / the first bridge element's activation for a cancelled twist.
    static func nonTouch(_ spec: Spec, level: Level, mode: NonTouch, stepTravel: Double) throws -> Rig {
        var rig: Rig = try Rig(level: level)
        rig.tick = spec.tick
        let island: Int = spec.island ?? 0
        let phase: Bool = spec.kind != "rock"
        let label: String = "Island \(island + 1) " + (phase ? "phase" : "mode")
        if mode != .accessibility {
            try rig.tabTo(island)
            #expect(rig.selection == "island \(island)", "\(spec.name): island \(island) is selected")
        }
        let count: Int = places(level, island: island, phase: phase)
        let now: Int = current(rig.play.state.settings, island: island, phase: phase)
        let k: Int = placesOf((spec.arc ?? 0) + (spec.returnArc ?? 0), stepTravel: stepTravel, count: count)
        var wanted: Int = k
        switch mode {
        case .arrows:
            let up: Key = phase ? API.phaseUp : API.modeUp
            let down: Key = phase ? API.phaseDown : API.modeDown
            for _ in 0..<abs(k) { _ = try rig.key(k > 0 ? up : down) }
        case .accessibility:
            for _ in 0..<abs(k) { _ = try rig.access(k > 0 ? .increment : .decrement, label: label) }
        case .digits:
            let target: Int = wrap(now + k, count)
            wanted = target - now
            _ = try rig.key(API.modePlace(target + 1))
        }
        let pending: Pending? = wanted == 0 ? nil : Pending(island: island, phase: phase, steps: wanted)
        #expect(rig.pending == pending, "\(spec.name) \(mode): pending \(wanted)")
        let controls: [ObjectControl] = API.controls(level: level, state: rig.play.state, pending: rig.pending)
        for control in controls where control.label == label && wanted != 0 {
            #expect(control.value.contains(", pending "), "\(spec.name): the value reads the pending count")
        }
        if spec.finish == "ended" {
            if mode == .accessibility {
                _ = try rig.access(.activate, label: label)
            } else {
                _ = try rig.key(API.apply)
            }
        } else if mode == .accessibility {
            _ = try rig.access(.activate, label: bridgeLabel(level, 0))
        } else {
            _ = try rig.key(API.clearPending)
        }
        #expect(rig.pending == nil, "\(spec.name) \(mode): nothing pending afterwards")
        return rig
    }

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        let fixture: Fixture = try Self.fixture.get()
        var keyboard: Int = 0
        var assistive: Int = 0
        for spec in fixture.transcripts where spec.parity == true {
            let touch: Run = try Self.run(spec, fixture: fixture)
            let touchActions: [String] = touch.result.sent
            #expect(touchActions == spec.expect.actions, "\(spec.name): touch actions")
            var modes: [NonTouch] = [.arrows, .accessibility]
            if spec.kind == "rock" { modes.append(.digits) }
            var keyboardEqual: Bool = true
            for mode in modes {
                let rig: Rig = try Self.nonTouch(spec, level: touch.level, mode: mode, stepTravel: fixture.stepTravel)
                let same: Bool = Self.describe(rig.sent) == touchActions
                    && rig.play.state.movesSpent == touch.result.moves
                    && rig.play.state.fingerprint == touch.result.fingerprint
                #expect(Self.describe(rig.sent) == touchActions, "\(spec.name) \(mode): actions equal touch")
                #expect(rig.play.state.movesSpent == touch.result.moves, "\(spec.name) \(mode): moves")
                #expect(rig.play.state.fingerprint == touch.result.fingerprint, "\(spec.name) \(mode): fingerprint")
                #expect(rig.problems.isEmpty && rig.refusals.isEmpty, "\(spec.name) \(mode): one action, accepted")
                if mode == .accessibility {
                    if same { assistive += 1 }
                } else if !same {
                    keyboardEqual = false
                }
            }
            if keyboardEqual { keyboard += 1 }
        }
        print("PROBE parity keyboard \(keyboard)/16 accessibility \(assistive)/16")
        #expect(keyboard == 16 && assistive == 16, "16 intents by keyboard and by accessibility")
    }

    @Test func keyTableAndCommands() throws {
        let table: [SceneKeyBinding<Key>] = API.bindings
        #expect(table.count == 23, "23 bindings")
        var seen: Set<String> = []
        for row in table {
            let key: String = "\(row.input) \(row.modifiers.rawValue)"
            #expect(!seen.contains(key), "unique key \(key)")
            seen.insert(key)
        }
        let none: SceneKeyModifiers = []
        let shift: SceneKeyModifiers = [.shift]
        let command: SceneKeyModifiers = [.command]
        let shiftCommand: SceneKeyModifiers = [.shift, .command]
        let rows: [(String, SceneKeyModifiers, Key)] = [
            ("\t", none, API.nextIsland), ("\t", shift, API.previousIsland),
            ("b", none, API.nextBridge), ("b", shift, API.previousBridge),
            (SceneKeyInput.rightArrow, none, API.phaseUp), (SceneKeyInput.leftArrow, none, API.phaseDown),
            (SceneKeyInput.upArrow, none, API.modeUp), (SceneKeyInput.downArrow, none, API.modeDown),
            ("\r", none, API.apply), (SceneKeyInput.escape, none, API.clearPending),
            ("z", command, API.undo), ("z", shiftCommand, API.redo), ("r", command, API.restart),
            (" ", none, API.check), ("0", none, API.resetView),
        ]
        var kinds: Int = rows.count
        for (input, modifiers, wanted) in rows {
            let found: Key? = SceneKeyBinding.command(in: table, input: input, modifiers: modifiers)
            #expect(found == wanted, "\(input) \(modifiers.rawValue): \(String(describing: found))")
        }
        for digit in 1...8 {
            let found: Key? = SceneKeyBinding.command(in: table, input: String(digit), modifiers: none)
            #expect(found == API.modePlace(digit), "digit \(digit)")
        }
        kinds += 1
        #expect(kinds == 16, "16 kinds of command")
        #expect(SceneKeyBinding.command(in: table, input: "9", modifiers: none) == nil, "no digit 9")
        #expect(SceneKeyBinding.command(in: table, input: "z", modifiers: none) == nil, "no bare z")
        // ⌘Z, ⇧⌘Z, ⌘R and Space on ha-001 after one keyboard set; then 0 resets the view.
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.entry("ha-001").level)
        try rig.tabTo(0)
        _ = try rig.key(API.phaseUp)
        _ = try rig.key(API.phaseUp)
        _ = try rig.key(API.apply)
        #expect(Self.describe(rig.sent) == ["setPhase 0 2 1"], "two arrows and Return: one set, one move")
        let undo: Output = try rig.key(API.undo)
        #expect(Self.describe(API.actions(undo)) == ["undo 2"])
        let redo: Output = try rig.key(API.redo)
        #expect(Self.describe(API.actions(redo)) == ["redo 3"])
        _ = try rig.key(API.phaseUp)
        let restart: Output = try rig.key(API.restart)
        #expect(Self.describe(API.actions(restart)) == ["restart 4"])
        #expect(rig.pending == nil, "restart clears the pending count")
        let check: Output = try rig.key(API.check)
        #expect(Self.describe(API.actions(check)) == ["commit 5"])
        #expect(Self.describe(rig.sent) == ["setPhase 0 2 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every command was accepted")
        guard let start = Self.emptyPoint(rig, camera: rig.camera, viewport: viewport) else {
            Issue.record("ha-001: no empty point")
            return
        }
        var clock: Clock = Clock()
        _ = try rig.pointer(Self.event(1, .began, start, &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .moved, start + Vec2(60, 40), &clock), viewport: viewport)
        _ = try rig.pointer(Self.event(1, .ended, start + Vec2(60, 40), &clock), viewport: viewport)
        #expect(rig.orbit.isMoved, "the drag on empty space moved the camera")
        let before: String = rig.play.state.fingerprint
        let reset: Output = try rig.key(API.resetView)
        #expect(API.actions(reset).isEmpty && API.cameraChanged(reset), "0 resets the view and sends no action")
        #expect(!rig.orbit.isMoved, "the authored view again")
        #expect(rig.play.state.fingerprint == before, "the camera never touches the play")
        // Digits: d above n, and d naming the current place, do nothing.
        var digits: Rig = try Rig(level: try Self.entry("ha-001").level)
        try digits.tabTo(0)
        let n: Int = digits.level.islands[0].modes.count
        _ = try digits.key(API.modePlace(n + 1))
        _ = try digits.key(API.modePlace(8))
        #expect(digits.pending == nil, "a digit above n does nothing")
        _ = try digits.key(API.modePlace(digits.play.state.settings.modes[0] + 1))
        #expect(digits.pending == nil, "the current place leaves nothing pending")
        _ = try digits.key(API.apply)
        #expect(digits.sent.isEmpty, "no action")
        // Tab visits only adjustable islands; ⇧Tab from none picks the last.
        var tab: Rig = try Rig(level: try Self.entry("ha-081").level)
        let order: [Int] = tab.level.adjustableIslands
        _ = try tab.key(API.previousIsland)
        #expect(tab.selection == "island \(order[order.count - 1])", "⇧Tab from none: the last")
        for island in order {
            _ = try tab.key(API.nextIsland)
            #expect(tab.selection == "island \(island)", "Tab reaches island \(island)")
        }
        // B and ⇧B cycle the bridges and read them.
        let bridges: Int = tab.level.bridges.count
        let sequence: [Key] = [API.nextBridge, API.nextBridge, API.previousBridge, API.previousBridge]
        let wanted: [Int] = [0, 1, 0, bridges - 1]
        for index in 0..<sequence.count {
            let out: Output = try tab.key(sequence[index])
            let bridge: Int = wanted[index]
            #expect(tab.selection == "bridge \(bridge)", "bridge \(bridge) selected")
            let text: String = Self.bridgeReading(tab.level, bridge, settings: tab.play.state.settings)
            #expect(Self.spoken(API.feedback(out)) == [text], "B reads bridge \(bridge)")
        }
        #expect(tab.sent.isEmpty, "selection sends nothing")
        // The accessibility custom actions reach undo, redo, restart and check.
        var custom: Rig = try Rig(level: try Self.entry("ha-001").level)
        _ = try custom.access(.increment, label: "Island 1 phase")
        _ = try custom.access(.activate, label: "Island 1 phase")
        for name in Self.commonActions { _ = try custom.access(.named(name), label: "Island 1 phase") }
        #expect(Self.describe(custom.sent) == ["tunePhase 0 1 1", "undo 2", "redo 3", "restart 4", "commit 5"],
                "custom actions: \(Self.describe(custom.sent))")
    }

    @Test func accessibilityControls() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.entry(id).level)
            let level: Level = rig.level
            let settings: Settings = rig.play.state.settings
            let controls: [ObjectControl] = API.controls(level: level, state: rig.play.state, pending: nil)
            var expected: [(label: String, value: String, adjustable: Bool)] = []
            for island in 0..<level.islands.count {
                let shape: ArchipelagoIsland = level.islands[island]
                let a: Int = settings.modes[island]
                let s: Int = settings.steps[island]
                let clause: String = Self.bridgeClause(level, island, settings: settings)
                if shape.modes.count > 1 {
                    expected.append(("Island \(island + 1) mode",
                                     "mode \(shape.modes[a]), place \(a + 1) of \(shape.modes.count)" + clause, true))
                }
                if shape.steps > 1 {
                    expected.append(("Island \(island + 1) phase", "step \(s + 1) of \(shape.steps)" + clause, true))
                }
                if shape.modes.count < 2 && shape.steps < 2 {
                    expected.append(("Island \(island + 1), fixed", "mode \(shape.modes[a]), step \(s + 1)" + clause,
                                     false))
                }
            }
            for bridge in 0..<level.bridges.count {
                expected.append((Self.bridgeLabel(level, bridge), Self.bridgeValue(level, bridge, settings: settings),
                                 false))
            }
            #expect(controls.count == expected.count, "\(id): one element per control, fixed island and bridge")
            // Element ids (lead): mode i → i, phase i → 400 + i, fixed island i → i, bridge b → 100 + b.
            for control in controls {
                var wantedID: Int? = nil
                for island in 0..<level.islands.count {
                    if control.label == "Island \(island + 1) mode" || control.label == "Island \(island + 1), fixed" {
                        wantedID = island
                    }
                    if control.label == "Island \(island + 1) phase" { wantedID = 400 + island }
                }
                for bridge in 0..<level.bridges.count where control.label == Self.bridgeLabel(level, bridge) {
                    wantedID = 100 + bridge
                }
                #expect(wantedID != nil && control.id == wantedID, "\(id) \(control.label): id \(control.id)")
            }
            var ids: Set<Int> = []
            for control in controls { ids.insert(control.id) }
            #expect(ids.count == controls.count, "\(id): unique element ids")
            for item in expected {
                var matches: [ObjectControl] = []
                for control in controls where control.label == item.label { matches.append(control) }
                #expect(matches.count == 1, "\(id): one element \"\(item.label)\"")
                guard let control = matches.first else { continue }
                #expect(control.value == item.value, "\(id) \(item.label): \(control.value)")
                if item.adjustable {
                    #expect(control.kind == .adjustable && control.actions == Self.commonActions, "\(id): kind")
                } else {
                    #expect(control.kind == .staticElement && control.actions.isEmpty, "\(id): static")
                }
            }
            // A pending count reads in its control's value (Prism's sign form).
            guard let island = level.adjustableIslands.first else { continue }
            let shape: ArchipelagoIsland = level.islands[island]
            for steps in [2, -1] {
                let pending: Pending = Pending(island: island, phase: true, steps: steps)
                let list: [ObjectControl] = API.controls(level: level, state: rig.play.state, pending: pending)
                let s: Int = settings.steps[island]
                let then: Int = Self.wrap(s + steps, shape.steps)
                var previewed: Settings = settings
                previewed.steps[island] = then
                let value: String = "step \(s + 1) of \(shape.steps), pending " + Self.signed(steps)
                    + ", step \(then + 1)" + Self.bridgeClause(level, island, settings: previewed)
                for control in list where control.label == "Island \(island + 1) phase" {
                    #expect(control.value == value, "\(id): \(control.value)")
                }
            }
            let modePending: Pending = Pending(island: island, phase: false, steps: 1)
            let modeList: [ObjectControl] = API.controls(level: level, state: rig.play.state, pending: modePending)
            let a: Int = settings.modes[island]
            let next: Int = Self.wrap(a + 1, shape.modes.count)
            var modePreviewed: Settings = settings
            modePreviewed.modes[island] = next
            let modeValue: String = "mode \(shape.modes[a]), place \(a + 1) of \(shape.modes.count), pending +1, "
                + "mode \(shape.modes[next])" + Self.bridgeClause(level, island, settings: modePreviewed)
            for control in modeList where control.label == "Island \(island + 1) mode" {
                #expect(control.value == modeValue, "\(id): \(control.value)")
            }
        }
    }

    // MARK: T-R03G0406-017 — clear answers to impossible moves (US5)

    /// The checks of one refusal: its reason and cue, the table's announcement (none for `text == nil`), no retry,
    /// exactly one action sent for the intent and the fingerprint unchanged. A refusal of cue none may carry no cue
    /// item at all.
    static func checkRefusal(_ label: String, _ rig: Rig, before: String, sentBefore: Int,
                             reason: ArchipelagoRejection, cue: ArchipelagoCue, text: String?) {
        #expect(rig.refusals.count == 1, "\(label): one refusal")
        guard let refusal = rig.refusals.last else { return }
        #expect(refusal.rejection.reason == reason, "\(label): reason \(refusal.rejection.reason)")
        #expect(refusal.rejection.cue == cue, "\(label): cue \(refusal.rejection.cue)")
        let names: [String] = cueNames(refusal.feedback)
        let cueShown: Bool = names == [cue.rawValue] || (cue == .none && names.isEmpty)
        #expect(cueShown, "\(label): the feedback carries \(cue.rawValue): \(names)")
        if let text {
            #expect(spoken(refusal.feedback) == [text], "\(label): announces \(spoken(refusal.feedback))")
        } else {
            #expect(spoken(refusal.feedback).isEmpty, "\(label): announces nothing")
        }
        #expect(rig.sent.count == sentBefore + 1, "\(label): one action for the intent, never retried")
        #expect(rig.play.state.fingerprint == before, "\(label): the fingerprint is unchanged")
    }

    /// A crown twist of island 0 on an ended level: the announcements of the whole gesture.
    static func endedTwist(_ rig: inout Rig, viewport: Vec2) throws -> [String] {
        let camera: OrbitCamera = rig.camera
        var geometry: GestureGeometry? = ringStart(rig, island: 0, camera: camera, viewport: viewport)
        if geometry == nil {
            geometry = lineStart(rig, island: 0, near: crownCentre(rig.level, 0),
                                 wanted: islandTarget(rig.level, island: 0, crown: true), camera: camera,
                                 viewport: viewport)
        }
        guard let gesture = geometry else { throw FixtureError.missing("no visible point of island 1's crown") }
        let path: [Vec2] = gesture.ring
            ? twistPath(start: gesture.start, centre: gesture.centre, sense: gesture.sense, arcs: [54], substeps: 8)
            : linePath(start: gesture.start, arcs: [54], substeps: 8)
        var clock: Clock = Clock()
        var texts: [String] = []
        texts += spoken(API.feedback(try rig.pointer(event(1, .began, gesture.start, &clock), viewport: viewport)))
        for point in path {
            texts += spoken(API.feedback(try rig.pointer(event(1, .moved, point, &clock), viewport: viewport)))
            #expect(rig.pending == nil, "no preview on an ended level")
        }
        let last: Vec2 = path.last ?? gesture.start
        texts += spoken(API.feedback(try rig.pointer(event(1, .ended, last, &clock), viewport: viewport)))
        return texts
    }

    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var reasons: Set<String> = []
        let entry: Entry = try Self.entry("ha-001")
        // 1. Budget exhausted: ha-001 (budget 7), seven keyboard phase tunes, then an eighth.
        do {
            var rig: Rig = try Rig(level: entry.level)
            try rig.tabTo(0)
            for _ in 0..<rig.level.budget {
                _ = try rig.key(API.phaseUp)
                _ = try rig.key(API.apply)
            }
            #expect(rig.play.state.movesSpent == rig.level.budget && rig.refusals.isEmpty, "budget spent")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            _ = try rig.key(API.phaseUp)
            _ = try rig.key(API.apply)
            Self.checkRefusal("budgetExhausted", rig, before: before, sentBefore: sent, reason: .budgetExhausted,
                              cue: .flashBudget, text: SceneAnnouncements.noMovesLeft)
            reasons.insert(ArchipelagoRejection.budgetExhausted.rawValue)
        }
        // 2. Level ended: a twist on a solved or failed level explains once; a late tune is refused.
        do {
            var rig: Rig = try Rig(level: entry.level, setup: Self.witnessActions(entry))
            #expect(rig.play.state.status == .solved, "ha-001's witness solves")
            let texts: [String] = try Self.endedTwist(&rig, viewport: viewport)
            #expect(texts == [SceneAnnouncements.solved], "the twist explains once: \(texts)")
            #expect(rig.sent.isEmpty, "the twist sends nothing")
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(.tunePhase(island: 0, by: 1, tick: rig.tick))
            Self.checkRefusal("levelEnded solved", rig, before: before, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: SceneAnnouncements.solved)
            // Seven phase tunes that end one step on, then a commit: no move left, so the level fails.
            var setup: [Action] = []
            for tick in 1...entry.level.budget {
                setup.append(.tunePhase(island: 0, by: tick % 2 == 1 ? 1 : -1, tick: tick))
            }
            setup.append(.commit(tick: entry.level.budget + 1))
            var ended: Rig = try Rig(level: entry.level, setup: setup)
            #expect(ended.play.state.status == .failed(.noMovesLeft), "ha-001 fails with no moves left")
            let failedTexts: [String] = try Self.endedTwist(&ended, viewport: viewport)
            #expect(failedTexts == [SceneAnnouncements.outOfMoves], "the twist explains once: \(failedTexts)")
            let failedBefore: String = ended.play.state.fingerprint
            _ = try ended.forge(.tunePhase(island: 0, by: 1, tick: ended.tick))
            Self.checkRefusal("levelEnded failed", ended, before: failedBefore, sentBefore: 0, reason: .levelEnded,
                              cue: .none, text: SceneAnnouncements.outOfMoves)
            reasons.insert(ArchipelagoRejection.levelEnded.rawValue)
        }
        // 3, 4. Nothing to undo, nothing to redo (keyboard on a fresh ha-001).
        let empties: [(Key, ArchipelagoRejection, String)] = [
            (API.undo, .nothingToUndo, SceneAnnouncements.nothingToUndo),
            (API.redo, .nothingToRedo, SceneAnnouncements.nothingToRedo),
        ]
        for (command, reason, text) in empties {
            var rig: Rig = try Rig(level: entry.level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.key(command)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .none,
                              text: text)
            reasons.insert(reason.rawValue)
        }
        // 5. Stale tick: a keyboard tune at tick 10, then one at tick 5 (the caller's timing fault): silent.
        do {
            var rig: Rig = try Rig(level: entry.level)
            try rig.tabTo(0)
            rig.tick = 10
            _ = try rig.key(API.phaseUp)
            _ = try rig.key(API.apply)
            #expect(rig.refusals.isEmpty && rig.play.state.movesSpent == 1, "the first tune is accepted")
            let before: String = rig.play.state.fingerprint
            let sent: Int = rig.sent.count
            rig.tick = 5
            _ = try rig.key(API.phaseUp)
            _ = try rig.key(API.apply)
            Self.checkRefusal("staleTick", rig, before: before, sentBefore: sent, reason: .staleTick, cue: .none,
                              text: nil)
            #expect(API.refusalText(.staleTick, island: 0, level: rig.level, state: rig.play.state) == nil)
            reasons.insert(ArchipelagoRejection.staleTick.rawValue)
        }
        // 6. Fixed island: a set naming ha-001's island 2 (fixed in both); a tap reads it without an action.
        do {
            var rig: Rig = try Rig(level: entry.level)
            let fixedText: String = Self.fixedText(rig.level, island: 1, settings: rig.play.state.settings)
            #expect(fixedText == "Island 2 is fixed: mode 2, step 1")
            #expect(API.refusalText(.fixedIsland, island: 1, level: rig.level, state: rig.play.state) == fixedText)
            if let point = Self.surfacePoint("fixedIsland", index: 1, rig: rig, camera: rig.camera,
                                             viewport: viewport)?.0 {
                var clock: Clock = Clock()
                let down: Output = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
                let up: Output = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05),
                                                 viewport: viewport)
                #expect(Self.spoken(API.feedback(down) + API.feedback(up)) == [fixedText],
                        "a tap reads the fixed island")
                #expect(rig.selection == "island 1" && rig.sent.isEmpty, "the tap selects it and sends nothing")
            } else {
                Issue.record("ha-001: no visible point of fixed island 2")
            }
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(.setMode(island: 1, index: 0, tick: rig.tick))
            Self.checkRefusal("fixedIsland", rig, before: before, sentBefore: 0, reason: .fixedIsland,
                              cue: .lockIsland, text: fixedText)
            let islands: [String] = rig.refusals.last.map { (r: Refusal) -> [String] in Self.cues(r.feedback) } ?? []
            #expect(islands == ["cue lockIsland 1"], "fixedIsland: the cue names island 2")
            reasons.insert(ArchipelagoRejection.fixedIsland.rawValue)
        }
        // 7 … 10. Forged actions: an unknown island, a tune by 2, a mode index and a phase step out of range.
        let forged: [(Action, ArchipelagoRejection)] = [(.tunePhase(island: 99, by: 1, tick: 1), .unknownControl),
                                                         (.tunePhase(island: 0, by: 2, tick: 1), .amount),
                                                         (.setMode(island: 0, index: 99, tick: 1), .indexOutOfRange),
                                                         (.setPhase(island: 0, step: 99, tick: 1), .stepOutOfRange)]
        for (action, reason) in forged {
            var rig: Rig = try Rig(level: entry.level)
            let before: String = rig.play.state.fingerprint
            _ = try rig.forge(action)
            Self.checkRefusal(reason.rawValue, rig, before: before, sentBefore: 0, reason: reason, cue: .shakeIsland,
                              text: SceneAnnouncements.notPossible)
            reasons.insert(reason.rawValue)
        }
        #expect(reasons.count == 10, "one case per ArchipelagoRejection: \(reasons.count)")
    }

    // MARK: T-R03G0406-019 — replay and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.result == second.result, "\(spec.name): the same outputs twice")
            let digest: String = HarmonicArchipelagoReplay.digest(first.level, actions: first.sent)
            let expected: [Action] = Self.expectedActions(spec)
            #expect(digest == HarmonicArchipelagoReplay.digest(first.level, actions: expected),
                    "\(spec.name): the replay digest of the expected actions")
            #expect(digest == spec.expect.replayDigest, "\(spec.name): the fixture's replay digest")
            #expect(first.result.fingerprint == spec.expect.fingerprint, "\(spec.name): the fixture's fingerprint")
            lines += "\(spec.name) \(first.result.fingerprint) \(digest)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE interaction-digest \(hex)")
        #expect(hex.count == 64)
        if Self.pinnedInteractionDigest == "RECORD" {
            Issue.record("interaction digest not pinned yet: \(hex)")
        } else {
            #expect(hex == Self.pinnedInteractionDigest, "pinned interaction digest")
        }
    }

    // MARK: R03-G17-06 T-R03G1706-017 — a command ends a sweep

    /// Plays the +1 twist of fixture transcript `name` on `rig` up to its last move and returns the finger's release.
    /// An unknown name, an action before the release or a count other than +1 throws, so no caller passes by accident.
    static func holdTwist(_ name: String, rig: inout Rig, fixture: Fixture, clock: inout Clock) throws -> Step {
        var found: Spec? = nil
        for spec in fixture.transcripts where spec.name == name { found = spec }
        guard let spec = found, let island = spec.island else {
            throw FixtureError.missing("\(name): a twist transcript")
        }
        var plan: Plan = Plan()
        _ = clock.next(1.0)
        try makeGesture(spec, rig: rig, fixture: fixture, plan: &plan, clock: &clock)
        guard let release = plan.steps.popLast(), case .pointer(let event, _) = release, event.phase == .ended else {
            throw FixtureError.missing("\(name): a twist that ends with a release")
        }
        for step in plan.steps {
            let output: Output = try rig.perform(step)
            guard output.actions.isEmpty else {
                throw FixtureError.missing("\(name): an action before the release")
            }
        }
        guard rig.pending == Pending(island: island, phase: true, steps: 1) else {
            throw FixtureError.missing("\(name): held at \(String(describing: rig.pending)), not at +1")
        }
        return release
    }

    /// Undo while a finger holds a twist at +1: the undo is the only action, nothing stays pending, the release costs
    /// no move and the next twist acts again.
    @Test func undoDuringASweepSendsNoTurnOnRelease() throws {
        let fixture: Fixture = try Self.fixture.get()
        var rig: Rig = try Rig(level: try Self.entry("ha-001").level)
        var clock: Clock = Clock()
        // One accepted turn, so the undo has something to take back.
        let first: Step = try Self.holdTwist("ha-001-twist-one", rig: &rig, fixture: fixture, clock: &clock)
        _ = try rig.perform(first)
        try #require(Self.describe(rig.sent) == ["tunePhase 0 1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second twist, held at +1.
        let release: Step = try Self.holdTwist("ha-001-twist-one", rig: &rig, fixture: fixture, clock: &clock)
        let undo: Output = try rig.key(.undo)
        #expect(Self.describe(undo.actions) == ["undo 2"], "the undo is the only action")
        #expect(rig.pending == nil, "nothing is pending after the undo")
        try #require(rig.refusals.isEmpty, "the undo was accepted")
        let after: String = rig.play.state.fingerprint
        let lifted: Output = try rig.perform(release)
        #expect(lifted.actions.isEmpty, "the release after an undo sends no turn: \(Self.describe(lifted.actions))")
        #expect(rig.play.state.fingerprint == after, "the release changes nothing in the play")
        #expect(rig.pending == nil, "nothing is pending after the release")
        // The next touch turns again.
        let again: Step = try Self.holdTwist("ha-001-twist-one", rig: &rig, fixture: fixture, clock: &clock)
        _ = try rig.perform(again)
        #expect(Self.describe(rig.sent) == ["tunePhase 0 1 1", "undo 2", "tunePhase 0 1 3"],
                "the next twist acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
    }

    /// A count set by key belongs to no twist: it stays while a finger rests on another island, Return and VoiceOver's
    /// activate on the control's own element each send it exactly once, and the finger's release sends nothing. Return
    /// during a twist sends nothing, because the twist's own count is discarded first.
    @Test func keyboardPendingSurvivesACommandAndApplies() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let level: Level = try Self.entry("ha-021").level
        let set: Pending = Pending(island: 0, phase: true, steps: 1)
        for spoken in [false, true] {
            let label: String = spoken ? "activate" : "Return"
            var rig: Rig = try Rig(level: level)
            var clock: Clock = Clock()
            try rig.tabTo(0)
            _ = try rig.key(API.phaseUp)
            try #require(rig.pending == set, "\(label): → sets +1 on island 0's phase")
            var rest: GestureGeometry? = Self.ringStart(rig, island: 1, camera: rig.camera, viewport: viewport)
            if rest == nil {
                rest = Self.lineStart(rig, island: 1, near: Self.crownCentre(level, 1),
                                      wanted: Self.islandTarget(level, island: 1, crown: true), camera: rig.camera,
                                      viewport: viewport)
            }
            let point: Vec2 = try #require(rest?.start, "a visible point of island 1's crown")
            _ = try rig.pointer(Self.event(1, .began, point, &clock), viewport: viewport)
            #expect(rig.pending == set, "\(label): a resting finger keeps the count")
            let sent: Output = spoken ? try rig.access(.activate, label: "Island 1 phase") : try rig.key(API.apply)
            #expect(Self.describe(API.actions(sent)) == ["tunePhase 0 1 1"], "\(label) sends the count set by key")
            #expect(rig.pending == nil, "\(label): nothing is pending afterwards")
            let lifted: Output = try rig.pointer(Self.event(1, .ended, point, &clock, gap: 0.05), viewport: viewport)
            #expect(API.actions(lifted).isEmpty, "\(label): the finger's release sends nothing")
            let empty: Output = try rig.key(API.apply)
            #expect(API.actions(empty).isEmpty, "\(label): a second Return has nothing to send")
            #expect(Self.describe(rig.sent) == ["tunePhase 0 1 1"], "\(label): exactly one: \(Self.describe(rig.sent))")
            #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "\(label): no refusal: \(rig.problems)")
        }
        // Return during a twist: neither the key nor the release sends the twist's count.
        var rig: Rig = try Rig(level: try Self.entry("ha-001").level)
        var clock: Clock = Clock()
        let release: Step = try Self.holdTwist("ha-001-twist-one", rig: &rig, fixture: fixture, clock: &clock)
        let during: Output = try rig.key(API.apply)
        #expect(API.actions(during).isEmpty, "Return during a twist sends nothing: \(Self.describe(rig.sent))")
        #expect(rig.pending == nil, "the twist's count is discarded")
        let end: Output = try rig.perform(release)
        #expect(API.actions(end).isEmpty, "the release after Return sends nothing: \(Self.describe(rig.sent))")
    }
}
