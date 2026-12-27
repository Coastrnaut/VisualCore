// BesselFountainInteractionTests — feature R03-G07-06 T-R03G0706-012, 014, 016, 017, 019, 021 and 023 (agent E)
// (FR-R03G0706-001 … 011; SC-R03G0706-001 … 006; spec US1 … US5, Edge Cases and Counterexamples 1 … 3; research
// D1 … D7, D9, D10; data-model.md; contracts/interaction.md §BesselFountainScene). Host tests of the pure Bessel
// Fountain input controller, modelled on GradientLocksmithInteractionTests (R03-G06-06).
//
// Fixture: Fixtures/interaction-transcripts.json (schema 1, sorted keys, viewport 844 × 390, synthetic timestamps).
// Per transcript a name, a kind (modePlus, levelMinus, longSweep, returned — the 16 touch intents of SC-001 —, edge,
// blocked or refusal), a level, optional setup actions applied to the play first, the parity intent (slot, dial and
// direction, 0 for a sweep returned to 0), a note with the derivation of the expected values, and steps:
//   - `pointer` {id, phase, at, offset}: `at` names "dial s mode", "dial s level", "crown c", "slab l", "water k",
//     "pump", "rim", "empty" or "here" (the pointer's last point);
//   - `sweep` {direction, points}: the finger moves `points` points of twist travel in moves of at most 8 points:
//     along screen +x (× direction) when the dial taken at touch-down has no usable ring twist (the level dial always;
//     the mode dial when `twist(slot:…)` is nil or the finger is within the touch radius of its centre), else along
//     the screen circle about the ring's projected centre through the finger, in the sense whose shared travel is
//     +direction (research D3, D9: sweeps are expressed by intent, so a framing change does not break them);
//   - `drift` {slot, dial, minTravel}: three moves onto the named dial's point, the x kept at least `minTravel` points
//     right of the touch-down (counterexample 2);
//   - `cancel` (the system cancel); `key` {command}; `accessibility` {id, action}; `forge` {action} (an action no
//     input produced); `time` {t}; `tick` {n} (the presenter's tick);
// and per step optional checks after it: `selection` ("dial s mode", "dial s level", "crown c", "slab l", "none"),
// `pending` ("s <dial> k", "s <dial> k refused <reason>" or "none"), `preview` ("s <dial> k":
// `BesselFountainPlay.stepped(level, setting: state, slot: s, dial:, direction: k)`, or "none"), `pick` (what the
// independent ray test and the controller's `pick` both name at the pointer's last point). Expected: the sent actions
// as
// text ("step slot.s.<dial> ±d t", "… as <control>" for a non-canonical control, "undo t", "redo t", "restart t",
// "commit t"), the moves spent, the refusals ("<reason> <cue>") with their announcements, and where given every
// announcement, every cue and whether the camera moved. Announcements starting with "@" name a shared text. The final
// fingerprint and the replay digest are not stored: they are recomputed by a fresh `BesselFountainPlay` and
// `BesselFountainReplay.digest` applying setup + expected actions (independent of the controller), and all of them are
// hashed into the pinned `PROBE interaction-digest`.
//
// Pointer locations are computed, never stored. A named part resolves to the projected centroid of one of its
// triangles, nearest the part's anchor first, that the independent ray test names as that part by a surface hit;
// "empty" is the first point of a coarse scan the ray test names empty. The ray test: a ray against every part's
// triangles (emitter s id s, crowns 100, lids 200, water 300, pump 400, rim 500; research D2), nearest in depth (ties
// within 1e-9 · max(1, t): the lower id). An emitter hit is the mode dial below the world height b + 0.12 (b the
// plinth height 0.10 / 0.16 / 0.28 of the slot's kind) and the level dial at or above it; a crowns hit the crown whose
// ring radius 0.25 k is nearest the hit's distance r = √(x² + z²) from the axis (ties: the lower crown); a lids hit the
// slab of `lidSlabs` whose span [0.25 first − 0.125, 0.25 last + 0.125] holds r, else the nearest span (ties: lower);
// a water hit the ring nearest r. Without a surface hit, the emitter, crowns or lids part whose projected triangles
// come nearest within 22 points (an emitter by that fallback is its mode dial).
//
// The harness plays the presenter: it applies every returned action to `BesselFountainPlay` at a tick that starts
// after the setup's last tick and grows by 1 per sent action, recompiles the snapshot (tier 0, `FountainSceneCache`)
// when the setting changes, reports an accepted action with `accepted(_:state:)` and a refusal with
// `rejected(_:action:state:)`. Taps start 1 s after the previous event; moves are 0.02 s apart.
//
// API (contracts/interaction.md). Every call goes through `API` below, so a rename is one edit. Behaviour these tests
// rely on (spec clarifications, FR-R03G0706-004, 007, 009, research D7, D10): a tap or selection announces a text that
// contains the part's value (`slotValue`, `crownValue`, `slabValue`, `ringValue`, `pumpValue`) and its label
// ("Slot s + 1", "Crown at ring k", "Lid over rings a to b"); values carry the fragments of D10 (checked here from
// independent arithmetic); refusal and commit texts are the spec's fixed table; "Select a slot first" for arrows with
// no slot selected. Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
// R03-G08-06 T-R03G0806-007 (agent C1) (research D8, lift M6): the oracle geometry (view-projection, screen point,
// inside-with-margin, ray-box slab test, two-sided Möller–Trumbore entry) is the shared `SceneTestGeometry`
// (VisualCoreScenes, SceneInputTestKit.swift), whose bodies equal the copies this file kept until then.
import BesselFountainCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import BesselFountainScene

@Suite("BesselFountainInteraction")
struct BesselFountainInteractionTests {
    typealias Level = BesselFountainLevel
    typealias Snapshot = FountainSceneSnapshot
    typealias Action = BesselFountainAction
    typealias State = BesselFountainState
    typealias Play = BesselFountainPlay
    typealias Compiler = BesselFountainSceneCompiler
    typealias Interaction = BesselFountainInteraction
    typealias Output = FountainInteractionOutput
    typealias Feedback = FountainFeedback
    typealias Key = FountainKeyCommand
    typealias Pick = FountainPick
    typealias Entry = FountainCurriculumEntry

    // MARK: Constants

    /// The pinned interaction digest (T-R03G0706-023): the value printed as `PROBE interaction-digest <hex>`. Empty
    /// until the lead pins it after two agreeing host runs; the test asserts only when it is not empty.
    static let pinnedInteractionDigest: String =
        "f7e94ab2cdbe9eb40f9dfa6e007656f40f5e59c5dd9f9c3e7985d9576a468ce1"
    /// The shared picker's minimum touch radius and the standard step travel (data-model.md), points.
    static let touchRadius: Double = 22
    static let stepTravel: Double = 24
    /// The levels of the touch transcripts, the readings and the picking lattice (SC-001 … 004).
    static let transcriptLevels: [String] = ["bf-001", "bf-021", "bf-041", "bf-081"]
    static let readingLevels: [String] = ["bf-001", "bf-021", "bf-041", "bf-061", "bf-081"]
    static let pickingLevels: [String] = ["bf-021", "bf-041", "bf-081"]
    /// Every level a fixture transcript may name.
    static let fixtureLevels: Set<String> = ["bf-001", "bf-021", "bf-041", "bf-044", "bf-061", "bf-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a resolved point keeps from the viewport edge, points.
    static let edgeMargin: Double = 20
    /// The most candidate triangles tried per named part.
    static let candidateLimit: Int = 600
    /// The longest pointer move of a sweep, points.
    static let sweepMove: Double = 8
    /// The custom actions of every steppable dial element (research D7).
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The input settings' reason code.
    static let inputReasonCode: String = "r3-g07.input"
    /// World geometry of R03-G07-04 (written independently): ring pitch, slot radius, the dial split above the plinth,
    /// the mode-bead circle and its height above the plinth, the slab margin of the split, one height unit.
    static let ringPitch: Double = 0.25
    static let slotRadius: Double = 4.80
    static let dialSplit: Double = 0.12
    static let modeCircle: Double = 0.24
    static let modeBeadHeight: Double = 0.06
    static let slabHalfPitch: Double = 0.125
    static let heightUnit: Double = 0.000244140625
    /// Pick ids of research D2 and element ids of research D7.
    static let crownsID: Int = 100
    static let lidsID: Int = 200
    static let waterID: Int = 300
    static let pumpID: Int = 400
    static let rimID: Int = 500
    static let modeElementBase: Int = 1000
    static let crownElementBase: Int = 2000
    static let slabElementBase: Int = 3000
    /// The fixture's transcript kinds.
    static let parityKinds: Set<String> = ["modePlus", "levelMinus", "longSweep", "returned"]
    static let allKinds: Set<String> = parityKinds.union(["edge", "blocked", "refusal"])
    /// Every refusal reason of the rules (SC-R03G0706-005).
    static let allReasons: Set<String> = ["levelEnded", "staleTick", "unknownControl", "fixedSlot", "modeLocked",
                                          "badDirection", "budgetExhausted", "levelLimit", "pumpOverrun",
                                          "nothingToUndo", "nothingToRedo"]
    /// Fixed texts of the spec (clarifications, FR-R03G0706-007).
    static let minus: String = "\u{2212}"
    static let plusMinus: String = "\u{00B1}"
    static let selectSlotFirst: String = "Select a slot first"
    static let pumpFull: String = "The pump is full \u{2014} lower another slot first"
    static let impossibleText: String = "No setting raises this fountain"

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Assumed API (one place for every call of agent D's pure layer)

    /// Every call of an assumed signature; the lead aligns the names here.
    enum API {
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            BesselFountainInteraction(level: level, snapshot: snapshot, settings: FountainInputSettings.standard,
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

        static func preview(_ interaction: Interaction, _ state: State) -> FountainSetting? {
            interaction.previewSetting(state)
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

        /// "dial s mode", "dial s level", "crown c", "slab l" or "none" (0-based).
        static func describe(selection: FountainSelection?) -> String {
            guard let selection else { return "none" }
            switch selection {
            case .dial(let slot, let dial): return "dial \(slot) \(dial.rawValue)"
            case .crown(let crown): return "crown \(crown)"
            case .slab(let slab): return "slab \(slab)"
            }
        }

        /// "s <dial> k", "s <dial> k refused <reason>" or "none" (a count of 0 reads as none, as the output reports).
        static func describe(pending: FountainPendingStep?) -> String {
            guard let pending, pending.count != 0 else { return "none" }
            let base: String = "\(pending.slot) \(pending.dial.rawValue) \(pending.count)"
            guard let refused = pending.refused else { return base }
            return base + " refused " + refused.rawValue
        }

        static func actions(_ output: Output) -> [Action] { output.actions }
        static func feedback(_ output: Output) -> [Feedback] { output.feedback }
        static func cameraChanged(_ output: Output) -> Bool { output.cameraChanged }
        static func outputSelection(_ output: Output) -> String { describe(selection: output.selection) }
        static func outputPending(_ output: Output) -> String { describe(pending: output.pending) }

        static func pickables(_ snapshot: Snapshot) -> [Pickable] {
            BesselFountainPicking.pickables(snapshot)
        }

        static func elementPickables(_ snapshot: Snapshot, level: Level) -> [Pickable] {
            BesselFountainPicking.elementPickables(snapshot, level: level)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable],
                         level: Level) -> Pick {
            BesselFountainPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                       level: level, touchRadius: BesselFountainInteractionTests.touchRadius)
        }

        static func dial(slot: Int, point: Vec3, meshFallback: Bool, level: Level) -> FountainDial {
            BesselFountainPicking.dial(slot: slot, point: point, meshFallback: meshFallback, level: level)
        }

        static func crown(nearest point: Vec3, level: Level) -> Int? {
            BesselFountainPicking.crown(nearest: point, level: level)
        }

        static func slab(nearest point: Vec3, level: Level) -> Int? {
            BesselFountainPicking.slab(nearest: point, level: level)
        }

        static func ring(nearest point: Vec3, level: Level) -> Int {
            BesselFountainPicking.ring(nearest: point, level: level)
        }

        static func twist(slot: Int, level: Level, viewport: Vec2, camera: OrbitCamera) -> RingTwist? {
            BesselFountainPicking.twist(slot: slot, level: level, viewport: viewport, camera: camera,
                                        minimumExtent: BesselFountainInteractionTests.touchRadius)
        }

        static func target(_ pick: Pick, level: Level) -> String {
            describe(target: BesselFountainPicking.target(pick, level: level))
        }

        static func describe(control: FountainControl) -> String {
            switch control {
            case .dial(let slot, let dial): return "dial \(slot) \(dial.rawValue)"
            case .crown(let crown): return "crown \(crown)"
            case .slab(let slab): return "slab \(slab)"
            case .water(let ring): return "water \(ring)"
            case .pump: return "pump"
            }
        }

        /// "control <c> limit <n>", "selectable <c>", "blocker" or "empty" (the ring twist is the controller's).
        static func describe(target: TwistTarget<FountainControl>) -> String {
            switch target {
            case .control(let control, _, let limit):
                return "control " + describe(control: control) + " limit \(limit)"
            case .selectable(let control):
                return "selectable " + describe(control: control)
            case .blocker:
                return "blocker"
            case .empty:
                return "empty"
            }
        }

        static var ids: [Int] {
            [BesselFountainPicking.crownsID, BesselFountainPicking.lidsID, BesselFountainPicking.waterID,
             BesselFountainPicking.pumpID, BesselFountainPicking.rimID]
        }

        static var dialSplit: Double { BesselFountainPicking.dialSplit }

        static var bindings: [SceneKeyBinding<Key>] {
            BesselFountainInputMap.bindings
        }

        static func keyCommand(input: String, modifiers: SceneKeyModifiers) -> Key? {
            BesselFountainInputMap.command(input: input, modifiers: modifiers)
        }

        static func controls(level: Level, state: State) -> [ObjectControl] {
            BesselFountainInputMap.controls(level: level, state: state)
        }

        static func slotValue(_ slot: Int, level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.slotValue(slot, level: level, setting: setting)
        }

        static func crownValue(_ crown: Int, level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.crownValue(crown, level: level, setting: setting)
        }

        static func slabValue(_ slab: Int, level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.slabValue(slab, level: level, setting: setting)
        }

        static func ringValue(_ ring: Int, level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.ringValue(ring, level: level, setting: setting)
        }

        static func pumpValue(level: Level, setting: FountainSetting) -> String {
            BesselFountainInputMap.pumpValue(level: level, setting: setting)
        }

        static func refusalText(_ reason: FountainRejectReason, slot: Int?, level: Level, state: State) -> String? {
            BesselFountainInputMap.refusalText(reason, slot: slot, level: level, state: state)
        }

        static func commitText(_ status: FountainStatus) -> String? {
            BesselFountainInputMap.commitText(status)
        }

        /// The internal flow entry (`@testable`): applies forged shared-flow events (plan.md fail-closed paths).
        static func applyFlow(_ interaction: inout Interaction, _ events: [TwistGestureEvent<FountainControl>],
                              state: State, tick: Int) -> Output {
            interaction.apply(TwistGestureOutput<FountainControl>(events: events), state: state, tick: tick)
        }

        static func standardSettings() -> (stepTravel: Double, touchRadius: Double, highlightGain: Double) {
            let standard: FountainInputSettings = FountainInputSettings.standard
            return (standard.stepTravel, standard.touchRadius, standard.highlightGain)
        }

        /// nil when the settings are accepted, else "<name> <reason code>".
        static func settingsRefusal(_ stepTravel: Double, _ touchRadius: Double, _ highlightGain: Double) -> String? {
            do {
                _ = try FountainInputSettings(stepTravel: stepTravel, touchRadius: touchRadius,
                                              highlightGain: highlightGain)
                return nil
            } catch {
                switch error {
                case .setting(let name, _): return name + " " + error.reasonCode
                }
            }
        }

        static let nextSlot: Key = .nextSlot
        static let previousSlot: Key = .previousSlot
        static let nextCrown: Key = .nextCrown
        static let previousCrown: Key = .previousCrown
        static let nextSlab: Key = .nextSlab
        static let previousSlab: Key = .previousSlab
        static let modePlus: Key = .step(dial: .mode, direction: 1)
        static let modeMinus: Key = .step(dial: .mode, direction: -1)
        static let levelPlus: Key = .step(dial: .level, direction: 1)
        static let levelMinus: Key = .step(dial: .level, direction: -1)
        static let clearSelection: Key = .clearSelection
        static let undo: Key = .undo
        static let redo: Key = .redo
        static let restart: Key = .restart
        static let check: Key = .check
        static let resetView: Key = .resetView

        /// The case name of a command (payloads dropped), for counting kinds.
        static func kindName(_ key: Key) -> String {
            switch key {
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

    /// The intent of a parity transcript: slot, dial ("mode" or "level") and direction (0: returned to 0).
    struct Intent: Decodable, Sendable {
        let slot: Int
        let dial: String
        let direction: Int
    }

    /// One input of a transcript and the checks after it.
    struct Step: Decodable, Sendable {
        let op: String
        let id: Int?
        let phase: String?
        let at: String?
        let offset: [Double]?
        let direction: Int?
        let points: Double?
        let slot: Int?
        let dial: String?
        let minTravel: Double?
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
    static let loaded: Result<FountainCurriculum, FountainCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<FountainCurriculum, FountainCurriculumError> {
        do {
            return .success(try FountainCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: FountainCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// bf-001's basin marked certified impossible (no curriculum level carries the flag; T-021 needs one).
    static func impossibleLevel() throws -> Level {
        let base: Level = try level("bf-001")
        return try Level(id: "r03-g07-06-impossible", rings: base.rings, limit: base.limit, pump: base.pump,
                         slots: base.slots, crowns: base.crowns, lids: base.lids, budget: base.budget,
                         certifiedImpossible: true)
    }

    // MARK: Actions and feedback as text

    /// The action of "step slot.s.<dial> ±d t [as <control>]", "undo t", "redo t", "restart t" or "commit t".
    static func parseAction(_ text: String) -> Action? {
        let parts: [String] = text.split(separator: " ").map { (part: Substring) -> String in String(part) }
        guard let name = parts.first else { return nil }
        if name == "step" {
            guard parts.count == 4 || (parts.count == 6 && parts[4] == "as") else { return nil }
            let control: [String] = parts[1].split(separator: ".").map { (part: Substring) -> String in String(part) }
            guard control.count == 3, control[0] == "slot", let slot = Int(control[1]),
                  let dial = FountainDial(rawValue: control[2]), let direction = Int(parts[2]),
                  let tick = Int(parts[3]) else { return nil }
            let id: String = parts.count == 6 ? parts[5] : parts[1]
            return .step(slot: slot, dial: dial, direction: direction, control: id, tick: tick)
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
        case .step(let slot, let dial, let direction, let control, let tick):
            let sign: String = direction > 0 ? "+\(direction)" : "\(direction)"
            let canonical: String = Action.controlID(slot: slot, dial: dial)
            return "step \(canonical) \(sign) \(tick)" + (control == canonical ? "" : " as \(control)")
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

    /// The key command of a fixture text (a case name; modePlus … levelMinus for the arrows).
    static func parseKey(_ text: String) -> Key? {
        let names: [String] = ["nextSlot", "previousSlot", "nextCrown", "previousCrown", "nextSlab", "previousSlab",
                               "modePlus", "modeMinus", "levelPlus", "levelMinus", "clearSelection", "undo", "redo",
                               "restart", "check", "resetView"]
        let keys: [Key] = [API.nextSlot, API.previousSlot, API.nextCrown, API.previousCrown, API.nextSlab,
                           API.previousSlab, API.modePlus, API.modeMinus, API.levelPlus, API.levelMinus,
                           API.clearSelection, API.undo, API.redo, API.restart, API.check, API.resetView]
        for index in 0..<names.count where names[index] == text { return keys[index] }
        return nil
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
        case "@levelEndedSolved": return SceneAnnouncements.levelEnded(failed: false)
        case "@levelEndedFailed": return SceneAnnouncements.levelEnded(failed: true)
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

    /// The announcements of `feedback`.
    static func spoken(_ feedback: [Feedback]) -> [String] {
        var texts: [String] = []
        for item in feedback {
            if case .announce(let text) = item { texts.append(text) }
        }
        return texts
    }

    /// The cue names of `feedback` (the cue's raw value).
    static func cueNames(_ feedback: [Feedback]) -> [String] {
        var names: [String] = []
        for item in feedback {
            if case .cue(let cue) = item { names.append(cue.rawValue) }
        }
        return names
    }

    /// The cue names other than "none" (a rules-side refusal may carry the none cue).
    static func visibleCues(_ feedback: [Feedback]) -> [String] {
        var names: [String] = []
        for name in cueNames(feedback) where name != FountainCue.none.rawValue { names.append(name) }
        return names
    }

    static func describe(feedback: [Feedback]) -> [String] {
        var texts: [String] = []
        for item in feedback {
            switch item {
            case .cue(let cue): texts.append("cue " + cue.rawValue)
            case .announce(let text): texts.append("announce " + text)
            }
        }
        return texts
    }

    /// A pick as text: "dial s mode", "dial s level", "crown c", "slab l", "water k", "pump", "rim" or "none".
    static func describe(pick: Pick) -> String {
        switch pick {
        case .dial(let slot, let dial): return "dial \(slot) \(dial.rawValue)"
        case .crown(let crown): return "crown \(crown)"
        case .slab(let slab): return "slab \(slab)"
        case .water(let ring): return "water \(ring)"
        case .pump: return "pump"
        case .rim: return "rim"
        case .none: return "none"
        }
    }

    /// The pick of a fixture text.
    static func parsePick(_ text: String) -> Pick? {
        let parts: [Substring] = text.split(separator: " ")
        if parts.count == 1 {
            switch parts[0] {
            case "pump": return .pump
            case "rim": return .rim
            case "none": return Pick.none
            default: return nil
            }
        }
        if parts.count == 3, parts[0] == "dial", let slot = Int(parts[1]),
           let dial = FountainDial(rawValue: String(parts[2])) {
            return .dial(slot: slot, dial: dial)
        }
        guard parts.count == 2, let index = Int(parts[1]) else { return nil }
        switch parts[0] {
        case "crown": return .crown(index)
        case "slab": return .slab(index)
        case "water": return .water(ring: index)
        default: return nil
        }
    }

    // MARK: Fountain geometry and texts (R03-G07-04 and the spec's table, written independently)

    /// The plinth height of a slot kind: fixed 0.10, amplitude 0.16, full 0.28.
    static func plinth(_ kind: SlotKind) -> Double {
        switch kind {
        case .fixed: return 0.10
        case .amplitude: return 0.16
        case .full: return 0.28
        }
    }

    /// The centre of slot `slot` on the rest plane: radius 4.80 at θ = π/4 + slot · π/2 clockwise from north (−z).
    static func slotCentre(_ slot: Int) -> Vec3 {
        let theta: Double = Double.pi / 4 + Double(slot) * Double.pi / 2
        return Vec3(slotRadius * sin(theta), 0, -slotRadius * cos(theta))
    }

    /// The world height of `units` height units.
    static func worldHeight(_ units: Int) -> Double {
        Double(units) * heightUnit
    }

    /// The distance of `point` from the world y axis.
    static func radial(_ point: Vec3) -> Double {
        (point.x * point.x + point.z * point.z).squareRoot()
    }

    /// The slabs the lids part draws (the scene's own merge of R03-G07-04 research D4).
    static func slabs(_ level: Level) -> [FountainLid] {
        Compiler.lidSlabs(level.lids)
    }

    /// The crown whose ring radius is nearest `r` (ties: the lower crown), nil without crowns.
    static func nearestCrown(_ r: Double, level: Level) -> Int? {
        var best: Int? = nil
        var bestDistance: Double = Double.infinity
        for index in 0..<level.crowns.count {
            let distance: Double = abs(ringPitch * Double(level.crowns[index].ring) - r)
            if distance < bestDistance {
                best = index
                bestDistance = distance
            }
        }
        return best
    }

    /// The slab whose span [0.25 first − 0.125, 0.25 last + 0.125] holds `r`, else the nearest span (ties: lower).
    static func nearestSlab(_ r: Double, level: Level) -> Int? {
        var best: Int? = nil
        var bestDistance: Double = Double.infinity
        let spans: [FountainLid] = slabs(level)
        for index in 0..<spans.count {
            let low: Double = ringPitch * Double(spans[index].first) - slabHalfPitch
            let high: Double = ringPitch * Double(spans[index].last) + slabHalfPitch
            let distance: Double = r < low ? low - r : (r > high ? r - high : 0)
            if distance < bestDistance {
                best = index
                bestDistance = distance
            }
        }
        return best
    }

    /// The ring 0 … R whose radius is nearest `r` (ties: the lower ring).
    static func nearestRing(_ r: Double, level: Level) -> Int {
        var best: Int = 0
        var bestDistance: Double = Double.infinity
        for ring in 0...level.rings {
            let distance: Double = abs(ringPitch * Double(ring) - r)
            if distance < bestDistance {
                best = ring
                bestDistance = distance
            }
        }
        return best
    }

    /// The pick of part id `id` hit at `point` (`fallback`: found by the 22-point screen fallback).
    static func pickOf(_ id: Int, point: Vec3, fallback: Bool, level: Level) -> Pick {
        if id >= 0 && id < level.slots.count {
            let split: Double = plinth(level.slots[id].kind) + dialSplit
            let upper: Bool = !fallback && point.y >= split
            return .dial(slot: id, dial: upper ? .level : .mode)
        }
        switch id {
        case crownsID:
            guard let crown = nearestCrown(radial(point), level: level) else { return Pick.none }
            return .crown(crown)
        case lidsID:
            guard let slab = nearestSlab(radial(point), level: level) else { return Pick.none }
            return .slab(slab)
        case waterID: return .water(ring: nearestRing(radial(point), level: level))
        case pumpID: return .pump
        case rimID: return .rim
        default: return Pick.none
        }
    }

    /// Two decimals, locale-free, U+2212 for a negative value (research D10).
    static func decimal(_ value: Double) -> String {
        let text: String = String(format: "%.2f", value)
        return text.hasPrefix("-") ? minus + String(text.dropFirst()) : text
    }

    /// A height in units as spoken: units ÷ 1,024 with two decimals.
    static func heightText(_ units: Int) -> String {
        decimal(Double(units) / 1024)
    }

    /// A signed level as spoken: "+k", "−k" (U+2212) or "0".
    static func levelText(_ value: Int) -> String {
        if value == 0 { return "0" }
        return value > 0 ? "+\(value)" : minus + "\(-value)"
    }

    /// The fragments every reading of slot `slot` carries (FR-R03G0706-004): the kind word, "mode m, k of M" and
    /// "level ℓ of ±L".
    static func slotFragments(_ level: Level, _ slot: Int, setting: FountainSetting) -> [String] {
        let record: FountainSlot = level.slots[slot]
        let term: DrumTerm = setting.slots[slot]
        let kind: String
        switch record.kind {
        case .fixed: kind = "fixed"
        case .amplitude: kind = "level only"
        case .full: kind = "mode and level"
        }
        let index: Int = (record.modes.firstIndex(of: term.mode) ?? 0) + 1
        return [kind, "mode \(term.mode), \(index) of \(record.modes.count)",
                "level \(levelText(term.level)) of \(plusMinus)\(level.limit)"]
    }

    /// The label part of every crown text: "Crown at ring k".
    static func crownLabel(_ level: Level, _ crown: Int) -> String {
        "Crown at ring \(level.crowns[crown].ring)"
    }

    /// The crown value's tail: "needs <low> to <high>, height <h>, reached" (or "not reached").
    static func crownFragment(_ level: Level, _ crown: Int, judgement: FountainJudgement) -> String {
        let record: FountainCrown = level.crowns[crown]
        let state: FountainCrownState = judgement.crowns[crown]
        return "needs \(heightText(record.low)) to \(heightText(record.high)), height \(heightText(state.height)), "
            + (state.passed ? "reached" : "not reached")
    }

    /// The label part of every slab text: "Lid over rings a to b".
    static func slabLabel(_ level: Level, _ slab: Int) -> String {
        let span: FountainLid = slabs(level)[slab]
        return "Lid over rings \(span.first) to \(span.last)"
    }

    /// The first ring at which a lid of slab `slab` touches the water, or nil.
    static func slabContact(_ level: Level, _ slab: Int, judgement: FountainJudgement) -> Int? {
        for contact in judgement.lidContacts {
            guard case .lidContact(let lid, let ring) = contact else { continue }
            if FountainPartCodes.slab(of: lid, level: level) == slab { return ring }
        }
        return nil
    }

    /// The slab value's tail: "ceiling <c>, clear" or "ceiling <c>, touched at ring k".
    static func slabFragment(_ level: Level, _ slab: Int, judgement: FountainJudgement) -> String {
        let span: FountainLid = slabs(level)[slab]
        let state: String
        if let ring = slabContact(level, slab, judgement: judgement) {
            state = "touched at ring \(ring)"
        } else {
            state = "clear"
        }
        return "ceiling \(heightText(span.ceiling)), " + state
    }

    /// The water reading "Ring k: height <h>".
    static func ringFragment(_ ring: Int, judgement: FountainJudgement) -> String {
        "Ring \(ring): height \(heightText(judgement.heights[ring]))"
    }

    /// The pump reading "Pump n of P in use".
    static func pumpFragment(_ level: Level, judgement: FountainJudgement) -> String {
        "Pump \(judgement.pumpUsed) of \(level.pump) in use"
    }

    /// The fixed refusal texts of the spec's table.
    static func fixedText(_ slot: Int) -> String {
        "Slot \(slot + 1) is fixed"
    }

    static func lockedModeText(_ slot: Int) -> String {
        "Slot \(slot + 1) plays one mode \u{2014} change its level"
    }

    static func limitText(_ slot: Int, at value: Int) -> String {
        "Slot \(slot + 1) is at its limit, level \(levelText(value))"
    }

    static func crownUnmetText(_ ring: Int) -> String {
        "Not risen yet \u{2014} the crown at ring \(ring) is not reached"
    }

    static func lidContactText(_ lid: Int, ring: Int) -> String {
        "Not risen yet \u{2014} lid \(lid + 1) touches the water at ring \(ring)"
    }

    /// The accessibility ids of research D7.
    static func modeElement(_ slot: Int) -> Int { modeElementBase + 2 * slot }
    static func levelElement(_ slot: Int) -> Int { modeElementBase + 2 * slot + 1 }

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

    /// The unit horizontal direction from `point` towards `eye` (+z when the eye stands straight above).
    static func toward(_ point: Vec3, eye: Vec3) -> Vec3 {
        let flat: Vec3 = Vec3(eye.x - point.x, 0, eye.z - point.z)
        let length: Double = flat.length
        return length > 0 ? flat / length : Vec3(0, 0, 1)
    }

    /// The independent twist ring of slot `slot`'s mode dial (research D3): centre the emitter's axis at b + 0.06,
    /// axis −y, radius 0.24, the camera's view-projection and eye, minimum extent the touch radius.
    static func independentRing(_ level: Level, slot: Int, camera: OrbitCamera, viewport: Vec2) -> RingTwist? {
        let height: Double = plinth(level.slots[slot].kind) + modeBeadHeight
        let centre: Vec3 = slotCentre(slot) + Vec3(0, height, 0)
        return RingTwist(centre: centre, axis: Vec3(0, -1, 0), radius: modeCircle, viewport: viewport,
                         viewProjection: SceneTestGeometry.viewProjection(camera, viewport), eye: camera.eye,
                         minimumExtent: touchRadius)
    }

    /// Whether two rings agree (both nil, or centre, sense and extents within 1e-9 relative).
    static func sameRing(_ a: RingTwist?, _ b: RingTwist?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        let tolerance: Double = 1e-9 * max(1, max(a.extent, b.extent))
        return abs(a.centre.x - b.centre.x) <= tolerance && abs(a.centre.y - b.centre.y) <= tolerance
            && a.sense == b.sense && abs(a.extent - b.extent) <= tolerance && a.minimumExtent == b.minimumExtent
    }

    // MARK: Independent ray test (independent of ScenePicker)

    /// Up to 32 consecutive triangles of a part with their bounding box.
    struct Chunk {
        let low: Vec3
        let high: Vec3
        let begin: Int
        let end: Int
    }

    /// One part of the ray test: its pick id, kind, triangles and chunk boxes.
    struct Part {
        let id: Int
        let kind: FountainPartKind
        let positions: [Vec3]
        let indices: [UInt32]
        let chunks: [Chunk]

        /// Whether the 22-point screen fallback may pick this part (emitters, crowns, lids; FR-R03G0706-002).
        var fallback: Bool { kind == .emitter || kind == .crowns || kind == .lids }
    }

    /// The pick id of a scene part (research D2).
    static func pickID(_ part: FountainScenePart) -> Int {
        switch part.kind {
        case .emitter: return part.index
        case .crowns: return crownsID
        case .lids: return lidsID
        case .fountain: return waterID
        case .pump: return pumpID
        case .basin: return rimID
        }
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
                parts.append(Part(id: BesselFountainInteractionTests.pickID(part), kind: part.kind,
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

    /// The ray test's answer: the pick, whether it was a surface hit, the hit's pick id and its world point.
    struct RayHit: Equatable {
        let pick: Pick
        let geometric: Bool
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

    /// The ray test at `touch` (see the file header).
    static func rayTest(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry,
                        level: Level) -> RayHit {
        let none: RayHit = RayHit(pick: Pick.none, geometric: false, id: nil, point: nil)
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
            return RayHit(pick: pickOf(hit.id, point: point, fallback: false, level: level), geometric: true,
                          id: hit.id, point: point)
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
            return RayHit(pick: pickOf(winner.id, point: winner.point, fallback: true, level: level),
                          geometric: false, id: winner.id, point: winner.point)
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
        case .dial(let slot, _): return slot
        case .crown: return crownsID
        case .slab: return lidsID
        case .water: return waterID
        case .pump: return pumpID
        case .rim: return rimID
        case .none: return nil
        }
    }

    /// The world anchor a named part's candidate triangles are ordered by (its face towards the camera), and whether
    /// a candidate centroid at height y may be tried (the dials: below or above the split).
    static func anchor(_ wanted: Pick, level: Level, setting: FountainSetting,
                       camera: OrbitCamera) -> (point: Vec3, low: Double, high: Double)? {
        let eye: Vec3 = camera.eye
        let face: Vec3 = toward(Vec3(0, 0, 0), eye: eye)
        let any: (Double, Double) = (-Double.infinity, Double.infinity)
        switch wanted {
        case .dial(let slot, let dial):
            guard slot >= 0, slot < level.slots.count else { return nil }
            let centre: Vec3 = slotCentre(slot)
            let kind: SlotKind = level.slots[slot].kind
            let b: Double = plinth(kind)
            let near: Vec3 = toward(centre, eye: eye)
            if dial == .mode {
                return (centre + near * 0.36 + Vec3(0, 0.6 * b, 0), -Double.infinity, b + dialSplit - 0.005)
            }
            let reach: Double = kind == .fixed ? 0.12 : 0.03
            return (centre + near * reach + Vec3(0, b + dialSplit + 0.06, 0), b + dialSplit + 0.005, Double.infinity)
        case .crown(let crown):
            guard crown >= 0, crown < level.crowns.count else { return nil }
            let record: FountainCrown = level.crowns[crown]
            let y: Double = worldHeight((record.low + record.high) / 2)
            return (face * (ringPitch * Double(record.ring)) + Vec3(0, y, 0), any.0, any.1)
        case .slab(let slab):
            let spans: [FountainLid] = slabs(level)
            guard slab >= 0, slab < spans.count else { return nil }
            let r: Double = ringPitch * Double(spans[slab].first + spans[slab].last) / 2
            return (face * r + Vec3(0, worldHeight(spans[slab].ceiling) + 0.05, 0), any.0, any.1)
        case .water(let ring):
            guard ring >= 0, ring <= level.rings else { return nil }
            let heights: [Int] = BesselFountainBasin.heights(level, setting: setting)
            return (face * (ringPitch * Double(ring)) + Vec3(0, worldHeight(heights[ring]), 0), any.0, any.1)
        case .pump:
            return (Compiler.pumpTileCentre(level.pump / 2, pump: level.pump) + Vec3(0, 0.2, 0), any.0, any.1)
        case .rim:
            return (face * (ringPitch * Double(level.rings) + 0.15) + Vec3(0, 0.2, 0), any.0, any.1)
        case .none:
            return nil
        }
    }

    /// A screen point the ray test names `wanted` by a surface hit: the projected centroid of one of the part's
    /// triangles, nearest the part's anchor first, at least `edgeMargin` inside the viewport.
    static func partPoint(_ snapshot: Snapshot, level: Level, wanted: Pick, camera: OrbitCamera,
                          viewport: Vec2) -> Vec2? {
        guard let id = partID(wanted),
              let target = anchor(wanted, level: level, setting: snapshot.setting, camera: camera) else { return nil }
        let geometry: Geometry = Geometry(snapshot: snapshot)
        guard let part = geometry.part(id) else { return nil }
        var candidates: [(distance: Double, index: Int, centroid: Vec3)] = []
        var k: Int = 0
        while k + 2 < part.indices.count {
            let a: Vec3 = part.positions[Int(part.indices[k])]
            let b: Vec3 = part.positions[Int(part.indices[k + 1])]
            let c: Vec3 = part.positions[Int(part.indices[k + 2])]
            let centroid: Vec3 = (a + b + c) / 3
            if centroid.y >= target.low && centroid.y <= target.high {
                candidates.append(((centroid - target.point).length, k, centroid))
            }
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
            let hit: RayHit = rayTest(p, viewport: viewport, camera: camera, geometry: geometry, level: level)
            if hit.geometric && hit.pick == wanted { return p }
        }
        return nil
    }

    /// The first point of a coarse 14 × 20 scan of the viewport (30 points in from each edge) that the ray test
    /// names empty.
    static func emptyPoint(_ snapshot: Snapshot, level: Level, camera: OrbitCamera, viewport: Vec2) -> Vec2? {
        let geometry: Geometry = Geometry(snapshot: snapshot)
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 19
        for row in 0..<20 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: RayHit = rayTest(p, viewport: viewport, camera: camera, geometry: geometry, level: level)
                if hit.pick == Pick.none { return p }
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
    /// rig's tick, an accepted one reported with `accepted(_:state:)`, a refusal with `rejected(_:action:state:)`.
    struct Rig {
        let level: Level
        var play: Play
        var cache: FountainSceneCache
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
            var cache: FountainSceneCache = FountainSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(setting: play.state.setting, tier: 0)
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
        var preview: FountainSetting? { API.preview(interaction, play.state) }
        var setting: FountainSetting { play.state.setting }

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

        /// Tab until a dial of slot `slot` is selected (at most N + 1 presses).
        mutating func tabTo(_ slot: Int) throws -> [Output] {
            var outputs: [Output] = []
            var presses: Int = 0
            while !selection.hasPrefix("dial \(slot) ") && presses <= level.slots.count {
                outputs.append(try key(API.nextSlot))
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
            if !BesselFountainInteractionTests.within(orbit) {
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

        /// Applies `action`; a changed setting recompiles the snapshot; the controller reports the outcome.
        private mutating func apply(_ action: Action) throws {
            switch play.apply(action) {
            case .success(let state):
                if state.setting != snapshot.setting {
                    snapshot = try cache.snapshot(setting: state.setting, tier: 0)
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

    /// The screen point of a named part or "empty" with the rig's camera.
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

    /// The pointer moves of `points` points of screen travel from `from`: along +x × `direction`, or with `ring`
    /// along the screen circle about its centre through `from`, in the sense whose shared travel is +direction (the
    /// travel of a move is −sense · ρ · Δφ for an angle φ growing clockwise on the y-down screen).
    static func sweepPoints(from: Vec2, direction: Int, points: Double, ring: RingTwist?) -> [Vec2] {
        let count: Int = max(3, Int((points / sweepMove).rounded(.up)))
        let sign: Double = Double(direction)
        var result: [Vec2] = []
        if let ring {
            let offset: Vec2 = from - ring.centre
            let rho: Double = offset.length
            let start: Double = atan2(offset.y, offset.x)
            let turn: Double = -sign * ring.sense * points / max(rho, 1)
            for i in 1...count {
                let angle: Double = start + turn * Double(i) / Double(count)
                result.append(ring.centre + Vec2(cos(angle), sin(angle)) * rho)
            }
            return result
        }
        for i in 1...count {
            result.append(from + Vec2(sign * points * Double(i) / Double(count), 0))
        }
        return result
    }

    // MARK: Transcript runner

    /// The state of a transcript in progress.
    struct Driver {
        var viewport: Vec2
        var clock: Clock = Clock()
        var last: [Int: Vec2] = [:]
        var down: [Int: Vec2] = [:]
        var rings: [Int: RingTwist] = [:]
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

        var sent: [String] { BesselFountainInteractionTests.describe(rig.sent) }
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
                let early: Bool = (step.op == "pointer" && !releases) || step.op == "sweep" || step.op == "drift"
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

    /// The location of a pointer step: a named part, "empty" or "here", plus its offset. A named part is also picked
    /// by the controller; a disagreement with the ray test is a failure.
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

    /// The usable ring twist of a touch-down on a full slot's mode dial at `location` (research D3), else nil.
    static func downRing(_ at: String, location: Vec2, rig: Rig, viewport: Vec2) -> RingTwist? {
        guard let wanted = parsePick(at), case .dial(let slot, let dial) = wanted, dial == .mode,
              slot >= 0, slot < rig.level.slots.count, rig.level.slots[slot].kind == .full else { return nil }
        let ring: RingTwist? = API.twist(slot: slot, level: rig.level, viewport: viewport, camera: rig.camera)
        return ring?.usable(at: location, touchRadius: touchRadius)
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
            if phase == .began {
                driver.down[id] = at
                if let ring = downRing(step.at ?? "here", location: at, rig: rig, viewport: driver.viewport) {
                    driver.rings[id] = ring
                }
            }
            let gap: Double = phase == .began && driver.last.isEmpty ? 1.0 : 0.02
            outputs.append(try rig.pointer(event(id, phase, at, &driver.clock, gap: gap), viewport: driver.viewport))
            if phase == .ended || phase == .cancelled {
                driver.released[id] = at
                driver.last.removeValue(forKey: id)
                driver.down.removeValue(forKey: id)
                driver.rings.removeValue(forKey: id)
            } else {
                driver.last[id] = at
            }
        case "sweep":
            guard let from = driver.last[id], let direction = step.direction, let points = step.points else {
                throw FixtureError.missing("sweep of pointer \(id)")
            }
            for p in sweepPoints(from: from, direction: direction, points: points, ring: driver.rings[id]) {
                outputs.append(try rig.pointer(event(id, .moved, p, &driver.clock), viewport: driver.viewport))
                driver.last[id] = p
            }
        case "drift":
            guard let from = driver.last[id], let down = driver.down[id], let slot = step.slot,
                  let dial = step.dial else { throw FixtureError.missing("drift of pointer \(id)") }
            let named: Vec2 = try point(rig, "dial \(slot) \(dial)", viewport: driver.viewport)
            let target: Vec2 = Vec2(max(named.x, down.x + (step.minTravel ?? 0)), named.y)
            for i in 1...3 {
                let at: Vec2 = from + (target - from) * (Double(i) / 3)
                outputs.append(try rig.pointer(event(id, .moved, at, &driver.clock), viewport: driver.viewport))
                driver.last[id] = at
            }
        case "cancel":
            outputs.append(try rig.cancel())
            driver.last.removeAll()
            driver.down.removeAll()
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

    /// The expected preview of "s <dial> k": `stepped` of the shown setting (nil when the rules refuse it).
    static func expectedPreview(_ text: String, rig: Rig) -> FountainSetting? {
        let parts: [Substring] = text.split(separator: " ")
        guard parts.count == 3, let slot = Int(parts[0]), let dial = FountainDial(rawValue: String(parts[1])),
              let count = Int(parts[2]) else { return nil }
        let result: Result<FountainSetting, FountainRejectReason> = Play.stepped(
            rig.level, setting: rig.setting, slot: slot, dial: dial, direction: count)
        switch result {
        case .success(let setting): return setting
        case .failure: return nil
        }
    }

    /// The checks after a step: selection, pending step, preview and the pick at the pointer.
    static func check(_ step: Step, index: Int, rig: Rig, driver: inout Driver) {
        let label: String = "step \(index) \(step.op)"
        if let selection = step.selection, rig.selection != selection {
            driver.failures.append("\(label): selection \(rig.selection), expected \(selection)")
        }
        if let pending = step.pending, rig.pending != pending {
            driver.failures.append("\(label): pending \(rig.pending), expected \(pending)")
        }
        if let preview = step.preview {
            let shown: FountainSetting? = rig.preview
            if preview == "none" {
                if shown != nil { driver.failures.append("\(label): a preview where none is expected") }
            } else if let expected = expectedPreview(preview, rig: rig) {
                if shown != expected {
                    driver.failures.append("\(label): the preview \(String(describing: shown)) is not stepped "
                                           + "\(preview) = \(expected.slots)")
                }
            } else {
                driver.failures.append("\(label): bad or refused preview \(preview)")
            }
        }
        if let wantedText = step.pick {
            let id: Int = step.id ?? 1
            guard let wanted = parsePick(wantedText), let at = driver.last[id] ?? driver.released[id] else {
                driver.failures.append("\(label): bad pick check \(wantedText)")
                return
            }
            let hit: RayHit = rayTest(at, viewport: driver.viewport, camera: rig.camera,
                                      geometry: Geometry(snapshot: rig.snapshot), level: rig.level)
            let picked: Pick = API.pick(at: at, viewport: driver.viewport, camera: rig.camera,
                                        pickables: API.pickables(rig.snapshot), level: rig.level)
            if hit.pick != wanted || picked != wanted {
                driver.failures.append("\(label): at \(text(at)) the ray test names \(describe(pick: hit.pick)) and "
                                       + "the picker \(describe(pick: picked)), expected \(wantedText)")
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
        #expect(run.rig.play.state.movesSpent == spec.expect.moves && end.moves == spec.expect.moves,
                "\(name): moves \(run.rig.play.state.movesSpent)")
        let digest: String = BesselFountainReplay.digest(run.level, actions: run.setup + run.rig.sent)
        let wanted: String = BesselFountainReplay.digest(run.level, actions: run.setup + expected)
        #expect(digest == wanted, "\(name): replay digest \(digest)")
        var refusals: [String] = []
        var refusalSpoken: [String] = []
        for refusal in run.rig.refusals {
            refusals.append("\(refusal.rejection.reason.rawValue) \(refusal.rejection.cue.rawValue)")
            refusalSpoken += spoken(refusal.feedback)
        }
        #expect(refusals == (spec.expect.refusals ?? []), "\(name): refusals \(refusals)")
        if let wantedSpoken = spec.expect.refusalSpoken {
            #expect(refusalSpoken == resolveSpoken(wantedSpoken), "\(name): refusal announcements \(refusalSpoken)")
        }
        if let wantedSpoken = spec.expect.spoken {
            let heard: [String] = spoken(run.rig.feedback)
            #expect(heard == resolveSpoken(wantedSpoken), "\(name): announcements \(heard)")
        }
        if let wantedCues = spec.expect.cues {
            let seen: [String] = visibleCues(run.rig.feedback)
            #expect(seen == wantedCues, "\(name): cues \(seen)")
        }
        if let moved = spec.expect.cameraMoved {
            #expect(run.rig.cameraMoved == moved, "\(name): camera moved \(run.rig.cameraMoved)")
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

    /// The visible cue names of a list of outputs.
    static func cues(_ outputs: [Output]) -> [String] {
        var names: [String] = []
        for output in outputs { names += visibleCues(API.feedback(output)) }
        return names
    }

    /// Whether some output of the list reported a camera change.
    static func moved(_ outputs: [Output]) -> Bool {
        for output in outputs where API.cameraChanged(output) { return true }
        return false
    }

    /// Whether `texts` holds exactly one announcement and it contains every fragment.
    static func reads(_ texts: [String], _ fragments: [String]) -> Bool {
        guard texts.count == 1 else { return false }
        for fragment in fragments where !texts[0].contains(fragment) { return false }
        return true
    }

    /// A play state of `level` at `setting` (no move spent, tick 0, playing).
    static func state(_ level: Level, setting: FountainSetting) -> State {
        State(levelFingerprint: level.fingerprint, setting: setting, movesSpent: 0, lastTick: 0, status: .playing)
    }

    /// `setting` with slot `slot` at level `value` (mode kept).
    static func withLevel(_ setting: FountainSetting, slot: Int, value: Int) -> FountainSetting {
        var terms: [DrumTerm] = setting.slots
        terms[slot] = DrumTerm(mode: terms[slot].mode, level: value)
        return FountainSetting(slots: terms)
    }

    /// The standard landscape viewport of the fixture.
    static func landscape() throws -> Vec2 {
        vec(try fixture.get().viewport)
    }

    /// The actions an intent gives: none for direction 0 or a mode dial that is not a full slot's, else one step at
    /// tick 1.
    static func intentActions(_ intent: Intent, level: Level) -> [String] {
        guard intent.direction != 0, intent.slot >= 0, intent.slot < level.slots.count else { return [] }
        if intent.dial == "mode" && level.slots[intent.slot].kind != .full { return [] }
        return ["step slot.\(intent.slot).\(intent.dial) \(intent.direction > 0 ? "+1" : "-1") 1"]
    }

    // MARK: T-R03G0706-012 — the fixture, the settings and the 16 touch intents (US1, SC-R03G0706-001)

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.viewport == [844, 390])
        #expect(fixture.stepTravel == Self.stepTravel && API.standardSettings().stepTravel == fixture.stepTravel)
        let ops: Set<String> = ["pointer", "sweep", "drift", "cancel", "key", "accessibility", "forge", "time",
                                "tick"]
        let intentKinds: [String: (dial: String, direction: Int)] = [
            "modePlus": ("mode", 1), "levelMinus": ("level", -1), "longSweep": ("level", 1), "returned": ("level", 0),
        ]
        var names: Set<String> = []
        var parity: [String: Int] = [:]
        var kinds: [String: Int] = [:]
        var reasons: Set<String> = []
        for spec in fixture.transcripts {
            #expect(!names.contains(spec.name), "unique name \(spec.name)")
            names.insert(spec.name)
            #expect(Self.allKinds.contains(spec.kind), "\(spec.name): kind \(spec.kind)")
            #expect(Self.fixtureLevels.contains(spec.level), "\(spec.name): level \(spec.level)")
            let level: Level = try Self.level(spec.level)
            _ = try Self.parseActions(spec.expect.actions)
            _ = try Self.parseActions(spec.setup ?? [])
            #expect(!(spec.note ?? []).isEmpty, "\(spec.name): the derivation note")
            for step in spec.steps {
                #expect(ops.contains(step.op), "\(spec.name): op \(step.op)")
                if step.op == "key" { #expect(Self.parseKey(step.command ?? "") != nil, "\(spec.name): key") }
                if step.op == "forge" { #expect(Self.parseAction(step.action ?? "") != nil, "\(spec.name): forge") }
                if let at = step.at, at != "here", at != "empty" {
                    #expect(Self.parsePick(at) != nil, "\(spec.name): part \(at)")
                }
            }
            kinds[spec.kind, default: 0] += 1
            for refusal in spec.expect.refusals ?? [] {
                if let reason = refusal.split(separator: " ").first { reasons.insert(String(reason)) }
            }
            guard Self.parityKinds.contains(spec.kind) else { continue }
            guard let intent = spec.intent, let shape = intentKinds[spec.kind] else {
                Issue.record("\(spec.name): a parity transcript names its intent")
                continue
            }
            #expect(Self.transcriptLevels.contains(spec.level), "\(spec.name): a transcript level")
            parity[spec.level + " " + spec.kind, default: 0] += 1
            #expect(intent.dial == shape.dial && intent.direction == shape.direction, "\(spec.name): intent shape")
            #expect(spec.expect.actions == Self.intentActions(intent, level: level), "\(spec.name): the action")
            // The slot rule of the task: the first full slot for a mode intent, the first adjustable for a level one.
            let wantedSlot: Int
            if intent.dial == "mode" {
                var full: Int = 0
                for index in (0..<level.slots.count).reversed() where level.slots[index].kind == .full {
                    full = index
                }
                wantedSlot = full
            } else {
                wantedSlot = level.adjustableSlots.first ?? 0
            }
            #expect(intent.slot == wantedSlot, "\(spec.name): slot \(intent.slot), the rule gives \(wantedSlot)")
        }
        var once: Bool = parity.count == 16
        for count in parity.values where count != 1 { once = false }
        #expect(once, "one mode plus, level minus, long and returned sweep per level: \(parity)")
        #expect(kinds["edge"] == 4 && kinds["blocked"] == 5 && kinds["refusal"] == 11, "kinds \(kinds)")
        #expect(reasons == Self.allReasons, "every refusal reason has a transcript: \(reasons)")
    }

    @Test func inputSettingsRefuseOutOfRange() {
        let standard: (stepTravel: Double, touchRadius: Double, highlightGain: Double) = API.standardSettings()
        #expect(standard.stepTravel == 24 && standard.touchRadius == 22 && standard.highlightGain == 0.5,
                "the standard settings")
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

    /// The 16 touch intents and the 4 edge transcripts (drift, second finger, system cancel, ended level).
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
        #expect(intents == 16, "the 16 touch intents of SC-R03G0706-001")
        #expect(edges == 4, "the edge transcripts")
    }

    /// Research D3 (plan.md stale assumption): a 30-point sweep to the right on every steppable dial of bf-001 and
    /// bf-041 at the authored view sends +1, to the left −1, through the same touch path as the transcripts; a
    /// locked dial sends nothing.
    @Test func sweepRightIsPlusOneOnEveryDial() throws {
        let viewport: Vec2 = try Self.landscape()
        var steppable: Int = 0
        for id in ["bf-001", "bf-041"] {
            let level: Level = try Self.level(id)
            for slot in 0..<level.slots.count {
                for dial in [FountainDial.mode, FountainDial.level] {
                    for direction in [1, -1] {
                        var rig: Rig = try Rig(level: level, viewport: viewport)
                        var clock: Clock = Clock()
                        let name: String = "dial \(slot) \(dial.rawValue)"
                        let start: Vec2 = try Self.point(rig, name, viewport: viewport)
                        let ring: RingTwist? = Self.downRing(name, location: start, rig: rig, viewport: viewport)
                        let points: [Vec2] = Self.sweepPoints(from: start, direction: direction, points: 30,
                                                              ring: ring)
                        _ = try rig.pointer(Self.event(1, .began, start, &clock, gap: 1.0), viewport: viewport)
                        for p in points { _ = try rig.pointer(Self.event(1, .moved, p, &clock), viewport: viewport) }
                        _ = try rig.pointer(Self.event(1, .ended, points.last ?? start, &clock), viewport: viewport)
                        let locked: Bool = level.slots[slot].kind == .fixed
                            || (dial == .mode && level.slots[slot].kind != .full)
                        let probe: Result<FountainSetting, FountainRejectReason> = Play.stepped(
                            level, setting: level.startSetting, slot: slot, dial: dial, direction: direction)
                        var legal: Bool = false
                        if case .success = probe { legal = true }
                        let sign: String = direction > 0 ? "+1" : "-1"
                        let wanted: [String] = locked || !legal ? []
                            : ["step slot.\(slot).\(dial.rawValue) \(sign) 1"]
                        #expect(Self.describe(rig.sent) == wanted, "\(id) \(name) \(sign): \(Self.describe(rig.sent))")
                        if !locked && legal { steppable += 1 }
                        print("PROBE sweep \(id) \(name) \(sign) ring \(ring == nil ? "nil" : "usable")")
                    }
                }
            }
        }
        #expect(steppable >= 5, "the steppable dials of bf-001 and bf-041 in both directions")
    }

    /// Research D3: the twist ring of every slot equals the shared `RingTwist` built from the explicit initializer
    /// (centre the emitter's axis at b + 0.06, axis −y, radius 0.24); a ring seen from above has sense −1.
    @Test func twistRingMatchesIndependentRing() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            for slot in 0..<level.slots.count {
                let shared: RingTwist? = API.twist(slot: slot, level: level, viewport: viewport, camera: rig.camera)
                let independent: RingTwist? = Self.independentRing(level, slot: slot, camera: rig.camera,
                                                                   viewport: viewport)
                #expect(Self.sameRing(shared, independent), "\(id) slot \(slot): the same ring")
                if let shared { #expect(shared.sense == -1, "\(id) slot \(slot): sense −1 from above") }
                print("PROBE twist-ring \(id) slot \(slot) \(shared == nil ? "nil" : "extent \(shared?.extent ?? 0)")")
            }
        }
    }

    /// Clarification 2 (SteppedCommit): every dial of the five levels with counts −1, 0, +1 resolves to `.step(±1)`
    /// or nil, never `.set` (mode: the index in the allowed list of its length; level: level + L of 2L + 1).
    @Test func steppedCommitNeverSets() throws {
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            for slot in 0..<level.slots.count {
                let record: FountainSlot = level.slots[slot]
                let term: DrumTerm = level.startSetting.slots[slot]
                let places: [Int] = [record.modes.count, 2 * level.limit + 1]
                let currents: [Int] = [record.modes.firstIndex(of: term.mode) ?? 0, term.level + level.limit]
                for dial in 0..<2 {
                    for count in [-1, 0, 1] {
                        let outcome: SteppedCommit.Outcome? = SteppedCommit.resolve(
                            current: currents[dial], count: count, places: places[dial])
                        var fine: Bool = false
                        if count == 0 || places[dial] < 2 {
                            fine = outcome == nil
                        } else {
                            fine = outcome == .step(count)
                        }
                        #expect(fine, "\(id) slot \(slot) dial \(dial) count \(count): \(String(describing: outcome))")
                    }
                }
            }
        }
    }

    // MARK: T-R03G0706-014 — locked dials and refused pending steps (US2)

    /// The 5 blocked transcripts (fixed slot both dials, an amplitude slot's mode dial, the limit and the pump by
    /// release); then a tap on every dial of bf-044 and bf-041 selects it and reads its slot, with no cue and no
    /// action.
    @Test func blockedDragsAndRefusedStepsAnswer() throws {
        let fixture: Fixture = try Self.fixture.get()
        var blocked: Int = 0
        for spec in fixture.transcripts where spec.kind == "blocked" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.isEmpty && run.rig.sent.isEmpty, "\(spec.name): nothing sent")
            let setup: (fingerprint: String, moves: Int) = Self.expectedEnd(run.level, run.setup)
            #expect(run.fingerprint == setup.fingerprint, "\(spec.name): the fingerprint is unchanged")
            blocked += 1
        }
        #expect(blocked == 5, "the blocked transcripts")
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for id in ["bf-044", "bf-041"] {
            let level: Level = try Self.level(id)
            for slot in 0..<level.slots.count {
                for dial in [FountainDial.mode, FountainDial.level] {
                    var rig: Rig = try Rig(level: level, viewport: viewport)
                    var clock: Clock = Clock()
                    let name: String = "dial \(slot) \(dial.rawValue)"
                    let at: Vec2 = try Self.point(rig, name, viewport: viewport)
                    let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                    #expect(rig.selection == name, "\(id): the tap selects \(name)")
                    var fragments: [String] = [API.slotValue(slot, level: level, setting: level.startSetting)]
                    fragments.append("Slot \(slot + 1)")
                    #expect(Self.reads(Self.heard(outputs), fragments), "\(id) \(name): \(Self.heard(outputs))")
                    #expect(Self.cues(outputs).isEmpty && rig.sent.isEmpty, "\(id) \(name): no cue, no action")
                }
            }
        }
    }

    /// FR-R03G0706-007, SC-005: the limit and the pump reached by a key press and by an accessibility adjustment
    /// give the cue and the text and send nothing; the fingerprint is unchanged.
    @Test func limitAndPumpByKeyPress() throws {
        let viewport: Vec2 = try Self.landscape()
        let one: Level = try Self.level("bf-001")
        var limited: Rig = try Rig(level: one, setup: try Self.parseActions(["step slot.0.level +1 1"]),
                                   viewport: viewport)
        let before: String = limited.play.state.fingerprint
        _ = try limited.tabTo(0)
        let up: Output = try limited.key(API.levelPlus)
        #expect(Self.visibleCues(API.feedback(up)) == ["shakeSlot"], "↑ at +L: shakeSlot")
        #expect(Self.spoken(API.feedback(up)) == [Self.limitText(0, at: 1)], "↑ at +L: the limit text")
        let adjust: Output = try limited.access(.increment, control: Self.levelElement(0))
        #expect(Self.visibleCues(API.feedback(adjust)) == ["shakeSlot"], "increment at +L: shakeSlot")
        #expect(Self.spoken(API.feedback(adjust)) == [Self.limitText(0, at: 1)], "increment at +L: the text")
        #expect(limited.sent.isEmpty && limited.play.state.fingerprint == before, "bf-001: nothing sent")
        let six: Level = try Self.level("bf-061")
        var full: Rig = try Rig(level: six, viewport: viewport)
        let start: String = full.play.state.fingerprint
        _ = try full.tabTo(0)
        let down: Output = try full.key(API.levelMinus)
        #expect(Self.visibleCues(API.feedback(down)) == ["flashPump"], "↓ over the pump: flashPump")
        #expect(Self.spoken(API.feedback(down)) == [Self.pumpFull], "↓ over the pump: the pump text")
        let pumpAdjust: Output = try full.access(.decrement, control: Self.levelElement(0))
        #expect(Self.visibleCues(API.feedback(pumpAdjust)) == ["flashPump"], "decrement over the pump")
        #expect(Self.spoken(API.feedback(pumpAdjust)) == [Self.pumpFull], "decrement over the pump: the text")
        let atLimit: Output = try full.access(.increment, control: Self.levelElement(2))
        #expect(Self.visibleCues(API.feedback(atLimit)) == ["shakeSlot"], "bf-061 slot 2 at +2: shakeSlot")
        #expect(Self.spoken(API.feedback(atLimit)) == [Self.limitText(2, at: 2)], "bf-061 slot 2: the limit text")
        #expect(full.sent.isEmpty && full.play.state.fingerprint == start, "bf-061: nothing sent")
    }

    // MARK: T-R03G0706-016 — picking (US3, SC-R03G0706-002)

    @Test func pickablesCoverEveryPart() throws {
        let viewport: Vec2 = try Self.landscape()
        #expect(API.ids == [Self.crownsID, Self.lidsID, Self.waterID, Self.pumpID, Self.rimID], "research D2 ids")
        #expect(API.dialSplit == Self.dialSplit, "the dial split")
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            var wanted: [Int] = []
            for slot in 0..<level.slots.count { wanted.append(slot) }
            wanted.append(Self.crownsID)
            if !level.lids.isEmpty { wanted.append(Self.lidsID) }
            wanted.append(contentsOf: [Self.waterID, Self.pumpID, Self.rimID])
            var found: [Int] = []
            for pickable in API.pickables(rig.snapshot) { found.append(pickable.id) }
            #expect(found.sorted() == wanted, "\(id): pickable ids \(found)")
        }
    }

    /// Research D1: the flow target of every pick.
    @Test func targetsOfEveryPick() throws {
        for id in Self.readingLevels + ["bf-044"] {
            let level: Level = try Self.level(id)
            for slot in 0..<level.slots.count {
                let kind: SlotKind = level.slots[slot].kind
                let mode: Int = kind == .full ? 1 : 0
                let levelLimit: Int = kind == .fixed ? 0 : 1
                #expect(API.target(.dial(slot: slot, dial: .mode), level: level)
                        == "control dial \(slot) mode limit \(mode)", "\(id) slot \(slot) mode")
                #expect(API.target(.dial(slot: slot, dial: .level), level: level)
                        == "control dial \(slot) level limit \(levelLimit)", "\(id) slot \(slot) level")
            }
            for crown in 0..<level.crowns.count {
                #expect(API.target(.crown(crown), level: level) == "selectable crown \(crown)", "\(id) crown")
            }
            for slab in 0..<Self.slabs(level).count {
                #expect(API.target(.slab(slab), level: level) == "selectable slab \(slab)", "\(id) slab")
            }
            #expect(API.target(.water(ring: 0), level: level) == "selectable water 0", "\(id) water")
            #expect(API.target(.pump, level: level) == "selectable pump", "\(id) pump")
            #expect(API.target(.rim, level: level) == "blocker", "\(id) rim")
            #expect(API.target(Pick.none, level: level) == "empty", "\(id) none")
        }
    }

    /// Research D2: the dial split by height (the boundary upper, a fallback the mode dial) and the crown, slab and
    /// ring splits by radius, against the independent rules.
    @Test func splitsFollowTheIndependentRules() throws {
        for id in Self.readingLevels + ["bf-044"] {
            let level: Level = try Self.level(id)
            for slot in 0..<level.slots.count {
                let split: Double = Self.plinth(level.slots[slot].kind) + Self.dialSplit
                let centre: Vec3 = Self.slotCentre(slot)
                let at: Vec3 = centre + Vec3(0, split, 0)
                let below: Vec3 = centre + Vec3(0, split - 1e-9, 0)
                #expect(API.dial(slot: slot, point: at, meshFallback: false, level: level) == .level, "\(id) at")
                #expect(API.dial(slot: slot, point: below, meshFallback: false, level: level) == .mode, "\(id) below")
                #expect(API.dial(slot: slot, point: at, meshFallback: true, level: level) == .mode, "\(id) fallback")
            }
            var radii: [Double] = []
            for step in 0...(4 * level.rings + 8) { radii.append(Double(step) * Self.ringPitch / 4) }
            for nominal in radii {
                let point: Vec3 = Vec3(0.6 * nominal, 0.1, 0.8 * nominal)
                // The rules read the point's own radial distance: at a half-pitch tie the rounding of √(x² + z²)
                // decides, so the independent rule must see the same distance the controller measures.
                let r: Double = (point.x * point.x + point.z * point.z).squareRoot()
                #expect(API.crown(nearest: point, level: level) == Self.nearestCrown(r, level: level),
                        "\(id) crown at r \(r)")
                #expect(API.slab(nearest: point, level: level) == Self.nearestSlab(r, level: level),
                        "\(id) slab at r \(r)")
                #expect(API.ring(nearest: point, level: level) == Self.nearestRing(r, level: level),
                        "\(id) ring at r \(r)")
            }
        }
    }

    @Test func pickingAgreesWithTheRayTest() throws {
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
                let expected: Pick = Self.rayTest(point, viewport: viewport, camera: camera, geometry: geometry,
                                                  level: rig.level).pick
                let actual: Pick = API.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                            level: rig.level)
                if actual == expected {
                    agree += 1
                } else {
                    mismatches.append("\(index) \(Self.text(point)): ray test \(Self.describe(pick: expected)), "
                                      + "picked \(Self.describe(pick: actual))")
                }
                // A tap never acts; a drag on anything but a dial never acts either.
                var dialPick: Bool = false
                if case .dial = expected { dialPick = true }
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try Self.tap(&probe, at: point, viewport: viewport, clock: &clock)
                if !dialPick {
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
            #expect(acted.isEmpty, "\(id): taps, and drags off the dials, acted \(acted.prefix(5))")
        }
    }

    /// Counterexample 1: a crown in front of the water; the depth pick chooses the crown, a tap selects and reads
    /// it, and a drag from it sends nothing. Searched on bf-081, then bf-041, then bf-021 (every third crowns
    /// triangle's centroid whose ray hits the crowns part first and the water behind it).
    @Test func crownInFrontOfWaterPicksTheCrown() throws {
        let viewport: Vec2 = try Self.landscape()
        var found: (level: String, point: Vec2, crown: Int)? = nil
        for id in ["bf-081", "bf-041", "bf-021"] where found == nil {
            let rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            guard let inverse = SceneTestGeometry.viewProjection(camera, viewport).inverse,
                  let part = geometry.part(Self.crownsID), let water = geometry.part(Self.waterID) else { continue }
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
                let hit: RayHit = Self.rayTest(p, viewport: viewport, camera: camera, geometry: geometry,
                                               level: rig.level)
                guard hit.geometric, case .crown(let crown) = hit.pick else { continue }
                if Self.partEntry(ray.origin, ray.direction.normalized, water) != nil { found = (id, p, crown) }
            }
        }
        guard let witness = found else {
            Issue.record("no point where a crown lies in front of the water on bf-081, bf-041 or bf-021")
            return
        }
        let level: Level = try Self.level(witness.level)
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let picked: Pick = API.pick(at: witness.point, viewport: viewport, camera: rig.camera,
                                    pickables: API.pickables(rig.snapshot), level: level)
        #expect(picked == .crown(witness.crown), "the crown in front of the water is picked")
        var clock: Clock = Clock()
        let outputs: [Output] = try Self.tap(&rig, at: witness.point, viewport: viewport, clock: &clock)
        #expect(rig.selection == "crown \(witness.crown)", "the tap selects the crown, not the water")
        let value: String = API.crownValue(witness.crown, level: level, setting: level.startSetting)
        #expect(Self.reads(Self.heard(outputs), [value, Self.crownLabel(level, witness.crown)]),
                "the tap reads the crown: \(Self.heard(outputs))")
        _ = try Self.drag(&rig, from: witness.point, by: Vec2(0, 72), moves: 6, viewport: viewport, clock: &clock)
        #expect(rig.sent.isEmpty, "a tap or drag on a crown sends nothing")
        print("PROBE crown-in-front \(witness.level) \(Self.text(witness.point)) crown \(witness.crown)")
    }

    // MARK: T-R03G0706-017 — readings and the camera (US3, SC-R03G0706-003, 004)

    /// FR-R03G0706-004 on every slot, crown and slab of the five levels at the start and the target settings: the
    /// values carry the independent fragments, the controls carry the values, and every crown's and slab's state word
    /// equals the judgement and the drawn `FountainStateUniforms`.
    @Test func readingsAgreeWithTheJudgement() throws {
        for id in Self.readingLevels {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            for setting in [level.startSetting, entry.target] {
                let judged: FountainJudgement = BesselFountainBasin.judge(level, setting: setting)
                let uniforms: FountainStateUniforms = FountainStateUniforms(level: level, setting: setting)
                let tag: String = "\(id) \(setting.slots)"
                var values: [Int: String] = [:]
                for control in API.controls(level: level, state: Self.state(level, setting: setting)) {
                    values[control.id] = control.value
                }
                for slot in 0..<level.slots.count {
                    let value: String = API.slotValue(slot, level: level, setting: setting)
                    for fragment in Self.slotFragments(level, slot, setting: setting) {
                        #expect(value.contains(fragment), "\(tag) slot \(slot): \"\(fragment)\" in \"\(value)\"")
                    }
                    #expect(values[Self.modeElement(slot)] == value, "\(tag) slot \(slot): the control's value")
                }
                for crown in 0..<level.crowns.count {
                    let value: String = API.crownValue(crown, level: level, setting: setting)
                    let passed: Bool = judged.crowns[crown].passed
                    let fragment: String = Self.crownFragment(level, crown, judgement: judged)
                    #expect(value.contains(fragment), "\(tag) crown \(crown)")
                    #expect(value.hasSuffix(passed ? ", reached" : ", not reached"), "\(tag) crown \(crown): word")
                    #expect((uniforms.crowns[crown] == 1) == passed, "\(tag) crown \(crown): the drawn uniform")
                    #expect(values[Self.crownElementBase + crown]?.contains(value) == true, "\(tag) crown control")
                }
                for slab in 0..<Self.slabs(level).count {
                    let value: String = API.slabValue(slab, level: level, setting: setting)
                    let touched: Bool = Self.slabContact(level, slab, judgement: judged) != nil
                    #expect(value.contains(Self.slabFragment(level, slab, judgement: judged)), "\(tag) slab \(slab)")
                    #expect(value.hasSuffix(", clear") != touched, "\(tag) slab \(slab): the state word")
                    #expect((uniforms.lids[slab] == 1) == touched, "\(tag) slab \(slab): the drawn uniform")
                    #expect(values[Self.slabElementBase + slab]?.contains(value) == true, "\(tag) slab control")
                }
                for ring in 0...level.rings {
                    let value: String = API.ringValue(ring, level: level, setting: setting)
                    #expect(value.contains(Self.ringFragment(ring, judgement: judged)), "\(tag) ring \(ring)")
                }
                let pump: String = API.pumpValue(level: level, setting: setting)
                #expect(pump.contains(Self.pumpFragment(level, judgement: judged)), "\(tag) pump \(pump)")
                #expect(values[Self.pumpID]?.contains(pump) == true, "\(tag) the pump control")
            }
        }
    }

    /// A tap on every crown and slab of the five levels selects it and reads it, with no action and no cue.
    @Test func crownAndSlabTapsRead() throws {
        let viewport: Vec2 = try Self.landscape()
        var taps: Int = 0
        var covered: [String] = []
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            var levelTaps: Int = 0
            defer { #expect(levelTaps > 0, "\(id): at least one crown or slab is tappable") }
            var names: [String] = []
            for crown in 0..<level.crowns.count { names.append("crown \(crown)") }
            for slab in 0..<Self.slabs(level).count { names.append("slab \(slab)") }
            for name in names {
                var rig: Rig = try Rig(level: level, viewport: viewport)
                var clock: Clock = Clock()
                let at: Vec2
                do {
                    at = try Self.point(rig, name, viewport: viewport)
                } catch {
                    // A part covered from the authored camera (spec: hidden parts give hidden elements) has no tap.
                    covered.append("\(id) \(name)")
                    continue
                }
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                levelTaps += 1
                #expect(rig.selection == name, "\(id): the tap selects \(name)")
                let fragments: [String]
                if let pick = Self.parsePick(name), case .crown(let crown) = pick {
                    fragments = [API.crownValue(crown, level: level, setting: level.startSetting),
                                 Self.crownLabel(level, crown)]
                } else {
                    let slab: Int = Int(name.dropFirst(5)) ?? 0
                    fragments = [API.slabValue(slab, level: level, setting: level.startSetting),
                                 Self.slabLabel(level, slab)]
                }
                #expect(Self.reads(Self.heard(outputs), fragments), "\(id) \(name): \(Self.heard(outputs))")
                #expect(rig.sent.isEmpty && Self.cues(outputs).isEmpty, "\(id) \(name): no action, no cue")
                taps += 1
            }
        }
        print("PROBE crown-slab-taps \(taps) covered \(covered)")
    }

    /// A tap on the water reads the ring under it and keeps the selection; a tap on the pump reads "Pump n of P in
    /// use" and keeps it; a tap on the rim says nothing and keeps it; a tap on empty space clears it.
    @Test func waterPumpAndRimTaps() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in ["bf-021", "bf-081"] {
            let level: Level = try Self.level(id)
            var rig: Rig = try Rig(level: level, viewport: viewport)
            var clock: Clock = Clock()
            _ = try rig.key(API.nextSlot)
            let selected: String = rig.selection
            #expect(selected.hasPrefix("dial 0 "), "\(id): Tab selects slot 1")
            let judged: FountainJudgement = BesselFountainBasin.judge(level, setting: level.startSetting)
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            var waterPoint: Vec2? = nil
            var waterRing: Int = 0
            for ring in [level.rings / 2, level.rings / 4, 3 * level.rings / 4] where waterPoint == nil {
                if let p = Self.partPoint(rig.snapshot, level: level, wanted: .water(ring: ring), camera: rig.camera,
                                          viewport: viewport) {
                    let hit: RayHit = Self.rayTest(p, viewport: viewport, camera: rig.camera, geometry: geometry,
                                                   level: level)
                    if case .water(let named) = hit.pick {
                        waterPoint = p
                        waterRing = named
                    }
                }
            }
            guard let water = waterPoint else {
                Issue.record("\(id): no visible water point")
                continue
            }
            let read: [Output] = try Self.tap(&rig, at: water, viewport: viewport, clock: &clock)
            let ringValue: String = API.ringValue(waterRing, level: level, setting: level.startSetting)
            #expect(Self.reads(Self.heard(read), [ringValue, Self.ringFragment(waterRing, judgement: judged)]),
                    "\(id): the water reads ring \(waterRing): \(Self.heard(read))")
            #expect(rig.selection == selected, "\(id): the water tap keeps the selection")
            let pump: Vec2 = try Self.point(rig, "pump", viewport: viewport)
            let pumped: [Output] = try Self.tap(&rig, at: pump, viewport: viewport, clock: &clock)
            #expect(Self.reads(Self.heard(pumped), [API.pumpValue(level: level, setting: level.startSetting),
                                                    Self.pumpFragment(level, judgement: judged)]),
                    "\(id): the pump reads n of P: \(Self.heard(pumped))")
            #expect(rig.selection == selected, "\(id): the pump tap keeps the selection")
            let rim: Vec2 = try Self.point(rig, "rim", viewport: viewport)
            let rimmed: [Output] = try Self.tap(&rig, at: rim, viewport: viewport, clock: &clock)
            #expect(Self.heard(rimmed).isEmpty && Self.cues(rimmed).isEmpty, "\(id): the rim tap says nothing")
            #expect(rig.selection == selected, "\(id): the rim tap keeps the selection")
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

    /// A double tap on empty space, the 0 key and the container's reset view return exactly to
    /// `SphereFraming.authoredCamera(centre:radius:aspect:)` of the snapshot bounds at the viewport's aspect,
    /// landscape and portrait (through `reframe(viewport:)`).
    @Test func resetReturnsTheAuthoredView() throws {
        let landscape: Vec2 = try Self.landscape()
        let portrait: Vec2 = Vec2(landscape.y, landscape.x)
        for viewport in [landscape, portrait] {
            for id in ["bf-021", "bf-081"] {
                var rig: Rig = try Rig(level: try Self.level(id), viewport: landscape)
                API.reframe(&rig.interaction, viewport: viewport)
                let before: String = rig.play.state.fingerprint
                let authored: OrbitCamera = SphereFraming.authoredCamera(centre: rig.snapshot.boundsCentre,
                                                                         radius: rig.snapshot.boundsRadius,
                                                                         aspect: viewport.x / viewport.y)
                var clock: Clock = Clock()
                let start: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                _ = try Self.drag(&rig, from: start, by: Vec2(120, 60), moves: 8, viewport: viewport, clock: &clock)
                #expect(rig.orbit.isMoved, "\(id): the drag moved the camera")
                let spot: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                let outputs: [Output] = try Self.doubleTap(&rig, at: spot, viewport: viewport, clock: &clock)
                #expect(Self.moved(outputs) && !rig.orbit.isMoved, "\(id) \(Self.text(viewport)): the reset")
                #expect(Self.sameView(rig.camera, authored), "\(id) \(Self.text(viewport)): the authored view")
                _ = try Self.drag(&rig, from: spot, by: Vec2(-90, 30), moves: 6, viewport: viewport, clock: &clock)
                let key: Output = try rig.key(API.resetView)
                #expect(API.cameraChanged(key) && Self.sameView(rig.camera, authored), "\(id): the 0 key resets")
                _ = try Self.drag(&rig, from: spot, by: Vec2(60, -40), moves: 6, viewport: viewport, clock: &clock)
                let access: Output = try rig.access(.resetView, control: -1)
                #expect(API.cameraChanged(access) && Self.sameView(rig.camera, authored), "\(id): reset view")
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

    // MARK: T-R03G0706-019 — keyboard and accessibility (US4, SC-R03G0706-004)

    /// The keyboard (Tab to the slot, then the arrow of the intent; Escape for a sweep returned to 0) or
    /// accessibility (increment or decrement on the dial's element; activate for a sweep returned to 0) transcript
    /// of a parity intent.
    static func nonTouch(_ spec: Spec, keyboard: Bool, viewport: Vec2) throws -> Rig {
        guard let intent = spec.intent, let dial = FountainDial(rawValue: intent.dial) else {
            throw FixtureError.missing("\(spec.name): no intent")
        }
        var rig: Rig = try Rig(level: try Self.level(spec.level), setup: try parseActions(spec.setup ?? []),
                               viewport: viewport)
        let element: Int = dial == .mode ? modeElement(intent.slot) : levelElement(intent.slot)
        if keyboard {
            _ = try rig.tabTo(intent.slot)
            #expect(rig.selection.hasPrefix("dial \(intent.slot) "), "\(spec.name): Tab reaches slot \(intent.slot)")
            if intent.direction == 0 {
                _ = try rig.key(API.clearSelection)
            } else {
                _ = try rig.key(Key.step(dial: dial, direction: intent.direction > 0 ? 1 : -1))
            }
        } else if intent.direction == 0 {
            _ = try rig.access(.activate, control: element)
        } else {
            _ = try rig.access(intent.direction > 0 ? .increment : .decrement, control: element)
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
                #expect(rig.problems.isEmpty && rig.refusals.isEmpty, "\(name): at most one action, accepted")
                if same && mode { keyboard += 1 }
                if same && !mode { assistive += 1 }
            }
        }
        print("PROBE parity keyboard \(keyboard)/16 accessibility \(assistive)/16")
        #expect(keyboard == 16 && assistive == 16, "16 intents by keyboard and by accessibility")
    }

    @Test func keyTableAndCommands() throws {
        let table: [SceneKeyBinding<Key>] = API.bindings
        #expect(table.count == 16, "16 bindings")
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
        let inputs: [String] = ["\t", "\t", "c", "c", "l", "l", SceneKeyInput.rightArrow, SceneKeyInput.leftArrow,
                                SceneKeyInput.upArrow, SceneKeyInput.downArrow, SceneKeyInput.escape, "z", "z", "r",
                                " ", "0"]
        let modifiers: [SceneKeyModifiers] = [none, [.shift], none, [.shift], none, [.shift], none, none, none, none,
                                              none, [.command], [.shift, .command], [.command], none, none]
        let wanted: [Key] = [API.nextSlot, API.previousSlot, API.nextCrown, API.previousCrown, API.nextSlab,
                             API.previousSlab, API.modePlus, API.modeMinus, API.levelPlus, API.levelMinus,
                             API.clearSelection, API.undo, API.redo, API.restart, API.check, API.resetView]
        for index in 0..<inputs.count {
            let found: Key? = API.keyCommand(input: inputs[index], modifiers: modifiers[index])
            #expect(found == wanted[index],
                    "\(inputs[index]) \(modifiers[index].rawValue): \(String(describing: found))")
        }
        let unknownInputs: [String] = ["x", "z", "\t", "r", "0"]
        let unknownModifiers: [SceneKeyModifiers] = [none, none, [.command], none, [.shift]]
        for index in 0..<unknownInputs.count {
            #expect(API.keyCommand(input: unknownInputs[index], modifiers: unknownModifiers[index]) == nil,
                    "\(unknownInputs[index]) \(unknownModifiers[index].rawValue)")
        }
    }

    /// FR-R03G0706-007 on bf-081 (3 slots, 4 crowns, 2 slabs): with nothing selected Tab starts at slot 1 and wraps,
    /// ⇧Tab at the last slot, C and L at the first crown and slab, ⇧C and ⇧L at the last; every selection reads its
    /// part; arrows with no slot selected (nothing, or a crown) say "Select a slot first" and send nothing.
    @Test func noSelectionKeyStarts() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("bf-081")
        let start: FountainSetting = level.startSetting
        let slots: Int = level.slots.count
        var tab: Rig = try Rig(level: level, viewport: viewport)
        var order: [String] = []
        for _ in 0...slots {
            let output: Output = try tab.key(API.nextSlot)
            let parts: [Substring] = tab.selection.split(separator: " ")
            order.append(parts.count == 3 ? String(parts[1]) : tab.selection)
            if parts.count == 3, let slot = Int(parts[1]) {
                let value: String = API.slotValue(slot, level: level, setting: start)
                #expect(Self.reads(Self.spoken(API.feedback(output)), [value]), "Tab reads slot \(slot)")
            }
        }
        #expect(order == ["0", "1", "2", "0"], "Tab from nothing: slot 1, then wrapping: \(order)")
        var back: Rig = try Rig(level: level, viewport: viewport)
        _ = try back.key(API.previousSlot)
        #expect(back.selection.hasPrefix("dial \(slots - 1) "), "⇧Tab starts at the last slot")
        let lastCrown: Int = level.crowns.count - 1
        let lastSlab: Int = Self.slabs(level).count - 1
        let starts: [(Key, String)] = [(API.nextCrown, "crown 0"), (API.previousCrown, "crown \(lastCrown)"),
                                       (API.nextSlab, "slab 0"), (API.previousSlab, "slab \(lastSlab)")]
        for (command, wanted) in starts {
            var rig: Rig = try Rig(level: level, viewport: viewport)
            let output: Output = try rig.key(command)
            #expect(rig.selection == wanted, "\(API.kindName(command)) from nothing: \(rig.selection)")
            let value: String
            if command == API.nextCrown || command == API.previousCrown {
                value = API.crownValue(Int(wanted.dropFirst(6)) ?? 0, level: level, setting: start)
            } else {
                value = API.slabValue(Int(wanted.dropFirst(5)) ?? 0, level: level, setting: start)
            }
            #expect(Self.reads(Self.spoken(API.feedback(output)), [value]), "\(wanted) is read")
        }
        var rig: Rig = try Rig(level: level, viewport: viewport)
        for command in [API.modePlus, API.levelMinus] {
            let output: Output = try rig.key(command)
            #expect(Self.spoken(API.feedback(output)) == [Self.selectSlotFirst], "an arrow with nothing selected")
        }
        _ = try rig.key(API.nextCrown)
        let onCrown: Output = try rig.key(API.levelPlus)
        #expect(Self.spoken(API.feedback(onCrown)) == [Self.selectSlotFirst], "an arrow with a crown selected")
        #expect(rig.sent.isEmpty, "no action")
        _ = try rig.key(API.clearSelection)
        #expect(rig.selection == "none" && rig.pending == "none", "Escape clears the selection")
    }

    /// Research D7 on bf-044 (amplitude, fixed, full): per slot a mode and a level element (a fixed slot one static
    /// element), per crown and slab a static element, the pump; labels, values and actions; the elements cover the
    /// element pickables; increment, decrement, activate, the named actions and the container's reset view.
    @Test func accessibilityControls() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("bf-044")
        let start: FountainSetting = level.startSetting
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let list: [ObjectControl] = API.controls(level: level, state: rig.play.state)
        var byID: [Int: ObjectControl] = [:]
        for control in list where control.label != "Reset view" { byID[control.id] = control }
        var wanted: [Int] = []
        for slot in 0..<level.slots.count {
            wanted.append(Self.modeElement(slot))
            if level.slots[slot].kind != .fixed { wanted.append(Self.levelElement(slot)) }
        }
        for crown in 0..<level.crowns.count { wanted.append(Self.crownElementBase + crown) }
        for slab in 0..<Self.slabs(level).count { wanted.append(Self.slabElementBase + slab) }
        wanted.append(Self.pumpID)
        #expect(byID.keys.sorted() == wanted.sorted(), "one element per dial, crown, slab and the pump")
        for slot in 0..<level.slots.count {
            let value: String = API.slotValue(slot, level: level, setting: start)
            if level.slots[slot].kind == .fixed {
                let control: ObjectControl? = byID[Self.modeElement(slot)]
                #expect(control?.kind == .staticElement && control?.value == value, "fixed slot \(slot): static")
                continue
            }
            let dials: [(Int, String)] = [(Self.modeElement(slot), "Slot \(slot + 1) mode"),
                                          (Self.levelElement(slot), "Slot \(slot + 1) level")]
            for (element, label) in dials {
                let control: ObjectControl? = byID[element]
                #expect(control?.label == label && control?.value == value, "\(label): label and value")
                #expect(control?.kind == .adjustable && control?.actions == Self.commonActions, "\(label): kind")
            }
        }
        for crown in 0..<level.crowns.count {
            let control: ObjectControl? = byID[Self.crownElementBase + crown]
            #expect(control?.label == Self.crownLabel(level, crown) && control?.kind == .staticElement, "crown")
        }
        for slab in 0..<Self.slabs(level).count {
            let control: ObjectControl? = byID[Self.slabElementBase + slab]
            #expect(control?.label == Self.slabLabel(level, slab) && control?.kind == .staticElement, "slab")
        }
        #expect(byID[Self.pumpID]?.label == "Pump" && byID[Self.pumpID]?.kind == .staticElement, "the pump")
        let controls: SceneControls = try SceneControls(Array(byID.values).sorted { (a: ObjectControl,
                                                                                    b: ObjectControl) -> Bool in
            a.id < b.id
        })
        let elementPickables: [Pickable] = API.elementPickables(rig.snapshot, level: level)
        let coverage: ControlCoverage = controls.coverage(pickables: elementPickables)
        #expect(coverage.undescribed.isEmpty && coverage.orphans.isEmpty, "coverage \(coverage)")
        let vp: Mat4 = SceneTestGeometry.viewProjection(rig.camera, viewport)
        let elements: [SceneElement] = controls.elements(pickables: elementPickables, viewProjection: vp,
                                                         viewport: viewport)
        var framed: Int = 0
        for element in elements where element.frame.width > 0 && element.frame.height > 0 { framed += 1 }
        #expect(framed == byID.count, "every element has a frame: \(framed)/\(byID.count)")
        // Steps on the full slot 2, a locked answer on the amplitude slot's mode, a crown read, the named actions.
        _ = try rig.access(.increment, control: Self.levelElement(2))
        _ = try rig.access(.decrement, control: Self.modeElement(2))
        #expect(Self.describe(rig.sent) == ["step slot.2.level +1 1", "step slot.2.mode -1 2"], "increment, decrement")
        let locked: Output = try rig.access(.increment, control: Self.modeElement(0))
        #expect(Self.visibleCues(API.feedback(locked)) == ["lockSlot"], "the locked mode dial: the cue")
        #expect(Self.spoken(API.feedback(locked)) == [Self.lockedModeText(0)], "the locked mode dial: the text")
        let read: Output = try rig.access(.activate, control: Self.crownElementBase)
        #expect(rig.selection == "crown 0", "activate selects crown 0")
        let crownValue: String = API.crownValue(0, level: level, setting: rig.setting)
        #expect(Self.reads(Self.spoken(API.feedback(read)), [crownValue]), "activate reads crown 0")
        for name in Self.commonActions { _ = try rig.access(.named(name), control: Self.levelElement(2)) }
        var ignored: [Output] = []
        ignored.append(try rig.access(.named("Bogus"), control: Self.levelElement(2)))
        ignored.append(try rig.access(.activate, control: 9_999))
        ignored.append(try rig.access(.increment, control: Self.crownElementBase))
        let wantedSent: [String] = ["step slot.2.level +1 1", "step slot.2.mode -1 2", "undo 3", "redo 4",
                                    "restart 5", "commit 6"]
        #expect(Self.describe(rig.sent) == wantedSent, "the named actions: \(Self.describe(rig.sent))")
        #expect(Self.heard(ignored).isEmpty && Self.cues(ignored).isEmpty, "other actions and ids do nothing")
        var clock: Clock = Clock()
        let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
        _ = try Self.drag(&rig, from: empty, by: Vec2(90, 30), moves: 6, viewport: viewport, clock: &clock)
        let reset: Output = try rig.access(.resetView, control: -1)
        #expect(API.cameraChanged(reset) && !rig.orbit.isMoved, "the container's reset view")
    }

    // MARK: T-R03G0706-021 — refusals and announcements (US5, SC-R03G0706-005)

    /// The 11 refusal transcripts (one per `FountainRejectReason`) and the 2 blocked-drag cases (a fixed slot, an
    /// amplitude slot's mode dial): the rules' cue and the table's text; the state and the selection stay.
    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var reasons: Set<String> = []
        var cases: Int = 0
        for spec in fixture.transcripts where spec.kind == "refusal" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.count == 1, "\(spec.name): one refusal")
            let setup: (fingerprint: String, moves: Int) = Self.expectedEnd(run.level, run.setup)
            #expect(run.fingerprint == setup.fingerprint, "\(spec.name): the fingerprint is unchanged")
            for refusal in run.rig.refusals {
                reasons.insert(refusal.rejection.reason.rawValue)
                #expect(Self.cueNames(refusal.feedback).contains(refusal.rejection.cue.rawValue)
                        || refusal.rejection.cue == .none, "\(spec.name): the rules' cue is shown")
                if refusal.rejection.reason == .staleTick {
                    #expect(Self.spoken(refusal.feedback).isEmpty && Self.visibleCues(refusal.feedback).isEmpty,
                            "\(spec.name): a stale tick says nothing")
                }
            }
            cases += 1
        }
        #expect(reasons == Self.allReasons, "every reason refused: \(reasons.sorted())")
        var lockedKinds: Set<String> = []
        for spec in fixture.transcripts where spec.kind == "blocked" && (spec.expect.cues ?? []) == ["lockSlot"] {
            let level: Level = try Self.level(spec.level)
            for step in spec.steps {
                guard let at = step.at, let pick = Self.parsePick(at), case .dial(let slot, _) = pick else { continue }
                lockedKinds.insert(level.slots[slot].kind.rawValue)
            }
        }
        cases += lockedKinds.count
        #expect(lockedKinds == ["fixed", "amplitude"], "blocked drags on a fixed and on an amplitude slot")
        #expect(cases == 13, "the 11 reasons and the 2 blocked drags of SC-R03G0706-005")
        // A refused action keeps the selection.
        var kept: Rig = try Rig(level: try Self.level("bf-001"), viewport: viewport)
        _ = try kept.tabTo(0)
        let selected: String = kept.selection
        try kept.forge(.step(slot: 0, dial: .level, direction: 2, control: "slot.0.level", tick: 1))
        #expect(kept.refusals.count == 1 && kept.selection == selected, "the selection stays after a refusal")
    }

    /// The fixed refusal and commit texts of the spec's clarifications.
    @Test func refusalAndCommitTexts() throws {
        let level: Level = try Self.level("bf-061")
        let start: FountainSetting = level.startSetting
        let playing: State = Self.state(level, setting: start)
        let rows: [(FountainRejectReason, Int?, String?)] = [
            (.levelEnded, 0, nil), (.staleTick, 0, nil),
            (.unknownControl, 0, SceneAnnouncements.notPossible), (.badDirection, 0, SceneAnnouncements.notPossible),
            (.fixedSlot, 1, Self.fixedText(1)), (.modeLocked, 0, Self.lockedModeText(0)),
            (.levelLimit, 2, Self.limitText(2, at: 2)), (.pumpOverrun, 0, Self.pumpFull),
            (.budgetExhausted, 0, SceneAnnouncements.noMovesLeft),
            (.nothingToUndo, nil, SceneAnnouncements.nothingToUndo),
            (.nothingToRedo, nil, SceneAnnouncements.nothingToRedo),
        ]
        for (reason, slot, wanted) in rows where reason != .levelEnded {
            let found: String? = API.refusalText(reason, slot: slot, level: level, state: playing)
            #expect(found == wanted,
                    "\(reason.rawValue) slot \(String(describing: slot)): \(String(describing: found))")
        }
        let low: State = Self.state(level, setting: Self.withLevel(start, slot: 0, value: -2))
        #expect(API.refusalText(.levelLimit, slot: 0, level: level, state: low) == Self.limitText(0, at: -2),
                "the limit text at −L")
        let solved: State = State(levelFingerprint: level.fingerprint, setting: start, movesSpent: 1, lastTick: 1,
                                  status: .solved)
        let outOfMoves: State = State(levelFingerprint: level.fingerprint, setting: start, movesSpent: level.budget,
                                      lastTick: 9, status: .failed(.noMovesLeft))
        let impossible: State = State(levelFingerprint: level.fingerprint, setting: start, movesSpent: 0,
                                      lastTick: 1, status: .failed(.impossible))
        #expect(API.refusalText(.levelEnded, slot: 0, level: level, state: solved)
                == SceneAnnouncements.levelEnded(failed: false), "levelEnded on a solved level")
        #expect(API.refusalText(.levelEnded, slot: 0, level: level, state: outOfMoves)
                == SceneAnnouncements.levelEnded(failed: true), "levelEnded on a level out of moves")
        #expect(API.refusalText(.levelEnded, slot: 0, level: level, state: impossible) == Self.impossibleText,
                "levelEnded on an impossible level")
        let statuses: [(FountainStatus, String?)] = [
            (.playing, nil), (.solved, SceneAnnouncements.solved),
            (.blocked(.crownUnmet(ring: 4)), Self.crownUnmetText(4)),
            (.blocked(.lidContact(lid: 0, ring: 10)), Self.lidContactText(0, ring: 10)),
            (.failed(.noMovesLeft), SceneAnnouncements.outOfMoves),
            (.failed(.impossible), Self.impossibleText),
        ]
        for (status, wanted) in statuses {
            #expect(API.commitText(status) == wanted, "commit text of \(status.canonicalText)")
        }
        let rig: Rig = try Rig(level: level, viewport: try Self.landscape())
        let step: Action = .step(slot: 0, dial: .level, direction: -1, control: "slot.0.level", tick: 1)
        let pump: [Feedback] = API.rejected(rig.interaction, ActionRejected(reason: .pumpOverrun), action: step,
                                            state: playing)
        #expect(Self.visibleCues(pump) == ["flashPump"] && Self.spoken(pump) == [Self.pumpFull], "pump: cue, text")
        let stale: [Feedback] = API.rejected(rig.interaction, ActionRejected(reason: .staleTick), action: step,
                                             state: playing)
        #expect(Self.spoken(stale).isEmpty && Self.visibleCues(stale).isEmpty, "a stale tick: nothing")
    }

    /// The texts after accepted actions: a step reads the stepped dial's slot; undo and redo read the selection;
    /// restart with nothing selected says nothing; a commit says its status's text (crownUnmet, solved, noMovesLeft,
    /// impossible live; lidContact live when a curriculum start setting touches a lid, else by the table).
    @Test func acceptedTexts() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("bf-041")
        var rig: Rig = try Rig(level: level, viewport: viewport)
        _ = try rig.tabTo(0)
        _ = try rig.key(API.levelPlus)
        let stepped: String = API.slotValue(0, level: level, setting: rig.setting)
        #expect(Self.spoken(rig.feedback).last?.contains(stepped) == true, "a step reads the stepped slot")
        _ = try rig.key(API.undo)
        let undone: String = API.slotValue(0, level: level, setting: rig.setting)
        #expect(Self.spoken(rig.feedback).last?.contains(undone) == true, "undo reads the selected slot")
        _ = try rig.key(API.nextCrown)
        _ = try rig.key(API.redo)
        let crown: String = API.crownValue(0, level: level, setting: rig.setting)
        #expect(Self.spoken(rig.feedback).last?.contains(crown) == true, "redo reads the selected crown")
        _ = try rig.key(API.clearSelection)
        let before: Int = Self.spoken(rig.feedback).count
        _ = try rig.key(API.restart)
        #expect(Self.spoken(rig.feedback).count == before, "restart with nothing selected says nothing")
        _ = try rig.key(API.check)
        if let text = API.commitText(rig.play.state.status) {
            #expect(Self.spoken(rig.feedback).last == text, "the commit's status text")
        }
        #expect(Self.describe(rig.sent) == ["step slot.0.level +1 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every action accepted")
        // bf-001: a commit at the start (crown at ring 3 unmet), the witness and a commit (solved), five steps that
        // miss and a commit (out of moves); the impossible copy of bf-001.
        let one: Level = try Self.level("bf-001")
        let scripts: [([String], String)] = [
            ([], Self.crownUnmetText(3)),
            (["step slot.0.level +1 1"], SceneAnnouncements.solved),
            (["step slot.0.level +1 1", "step slot.0.level -1 2", "step slot.0.level +1 3", "step slot.0.level -1 4",
              "step slot.0.level -1 5"], SceneAnnouncements.outOfMoves),
        ]
        for (setup, wanted) in scripts {
            var play: Rig = try Rig(level: one, setup: try Self.parseActions(setup), viewport: viewport)
            _ = try play.key(API.check)
            #expect(Self.spoken(play.feedback).last == wanted, "bf-001 after \(setup.count) steps: \(wanted)")
        }
        var hopeless: Rig = try Rig(level: try Self.impossibleLevel(), viewport: viewport)
        _ = try hopeless.key(API.check)
        #expect(hopeless.play.state.status == .failed(.impossible), "the impossible level fails at a commit")
        #expect(Self.spoken(hopeless.feedback).last == Self.impossibleText, "the impossible commit text")
        try hopeless.forge(.step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 2))
        #expect(Self.spoken(hopeless.feedback).last == Self.impossibleText, "levelEnded on an impossible level")
        var lidLevel: Level? = nil
        for entry in try Self.loaded.get().entries where lidLevel == nil {
            let judged: FountainJudgement = BesselFountainBasin.judge(entry.level, setting: entry.level.startSetting)
            let reason: FountainReason? = judged.reason
            if case .lidContact = reason { lidLevel = entry.level }
        }
        guard let touching = lidLevel else {
            print("PROBE accepted-texts no curriculum start touches a lid; lidContact checked by the table only")
            return
        }
        var lid: Rig = try Rig(level: touching, viewport: viewport)
        _ = try lid.key(API.check)
        if case .blocked(.lidContact(let index, let ring)) = lid.play.state.status {
            #expect(Self.spoken(lid.feedback).last == Self.lidContactText(index, ring: ring), "\(touching.id) lid")
        } else {
            Issue.record("\(touching.id): a commit at a touching start is blocked by a lid")
        }
        print("PROBE accepted-texts lidContact \(touching.id)")
    }

    /// Forged shared-flow outputs (the internal entry, plan.md fail-closed paths): a pending count beyond ±1 or on a
    /// locked dial and a commit beyond ±1, of 0 or on a locked dial send nothing; a select outside the level does
    /// nothing; two commits send one action.
    @Test func forgedFlowEventsSendNothing() throws {
        let level: Level = try Self.level("bf-041")
        let rig: Rig = try Rig(level: level, viewport: try Self.landscape())
        let state: State = rig.play.state
        var interaction: Interaction = rig.interaction
        let level1: FountainControl = .dial(slot: 1, dial: .level)
        let locked: FountainControl = .dial(slot: 0, dial: .mode)
        let quiet: [[TwistGestureEvent<FountainControl>]] = [
            [.pending(level1, 2)], [.pending(locked, 1)], [.commit(locked, 1)], [.commit(level1, 2)],
            [.commit(level1, 0)], [.select(.dial(slot: 9, dial: .mode))], [.select(.crown(level.crowns.count))],
            [.select(.slab(8))],
        ]
        for events in quiet {
            let out: Output = API.applyFlow(&interaction, events, state: state, tick: 5)
            #expect(API.actions(out).isEmpty, "\(events): no action")
            #expect(API.selection(interaction) == "none" && API.pending(interaction) == "none", "\(events): no state")
        }
        _ = API.applyFlow(&interaction, [.select(level1), .pending(level1, 1)], state: state, tick: 5)
        #expect(API.selection(interaction) == "dial 1 level" && API.pending(interaction) == "1 level 1", "a twist")
        let commits: Output = API.applyFlow(&interaction, [.commit(level1, 1), .commit(level1, -1)], state: state,
                                            tick: 5)
        #expect(Self.describe(API.actions(commits)) == ["step slot.1.level +1 5"], "one action per output")
        #expect(API.pending(interaction) == "none", "the commit ends the pending step")
    }

    // MARK: T-R03G0706-023 — replay determinism and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.outcome == second.outcome, "\(spec.name): the same outputs twice")
            let played: [Action] = first.setup + first.rig.sent
            let digest: String = BesselFountainReplay.digest(first.level, actions: played)
            let expected: [Action] = first.setup + (try Self.parseActions(spec.expect.actions))
            #expect(digest == BesselFountainReplay.digest(first.level, actions: expected),
                    "\(spec.name): the replay digest of the expected actions")
            lines += "\(spec.name) \(first.fingerprint) \(digest)\n"
        }
        let hex: String = StableHash.sha256Hex(Array(lines.utf8))
        print("PROBE interaction-digest \(hex)")
        #expect(hex.count == 64)
        guard !Self.pinnedInteractionDigest.isEmpty else {
            print("PROBE interaction-digest unpinned: the lead pins \(hex) after two agreeing host runs")
            return
        }
        #expect(hex == Self.pinnedInteractionDigest, "pinned interaction digest (computed \(hex))")
    }

    // MARK: R03-G17-06 T-R03G1706-016 — a command ends a sweep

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
        var rig: Rig = try Rig(level: try Self.level("bf-001"), viewport: viewport)
        var driver: Driver = Driver(viewport: viewport)
        // One accepted turn, so the undo has something to take back.
        let first: Step = try Self.holdSweep("bf-001-level-minus", rig: &rig, driver: &driver, fixture: fixture)
        _ = try Self.perform(first, rig: &rig, driver: &driver)
        try #require(Self.describe(rig.sent) == ["step slot.0.level -1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second sweep, held at +1.
        let release: Step = try Self.holdSweep("bf-001-long-sweep", rig: &rig, driver: &driver, fixture: fixture)
        try #require(rig.pending == "0 level 1", "the sweep is held at +1: \(rig.pending)")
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
        let again: Step = try Self.holdSweep("bf-001-long-sweep", rig: &rig, driver: &driver, fixture: fixture)
        #expect(rig.pending == "0 level 1", "the next sweep is pending: \(rig.pending)")
        _ = try Self.perform(again, rig: &rig, driver: &driver)
        #expect(Self.describe(rig.sent) == ["step slot.0.level -1 1", "undo 2", "step slot.0.level +1 3"],
                "the next sweep acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
        #expect(driver.failures.isEmpty, "\(driver.failures)")
    }
}
