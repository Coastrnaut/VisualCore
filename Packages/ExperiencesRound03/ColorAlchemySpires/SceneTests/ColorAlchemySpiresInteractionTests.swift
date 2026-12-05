// ColorAlchemySpiresInteractionTests — feature R03-G05-06 T-R03G0506-013, 015, 017, 018, 019, 021, 023 and 025
// (agent E) (FR-R03G0506-001 … 011; SC-R03G0506-001 … 006; spec US1 … US5, Edge Cases and Counterexamples 1 … 3;
// research D2 … D7, D10, D11; data-model.md; contracts/interaction.md §ColorAlchemySpiresScene; plan.md Analysis
// amendments A1 and A3). Host tests of the pure Color Alchemy Spires input controller, modelled on
// HarmonicArchipelagoInteractionTests (R03-G04-06).
//
// The transcripts are defined in Fixtures/interaction-transcripts.json (schema 1, sorted keys): per transcript a
// name, a kind (carry, lift, tap, cancel — the 16 touch intents of SC-001 —, edge or refusal), a level, optional setup
// actions applied to the play first, the parity intent (cell, kind or lift) and a list of steps: `down`, `move`, `up`,
// `pointerCancel` and `tap` (pointer 1 unless `id` says otherwise), `cancel` (the system cancel), `viewport`, `key`,
// `tabTo`, `access` and `forge` (an action no input produced). A step may check the preview ("none", "place c k" or
// "lift c"), the carry ("none" or "<source> -> <drop|none>"), the armed kind (−1: none) after it. The expected actions
// ("place c k t", "lift c t", "undo t", "redo t", "restart t", "commit t"), the moves spent, the refusals ("<reason>
// <cue>") and their announcements, and for pointer-only transcripts every announcement and cue of the run. The
// expected final fingerprint is not stored: it is the fingerprint of a fresh `ColorAlchemySpiresPlay` that applies the
// setup and the expected actions (independent of the controller), and the transcript's replay digest is
// `ColorAlchemySpiresReplay.digest(_:actions:)` of the same list (analysis A3).
//
// Pointer locations are computed, never stored: the fixture names a part ("cell c", "slot k", "beam b"), "empty" or
// "here" (the pointer's last point) plus an optional offset in points. A named part resolves to the projected centroid
// of one of its triangles (nearest first to the part's top centre, a slot's pad centre or a beam's mid point) that an
// independent brute force names as that part by a surface hit: a ray against every part's triangles, nearest in depth
// (ties within 1e-9 · max(1, t): the lower id), cell c → c, beam b → 100 + b, tray → 200 split into slot k by the hit's
// world x (argmin |x − (k − (K − 1) ÷ 2) · 0.90|, ties to the lower k); without a surface hit, the plinth, beam or
// tray whose projected triangles come nearest within 22 points (the world point of the nearest triangle point gives
// the slot). "empty" is the first point of a coarse scan the brute force names empty. Every resolved part point is
// also picked by the controller's `ColorAlchemySpiresPicking.pick`, and a disagreement fails the transcript. Points
// are projected with the controller's camera into the transcript's viewport, 844 × 390 (landscape: the authored view
// equals the compiler's camera there, so the R03-G05-04 stills camera is the first view; the reset test also runs at a
// portrait 390 × 844, analysis A1).
//
// The harness plays the presenter: it applies every returned action to `ColorAlchemySpiresPlay` at a tick that starts
// after the setup's last tick and grows by 1 per sent action, recompiles the snapshot (tier 0, `SpireSceneCache`) when
// the stacks change, and reports refusals with `rejected(_:action:state:)`. Taps start 1 s after the previous event
// (no accidental double tap); moves are 0.02 s apart. `time(now:)` is never called.
//
// Checked: the 16 touch intents give exactly their actions, only on release, with the preview equal to
// `ColorAlchemySpiresField.apply` of the drop under the finger (nil over the tray, a beam, empty space, a full plinth,
// a rock or a fixed spire) and the moves and fingerprint of the independent replay; a carry passing over cell A and
// released over B places on B (counterexample 2); a second finger, a system cancel and a cancelled pointer discard the
// carry; a viewport change mid-carry places once; a snapshot of another level clears selection, armed kind and carry;
// a lift carry released over its own plinth or elsewhere sends nothing (counterexample 3); drags from an empty plinth,
// a rock, a beam, a fixed spire (lockSpire, once) and an empty slot (flashTray, once) orbit; tap rules (armed until the
// count reaches 0, second tap, Escape and empty space disarm, the lift tap); picking agrees with the brute force on
// an 8 × 8 lattice of cas-021, cas-041 and cas-081 (`PROBE picking <level> <agree>/64`) and touches on rocks, beams and
// empty space never act; a beam in front of a plinth picks the beam (counterexample 1); a touch 15 points off a
// plinth's silhouette picks it; beam and plinth readings (research D11) equal the judgement; camera limits under
// ±2,000-point drags and pinches of 0.2 and 5.0, the exact reset; keyboard and accessibility parity for the 16 intents
// (`PROBE parity keyboard <n>/16 accessibility <m>/16`); the key table (22 bindings, 14 kinds) and `controls(…)`;
// 12 refusals, one per `SpireRejectReason`; every transcript replayed twice and hashed into
// `PROBE interaction-digest <hex>` (fails while the pin is "RECORD").
//
// API (contracts/interaction.md, read against agent D's drafts of 2026-12-05). Every call goes through `API` below,
// so the lead aligns names in one place. Behaviour these tests rely on:
//   - `SpireKeyCommand.move(dx:dy:)` (right arrow (1, 0), down arrow (0, 1) = next row; an arrow with nothing selected
//     selects cell 0; no wrap), `.arm(digit)` with the digit 1 … 6 (kind = digit − 1; a digit above K does nothing; a
//     kind with none left is armed anyway, so Return reaches the rules and gets `trayEmpty`), Tab/⇧Tab from nothing
//     the first/last plinth, B/⇧B from no beam beam 0/the last (wrapping), Delete "\u{8}", Escape disarms first and
//     then clears the selection. The fixture writes "arm k" with the 0-based kind; `API.arm` adds 1.
//   - Readings: a tap on a cell with nothing armed, Tab, an arrow or B announces "<label>: <value>"; values are groups
//     joined by "; " ("kind a, kind b" or "empty", then "n free" for a plinth, then "clashes with row r column c at
//     level h" per conflict); a rock's value is "empty"; a plinth element's value gains "; to place: kind k" while a
//     kind is armed; tray value "n left" then ", armed"; beam value "arrives hue a, needs hue t, holds|differs".
//   - Elements: plinths `.adjustable` with "Lift top disc" (when it holds discs) then Undo, Redo, Restart, Check;
//     rocks, fixed spires and beams `.staticElement` and tray kinds `.button`, each with the four common actions.
//     Increment with nothing armed arms the first kind with discs left, then cycles in kind order.
//   - `rejected` gives the cue first (also cue none) then the text; `staleTick` announces nothing; a level-ended
//     refusal announces `levelEndedText(status)`. `SpireInputError.setting` names "touchRadius" and "highlightGain".
//   - The armed kind is disarmed at the next input after its count fell to 0.
// Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import ColorAlchemySpiresCore
@testable import ColorAlchemySpiresScene

@Suite struct ColorAlchemySpiresInteractionTests {
    typealias Compiler = ColorAlchemySpiresSceneCompiler
    typealias Level = ColorAlchemySpiresLevel
    typealias Snapshot = SpireSceneSnapshot
    typealias Action = ColorAlchemySpiresAction
    typealias State = ColorAlchemySpiresState
    typealias Play = ColorAlchemySpiresPlay
    typealias Interaction = ColorAlchemySpiresInteraction
    typealias Output = SpireInteractionOutput
    typealias Feedback = SpireFeedback
    typealias Key = SpireKeyCommand
    typealias Pick = SpirePick
    typealias Entry = SpireCurriculumEntry
    typealias Field = ColorAlchemySpiresField

    /// The pinned interaction digest (T-R03G0506-025: the lead pins it after two agreeing host runs).
    static let pinnedInteractionDigest: String = "3fdf601906bcd034f621172ebd7c26224def89a75b82092504911c30be341ffc"
    /// The shared picker's minimum touch radius, points.
    static let touchRadius: Double = 22
    /// The tray slot pitch of R03-G05-04, world units.
    static let traySpacing: Double = 0.90
    /// The levels of the transcripts, the readings and the controls.
    static let transcriptLevels: [String] = ["cas-001", "cas-021", "cas-041", "cas-081"]
    /// The levels of the picking lattice.
    static let pickingLevels: [String] = ["cas-021", "cas-041", "cas-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a resolved point keeps from the viewport edge, points.
    static let edgeMargin: Double = 20
    /// The most candidate points tried per part.
    static let candidateLimit: Int = 400
    /// The named actions of every element (research D7).
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The plinth custom action of a lift.
    static let liftAction: String = "Lift top disc"
    /// The input settings' reason code.
    static let inputReasonCode: String = "r3-g05.input"
    /// The fixture's transcript kinds.
    static let parityKinds: Set<String> = ["carry", "lift", "tap", "cancel"]
    static let allKinds: Set<String> = parityKinds.union(["edge", "refusal"])
    /// Every refusal reason (SC-R03G0506-005).
    static let allReasons: Set<String> = ["levelEnded", "staleTick", "unknownControl", "rock", "fixedSpire",
                                          "unknownKind", "trayEmpty", "stackFull", "stackEmpty", "budgetExhausted",
                                          "nothingToUndo", "nothingToRedo"]

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Assumed API (one place for every call of agent D's pure layer)

    /// Every call of an assumed signature; the lead aligns the names here.
    enum API {
        static func interaction(level: Level, snapshot: Snapshot) -> Interaction {
            ColorAlchemySpiresInteraction(level: level, snapshot: snapshot)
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

        static func reframe(_ interaction: inout Interaction, viewport: Vec2) {
            interaction.reframe(viewport: viewport)
        }

        static func rejected(_ interaction: Interaction, _ rejection: ActionRejected, action: Action,
                             state: State) -> Output {
            interaction.rejected(rejection, action: action, state: state)
        }

        static func preview(_ interaction: Interaction, _ state: State) -> SpireStacks? {
            interaction.previewStacks(state)
        }

        static func camera(_ interaction: Interaction) -> OrbitCamera {
            interaction.camera
        }

        static func orbit(_ interaction: Interaction) -> BoundedOrbit {
            interaction.orbit
        }

        static func armed(_ interaction: Interaction) -> Int? {
            interaction.armed
        }

        /// The selection as text: "cell c", "beam b" or "none" (0-based).
        static func selection(_ interaction: Interaction) -> String {
            describe(selection: interaction.selection)
        }

        static func describe(selection: SpireSelection?) -> String {
            guard let selection else { return "none" }
            switch selection {
            case .cell(let cell): return "cell \(cell)"
            case .beam(let beam): return "beam \(beam)"
            }
        }

        /// The carry as text: "<source> -> <drop|none>" or "none".
        static func carry(_ interaction: Interaction) -> String {
            guard let carry = interaction.carry else { return "none" }
            return describe(source: carry.source) + " -> " + describe(drop: carry.hover)
        }

        static func describe(source: SpireSource) -> String {
            switch source {
            case .tray(let kind): return "tray \(kind)"
            case .plinth(let cell): return "plinth \(cell)"
            case .cell(let cell): return "cell \(cell)"
            case .beam(let beam): return "beam \(beam)"
            }
        }

        static func describe(drop: SpireDrop?) -> String {
            guard let drop else { return "none" }
            switch drop {
            case .cell(let cell): return "cell \(cell)"
            case .tray: return "tray"
            }
        }

        static func describe(target: CarryTarget<SpireSource>) -> String {
            switch target {
            case .source(let source): return "source " + describe(source: source)
            case .blockedSource(let source): return "blocked " + describe(source: source)
            case .selectable(let source): return "selectable " + describe(source: source)
            case .blocker: return "blocker"
            case .empty: return "empty"
            }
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

        static func outputArmed(_ output: Output) -> Int? {
            output.armed
        }

        static func outputCarry(_ output: Output) -> String {
            guard let carry = output.carry else { return "none" }
            return describe(source: carry.source) + " -> " + describe(drop: carry.hover)
        }

        /// A feedback item as text: "cue <cue> <cell|-> <kind|->" or "announce <text>".
        static func text(_ item: Feedback) -> String {
            switch item {
            case .cue(let cue, let cell, let kind):
                let c: String = cell.map { (value: Int) -> String in String(value) } ?? "-"
                let k: String = kind.map { (value: Int) -> String in String(value) } ?? "-"
                return "cue \(cue.rawValue) \(c) \(k)"
            case .announce(let text):
                return "announce " + text
            }
        }

        static func pickables(_ snapshot: Snapshot) -> [Pickable] {
            ColorAlchemySpiresPicking.pickables(snapshot)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level) -> Pick {
            ColorAlchemySpiresPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                           level: level, touchRadius: ColorAlchemySpiresInteractionTests.touchRadius)
        }

        static func slot(atWorldX x: Double, kinds: Int) -> Int {
            ColorAlchemySpiresPicking.slot(atWorldX: x, kinds: kinds)
        }

        static func source(_ pick: Pick, level: Level, state: State) -> String {
            describe(target: ColorAlchemySpiresPicking.source(pick, level: level, state: state))
        }

        static func drop(_ pick: Pick, from source: SpireSource) -> String {
            describe(drop: ColorAlchemySpiresPicking.drop(pick, from: source))
        }

        static var ids: (beamBase: Int, tray: Int, trayElementBase: Int) {
            (ColorAlchemySpiresPicking.beamBase, ColorAlchemySpiresPicking.trayID,
             ColorAlchemySpiresPicking.trayElementBase)
        }

        static var bindings: [SceneKeyBinding<Key>] {
            ColorAlchemySpiresInputMap.bindings
        }

        static func keyCommand(input: String, modifiers: SceneKeyModifiers) -> Key? {
            ColorAlchemySpiresInputMap.command(input: input, modifiers: modifiers)
        }

        static func controls(level: Level, state: State, armed: Int?) -> [ObjectControl] {
            ColorAlchemySpiresInputMap.controls(level: level, state: state, armed: armed)
        }

        static func cellLabel(_ cell: Int, level: Level) -> String {
            ColorAlchemySpiresInputMap.cellLabel(cell, level: level)
        }

        static func cellValue(_ cell: Int, level: Level, state: State) -> String {
            ColorAlchemySpiresInputMap.cellValue(cell, level: level, state: state)
        }

        static func cellReading(_ cell: Int, level: Level, stacks: SpireStacks) -> String {
            ColorAlchemySpiresInputMap.cellReading(cell, level: level, stacks: stacks)
        }

        static func beamReading(_ beam: Int, level: Level, stacks: SpireStacks) -> String {
            ColorAlchemySpiresInputMap.beamReading(beam, level: level, stacks: stacks)
        }

        static func kindValue(_ kind: Int, level: Level, state: State, armed: Int?) -> String {
            ColorAlchemySpiresInputMap.kindValue(kind, level: level, state: state, armed: armed)
        }

        static func beamLabel(_ beam: Int, level: Level) -> String {
            ColorAlchemySpiresInputMap.beamLabel(beam, level: level)
        }

        static func beamState(_ beam: Int, level: Level, stacks: SpireStacks) -> String {
            ColorAlchemySpiresInputMap.beamState(beam, level: level, stacks: stacks)
        }

        static func kindLabel(_ kind: Int, level: Level) -> String {
            ColorAlchemySpiresInputMap.kindLabel(kind, level: level)
        }

        static func refusalText(_ reason: SpireRejectReason, cell: Int?, kind: Int?, level: Level) -> String? {
            ColorAlchemySpiresInputMap.refusalText(reason, cell: cell, kind: kind, level: level)
        }

        static func levelEndedText(_ status: SpireStatus) -> String {
            ColorAlchemySpiresInputMap.levelEndedText(status)
        }

        static func standardSettings() -> (touchRadius: Double, highlightGain: Double) {
            let standard: SpireInputSettings = SpireInputSettings.standard
            return (standard.touchRadius, standard.highlightGain)
        }

        /// nil when the settings are accepted, else "<name> <reason code>".
        static func settingsRefusal(_ touchRadius: Double, _ highlightGain: Double) -> String? {
            do {
                _ = try SpireInputSettings(touchRadius: touchRadius, highlightGain: highlightGain)
                return nil
            } catch {
                switch error {
                case .setting(let name, _): return name + " " + error.reasonCode
                }
            }
        }

        static func move(_ dx: Int, _ dy: Int) -> Key { .move(dx: dx, dy: dy) }
        /// The digit command arming the 0-based `kind` (digit kind + 1).
        static func arm(_ kind: Int) -> Key { .arm(kind + 1) }
        static let nextPlinth: Key = .nextPlinth
        static let previousPlinth: Key = .previousPlinth
        static let nextBeam: Key = .nextBeam
        static let previousBeam: Key = .previousBeam
        static let place: Key = .place
        static let lift: Key = .lift
        static let clear: Key = .clear
        static let undo: Key = .undo
        static let redo: Key = .redo
        static let restart: Key = .restart
        static let check: Key = .check
        static let resetView: Key = .resetView

        /// The case name of a command (payloads dropped), for counting kinds.
        static func kindName(_ key: Key) -> String {
            switch key {
            case .move: return "move"
            case .nextPlinth: return "nextPlinth"
            case .previousPlinth: return "previousPlinth"
            case .nextBeam: return "nextBeam"
            case .previousBeam: return "previousBeam"
            case .arm: return "arm"
            case .place: return "place"
            case .lift: return "lift"
            case .clear: return "clear"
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
        let transcripts: [Spec]
    }

    /// One transcript definition.
    struct Spec: Decodable, Sendable {
        let name: String
        let kind: String
        let level: String
        /// Actions applied to the play before the controller is built ("place c k t", …).
        let setup: [String]?
        /// The intent of a parity transcript.
        let intent: Intent?
        let steps: [Step]
        let expect: Expect
    }

    /// The intent of a parity transcript: a place of `kind` on `cell`, or a lift of `cell`.
    struct Intent: Decodable, Sendable {
        let cell: Int
        let kind: Int?
        let lift: Bool?
    }

    /// One input of a transcript and the checks after it.
    struct Step: Decodable, Sendable {
        let op: String
        let id: Int?
        /// "cell c", "slot k", "beam b", "empty" or "here".
        let at: String?
        let offset: [Double]?
        let moves: Int?
        let size: [Double]?
        let command: String?
        let control: Int?
        let action: String?
        /// "none", "place c k" or "lift c": the preview after the step.
        let preview: String?
        /// "none" or "<source> -> <drop|none>": the carry after the step.
        let carry: String?
        /// The armed kind after the step (−1: none).
        let armed: Int?
    }

    /// What a transcript must give.
    struct Expect: Decodable, Sendable {
        let actions: [String]
        let moves: Int
        /// "<reason> <cue>" of every refused action, in order (none when absent).
        let refusals: [String]?
        /// The announcements of the refusal feedback, in order.
        let refusalSpoken: [String]?
        /// Every announcement of the run (unchecked when absent).
        let spoken: [String]?
        /// Every cue name of the run (unchecked when absent).
        let cues: [String]?
        /// Whether some output reported a camera change.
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
    static let loaded: Result<SpireCurriculum, SpireCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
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

    /// The level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    // MARK: Actions, moves and feedback as text

    /// The action of "place c k t", "lift c t", "undo t", "redo t", "restart t" or "commit t".
    static func parseAction(_ text: String) -> Action? {
        let parts: [Substring] = text.split(separator: " ")
        guard let name = parts.first else { return nil }
        var numbers: [Int] = []
        for part in parts.dropFirst() {
            guard let number = Int(part) else { return nil }
            numbers.append(number)
        }
        switch (String(name), numbers.count) {
        case ("place", 3): return .place(cell: numbers[0], kind: numbers[1], tick: numbers[2])
        case ("lift", 2): return .lift(cell: numbers[0], tick: numbers[1])
        case ("undo", 1): return .undo(tick: numbers[0])
        case ("redo", 1): return .redo(tick: numbers[0])
        case ("restart", 1): return .restart(tick: numbers[0])
        case ("commit", 1): return .commit(tick: numbers[0])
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
        case .place(let cell, let kind, let tick): return "place \(cell) \(kind) \(tick)"
        case .lift(let cell, let tick): return "lift \(cell) \(tick)"
        case .undo(let tick): return "undo \(tick)"
        case .redo(let tick): return "redo \(tick)"
        case .restart(let tick): return "restart \(tick)"
        case .commit(let tick): return "commit \(tick)"
        }
    }

    static func describe(_ actions: [Action]) -> [String] {
        var texts: [String] = []
        for action in actions { texts.append(describe(action)) }
        return texts
    }

    /// The move of "place c k" or "lift c".
    static func parseMove(_ text: String) -> SpireMove? {
        let parts: [Substring] = text.split(separator: " ")
        if parts.count == 3, parts[0] == "place", let cell = Int(parts[1]), let kind = Int(parts[2]) {
            return .place(cell: cell, kind: kind)
        }
        if parts.count == 2, parts[0] == "lift", let cell = Int(parts[1]) { return .lift(cell: cell) }
        return nil
    }

    /// The key command of a fixture text ("move dx dy", "arm k" with the 0-based kind, or a case name).
    static func parseKey(_ text: String) -> Key? {
        let parts: [Substring] = text.split(separator: " ")
        guard let name = parts.first else { return nil }
        if name == "move", parts.count == 3, let dx = Int(parts[1]), let dy = Int(parts[2]) {
            return API.move(dx, dy)
        }
        if name == "arm", parts.count == 2, let kind = Int(parts[1]) { return API.arm(kind) }
        guard parts.count == 1 else { return nil }
        switch String(name) {
        case "nextPlinth": return API.nextPlinth
        case "previousPlinth": return API.previousPlinth
        case "nextBeam": return API.nextBeam
        case "previousBeam": return API.previousBeam
        case "place": return API.place
        case "lift": return API.lift
        case "clear": return API.clear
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

    /// The fingerprint and moves of a fresh play after `actions` (accepted or refused), independent of the
    /// controller.
    static func expectedEnd(_ level: Level, _ actions: [Action]) -> (fingerprint: String, moves: Int) {
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        return (play.state.fingerprint, play.state.movesSpent)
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
            if case .cue(let cue, _, _) = item { names.append(cue.rawValue) }
        }
        return names
    }

    static func describe(feedback: [Feedback]) -> [String] {
        var texts: [String] = []
        for item in feedback { texts.append(API.text(item)) }
        return texts
    }

    /// A pick as text: "cell c", "slot k", "beam b" or "none".
    static func describe(pick: Pick) -> String {
        switch pick {
        case .cell(let cell): return "cell \(cell)"
        case .slot(let slot): return "slot \(slot)"
        case .beam(let beam): return "beam \(beam)"
        case .none: return "none"
        }
    }

    /// The pick named by "cell c", "slot k" or "beam b", or nil.
    static func parsePick(_ text: String) -> Pick? {
        let parts: [Substring] = text.split(separator: " ")
        guard parts.count == 2, let index = Int(parts[1]) else { return nil }
        switch parts[0] {
        case "cell": return .cell(index)
        case "slot": return .slot(index)
        case "beam": return .beam(index)
        default: return nil
        }
    }

    // MARK: Expected texts (research D11, written independently)

    /// "row r column c" of `cell` (1-based).
    static func position(_ level: Level, _ cell: Int) -> String {
        "row \(cell / level.columns + 1) column \(cell % level.columns + 1)"
    }

    /// The element label of `cell`.
    static func cellLabel(_ level: Level, _ cell: Int) -> String {
        switch level.cells[cell].kind {
        case .plinth: return "Plinth " + position(level, cell)
        case .rock: return "Rock " + position(level, cell)
        case .fixed: return "Fixed spire " + position(level, cell)
        }
    }

    /// The value of `cell` at `stacks`: its discs bottom to top or "empty", the free slots of a plinth, then every
    /// conflict naming it, then (R03-G05-07, clarification 4) the beam clause, groups joined by "; "; a rock reads
    /// "empty" and its beam clause.
    static func cellValue(_ level: Level, _ cell: Int, stacks: SpireStacks) -> String {
        let passages: String = beamClause(level, cell, stacks: stacks)
        if level.cells[cell].kind == .rock { return passages.isEmpty ? "empty" : "empty; " + passages }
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
            groups.append("clashes with " + position(level, other) + " at level \(conflict.height + 1)")
        }
        if !passages.isEmpty { groups.append(passages) }
        return groups.joined(separator: "; ")
    }

    /// The beam clause of `cell` (R03-G05-07, clarification 4), computed from the level's beams and stacks without
    /// the field's trace: for each beam whose row or column holds the cell, the hue walked from the source through
    /// every disc at the beam's height before the cell, then through the cell's own disc there.
    static func beamClause(_ level: Level, _ cell: Int, stacks: SpireStacks) -> String {
        var entries: [String] = []
        for (number, light) in level.beams.enumerated() {
            let line: [Int] = light.axis == .row ? level.grid.rowCells(light.index)
                                                 : level.grid.columnCells(light.index)
            guard line.contains(cell) else { continue }
            var hue: Int = light.source.rawValue
            var entered: Int = hue
            for passed in line {
                if passed == cell { entered = hue }
                let stack: [Int] = stacks.cells[passed]
                if level.cells[passed].kind != .rock, light.height < stack.count {
                    hue = (hue + level.tray[stack[light.height]].turn.rawValue) % 12
                }
                if passed == cell { break }
            }
            entries.append("\(number + 1) enters hue \(entered + 1), leaves hue \(hue + 1)")
        }
        return entries.isEmpty ? "" : "beams: " + entries.joined(separator: "; ")
    }

    /// The element label of beam `beam`.
    static func beamLabel(_ level: Level, _ beam: Int) -> String {
        let light: SpireBeam = level.beams[beam]
        let line: String = light.axis == .row ? "row \(light.index + 1) west to east"
                                              : "column \(light.index + 1) north to south"
        return "Beam \(beam + 1), " + line + ", level \(light.height + 1)"
    }

    /// The value of beam `beam` at `stacks`, from the judgement and `beamHolds` (clarification 2).
    static func beamValue(_ level: Level, _ beam: Int, stacks: SpireStacks) -> String {
        let judgement: SpireJudgement = Field.judge(level, stacks: stacks)
        let holds: Bool = Field.beamHolds(level, beam: beam, stacks: stacks)
        let word: String = holds ? "holds" : "differs"
        return "arrives hue \(judgement.arrivals[beam].rawValue + 1), needs hue "
            + "\(level.beams[beam].target.rawValue + 1), " + word
    }

    /// The element label of tray kind `kind`.
    static func kindLabel(_ level: Level, _ kind: Int) -> String {
        "Kind \(kind + 1), \(kind + 3) sides, turns hue by \(level.tray[kind].transfer)"
    }

    /// The value of tray kind `kind`.
    static func kindValue(_ state: State, _ kind: Int, armed: Int?) -> String {
        "\(state.trayLeft[kind]) left" + (armed == kind ? ", armed" : "")
    }

    /// A reading as announced: "<label>: <value>".
    static func reading(_ label: String, _ value: String) -> String {
        label + ": " + value
    }

    // MARK: Small helpers

    /// A 2-vector from a fixture pair.
    static func vec(_ values: [Double]) -> Vec2 {
        values.count >= 2 ? Vec2(values[0], values[1]) : Vec2(0, 0)
    }

    /// The view-projection of `camera` for `viewport`.
    static func viewProjection(_ camera: OrbitCamera, _ viewport: Vec2) -> Mat4 {
        camera.viewProjection(aspect: viewport.x / viewport.y)
    }

    /// The screen point of `world`, or nil behind the camera.
    static func screen(_ world: Vec3, _ camera: OrbitCamera, _ viewport: Vec2) -> Vec2? {
        ScreenProjection.project(world, viewProjection: viewProjection(camera, viewport), viewport: viewport)?.point
    }

    /// Whether `point` lies at least `margin` inside the viewport.
    static func inside(_ point: Vec2, _ viewport: Vec2, margin: Double) -> Bool {
        point.x >= margin && point.x <= viewport.x - margin && point.y >= margin && point.y <= viewport.y - margin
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

    // MARK: Brute-force depth picking (independent of ScenePicker)

    /// The tray slot of world x: argmin over k of |x − (k − (K − 1) ÷ 2) · 0.90|, ties to the lower k.
    static func slotOf(x: Double, kinds: Int) -> Int {
        var best: Int = 0
        var bestDistance: Double = Double.infinity
        for k in 0..<max(1, kinds) {
            let centre: Double = (Double(k) - Double(kinds - 1) / 2) * traySpacing
            let distance: Double = abs(x - centre)
            if distance < bestDistance {
                best = k
                bestDistance = distance
            }
        }
        return best
    }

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
        let kind: SpirePartKind
        let positions: [Vec3]
        let indices: [UInt32]
        let chunks: [Chunk]

        /// Whether the 22-point screen fallback may pick this part (plinths, beams, the tray).
        var fallback: Bool { kind == .plinth || kind == .beam || kind == .tray }
    }

    /// The pick id of a scene part: cell c → c, beam b → 100 + b, tray → 200 (research D2).
    static func pickID(_ part: SpireScenePart) -> Int {
        switch part.kind {
        case .plinth, .rock, .fixed: return part.index
        case .beam: return 100 + part.index
        case .tray: return 200
        }
    }

    /// The pick of id `id` with world point `point` (the slot from the point's world x).
    static func pickOf(_ id: Int, point: Vec3, level: Level) -> Pick {
        if id < 100 { return .cell(id) }
        if id < 200 { return .beam(id - 100) }
        return .slot(slotOf(x: point.x, kinds: level.tray.count))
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
                parts.append(Part(id: ColorAlchemySpiresInteractionTests.pickID(part), kind: part.kind,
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

    /// The brute-force answer: the pick, whether it was a surface hit, the fallback's screen distance and the hit's
    /// pick id (nil for none).
    struct BruteHit: Equatable {
        let pick: Pick
        let geometric: Bool
        let screen: Double
        let id: Int?
    }

    /// Whether the ray o + t d (t ≥ 0) meets the box [low, high] (slab test).
    static func rayHitsBox(_ o: Vec3, _ d: Vec3, _ low: Vec3, _ high: Vec3) -> Bool {
        var enter: Double = 0
        var exit: Double = Double.infinity
        let origin: [Double] = [o.x, o.y, o.z]
        let direction: [Double] = [d.x, d.y, d.z]
        let lows: [Double] = [low.x, low.y, low.z]
        let highs: [Double] = [high.x, high.y, high.z]
        for axis in 0..<3 {
            if abs(direction[axis]) < 1e-300 {
                if origin[axis] < lows[axis] || origin[axis] > highs[axis] { return false }
                continue
            }
            var t0: Double = (lows[axis] - origin[axis]) / direction[axis]
            var t1: Double = (highs[axis] - origin[axis]) / direction[axis]
            if t0 > t1 { swap(&t0, &t1) }
            enter = max(enter, t0)
            exit = min(exit, t1)
            if enter > exit { return false }
        }
        return true
    }

    /// The two-sided Möller–Trumbore distance of the ray (unit `d`) to triangle a, b, c, or nil.
    static func triangleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ c: Vec3) -> Double? {
        let e1: Vec3 = b - a
        let e2: Vec3 = c - a
        let p: Vec3 = d.cross(e2)
        let det: Double = e1.dot(p)
        let scale: Double = e1.length * e2.length
        guard scale > 0, abs(det) > 1e-12 * scale else { return nil }
        let inv: Double = 1 / det
        let s: Vec3 = o - a
        let u: Double = s.dot(p) * inv
        guard u >= -1e-12, u <= 1 + 1e-12 else { return nil }
        let q: Vec3 = s.cross(e1)
        let v: Double = d.dot(q) * inv
        guard v >= -1e-12, u + v <= 1 + 1e-12 else { return nil }
        let t: Double = e2.dot(q) * inv
        return t >= 0 ? t : nil
    }

    /// The nearest entry of the ray (unit `d`) into `part`, or nil.
    static func partEntry(_ o: Vec3, _ d: Vec3, _ part: Part) -> Double? {
        var best: Double? = nil
        for chunk in part.chunks where rayHitsBox(o, d, chunk.low, chunk.high) {
            var k: Int = chunk.begin
            while k + 2 < chunk.end {
                let a: Vec3 = part.positions[Int(part.indices[k])]
                let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                k += 3
                guard let t = triangleEntry(o, d, a, b, c) else { continue }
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
        let none: BruteHit = BruteHit(pick: .none, geometric: false, screen: 0, id: nil)
        let vp: Mat4 = viewProjection(camera, viewport)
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
            return BruteHit(pick: pickOf(hit.id, point: o + d * hit.t, level: level), geometric: true, screen: 0,
                            id: hit.id)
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
                            screen: winner.screen, id: winner.id)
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
            guard let s = screen(c, camera, viewport) else { continue }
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

    /// The world anchor a named part's candidate points are ordered by: a cell's top centre, a slot's pad centre at
    /// the tray's top, a beam's mean position.
    static func anchor(_ wanted: Pick, part: Part, level: Level) -> Vec3 {
        var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
        var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
        var sum: Vec3 = Vec3(0, 0, 0)
        for p in part.positions {
            low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
            high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
            sum = sum + p
        }
        let middle: Vec3 = (low + high) * 0.5
        switch wanted {
        case .cell: return Vec3(middle.x, high.y, middle.z)
        case .slot(let k):
            let x: Double = (Double(k) - Double(level.tray.count - 1) / 2) * traySpacing
            return Vec3(x, high.y, middle.z)
        case .beam: return sum / Double(max(1, part.positions.count))
        case .none: return middle
        }
    }

    /// A screen point the brute force names `wanted` by a surface hit: the projected centroid of one of the part's
    /// triangles, nearest the part's anchor first, at least `edgeMargin` inside the viewport.
    static func partPoint(_ snapshot: Snapshot, level: Level, wanted: Pick, camera: OrbitCamera,
                          viewport: Vec2) -> Vec2? {
        let id: Int
        switch wanted {
        case .cell(let cell): id = cell
        case .beam(let beam): id = 100 + beam
        case .slot: id = 200
        case .none: return nil
        }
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
            guard let p = screen(candidate.centroid, camera, viewport),
                  inside(p, viewport, margin: edgeMargin) else { continue }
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
                if hit.pick == .none { return p }
            }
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
    /// rig's tick and every refusal reported back with `rejected(_:action:state:)`.
    struct Rig {
        let level: Level
        var play: Play
        var cache: SpireSceneCache
        var snapshot: Snapshot
        var interaction: Interaction
        /// The tick of the next action.
        var tick: Int
        /// Every feedback item in order, refusal feedback included.
        var feedback: [Feedback] = []
        /// Every action sent to the play (accepted or refused).
        var sent: [Action] = []
        var refusals: [Refusal] = []
        /// Contract breaches seen (more than one action per output, actions in a refusal answer).
        var problems: [String] = []
        /// Whether some output reported a camera change.
        var cameraMoved: Bool = false
        /// Orbits seen outside their limits.
        var breaches: [String] = []
        /// Per pointer event: its phase, the pointers down before it, whether a carry ran before it and the picks it
        /// made (T-R03G0506-033).
        var pickLog: [(phase: PointerPhase, down: Int, carrying: Bool, picks: Int)] = []
        /// Pointers down now (the rig's own count for the pick log).
        var down: Set<Int> = []

        /// A rig at the level's start after `setup` (applied to the play only), the controller built on the
        /// resulting snapshot (tier 0).
        init(level: Level, setup: [Action] = []) throws {
            self.level = level
            var play: Play = Play(level: level)
            for action in setup {
                if case .failure(let rejection) = play.apply(action) {
                    throw FixtureError.missing("setup \(action) refused: \(rejection.reason)")
                }
            }
            var cache: SpireSceneCache = SpireSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(stacks: play.state.stacks, tier: 0)
            self.play = play
            self.cache = cache
            self.snapshot = snapshot
            self.interaction = API.interaction(level: level, snapshot: snapshot)
            self.tick = play.state.lastTick + 1
        }

        var camera: OrbitCamera { API.camera(interaction) }
        var orbit: BoundedOrbit { API.orbit(interaction) }
        var selection: String { API.selection(interaction) }
        var armed: Int? { API.armed(interaction) }
        var carry: String { API.carry(interaction) }
        var preview: SpireStacks? { API.preview(interaction, play.state) }

        mutating func pointer(_ event: PointerEvent, viewport: Vec2) throws -> Output {
            let before: Int = interaction.picks
            let carrying: Bool = interaction.carryValue != nil
            let pointers: Int = down.count
            let output: Output = API.handle(&interaction, event, viewport: viewport, snapshot: snapshot,
                                            state: play.state, tick: tick)
            pickLog.append((phase: event.phase, down: pointers, carrying: carrying,
                            picks: interaction.picks - before))
            if event.phase == .began { down.insert(event.id) }
            if event.phase == .ended || event.phase == .cancelled { down.remove(event.id) }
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

        mutating func cancel() throws -> Output {
            let output: Output = API.cancel(&interaction)
            try settle(output)
            return output
        }

        /// Tab until cell `cell` is selected (at most cells + 1 presses).
        mutating func tabTo(_ cell: Int) throws -> [Output] {
            var outputs: [Output] = []
            var presses: Int = 0
            while selection != "cell \(cell)" && presses <= level.cells.count {
                outputs.append(try key(API.nextPlinth))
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
            if !ColorAlchemySpiresInteractionTests.within(orbit) {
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

        /// Applies `action`; changed stacks recompile the snapshot, a refusal is reported back.
        private mutating func apply(_ action: Action) throws {
            switch play.apply(action) {
            case .success:
                if play.state.stacks != snapshot.stacks {
                    snapshot = try cache.snapshot(stacks: play.state.stacks, tier: 0)
                }
            case .failure(let rejection):
                let answer: Output = API.rejected(interaction, rejection, action: action, state: play.state)
                if !API.actions(answer).isEmpty { problems.append("a refusal answer carries actions") }
                refusals.append(Refusal(rejection: rejection, action: action, feedback: API.feedback(answer)))
                feedback += API.feedback(answer)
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
                     clock: inout Clock) throws {
        _ = try rig.pointer(event(1, .began, start, &clock, gap: 1.0), viewport: viewport)
        for i in 1...moves {
            let at: Vec2 = start + delta * (Double(i) / Double(moves))
            _ = try rig.pointer(event(1, .moved, at, &clock), viewport: viewport)
        }
        _ = try rig.pointer(event(1, .ended, start + delta, &clock), viewport: viewport)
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

    /// A touch that begins at `point` and is cancelled: the controller sees the current state and does nothing.
    static func probe(_ rig: inout Rig, at point: Vec2, viewport: Vec2, clock: inout Clock) throws {
        _ = try rig.pointer(event(1, .began, point, &clock, gap: 1.0), viewport: viewport)
        _ = try rig.pointer(event(1, .cancelled, point, &clock), viewport: viewport)
    }

    /// The screen point of a named part ("cell c", "slot k", "beam b") or "empty" with the rig's camera.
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

    /// The state of a transcript in progress.
    struct Driver {
        var viewport: Vec2
        var clock: Clock = Clock()
        var last: [Int: Vec2] = [:]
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

        var sent: [String] { ColorAlchemySpiresInteractionTests.describe(rig.sent) }
        var fingerprint: String { rig.play.state.fingerprint }
        /// Everything two runs of one transcript must share.
        var outcome: [String] { trace + sent + [fingerprint] }
    }

    /// Runs `spec` on a fresh rig.
    static func run(_ spec: Spec, fixture: Fixture) throws -> Run {
        let level: Level = try Self.level(spec.level)
        let setup: [Action] = try parseActions(spec.setup ?? [])
        var rig: Rig = try Rig(level: level, setup: setup)
        var driver: Driver = Driver(viewport: vec(fixture.viewport))
        for index in 0..<spec.steps.count {
            let step: Step = spec.steps[index]
            let outputs: [Output] = try perform(step, rig: &rig, driver: &driver)
            for output in outputs {
                driver.trace.append("\(index) " + traceLine(output))
                if (step.op == "down" || step.op == "move") && !API.actions(output).isEmpty {
                    driver.failures.append("step \(index) \(step.op): an action before release")
                }
            }
            check(step, index: index, rig: rig, driver: &driver)
        }
        return Run(level: level, setup: setup, rig: rig, trace: driver.trace, failures: driver.failures)
    }

    /// One output as text.
    static func traceLine(_ output: Output) -> String {
        let armed: String = API.outputArmed(output).map { (kind: Int) -> String in String(kind) } ?? "-"
        return "a=\(describe(API.actions(output))) f=\(describe(feedback: API.feedback(output))) "
            + "c=\(API.cameraChanged(output)) s=\(API.describe(selection: output.selection)) m=\(armed) "
            + "k=\(API.outputCarry(output))"
    }

    /// The location of a step: its named part, "empty" or "here", plus its offset. A named part is also picked by
    /// the controller; a disagreement with the brute force is a failure.
    static func resolve(_ step: Step, id: Int, rig: Rig, driver: inout Driver) throws -> Vec2 {
        let at: String = step.at ?? "here"
        var location: Vec2
        if at == "here" {
            guard let last = driver.last[id] else { throw FixtureError.missing("pointer \(id) is not down") }
            location = last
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

    /// Performs one step and returns the controller's outputs.
    static func perform(_ step: Step, rig: inout Rig, driver: inout Driver) throws -> [Output] {
        let id: Int = step.id ?? 1
        var outputs: [Output] = []
        switch step.op {
        case "down":
            let at: Vec2 = try resolve(step, id: id, rig: rig, driver: &driver)
            let gap: Double = driver.last.isEmpty ? 1.0 : 0.02
            outputs.append(try rig.pointer(event(id, .began, at, &driver.clock, gap: gap), viewport: driver.viewport))
            driver.last[id] = at
        case "move":
            guard let from = driver.last[id] else { throw FixtureError.missing("pointer \(id) is not down") }
            let to: Vec2 = try resolve(step, id: id, rig: rig, driver: &driver)
            let count: Int = max(1, step.moves ?? 6)
            for i in 1...count {
                let at: Vec2 = from + (to - from) * (Double(i) / Double(count))
                outputs.append(try rig.pointer(event(id, .moved, at, &driver.clock), viewport: driver.viewport))
            }
            driver.last[id] = to
        case "up", "pointerCancel":
            guard let at = driver.last[id] else { throw FixtureError.missing("pointer \(id) is not down") }
            let phase: PointerPhase = step.op == "up" ? .ended : .cancelled
            outputs.append(try rig.pointer(event(id, phase, at, &driver.clock), viewport: driver.viewport))
            driver.last.removeValue(forKey: id)
        case "tap":
            let at: Vec2 = try resolve(step, id: id, rig: rig, driver: &driver)
            outputs += try tap(&rig, at: at, viewport: driver.viewport, clock: &driver.clock)
        case "cancel":
            outputs.append(try rig.cancel())
            driver.last.removeAll()
        case "viewport":
            guard let size = step.size, size.count == 2 else { throw FixtureError.missing("viewport size") }
            driver.viewport = vec(size)
        case "key":
            guard let command = parseKey(step.command ?? "") else {
                throw FixtureError.missing("key \(step.command ?? "-")")
            }
            outputs.append(try rig.key(command))
        case "tabTo":
            outputs += try rig.tabTo(step.control ?? -1)
        case "access":
            guard let action = parseControlAction(step.action ?? ""), let control = step.control else {
                throw FixtureError.missing("accessibility step")
            }
            outputs.append(try rig.access(action, control: control))
        case "forge":
            guard let action = parseAction(step.action ?? "") else { throw FixtureError.missing("forged action") }
            try rig.forge(action)
        default:
            throw FixtureError.missing("step op \(step.op)")
        }
        return outputs
    }

    /// The checks after a step: preview, carry and armed kind.
    static func check(_ step: Step, index: Int, rig: Rig, driver: inout Driver) {
        let label: String = "step \(index) \(step.op)"
        if let preview = step.preview {
            let shown: SpireStacks? = rig.preview
            if preview == "none" {
                if shown != nil { driver.failures.append("\(label): a preview where none is expected") }
            } else if let move = parseMove(preview) {
                let expected: SpireStacks? = Field.apply(move, to: rig.play.state.stacks, in: rig.level)
                if expected == nil { driver.failures.append("\(label): fixture preview \(preview) is refused") }
                if shown != expected { driver.failures.append("\(label): the preview is not \(preview)") }
            } else {
                driver.failures.append("\(label): bad preview \(preview)")
            }
        }
        if let carry = step.carry, rig.carry != carry {
            driver.failures.append("\(label): carry \(rig.carry), expected \(carry)")
        }
        if let armed = step.armed {
            let wanted: Int? = armed < 0 ? nil : armed
            if rig.armed != wanted { driver.failures.append("\(label): armed \(String(describing: rig.armed))") }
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
        #expect(run.rig.play.state.movesSpent == spec.expect.moves && end.moves == spec.expect.moves,
                "\(name): moves \(run.rig.play.state.movesSpent)")
        var refusals: [String] = []
        var refusalSpoken: [String] = []
        for refusal in run.rig.refusals {
            refusals.append("\(refusal.rejection.reason.rawValue) \(refusal.rejection.cue.rawValue)")
            refusalSpoken += spoken(refusal.feedback)
        }
        #expect(refusals == (spec.expect.refusals ?? []), "\(name): refusals \(refusals)")
        if let wanted = spec.expect.refusalSpoken {
            #expect(refusalSpoken == wanted, "\(name): refusal announcements \(refusalSpoken)")
        }
        if let wanted = spec.expect.spoken {
            #expect(spoken(run.rig.feedback) == wanted, "\(name): announcements \(spoken(run.rig.feedback))")
        }
        if let wanted = spec.expect.cues {
            #expect(cueNames(run.rig.feedback) == wanted, "\(name): cues \(cueNames(run.rig.feedback))")
        }
        if let moved = spec.expect.cameraMoved {
            #expect(run.rig.cameraMoved == moved, "\(name): camera moved \(run.rig.cameraMoved)")
        }
        if parityKinds.contains(spec.kind) {
            #expect(!run.rig.cameraMoved, "\(name): no camera change while carrying or tapping")
        }
        #expect(run.rig.carry == "none" && run.rig.preview == nil, "\(name): no carry or preview at the end")
    }

    // MARK: Fixture shape and settings

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.viewport == [844, 390])
        var names: Set<String> = []
        var parity: [String: Int] = [:]
        let ops: Set<String> = ["down", "move", "up", "pointerCancel", "tap", "cancel", "viewport", "key", "tabTo",
                                "access", "forge"]
        for spec in fixture.transcripts {
            #expect(!names.contains(spec.name), "unique name \(spec.name)")
            names.insert(spec.name)
            #expect(Self.allKinds.contains(spec.kind), "\(spec.name): kind \(spec.kind)")
            #expect(Self.transcriptLevels.contains(spec.level), "\(spec.name): level \(spec.level)")
            _ = try Self.parseActions(spec.expect.actions)
            _ = try Self.parseActions(spec.setup ?? [])
            for step in spec.steps { #expect(ops.contains(step.op), "\(spec.name): op \(step.op)") }
            if Self.parityKinds.contains(spec.kind) {
                #expect(spec.intent != nil, "\(spec.name): a parity transcript names its intent")
                parity[spec.level + " " + spec.kind, default: 0] += 1
            }
        }
        #expect(parity.count == 16 && parity.values.allSatisfy { (n: Int) -> Bool in n == 1 },
                "one carry, lift, tap and cancel per level: \(parity)")
    }

    @Test func inputSettingsRefuseOutOfRange() {
        let standard: (touchRadius: Double, highlightGain: Double) = API.standardSettings()
        #expect(standard.touchRadius == 22 && standard.highlightGain == 0.5, "the standard settings")
        #expect(API.settingsRefusal(22, 0) == nil && API.settingsRefusal(44, 1) == nil, "both ends accepted")
        let radius: String = "touchRadius " + Self.inputReasonCode
        let gain: String = "highlightGain " + Self.inputReasonCode
        let cases: [(Double, Double, String)] = [
            (21.9, 0.5, radius), (44.1, 0.5, radius), (Double.nan, 0.5, radius), (Double.infinity, 0.5, radius),
            (22, -0.1, gain), (22, 1.1, gain), (22, Double.nan, gain), (21, 2, radius),
        ]
        for (r, g, wanted) in cases {
            let found: String? = API.settingsRefusal(r, g)
            #expect(found == wanted, "\(r), \(g): \(String(describing: found))")
        }
    }

    // MARK: T-R03G0506-013, 015, 017 — carry, lift, tap and cancel; edge cases

    @Test func touchTranscripts() throws {
        let fixture: Fixture = try Self.fixture.get()
        var intents: Int = 0
        var edges: Int = 0
        for spec in fixture.transcripts where spec.kind != "refusal" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.isEmpty, "\(spec.name): nothing refused")
            print("PROBE interaction-transcript \(spec.name) \(run.fingerprint)")
            if Self.parityKinds.contains(spec.kind) { intents += 1 } else { edges += 1 }
        }
        #expect(intents == 16, "the 16 touch intents of SC-R03G0506-001")
        #expect(edges == 10, "the edge transcripts")
    }

    /// T-R03G0506-033 (spec §Non-functional guardrails, clarification 5): a first touch-down picks exactly once, a
    /// carrying move at most once, and every other event (a move that does not carry, a second finger, a release or
    /// a cancel) never, over every pointer event of the 40 transcripts.
    @Test func picksStayWithinTheCap() throws {
        let fixture: Fixture = try Self.fixture.get()
        var downs: Int = 0
        var carryingMoves: Int = 0
        var total: Int = 0
        var starts: Int = 0
        for spec in fixture.transcripts {
            let run: Run = try Self.run(spec, fixture: fixture)
            for (index, entry) in run.rig.pickLog.enumerated() {
                let label: String = "\(spec.name) event \(index) \(entry.phase)"
                total += entry.picks
                switch entry.phase {
                case .began where entry.down == 0:
                    downs += 1
                    #expect(entry.picks == 1, "\(label): a first touch-down picks once")
                case .moved where entry.carrying:
                    carryingMoves += 1
                    #expect(entry.picks <= 1, "\(label): a carrying move picks at most once")
                case .moved:
                    starts += entry.picks
                    #expect(entry.picks <= 1, "\(label): a move that starts a carry picks at most once")
                default:
                    #expect(entry.picks == 0, "\(label): no pick")
                }
            }
        }
        print("PROBE pick-cap downs=\(downs) carrying-moves=\(carryingMoves) carry-starts=\(starts) picks=\(total)")
        #expect(downs > 0 && carryingMoves > 0, "the transcripts touch down and carry")
        #expect(total <= downs + carryingMoves + starts, "no pick outside a touch-down or a carrying move")
    }

    /// A snapshot and state of another level clear the selection, the armed kind and the carry; the touch already
    /// down sends nothing more.
    @Test func snapshotOfAnotherLevelClearsTheInteraction() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let other: Rig = try Rig(level: try Self.level("cas-021"))
        // Armed and selected, then a touch arrives with cas-021's snapshot.
        var rig: Rig = try Rig(level: try Self.level("cas-001"))
        var clock: Clock = Clock()
        let spot1: Vec2 = try Self.point(rig, "cell 0", viewport: viewport)
        _ = try Self.tap(&rig, at: spot1, viewport: viewport,
                         clock: &clock)
        let spot2: Vec2 = try Self.point(rig, "slot 0", viewport: viewport)
        _ = try Self.tap(&rig, at: spot2, viewport: viewport,
                         clock: &clock)
        #expect(rig.armed == 0 && rig.selection == "cell 0", "cell 0 selected, kind 0 armed")
        let slot: Vec2 = try Self.point(rig, "slot 0", viewport: viewport)
        let out: Output = try rig.foreign(Self.event(1, .began, slot, &clock, gap: 1.0), viewport: viewport,
                                          snapshot: other.snapshot, state: other.play.state)
        #expect(rig.armed == nil && API.outputArmed(out) == nil, "the armed kind is cleared")
        #expect(rig.selection == "none" && rig.carry == "none", "the selection and the carry are cleared")
        _ = try rig.pointer(Self.event(1, .ended, slot, &clock), viewport: viewport)
        #expect(rig.sent.isEmpty, "nothing sent")
        // A carry in progress, then a move with cas-021's snapshot: the carry ends and the release sends nothing.
        var carrying: Rig = try Rig(level: try Self.level("cas-001"))
        let start: Vec2 = try Self.point(carrying, "slot 0", viewport: viewport)
        let cell: Vec2 = try Self.point(carrying, "cell 1", viewport: viewport)
        _ = try carrying.pointer(Self.event(1, .began, start, &clock, gap: 1.0), viewport: viewport)
        for i in 1...6 {
            let at: Vec2 = start + (cell - start) * (Double(i) / 6)
            _ = try carrying.pointer(Self.event(1, .moved, at, &clock), viewport: viewport)
        }
        #expect(carrying.carry == "tray 0 -> cell 1", "carrying over cell 1: \(carrying.carry)")
        _ = try carrying.foreign(Self.event(1, .moved, cell, &clock), viewport: viewport,
                                 snapshot: other.snapshot, state: other.play.state)
        #expect(carrying.carry == "none", "the carry is cleared")
        _ = try carrying.pointer(Self.event(1, .ended, cell, &clock), viewport: viewport)
        #expect(carrying.sent.isEmpty, "the release sends nothing")
    }

    /// T-017: the armed kind stays armed until its count reaches 0; a second tap, Escape and empty space disarm;
    /// with plinth c selected, a tap on the slot of its top kind lifts and another slot arms.
    @Test func tapRules() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let level: Level = try Self.level("cas-001")
        // cas-001: kind 0 has 2 discs left, cells 1 and 4 are empty.
        var rig: Rig = try Rig(level: level)
        var clock: Clock = Clock()
        let slot0: Vec2 = try Self.point(rig, "slot 0", viewport: viewport)
        let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
        _ = try Self.tap(&rig, at: slot0, viewport: viewport, clock: &clock)
        #expect(rig.armed == 0, "a tap on slot 1 arms kind 1")
        let spot3: Vec2 = try Self.point(rig, "cell 1", viewport: viewport)
        _ = try Self.tap(&rig, at: spot3, viewport: viewport,
                         clock: &clock)
        try Self.probe(&rig, at: empty, viewport: viewport, clock: &clock)
        #expect(rig.armed == 0, "one disc left: still armed")
        let spot4: Vec2 = try Self.point(rig, "cell 4", viewport: viewport)
        _ = try Self.tap(&rig, at: spot4, viewport: viewport,
                         clock: &clock)
        try Self.probe(&rig, at: empty, viewport: viewport, clock: &clock)
        #expect(rig.armed == nil, "none left: disarmed")
        #expect(Self.describe(rig.sent) == ["place 1 0 1", "place 4 0 2"] && rig.refusals.isEmpty,
                "two places, one tap each: \(Self.describe(rig.sent))")
        // A second tap on the armed slot disarms; Escape disarms; empty space disarms and clears the selection.
        var again: Rig = try Rig(level: level)
        _ = try Self.tap(&again, at: slot0, viewport: viewport, clock: &clock)
        _ = try Self.tap(&again, at: slot0, viewport: viewport, clock: &clock)
        #expect(again.armed == nil, "the second tap disarms")
        _ = try Self.tap(&again, at: slot0, viewport: viewport, clock: &clock)
        _ = try again.key(API.clear)
        #expect(again.armed == nil, "Escape disarms")
        let spot5: Vec2 = try Self.point(again, "cell 0", viewport: viewport)
        _ = try Self.tap(&again, at: spot5, viewport: viewport,
                         clock: &clock)
        _ = try Self.tap(&again, at: slot0, viewport: viewport, clock: &clock)
        #expect(again.armed == 0 && again.selection == "cell 0", "cell 0 selected (top kind 2), slot 1 arms")
        _ = try Self.tap(&again, at: empty, viewport: viewport, clock: &clock)
        #expect(again.armed == nil && again.selection == "none", "empty space disarms and clears")
        #expect(again.sent.isEmpty, "no action")
        // With plinth 0 selected (top kind 1), a tap on slot 1 lifts it.
        var lift: Rig = try Rig(level: level)
        let spot6: Vec2 = try Self.point(lift, "cell 0", viewport: viewport)
        _ = try Self.tap(&lift, at: spot6, viewport: viewport,
                         clock: &clock)
        #expect(lift.selection == "cell 0" && lift.sent.isEmpty, "the tap selects plinth 0")
        let spot7: Vec2 = try Self.point(lift, "slot 1", viewport: viewport)
        _ = try Self.tap(&lift, at: spot7, viewport: viewport,
                         clock: &clock)
        #expect(Self.describe(lift.sent) == ["lift 0 1"], "the tap on slot 2 lifts: \(Self.describe(lift.sent))")
        #expect(lift.play.state.movesSpent == 1, "one move")
    }

    // MARK: T-R03G0506-018 — pick in depth (US3)

    @Test func pickablesCoverEveryPart() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.level(id))
            let pickables: [Pickable] = API.pickables(rig.snapshot)
            #expect(pickables.count == rig.snapshot.parts.count && pickables.count <= 49, "\(id): one per part")
            var ids: Set<Int> = []
            for pickable in pickables { ids.insert(pickable.id) }
            var wanted: Set<Int> = [API.ids.tray]
            for cell in 0..<rig.level.cells.count { wanted.insert(cell) }
            for beam in 0..<rig.level.beams.count { wanted.insert(API.ids.beamBase + beam) }
            #expect(ids == wanted, "\(id): ids cell c, 100 + b, 200")
        }
        #expect(API.ids.beamBase == 100 && API.ids.tray == 200 && API.ids.trayElementBase == 300)
    }

    @Test func slotSplitSourcesAndDrops() throws {
        let threes: [(Double, Int)] = [(-0.9, 0), (0, 1), (0.9, 2), (-0.45, 0), (0.45, 1), (-100, 0), (100, 2)]
        for (x, k) in threes {
            #expect(API.slot(atWorldX: x, kinds: 3) == k && Self.slotOf(x: x, kinds: 3) == k, "x \(x): slot \(k)")
        }
        let twos: [(Double, Int)] = [(-0.45, 0), (0, 0), (0.45, 1), (0.2, 1)]
        for (x, k) in twos {
            #expect(API.slot(atWorldX: x, kinds: 2) == k && Self.slotOf(x: x, kinds: 2) == k, "x \(x): slot \(k)")
        }
        // cas-041: trayLeft [1, 0, 2]; cell 0 plinth with a disc, 1 fixed, 3 empty plinth, 8 rock.
        let rig: Rig = try Rig(level: try Self.level("cas-041"))
        let state: State = rig.play.state
        let level: Level = rig.level
        let sources: [(Pick, String)] = [
            (.slot(2), "source tray 2"), (.slot(1), "blocked tray 1"), (.cell(0), "source plinth 0"),
            (.cell(3), "selectable cell 3"), (.cell(1), "blocked cell 1"), (.cell(8), "selectable cell 8"),
            (.beam(0), "selectable beam 0"), (.none, "empty"),
        ]
        for (pick, wanted) in sources {
            #expect(API.source(pick, level: level, state: state) == wanted, "\(Self.describe(pick: pick)): \(wanted)")
        }
        let drops: [(Pick, SpireSource, String)] = [
            (.cell(5), .tray(2), "cell 5"), (.cell(8), .tray(2), "cell 8"), (.slot(0), .tray(2), "none"),
            (.beam(0), .tray(2), "none"), (.none, .tray(2), "none"), (.slot(1), .plinth(0), "tray"),
            (.cell(0), .plinth(0), "none"), (.cell(3), .plinth(0), "none"), (.beam(1), .plinth(0), "none"),
        ]
        for (pick, source, wanted) in drops {
            #expect(API.drop(pick, from: source) == wanted, "\(Self.describe(pick: pick)) from \(source): \(wanted)")
        }
    }

    @Test func pickingAgreesWithBruteForce() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in Self.pickingLevels {
            let rig: Rig = try Rig(level: try Self.level(id))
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
                var inert: Bool = false
                switch expected {
                case .none, .beam: inert = true
                case .cell(let cell): inert = rig.level.cells[cell].kind == .rock
                case .slot: inert = false
                }
                guard inert else { continue }
                // A tap and a drag on a rock, a beam or empty space, with nothing armed, never act.
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try Self.tap(&probe, at: point, viewport: viewport, clock: &clock)
                try Self.drag(&probe, from: point, by: Vec2(72, 0), moves: 4, viewport: viewport, clock: &clock)
                if !probe.sent.isEmpty {
                    acted.append("\(index) \(Self.describe(pick: expected)): \(Self.describe(probe.sent))")
                }
            }
            print("PROBE picking \(id) \(agree)/\(points.count)")
            #expect(points.count == 64)
            #expect(agree == points.count, "\(id): \(mismatches.prefix(5))")
            #expect(acted.isEmpty, "\(id): touches on rocks, beams or empty space acted \(acted.prefix(5))")
        }
    }

    /// Counterexample 1: a beam in front of a plinth's discs; the depth pick chooses the beam and a tap with a kind
    /// armed sends nothing. Searched on cas-081, then cas-041, then cas-021 (every third beam triangle's centroid whose
    /// ray hits the beam first and a plinth behind it).
    @Test func beamInFrontOfPlinthPicksTheBeam() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var found: (level: String, point: Vec2, beam: Int, cell: Int)? = nil
        for id in ["cas-081", "cas-041", "cas-021"] where found == nil {
            let rig: Rig = try Rig(level: try Self.level(id))
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            guard let inverse = Self.viewProjection(camera, viewport).inverse else { continue }
            for beam in 0..<rig.level.beams.count where found == nil {
                guard let part = geometry.part(100 + beam) else { continue }
                var k: Int = 0
                while k + 2 < part.indices.count && found == nil {
                    let a: Vec3 = part.positions[Int(part.indices[k])]
                    let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                    let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                    k += 9
                    guard let p = Self.screen((a + b + c) / 3, camera, viewport),
                          Self.inside(p, viewport, margin: Self.edgeMargin),
                          let ray = ScreenProjection.ray(through: p, viewport: viewport, inverseViewProjection: inverse)
                    else { continue }
                    let hit: BruteHit = Self.bruteForce(p, viewport: viewport, camera: camera, geometry: geometry,
                                                        level: rig.level)
                    guard hit.geometric, hit.pick == .beam(beam) else { continue }
                    let d: Vec3 = ray.direction.normalized
                    for other in geometry.parts where other.kind == .plinth && found == nil {
                        if Self.partEntry(ray.origin, d, other) != nil { found = (id, p, beam, other.id) }
                    }
                }
            }
        }
        guard let witness = found else {
            Issue.record("no point where a beam lies in front of a plinth on cas-081, cas-041 or cas-021")
            return
        }
        var rig: Rig = try Rig(level: try Self.level(witness.level))
        let picked: Pick = API.pick(at: witness.point, viewport: viewport, camera: rig.camera,
                                    pickables: API.pickables(rig.snapshot), level: rig.level)
        #expect(picked == .beam(witness.beam), "the beam in front of plinth \(witness.cell) is picked")
        var clock: Clock = Clock()
        let spot8: Vec2 = try Self.point(rig, "slot 0", viewport: viewport)
        _ = try Self.tap(&rig, at: spot8, viewport: viewport,
                         clock: &clock)
        _ = try Self.tap(&rig, at: witness.point, viewport: viewport, clock: &clock)
        #expect(rig.selection == "beam \(witness.beam)", "the tap selects the beam, not the plinth")
        #expect(rig.sent.isEmpty, "a beam tap sends nothing, even with a kind armed")
        print("PROBE beam-in-front \(witness.level) \(Self.text(witness.point)) beam \(witness.beam) "
              + "cell \(witness.cell)")
    }

    /// The 22-point fallback: a touch 15 points off a plinth's silhouette, outside every surface, picks the plinth.
    @Test func touchFifteenPointsOffPlinthSelectsIt() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let base: Rig = try Rig(level: try Self.level("cas-001"))
        let camera: OrbitCamera = base.camera
        let geometry: Geometry = Geometry(snapshot: base.snapshot)
        let vp: Mat4 = Self.viewProjection(camera, viewport)
        var found: (point: Vec2, cell: Int)? = nil
        for cell in 0..<base.level.cells.count where found == nil {
            guard let part = geometry.part(cell),
                  let centre = Self.screen(Self.anchor(.cell(cell), part: part, level: base.level), camera,
                                           viewport) else { continue }
            for j in 0..<64 where found == nil {
                let angle: Double = 2 * Double.pi * Double(j) / 64
                let direction: Vec2 = Vec2(cos(angle), sin(angle))
                var rho: Double = 1
                while rho < 200 {
                    let q: Vec2 = centre + direction * rho
                    rho += 0.5
                    guard let near = Self.screenNearest(q, part: part, viewProjection: vp, viewport: viewport),
                          near.distance >= 15 else { continue }
                    guard near.distance <= 15.5, Self.inside(q, viewport, margin: Self.edgeMargin) else { break }
                    let hit: BruteHit = Self.bruteForce(q, viewport: viewport, camera: camera, geometry: geometry,
                                                        level: base.level)
                    if hit.pick == .cell(cell) && !hit.geometric { found = (q, cell) }
                    break
                }
            }
        }
        guard let witness = found else {
            Issue.record("cas-001: no point 15 points off a plinth's silhouette outside every surface")
            return
        }
        var rig: Rig = base
        let picked: Pick = API.pick(at: witness.point, viewport: viewport, camera: camera,
                                    pickables: API.pickables(rig.snapshot), level: rig.level)
        #expect(picked == .cell(witness.cell), "the fallback picks plinth \(witness.cell)")
        var clock: Clock = Clock()
        _ = try Self.tap(&rig, at: witness.point, viewport: viewport, clock: &clock)
        #expect(rig.selection == "cell \(witness.cell)" && rig.sent.isEmpty, "the tap selects it, no action")
        print("PROBE picking-fallback cas-001 \(Self.text(witness.point)) cell \(witness.cell)")
    }

    // MARK: T-R03G0506-019 — readings and the camera (US3)

    /// Clarification 2: on every beam and cell of the four levels, at the start and the target stacks, the input
    /// map's texts equal the expected ones and the held word equals the judgement.
    @Test func readingsAgreeWithTheJudgement() throws {
        var beams: Int = 0
        for id in Self.transcriptLevels {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            for stacks in [level.startStacks, entry.target] {
                let judgement: SpireJudgement = Field.judge(level, stacks: stacks)
                for beam in 0..<level.beams.count {
                    let value: String = Self.beamValue(level, beam, stacks: stacks)
                    #expect(value.hasSuffix(judgement.matches[beam] ? "holds" : "differs"), "\(id) beam \(beam)")
                    #expect(Field.beamHolds(level, beam: beam, stacks: stacks) == judgement.matches[beam])
                    #expect(API.beamState(beam, level: level, stacks: stacks) == value, "\(id) beam \(beam): \(value)")
                    #expect(API.beamLabel(beam, level: level) == Self.beamLabel(level, beam))
                    #expect(API.beamReading(beam, level: level, stacks: stacks)
                            == Self.reading(Self.beamLabel(level, beam), value))
                    beams += 1
                }
                for cell in 0..<level.cells.count {
                    let wanted: String = Self.reading(Self.cellLabel(level, cell),
                                                      Self.cellValue(level, cell, stacks: stacks))
                    #expect(API.cellReading(cell, level: level, stacks: stacks) == wanted, "\(id) cell \(cell)")
                }
                if stacks == entry.target { #expect(judgement.isSolved, "\(id): the target solves") }
            }
        }
        #expect(beams == 2 * (2 + 4 + 5 + 5), "every beam of the four levels, start and target")
    }

    @Test func beamTapsReadTheJudgement() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in ["cas-021", "cas-081"] {
            var rig: Rig = try Rig(level: try Self.level(id))
            let level: Level = rig.level
            let before: String = rig.play.state.fingerprint
            var clock: Clock = Clock()
            for beam in 0..<level.beams.count {
                guard let p = Self.partPoint(rig.snapshot, level: level, wanted: .beam(beam), camera: rig.camera,
                                             viewport: viewport) else {
                    Issue.record("\(id): no visible point of beam \(beam)")
                    continue
                }
                let outputs: [Output] = try Self.tap(&rig, at: p, viewport: viewport, clock: &clock)
                var heard: [String] = []
                for output in outputs { heard += Self.spoken(API.feedback(output)) }
                let expected: String = Self.reading(Self.beamLabel(level, beam),
                                                    Self.beamValue(level, beam, stacks: rig.play.state.stacks))
                #expect(rig.selection == "beam \(beam)", "\(id): the tap selects beam \(beam)")
                #expect(heard == [expected], "\(id) beam \(beam): \(heard)")
                print("PROBE beam-reading \(id) \(beam) \(expected)")
            }
            #expect(rig.sent.isEmpty && rig.play.state.fingerprint == before, "\(id): beam taps send nothing")
        }
    }

    @Test func cellTapsReadTheStack() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let cases: [(String, [Int])] = [("cas-081", [7, 2, 0]), ("cas-041", [1, 8, 3])]
        for (id, cells) in cases {
            var rig: Rig = try Rig(level: try Self.level(id))
            var clock: Clock = Clock()
            for cell in cells {
                let spot9: Vec2 = try Self.point(rig, "cell \(cell)", viewport: viewport)
                let outputs: [Output] = try Self.tap(&rig, at: spot9,
                                                     viewport: viewport, clock: &clock)
                var heard: [String] = []
                for output in outputs { heard += Self.spoken(API.feedback(output)) }
                let expected: String = Self.reading(Self.cellLabel(rig.level, cell),
                                                    Self.cellValue(rig.level, cell, stacks: rig.play.state.stacks))
                #expect(rig.selection == "cell \(cell)", "\(id): the tap selects cell \(cell)")
                #expect(heard == [expected], "\(id) cell \(cell): \(heard)")
                #expect(API.cellLabel(cell, level: rig.level) == Self.cellLabel(rig.level, cell))
                #expect(API.cellValue(cell, level: rig.level, state: rig.play.state)
                        == Self.cellValue(rig.level, cell, stacks: rig.play.state.stacks))
            }
            #expect(rig.sent.isEmpty, "\(id): readings send nothing")
        }
    }

    @Test func cameraStaysWithinLimits() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in Self.transcriptLevels {
            var rig: Rig = try Rig(level: try Self.level(id))
            let before: String = rig.play.state.fingerprint
            var clock: Clock = Clock()
            let deltas: [Vec2] = [Vec2(2000, 0), Vec2(-4000, 0), Vec2(0, 2000), Vec2(0, -4000)]
            for index in 0..<deltas.count {
                let start: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                try Self.drag(&rig, from: start, by: deltas[index], moves: 40, viewport: viewport, clock: &clock)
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

    /// Analysis A1: a double tap on empty space resets exactly to `SphereFraming.authoredCamera(centre:radius:aspect:)`
    /// of the snapshot bounds at the viewport's aspect, landscape and portrait.
    @Test func doubleTapResetsToTheAuthoredView() throws {
        let fixture: Fixture = try Self.fixture.get()
        let landscape: Vec2 = Self.vec(fixture.viewport)
        let portrait: Vec2 = Vec2(landscape.y, landscape.x)
        for viewport in [landscape, portrait] {
            for id in ["cas-021", "cas-081"] {
                var rig: Rig = try Rig(level: try Self.level(id))
                API.reframe(&rig.interaction, viewport: viewport)
                let before: String = rig.play.state.fingerprint
                var clock: Clock = Clock()
                let spot10: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                try Self.drag(&rig, from: spot10, by: Vec2(120, 60),
                              moves: 8, viewport: viewport, clock: &clock)
                #expect(rig.orbit.isMoved, "\(id): the drag moved the camera")
                let spot11: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                let outputs: [Output] = try Self.doubleTap(&rig, at: spot11,
                                                           viewport: viewport, clock: &clock)
                var changed: Bool = false
                for output in outputs where API.cameraChanged(output) { changed = true }
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: rig.snapshot.boundsCentre,
                                                                         radius: rig.snapshot.boundsRadius,
                                                                         aspect: viewport.x / viewport.y)
                #expect(changed && !rig.orbit.isMoved, "\(id) \(Self.text(viewport)): the double tap resets")
                #expect(Self.sameView(rig.camera, authored), "\(id) \(Self.text(viewport)): the authored view")
                #expect(rig.sent.isEmpty && rig.play.state.fingerprint == before, "\(id): no action")
            }
        }
    }

    @Test func authoredOrbitCameraEqualsStillCamera() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.level(id))
            #expect(!rig.orbit.isMoved, "\(id): starts at the authored view")
            #expect(Self.sameView(rig.camera, Compiler.camera(rig.snapshot)), "\(id): the compiler's camera")
        }
    }

    // MARK: T-R03G0506-021 — play without touch (US4)

    /// The keyboard (Tab to the cell, digit and Return; Delete for a lift; digit and Escape for a cancelled carry) or
    /// accessibility (increment on the cell's element to the kind and activate; "Lift top disc"; the tray kind's
    /// element twice for a cancelled carry) transcript of a parity intent.
    static func nonTouch(_ spec: Spec, keyboard: Bool) throws -> Rig {
        guard let intent = spec.intent else { throw FixtureError.missing("\(spec.name): no intent") }
        let level: Level = try Self.level(spec.level)
        var rig: Rig = try Rig(level: level, setup: try parseActions(spec.setup ?? []))
        let cell: Int = intent.cell
        if intent.lift == true {
            if keyboard {
                _ = try rig.tabTo(cell)
                _ = try rig.key(API.lift)
            } else {
                _ = try rig.access(.named(liftAction), control: cell)
            }
            return rig
        }
        let kind: Int = intent.kind ?? 0
        let cancelled: Bool = spec.expect.actions.isEmpty
        if keyboard {
            _ = try rig.tabTo(cell)
            #expect(rig.selection == "cell \(cell)", "\(spec.name): Tab reaches cell \(cell)")
            _ = try rig.key(API.arm(kind))
            _ = try rig.key(cancelled ? API.clear : API.place)
        } else if cancelled {
            let element: Int = API.ids.trayElementBase + kind
            _ = try rig.access(.activate, control: element)
            #expect(rig.armed == kind, "\(spec.name): the tray element arms kind \(kind + 1)")
            _ = try rig.access(.activate, control: element)
        } else {
            var presses: Int = 0
            while rig.armed != kind && presses <= level.tray.count {
                _ = try rig.access(.increment, control: cell)
                presses += 1
            }
            #expect(rig.armed == kind, "\(spec.name): the element chose kind \(kind + 1)")
            _ = try rig.access(.activate, control: cell)
        }
        #expect(rig.armed == nil || !cancelled, "\(spec.name): nothing armed after the cancel")
        return rig
    }

    @Test func keyboardAndAccessibilityMatchTouch() throws {
        let fixture: Fixture = try Self.fixture.get()
        var keyboard: Int = 0
        var assistive: Int = 0
        for spec in fixture.transcripts where Self.parityKinds.contains(spec.kind) {
            let touch: Run = try Self.run(spec, fixture: fixture)
            #expect(touch.sent == spec.expect.actions, "\(spec.name): touch actions")
            for mode in [true, false] {
                let rig: Rig = try Self.nonTouch(spec, keyboard: mode)
                let name: String = spec.name + (mode ? " keyboard" : " accessibility")
                let same: Bool = Self.describe(rig.sent) == touch.sent
                    && rig.play.state.movesSpent == touch.rig.play.state.movesSpent
                    && rig.play.state.fingerprint == touch.fingerprint
                #expect(Self.describe(rig.sent) == touch.sent, "\(name): \(Self.describe(rig.sent))")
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
        #expect(table.count == 22, "22 bindings")
        var seen: Set<String> = []
        var kinds: Set<String> = []
        for row in table {
            let key: String = "\(row.input) \(row.modifiers.rawValue)"
            #expect(!seen.contains(key), "unique key \(key)")
            seen.insert(key)
            kinds.insert(API.kindName(row.command))
        }
        #expect(kinds.count == 14, "14 kinds of command: \(kinds.sorted())")
        let none: SceneKeyModifiers = []
        let shift: SceneKeyModifiers = [.shift]
        let command: SceneKeyModifiers = [.command]
        let shiftCommand: SceneKeyModifiers = [.shift, .command]
        let rows: [(String, SceneKeyModifiers, Key)] = [
            (SceneKeyInput.rightArrow, none, API.move(1, 0)), (SceneKeyInput.leftArrow, none, API.move(-1, 0)),
            (SceneKeyInput.upArrow, none, API.move(0, -1)), (SceneKeyInput.downArrow, none, API.move(0, 1)),
            ("\t", none, API.nextPlinth), ("\t", shift, API.previousPlinth),
            ("b", none, API.nextBeam), ("b", shift, API.previousBeam),
            ("\r", none, API.place), (SceneKeyInput.escape, none, API.clear),
            ("z", command, API.undo), ("z", shiftCommand, API.redo), ("r", command, API.restart),
            (" ", none, API.check), ("0", none, API.resetView),
        ]
        for (input, modifiers, wanted) in rows {
            let found: Key? = API.keyCommand(input: input, modifiers: modifiers)
            #expect(found == wanted, "\(input) \(modifiers.rawValue): \(String(describing: found))")
            #expect(SceneKeyBinding.command(in: table, input: input, modifiers: modifiers) == wanted)
        }
        for digit in 1...6 {
            #expect(API.keyCommand(input: String(digit), modifiers: none) == API.arm(digit - 1), "digit \(digit)")
        }
        var deletes: Int = 0
        for row in table where row.command == API.lift {
            #expect(row.input == "\u{8}" || row.input == "\u{7F}", "Delete is the lift key")
            #expect(row.modifiers == none)
            deletes += 1
        }
        #expect(deletes == 1, "one Delete binding")
        #expect(API.keyCommand(input: "7", modifiers: none) == nil, "no digit 7")
        #expect(API.keyCommand(input: "z", modifiers: none) == nil, "no bare z")
    }

    @Test func keyboardCommands() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let level: Level = try Self.level("cas-001")
        // Tab, digit, Return, then ⌘Z, ⇧⌘Z, ⌘R and Space; then 0 resets the view after a drag.
        var rig: Rig = try Rig(level: level)
        _ = try rig.tabTo(1)
        _ = try rig.key(API.arm(0))
        _ = try rig.key(API.place)
        #expect(Self.describe(rig.sent) == ["place 1 0 1"], "Tab, 1 and Return: one place")
        let keys: [Key] = [API.undo, API.redo, API.restart, API.check]
        let texts: [String] = ["undo 2", "redo 3", "restart 4", "commit 5"]
        for index in 0..<keys.count {
            let out: Output = try rig.key(keys[index])
            #expect(Self.describe(API.actions(out)) == [texts[index]], "\(texts[index])")
        }
        #expect(rig.refusals.isEmpty, "every command was accepted")
        var clock: Clock = Clock()
        let spot12: Vec2 = try Self.point(rig, "empty", viewport: viewport)
        try Self.drag(&rig, from: spot12, by: Vec2(60, 40), moves: 4,
                      viewport: viewport, clock: &clock)
        #expect(rig.orbit.isMoved, "the drag on empty space moved the camera")
        let before: String = rig.play.state.fingerprint
        let reset: Output = try rig.key(API.resetView)
        #expect(API.actions(reset).isEmpty && API.cameraChanged(reset), "0 resets the view and sends no action")
        #expect(!rig.orbit.isMoved && rig.play.state.fingerprint == before, "the authored view; play unchanged")
        // A digit above K does nothing.
        var digits: Rig = try Rig(level: level)
        _ = try digits.tabTo(4)
        _ = try digits.key(API.arm(2))
        _ = try digits.key(API.arm(5))
        #expect(digits.armed == nil, "digits 3 and 6 do nothing on a two-kind tray")
        _ = try digits.key(API.place)
        #expect(digits.sent.isEmpty, "Return with nothing armed does nothing")
        _ = try digits.key(API.clear)
        #expect(digits.selection == "none", "Escape with nothing armed clears the selection")
        _ = try digits.key(API.lift)
        #expect(digits.sent.isEmpty, "Delete with no plinth selected does nothing")
        // Arrows over cas-001 (2 × 3): from nothing to cell 0, then along the grid without wrapping.
        var arrows: Rig = try Rig(level: level)
        let moves: [(Int, Int, Int)] = [(1, 0, 0), (1, 0, 1), (0, 1, 4), (1, 0, 5), (1, 0, 5), (0, 1, 5),
                                        (0, -1, 2), (-1, 0, 1)]
        for (dx, dy, cell) in moves {
            let out: Output = try arrows.key(API.move(dx, dy))
            #expect(arrows.selection == "cell \(cell)", "arrow (\(dx), \(dy)) selects cell \(cell)")
            let expected: String = Self.reading(Self.cellLabel(level, cell),
                                                Self.cellValue(level, cell, stacks: arrows.play.state.stacks))
            #expect(Self.spoken(API.feedback(out)) == [expected], "arrow reads cell \(cell)")
        }
        #expect(arrows.sent.isEmpty, "arrows send nothing")
        // Tab and ⇧Tab visit the plinths of cas-041 in row-major order, wrapping.
        var tab: Rig = try Rig(level: try Self.level("cas-041"))
        let plinths: [Int] = [0, 2, 3, 4, 5, 7, 9, 11]
        _ = try tab.key(API.previousPlinth)
        #expect(tab.selection == "cell 11", "⇧Tab from nothing: the last plinth")
        for cell in plinths + [0] {
            _ = try tab.key(API.nextPlinth)
            #expect(tab.selection == "cell \(cell)", "Tab reaches cell \(cell)")
        }
        _ = try tab.key(API.previousPlinth)
        #expect(tab.selection == "cell 11", "⇧Tab wraps")
        // B and ⇧B cycle the beams of cas-081 and read them.
        var beams: Rig = try Rig(level: try Self.level("cas-081"))
        let count: Int = beams.level.beams.count
        let sequence: [Key] = [API.nextBeam, API.nextBeam, API.previousBeam, API.previousBeam]
        let wanted: [Int] = [0, 1, 0, count - 1]
        for index in 0..<sequence.count {
            let out: Output = try beams.key(sequence[index])
            let beam: Int = wanted[index]
            #expect(beams.selection == "beam \(beam)", "beam \(beam) selected")
            let expected: String = Self.reading(Self.beamLabel(beams.level, beam),
                                                Self.beamValue(beams.level, beam, stacks: beams.play.state.stacks))
            #expect(Self.spoken(API.feedback(out)) == [expected], "B reads beam \(beam)")
        }
        #expect(beams.sent.isEmpty, "selection sends nothing")
        // The accessibility custom actions reach undo, redo, restart and check, and the container resets the view.
        var custom: Rig = try Rig(level: level)
        _ = try custom.access(.increment, control: 1)
        _ = try custom.access(.activate, control: 1)
        for name in Self.commonActions { _ = try custom.access(.named(name), control: 1) }
        #expect(Self.describe(custom.sent) == ["place 1 0 1", "undo 2", "redo 3", "restart 4", "commit 5"],
                "custom actions: \(Self.describe(custom.sent))")
        let spot13: Vec2 = try Self.point(custom, "empty", viewport: viewport)
        try Self.drag(&custom, from: spot13, by: Vec2(60, 40),
                      moves: 4, viewport: viewport, clock: &clock)
        let resetOut: Output = try custom.access(.resetView, control: 0)
        #expect(API.cameraChanged(resetOut) && !custom.orbit.isMoved, "Reset view returns to the authored view")
    }

    @Test func accessibilityControls() throws {
        for id in Self.transcriptLevels {
            let rig: Rig = try Rig(level: try Self.level(id))
            let level: Level = rig.level
            let state: State = rig.play.state
            let controls: [ObjectControl] = API.controls(level: level, state: state, armed: nil)
            #expect(controls.count == level.cells.count + level.tray.count + level.beams.count,
                    "\(id): one element per cell, tray kind and beam")
            var byID: [Int: ObjectControl] = [:]
            for control in controls {
                #expect(byID[control.id] == nil, "\(id): unique id \(control.id)")
                byID[control.id] = control
            }
            let common: Set<String> = Set(Self.commonActions)
            for cell in 0..<level.cells.count {
                guard let control = byID[cell] else {
                    Issue.record("\(id): no element for cell \(cell)")
                    continue
                }
                #expect(control.label == Self.cellLabel(level, cell), "\(id) cell \(cell): \(control.label)")
                #expect(control.value == Self.cellValue(level, cell, stacks: state.stacks),
                        "\(id) cell \(cell): \(control.value)")
                var actions: Set<String> = common
                if level.cells[cell].kind == .plinth {
                    #expect(control.kind == .adjustable, "\(id) cell \(cell): adjustable")
                    if !state.stacks.cells[cell].isEmpty { actions.insert(Self.liftAction) }
                } else {
                    #expect(control.kind == .staticElement, "\(id) cell \(cell): static")
                }
                #expect(Set(control.actions) == actions && control.actions.count == actions.count,
                        "\(id) cell \(cell): \(control.actions)")
            }
            for kind in 0..<level.tray.count {
                guard let control = byID[API.ids.trayElementBase + kind] else {
                    Issue.record("\(id): no element for tray kind \(kind)")
                    continue
                }
                let label: String = Self.kindLabel(level, kind)
                #expect(control.label == label && API.kindLabel(kind, level: level) == label,
                        "\(id) kind \(kind): \(control.label)")
                #expect(control.value == Self.kindValue(state, kind, armed: nil), "\(id) kind \(kind)")
                #expect(control.kind == .button && Set(control.actions) == common, "\(id) kind \(kind)")
            }
            for beam in 0..<level.beams.count {
                guard let control = byID[API.ids.beamBase + beam] else {
                    Issue.record("\(id): no element for beam \(beam)")
                    continue
                }
                #expect(control.label == Self.beamLabel(level, beam), "\(id) beam \(beam): \(control.label)")
                #expect(control.value == Self.beamValue(level, beam, stacks: state.stacks), "\(id) beam \(beam)")
                #expect(control.kind == .staticElement && Set(control.actions) == common, "\(id) beam \(beam)")
            }
            // With kind 1 armed: its tray value says so, and a plinth's value names the kind to place.
            let armed: [ObjectControl] = API.controls(level: level, state: state, armed: 0)
            for control in armed where control.id == API.ids.trayElementBase {
                #expect(control.value == Self.kindValue(state, 0, armed: 0) && control.value.hasSuffix(", armed"))
            }
            for control in armed where control.id < level.cells.count && level.cells[control.id].kind == .plinth {
                #expect(control.value.hasSuffix("; to place: kind 1"), "\(id) cell \(control.id): \(control.value)")
            }
        }
    }

    // MARK: T-R03G0506-023 — clear answers to impossible moves (US5)

    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        var reasons: Set<String> = []
        var count: Int = 0
        for spec in fixture.transcripts where spec.kind == "refusal" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            for refusal in run.rig.refusals {
                reasons.insert(refusal.rejection.reason.rawValue)
                let cues: [String] = Self.cueNames(refusal.feedback)
                let shown: Bool = cues == [refusal.rejection.cue.rawValue]
                    || (refusal.rejection.cue == .none && cues.isEmpty)
                #expect(shown, "\(spec.name): the feedback carries \(refusal.rejection.cue.rawValue): \(cues)")
            }
            print("PROBE interaction-transcript \(spec.name) \(run.fingerprint)")
            count += 1
        }
        #expect(count == 14, "the refusal transcripts")
        #expect(reasons == Self.allReasons, "one refusal per reason: missing \(Self.allReasons.subtracting(reasons))")
        // The fixed table (research D11).
        let level: Level = try Self.level("cas-001")
        let table: [(SpireRejectReason, String?)] = [
            (.rock, "Rocks hold no discs"), (.fixedSpire, "Fixed spires cannot change"),
            (.stackFull, "That plinth is full"), (.stackEmpty, "That plinth is empty"),
            (.budgetExhausted, SceneAnnouncements.noMovesLeft), (.nothingToUndo, SceneAnnouncements.nothingToUndo),
            (.nothingToRedo, SceneAnnouncements.nothingToRedo), (.staleTick, nil),
            (.unknownControl, SceneAnnouncements.notPossible), (.unknownKind, SceneAnnouncements.notPossible),
        ]
        for (reason, text) in table {
            #expect(API.refusalText(reason, cell: 1, kind: nil, level: level) == text, "\(reason.rawValue)")
        }
        #expect(API.refusalText(.trayEmpty, cell: nil, kind: 1, level: level) == "Kind 2: none left")
        #expect(API.levelEndedText(.solved) == SceneAnnouncements.solved)
        #expect(API.levelEndedText(.failed(.noMovesLeft)) == SceneAnnouncements.outOfMoves)
    }

    /// A tap that would place on a solved level explains it and sends nothing (US5 AC4).
    @Test func endedLevelTapsExplain() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        let level: Level = try Self.level("cas-001")
        let setup: [Action] = try Self.parseActions(["place 1 0 1", "commit 2"])
        var rig: Rig = try Rig(level: level, setup: setup)
        #expect(rig.play.state.status == .solved, "cas-001's witness solves")
        var clock: Clock = Clock()
        let spot14: Vec2 = try Self.point(rig, "slot 0", viewport: viewport)
        _ = try Self.tap(&rig, at: spot14, viewport: viewport,
                         clock: &clock)
        let spot15: Vec2 = try Self.point(rig, "cell 4", viewport: viewport)
        let outputs: [Output] = try Self.tap(&rig, at: spot15,
                                             viewport: viewport, clock: &clock)
        var heard: [String] = []
        for output in outputs { heard += Self.spoken(API.feedback(output)) }
        #expect(heard == [SceneAnnouncements.solved], "the tap explains: \(heard)")
        _ = try rig.key(API.place)
        #expect(rig.sent.isEmpty, "no action on a solved level")
    }

    // MARK: T-R03G0506-025 — replay and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.outcome == second.outcome, "\(spec.name): the same outputs twice")
            let played: [Action] = first.setup + first.rig.sent
            let digest: String = ColorAlchemySpiresReplay.digest(first.level, actions: played)
            let expected: [Action] = first.setup + (try Self.parseActions(spec.expect.actions))
            #expect(digest == ColorAlchemySpiresReplay.digest(first.level, actions: expected),
                    "\(spec.name): the replay digest of the expected actions")
            lines += "\(spec.name) \(first.fingerprint) \(digest)\n"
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
}
