// GradientLocksmithInteractionTests — feature R03-G06-06 T-R03G0606-015, 017, 019, 020, 022, 024 and 026 (agent J)
// (FR-R03G0606-001 … 011; SC-R03G0606-001 … 006; spec US1 … US5, Edge Cases and Counterexamples 1 … 3; research
// D1 … D5, D7, D9, D10; data-model.md; contracts/interaction.md §GradientLocksmithScene; plan.md Analysis
// amendments). Host tests of the pure Gradient Locksmith input controller, modelled on
// ColorAlchemySpiresInteractionTests (R03-G05-06) and HarmonicArchipelagoInteractionTests (R03-G04-06).
//
// Fixture: Fixtures/interaction-transcripts.json (schema 1, sorted keys, viewport 844 × 390, synthetic timestamps).
// Per transcript a name, a kind (sweepPlus, sweepMinus, sweepLong, sweepReturned — the 16 touch intents of SC-001 —,
// edge, blocked or refusal), a level, optional setup actions applied to the play first, the parity intent (wheel and
// direction, 0 for a sweep returned to 0), a note with the derivation of the expected values, and steps:
//   - `pointer` {id, phase, at, offset}: `at` names "ring w" (a start on wheel w's twist ring, see below), "wheel w",
//     "pin p", "belt w" (the belt of geared wheel w), "hub", "empty" or "here" (the pointer's last point);
//   - `sweep` {wheel, direction, steps, drift}: the finger moves along wheel w's ring in `steps` moves of 1/24 turn
//     (15°), each split into 3 events; direction +1 is clockwise seen from above (the spoke angle θ grows: spoke p at
//     θ = 2π p ÷ S clockwise from north, R03-G06-04), −1 anticlockwise; `drift` moves the radius linearly onto
//     another wheel's ring over the sweep (counterexample 2);
//   - `drag` {by, moves}: pointer 1 moves on screen; `key` {command}; `accessibility` {id, action}; `cancel` (the
//     system cancel); `forge` {action} (an action no input produced); `time` {t}; `tick` {n} (the presenter's tick);
// and per step optional checks after it: `selection` ("wheel w", "pin p", "none"), `pending` ("w k" or "none"),
// `preview` ("w k": `GradientLocksmithLock.turned(level, offsets: state, wheel: w, by: k)`, or "none"), `pick` (what
// the independent brute force names at the pointer's last point). Expected: the sent actions as text ("turn wheel.w
// ±d t", "turn wheel.w ±d t as <control>" for a forged control, "undo t", "redo t", "restart t", "commit t"), the
// moves spent, the final state fingerprint and the R03-G06-02 replay digest of setup + sent actions (both computed
// from the curriculum levels by an independent model of the R03-G06-01 rules, which reproduces the pinned level
// fingerprints and the pinned play-script chain of the Core tests), the refusals ("<reason> <cue>") with their
// announcements, and where given every announcement, every cue and whether the camera moved. Announcements starting
// with "@" name a shared `SceneAnnouncements` text. The final fingerprint is also recomputed here by a fresh
// `GradientLocksmithPlay` applying setup + expected actions (independent of the controller).
//
// Pointer locations are computed, never stored, so a framing change does not break a transcript (research D9). A ring
// start projects world points (r sin θ, h, −r cos θ) of wheel w's ring (r = 0.50 + 0.60 w + 0.25, h the kind's
// height: fixed 0.10, free 0.18, geared 0.14) for 48 angles with the controller's camera into the viewport, farthest
// from the projected lock centre first, and takes the first one at least 30 points from that centre and 20 inside the
// viewport that the brute force names wheel w by a surface hit and the controller's `pick` agrees on. A sweep then
// moves along the same world ring. A named part resolves to the projected centroid of one of its triangles that the
// brute force names as that part by a surface hit; "empty" is the first point of a coarse scan the brute force names
// empty. The brute force: a ray against every part's triangles (wheels id w, belts 100 + w, the pins part 200, the hub
// 300), nearest in depth (ties within 1e-9 · max(1, t): the lower id); a pins hit becomes the pin whose peg centre
// (seam radius 1.05 + 0.60 s at the spoke's angle, y 0.18, the peg's mid height) is nearest the hit point (ties: the
// lower index); without a surface hit, the wheel or pins part whose projected triangles come nearest within 22 points
// (the world point of the nearest triangle point gives the pin).
//
// The harness plays the presenter: it applies every returned action to `GradientLocksmithPlay` at a tick that starts
// after the setup's last tick and grows by 1 per sent action, recompiles the snapshot (tier 0, `LockSceneCache`) when
// the offsets change, reports an accepted action with `accepted(_:state:)` and a refusal with
// `rejected(_:action:state:)`. Taps start 1 s after the previous event (no accidental double tap); moves are 0.02 s
// apart. `time(now:)` is called only by a `time` step.
//
// Checked: the 16 touch intents give exactly their actions, only on release, with the preview equal to `turned` while
// pending and nil after release, the moves, fingerprint and replay digest of the independent model; a quarter circle
// clockwise in the authored view gives +1 (plan.md stale assumption, research D3) also by the shared `RingTwist`
// summed independently; the drift counterexample; a second finger, a system cancel and a cancelled pointer discard the
// sweep; the presenter's tick; a sweep on an ended level explains once; drags on fixed and geared wheels give their cue
// and text once, orbit and send nothing, and a tap on each selects and reads it; picking on the 8 × 8 lattice of
// gl-021, gl-041 and gl-081 agrees with the brute force (`PROBE picking <level> <agree>/64`) and touches on pins,
// belts, the hub and empty space never act; a peg in front of a wheel picks the pin (counterexample 1); a touch 15
// points off a wheel's silhouette picks it; pin and wheel readings equal the independent texts, and every pin's held
// word equals the judgement and the drawn `LockPinUniforms.held`; taps on pins, belts and the hub; camera limits
// under ±2,000-point drags and pinches, the exact aspect-framed reset (landscape and portrait); keyboard and
// accessibility parity for the 16 intents (`PROBE parity keyboard <n>/16 accessibility <m>/16`), the no-selection key
// starts of FR-R03G0606-007, the key table and `controls(…)`; 11 refusal cases (one per `LockRejectReason` plus the
// blocked drags), the fixed refusal and commit texts and the post-action texts; every transcript replayed twice and
// hashed into `PROBE interaction-digest <hex>`.
//
// API (contracts/interaction.md, aligned with agent I's sources). Every call goes through `API` below, so a rename is
// one edit. Behaviour these tests rely on (spec clarifications, research D7, D10):
//   - wheel label "Wheel w + 1"; wheel value groups joined by "; ": the kind ("fixed", "free", "geared on wheel d + 1,
//     with it" or "…, against it"), "sector r + 1 of S" (r the wheel's offset, numbered from 1), then, when the wheel
//     borders a pin, "shows <hue> at spoke q + 1, …" over the spokes of the pins on its inner and outer seam
//     (ascending, each once), hues by `HueStep.name`;
//   - pin label "Pin p + 1"; pin value "between wheel s + 1 and wheel s + 2, spoke q + 1: inner <hue>, needs <hue>,
//     shows <hue>, holds" (or "differs");
//   - a reading as announced is "<label>, <value>"; a tap, ↑ ↓ Tab P selections and an accepted turn announce one;
//   - refusal texts of the spec's table; "Select a wheel first" for → ← with no wheel selected (a pin selection
//     included); commit texts "Not open yet — the pin at seam s + 1, spoke q + 1 differs" and "Not open yet — seam
//     s + 1, spoke q + 1 shows one hue on both sides";
//   - `rejected` gives the rules' cue first (`.cue(.none)` included) then the text (none for `staleTick`).
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M6): the oracle geometry (view-projection, screen point,
// inside-with-margin, ray-box slab test, two-sided Möller–Trumbore entry) is the shared `SceneTestGeometry`
// (VisualCoreScenes, SceneInputTestKit.swift), whose bodies equal the copies this file kept until then.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import GradientLocksmithCore
@testable import GradientLocksmithScene

@Suite struct GradientLocksmithInteractionTests {
    typealias Level = GradientLocksmithLevel
    typealias Snapshot = LockSceneSnapshot
    typealias Action = GradientLocksmithAction
    typealias State = GradientLocksmithState
    typealias Play = GradientLocksmithPlay
    typealias Lock = GradientLocksmithLock
    typealias Compiler = GradientLocksmithSceneCompiler
    typealias Interaction = GradientLocksmithInteraction
    typealias Output = LockInteractionOutput
    typealias Feedback = LockFeedback
    typealias Key = LockKeyCommand
    typealias Pick = LockPick
    typealias Entry = LockCurriculumEntry

    // MARK: Constants

    /// The pinned interaction digest (T-R03G0606-026): the value printed as `PROBE interaction-digest <hex>`, equal
    /// to agent J's independent model of the rules and confirmed by two host runs (2026-12-05).
    static let pinnedInteractionDigest: String =
        "2601989db34b5714139c1672ae5d6967c9a033d49fbfc064946dce451a869ea6"
    /// The shared picker's minimum touch radius and the standard input settings (data-model.md), points.
    static let touchRadius: Double = 22
    static let stepTravel: Double = 24
    /// The levels of the touch transcripts and the levels of the readings.
    static let transcriptLevels: [String] = ["gl-001", "gl-021", "gl-041", "gl-081"]
    static let readingLevels: [String] = ["gl-001", "gl-021", "gl-041", "gl-061", "gl-081"]
    /// The levels of the picking lattice (SC-R03G0606-002).
    static let pickingLevels: [String] = ["gl-021", "gl-041", "gl-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a resolved point keeps from the viewport edge, points.
    static let edgeMargin: Double = 20
    /// The least screen distance of a ring start from the projected lock centre, points (touch radius + 8).
    static let ringClearance: Double = 30
    /// Ring start angles tried per wheel.
    static let ringAngles: Int = 48
    /// One sweep step: 1/24 of a turn, split into `sweepSubsteps` pointer moves.
    static let sweepStep: Double = 2 * Double.pi / 24
    static let sweepSubsteps: Int = 3
    /// The most candidate triangles tried per named part.
    static let candidateLimit: Int = 600
    /// The custom actions of every wheel element (research D7).
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The input settings' reason code.
    static let inputReasonCode: String = "r3-g06.input"
    /// World geometry of R03-G06-04 (written independently): core inner radius, wheel pitch, ring width, seam
    /// radius at seam 0, the peg's mid height, the kind heights.
    static let coreRadius: Double = 0.50
    static let wheelPitch: Double = 0.60
    static let ringWidth: Double = 0.50
    static let seamBase: Double = 1.05
    static let pegMidHeight: Double = 0.18
    /// The fixture's transcript kinds.
    static let parityKinds: Set<String> = ["sweepPlus", "sweepMinus", "sweepLong", "sweepReturned"]
    static let allKinds: Set<String> = parityKinds.union(["edge", "blocked", "refusal"])
    /// Every refusal reason of the rules (SC-R03G0606-005).
    static let allReasons: Set<String> = ["levelEnded", "staleTick", "unknownControl", "fixedWheel", "gearedWheel",
                                          "badDirection", "budgetExhausted", "nothingToUndo", "nothingToRedo"]
    /// The no-wheel text of FR-R03G0606-007.
    static let selectWheelFirst: String = "Select a wheel first"

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Assumed API (one place for every call of agent I's pure layer)

    /// Every call of an assumed signature; the lead aligns the names here.
    enum API {
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            GradientLocksmithInteraction(level: level, snapshot: snapshot, settings: LockInputSettings.standard,
                                         aspect: aspect)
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

        static func time(_ interaction: inout Interaction, now: Double) -> Output {
            interaction.time(now: now)
        }

        static func cancel(_ interaction: inout Interaction) -> Output {
            interaction.cancel()
        }

        static func reframe(_ interaction: inout Interaction, viewport: Vec2) {
            interaction.reframe(viewport: viewport)
        }

        static func accepted(_ interaction: Interaction, _ action: Action, state: State) -> [Feedback] {
            interaction.accepted(action, state: state)
        }

        static func rejected(_ interaction: Interaction, _ rejection: ActionRejected, action: Action,
                             state: State) -> [Feedback] {
            interaction.rejected(rejection, action: action, state: state)
        }

        static func preview(_ interaction: Interaction, _ state: State) -> LockOffsets? {
            interaction.previewOffsets(state)
        }

        static func camera(_ interaction: Interaction) -> OrbitCamera {
            interaction.camera
        }

        static func orbit(_ interaction: Interaction) -> BoundedOrbit {
            interaction.orbit
        }

        static func selection(_ interaction: Interaction) -> String {
            describe(selection: interaction.selection)
        }

        static func pending(_ interaction: Interaction) -> String {
            describe(pending: interaction.pending)
        }

        /// "wheel w", "pin p" or "none" (0-based).
        static func describe(selection: LockSelection?) -> String {
            guard let selection else { return "none" }
            switch selection {
            case .wheel(let wheel): return "wheel \(wheel)"
            case .pin(let pin): return "pin \(pin)"
            }
        }

        /// "w k" or "none" (a count of 0 reads as none, as the output reports it).
        static func describe(pending: LockPendingTurn?) -> String {
            guard let pending, pending.count != 0 else { return "none" }
            return "\(pending.wheel) \(pending.count)"
        }

        static func actions(_ output: Output) -> [Action] { output.actions }
        static func feedback(_ output: Output) -> [Feedback] { output.feedback }
        static func cameraChanged(_ output: Output) -> Bool { output.cameraChanged }
        static func outputSelection(_ output: Output) -> String { describe(selection: output.selection) }
        static func outputPending(_ output: Output) -> String { describe(pending: output.pending) }

        static func pickables(_ snapshot: Snapshot) -> [Pickable] {
            GradientLocksmithPicking.pickables(snapshot)
        }

        static func elementPickables(_ snapshot: Snapshot, level: Level) -> [Pickable] {
            GradientLocksmithPicking.elementPickables(snapshot, level: level)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level) -> Pick {
            GradientLocksmithPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                          level: level, touchRadius: GradientLocksmithInteractionTests.touchRadius)
        }

        static func pin(nearest point: Vec3, level: Level) -> Int? {
            GradientLocksmithPicking.pin(nearest: point, level: level)
        }

        static func twist(wheel: Int, level: Level, viewport: Vec2, camera: OrbitCamera) -> RingTwist? {
            GradientLocksmithPicking.twist(wheel: wheel, level: level, viewport: viewport, camera: camera,
                                           minimumExtent: GradientLocksmithInteractionTests.touchRadius)
        }

        static func target(_ pick: Pick, level: Level) -> String {
            describe(target: GradientLocksmithPicking.target(pick, level: level))
        }

        static func describe(control: LockControl) -> String {
            switch control {
            case .wheel(let wheel): return "wheel \(wheel)"
            case .pin(let pin): return "pin \(pin)"
            }
        }

        /// "control <c> limit <n>[ ring]", "selectable <c>", "blocker" or "empty".
        static func describe(target: TwistTarget<LockControl>) -> String {
            switch target {
            case .control(let control, let twist, let limit):
                return "control " + describe(control: control) + " limit \(limit)" + (twist == nil ? "" : " ring")
            case .selectable(let control):
                return "selectable " + describe(control: control)
            case .blocker:
                return "blocker"
            case .empty:
                return "empty"
            }
        }

        static var ids: (beltBase: Int, pins: Int, hub: Int, pinElementBase: Int) {
            (GradientLocksmithPicking.beltBase, GradientLocksmithPicking.pinsID, GradientLocksmithPicking.hubID,
             GradientLocksmithPicking.pinElementBase)
        }

        static var bindings: [SceneKeyBinding<Key>] {
            GradientLocksmithInputMap.bindings
        }

        static func keyCommand(input: String, modifiers: SceneKeyModifiers) -> Key? {
            GradientLocksmithInputMap.command(input: input, modifiers: modifiers)
        }

        static func controls(level: Level, state: State) -> [ObjectControl] {
            GradientLocksmithInputMap.controls(level: level, state: state)
        }

        static func wheelLabel(_ wheel: Int) -> String {
            GradientLocksmithInputMap.wheelLabel(wheel)
        }

        static func wheelValue(_ wheel: Int, level: Level, offsets: LockOffsets) -> String {
            GradientLocksmithInputMap.wheelValue(wheel, level: level, offsets: offsets)
        }

        static func pinLabel(_ pin: Int) -> String {
            GradientLocksmithInputMap.pinLabel(pin)
        }

        static func pinValue(_ pin: Int, level: Level, offsets: LockOffsets) -> String {
            GradientLocksmithInputMap.pinValue(pin, level: level, offsets: offsets)
        }

        static func wheelReading(_ wheel: Int, level: Level, offsets: LockOffsets) -> String {
            GradientLocksmithInputMap.wheelReading(wheel, level: level, offsets: offsets)
        }

        static func pinReading(_ pin: Int, level: Level, offsets: LockOffsets) -> String {
            GradientLocksmithInputMap.pinReading(pin, level: level, offsets: offsets)
        }

        /// The no-wheel text and the four named actions of the input map.
        static var selectWheelFirst: String { GradientLocksmithInputMap.selectWheelFirst }
        static var namedActions: [String] {
            [GradientLocksmithInputMap.undoAction, GradientLocksmithInputMap.redoAction,
             GradientLocksmithInputMap.restartAction, GradientLocksmithInputMap.checkAction]
        }

        static func command(action name: String) -> Key? {
            GradientLocksmithInputMap.command(action: name)
        }

        /// The settings ranges the input map declares.
        static var ranges: [ClosedRange<Double>] {
            [LockInputSettings.stepTravelRange, LockInputSettings.touchRadiusRange,
             LockInputSettings.highlightGainRange]
        }

        /// The internal flow entry (`@testable`): applies forged shared-flow events.
        static func applyFlow(_ interaction: inout Interaction, _ events: [TwistGestureEvent<LockControl>],
                              state: State, tick: Int) -> Output {
            interaction.apply(TwistGestureOutput<LockControl>(events: events), state: state, tick: tick)
        }

        static func refusalText(_ reason: LockRejectReason, wheel: Int?, level: Level, state: State) -> String? {
            GradientLocksmithInputMap.refusalText(reason, wheel: wheel, level: level, state: state)
        }

        static func commitText(_ status: LockStatus) -> String? {
            GradientLocksmithInputMap.commitText(status)
        }

        static func standardSettings() -> (stepTravel: Double, touchRadius: Double, highlightGain: Double) {
            let standard: LockInputSettings = LockInputSettings.standard
            return (standard.stepTravel, standard.touchRadius, standard.highlightGain)
        }

        /// nil when the settings are accepted, else "<name> <reason code>".
        static func settingsRefusal(_ stepTravel: Double, _ touchRadius: Double, _ highlightGain: Double) -> String? {
            do {
                _ = try LockInputSettings(stepTravel: stepTravel, touchRadius: touchRadius,
                                          highlightGain: highlightGain)
                return nil
            } catch {
                switch error {
                case .setting(let name, _): return name + " " + error.reasonCode
                }
            }
        }

        static let selectOutward: Key = .selectOutward
        static let selectInward: Key = .selectInward
        static let nextFree: Key = .nextFree
        static let previousFree: Key = .previousFree
        static let nextPin: Key = .nextPin
        static let previousPin: Key = .previousPin
        static let turnPlus: Key = .turn(1)
        static let turnMinus: Key = .turn(-1)
        static let clearSelection: Key = .clearSelection
        static let undo: Key = .undo
        static let redo: Key = .redo
        static let restart: Key = .restart
        static let check: Key = .check
        static let resetView: Key = .resetView

        /// The case name of a command (payloads dropped), for counting kinds.
        static func kindName(_ key: Key) -> String {
            switch key {
            case .selectOutward: return "selectOutward"
            case .selectInward: return "selectInward"
            case .nextFree: return "nextFree"
            case .previousFree: return "previousFree"
            case .nextPin: return "nextPin"
            case .previousPin: return "previousPin"
            case .turn: return "turn"
            case .clearSelection: return "clearSelection"
            case .undo: return "undo"
            case .redo: return "redo"
            case .restart: return "restart"
            case .check: return "check"
            case .resetView: return "resetView"
            }
        }
    }

    // MARK: Fixture

    /// The transcript fixture (schema 1).
    struct Fixture: Decodable, Sendable {
        let schema: Int
        let viewport: [Double]
        let stepTravel: Double
        let transcripts: [Spec]
    }

    /// One transcript definition.
    struct Spec: Decodable, Sendable {
        let name: String
        let kind: String
        let level: String
        /// Actions applied to the play before the controller is built.
        let setup: [String]?
        /// The intent of a parity transcript.
        let intent: Intent?
        /// The derivation of the expected values (not read by the checks).
        let note: [String]?
        let steps: [Step]
        let expect: Expect
    }

    /// The intent of a parity transcript: wheel and direction (0: a sweep returned to 0).
    struct Intent: Decodable, Sendable {
        let wheel: Int
        let direction: Int
    }

    /// One input of a transcript and the checks after it.
    struct Step: Decodable, Sendable {
        let op: String
        let id: Int?
        let phase: String?
        let at: String?
        let offset: [Double]?
        let wheel: Int?
        let direction: Int?
        let steps: Int?
        let drift: Int?
        let by: [Double]?
        let moves: Int?
        let command: String?
        let action: String?
        let t: Double?
        let n: Int?
        let selection: String?
        let pending: String?
        let preview: String?
        let pick: String?
    }

    /// What a transcript must give.
    struct Expect: Decodable, Sendable {
        let actions: [String]
        let moves: Int
        let fingerprint: String
        let replayDigest: String
        /// "<reason> <cue>" of every refused action, in order (none when absent).
        let refusals: [String]?
        /// The announcements of the refusal feedback, in order.
        let refusalSpoken: [String]?
        /// Every announcement of the run (unchecked when absent).
        let spoken: [String]?
        /// Every cue of the run (unchecked when absent).
        let cues: [String]?
        /// Whether some output reported a camera change (unchecked when absent).
        let cameraMoved: Bool?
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

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<LockCurriculum, LockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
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

    /// The level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    // MARK: Actions and feedback as text

    /// The canonical control of a turn of `wheel`, written independently ("wheel.<w>").
    static func wheelControl(_ wheel: Int) -> String {
        "wheel.\(wheel)"
    }

    /// The action of "turn wheel.w ±d t [as <control>]", "undo t", "redo t", "restart t" or "commit t".
    static func parseAction(_ text: String) -> Action? {
        let parts: [String] = text.split(separator: " ").map { (part: Substring) -> String in String(part) }
        guard let name = parts.first else { return nil }
        if name == "turn" {
            guard parts.count == 4 || (parts.count == 6 && parts[4] == "as") else { return nil }
            guard parts[1].hasPrefix("wheel."), let wheel = Int(parts[1].dropFirst(6)),
                  let direction = Int(parts[2]), let tick = Int(parts[3]) else { return nil }
            let control: String = parts.count == 6 ? parts[5] : parts[1]
            return .turn(wheel: wheel, direction: direction, control: control, tick: tick)
        }
        guard parts.count == 2 || (parts.count == 4 && parts[2] == "as"), let tick = Int(parts[1]) else { return nil }
        let control: String = parts.count == 4 ? parts[3] : name
        switch name {
        case "undo": return .undo(control: control, tick: tick)
        case "redo": return .redo(control: control, tick: tick)
        case "restart": return .restart(control: control, tick: tick)
        case "commit": return .commit(control: control, tick: tick)
        default: return nil
        }
    }

    /// The actions of a list of texts; a text that does not parse is a fixture error.
    static func parseActions(_ texts: [String]) throws -> [Action] {
        var actions: [Action] = []
        for text in texts {
            guard let action = parseAction(text) else { throw FixtureError.missing("action \"\(text)\"") }
            actions.append(action)
        }
        return actions
    }

    /// The text of `action` in the fixture's form.
    static func describe(_ action: Action) -> String {
        switch action {
        case .turn(let wheel, let direction, let control, let tick):
            let sign: String = direction > 0 ? "+\(direction)" : "\(direction)"
            let canonical: String = wheelControl(wheel)
            return "turn \(canonical) \(sign) \(tick)" + (control == canonical ? "" : " as \(control)")
        case .undo(let control, let tick):
            return "undo \(tick)" + (control == "undo" ? "" : " as \(control)")
        case .redo(let control, let tick):
            return "redo \(tick)" + (control == "redo" ? "" : " as \(control)")
        case .restart(let control, let tick):
            return "restart \(tick)" + (control == "restart" ? "" : " as \(control)")
        case .commit(let control, let tick):
            return "commit \(tick)" + (control == "commit" ? "" : " as \(control)")
        }
    }

    static func describe(_ actions: [Action]) -> [String] {
        var texts: [String] = []
        for action in actions { texts.append(describe(action)) }
        return texts
    }

    /// The key command of a fixture text (a case name; "turnPlus" and "turnMinus" for the arrows).
    static func parseKey(_ text: String) -> Key? {
        switch text {
        case "selectOutward": return API.selectOutward
        case "selectInward": return API.selectInward
        case "nextFree": return API.nextFree
        case "previousFree": return API.previousFree
        case "nextPin": return API.nextPin
        case "previousPin": return API.previousPin
        case "turnPlus": return API.turnPlus
        case "turnMinus": return API.turnMinus
        case "clearSelection": return API.clearSelection
        case "undo": return API.undo
        case "redo": return API.redo
        case "restart": return API.restart
        case "check": return API.check
        case "resetView": return API.resetView
        default: return nil
        }
    }

    /// The accessibility action of "activate", "increment", "decrement", "resetView" or "named:<name>".
    static func parseControlAction(_ text: String) -> ControlAction? {
        switch text {
        case "activate": return .activate
        case "increment": return .increment
        case "decrement": return .decrement
        case "resetView": return .resetView
        default:
            guard text.hasPrefix("named:") else { return nil }
            return .named(String(text.dropFirst(6)))
        }
    }

    /// A shared text named by "@<name>", else `text` itself.
    static func resolveSpoken(_ text: String) -> String {
        switch text {
        case "@solved": return SceneAnnouncements.solved
        case "@outOfMoves": return SceneAnnouncements.outOfMoves
        case "@notPossible": return SceneAnnouncements.notPossible
        case "@noMovesLeft": return SceneAnnouncements.noMovesLeft
        case "@nothingToUndo": return SceneAnnouncements.nothingToUndo
        case "@nothingToRedo": return SceneAnnouncements.nothingToRedo
        default: return text
        }
    }

    static func resolveSpoken(_ texts: [String]) -> [String] {
        var resolved: [String] = []
        for text in texts { resolved.append(resolveSpoken(text)) }
        return resolved
    }

    /// The fingerprint and moves of a fresh play after `actions` (accepted or refused), independent of the
    /// controller.
    static func expectedEnd(_ level: Level, _ actions: [Action]) -> (fingerprint: String, moves: Int) {
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        return (play.state.fingerprint, play.state.movesSpent)
    }

    /// A cue as text: "shakeWheel", "lockWheel", "showDriver d", "flashBudget" or "none".
    static func cueName(_ cue: LockCue) -> String {
        switch cue {
        case .shakeWheel: return "shakeWheel"
        case .lockWheel: return "lockWheel"
        case .showDriver(let wheel): return "showDriver \(wheel)"
        case .flashBudget: return "flashBudget"
        case .none: return "none"
        }
    }

    /// The announcements of `feedback`.
    static func spoken(_ feedback: [Feedback]) -> [String] {
        var texts: [String] = []
        for item in feedback {
            if case .announce(let text) = item { texts.append(text) }
        }
        return texts
    }

    /// The cue names of `feedback`.
    static func cueNames(_ feedback: [Feedback]) -> [String] {
        var names: [String] = []
        for item in feedback {
            if case .cue(let cue) = item { names.append(cueName(cue)) }
        }
        return names
    }

    static func describe(feedback: [Feedback]) -> [String] {
        var texts: [String] = []
        for item in feedback {
            switch item {
            case .cue(let cue): texts.append("cue " + cueName(cue))
            case .announce(let text): texts.append("announce " + text)
            }
        }
        return texts
    }

    /// A pick as text: "wheel w", "belt w", "pin p", "hub" or "none".
    static func describe(pick: Pick) -> String {
        switch pick {
        case .wheel(let wheel): return "wheel \(wheel)"
        case .belt(let wheel): return "belt \(wheel)"
        case .pin(let pin): return "pin \(pin)"
        case .hub: return "hub"
        case .none: return "none"
        }
    }

    /// The pick named by "wheel w", "belt w", "pin p", "hub" or "none", or nil.
    static func parsePick(_ text: String) -> Pick? {
        if text == "hub" { return .hub }
        if text == "none" { return Pick.none }
        let parts: [Substring] = text.split(separator: " ")
        guard parts.count == 2, let index = Int(parts[1]) else { return nil }
        switch parts[0] {
        case "wheel": return .wheel(index)
        case "belt": return .belt(index)
        case "pin": return .pin(index)
        default: return nil
        }
    }

    // MARK: Expected texts (research D10, spec clarifications; written independently)

    /// The hue wheel `wheel` shows at `spoke`: its painting at (spoke − offset) mod S (R03-G06-01).
    static func shownHue(_ level: Level, _ offsets: LockOffsets, wheel: Int, spoke: Int) -> HueStep {
        let sectors: Int = level.sectors
        let index: Int = ((spoke - offsets.wheels[wheel]) % sectors + sectors) % sectors
        return level.wheels[wheel].hues[index]
    }

    static func wheelLabel(_ wheel: Int) -> String {
        "Wheel \(wheel + 1)"
    }

    static func pinLabel(_ pin: Int) -> String {
        "Pin \(pin + 1)"
    }

    /// "fixed", "free" or "geared on wheel d + 1, with it" / "…, against it".
    static func kindText(_ level: Level, _ wheel: Int) -> String {
        let shape: LockWheel = level.wheels[wheel]
        switch shape.kind {
        case .fixed: return "fixed"
        case .free: return "free"
        case .geared:
            let side: String = shape.sign == -1 ? "against it" : "with it"
            return "geared on wheel \((shape.driver ?? 0) + 1), " + side
        }
    }

    /// The wheel value of research D10 (see the file header).
    static func wheelValue(_ level: Level, _ wheel: Int, offsets: LockOffsets) -> String {
        var groups: [String] = [kindText(level, wheel), "sector \(offsets.wheels[wheel] + 1) of \(level.sectors)"]
        var spokes: [Int] = []
        for pin in level.pins where pin.seam == wheel - 1 || pin.seam == wheel {
            if !spokes.contains(pin.spoke) { spokes.append(pin.spoke) }
        }
        spokes.sort()
        if !spokes.isEmpty {
            var entries: [String] = []
            for spoke in spokes {
                let hue: HueStep = shownHue(level, offsets, wheel: wheel, spoke: spoke)
                entries.append(hue.name + " at spoke \(spoke + 1)")
            }
            groups.append("shows " + entries.joined(separator: ", "))
        }
        // R03-G06-07 (clarification 5): one clause per neighbour in wheel order for the unpinned seam places where
        // both sides show one hue, computed from the shown hues alone.
        for (seam, neighbour) in [(wheel - 1, wheel - 1), (wheel, wheel + 1)]
        where neighbour >= 0 && neighbour < level.wheels.count {
            var clashing: [Int] = []
            for spoke in 0..<level.sectors where !level.pins.contains(where: { $0.seam == seam && $0.spoke == spoke }) {
                let mine: HueStep = shownHue(level, offsets, wheel: wheel, spoke: spoke)
                if mine == shownHue(level, offsets, wheel: neighbour, spoke: spoke) { clashing.append(spoke) }
            }
            if !clashing.isEmpty {
                let noun: String = clashing.count == 1 ? "spoke" : "spokes"
                let numbers: String = clashing.map { String($0 + 1) }.joined(separator: ", ")
                groups.append("same hue as wheel \(neighbour + 1) at \(noun) \(numbers)")
            }
        }
        return groups.joined(separator: "; ")
    }

    /// The pin's held state by plain arithmetic: outer = inner + δ (mod 12).
    static func pinHolds(_ level: Level, _ pin: Int, offsets: LockOffsets) -> Bool {
        let record: LockPin = level.pins[pin]
        let inner: HueStep = shownHue(level, offsets, wheel: record.seam, spoke: record.spoke)
        let outer: HueStep = shownHue(level, offsets, wheel: record.seam + 1, spoke: record.spoke)
        return outer.rawValue == (inner.rawValue + record.delta) % 12
    }

    /// The pin value of FR-R03G0606-004 without the label.
    static func pinValue(_ level: Level, _ pin: Int, offsets: LockOffsets) -> String {
        let record: LockPin = level.pins[pin]
        let inner: HueStep = shownHue(level, offsets, wheel: record.seam, spoke: record.spoke)
        let outer: HueStep = shownHue(level, offsets, wheel: record.seam + 1, spoke: record.spoke)
        let needs: HueStep = HueStep(wrapping: inner.rawValue + record.delta)
        let word: String = pinHolds(level, pin, offsets: offsets) ? "holds" : "differs"
        return "between wheel \(record.seam + 1) and wheel \(record.seam + 2), spoke \(record.spoke + 1): "
            + "inner \(inner.name), needs \(needs.name), shows \(outer.name), " + word
    }

    /// A reading as announced: "<label>, <value>".
    static func reading(_ label: String, _ value: String) -> String {
        label + ", " + value
    }

    static func wheelReading(_ level: Level, _ wheel: Int, offsets: LockOffsets) -> String {
        reading(wheelLabel(wheel), wheelValue(level, wheel, offsets: offsets))
    }

    static func pinReading(_ level: Level, _ pin: Int, offsets: LockOffsets) -> String {
        reading(pinLabel(pin), pinValue(level, pin, offsets: offsets))
    }

    /// The text of a blocked or refused turn of a fixed or geared wheel (spec clarifications).
    static func blockedText(_ level: Level, _ wheel: Int) -> String {
        let shape: LockWheel = level.wheels[wheel]
        if shape.kind == .geared {
            let driver: Int = (shape.driver ?? 0) + 1
            return "Wheel \(wheel + 1) follows wheel \(driver) \u{2014} turn wheel \(driver)"
        }
        return "Wheel \(wheel + 1) is fixed"
    }

    /// The cue of a blocked or refused turn of a fixed or geared wheel.
    static func blockedCue(_ level: Level, _ wheel: Int) -> String {
        let shape: LockWheel = level.wheels[wheel]
        return shape.kind == .geared ? "showDriver \(shape.driver ?? 0)" : "lockWheel"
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

    /// Whether the orbit lies inside its limits.
    static func within(_ orbit: BoundedOrbit) -> Bool {
        orbit.limits.yaw.contains(orbit.yaw) && orbit.limits.pitch.contains(orbit.pitch)
            && orbit.limits.distance.contains(orbit.distance)
    }

    /// Whether two doubles agree within 1e-12 · max(1, |a|, |b|).
    static func close(_ a: Double, _ b: Double) -> Bool {
        abs(a - b) <= 1e-12 * max(1, max(abs(a), abs(b)))
    }

    /// Whether two cameras share target, yaw, pitch, distance and field of view (near and far may differ).
    static func sameView(_ a: OrbitCamera, _ b: OrbitCamera) -> Bool {
        close(a.target.x, b.target.x) && close(a.target.y, b.target.y) && close(a.target.z, b.target.z)
            && close(a.yaw, b.yaw) && close(a.pitch, b.pitch) && close(a.distance, b.distance)
            && close(a.fovY, b.fovY)
    }

    // MARK: Lock geometry (R03-G06-04, written independently)

    /// The kind's height: fixed 0.10, free 0.18, geared 0.14.
    static func kindHeight(_ kind: WheelKind) -> Double {
        switch kind {
        case .fixed: return 0.10
        case .free: return 0.18
        case .geared: return 0.14
        }
    }

    /// The mid radius of wheel `wheel`: 0.50 + 0.60 w + 0.25 (research D3's ring radius).
    static func midRadius(_ wheel: Int) -> Double {
        coreRadius + wheelPitch * Double(wheel) + ringWidth / 2
    }

    /// The world point at radius `radius`, angle `theta` clockwise from north (−z) and height `y`.
    static func ringPoint(radius: Double, theta: Double, y: Double) -> Vec3 {
        Vec3(radius * sin(theta), y, -radius * cos(theta))
    }

    /// The peg centre of pin `pin`: seam radius 1.05 + 0.60 s at the spoke's angle, y 0.18.
    static func pegCentre(_ level: Level, _ pin: Int) -> Vec3 {
        let record: LockPin = level.pins[pin]
        let theta: Double = 2 * Double.pi * Double(record.spoke) / Double(level.sectors)
        return ringPoint(radius: seamBase + wheelPitch * Double(record.seam), theta: theta, y: pegMidHeight)
    }

    /// The pin whose peg centre is nearest `point` in world distance (ties: the lower index).
    static func nearestPeg(_ point: Vec3, level: Level) -> Int {
        var best: Int = 0
        var bestDistance: Double = Double.infinity
        for pin in 0..<level.pins.count {
            let offset: Vec3 = point - pegCentre(level, pin)
            let distance: Double = offset.dot(offset)
            if distance < bestDistance {
                best = pin
                bestDistance = distance
            }
        }
        return best
    }

    /// The shared ring twist of free wheel `wheel` built from the explicit initializer (research D3): centre
    /// (0, h, 0), axis −y, radius a_w + 0.25, the camera's view-projection and eye.
    static func independentRing(_ level: Level, wheel: Int, camera: OrbitCamera, viewport: Vec2) -> RingTwist? {
        let height: Double = kindHeight(level.wheels[wheel].kind)
        return RingTwist(centre: Vec3(0, height, 0), axis: Vec3(0, -1, 0), radius: midRadius(wheel),
                         viewport: viewport, viewProjection: SceneTestGeometry.viewProjection(camera, viewport),
                         eye: camera.eye, minimumExtent: touchRadius)
    }

    // MARK: Brute-force depth picking (independent of ScenePicker)

    /// Up to 32 consecutive triangles of a part with their bounding box.
    struct Chunk {
        let low: Vec3
        let high: Vec3
        let begin: Int
        let end: Int
    }

    /// One part of the brute force: its pick id, kind, triangles and chunk boxes.
    struct Part {
        let id: Int
        let kind: LockPartKind
        let positions: [Vec3]
        let indices: [UInt32]
        let chunks: [Chunk]

        /// Whether the 22-point screen fallback may pick this part (wheels and pins, FR-R03G0606-002).
        var fallback: Bool { kind == .wheel || kind == .pins }
    }

    /// The pick id of a scene part: wheel w → w, belt w → 100 + w, pins → 200, hub → 300 (research D2).
    static func pickID(_ part: LockScenePart) -> Int {
        switch part.kind {
        case .wheel: return part.index
        case .belt: return 100 + part.index
        case .pins: return 200
        case .hub: return 300
        }
    }

    /// The pick of id `id` with world point `point` (the pin from the nearest peg centre).
    static func pickOf(_ id: Int, point: Vec3, level: Level) -> Pick {
        if id < 100 { return .wheel(id) }
        if id < 200 { return .belt(id - 100) }
        if id == 200 { return .pin(nearestPeg(point, level: level)) }
        return .hub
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
                let usable: Int = mesh.indices.count - mesh.indices.count % 3
                while corner + 2 < usable {
                    let end: Int = min(usable, corner + 96)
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
                parts.append(Part(id: GradientLocksmithInteractionTests.pickID(part), kind: part.kind,
                                  positions: mesh.positions, indices: mesh.indices, chunks: chunks))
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

    /// The brute-force answer: the pick, whether it was a surface hit, the fallback's screen distance, the hit's
    /// pick id (nil for none) and its world point.
    struct BruteHit: Equatable {
        let pick: Pick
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
                guard let t = SceneTestGeometry.triangleEntry(o, d, a, b, c) else { continue }
                if let current = best, current <= t { continue }
                best = t
            }
        }
        return best
    }

    /// The screen distance from `p` to segment a–b and the parameter of the nearest point.
    static func segment(_ p: Vec2, _ a: Vec2, _ b: Vec2) -> (distance: Double, u: Double) {
        let span: Vec2 = b - a
        let length2: Double = span.dot(span)
        let u: Double = length2 > 0 ? min(1, max(0, (p - a).dot(span) / length2)) : 0
        return ((p - (a + span * u)).length, u)
    }

    /// The screen distance from `p` to triangle a, b, c (0 inside) and the barycentric weights of the nearest point.
    static func closest(_ p: Vec2, _ a: Vec2, _ b: Vec2, _ c: Vec2) -> (distance: Double, weights: Vec3) {
        let area: Double = (b - a).cross(c - a)
        if area != 0 && area.isFinite {
            let wa: Double = (b - p).cross(c - p) / area
            let wb: Double = (c - p).cross(a - p) / area
            let wc: Double = 1 - wa - wb
            if wa >= 0 && wb >= 0 && wc >= 0 { return (0, Vec3(wa, wb, wc)) }
        }
        let ab: (distance: Double, u: Double) = segment(p, a, b)
        let bc: (distance: Double, u: Double) = segment(p, b, c)
        let ca: (distance: Double, u: Double) = segment(p, c, a)
        var result: (distance: Double, weights: Vec3) = (ab.distance, Vec3(1 - ab.u, ab.u, 0))
        if bc.distance < result.distance { result = (bc.distance, Vec3(0, 1 - bc.u, bc.u)) }
        if ca.distance < result.distance { result = (ca.distance, Vec3(ca.u, 0, 1 - ca.u)) }
        return result
    }

    /// The screen distance from `touch` to the projected triangles of `part` and the world point of the nearest
    /// triangle point (triangles with a vertex behind the camera skipped), or nil when none projects.
    static func screenNearest(_ touch: Vec2, part: Part, viewProjection vp: Mat4,
                              viewport: Vec2) -> (distance: Double, point: Vec3)? {
        var projected: [Vec2?] = []
        projected.reserveCapacity(part.positions.count)
        for position in part.positions {
            projected.append(ScreenProjection.project(position, viewProjection: vp, viewport: viewport)?.point)
        }
        var best: (distance: Double, point: Vec3)? = nil
        var k: Int = 0
        while k + 2 < part.indices.count {
            let ia: Int = Int(part.indices[k])
            let ib: Int = Int(part.indices[k + 1])
            let ic: Int = Int(part.indices[k + 2])
            k += 3
            guard let a = projected[ia], let b = projected[ib], let c = projected[ic] else { continue }
            let near: (distance: Double, weights: Vec3) = closest(touch, a, b, c)
            if let current = best, current.distance <= near.distance { continue }
            let point: Vec3 = part.positions[ia] * near.weights.x + part.positions[ib] * near.weights.y
                + part.positions[ic] * near.weights.z
            best = (near.distance, point)
        }
        return best
    }

    /// The brute-force pick at `touch` (see the file header).
    static func bruteForce(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry,
                           level: Level) -> BruteHit {
        let none: BruteHit = BruteHit(pick: Pick.none, geometric: false, screen: 0, id: nil, point: nil)
        let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
        guard let inverse = vp.inverse,
              let ray = ScreenProjection.ray(through: touch, viewport: viewport, inverseViewProjection: inverse) else {
            return none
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
            return BruteHit(pick: pickOf(hit.id, point: point, level: level), geometric: true, screen: 0, id: hit.id,
                            point: point)
        }
        var fallback: (id: Int, screen: Double, point: Vec3)? = nil
        for part in geometry.parts where part.fallback {
            guard let near = screenNearest(touch, part: part, viewProjection: vp, viewport: viewport),
                  near.distance <= touchRadius else { continue }
            if let current = fallback {
                let tolerance: Double = 1e-9 * max(1, max(near.distance, current.screen))
                if near.distance >= current.screen - tolerance { continue }
            }
            fallback = (part.id, near.distance, near.point)
        }
        if let winner = fallback {
            return BruteHit(pick: pickOf(winner.id, point: winner.point, level: level), geometric: false,
                            screen: winner.screen, id: winner.id, point: winner.point)
        }
        return none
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

    /// The pick id of a named part, or nil for "none".
    static func partID(_ wanted: Pick) -> Int? {
        switch wanted {
        case .wheel(let wheel): return wheel
        case .belt(let wheel): return 100 + wheel
        case .pin: return 200
        case .hub: return 300
        case .none: return nil
        }
    }

    /// The world anchor a named part's candidate triangles are ordered by: a wheel's ring at its top, a pin's peg
    /// centre, a belt's or the hub's mean position.
    static func anchor(_ wanted: Pick, part: Part, level: Level) -> Vec3 {
        switch wanted {
        case .wheel(let wheel):
            return ringPoint(radius: midRadius(wheel), theta: 0, y: kindHeight(level.wheels[wheel].kind))
        case .pin(let pin):
            return pegCentre(level, pin)
        case .belt, .hub, .none:
            var sum: Vec3 = Vec3(0, 0, 0)
            for p in part.positions { sum = sum + p }
            return sum / Double(max(1, part.positions.count))
        }
    }

    /// A screen point the brute force names `wanted` by a surface hit: the projected centroid of one of the part's
    /// triangles, nearest the part's anchor first, at least `edgeMargin` inside the viewport.
    static func partPoint(_ snapshot: Snapshot, level: Level, wanted: Pick, camera: OrbitCamera,
                          viewport: Vec2) -> Vec2? {
        guard let id = partID(wanted) else { return nil }
        let geometry: Geometry = Geometry(snapshot: snapshot)
        guard let part = geometry.part(id) else { return nil }
        let target: Vec3 = anchor(wanted, part: part, level: level)
        var candidates: [(distance: Double, index: Int, centroid: Vec3)] = []
        var k: Int = 0
        while k + 2 < part.indices.count {
            let a: Vec3 = part.positions[Int(part.indices[k])]
            let b: Vec3 = part.positions[Int(part.indices[k + 1])]
            let c: Vec3 = part.positions[Int(part.indices[k + 2])]
            let centroid: Vec3 = (a + b + c) / 3
            candidates.append(((centroid - target).length, k, centroid))
            k += 3
        }
        candidates.sort { (a: (distance: Double, index: Int, centroid: Vec3),
                           b: (distance: Double, index: Int, centroid: Vec3)) -> Bool in
            a.distance != b.distance ? a.distance < b.distance : a.index < b.index
        }
        var tried: Int = 0
        for candidate in candidates where tried < candidateLimit {
            guard let p = SceneTestGeometry.screen(candidate.centroid, camera, viewport),
                  SceneTestGeometry.inside(p, viewport, margin: edgeMargin) else { continue }
            tried += 1
            let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry, level: level)
            if hit.geometric && hit.pick == wanted { return p }
        }
        return nil
    }

    /// The first point of a coarse 14 × 20 scan of the viewport (30 points in from each edge) that the brute force
    /// names empty.
    static func emptyPoint(_ snapshot: Snapshot, level: Level, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let geometry: Geometry = Geometry(snapshot: snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 19
        for row in 0..<20 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: BruteHit = bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                               level: level)
                if hit.pick == Pick.none { return p }
            }
        }
        return nil
    }

    /// A sweep start on wheel `wheel`'s ring (see the file header): the screen point and its world angle.
    static func ringStart(_ snapshot: Snapshot, level: Level, wheel: Int, camera: OrbitCamera,
                          viewport: Vec2) -> (point: Vec2, theta: Double)? {
        let height: Double = kindHeight(level.wheels[wheel].kind)
        guard let centre = SceneTestGeometry.screen(Vec3(0, height, 0), camera, viewport) else { return nil }
        let geometry: Geometry = Geometry(snapshot: snapshot)
        let pickables: [Pickable] = API.pickables(snapshot)
        var candidates: [(distance: Double, index: Int, point: Vec2, theta: Double)] = []
        for j in 0..<ringAngles {
            let theta: Double = 2 * Double.pi * Double(j) / Double(ringAngles)
            let world: Vec3 = ringPoint(radius: midRadius(wheel), theta: theta, y: height)
            guard let p = SceneTestGeometry.screen(world, camera, viewport) else { continue }
            candidates.append(((p - centre).length, j, p, theta))
        }
        candidates.sort { (a: (distance: Double, index: Int, point: Vec2, theta: Double),
                           b: (distance: Double, index: Int, point: Vec2, theta: Double)) -> Bool in
            a.distance != b.distance ? a.distance > b.distance : a.index < b.index
        }
        for candidate in candidates {
            guard candidate.distance >= ringClearance,
                  SceneTestGeometry.inside(candidate.point, viewport, margin: edgeMargin) else {
                continue
            }
            let hit: BruteHit = bruteForce(candidate.point, viewport: viewport, camera: camera, geometry: geometry,
                                           level: level)
            guard hit.geometric, hit.pick == .wheel(wheel) else { continue }
            let picked: Pick = API.pick(at: candidate.point, viewport: viewport, camera: camera, pickables: pickables,
                                        level: level)
            guard picked == .wheel(wheel) else { continue }
            return (candidate.point, candidate.theta)
        }
        return nil
    }

    // MARK: Harness

    /// A refusal the play gave and the controller's feedback for it.
    struct Refusal {
        let rejection: ActionRejected
        let action: Action
        let feedback: [Feedback]
    }

    /// The presenter's side: the play, the scene cache and the controller; every returned action is applied at the
    /// rig's tick, an accepted one reported with `accepted(_:state:)`, a refusal with `rejected(_:action:state:)`.
    struct Rig {
        let level: Level
        var play: Play
        var cache: LockSceneCache
        var snapshot: Snapshot
        var interaction: Interaction
        /// The tick of the next action.
        var tick: Int
        /// Every feedback item in order, accepted and refusal feedback included.
        var feedback: [Feedback] = []
        /// Every action sent to the play (accepted or refused).
        var sent: [Action] = []
        var refusals: [Refusal] = []
        /// Contract breaches seen (more than one action per output).
        var problems: [String] = []
        /// Whether some output reported a camera change.
        var cameraMoved: Bool = false
        /// Orbits seen outside their limits.
        var breaches: [String] = []

        /// A rig at the level's start after `setup` (applied to the play only), the controller built on the
        /// resulting snapshot (tier 0) at the viewport's aspect.
        init(level: Level, setup: [Action] = [], viewport: Vec2) throws {
            self.level = level
            var play: Play = Play(level: level)
            for action in setup {
                if case .failure(let rejection) = play.apply(action) {
                    throw FixtureError.missing("setup \(action) refused: \(rejection.reason)")
                }
            }
            var cache: LockSceneCache = LockSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(offsets: play.state.offsets, tier: 0)
            self.play = play
            self.cache = cache
            self.snapshot = snapshot
            self.interaction = API.interaction(level: level, snapshot: snapshot, aspect: viewport.x / viewport.y)
            self.tick = play.state.lastTick + 1
        }

        var camera: OrbitCamera { API.camera(interaction) }
        var orbit: BoundedOrbit { API.orbit(interaction) }
        var selection: String { API.selection(interaction) }
        var pending: String { API.pending(interaction) }
        var preview: LockOffsets? { API.preview(interaction, play.state) }

        mutating func pointer(_ event: PointerEvent, viewport: Vec2) throws -> Output {
            let output: Output = API.handle(&interaction, event, viewport: viewport, snapshot: snapshot,
                                            state: play.state, tick: tick)
            try settle(output)
            return output
        }

        /// A pointer event handed in with another level's snapshot and state.
        mutating func foreign(_ event: PointerEvent, viewport: Vec2, snapshot other: Snapshot,
                              state: State) throws -> Output {
            let output: Output = API.handle(&interaction, event, viewport: viewport, snapshot: other, state: state,
                                            tick: tick)
            try settle(output)
            return output
        }

        mutating func key(_ command: Key) throws -> Output {
            let output: Output = API.command(&interaction, command, state: play.state, tick: tick)
            try settle(output)
            return output
        }

        mutating func access(_ action: ControlAction, control: Int) throws -> Output {
            let output: Output = API.accessibility(&interaction, action, control: control, state: play.state,
                                                   tick: tick)
            try settle(output)
            return output
        }

        mutating func time(_ now: Double) throws -> Output {
            let output: Output = API.time(&interaction, now: now)
            try settle(output)
            return output
        }

        mutating func cancel() throws -> Output {
            let output: Output = API.cancel(&interaction)
            try settle(output)
            return output
        }

        /// Tab until wheel `wheel` is selected (at most W + 1 presses).
        mutating func tabTo(_ wheel: Int) throws -> [Output] {
            var outputs: [Output] = []
            var presses: Int = 0
            while selection != "wheel \(wheel)" && presses <= level.wheels.count {
                outputs.append(try key(API.nextFree))
                presses += 1
            }
            return outputs
        }

        /// ↑ from nothing until wheel `wheel` is selected (at most W + 1 presses).
        mutating func climbTo(_ wheel: Int) throws -> [Output] {
            var outputs: [Output] = []
            var presses: Int = 0
            while selection != "wheel \(wheel)" && presses <= level.wheels.count {
                outputs.append(try key(API.selectOutward))
                presses += 1
            }
            return outputs
        }

        /// Sends an action no input produced as the presenter would.
        mutating func forge(_ action: Action) throws {
            sent.append(action)
            tick += 1
            try apply(action)
        }

        /// Records `output` and applies its actions.
        mutating func settle(_ output: Output) throws {
            feedback += API.feedback(output)
            if API.cameraChanged(output) { cameraMoved = true }
            if !GradientLocksmithInteractionTests.within(orbit) {
                breaches.append("yaw \(orbit.yaw) pitch \(orbit.pitch) distance \(orbit.distance)")
            }
            let actions: [Action] = API.actions(output)
            if actions.count > 1 { problems.append("\(actions.count) actions in one output") }
            for action in actions {
                sent.append(action)
                tick += 1
                try apply(action)
            }
        }

        /// Applies `action`; changed offsets recompile the snapshot; the controller reports the outcome.
        private mutating func apply(_ action: Action) throws {
            switch play.apply(action) {
            case .success(let state):
                if state.offsets != snapshot.offsets {
                    snapshot = try cache.snapshot(offsets: state.offsets, tier: 0)
                }
                feedback += API.accepted(interaction, action, state: state)
            case .failure(let rejection):
                let answer: [Feedback] = API.rejected(interaction, rejection, action: action, state: play.state)
                refusals.append(Refusal(rejection: rejection, action: action, feedback: answer))
                feedback += answer
            }
        }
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

    /// A tap at `point` 1 s after the previous event; returns both outputs.
    static func tap(_ rig: inout Rig, at point: Vec2, viewport: Vec2, clock: inout Clock) throws -> [Output] {
        let down: Output = try rig.pointer(event(1, .began, point, &clock, gap: 1.0), viewport: viewport)
        let up: Output = try rig.pointer(event(1, .ended, point, &clock, gap: 0.05), viewport: viewport)
        return [down, up]
    }

    /// A double tap at `point`.
    static func doubleTap(_ rig: inout Rig, at point: Vec2, viewport: Vec2, clock: inout Clock) throws -> [Output] {
        var outputs: [Output] = try tap(&rig, at: point, viewport: viewport, clock: &clock)
        outputs.append(try rig.pointer(event(1, .began, point, &clock, gap: 0.1), viewport: viewport))
        outputs.append(try rig.pointer(event(1, .ended, point, &clock, gap: 0.05), viewport: viewport))
        return outputs
    }

    /// A one-finger drag from `start` by `delta` in `moves` steps.
    static func drag(_ rig: inout Rig, from start: Vec2, by delta: Vec2, moves: Int, viewport: Vec2,
                     clock: inout Clock) throws -> [Output] {
        var outputs: [Output] = [try rig.pointer(event(1, .began, start, &clock, gap: 1.0), viewport: viewport)]
        for i in 1...max(1, moves) {
            let at: Vec2 = start + delta * (Double(i) / Double(max(1, moves)))
            outputs.append(try rig.pointer(event(1, .moved, at, &clock), viewport: viewport))
        }
        outputs.append(try rig.pointer(event(1, .ended, start + delta, &clock), viewport: viewport))
        return outputs
    }

    /// A two-finger pinch: finger 1 at `start`, finger 2 from `start` + (from, 0) to `start` + (to, 0).
    static func pinch(_ rig: inout Rig, at start: Vec2, from: Double, to: Double, viewport: Vec2,
                      clock: inout Clock) throws {
        _ = try rig.pointer(event(1, .began, start, &clock, gap: 1.0), viewport: viewport)
        _ = try rig.pointer(event(2, .began, start + Vec2(from, 0), &clock), viewport: viewport)
        for i in 1...8 {
            let span: Double = from + (to - from) * Double(i) / 8
            _ = try rig.pointer(event(2, .moved, start + Vec2(span, 0), &clock), viewport: viewport)
        }
        _ = try rig.pointer(event(2, .ended, start + Vec2(to, 0), &clock), viewport: viewport)
        _ = try rig.pointer(event(1, .ended, start, &clock), viewport: viewport)
    }

    /// The screen point of a named part ("wheel w", "pin p", "belt w", "hub") or "empty" with the rig's camera.
    static func point(_ rig: Rig, _ name: String, viewport: Vec2) throws -> Vec2 {
        if name == "empty" {
            guard let p = emptyPoint(rig.snapshot, level: rig.level, camera: rig.camera, viewport: viewport) else {
                throw FixtureError.missing("\(rig.level.id): no empty point")
            }
            return p
        }
        guard let wanted = parsePick(name),
              let p = partPoint(rig.snapshot, level: rig.level, wanted: wanted, camera: rig.camera,
                                viewport: viewport) else {
            throw FixtureError.missing("\(rig.level.id): no visible point of \(name)")
        }
        return p
    }

    // MARK: Transcript runner

    /// The world ring a pointer follows: its wheel, angle, radius and height.
    struct RingState {
        let wheel: Int
        var theta: Double
        var radius: Double
        var height: Double
    }

    /// The state of a transcript in progress.
    struct Driver {
        var viewport: Vec2
        var clock: Clock = Clock()
        var last: [Int: Vec2] = [:]
        var rings: [Int: RingState] = [:]
        /// The last point of each released or cancelled pointer (for a pick check on the release step).
        var released: [Int: Vec2] = [:]
        var failures: [String] = []
        var trace: [String] = []
    }

    /// A finished transcript.
    struct Run {
        let level: Level
        let setup: [Action]
        let rig: Rig
        let trace: [String]
        let failures: [String]

        var sent: [String] { GradientLocksmithInteractionTests.describe(rig.sent) }
        var fingerprint: String { rig.play.state.fingerprint }
        /// Everything two runs of one transcript must share.
        var outcome: [String] { trace + sent + [fingerprint] }
    }

    /// Runs `spec` on a fresh rig.
    static func run(_ spec: Spec, fixture: Fixture) throws -> Run {
        let level: Level = try Self.level(spec.level)
        let setup: [Action] = try parseActions(spec.setup ?? [])
        let viewport: Vec2 = vec(fixture.viewport)
        var rig: Rig = try Rig(level: level, setup: setup, viewport: viewport)
        var driver: Driver = Driver(viewport: viewport)
        for index in 0..<spec.steps.count {
            let step: Step = spec.steps[index]
            let outputs: [Output] = try perform(step, rig: &rig, driver: &driver)
            let releases: Bool = step.op == "pointer" && (step.phase == "ended" || step.phase == "cancelled")
            for output in outputs {
                driver.trace.append("\(index) " + traceLine(output))
                let early: Bool = (step.op == "pointer" && !releases) || step.op == "sweep" || step.op == "drag"
                if early && !API.actions(output).isEmpty {
                    driver.failures.append("step \(index) \(step.op): an action before release")
                }
            }
            check(step, index: index, rig: rig, driver: &driver)
        }
        return Run(level: level, setup: setup, rig: rig, trace: driver.trace, failures: driver.failures)
    }

    /// One output as text.
    static func traceLine(_ output: Output) -> String {
        "a=\(describe(API.actions(output))) f=\(describe(feedback: API.feedback(output))) "
            + "c=\(API.cameraChanged(output)) s=\(API.outputSelection(output)) p=\(API.outputPending(output))"
    }

    /// The location of a pointer step: a ring start, a named part, "empty" or "here", plus its offset. A named part
    /// and a ring start are also picked by the controller; a disagreement with the brute force is a failure.
    static func resolve(_ step: Step, id: Int, rig: Rig, driver: inout Driver) throws -> Vec2 {
        let at: String = step.at ?? "here"
        var location: Vec2
        if at == "here" {
            guard let last = driver.last[id] else { throw FixtureError.missing("pointer \(id) is not down") }
            location = last
        } else if at.hasPrefix("ring "), let wheel = Int(at.dropFirst(5)) {
            guard let start = ringStart(rig.snapshot, level: rig.level, wheel: wheel, camera: rig.camera,
                                        viewport: driver.viewport) else {
                throw FixtureError.missing("\(rig.level.id): no ring start on wheel \(wheel)")
            }
            location = start.point
            driver.rings[id] = RingState(wheel: wheel, theta: start.theta, radius: midRadius(wheel),
                                         height: kindHeight(rig.level.wheels[wheel].kind))
        } else {
            location = try point(rig, at, viewport: driver.viewport)
            if let wanted = parsePick(at) {
                let picked: Pick = API.pick(at: location, viewport: driver.viewport, camera: rig.camera,
                                            pickables: API.pickables(rig.snapshot), level: rig.level)
                if picked != wanted {
                    driver.failures.append("\(at) at \(text(location)): picked \(describe(pick: picked))")
                }
            }
        }
        if let offset = step.offset { location = location + vec(offset) }
        return location
    }

    /// The pointer moves of a sweep along the pointer's world ring (see the file header).
    static func sweepPoints(_ step: Step, rig: Rig, driver: inout Driver) throws -> [Vec2] {
        let id: Int = step.id ?? 1
        guard var ring = driver.rings[id] else { throw FixtureError.missing("pointer \(id) has no ring") }
        guard let wheel = step.wheel, wheel == ring.wheel else {
            throw FixtureError.missing("sweep wheel \(step.wheel ?? -1) is not the ring's \(ring.wheel)")
        }
        let direction: Double = Double(step.direction ?? 0)
        let count: Int = max(1, step.steps ?? 1) * sweepSubsteps
        let total: Double = direction * Double(step.steps ?? 1) * sweepStep
        let begin: (theta: Double, radius: Double, height: Double) = (ring.theta, ring.radius, ring.height)
        var end: (radius: Double, height: Double) = (ring.radius, ring.height)
        if let drift = step.drift {
            end = (midRadius(drift), kindHeight(rig.level.wheels[drift].kind))
        }
        var points: [Vec2] = []
        for i in 1...count {
            let f: Double = Double(i) / Double(count)
            ring.theta = begin.theta + total * f
            ring.radius = begin.radius + (end.radius - begin.radius) * f
            ring.height = begin.height + (end.height - begin.height) * f
            let world: Vec3 = ringPoint(radius: ring.radius, theta: ring.theta, y: ring.height)
            guard let p = SceneTestGeometry.screen(world, rig.camera, driver.viewport) else {
                throw FixtureError.missing("sweep point behind the camera")
            }
            points.append(p)
        }
        driver.rings[id] = ring
        return points
    }

    /// Performs one step and returns the controller's outputs.
    static func perform(_ step: Step, rig: inout Rig, driver: inout Driver) throws -> [Output] {
        let id: Int = step.id ?? 1
        var outputs: [Output] = []
        switch step.op {
        case "pointer":
            let phase: PointerPhase
            switch step.phase ?? "" {
            case "began": phase = .began
            case "moved": phase = .moved
            case "ended": phase = .ended
            case "cancelled": phase = .cancelled
            default: throw FixtureError.missing("pointer phase \(step.phase ?? "-")")
            }
            let at: Vec2 = try resolve(step, id: id, rig: rig, driver: &driver)
            let gap: Double = phase == .began && driver.last.isEmpty ? 1.0 : 0.02
            outputs.append(try rig.pointer(event(id, phase, at, &driver.clock, gap: gap), viewport: driver.viewport))
            if phase == .ended || phase == .cancelled {
                driver.released[id] = at
                driver.last.removeValue(forKey: id)
                driver.rings.removeValue(forKey: id)
            } else {
                driver.last[id] = at
            }
        case "sweep":
            for p in try sweepPoints(step, rig: rig, driver: &driver) {
                outputs.append(try rig.pointer(event(id, .moved, p, &driver.clock), viewport: driver.viewport))
                driver.last[id] = p
            }
        case "drag":
            guard let from = driver.last[id], let by = step.by else { throw FixtureError.missing("drag") }
            let count: Int = max(1, step.moves ?? 6)
            for i in 1...count {
                let at: Vec2 = from + vec(by) * (Double(i) / Double(count))
                outputs.append(try rig.pointer(event(id, .moved, at, &driver.clock), viewport: driver.viewport))
                driver.last[id] = at
            }
        case "cancel":
            outputs.append(try rig.cancel())
            driver.last.removeAll()
            driver.rings.removeAll()
        case "key":
            guard let command = parseKey(step.command ?? "") else {
                throw FixtureError.missing("key \(step.command ?? "-")")
            }
            outputs.append(try rig.key(command))
        case "accessibility":
            guard let action = parseControlAction(step.action ?? ""), let control = step.id else {
                throw FixtureError.missing("accessibility step")
            }
            outputs.append(try rig.access(action, control: control))
        case "forge":
            guard let action = parseAction(step.action ?? "") else { throw FixtureError.missing("forged action") }
            try rig.forge(action)
        case "time":
            outputs.append(try rig.time(step.t ?? driver.clock.now))
        case "tick":
            guard let n = step.n else { throw FixtureError.missing("tick n") }
            rig.tick = n
        default:
            throw FixtureError.missing("step op \(step.op)")
        }
        return outputs
    }

    /// The checks after a step: selection, pending count, preview and the pick at the pointer.
    static func check(_ step: Step, index: Int, rig: Rig, driver: inout Driver) {
        let label: String = "step \(index) \(step.op)"
        if let selection = step.selection, rig.selection != selection {
            driver.failures.append("\(label): selection \(rig.selection), expected \(selection)")
        }
        if let pending = step.pending, rig.pending != pending {
            driver.failures.append("\(label): pending \(rig.pending), expected \(pending)")
        }
        if let preview = step.preview {
            let shown: LockOffsets? = rig.preview
            if preview == "none" {
                if shown != nil { driver.failures.append("\(label): a preview where none is expected") }
            } else {
                let parts: [Substring] = preview.split(separator: " ")
                if parts.count == 2, let wheel = Int(parts[0]), let count = Int(parts[1]) {
                    let expected: LockOffsets = Lock.turned(rig.level, offsets: rig.play.state.offsets, wheel: wheel,
                                                            by: count)
                    if shown != expected {
                        driver.failures.append("\(label): the preview \(String(describing: shown)) is not turned "
                                               + "\(preview) = \(expected.wheels)")
                    }
                } else {
                    driver.failures.append("\(label): bad preview \(preview)")
                }
            }
        }
        if let wantedText = step.pick {
            let id: Int = step.id ?? 1
            guard let wanted = parsePick(wantedText), let at = driver.last[id] ?? driver.released[id] else {
                driver.failures.append("\(label): bad pick check \(wantedText)")
                return
            }
            let hit: BruteHit = bruteForce(at, viewport: driver.viewport, camera: rig.camera,
                                           geometry: Geometry(snapshot: rig.snapshot), level: rig.level)
            if hit.pick != wanted {
                driver.failures.append("\(label): the brute force names \(describe(pick: hit.pick)) at "
                                       + "\(text(at)), expected \(wantedText)")
            }
        }
    }

    /// The checks every transcript shares.
    static func checkCommon(_ spec: Spec, _ run: Run) throws {
        let name: String = spec.name
        #expect(run.failures.isEmpty, "\(name): \(run.failures)")
        #expect(run.rig.problems.isEmpty, "\(name): \(run.rig.problems)")
        #expect(run.rig.breaches.isEmpty, "\(name): orbit outside its limits \(run.rig.breaches.prefix(3))")
        #expect(run.sent == spec.expect.actions, "\(name): sent \(run.sent)")
        let expected: [Action] = try parseActions(spec.expect.actions)
        let end: (fingerprint: String, moves: Int) = expectedEnd(run.level, run.setup + expected)
        #expect(run.fingerprint == end.fingerprint, "\(name): the fingerprint of the independent replay")
        #expect(run.fingerprint == spec.expect.fingerprint, "\(name): fixture fingerprint, got \(run.fingerprint)")
        #expect(run.rig.play.state.movesSpent == spec.expect.moves && end.moves == spec.expect.moves,
                "\(name): moves \(run.rig.play.state.movesSpent)")
        let digest: String = GradientLocksmithReplay.digest(run.level, actions: run.setup + run.rig.sent)
        #expect(digest == spec.expect.replayDigest, "\(name): replay digest \(digest)")
        var refusals: [String] = []
        var refusalSpoken: [String] = []
        for refusal in run.rig.refusals {
            refusals.append("\(refusal.rejection.reason.rawValue) \(cueName(refusal.rejection.cue))")
            refusalSpoken += spoken(refusal.feedback)
        }
        #expect(refusals == (spec.expect.refusals ?? []), "\(name): refusals \(refusals)")
        if let wanted = spec.expect.refusalSpoken {
            #expect(refusalSpoken == resolveSpoken(wanted), "\(name): refusal announcements \(refusalSpoken)")
        }
        if let wanted = spec.expect.spoken {
            let heard: [String] = spoken(run.rig.feedback)
            #expect(heard == resolveSpoken(wanted), "\(name): announcements \(heard)")
        }
        if let wanted = spec.expect.cues {
            #expect(cueNames(run.rig.feedback) == wanted, "\(name): cues \(cueNames(run.rig.feedback))")
        }
        if let moved = spec.expect.cameraMoved {
            #expect(run.rig.cameraMoved == moved, "\(name): camera moved \(run.rig.cameraMoved)")
        }
        if parityKinds.contains(spec.kind) {
            #expect(!run.rig.cameraMoved, "\(name): no camera change while sweeping")
        }
        #expect(run.rig.preview == nil && run.rig.pending == "none", "\(name): no preview or pending at the end")
    }

    // MARK: Test helpers

    /// The announcements of a list of outputs.
    static func heard(_ outputs: [Output]) -> [String] {
        var texts: [String] = []
        for output in outputs { texts += spoken(API.feedback(output)) }
        return texts
    }

    /// The cue names of a list of outputs.
    static func cues(_ outputs: [Output]) -> [String] {
        var names: [String] = []
        for output in outputs { names += cueNames(API.feedback(output)) }
        return names
    }

    /// Whether some output of the list reported a camera change.
    static func moved(_ outputs: [Output]) -> Bool {
        for output in outputs where API.cameraChanged(output) { return true }
        return false
    }

    /// The pointer points along wheel `wheel`'s world ring from angle `theta`, turning by `turn` radians (positive:
    /// clockwise seen from above) in `moves` moves, projected with the rig's camera.
    static func ringSweep(_ rig: Rig, wheel: Int, from theta: Double, turn: Double, moves: Int,
                          viewport: Vec2) throws -> [Vec2] {
        let height: Double = kindHeight(rig.level.wheels[wheel].kind)
        let count: Int = max(1, moves)
        var points: [Vec2] = []
        for i in 1...count {
            let angle: Double = theta + turn * Double(i) / Double(count)
            let world: Vec3 = ringPoint(radius: midRadius(wheel), theta: angle, y: height)
            guard let p = SceneTestGeometry.screen(world, rig.camera, viewport) else {
                throw FixtureError.missing("\(rig.level.id): a ring point behind the camera")
            }
            points.append(p)
        }
        return points
    }

    /// A one-finger twist on wheel `wheel`'s ring: down at the ring start, `moves` moves turning by `turn`, then
    /// (with `lift`) up at the last point. Returns every output.
    static func twist(_ rig: inout Rig, wheel: Int, turn: Double, moves: Int, viewport: Vec2, clock: inout Clock,
                      lift: Bool = true) throws -> [Output] {
        guard let start = ringStart(rig.snapshot, level: rig.level, wheel: wheel, camera: rig.camera,
                                    viewport: viewport) else {
            throw FixtureError.missing("\(rig.level.id): no ring start on wheel \(wheel)")
        }
        let points: [Vec2] = try ringSweep(rig, wheel: wheel, from: start.theta, turn: turn, moves: moves,
                                           viewport: viewport)
        var outputs: [Output] = [try rig.pointer(event(1, .began, start.point, &clock, gap: 1.0), viewport: viewport)]
        for p in points {
            outputs.append(try rig.pointer(event(1, .moved, p, &clock), viewport: viewport))
        }
        if lift {
            let end: Vec2 = points.last ?? start.point
            outputs.append(try rig.pointer(event(1, .ended, end, &clock), viewport: viewport))
        }
        return outputs
    }

    /// Whether two rings agree (both nil, or centre, sense and extents within 1e-9 relative).
    static func sameRing(_ a: RingTwist?, _ b: RingTwist?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        let tolerance: Double = 1e-9 * max(1, max(a.extent, b.extent))
        return abs(a.centre.x - b.centre.x) <= tolerance && abs(a.centre.y - b.centre.y) <= tolerance
            && a.sense == b.sense && abs(a.extent - b.extent) <= tolerance && a.minimumExtent == b.minimumExtent
    }

    /// A play state of `level` at `offsets` (no move spent, tick 0, playing).
    static func state(_ level: Level, offsets: LockOffsets) -> State {
        State(levelFingerprint: level.fingerprint, offsets: offsets, movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// The standard landscape viewport of the fixture.
    static func landscape() throws -> Vec2 {
        vec(try fixture.get().viewport)
    }

    // MARK: T-R03G0606-015 — the fixture, the settings and the 16 touch intents (US1, SC-R03G0606-001)

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.viewport == [844, 390])
        #expect(fixture.stepTravel == Self.stepTravel && API.standardSettings().stepTravel == fixture.stepTravel)
        let ops: Set<String> = ["pointer", "sweep", "drag", "cancel", "key", "accessibility", "forge", "time",
                                "tick"]
        var names: Set<String> = []
        var parity: [String: Int] = [:]
        var kinds: [String: Int] = [:]
        var reasons: Set<String> = []
        for spec in fixture.transcripts {
            #expect(!names.contains(spec.name), "unique name \(spec.name)")
            names.insert(spec.name)
            #expect(Self.allKinds.contains(spec.kind), "\(spec.name): kind \(spec.kind)")
            #expect(Self.readingLevels.contains(spec.level), "\(spec.name): level \(spec.level)")
            _ = try Self.level(spec.level)
            _ = try Self.parseActions(spec.expect.actions)
            _ = try Self.parseActions(spec.setup ?? [])
            #expect(!(spec.note ?? []).isEmpty, "\(spec.name): the derivation note")
            #expect(spec.expect.fingerprint.count == 64 && spec.expect.replayDigest.count == 64,
                    "\(spec.name): 64-digit fingerprint and replay digest")
            for step in spec.steps {
                #expect(ops.contains(step.op), "\(spec.name): op \(step.op)")
                if step.op == "key" { #expect(Self.parseKey(step.command ?? "") != nil, "\(spec.name): key") }
                if step.op == "forge" { #expect(Self.parseAction(step.action ?? "") != nil, "\(spec.name): forge") }
            }
            kinds[spec.kind, default: 0] += 1
            for refusal in spec.expect.refusals ?? [] {
                if let reason = refusal.split(separator: " ").first { reasons.insert(String(reason)) }
            }
            guard Self.parityKinds.contains(spec.kind) else { continue }
            guard let intent = spec.intent else {
                Issue.record("\(spec.name): a parity transcript names its intent")
                continue
            }
            parity[spec.level + " " + spec.kind, default: 0] += 1
            let level: Level = try Self.level(spec.level)
            #expect(level.freeWheels.contains(intent.wheel), "\(spec.name): wheel \(intent.wheel) is free")
            let wanted: [String] = intent.direction == 0 ? []
                : ["turn wheel.\(intent.wheel) \(intent.direction > 0 ? "+1" : "-1") 1"]
            #expect(spec.expect.actions == wanted, "\(spec.name): the intent's action")
            #expect((intent.direction == 0) == (spec.kind == "sweepReturned"), "\(spec.name): direction")
        }
        var once: Bool = parity.count == 16
        for count in parity.values where count != 1 { once = false }
        #expect(once, "one sweep plus, minus, long and returned per level: \(parity)")
        #expect(kinds["edge"] == 7 && kinds["blocked"] == 6 && kinds["refusal"] == 10, "kinds \(kinds)")
        #expect(reasons == Self.allReasons, "every refusal reason has a transcript: \(reasons)")
    }

    @Test func inputSettingsRefuseOutOfRange() {
        let standard: (stepTravel: Double, touchRadius: Double, highlightGain: Double) = API.standardSettings()
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5,
                "the standard settings")
        #expect(API.ranges == [8...64, 22...44, 0...1], "the shared input ranges")
        #expect(API.settingsRefusal(8, 22, 0) == nil && API.settingsRefusal(64, 44, 1) == nil, "both ends accepted")
        let step: String = "stepTravel " + Self.inputReasonCode
        let radius: String = "touchRadius " + Self.inputReasonCode
        let gain: String = "highlightGain " + Self.inputReasonCode
        let cases: [(Double, Double, Double, String)] = [
            (7.9, 22, 0.5, step), (64.1, 22, 0.5, step), (Double.nan, 22, 0.5, step),
            (24, 21.9, 0.5, radius), (24, 44.1, 0.5, radius), (24, Double.infinity, 0.5, radius),
            (24, 22, -0.1, gain), (24, 22, 1.1, gain), (24, 22, Double.nan, gain),
            (7, 50, 2, step), (24, Double.nan, Double.nan, radius),
        ]
        for (t, r, g, wanted) in cases {
            let found: String? = API.settingsRefusal(t, r, g)
            #expect(found == wanted, "\(t), \(r), \(g): \(String(describing: found))")
        }
    }

    /// The 16 touch intents and the 7 edge transcripts (drift, second finger, system cancel, cancelled pointer,
    /// the presenter's tick, a sweep on a solved and on a failed level).
    @Test func touchTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        var intents: Int = 0
        var edges: Int = 0
        for spec in fixture.transcripts where Self.parityKinds.contains(spec.kind) || spec.kind == "edge" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.isEmpty, "\(spec.name): nothing refused")
            print("PROBE interaction-transcript \(spec.name) \(run.fingerprint)")
            if Self.parityKinds.contains(spec.kind) { intents += 1 } else { edges += 1 }
        }
        #expect(intents == 16, "the 16 touch intents of SC-R03G0606-001")
        #expect(edges == 7, "the edge transcripts")
    }

    /// Plan.md stale assumption, research D3: a quarter circle clockwise seen from above (the authored view) on a
    /// free wheel's ring sends +1, anticlockwise −1; the shared `RingTwist` built independently has sense −1 and its
    /// summed travel passes half a step (12 points) in the same direction.
    @Test func quarterCircleClockwiseIsPlusOne() throws {
        let viewport: Vec2 = try Self.landscape()
        var tested: Int = 0
        for id in Self.transcriptLevels {
            let level: Level = try Self.level(id)
            let base: Rig = try Rig(level: level, viewport: viewport)
            var perLevel: Int = 0
            for wheel in level.freeWheels {
                guard let start = Self.ringStart(base.snapshot, level: level, wheel: wheel, camera: base.camera,
                                                 viewport: viewport) else { continue }
                guard let ring = Self.independentRing(level, wheel: wheel, camera: base.camera,
                                                      viewport: viewport) else {
                    Issue.record("\(id) wheel \(wheel): no independent ring")
                    continue
                }
                #expect(ring.sense == -1, "\(id) wheel \(wheel): the camera looks down the −y axis")
                for turn in [Double.pi / 2, -Double.pi / 2] {
                    let points: [Vec2] = try Self.ringSweep(base, wheel: wheel, from: start.theta, turn: turn,
                                                            moves: 24, viewport: viewport)
                    var travel: Double = 0
                    var previous: Vec2 = start.point
                    for p in points {
                        travel += ring.travel(at: previous, delta: p - previous)
                        previous = p
                    }
                    let sign: Double = turn > 0 ? 1 : -1
                    #expect(travel * sign >= Self.stepTravel / 2, "\(id) wheel \(wheel): travel \(travel)")
                    var rig: Rig = base
                    var clock: Clock = Clock()
                    _ = try Self.twist(&rig, wheel: wheel, turn: turn, moves: 24, viewport: viewport, clock: &clock)
                    let wanted: String = "turn wheel.\(wheel) \(turn > 0 ? "+1" : "-1") 1"
                    #expect(Self.describe(rig.sent) == [wanted], "\(id) wheel \(wheel): \(Self.describe(rig.sent))")
                    #expect(rig.refusals.isEmpty, "\(id) wheel \(wheel): accepted")
                    print("PROBE quarter-circle \(id) wheel \(wheel) turn \(sign) travel \(travel)")
                }
                perLevel += 1
            }
            #expect(perLevel >= 1, "\(id): at least one free wheel's ring is usable")
            tested += perLevel
        }
        #expect(tested >= 4)
    }

    /// Research D3: the picking ring of every wheel equals the shared `RingTwist` built from the explicit
    /// initializer (centre (0, h, 0), axis −y, radius a_w + 0.25); a wheel outside the level has none.
    @Test func twistRingMatchesIndependentRing() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            for wheel in 0..<level.wheels.count {
                let shared: RingTwist? = API.twist(wheel: wheel, level: level, viewport: viewport, camera: rig.camera)
                let independent: RingTwist? = Self.independentRing(level, wheel: wheel, camera: rig.camera,
                                                                   viewport: viewport)
                #expect(Self.sameRing(shared, independent), "\(id) wheel \(wheel): the same ring")
                if let shared { #expect(shared.sense == -1, "\(id) wheel \(wheel): sense −1 from above") }
            }
            #expect(API.twist(wheel: level.wheels.count, level: level, viewport: viewport, camera: rig.camera) == nil)
            #expect(API.twist(wheel: -1, level: level, viewport: viewport, camera: rig.camera) == nil)
        }
    }

    // MARK: T-R03G0606-017 — blocked drags (US2)

    /// Drags on fixed and geared wheels give their cue and text once, orbit and send nothing; a tap on every wheel of
    /// gl-041 and gl-081 selects it and reads it, with no cue and no action.
    @Test func blockedDragsAnswerAndOrbit() throws {
        let fixture: Fixture = try Self.fixture.get()
        var blocked: Int = 0
        for spec in fixture.transcripts where spec.kind == "blocked" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.isEmpty && run.rig.sent.isEmpty, "\(spec.name): nothing sent")
            blocked += 1
        }
        #expect(blocked == 6, "the blocked transcripts")
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in ["gl-041", "gl-081"] {
            let level: Level = try Self.level(id)
            for wheel in 0..<level.wheels.count {
                var rig: Rig = try Rig(level: level, viewport: viewport)
                var clock: Clock = Clock()
                let at: Vec2 = try Self.point(rig, "wheel \(wheel)", viewport: viewport)
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                #expect(rig.selection == "wheel \(wheel)", "\(id): the tap selects wheel \(wheel)")
                let reading: String = Self.wheelReading(level, wheel, offsets: level.startOffsets)
                #expect(Self.heard(outputs) == [reading], "\(id) wheel \(wheel): \(Self.heard(outputs))")
                #expect(Self.cues(outputs).isEmpty && rig.sent.isEmpty, "\(id) wheel \(wheel): no cue, no action")
            }
        }
    }

    // MARK: T-R03G0606-019 — picking (US2, SC-R03G0606-002)

    @Test func pickablesCoverEveryPart() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            var wanted: [Int] = []
            for wheel in 0..<level.wheels.count { wanted.append(wheel) }
            for wheel in 0..<level.wheels.count where level.wheels[wheel].kind == .geared {
                wanted.append(API.ids.beltBase + wheel)
            }
            wanted.append(API.ids.pins)
            wanted.append(API.ids.hub)
            var found: [Int] = []
            for pickable in API.pickables(rig.snapshot) { found.append(pickable.id) }
            #expect(found.sorted() == wanted.sorted(), "\(id): pickable ids \(found)")
            var elements: [Int] = []
            var spheres: Int = 0
            for pickable in API.elementPickables(rig.snapshot, level: level) {
                elements.append(pickable.id)
                guard pickable.id >= API.ids.pinElementBase else { continue }
                let pin: Int = pickable.id - API.ids.pinElementBase
                guard case .sphere(let centre, let radius) = pickable.shape else {
                    Issue.record("\(id) pin \(pin): not a sphere")
                    continue
                }
                let peg: Vec3 = Self.pegCentre(level, pin)
                #expect((centre - peg).length < 1e-9 && radius == Self.pegMidHeight, "\(id) pin \(pin): the sphere")
                spheres += 1
            }
            var wantedElements: [Int] = []
            for wheel in 0..<level.wheels.count { wantedElements.append(wheel) }
            for pin in 0..<level.pins.count { wantedElements.append(API.ids.pinElementBase + pin) }
            #expect(elements == wantedElements && spheres == level.pins.count, "\(id): element pickables")
        }
    }

    /// Research D1: the flow target of every pick.
    @Test func targetsOfEveryPick() throws {
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            for wheel in 0..<level.wheels.count {
                let limit: Int = level.wheels[wheel].kind == .free ? 1 : 0
                #expect(API.target(.wheel(wheel), level: level) == "control wheel \(wheel) limit \(limit)",
                        "\(id) wheel \(wheel)")
                #expect(API.target(.belt(wheel), level: level) == "selectable wheel \(wheel)", "\(id) belt \(wheel)")
            }
            for pin in 0..<level.pins.count {
                #expect(API.target(.pin(pin), level: level) == "selectable pin \(pin)", "\(id) pin \(pin)")
            }
            #expect(API.target(.wheel(level.wheels.count), level: level) == "empty")
            #expect(API.target(.pin(level.pins.count), level: level) == "empty")
            #expect(API.target(.hub, level: level) == "blocker")
            #expect(API.target(Pick.none, level: level) == "empty")
        }
    }

    /// The pins part splits by the nearest peg centre (ties: the lower index), independent of the picker.
    @Test func pinSplitFollowsTheNearestPeg() throws {
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            for pin in 0..<level.pins.count {
                let peg: Vec3 = Self.pegCentre(level, pin)
                #expect(API.pin(nearest: peg, level: level) == pin, "\(id): the peg centre of pin \(pin)")
                let lifted: Vec3 = peg + Vec3(0, 0.05, 0)
                #expect(API.pin(nearest: lifted, level: level) == Self.nearestPeg(lifted, level: level),
                        "\(id): a point above pin \(pin)")
            }
            #expect(API.pin(nearest: Vec3(Double.nan, 0, 0), level: level) == nil, "\(id): a non-finite point")
        }
    }

    @Test func pickingAgreesWithBruteForce() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in Self.pickingLevels {
            let rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            let pickables: [Pickable] = API.pickables(rig.snapshot)
            var agree: Int = 0
            var mismatches: [String] = []
            var acted: [String] = []
            let points: [Vec2] = Self.lattice(rig.snapshot, camera: camera, viewport: viewport)
            for index in 0..<points.count {
                let point: Vec2 = points[index]
                let expected: Pick = Self.bruteForce(point, viewport: viewport, camera: camera, geometry: geometry,
                                                     level: rig.level).pick
                let actual: Pick = API.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                            level: rig.level)
                if actual == expected {
                    agree += 1
                } else {
                    mismatches.append("\(index) \(Self.text(point)): brute force \(Self.describe(pick: expected)), "
                                      + "picked \(Self.describe(pick: actual))")
                }
                var inert: Bool = true
                if case .wheel(let wheel) = expected { inert = rig.level.wheels[wheel].kind != .free }
                // A tap never acts; a drag on anything but a free wheel never acts either.
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try Self.tap(&probe, at: point, viewport: viewport, clock: &clock)
                if inert {
                    _ = try Self.drag(&probe, from: point, by: Vec2(72, 0), moves: 4, viewport: viewport,
                                      clock: &clock)
                }
                if !probe.sent.isEmpty {
                    acted.append("\(index) \(Self.describe(pick: expected)): \(Self.describe(probe.sent))")
                }
            }
            print("PROBE picking \(id) \(agree)/\(points.count)")
            #expect(points.count == 64)
            #expect(agree == points.count, "\(id): \(mismatches.prefix(5))")
            #expect(acted.isEmpty, "\(id): taps, and drags off free wheels, acted \(acted.prefix(5))")
        }
    }

    /// Counterexample 1: a peg in front of a wheel; the depth pick chooses the pin, a tap selects and reads it and a
    /// drag from it twists nothing. Searched on gl-081, then gl-041, then gl-021 (every third pins triangle's
    /// centroid whose ray hits the pins part first and a wheel behind it).
    @Test func pegInFrontOfWheelPicksThePin() throws {
        let viewport: Vec2 = try Self.landscape()
        var found: (level: String, point: Vec2, pin: Int, wheel: Int)? = nil
        for id in ["gl-081", "gl-041", "gl-021"] where found == nil {
            let rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            guard let inverse = SceneTestGeometry.viewProjection(camera, viewport).inverse,
                  let part = geometry.part(API.ids.pins) else { continue }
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
                guard hit.geometric, case .pin(let pin) = hit.pick else { continue }
                let d: Vec3 = ray.direction.normalized
                for other in geometry.parts where other.kind == .wheel && found == nil {
                    if Self.partEntry(ray.origin, d, other) != nil { found = (id, p, pin, other.id) }
                }
            }
        }
        guard let witness = found else {
            Issue.record("no point where a peg lies in front of a wheel on gl-081, gl-041 or gl-021")
            return
        }
        let level: Level = try Self.level(witness.level)
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let picked: Pick = API.pick(at: witness.point, viewport: viewport, camera: rig.camera,
                                    pickables: API.pickables(rig.snapshot), level: level)
        #expect(picked == .pin(witness.pin), "the pin in front of wheel \(witness.wheel) is picked")
        var clock: Clock = Clock()
        let outputs: [Output] = try Self.tap(&rig, at: witness.point, viewport: viewport, clock: &clock)
        #expect(rig.selection == "pin \(witness.pin)", "the tap selects the pin, not the wheel")
        #expect(Self.heard(outputs) == [Self.pinReading(level, witness.pin, offsets: level.startOffsets)],
                "the tap reads the pin: \(Self.heard(outputs))")
        _ = try Self.drag(&rig, from: witness.point, by: Vec2(0, 72), moves: 6, viewport: viewport, clock: &clock)
        #expect(rig.sent.isEmpty, "a tap or drag on a pin sends nothing")
        print("PROBE peg-in-front \(witness.level) \(Self.text(witness.point)) pin \(witness.pin) "
              + "wheel \(witness.wheel)")
    }

    /// The 22-point fallback: a touch 15 points off the outer free wheel's silhouette, outside every surface,
    /// picks the wheel; a tap selects and reads it and sends nothing.
    @Test func touchFifteenPointsOffWheelSelectsIt() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in ["gl-001", "gl-021"] {
            let level: Level = try Self.level(id)
            let base: Rig = try Rig(level: level, viewport: viewport)
            let camera: OrbitCamera = base.camera
            let geometry: Geometry = Geometry(snapshot: base.snapshot)
            let vp: Mat4 = SceneTestGeometry.viewProjection(camera, viewport)
            let wheel: Int = level.wheels.count - 1
            guard let part = geometry.part(wheel),
                  let centre = SceneTestGeometry.screen(Self.anchor(.wheel(wheel), part: part, level: level),
                                                        camera, viewport) else {
                Issue.record("\(id): wheel \(wheel) is not in view")
                continue
            }
            var found: Vec2? = nil
            for j in 0..<64 where found == nil {
                let angle: Double = 2 * Double.pi * Double(j) / 64
                let direction: Vec2 = Vec2(cos(angle), sin(angle))
                var rho: Double = 1
                while rho < 240 {
                    let q: Vec2 = centre + direction * rho
                    rho += 0.5
                    guard let near = Self.screenNearest(q, part: part, viewProjection: vp, viewport: viewport),
                          near.distance >= 15 else { continue }
                    guard near.distance <= 15.5,
                          SceneTestGeometry.inside(q, viewport, margin: Self.edgeMargin) else { break }
                    let hit: BruteHit = Self.bruteForce(q, viewport: viewport, camera: camera, geometry: geometry,
                                                        level: level)
                    if hit.pick == .wheel(wheel) && !hit.geometric { found = q }
                    break
                }
            }
            guard let witness = found else {
                Issue.record("\(id): no point 15 points off wheel \(wheel)'s silhouette outside every surface")
                continue
            }
            var rig: Rig = base
            let picked: Pick = API.pick(at: witness, viewport: viewport, camera: camera,
                                        pickables: API.pickables(rig.snapshot), level: level)
            #expect(picked == .wheel(wheel), "\(id): the fallback picks wheel \(wheel)")
            var clock: Clock = Clock()
            let outputs: [Output] = try Self.tap(&rig, at: witness, viewport: viewport, clock: &clock)
            #expect(rig.selection == "wheel \(wheel)" && rig.sent.isEmpty, "\(id): the tap selects it, no action")
            #expect(Self.heard(outputs) == [Self.wheelReading(level, wheel, offsets: level.startOffsets)],
                    "\(id): the tap reads the wheel")
            print("PROBE picking-fallback \(id) \(Self.text(witness)) wheel \(wheel)")
        }
    }

    // MARK: T-R03G0606-020 — readings and the camera (US3)

    /// Clarification of FR-R03G0606-004: on every wheel and pin of the five levels, at the start and the target
    /// offsets, the input map's values and readings equal the independent texts, the controls carry them, and every
    /// pin's held word equals the plain arithmetic, the judgement, the drawn `LockPinUniforms.held` and the
    /// snapshot's pin record.
    @Test func readingsAgreeWithTheJudgement() throws {
        for id in Self.readingLevels {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            var cache: LockSceneCache = LockSceneCache(level: level)
            for offsets in [level.startOffsets, entry.target] {
                let judged: LockJudgement = Lock.judge(level, offsets: offsets)
                let uniforms: LockPinUniforms = LockPinUniforms(level: level, offsets: offsets)
                let snapshot: Snapshot = try cache.snapshot(offsets: offsets, tier: 0)
                let controls: [ObjectControl] = API.controls(level: level, state: Self.state(level, offsets: offsets))
                let tag: String = "\(id) \(offsets.wheels)"
                #expect(controls.count == level.wheels.count + level.pins.count, "\(tag): one control per part")
                guard controls.count == level.wheels.count + level.pins.count else { continue }
                for wheel in 0..<level.wheels.count {
                    let value: String = Self.wheelValue(level, wheel, offsets: offsets)
                    #expect(API.wheelValue(wheel, level: level, offsets: offsets) == value, "\(tag) wheel \(wheel)")
                    #expect(API.wheelLabel(wheel) == Self.wheelLabel(wheel), "\(tag) wheel \(wheel) label")
                    #expect(API.wheelReading(wheel, level: level, offsets: offsets)
                            == Self.wheelReading(level, wheel, offsets: offsets), "\(tag) wheel \(wheel) reading")
                    #expect(controls[wheel].value == value, "\(tag) wheel \(wheel): the control's value")
                }
                for pin in 0..<level.pins.count {
                    let value: String = Self.pinValue(level, pin, offsets: offsets)
                    #expect(API.pinValue(pin, level: level, offsets: offsets) == value, "\(tag) pin \(pin)")
                    #expect(API.pinLabel(pin) == Self.pinLabel(pin), "\(tag) pin \(pin) label")
                    #expect(API.pinReading(pin, level: level, offsets: offsets)
                            == Self.pinReading(level, pin, offsets: offsets), "\(tag) pin \(pin) reading")
                    #expect(controls[level.wheels.count + pin].value == value, "\(tag) pin \(pin): the control")
                    let holds: Bool = Self.pinHolds(level, pin, offsets: offsets)
                    #expect(judged.pins[pin].holds == holds, "\(tag) pin \(pin): the judgement")
                    #expect(uniforms.held[pin] == holds, "\(tag) pin \(pin): LockPinUniforms.held")
                    #expect(snapshot.pins[pin].holds == holds, "\(tag) pin \(pin): the snapshot's record")
                    #expect(value.hasSuffix(holds ? ", holds" : ", differs"), "\(tag) pin \(pin): the held word")
                }
            }
        }
    }

    /// A tap on every pin of gl-021 and gl-041 selects and reads it and sends nothing.
    @Test func pinTapsRead() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in ["gl-021", "gl-041"] {
            let level: Level = try Self.level(id)
            for pin in 0..<level.pins.count {
                var rig: Rig = try Rig(level: level, viewport: viewport)
                var clock: Clock = Clock()
                let at: Vec2 = try Self.point(rig, "pin \(pin)", viewport: viewport)
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                #expect(rig.selection == "pin \(pin)", "\(id): the tap selects pin \(pin)")
                #expect(Self.heard(outputs) == [Self.pinReading(level, pin, offsets: level.startOffsets)],
                        "\(id) pin \(pin): \(Self.heard(outputs))")
                #expect(rig.sent.isEmpty && Self.cues(outputs).isEmpty, "\(id) pin \(pin): no action, no cue")
            }
        }
    }

    /// A tap on a geared wheel's belt selects and reads that wheel; a drag from it orbits with no cue or action.
    @Test func beltTapsSelectTheirWheel() throws {
        let viewport: Vec2 = try Self.landscape()
        var belts: Int = 0
        for id in ["gl-041", "gl-081"] {
            let level: Level = try Self.level(id)
            for wheel in 0..<level.wheels.count where level.wheels[wheel].kind == .geared {
                var rig: Rig = try Rig(level: level, viewport: viewport)
                var clock: Clock = Clock()
                let at: Vec2 = try Self.point(rig, "belt \(wheel)", viewport: viewport)
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                #expect(rig.selection == "wheel \(wheel)", "\(id): the belt selects wheel \(wheel)")
                #expect(Self.heard(outputs) == [Self.wheelReading(level, wheel, offsets: level.startOffsets)],
                        "\(id) belt \(wheel): \(Self.heard(outputs))")
                let dragged: [Output] = try Self.drag(&rig, from: at, by: Vec2(80, 0), moves: 8, viewport: viewport,
                                                      clock: &clock)
                #expect(Self.moved(dragged) && Self.cues(dragged).isEmpty, "\(id) belt \(wheel): the drag orbits")
                #expect(rig.sent.isEmpty, "\(id) belt \(wheel): nothing sent")
                belts += 1
            }
        }
        #expect(belts == 3, "the belts of gl-041 and gl-081")
    }

    /// The hub blocks: a tap keeps the selection and says nothing; a tap on empty space clears the selection.
    @Test func hubTapDoesNothing() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in ["gl-021", "gl-081"] {
            var rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            var clock: Clock = Clock()
            _ = try rig.key(API.nextFree)
            let selected: String = rig.selection
            #expect(selected.hasPrefix("wheel "), "\(id): Tab selects a free wheel")
            let hub: Vec2 = try Self.point(rig, "hub", viewport: viewport)
            let outputs: [Output] = try Self.tap(&rig, at: hub, viewport: viewport, clock: &clock)
            #expect(rig.selection == selected && Self.heard(outputs).isEmpty, "\(id): the hub tap changes nothing")
            let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
            _ = try Self.tap(&rig, at: empty, viewport: viewport, clock: &clock)
            #expect(rig.selection == "none", "\(id): a tap on empty space clears the selection")
            #expect(rig.sent.isEmpty, "\(id): nothing sent")
        }
    }

    @Test func cameraStaysWithinLimits() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in Self.transcriptLevels {
            var rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            let before: String = rig.play.state.fingerprint
            var clock: Clock = Clock()
            let deltas: [Vec2] = [Vec2(2000, 0), Vec2(-4000, 0), Vec2(0, 2000), Vec2(0, -4000)]
            for index in 0..<deltas.count {
                let start: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                _ = try Self.drag(&rig, from: start, by: deltas[index], moves: 40, viewport: viewport, clock: &clock)
                let orbit: BoundedOrbit = rig.orbit
                if index < 2 {
                    let atBound: Bool = orbit.yaw == orbit.limits.yaw.lowerBound
                        || orbit.yaw == orbit.limits.yaw.upperBound
                    #expect(atBound, "\(id): a 2,000-point drag reaches a yaw limit (\(orbit.yaw))")
                } else {
                    let atBound: Bool = orbit.pitch == orbit.limits.pitch.lowerBound
                        || orbit.pitch == orbit.limits.pitch.upperBound
                    #expect(atBound, "\(id): a 2,000-point drag reaches a pitch limit (\(orbit.pitch))")
                }
            }
            for (from, to) in [(200.0, 40.0), (40.0, 200.0)] {
                let distance: Double = rig.orbit.distance
                let start: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                try Self.pinch(&rig, at: start, from: from, to: to, viewport: viewport, clock: &clock)
                #expect(rig.orbit.distance != distance, "\(id): a pinch of \(to / from) changes the distance")
            }
            #expect(rig.breaches.isEmpty, "\(id): every event within the limits \(rig.breaches.prefix(3))")
            #expect(rig.sent.isEmpty && rig.play.state.fingerprint == before, "\(id): the camera never acts")
        }
    }

    /// A double tap on empty space resets exactly to `SphereFraming.authoredCamera(centre:radius:aspect:)` of the
    /// snapshot bounds at the viewport's aspect, landscape and portrait (through `reframe(viewport:)`).
    @Test func doubleTapResetsToTheAuthoredView() throws {
        let landscape: Vec2 = try Self.landscape()
        let portrait: Vec2 = Vec2(landscape.y, landscape.x)
        for viewport in [landscape, portrait] {
            for id in ["gl-021", "gl-081"] {
                var rig: Rig = try Rig(level: try Self.level(id), viewport: landscape)
                API.reframe(&rig.interaction, viewport: viewport)
                let before: String = rig.play.state.fingerprint
                var clock: Clock = Clock()
                let start: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                _ = try Self.drag(&rig, from: start, by: Vec2(120, 60), moves: 8, viewport: viewport, clock: &clock)
                #expect(rig.orbit.isMoved, "\(id): the drag moved the camera")
                let spot: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                let outputs: [Output] = try Self.doubleTap(&rig, at: spot, viewport: viewport, clock: &clock)
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: rig.snapshot.boundsCentre,
                                                                         radius: rig.snapshot.boundsRadius,
                                                                         aspect: viewport.x / viewport.y)
                #expect(Self.moved(outputs) && !rig.orbit.isMoved, "\(id) \(Self.text(viewport)): the reset")
                #expect(Self.sameView(rig.camera, authored), "\(id) \(Self.text(viewport)): the authored view")
                #expect(rig.sent.isEmpty && rig.play.state.fingerprint == before, "\(id): no action")
            }
        }
    }

    /// At rest the controller's camera is the compiler's still camera (landscape) and the aspect-framed authored
    /// camera (portrait).
    @Test func authoredOrbitCameraEqualsStillCamera() throws {
        let landscape: Vec2 = try Self.landscape()
        let portrait: Vec2 = Vec2(landscape.y, landscape.x)
        for id in Self.readingLevels {
            let rig: Rig = try Rig(level: try Self.level(id), viewport: landscape)
            #expect(!rig.orbit.isMoved, "\(id): starts at the authored view")
            #expect(Self.sameView(rig.camera, Compiler.camera(rig.snapshot)), "\(id): the compiler's camera")
            let tall: Rig = try Rig(level: try Self.level(id), viewport: portrait)
            let authored: OrbitCamera = SphereFraming.authoredCamera(centre: tall.snapshot.boundsCentre,
                                                                     radius: tall.snapshot.boundsRadius,
                                                                     aspect: portrait.x / portrait.y)
            #expect(Self.sameView(tall.camera, authored), "\(id): the portrait authored view")
        }
    }

    // MARK: T-R03G0606-022 — keyboard and accessibility (US4, SC-R03G0606-004)

    /// The keyboard (Tab to the wheel, then → or ←; Escape for a sweep returned to 0) or accessibility (increment or
    /// decrement on the wheel's element; activate for a sweep returned to 0) transcript of a parity intent.
    static func nonTouch(_ spec: Spec, keyboard: Bool, viewport: Vec2) throws -> Rig {
        guard let intent = spec.intent else { throw FixtureError.missing("\(spec.name): no intent") }
        var rig: Rig = try Rig(level: try Self.level(spec.level), setup: try parseActions(spec.setup ?? []),
                               viewport: viewport)
        if keyboard {
            _ = try rig.tabTo(intent.wheel)
            #expect(rig.selection == "wheel \(intent.wheel)", "\(spec.name): Tab reaches wheel \(intent.wheel)")
            if intent.direction == 0 {
                _ = try rig.key(API.clearSelection)
            } else {
                _ = try rig.key(intent.direction > 0 ? API.turnPlus : API.turnMinus)
            }
        } else if intent.direction == 0 {
            _ = try rig.access(.activate, control: intent.wheel)
        } else {
            _ = try rig.access(intent.direction > 0 ? .increment : .decrement, control: intent.wheel)
        }
        return rig
    }

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var keyboard: Int = 0
        var assistive: Int = 0
        for spec in fixture.transcripts where Self.parityKinds.contains(spec.kind) {
            let touch: Run = try Self.run(spec, fixture: fixture)
            #expect(touch.sent == spec.expect.actions, "\(spec.name): touch actions")
            for mode in [true, false] {
                let rig: Rig = try Self.nonTouch(spec, keyboard: mode, viewport: viewport)
                let name: String = spec.name + (mode ? " keyboard" : " accessibility")
                let sent: [String] = Self.describe(rig.sent)
                let same: Bool = sent == touch.sent
                    && rig.play.state.movesSpent == touch.rig.play.state.movesSpent
                    && rig.play.state.fingerprint == touch.fingerprint
                #expect(sent == touch.sent, "\(name): \(sent)")
                #expect(rig.play.state.movesSpent == touch.rig.play.state.movesSpent, "\(name): moves")
                #expect(rig.play.state.fingerprint == touch.fingerprint, "\(name): fingerprint")
                #expect(rig.problems.isEmpty && rig.refusals.isEmpty, "\(name): one action, accepted")
                if same && mode { keyboard += 1 }
                if same && !mode { assistive += 1 }
            }
        }
        print("PROBE parity keyboard \(keyboard)/16 accessibility \(assistive)/16")
        #expect(keyboard == 16 && assistive == 16, "16 intents by keyboard and by accessibility")
    }

    @Test func keyTableAndCommands() throws {
        let table: [SceneKeyBinding<Key>] = API.bindings
        #expect(table.count == 14, "14 bindings")
        var seen: Set<String> = []
        var kinds: Set<String> = []
        for row in table {
            let key: String = "\(row.input) \(row.modifiers.rawValue)"
            #expect(!seen.contains(key), "unique key \(key)")
            seen.insert(key)
            kinds.insert(API.kindName(row.command))
        }
        #expect(kinds.count == 13, "13 command kinds: \(kinds.sorted())")
        let none: SceneKeyModifiers = []
        let rows: [(String, SceneKeyModifiers, Key)] = [
            (SceneKeyInput.upArrow, none, API.selectOutward), (SceneKeyInput.downArrow, none, API.selectInward),
            ("\t", none, API.nextFree), ("\t", [.shift], API.previousFree), ("p", none, API.nextPin),
            ("p", [.shift], API.previousPin), (SceneKeyInput.rightArrow, none, API.turnPlus),
            (SceneKeyInput.leftArrow, none, API.turnMinus), (SceneKeyInput.escape, none, API.clearSelection),
            ("z", [.command], API.undo), ("z", [.shift, .command], API.redo), ("r", [.command], API.restart),
            (" ", none, API.check), ("0", none, API.resetView),
        ]
        for (input, modifiers, wanted) in rows {
            let found: Key? = API.keyCommand(input: input, modifiers: modifiers)
            #expect(found == wanted, "\(input) \(modifiers.rawValue): \(String(describing: found))")
        }
        let unknown: [(String, SceneKeyModifiers)] = [("x", none), ("z", none), ("\t", [.command]), ("r", none),
                                                      ("0", [.shift])]
        for (input, modifiers) in unknown {
            #expect(API.keyCommand(input: input, modifiers: modifiers) == nil, "\(input) \(modifiers.rawValue)")
        }
        #expect(API.namedActions == Self.commonActions, "the four named actions")
        let named: [(String, Key)] = [("Undo", API.undo), ("Redo", API.redo), ("Restart", API.restart),
                                      ("Check", API.check)]
        for (name, wanted) in named { #expect(API.command(action: name) == wanted, "named action \(name)") }
        #expect(API.command(action: "Reset view") == nil && API.command(action: "undo") == nil, "other names")
        #expect(API.selectWheelFirst == Self.selectWheelFirst)
    }

    /// FR-R03G0606-007 on gl-041 (wheels fixed, free, geared on 2, free; S 7): ↑ and ↓ start at the innermost and
    /// outermost wheel and stop at the ends; Tab and ⇧Tab cycle the free wheels, P and ⇧P the pins, each selection
    /// reading its part; → with no wheel (or a pin) selected says "Select a wheel first"; → and ← on the fixed and
    /// geared wheels give their cue and text; ⌘Z, ⇧⌘Z, ⌘R and Space send undo, redo, restart and commit; Escape
    /// clears; 0 resets the view.
    @Test func keyboardCommands() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("gl-041")
        let start: LockOffsets = level.startOffsets
        let pins: Int = level.pins.count
        let sequences: [(Key, [String])] = [
            (API.selectOutward, ["wheel 0", "wheel 1", "wheel 2", "wheel 3", "wheel 3"]),
            (API.selectInward, ["wheel 3", "wheel 2", "wheel 1", "wheel 0", "wheel 0"]),
            (API.nextFree, ["wheel 1", "wheel 3", "wheel 1"]),
            (API.previousFree, ["wheel 3", "wheel 1", "wheel 3"]),
        ]
        for (command, wanted) in sequences {
            var rig: Rig = try Rig(level: level, viewport: viewport)
            var order: [String] = []
            var readings: Bool = true
            for _ in 0..<wanted.count {
                let output: Output = try rig.key(command)
                order.append(rig.selection)
                let parts: [Substring] = rig.selection.split(separator: " ")
                guard parts.count == 2, let wheel = Int(parts[1]) else { continue }
                if Self.spoken(API.feedback(output)) != [Self.wheelReading(level, wheel, offsets: start)] {
                    readings = false
                }
            }
            #expect(order == wanted, "\(API.kindName(command)): \(order)")
            #expect(readings, "\(API.kindName(command)): every selection reads its wheel")
        }
        var pinRig: Rig = try Rig(level: level, viewport: viewport)
        var pinOrder: [String] = []
        var pinWanted: [String] = []
        for pin in 0..<pins { pinWanted.append("pin \(pin)") }
        pinWanted.append("pin 0")
        for _ in 0..<pinWanted.count {
            let output: Output = try pinRig.key(API.nextPin)
            pinOrder.append(pinRig.selection)
            let parts: [Substring] = pinRig.selection.split(separator: " ")
            if parts.count == 2, let pin = Int(parts[1]) {
                #expect(Self.spoken(API.feedback(output)) == [Self.pinReading(level, pin, offsets: start)])
            }
        }
        #expect(pinOrder == pinWanted, "P cycles the pins: \(pinOrder)")
        var back: Rig = try Rig(level: level, viewport: viewport)
        _ = try back.key(API.previousPin)
        #expect(back.selection == "pin \(pins - 1)", "⇧P starts at the last pin")
        // No wheel selected, then a pin selected: → and ← say "Select a wheel first".
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let plain: Output = try rig.key(API.turnPlus)
        #expect(Self.spoken(API.feedback(plain)) == [Self.selectWheelFirst], "→ with nothing selected")
        _ = try rig.key(API.nextPin)
        let onPin: Output = try rig.key(API.turnMinus)
        #expect(Self.spoken(API.feedback(onPin)) == [Self.selectWheelFirst], "← with a pin selected")
        // The fixed and the geared wheel answer like a blocked drag.
        _ = try rig.key(API.clearSelection)
        _ = try rig.key(API.selectOutward)
        let fixed: Output = try rig.key(API.turnPlus)
        #expect(Self.cueNames(API.feedback(fixed)) == ["lockWheel"], "→ on the fixed wheel: the cue")
        #expect(Self.spoken(API.feedback(fixed)) == [Self.blockedText(level, 0)], "→ on the fixed wheel: the text")
        _ = try rig.key(API.selectOutward)
        _ = try rig.key(API.selectOutward)
        #expect(rig.selection == "wheel 2", "↑ reaches the geared wheel")
        let geared: Output = try rig.key(API.turnMinus)
        #expect(Self.cueNames(API.feedback(geared)) == [Self.blockedCue(level, 2)], "← on the geared wheel: the cue")
        #expect(Self.spoken(API.feedback(geared)) == [Self.blockedText(level, 2)], "← on the geared wheel: the text")
        #expect(rig.sent.isEmpty && rig.refusals.isEmpty, "no action so far")
        // A turn, then undo, redo, restart and commit.
        _ = try rig.key(API.nextFree)
        #expect(rig.selection == "wheel 1", "Tab from the geared wheel (not a free wheel) starts at the first")
        _ = try rig.key(API.turnPlus)
        _ = try rig.key(API.undo)
        _ = try rig.key(API.redo)
        _ = try rig.key(API.restart)
        _ = try rig.key(API.check)
        let wanted: [String] = ["turn wheel.1 +1 1", "undo 2", "redo 3", "restart 4", "commit 5"]
        #expect(Self.describe(rig.sent) == wanted, "the keys' actions: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty, "every action accepted")
        // Escape clears; 0 resets a moved view and reports no change at rest.
        _ = try rig.key(API.clearSelection)
        #expect(rig.selection == "none" && rig.pending == "none", "Escape clears the selection")
        var clock: Clock = Clock()
        let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
        _ = try Self.drag(&rig, from: empty, by: Vec2(90, 30), moves: 6, viewport: viewport, clock: &clock)
        #expect(rig.orbit.isMoved, "the drag moved the camera")
        let reset: Output = try rig.key(API.resetView)
        #expect(API.cameraChanged(reset) && !rig.orbit.isMoved, "0 resets the view")
        let again: Output = try rig.key(API.resetView)
        #expect(!API.cameraChanged(again), "0 at rest changes nothing")
    }

    /// On a solved and on a failed level, → on a free wheel announces the shared level-ended text and sends nothing.
    @Test func endedLevelKeysExplain() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let cases: [(String, String)] = [("gl-001-ended-sweep", SceneAnnouncements.levelEnded(failed: false)),
                                         ("gl-001-failed-sweep", SceneAnnouncements.levelEnded(failed: true))]
        for (name, wanted) in cases {
            var spec: Spec? = nil
            for candidate in fixture.transcripts where candidate.name == name { spec = candidate }
            guard let spec else {
                Issue.record("no transcript \(name)")
                continue
            }
            var rig: Rig = try Rig(level: try Self.level(spec.level), setup: try Self.parseActions(spec.setup ?? []),
                                   viewport: viewport)
            _ = try rig.key(API.nextFree)
            let output: Output = try rig.key(API.turnPlus)
            #expect(Self.spoken(API.feedback(output)) == [wanted], "\(name): \(Self.spoken(API.feedback(output)))")
            #expect(rig.sent.isEmpty, "\(name): nothing sent")
        }
        #expect(SceneAnnouncements.levelEnded(failed: false) == SceneAnnouncements.solved)
        #expect(SceneAnnouncements.levelEnded(failed: true) == SceneAnnouncements.outOfMoves)
    }

    /// Research D7 on gl-041: one adjustable element per wheel with the four named actions, one static element per
    /// pin (id 1000 + p), no own reset element; the elements cover the element pickables; increment, decrement,
    /// activate, the named actions and the container's reset view.
    @Test func accessibilityControls() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("gl-041")
        let start: LockOffsets = level.startOffsets
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let list: [ObjectControl] = API.controls(level: level, state: rig.play.state)
        let wheels: Int = level.wheels.count
        #expect(list.count == wheels + level.pins.count, "one element per wheel and pin")
        guard list.count == wheels + level.pins.count else { return }
        for wheel in 0..<wheels {
            let control: ObjectControl = list[wheel]
            #expect(control.id == wheel && control.label == Self.wheelLabel(wheel), "wheel \(wheel): id and label")
            #expect(control.value == Self.wheelValue(level, wheel, offsets: start), "wheel \(wheel): value")
            #expect(control.kind == .adjustable && control.actions == Self.commonActions, "wheel \(wheel): kind")
        }
        for pin in 0..<level.pins.count {
            let control: ObjectControl = list[wheels + pin]
            #expect(control.id == API.ids.pinElementBase + pin && control.label == Self.pinLabel(pin), "pin \(pin)")
            #expect(control.value == Self.pinValue(level, pin, offsets: start), "pin \(pin): value")
            #expect(control.kind == .staticElement && control.actions.isEmpty, "pin \(pin): a static element")
        }
        let other: Rig = try Rig(level: try Self.level("gl-021"), viewport: viewport)
        #expect(API.controls(level: level, state: other.play.state) == list, "another level's state: the start")
        let controls: SceneControls = try SceneControls(list)
        let elementPickables: [Pickable] = API.elementPickables(rig.snapshot, level: level)
        let coverage: ControlCoverage = controls.coverage(pickables: elementPickables)
        #expect(coverage.undescribed.isEmpty && coverage.orphans.isEmpty, "coverage \(coverage)")
        let vp: Mat4 = SceneTestGeometry.viewProjection(rig.camera, viewport)
        let elements: [SceneElement] = controls.elements(pickables: elementPickables, viewProjection: vp,
                                                         viewport: viewport)
        var framed: Int = 0
        for element in elements where element.frame.width > 0 && element.frame.height > 0 { framed += 1 }
        #expect(framed == list.count, "every element has a frame: \(framed)/\(list.count)")
        // Increment on the free wheel turns it; the fixed and the geared wheel answer; a pin reads.
        _ = try rig.access(.increment, control: 1)
        #expect(Self.describe(rig.sent) == ["turn wheel.1 +1 1"] && rig.selection == "wheel 1", "increment")
        let fixed: Output = try rig.access(.decrement, control: 0)
        #expect(Self.cueNames(API.feedback(fixed)) == ["lockWheel"], "decrement on the fixed wheel: the cue")
        #expect(Self.spoken(API.feedback(fixed)) == [Self.blockedText(level, 0)], "the fixed wheel's text")
        let geared: Output = try rig.access(.increment, control: 2)
        #expect(Self.cueNames(API.feedback(geared)) == [Self.blockedCue(level, 2)], "the geared wheel's cue")
        #expect(Self.spoken(API.feedback(geared)) == [Self.blockedText(level, 2)], "the geared wheel's text")
        let read: Output = try rig.access(.activate, control: API.ids.pinElementBase)
        #expect(rig.selection == "pin 0", "activate selects pin 0")
        #expect(Self.spoken(API.feedback(read)) == [Self.pinReading(level, 0, offsets: rig.play.state.offsets)],
                "activate reads pin 0")
        _ = try rig.access(.named("Undo"), control: 1)
        _ = try rig.access(.named("Redo"), control: 1)
        _ = try rig.access(.named("Restart"), control: 1)
        _ = try rig.access(.named("Check"), control: 1)
        var ignored: [Output] = []
        ignored.append(try rig.access(.named("Bogus"), control: 1))
        ignored.append(try rig.access(.activate, control: API.ids.pinElementBase - 1))
        ignored.append(try rig.access(.increment, control: API.ids.pinElementBase))
        let wanted: [String] = ["turn wheel.1 +1 1", "undo 2", "redo 3", "restart 4", "commit 5"]
        #expect(Self.describe(rig.sent) == wanted, "the named actions: \(Self.describe(rig.sent))")
        #expect(Self.heard(ignored).isEmpty && Self.cues(ignored).isEmpty, "other actions and ids do nothing")
        var clock: Clock = Clock()
        let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
        _ = try Self.drag(&rig, from: empty, by: Vec2(90, 30), moves: 6, viewport: viewport, clock: &clock)
        let reset: Output = try rig.access(.resetView, control: -1)
        #expect(API.cameraChanged(reset) && !rig.orbit.isMoved, "the container's reset view")
    }

    /// A touch carrying another level's snapshot or state clears the selection and the pending turn; a twist cut
    /// off that way sends nothing on release.
    @Test func snapshotOfAnotherLevelClearsSelection() throws {
        let viewport: Vec2 = try Self.landscape()
        let other: Rig = try Rig(level: try Self.level("gl-021"), viewport: viewport)
        var rig: Rig = try Rig(level: try Self.level("gl-001"), viewport: viewport)
        var clock: Clock = Clock()
        _ = try rig.key(API.nextFree)
        #expect(rig.selection == "wheel 1", "Tab selects wheel 1")
        let spot: Vec2 = try Self.point(rig, "wheel 1", viewport: viewport)
        let out: Output = try rig.foreign(Self.event(1, .began, spot, &clock, gap: 1.0), viewport: viewport,
                                          snapshot: other.snapshot, state: other.play.state)
        #expect(rig.selection == "none" && API.outputSelection(out) == "none", "the selection is cleared")
        _ = try rig.pointer(Self.event(1, .ended, spot, &clock), viewport: viewport)
        #expect(rig.sent.isEmpty, "nothing sent")
        var twisting: Rig = try Rig(level: try Self.level("gl-001"), viewport: viewport)
        _ = try Self.twist(&twisting, wheel: 1, turn: Double.pi / 2, moves: 18, viewport: viewport, clock: &clock,
                           lift: false)
        #expect(twisting.pending == "1 1", "a quarter turn is pending: \(twisting.pending)")
        _ = try twisting.foreign(Self.event(1, .moved, spot, &clock), viewport: viewport, snapshot: other.snapshot,
                                 state: other.play.state)
        #expect(twisting.pending == "none" && twisting.selection == "none", "the twist is cleared")
        _ = try twisting.pointer(Self.event(1, .ended, spot, &clock), viewport: viewport)
        #expect(twisting.sent.isEmpty, "the release sends nothing")
    }

    // MARK: T-R03G0606-024 — refusals and announcements (US5, SC-R03G0606-005)

    /// The 10 refusal transcripts (one per `LockRejectReason`, levelEnded twice) and the blocked fixed and geared
    /// keys of gl-061: the rules' cue first, then the text; the state and the selection stay.
    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var reasons: Set<String> = []
        var cases: Int = 0
        for spec in fixture.transcripts where spec.kind == "refusal" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.count == 1, "\(spec.name): one refusal")
            for refusal in run.rig.refusals {
                reasons.insert(refusal.rejection.reason.rawValue)
                #expect(refusal.feedback.first == .cue(refusal.rejection.cue), "\(spec.name): the cue comes first")
                if refusal.rejection.reason == .staleTick {
                    #expect(refusal.feedback == [.cue(.none)], "\(spec.name): a stale tick says nothing")
                }
            }
            cases += 1
        }
        #expect(reasons == Self.allReasons, "every reason refused: \(reasons.sorted())")
        // The blocked keys of gl-061 (wheels fixed, free, fixed, free, geared on 4).
        let level: Level = try Self.level("gl-061")
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let before: String = rig.play.state.fingerprint
        for _ in 0..<3 { _ = try rig.key(API.selectOutward) }
        let fixed: Output = try rig.key(API.turnPlus)
        #expect(Self.cueNames(API.feedback(fixed)) == ["lockWheel"], "gl-061 wheel 3: the cue")
        #expect(Self.spoken(API.feedback(fixed)) == ["Wheel 3 is fixed"], "gl-061 wheel 3: the text")
        cases += 1
        for _ in 0..<2 { _ = try rig.key(API.selectOutward) }
        let geared: Output = try rig.key(API.turnMinus)
        #expect(Self.cueNames(API.feedback(geared)) == ["showDriver 3"], "gl-061 wheel 5: the cue")
        #expect(Self.spoken(API.feedback(geared)) == ["Wheel 5 follows wheel 4 \u{2014} turn wheel 4"],
                "gl-061 wheel 5: the text")
        cases += 1
        #expect(rig.sent.isEmpty && rig.play.state.fingerprint == before, "gl-061: nothing changed")
        #expect(cases == 12, "the 10 transcripts and the 2 blocked keys (11 cases, levelEnded twice)")
        // A refused action keeps the selection.
        var kept: Rig = try Rig(level: try Self.level("gl-001"), viewport: viewport)
        _ = try kept.key(API.nextFree)
        try kept.forge(.turn(wheel: 1, direction: 2, control: Self.wheelControl(1), tick: 1))
        #expect(kept.refusals.count == 1 && kept.selection == "wheel 1", "the selection stays after a refusal")
    }

    /// The fixed refusal and commit texts of the spec's clarifications, and the order of the refusal feedback.
    @Test func refusalAndCommitTexts() throws {
        let level: Level = try Self.level("gl-041")
        let playing: State = Self.state(level, offsets: level.startOffsets)
        let geared: String = "Wheel 3 follows wheel 2 \u{2014} turn wheel 2"
        let table: [(LockRejectReason, Int?, String?)] = [
            (.levelEnded, 1, SceneAnnouncements.levelEnded(failed: false)), (.staleTick, 1, nil),
            (.unknownControl, 1, SceneAnnouncements.notPossible), (.fixedWheel, 0, "Wheel 1 is fixed"),
            (.fixedWheel, nil, SceneAnnouncements.notPossible), (.gearedWheel, 2, geared),
            (.gearedWheel, 1, SceneAnnouncements.notPossible), (.badDirection, 1, SceneAnnouncements.notPossible),
            (.budgetExhausted, 1, SceneAnnouncements.noMovesLeft),
            (.nothingToUndo, nil, SceneAnnouncements.nothingToUndo),
            (.nothingToRedo, nil, SceneAnnouncements.nothingToRedo),
        ]
        for (reason, wheel, wanted) in table {
            let found: String? = API.refusalText(reason, wheel: wheel, level: level, state: playing)
            #expect(found == wanted, "\(reason.rawValue) wheel \(String(describing: wheel))")
        }
        let failed: State = State(levelFingerprint: level.fingerprint, offsets: level.startOffsets, movesSpent: 7,
                                  lastTick: 7, status: .failed(.noMovesLeft))
        #expect(API.refusalText(.levelEnded, wheel: nil, level: level, state: failed)
                == SceneAnnouncements.outOfMoves, "levelEnded on a failed level")
        let statuses: [(LockStatus, String?)] = [
            (.playing, nil), (.solved, SceneAnnouncements.solved),
            (.blocked(.pinUnmet(seam: 1, spoke: 2)), "Not open yet \u{2014} the pin at seam 2, spoke 3 differs"),
            (.blocked(.conflict(seam: 0, spoke: 4)),
             "Not open yet \u{2014} seam 1, spoke 5 shows one hue on both sides"),
            (.failed(.noMovesLeft), SceneAnnouncements.outOfMoves),
            (.failed(.impossible), SceneAnnouncements.outOfMoves),
        ]
        for (status, wanted) in statuses {
            #expect(API.commitText(status) == wanted, "commit text of \(status)")
        }
        let rig: Rig = try Rig(level: level, viewport: try Self.landscape())
        let turn: Action = .turn(wheel: 0, direction: 1, control: Self.wheelControl(0), tick: 1)
        let refusedFixed: ActionRejected = ActionRejected(reason: .fixedWheel, cue: .lockWheel)
        let fixedAnswer: [Feedback] = API.rejected(rig.interaction, refusedFixed, action: turn, state: playing)
        #expect(fixedAnswer == [.cue(.lockWheel), .announce("Wheel 1 is fixed")], "the cue, then the text")
        let undo: Action = .undo(control: "undo", tick: 1)
        let undoAnswer: [Feedback] = API.rejected(rig.interaction, refusedFixed, action: undo, state: playing)
        #expect(undoAnswer == [.cue(.lockWheel), .announce(SceneAnnouncements.notPossible)], "no wheel: not possible")
        let stale: [Feedback] = API.rejected(rig.interaction, ActionRejected(reason: .staleTick, cue: .none),
                                             action: turn, state: playing)
        #expect(stale == [.cue(.none)], "a stale tick: the none cue only")
    }

    /// The texts after accepted actions on gl-041: a turn reads the turned wheel, undo and redo read the selected
    /// wheel or pin, restart with nothing selected says nothing, a commit says its status's text.
    @Test func acceptedTexts() throws {
        let level: Level = try Self.level("gl-041")
        var rig: Rig = try Rig(level: level, viewport: try Self.landscape())
        _ = try rig.key(API.nextFree)
        _ = try rig.key(API.turnPlus)
        #expect(Self.spoken(rig.feedback).last == Self.wheelReading(level, 1, offsets: rig.play.state.offsets),
                "a turn reads the turned wheel")
        _ = try rig.key(API.undo)
        #expect(Self.spoken(rig.feedback).last == Self.wheelReading(level, 1, offsets: rig.play.state.offsets),
                "undo reads the selected wheel")
        _ = try rig.key(API.nextPin)
        _ = try rig.key(API.redo)
        #expect(Self.spoken(rig.feedback).last == Self.pinReading(level, 0, offsets: rig.play.state.offsets),
                "redo reads the selected pin")
        _ = try rig.key(API.clearSelection)
        let before: Int = Self.spoken(rig.feedback).count
        _ = try rig.key(API.restart)
        #expect(Self.spoken(rig.feedback).count == before, "restart with nothing selected says nothing")
        _ = try rig.key(API.check)
        let text: String? = API.commitText(rig.play.state.status)
        if let text {
            #expect(Self.spoken(rig.feedback).last == text, "the commit's status text")
        } else {
            #expect(Self.spoken(rig.feedback).count == before, "a commit while playing says nothing")
        }
        #expect(Self.describe(rig.sent) == ["turn wheel.1 +1 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every action accepted")
    }

    /// Forged shared-flow outputs (the internal entry): a pending count beyond ±1 or on a wheel that is not free
    /// changes nothing, a commit beyond ±1, of 0 or on a wheel that is not free sends nothing, two commits send one
    /// action, a select outside the level does nothing, a twist start selects without reading.
    @Test func forgedFlowEventsSendNothing() throws {
        let level: Level = try Self.level("gl-041")
        let rig: Rig = try Rig(level: level, viewport: try Self.landscape())
        let state: State = rig.play.state
        var interaction: Interaction = rig.interaction
        let quiet: [[TwistGestureEvent<LockControl>]] = [
            [.pending(.wheel(1), 2)], [.pending(.wheel(0), 1)], [.pending(.wheel(2), -1)],
            [.commit(.wheel(0), 1)], [.commit(.wheel(2), -1)], [.commit(.wheel(1), 2)], [.commit(.wheel(1), 0)],
            [.select(.wheel(9))], [.select(.pin(level.pins.count))], [.blocked(.wheel(1))],
        ]
        for events in quiet {
            let out: Output = API.applyFlow(&interaction, events, state: state, tick: 5)
            #expect(API.actions(out).isEmpty && API.feedback(out).isEmpty, "\(events): nothing")
            #expect(API.selection(interaction) == "none" && API.pending(interaction) == "none", "\(events): no state")
        }
        let start: Output = API.applyFlow(&interaction, [.select(.wheel(1)), .pending(.wheel(1), 1)], state: state,
                                          tick: 5)
        #expect(API.feedback(start).isEmpty && API.selection(interaction) == "wheel 1", "a twist start selects")
        #expect(API.pending(interaction) == "1 1", "and the turn is pending")
        let commits: Output = API.applyFlow(&interaction, [.commit(.wheel(1), 1), .commit(.wheel(1), -1)],
                                            state: state, tick: 5)
        #expect(Self.describe(API.actions(commits)) == ["turn wheel.1 +1 5"], "one action per output")
        #expect(API.pending(interaction) == "none", "the commit ends the pending turn")
        let pin: Output = API.applyFlow(&interaction, [.select(.pin(0))], state: state, tick: 5)
        #expect(Self.spoken(API.feedback(pin)) == [Self.pinReading(level, 0, offsets: state.offsets)], "a pin tap")
        let blocked: Output = API.applyFlow(&interaction, [.blocked(.wheel(0))], state: state, tick: 5)
        #expect(Self.cueNames(API.feedback(blocked)) == ["lockWheel"], "a blocked fixed wheel")
    }

    // MARK: T-R03G0606-026 — replay determinism and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.outcome == second.outcome, "\(spec.name): the same outputs twice")
            let played: [Action] = first.setup + first.rig.sent
            let digest: String = GradientLocksmithReplay.digest(first.level, actions: played)
            let expected: [Action] = first.setup + (try Self.parseActions(spec.expect.actions))
            #expect(digest == GradientLocksmithReplay.digest(first.level, actions: expected),
                    "\(spec.name): the replay digest of the expected actions")
            lines += "\(spec.name) \(first.fingerprint) \(digest)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE interaction-digest \(hex)")
        #expect(hex.count == 64)
        if hex != Self.pinnedInteractionDigest {
            print("PROBE interaction-digest mismatch: pinned \(Self.pinnedInteractionDigest), computed \(hex)")
        }
        #expect(hex == Self.pinnedInteractionDigest, "pinned interaction digest (computed \(hex))")
    }

    // MARK: R03-G17-06 T-R03G1706-018 — a command ends a sweep

    /// Plays every step of fixture transcript `name` but its last on `rig` and returns that last step, the finger's
    /// release. An unknown name, another last step or an action before the release throws, so no caller passes by
    /// accident.
    static func holdSweep(_ name: String, rig: inout Rig, driver: inout Driver, fixture: Fixture) throws -> Step {
        var found: Spec? = nil
        for spec in fixture.transcripts where spec.name == name { found = spec }
        guard let spec = found, let release = spec.steps.last, release.op == "pointer", release.phase == "ended" else {
            throw FixtureError.missing("\(name): a transcript that ends with a release")
        }
        for index in 0..<(spec.steps.count - 1) {
            for output in try perform(spec.steps[index], rig: &rig, driver: &driver) {
                guard API.actions(output).isEmpty else {
                    throw FixtureError.missing("\(name): step \(index) sent an action before the release")
                }
            }
        }
        return release
    }

    /// Undo while a finger holds a sweep at +1: the undo is the only action, nothing stays pending, the release costs
    /// no move and the next sweep acts again.
    @Test func undoDuringASweepSendsNoTurnOnRelease() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var rig: Rig = try Rig(level: try Self.level("gl-001"), viewport: viewport)
        var driver: Driver = Driver(viewport: viewport)
        // One accepted turn, so the undo has something to take back.
        let first: Step = try Self.holdSweep("gl-001-sweep-minus", rig: &rig, driver: &driver, fixture: fixture)
        _ = try Self.perform(first, rig: &rig, driver: &driver)
        try #require(Self.describe(rig.sent) == ["turn wheel.1 -1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second sweep, held at +1.
        let release: Step = try Self.holdSweep("gl-001-sweep-plus", rig: &rig, driver: &driver, fixture: fixture)
        try #require(rig.pending == "1 1", "the sweep is held at +1: \(rig.pending)")
        let undo: Output = try rig.key(API.undo)
        #expect(Self.describe(API.actions(undo)) == ["undo 2"], "the undo is the only action")
        #expect(rig.pending == "none", "nothing is pending after the undo: \(rig.pending)")
        try #require(rig.refusals.isEmpty, "the undo was accepted")
        let after: String = rig.play.state.fingerprint
        var late: [String] = []
        for output in try Self.perform(release, rig: &rig, driver: &driver) {
            late += Self.describe(API.actions(output))
        }
        #expect(late.isEmpty, "the release after an undo sends no turn: \(late)")
        #expect(rig.play.state.fingerprint == after, "the release changes nothing in the play")
        #expect(rig.pending == "none", "nothing is pending after the release: \(rig.pending)")
        // The next touch turns again.
        let again: Step = try Self.holdSweep("gl-001-sweep-plus", rig: &rig, driver: &driver, fixture: fixture)
        #expect(rig.pending == "1 1", "the next sweep is pending: \(rig.pending)")
        _ = try Self.perform(again, rig: &rig, driver: &driver)
        #expect(Self.describe(rig.sent) == ["turn wheel.1 -1 1", "undo 2", "turn wheel.1 +1 3"],
                "the next sweep acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
        #expect(driver.failures.isEmpty, "\(driver.failures)")
    }
}
