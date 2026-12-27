// PhasePrismInteractionTests — feature R03-G08-06 T-R03G0806-012, 014, 016, 017, 019, 021 and 023 (agent E)
// (FR-R03G0806-001 … 011; SC-R03G0806-001 … 006; spec US1 … US5, Edge Cases and Counterexamples 1 … 3; research
// D1 … D7, D9, D10; data-model.md; contracts/interaction.md §PhasePrismScene). Host tests of the pure Phase Prism input
// controller, modelled on BesselFountainInteractionTests (R03-G07-06).
//
// Fixture: Fixtures/interaction-transcripts.json (schema 1, sorted keys, viewport 844 × 390, synthetic timestamps).
// Per transcript a name, a kind (plus, minus, longSweep, returned — the 16 touch intents of SC-001 —, edge, blocked or
// refusal), a level, optional setup actions applied to the play first, the parity intent (dial "chamber" or
// "harmonic", its index and the direction, 0 for a sweep returned to 0), a note with the derivation of the expected
// values, and steps:
//   - `pointer` {id, phase, at, offset}: `at` names "chamber i", "source p", "ring r", "cage t", "bead p k l",
//     "frame", "empty" or "here" (the pointer's last point);
//   - `sweep` {direction, points}: the finger moves `points` points of twist travel in moves of at most 8 points:
//     along screen +x (× direction) when the dial taken at touch-down has no usable ring twist (a harmonic dial
//     always; a phase dial when `twist(chamber:…)` is nil or the finger is within the touch radius of its centre),
//     else along the screen circle about the ring's projected centre through the finger, in the sense whose shared
//     travel is +direction (research D3, D9: sweeps are expressed by intent, so a framing change does not break them);
//   - `drift` {chamber, minTravel}: three moves onto the named chamber's point, the x kept at least `minTravel` points
//     right of the touch-down (counterexample 2);
//   - `cancel` (the system cancel); `key` {command}; `accessibility` {id, action}; `forge` {action} (an action no
//     input produced); `time` {t}; `tick` {n} (the presenter's tick);
// and per step optional checks after it: `selection` ("chamber i", "source p", "ring r", "cage t", "none"),
// `pending` ("chamber i k", "source p k" or "none"), `preview` ("chamber i k" / "source p k":
// `PhasePrismCrystal.stepped(level, setting, variable:, direction: k)`, or "none"), `pick` (what the independent ray
// test and the controller's `pick` both name at the pointer's last point). Expected: the sent actions as text
// ("chamber.i ±d t", "harmonic.p ±d t", "undo t", "redo t", "restart t", "commit t"), the moves spent, the refusals
// ("<reason> <cue>") with their announcements, and where given every announcement, every visible cue and whether the
// camera moved. Announcements starting with "@" name a shared text. The final fingerprint and the replay digest are
// not stored: they are recomputed by a fresh `PhasePrismPlay` and `PhasePrismReplay.digest` applying setup + expected
// actions (independent of the controller), and all of them are hashed into the pinned `PROBE interaction-digest`.
//
// Pointer locations are computed, never stored. A named part resolves to the projected centroid of one of its
// triangles, nearest the part's anchor first, that the independent ray test names as that part by a surface hit;
// "empty" is the first point of a coarse scan the ray test names empty. The ray test: a ray against every part's
// triangles (chamber i id i, source p 100 + p, light p 200 + p, rings 300, cages 400, frame 500; research D2),
// nearest in depth (ties within 1e-9 · max(1, t): the lower id). A rings hit is the target bead (packet, then bead
// order) whose centre (x_l, y_k, z_p) is nearest the hit point; a cages hit the trap whose centre (x_l, y_k, 0) is
// nearest the hit point with z set to 0; a light p hit the lit facet (numerator above 0, row-major) of packet p whose
// centre is nearest (ties: the lower index). Without a surface hit, the chamber, source, rings or cages part whose
// projected triangles come nearest within 22 points (FR-R03G0806-002: lights and the frame take no part), split by
// the same rules at the nearest projected point. World places (R03-G08-04, written independently): lane l at
// x = l − (lanes − 1) ÷ 2, row k at y = 0.90 (layers ÷ 2 − k), packet p at z = 0.44 (p − (P − 1) ÷ 2), a chamber of
// layer k on lane l at (x_l + 0.5, (y_{k−1} + y_k) ÷ 2, −0.80) with its hub 0.16 in front, a source at (x_s, y_0, z_p).
//
// The harness plays the presenter: it applies every returned action to `PhasePrismPlay` at a tick that starts after
// the setup's last tick and grows by 1 per sent action, recompiles the snapshot (tier 0, `PrismSceneCache`) when the
// setting changes, reports an accepted action with `accepted(_:state:)` and a refusal with `rejected(_:action:state:)`.
// Taps start 1 s after the previous event; moves are 0.02 s apart.
//
// API (contracts/interaction.md). Every call goes through `API` below, so a rename is one edit. Behaviour these tests
// rely on beyond the contract (spec FR-R03G0806-004, 007 … 009, research D7, D10; listed in the agent report): the
// output carries `actions`, `feedback`, `cameraChanged`, `selection` and `pending`; a tap or selection announces
// exactly the part's reading (`chamberReading` = label + ", " + value, `sourceReading` = label + " " + value,
// `ringReading` and `cageReading` = label + ": " + value); a bead pick is `.bead`, its target `.selectable(.bead)`
// and its tap reads `beadText` without selecting; intensities read "n of 4^k", full light "full"; refusal and
// commit texts are the spec's fixed table (`commitText(_:level:)`); "Select a chamber or a source first" for arrows
// with no dial selected. Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
//
// The ray-test oracles (`viewProjection`, `screen`, `inside`, `rayHitsBox`, `triangleEntry`) call the shared
// `SceneTestGeometry` of lift M6 (VisualCoreScenes, DEBUG); the depth order, splits and fallback stay in this file.
import Foundation
import PhasePrismCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PhasePrismScene

@Suite("PhasePrismInteraction")
struct PhasePrismInteractionTests {
    typealias Level = PhasePrismLevel
    typealias Snapshot = PrismSceneSnapshot
    typealias Setting = PrismSetting
    typealias Action = PhasePrismAction
    typealias State = PrismPlayState
    typealias Play = PhasePrismPlay
    typealias Compiler = PhasePrismSceneCompiler
    typealias Interaction = PhasePrismInteraction
    typealias Output = PrismInteractionOutput
    typealias Feedback = PrismFeedback
    typealias Key = PrismKeyCommand
    typealias Pick = PrismPick
    typealias Entry = PrismCurriculumEntry

    // MARK: Constants

    /// The pinned interaction digest (T-R03G0806-023): the value printed as `PROBE interaction-digest <hex>`, pinned
    /// by the lead on 2026-12-10 after two agreeing host runs (interaction-host-1 and interaction-host-2).
    static let pinnedInteractionDigest: String = "84f45f7d5e5624c3775ff71b82d16854957850116f253a6c01e42e633a38de0e"
    /// The shared picker's minimum touch radius and the standard step travel (data-model.md), points.
    static let touchRadius: Double = 22
    static let stepTravel: Double = 24
    /// The levels of the touch transcripts, the readings and the picking lattice (SC-001 … 004).
    static let transcriptLevels: [String] = ["pp-001", "pp-021", "pp-041", "pp-081"]
    static let readingLevels: [String] = ["pp-001", "pp-021", "pp-041", "pp-061", "pp-081"]
    static let pickingLevels: [String] = ["pp-021", "pp-041", "pp-081"]
    /// Every level a fixture transcript may name.
    static let fixtureLevels: Set<String> = ["pp-001", "pp-021", "pp-041", "pp-061", "pp-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a resolved point keeps from the viewport edge, points.
    static let edgeMargin: Double = 20
    /// The most candidate triangles tried per named part.
    static let candidateLimit: Int = 600
    /// The longest pointer move of a sweep, points.
    static let sweepMove: Double = 8
    /// The custom actions of every element (data-model.md, research D7).
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The input settings' reason code.
    static let inputReasonCode: String = "r3-g08.input"
    /// World geometry of R03-G08-04 (written independently): row pitch, packet pitch, back plane, hub depth and the
    /// pointer circle's radius.
    static let rowPitch: Double = 0.90
    static let packetPitch: Double = 0.44
    static let backZ: Double = -0.80
    static let hubDepth: Double = 0.16
    static let pointerRadius: Double = 0.16
    /// Pick ids of research D2 and element ids of research D7.
    static let sourceBase: Int = 100
    static let lightBase: Int = 200
    static let ringsID: Int = 300
    static let cagesID: Int = 400
    static let frameID: Int = 500
    static let ringElementBase: Int = 1000
    static let cageElementBase: Int = 2000
    /// The fixture's transcript kinds.
    static let parityKinds: Set<String> = ["plus", "minus", "longSweep", "returned"]
    static let allKinds: Set<String> = parityKinds.union(["edge", "blocked", "refusal"])
    /// Every refusal reason of the rules (SC-R03G0806-005).
    static let allReasons: Set<String> = ["levelEnded", "staleTick", "unknownControl", "badDirection",
                                          "fixedChamber", "harmonicLocked", "budgetExhausted", "nothingToUndo",
                                          "nothingToRedo"]
    /// Fixed texts of the spec (FR-R03G0806-007, the refusal and commit tables).
    static let selectDialFirst: String = "Select a chamber or a source first"
    static let impossibleText: String = "No setting solves this crystal"
    static let notSolvedPrefix: String = "Not solved yet \u{2014} "
    /// Packet colours of the R03-G08-05 table (spec Assumptions).
    static let colours: [String] = ["cyan", "magenta", "amber"]
    /// Pointer words of dial 0 … 3 (R03-G08-04: up, right, down, left).
    static let pointerWords: [String] = ["up", "right", "down", "left"]

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Assumed API (one place for every call of agent D's pure layer)

    /// Every call of an assumed signature; the lead aligns the names here.
    enum API {
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            PhasePrismInteraction(level: level, snapshot: snapshot, settings: PrismInputSettings.standard,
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

        static func rejected(_ interaction: Interaction, _ rejection: PrismRejection, action: Action,
                             state: State) -> [Feedback] {
            interaction.rejected(rejection, action: action, state: state)
        }

        static func preview(_ interaction: Interaction, _ state: State) -> Setting? {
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

        /// "chamber i", "source p", "ring r", "cage t" or "none" (0-based).
        static func describe(selection: PrismSelection?) -> String {
            guard let selection else { return "none" }
            switch selection {
            case .dial(let variable): return describe(variable: variable)
            case .ring(let ring): return "ring \(ring)"
            case .cage(let cage): return "cage \(cage)"
            }
        }

        /// "chamber i k", "source p k" or "none" (a count of 0 reads as none, as the output reports).
        static func describe(pending: PrismPendingStep?) -> String {
            guard let pending, pending.count != 0 else { return "none" }
            return describe(variable: pending.variable) + " \(pending.count)"
        }

        /// "chamber i" or "source p".
        static func describe(variable: PrismVariable) -> String {
            switch variable {
            case .chamber(let chamber): return "chamber \(chamber)"
            case .harmonic(let packet): return "source \(packet)"
            }
        }

        static func actions(_ output: Output) -> [Action] { output.actions }
        static func feedback(_ output: Output) -> [Feedback] { output.feedback }
        static func cameraChanged(_ output: Output) -> Bool { output.cameraChanged }
        static func outputSelection(_ output: Output) -> String { describe(selection: output.selection) }
        static func outputPending(_ output: Output) -> String { describe(pending: output.pending) }

        static func pickables(_ snapshot: Snapshot) -> [Pickable] {
            PhasePrismPicking.pickables(snapshot)
        }

        static func elementPickables(_ snapshot: Snapshot, level: Level) -> [Pickable] {
            PhasePrismPicking.elementPickables(snapshot, level: level)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable], level: Level,
                         snapshot: Snapshot) -> Pick {
            PhasePrismPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables, level: level,
                                   snapshot: snapshot, touchRadius: PhasePrismInteractionTests.touchRadius)
        }

        static func ring(nearest point: Vec3, level: Level) -> Int? {
            PhasePrismPicking.ring(nearest: point, level: level)
        }

        static func cage(nearest point: Vec3, level: Level) -> Int? {
            PhasePrismPicking.cage(nearest: point, level: level)
        }

        static func facet(nearest point: Vec3, packet: Int, snapshot: Snapshot, level: Level) -> String {
            guard let found = PhasePrismPicking.facet(nearest: point, packet: packet, snapshot: snapshot,
                                                      level: level) else { return "none" }
            return "\(found.layer) \(found.lane)"
        }

        static func twist(chamber: Int, level: Level, viewport: Vec2, camera: OrbitCamera) -> RingTwist? {
            PhasePrismPicking.twist(chamber: chamber, level: level, viewport: viewport, camera: camera,
                                    minimumExtent: PhasePrismInteractionTests.touchRadius)
        }

        static func target(_ pick: Pick, level: Level, setting: Setting) -> String {
            describe(target: PhasePrismPicking.target(pick, level: level, setting: setting))
        }

        static func describe(control: PrismControl) -> String {
            switch control {
            case .dial(let variable): return "dial " + describe(variable: variable)
            case .ring(let ring): return "ring \(ring)"
            case .cage(let cage): return "cage \(cage)"
            case .bead(let packet, let layer, let lane): return "bead \(packet) \(layer) \(lane)"
            }
        }

        /// "control <c> limit <n>", "selectable <c>", "blocker" or "empty" (the ring twist is the controller's).
        static func describe(target: TwistTarget<PrismControl>) -> String {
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
            [PhasePrismPicking.sourceBase, PhasePrismPicking.lightBase, PhasePrismPicking.ringsID,
             PhasePrismPicking.cagesID, PhasePrismPicking.frameID, PhasePrismPicking.ringElementBase,
             PhasePrismPicking.cageElementBase]
        }

        static var bindings: [SceneKeyBinding<Key>] {
            PhasePrismInputMap.bindings
        }

        static func keyCommand(input: String, modifiers: SceneKeyModifiers) -> Key? {
            PhasePrismInputMap.command(input: input, modifiers: modifiers)
        }

        static func controls(level: Level, state: State) -> [ObjectControl] {
            PhasePrismInputMap.controls(level: level, state: state)
        }

        static func chamberValue(_ chamber: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.chamberValue(chamber, level: level, setting: setting)
        }

        static func sourceValue(_ packet: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.sourceValue(packet, level: level, setting: setting)
        }

        static func ringValue(_ ring: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.ringValue(ring, level: level, setting: setting)
        }

        static func cageValue(_ trap: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.cageValue(trap, level: level, setting: setting)
        }

        static func beadText(packet: Int, layer: Int, lane: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.beadText(packet: packet, layer: layer, lane: lane, level: level, setting: setting)
        }

        static func refusalText(_ reason: PrismRejectReason, action: Action?, level: Level, state: State) -> String? {
            PhasePrismInputMap.refusalText(reason, action: action, level: level, state: state)
        }

        static func commitText(_ outcome: PrismOutcome, level: Level) -> String? {
            PhasePrismInputMap.commitText(outcome, level: level)
        }

        /// The spoken texts of a tap or selection: label + ", " + value (chamber), label + " " + value (source),
        /// label + ": " + value (ring, cage).
        static func chamberReading(_ chamber: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.chamberReading(chamber, level: level, setting: setting)
        }

        static func sourceReading(_ packet: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.sourceReading(packet, level: level, setting: setting)
        }

        static func ringReading(_ ring: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.ringReading(ring, level: level, setting: setting)
        }

        static func cageReading(_ trap: Int, level: Level, setting: Setting) -> String {
            PhasePrismInputMap.cageReading(trap, level: level, setting: setting)
        }

        static func commitAction(_ variable: PrismVariable, count: Int, level: Level, setting: Setting,
                                 tick: Int) -> Action? {
            PhasePrismInteraction.commitAction(variable, count: count, level: level, setting: setting, tick: tick)
        }

        static func standardSettings() -> (stepTravel: Double, touchRadius: Double, highlightGain: Double) {
            let standard: PrismInputSettings = PrismInputSettings.standard
            return (standard.stepTravel, standard.touchRadius, standard.highlightGain)
        }

        /// nil when the settings are accepted, else "<name> <reason code>".
        static func settingsRefusal(_ stepTravel: Double, _ touchRadius: Double, _ highlightGain: Double) -> String? {
            do {
                _ = try PrismInputSettings(stepTravel: stepTravel, touchRadius: touchRadius,
                                           highlightGain: highlightGain)
                return nil
            } catch {
                switch error {
                case .setting(let name, _): return name + " " + error.reasonCode
                }
            }
        }

        static let nextChamber: Key = .nextChamber
        static let previousChamber: Key = .previousChamber
        static let nextSource: Key = .nextSource
        static let previousSource: Key = .previousSource
        static let nextRing: Key = .nextRing
        static let previousRing: Key = .previousRing
        static let nextCage: Key = .nextCage
        static let previousCage: Key = .previousCage
        static let stepPlus: Key = .step(direction: 1)
        static let stepMinus: Key = .step(direction: -1)
        static let clearSelection: Key = .clearSelection
        static let undo: Key = .undo
        static let redo: Key = .redo
        static let restart: Key = .restart
        static let check: Key = .check
        static let resetView: Key = .resetView

        /// The case name of a command (payloads dropped), for counting kinds.
        static func kindName(_ key: Key) -> String {
            switch key {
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

    /// The intent of a parity transcript: dial ("chamber" or "harmonic"), its index and the direction (0: returned).
    struct Intent: Decodable, Sendable {
        let dial: String
        let index: Int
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
        let chamber: Int?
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
        /// Every visible cue of the run (unchecked when absent).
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
    static let loaded: Result<PrismCurriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PrismCurriculum, PrismCurriculumError> {
        do {
            return .success(try PrismCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: PrismCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// pp-001's crystal marked certified impossible (no curriculum level carries the flag; T-021 needs one).
    static func impossibleLevel() throws -> Level {
        let base: Level = try level("pp-001")
        return try Level(id: "r03-g08-06-impossible", lanes: base.lanes, layers: base.layers,
                         chambers: base.chambers, packets: base.packets, traps: base.traps, budget: base.budget,
                         certifiedImpossible: true)
    }

    /// The play actions of an entry's witness moves on ticks 1, 2, … (no commit).
    static func witnessActions(_ entry: Entry) -> [Action] {
        var actions: [Action] = []
        for move in entry.moves {
            let tick: Int = actions.count + 1
            switch move.variable {
            case .chamber(let chamber):
                actions.append(.phase(chamber: chamber, direction: move.direction, tick: tick))
            case .harmonic(let packet):
                actions.append(.harmonic(packet: packet, direction: move.direction, tick: tick))
            }
        }
        return actions
    }

    /// The state of a fresh play of `level` after `actions` (refused ones change nothing).
    static func played(_ level: Level, _ actions: [Action]) -> State {
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        return play.state
    }

    // MARK: Actions and feedback as text

    /// The action of "chamber.i ±d t", "harmonic.p ±d t", "undo t", "redo t", "restart t" or "commit t".
    static func parseAction(_ text: String) -> Action? {
        var parts: [String] = []
        for part in text.split(separator: " ") { parts.append(String(part)) }
        guard let name = parts.first else { return nil }
        if name.contains(".") {
            var control: [String] = []
            for piece in name.split(separator: ".", omittingEmptySubsequences: false) { control.append(String(piece)) }
            guard parts.count == 3, control.count == 2, let index = Int(control[1]), let direction = Int(parts[1]),
                  let tick = Int(parts[2]) else { return nil }
            switch control[0] {
            case "chamber": return .phase(chamber: index, direction: direction, tick: tick)
            case "harmonic": return .harmonic(packet: index, direction: direction, tick: tick)
            default: return nil
            }
        }
        guard parts.count == 2, let tick = Int(parts[1]) else { return nil }
        switch name {
        case "undo": return .undo(tick: tick)
        case "redo": return .redo(tick: tick)
        case "restart": return .restart(tick: tick)
        case "commit": return .commit(tick: tick)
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

    /// "+d" for a positive direction, else "d".
    static func signed(_ value: Int) -> String {
        value > 0 ? "+\(value)" : "\(value)"
    }

    /// The text of `action` in the fixture's form.
    static func describe(_ action: Action) -> String {
        switch action {
        case .phase(let chamber, let direction, let tick):
            return "chamber.\(chamber) \(signed(direction)) \(tick)"
        case .harmonic(let packet, let direction, let tick):
            return "harmonic.\(packet) \(signed(direction)) \(tick)"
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

    /// The key command of a fixture text (a case name; stepPlus and stepMinus for the arrows).
    static func parseKey(_ text: String) -> Key? {
        let names: [String] = ["nextChamber", "previousChamber", "nextSource", "previousSource", "nextRing",
                               "previousRing", "nextCage", "previousCage", "stepPlus", "stepMinus", "clearSelection",
                               "undo", "redo", "restart", "check", "resetView"]
        let keys: [Key] = [API.nextChamber, API.previousChamber, API.nextSource, API.previousSource, API.nextRing,
                           API.previousRing, API.nextCage, API.previousCage, API.stepPlus, API.stepMinus,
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
        case "@notPossible": return SceneAnnouncements.notPossible
        case "@noMovesLeft": return SceneAnnouncements.noMovesLeft
        case "@nothingToUndo": return SceneAnnouncements.nothingToUndo
        case "@nothingToRedo": return SceneAnnouncements.nothingToRedo
        case "@levelEndedSolved": return SceneAnnouncements.levelEnded(failed: false)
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
        let state: State = played(level, actions)
        return (state.fingerprint, state.moves)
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
        for name in cueNames(feedback) where name != PrismCue.none.rawValue { names.append(name) }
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

    /// A pick as text: "chamber i", "source p", "ring r", "cage t", "bead p k l", "frame" or "none".
    static func describe(pick: Pick) -> String {
        switch pick {
        case .control(let control):
            switch control {
            case .dial(let variable): return API.describe(variable: variable)
            case .ring(let ring): return "ring \(ring)"
            case .cage(let cage): return "cage \(cage)"
            case .bead(let packet, let layer, let lane): return "bead \(packet) \(layer) \(lane)"
            }
        case .bead(let packet, let layer, let lane): return "bead \(packet) \(layer) \(lane)"
        case .frame: return "frame"
        case .none: return "none"
        }
    }

    /// The pick of a fixture text.
    static func parsePick(_ text: String) -> Pick? {
        var parts: [String] = []
        for part in text.split(separator: " ") { parts.append(String(part)) }
        if parts.count == 1 {
            switch parts[0] {
            case "frame": return .frame
            case "none": return PrismPick.none
            default: return nil
            }
        }
        if parts.count == 4, parts[0] == "bead", let packet = Int(parts[1]), let layer = Int(parts[2]),
           let lane = Int(parts[3]) {
            return .bead(packet: packet, layer: layer, lane: lane)
        }
        guard parts.count == 2, let index = Int(parts[1]) else { return nil }
        switch parts[0] {
        case "chamber": return .control(.dial(.chamber(index)))
        case "source": return .control(.dial(.harmonic(packet: index)))
        case "ring": return .control(.ring(index))
        case "cage": return .control(.cage(index))
        default: return nil
        }
    }

    // MARK: Prism geometry and texts (R03-G08-04 and the spec's tables, written independently)

    /// The x of lane `lane`: lane − (lanes − 1) ÷ 2.
    static func laneX(_ lane: Int, _ level: Level) -> Double {
        Double(lane) - Double(level.lanes - 1) / 2
    }

    /// The y of facet row `row`: 0.90 (layers ÷ 2 − row).
    static func rowY(_ row: Int, _ level: Level) -> Double {
        rowPitch * (Double(level.layers) / 2 - Double(row))
    }

    /// The z of packet `packet`: 0.44 (packet − (packets − 1) ÷ 2).
    static func packetZ(_ packet: Int, _ level: Level) -> Double {
        packetPitch * (Double(packet) - Double(level.packets.count - 1) / 2)
    }

    /// The centre of facet (`layer`, `lane`) at packet `packet`'s depth.
    static func facetCentre(_ level: Level, layer: Int, lane: Int, packet: Int) -> Vec3 {
        Vec3(laneX(lane, level), rowY(layer, level), packetZ(packet, level))
    }

    /// The centre of chamber `chamber`'s body on the back plane.
    static func chamberCentre(_ level: Level, _ chamber: Int) -> Vec3 {
        let record: PrismChamber = level.chambers[chamber]
        let y: Double = 0.5 * (rowY(record.layer - 1, level) + rowY(record.layer, level))
        return Vec3(laneX(record.lane, level) + 0.5, y, backZ)
    }

    /// The centre of chamber `chamber`'s hub (or lock): the body centre 0.16 towards +z (z −0.64).
    static func hubCentre(_ level: Level, _ chamber: Int) -> Vec3 {
        chamberCentre(level, chamber) + Vec3(0, 0, hubDepth)
    }

    /// The centre of packet `packet`'s emitter.
    static func sourceCentre(_ level: Level, _ packet: Int) -> Vec3 {
        Vec3(laneX(level.packets[packet].source, level), rowY(0, level), packetZ(packet, level))
    }

    /// The centre of trap `trap`'s cage: (x_l, y_k, 0).
    static func cageCentre(_ level: Level, _ trap: Int) -> Vec3 {
        Vec3(laneX(level.traps[trap].lane, level), rowY(level.traps[trap].layer, level), 0)
    }

    /// The target beads in record order (packet, then bead order).
    static func targetBeads(_ level: Level) -> [(packet: Int, facet: PrismFacet)] {
        var beads: [(packet: Int, facet: PrismFacet)] = []
        for packet in 0..<level.packets.count {
            for bead in level.packets[packet].beads { beads.append((packet, bead)) }
        }
        return beads
    }

    /// The index of the point of `centres` nearest `point` (ties: the lower index), nil when empty.
    static func nearest(_ point: Vec3, _ centres: [Vec3]) -> Int? {
        var best: Int? = nil
        var bestDistance: Double = Double.infinity
        for index in 0..<centres.count {
            let distance: Double = (centres[index] - point).dot(centres[index] - point)
            if distance < bestDistance {
                best = index
                bestDistance = distance
            }
        }
        return best
    }

    /// The ring nearest `point` (research D2).
    static func nearestRing(_ point: Vec3, level: Level) -> Int? {
        var centres: [Vec3] = []
        for bead in targetBeads(level) {
            centres.append(facetCentre(level, layer: bead.facet.layer, lane: bead.facet.lane, packet: bead.packet))
        }
        return nearest(point, centres)
    }

    /// The trap nearest `point` with z set to 0 (research D2).
    static func nearestCage(_ point: Vec3, level: Level) -> Int? {
        var centres: [Vec3] = []
        for trap in 0..<level.traps.count { centres.append(cageCentre(level, trap)) }
        return nearest(Vec3(point.x, point.y, 0), centres)
    }

    /// The lit facet of packet `packet` nearest `point` (row-major, numerator above 0, research D2), or nil.
    static func nearestFacet(_ point: Vec3, packet: Int, level: Level,
                             snapshot: Snapshot) -> (layer: Int, lane: Int)? {
        guard packet >= 0, packet < snapshot.lights.count else { return nil }
        let numerators: [Int] = snapshot.lights[packet].numerators
        var facets: [(layer: Int, lane: Int)] = []
        var centres: [Vec3] = []
        for index in 0..<numerators.count where numerators[index] > 0 {
            let layer: Int = index / level.lanes + 1
            let lane: Int = index % level.lanes
            facets.append((layer, lane))
            centres.append(facetCentre(level, layer: layer, lane: lane, packet: packet))
        }
        guard let found = nearest(point, centres) else { return nil }
        return facets[found]
    }

    /// The pick of part id `id` hit at `point`.
    static func pickOf(_ id: Int, point: Vec3, level: Level, snapshot: Snapshot) -> Pick {
        let packets: Int = level.packets.count
        if id >= 0 && id < level.chambers.count { return .control(.dial(.chamber(id))) }
        if id >= sourceBase && id < sourceBase + packets { return .control(.dial(.harmonic(packet: id - sourceBase))) }
        if id >= lightBase && id < lightBase + packets {
            let packet: Int = id - lightBase
            guard let facet = nearestFacet(point, packet: packet, level: level, snapshot: snapshot) else {
                return PrismPick.none
            }
            return .bead(packet: packet, layer: facet.layer, lane: facet.lane)
        }
        switch id {
        case ringsID:
            guard let ring = nearestRing(point, level: level) else { return PrismPick.none }
            return .control(.ring(ring))
        case cagesID:
            guard let cage = nearestCage(point, level: level) else { return PrismPick.none }
            return .control(.cage(cage))
        case frameID: return .frame
        default: return PrismPick.none
        }
    }

    /// An exact intensity as spoken: "full" at 4^k, else "n of 4^k" with 4^k written out (FR-R03G0806-004).
    static func intensityText(_ numerator: Int, layer: Int) -> String {
        let denominator: Int = 1 << (2 * layer)
        return numerator == denominator ? "full" : "\(numerator) of \(denominator)"
    }

    /// The fragments every reading of chamber `chamber` carries (FR-R03G0806-004, research D10) and the two accepted
    /// forms of the pointer's "d of 4" (the dial, or the dial counted from 1).
    static func chamberFragments(_ level: Level, _ chamber: Int,
                                 setting: Setting) -> (fragments: [String], ofFour: [String]) {
        let record: PrismChamber = level.chambers[chamber]
        let dial: Int = setting.phases[chamber]
        let fragments: [String] = ["layer \(record.layer)", "lanes \(record.lane) and \(record.lane + 1)",
                                   record.adjustable ? "adjustable" : "fixed", "arm \(record.arm)",
                                   "pointer \(pointerWords[((dial % 4) + 4) % 4])"]
        return (fragments, ["\(dial) of 4", "\(dial + 1) of 4"])
    }

    /// The fragments every reading of packet `packet`'s source carries: "<colour>, lane l", "harmonic h" and
    /// "k of n" (k counted from 1) or "fixed".
    static func sourceFragments(_ level: Level, _ packet: Int, setting: Setting) -> [String] {
        let record: PrismPacket = level.packets[packet]
        let harmonic: Int = setting.harmonics[packet]
        var fragments: [String] = ["\(colours[packet]), lane \(record.source)", "harmonic \(harmonic)"]
        if record.isAdjustable {
            let index: Int = (record.allowed.firstIndex(of: harmonic) ?? 0) + 1
            fragments.append("\(index) of \(record.allowed.count)")
        } else {
            fragments.append("fixed")
        }
        return fragments
    }

    /// "Bead for packet p + 1 at layer k, lane l".
    static func ringLabel(_ level: Level, _ ring: Int) -> String {
        let bead: (packet: Int, facet: PrismFacet) = targetBeads(level)[ring]
        return "Bead for packet \(bead.packet + 1) at layer \(bead.facet.layer), lane \(bead.facet.lane)"
    }

    /// "Trap at layer k, lane l".
    static func cageLabel(_ level: Level, _ trap: Int) -> String {
        "Trap at layer \(level.traps[trap].layer), lane \(level.traps[trap].lane)"
    }

    /// The ring value "needs full, has <intensity>, lit" (or "dim") from the readout.
    static func ringFragment(_ level: Level, _ ring: Int, setting: Setting) -> (text: String, full: Bool) {
        let bead: (packet: Int, facet: PrismFacet) = targetBeads(level)[ring]
        let light: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: bead.packet)
        let numerator: Int = light.numerator(layer: bead.facet.layer, lane: bead.facet.lane)
        let full: Bool = light.isFull(layer: bead.facet.layer, lane: bead.facet.lane)
        let text: String = "needs full, has \(intensityText(numerator, layer: bead.facet.layer)), "
            + (full ? "lit" : "dim")
        return (text, full)
    }

    /// The cage value "dark" or "lit by packet p + 1, <intensity>" (the first packet in order) from the readouts.
    static func cageFragment(_ level: Level, _ trap: Int, setting: Setting) -> (text: String, packet: Int?) {
        let facet: PrismFacet = level.traps[trap]
        for packet in 0..<level.packets.count {
            let light: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: packet)
            guard !light.isDark(layer: facet.layer, lane: facet.lane) else { continue }
            let numerator: Int = light.numerator(layer: facet.layer, lane: facet.lane)
            return ("lit by packet \(packet + 1), \(intensityText(numerator, layer: facet.layer))", packet)
        }
        return ("dark", nil)
    }

    /// "Packet p + 1 <colour>, layer k, lane l: <intensity>" (FR-R03G0806-004).
    static func beadReading(_ level: Level, packet: Int, layer: Int, lane: Int, setting: Setting) -> String {
        let numerator: Int = PhasePrismCrystal.readout(level, setting, packet: packet).numerator(layer: layer,
                                                                                                lane: lane)
        return "Packet \(packet + 1) \(colours[packet]), layer \(layer), lane \(lane): "
            + intensityText(numerator, layer: layer)
    }

    /// The fixed refusal texts of the spec's table.
    static func fixedText(_ chamber: Int) -> String {
        "Chamber \(chamber + 1) is fixed"
    }

    static func oneHarmonicText(_ packet: Int) -> String {
        "Packet \(packet + 1) has one harmonic"
    }

    /// The commit text of a judgement (spec §After an accepted action), the trap's facet from the level.
    static func judgementText(_ judgement: PrismJudgement, level: Level) -> String {
        switch judgement {
        case .solved:
            return SceneAnnouncements.solved
        case .impossible:
            return impossibleText
        case let .beadDim(packet, layer, lane, numerator, denominator):
            return notSolvedPrefix + "packet \(packet + 1)'s bead at layer \(layer), lane \(lane) has "
                + "\(numerator) of \(denominator)"
        case let .trapLit(trap, packet, _, _):
            let facet: PrismFacet = level.traps[trap]
            return notSolvedPrefix + "packet \(packet + 1) lights the trap at layer \(facet.layer), lane \(facet.lane)"
        }
    }

    // MARK: Small helpers and ray-test oracles (the shared SceneTestGeometry of lift M6)

    /// A 2-vector from a fixture pair.
    static func vec(_ values: [Double]) -> Vec2 {
        values.count >= 2 ? Vec2(values[0], values[1]) : Vec2(0, 0)
    }

    /// The view-projection of `camera` for `viewport`.
    static func viewProjection(_ camera: OrbitCamera, _ viewport: Vec2) -> Mat4 {
        SceneTestGeometry.viewProjection(camera, viewport)
    }

    /// The screen point of `world`, or nil behind the camera.
    static func screen(_ world: Vec3, _ camera: OrbitCamera, _ viewport: Vec2) -> Vec2? {
        SceneTestGeometry.screen(world, camera, viewport)
    }

    /// Whether `point` lies at least `margin` inside the viewport (≥ on every edge).
    static func inside(_ point: Vec2, _ viewport: Vec2, margin: Double) -> Bool {
        SceneTestGeometry.inside(point, viewport, margin: margin)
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

    /// The independent twist ring of chamber `chamber`'s phase dial (research D3): centre the hub (z −0.64), axis −z,
    /// radius 0.16, the camera's view-projection and eye, minimum extent the touch radius.
    static func independentRing(_ level: Level, chamber: Int, camera: OrbitCamera, viewport: Vec2) -> RingTwist? {
        RingTwist(centre: hubCentre(level, chamber), axis: Vec3(0, 0, -1), radius: pointerRadius, viewport: viewport,
                  viewProjection: viewProjection(camera, viewport), eye: camera.eye, minimumExtent: touchRadius)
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
        let kind: PrismPartKind
        let positions: [Vec3]
        let indices: [UInt32]
        let chunks: [Chunk]

        /// Whether the 22-point screen fallback may pick this part (chambers, sources, rings, cages;
        /// FR-R03G0806-002).
        var fallback: Bool { kind == .chamber || kind == .source || kind == .rings || kind == .cages }
    }

    /// The pick id of a scene part (research D2).
    static func pickID(_ part: PrismScenePart) -> Int {
        switch part.kind {
        case .frame: return frameID
        case .chamber: return part.index
        case .source: return sourceBase + part.index
        case .light: return lightBase + part.index
        case .rings: return ringsID
        case .cages: return cagesID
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
                parts.append(Part(id: PhasePrismInteractionTests.pickID(part), kind: part.kind,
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

    /// Whether the ray o + t d (t ≥ 0) meets the box [low, high] (slab test; the shared oracle of lift M6).
    static func rayHitsBox(_ o: Vec3, _ d: Vec3, _ low: Vec3, _ high: Vec3) -> Bool {
        SceneTestGeometry.rayHitsBox(o, d, low, high)
    }

    /// The two-sided Möller–Trumbore distance of the ray (unit `d`) to triangle a, b, c, or nil (lift M6).
    static func triangleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ c: Vec3) -> Double? {
        SceneTestGeometry.triangleEntry(o, d, a, b, c)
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

    /// The ray test at `touch` (see the file header).
    static func rayTest(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry, level: Level,
                        snapshot: Snapshot) -> RayHit {
        let none: RayHit = RayHit(pick: PrismPick.none, geometric: false, id: nil, point: nil)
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
            let point: Vec3 = o + d * hit.t
            return RayHit(pick: pickOf(hit.id, point: point, level: level, snapshot: snapshot), geometric: true,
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
            return RayHit(pick: pickOf(winner.id, point: winner.point, level: level, snapshot: snapshot),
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

    /// The pick id of a named part, or nil for "none".
    static func partID(_ wanted: Pick) -> Int? {
        switch wanted {
        case .control(let control):
            switch control {
            case .dial(let variable):
                switch variable {
                case .chamber(let chamber): return chamber
                case .harmonic(let packet): return sourceBase + packet
                }
            case .ring: return ringsID
            case .cage: return cagesID
            case .bead(let packet, _, _): return lightBase + packet
            }
        case .bead(let packet, _, _): return lightBase + packet
        case .frame: return frameID
        case .none: return nil
        }
    }

    /// The world anchor a named part's candidate triangles are ordered by (its face towards the camera).
    static func anchor(_ wanted: Pick, level: Level, camera: OrbitCamera) -> Vec3? {
        let eye: Vec3 = camera.eye
        switch wanted {
        case .control(let control):
            switch control {
            case .dial(let variable):
                switch variable {
                case .chamber(let chamber):
                    guard chamber >= 0, chamber < level.chambers.count else { return nil }
                    return chamberCentre(level, chamber) + Vec3(0, 0, 0.08)
                case .harmonic(let packet):
                    guard packet >= 0, packet < level.packets.count else { return nil }
                    let centre: Vec3 = sourceCentre(level, packet)
                    return centre + toward(centre, eye: eye) * 0.10
                }
            case .ring(let ring):
                let beads: [(packet: Int, facet: PrismFacet)] = targetBeads(level)
                guard ring >= 0, ring < beads.count else { return nil }
                let centre: Vec3 = facetCentre(level, layer: beads[ring].facet.layer, lane: beads[ring].facet.lane,
                                               packet: beads[ring].packet)
                return centre + toward(centre, eye: eye) * 0.185 + Vec3(0, 0.03, 0)
            case .cage(let cage):
                guard cage >= 0, cage < level.traps.count else { return nil }
                let depth: Double = packetPitch * Double(level.packets.count - 1) / 2 + 0.22
                return cageCentre(level, cage) + Vec3(0, 0, depth)
            case .bead(let packet, let layer, let lane):
                return anchor(.bead(packet: packet, layer: layer, lane: lane), level: level, camera: camera)
            }
        case .bead(let packet, let layer, let lane):
            guard packet >= 0, packet < level.packets.count else { return nil }
            let centre: Vec3 = facetCentre(level, layer: layer, lane: lane, packet: packet)
            return centre + toward(centre, eye: eye) * 0.05
        case .frame:
            return Vec3(laneX(0, level), rowY(0, level) + 0.2, backZ + 0.06)
        case .none:
            return nil
        }
    }

    /// A screen point the ray test names `wanted` by a surface hit: the projected centroid of one of the part's
    /// triangles, nearest the part's anchor first, at least `edgeMargin` inside the viewport and, when `away` is
    /// given, at least its distance from its centre.
    static func partPoint(_ snapshot: Snapshot, level: Level, wanted: Pick, camera: OrbitCamera, viewport: Vec2,
                          away: (centre: Vec2, distance: Double)? = nil) -> Vec2? {
        guard let id = partID(wanted), let target = anchor(wanted, level: level, camera: camera) else { return nil }
        let geometry: Geometry = Geometry(snapshot: snapshot)
        guard let part = geometry.part(id) else { return nil }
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
            if let away, (p - away.centre).length < away.distance { continue }
            tried += 1
            let hit: RayHit = rayTest(p, viewport: viewport, camera: camera, geometry: geometry, level: level,
                                      snapshot: snapshot)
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
                let hit: RayHit = rayTest(p, viewport: viewport, camera: camera, geometry: geometry, level: level,
                                          snapshot: snapshot)
                if hit.pick == PrismPick.none { return p }
            }
        }
        return nil
    }

    // MARK: Harness

    /// A refusal the play gave and the controller's feedback for it.
    struct Refusal {
        let rejection: PrismRejection
        let action: Action
        let feedback: [Feedback]
    }

    /// The presenter's side: the play, the scene cache and the controller; every returned action is applied at the
    /// rig's tick, an accepted one reported with `accepted(_:state:)`, a refusal with `rejected(_:action:state:)`.
    struct Rig {
        let level: Level
        var play: Play
        var cache: PrismSceneCache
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
            var cache: PrismSceneCache = PrismSceneCache(level: level)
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
        var preview: Setting? { API.preview(interaction, play.state) }
        var setting: Setting { play.state.setting }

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

        /// Presses `command` until the selection reads `wanted` (at most chambers + packets + 1 presses).
        mutating func press(_ command: Key, until wanted: String) throws -> [Output] {
            var outputs: [Output] = []
            var presses: Int = 0
            while selection != wanted && presses <= level.chambers.count + level.packets.count {
                outputs.append(try key(command))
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
            if !PhasePrismInteractionTests.within(orbit) {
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

    /// A one-finger drag through `points` after a touch-down at `start` (released at the last point).
    static func stroke(_ rig: inout Rig, from start: Vec2, through points: [Vec2], viewport: Vec2,
                       clock: inout Clock) throws -> [Output] {
        var outputs: [Output] = [try rig.pointer(event(1, .began, start, &clock, gap: 1.0), viewport: viewport)]
        for p in points { outputs.append(try rig.pointer(event(1, .moved, p, &clock), viewport: viewport)) }
        outputs.append(try rig.pointer(event(1, .ended, points.last ?? start, &clock), viewport: viewport))
        return outputs
    }

    /// A two-finger pinch: finger 1 at `start`, finger 2 from `from` to `to` points beside it (towards the wider side
    /// of the viewport).
    static func pinch(_ rig: inout Rig, at start: Vec2, from: Double, to: Double, viewport: Vec2,
                      clock: inout Clock) throws {
        let side: Double = start.x < viewport.x / 2 ? 1 : -1
        _ = try rig.pointer(event(1, .began, start, &clock, gap: 1.0), viewport: viewport)
        _ = try rig.pointer(event(2, .began, start + Vec2(side * from, 0), &clock), viewport: viewport)
        for i in 1...8 {
            let span: Double = from + (to - from) * Double(i) / 8
            _ = try rig.pointer(event(2, .moved, start + Vec2(side * span, 0), &clock), viewport: viewport)
        }
        _ = try rig.pointer(event(2, .ended, start + Vec2(side * to, 0), &clock), viewport: viewport)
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

    /// `moves` points on the screen circle about `centre` through `from`, turning `turn` radians (positive: clockwise
    /// on the y-down screen, i.e. clockwise as seen by the viewer).
    static func arcPoints(from: Vec2, centre: Vec2, turn: Double, moves: Int) -> [Vec2] {
        let offset: Vec2 = from - centre
        let rho: Double = offset.length
        let start: Double = atan2(offset.y, offset.x)
        var result: [Vec2] = []
        for i in 1...max(1, moves) {
            let angle: Double = start + turn * Double(i) / Double(max(1, moves))
            result.append(centre + Vec2(cos(angle), sin(angle)) * rho)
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

        var sent: [String] { PhasePrismInteractionTests.describe(rig.sent) }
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

    /// The controller's pick at `point` with the rig's camera and snapshot.
    static func picked(_ rig: Rig, at point: Vec2, viewport: Vec2) -> Pick {
        API.pick(at: point, viewport: viewport, camera: rig.camera, pickables: API.pickables(rig.snapshot),
                 level: rig.level, snapshot: rig.snapshot)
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
                let found: Pick = picked(rig, at: location, viewport: driver.viewport)
                if found != wanted {
                    driver.failures.append("\(at) at \(text(location)): picked \(describe(pick: found))")
                }
            }
        }
        if let offset = step.offset { location = location + vec(offset) }
        return location
    }

    /// The usable ring twist of a touch-down on a steppable chamber's phase dial at `location` (research D3), else
    /// nil (a harmonic dial never has one).
    static func downRing(_ at: String, location: Vec2, rig: Rig, viewport: Vec2) -> RingTwist? {
        guard let wanted = parsePick(at), case .control(let control) = wanted, case .dial(let variable) = control,
              case .chamber(let chamber) = variable, chamber >= 0, chamber < rig.level.chambers.count,
              rig.level.chambers[chamber].adjustable else { return nil }
        let ring: RingTwist? = API.twist(chamber: chamber, level: rig.level, viewport: viewport, camera: rig.camera)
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
            guard let from = driver.last[id], let down = driver.down[id], let chamber = step.chamber else {
                throw FixtureError.missing("drift of pointer \(id)")
            }
            let named: Vec2 = try point(rig, "chamber \(chamber)", viewport: driver.viewport)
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

    /// The variable of "chamber i" or "source p".
    static func parseVariable(_ kind: Substring, _ index: Int) -> PrismVariable? {
        switch kind {
        case "chamber": return .chamber(index)
        case "source": return .harmonic(packet: index)
        default: return nil
        }
    }

    /// The expected preview of "chamber i k" / "source p k": `stepped` of the shown setting (nil when it is nil).
    static func expectedPreview(_ text: String, rig: Rig) -> Setting? {
        let parts: [Substring] = text.split(separator: " ")
        guard parts.count == 3, let index = Int(parts[1]), let count = Int(parts[2]),
              let variable = parseVariable(parts[0], index) else { return nil }
        return PhasePrismCrystal.stepped(rig.level, rig.setting, variable: variable, direction: count)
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
            let shown: Setting? = rig.preview
            if preview == "none" {
                if shown != nil { driver.failures.append("\(label): a preview where none is expected") }
            } else if let expected = expectedPreview(preview, rig: rig) {
                if shown != expected {
                    driver.failures.append("\(label): the preview \(String(describing: shown)) is not stepped "
                                           + "\(preview) = \(expected.canonicalLine)")
                }
            } else {
                driver.failures.append("\(label): bad or impossible preview \(preview)")
            }
        }
        if let wantedText = step.pick {
            let id: Int = step.id ?? 1
            guard let wanted = parsePick(wantedText), let at = driver.last[id] ?? driver.released[id] else {
                driver.failures.append("\(label): bad pick check \(wantedText)")
                return
            }
            let hit: RayHit = rayTest(at, viewport: driver.viewport, camera: rig.camera,
                                      geometry: Geometry(snapshot: rig.snapshot), level: rig.level,
                                      snapshot: rig.snapshot)
            let found: Pick = picked(rig, at: at, viewport: driver.viewport)
            if hit.pick != wanted || found != wanted {
                driver.failures.append("\(label): at \(text(at)) the ray test names \(describe(pick: hit.pick)) and "
                                       + "the picker \(describe(pick: found)), expected \(wantedText)")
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
        #expect(run.rig.play.state.moves == spec.expect.moves && end.moves == spec.expect.moves,
                "\(name): moves \(run.rig.play.state.moves)")
        let digest: String = PhasePrismReplay.digest(run.level, actions: run.setup + run.rig.sent)
        let wanted: String = PhasePrismReplay.digest(run.level, actions: run.setup + expected)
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

    /// Whether `text` contains every fragment.
    static func carries(_ text: String, _ fragments: [String]) -> Bool {
        for fragment in fragments where !text.contains(fragment) { return false }
        return true
    }

    /// The standard landscape viewport of the fixture.
    static func landscape() throws -> Vec2 {
        vec(try fixture.get().viewport)
    }

    /// The first adjustable chamber and the first adjustable packet of `level`.
    static func firstAdjustable(_ level: Level) -> (chamber: Int?, packet: Int?) {
        var chamber: Int? = nil
        var packet: Int? = nil
        for index in 0..<level.chambers.count where chamber == nil && level.chambers[index].adjustable {
            chamber = index
        }
        for index in 0..<level.packets.count where packet == nil && level.packets[index].isAdjustable {
            packet = index
        }
        return (chamber, packet)
    }

    /// The actions an intent gives: none for direction 0, else one step at tick 1.
    static func intentActions(_ intent: Intent) -> [String] {
        guard intent.direction != 0 else { return [] }
        return ["\(intent.dial).\(intent.index) \(intent.direction > 0 ? "+1" : "-1") 1"]
    }

    /// The fixture name of an intent's dial: "chamber i" or "source p".
    static func intentPart(_ intent: Intent) -> String {
        intent.dial == "harmonic" ? "source \(intent.index)" : "chamber \(intent.index)"
    }

    /// The spoken reading of "chamber i", "source p", "ring r" or "cage t", built from the label and the value with
    /// the separators of the spec (", ", " ", ": "); it must equal the input map's reading too.
    static func expectedReading(_ name: String, level: Level, setting: Setting) -> String {
        let parts: [Substring] = name.split(separator: " ")
        let index: Int = parts.count == 2 ? Int(parts[1]) ?? 0 : 0
        let built: String
        let shared: String
        switch parts.first ?? "" {
        case "chamber":
            built = "Chamber \(index + 1), " + API.chamberValue(index, level: level, setting: setting)
            shared = API.chamberReading(index, level: level, setting: setting)
        case "source":
            built = "Packet \(index + 1) " + API.sourceValue(index, level: level, setting: setting)
            shared = API.sourceReading(index, level: level, setting: setting)
        case "ring":
            built = ringLabel(level, index) + ": " + API.ringValue(index, level: level, setting: setting)
            shared = API.ringReading(index, level: level, setting: setting)
        default:
            built = cageLabel(level, index) + ": " + API.cageValue(index, level: level, setting: setting)
            shared = API.cageReading(index, level: level, setting: setting)
        }
        #expect(shared == built, "\(level.id) \(name): the reading \"\(shared)\"")
        return built
    }

    // MARK: T-R03G0806-012 — the fixture, the settings and the 16 touch intents (US1, SC-R03G0806-001)

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.viewport == [844, 390])
        #expect(fixture.stepTravel == Self.stepTravel && API.standardSettings().stepTravel == fixture.stepTravel)
        let ops: Set<String> = ["pointer", "sweep", "drift", "cancel", "key", "accessibility", "forge", "time",
                                "tick"]
        let intentKinds: [String: Int] = ["plus": 1, "minus": -1, "longSweep": 1, "returned": 0]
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
            guard let intent = spec.intent, let direction = intentKinds[spec.kind] else {
                Issue.record("\(spec.name): a parity transcript names its intent")
                continue
            }
            #expect(Self.transcriptLevels.contains(spec.level), "\(spec.name): a transcript level")
            parity[spec.level + " " + spec.kind, default: 0] += 1
            #expect(intent.direction == direction, "\(spec.name): the intent's direction")
            #expect(spec.expect.actions == Self.intentActions(intent), "\(spec.name): the action")
            // The dial rule of the task: the first adjustable packet for a minus intent on a level that has one, the
            // first adjustable chamber otherwise.
            let first: (chamber: Int?, packet: Int?) = Self.firstAdjustable(level)
            if spec.kind == "minus", let packet = first.packet {
                #expect(intent.dial == "harmonic" && intent.index == packet, "\(spec.name): the harmonic dial")
            } else {
                #expect(intent.dial == "chamber" && intent.index == first.chamber, "\(spec.name): the chamber")
            }
            #expect(spec.steps.first?.at == Self.intentPart(intent), "\(spec.name): the touch-down part")
        }
        var once: Bool = parity.count == 16
        for count in parity.values where count != 1 { once = false }
        #expect(once, "one plus, minus, long and returned sweep per level: \(parity)")
        #expect(kinds["edge"] == 4 && kinds["blocked"] == 8 && kinds["refusal"] == 10, "kinds \(kinds)")
        #expect(reasons == Self.allReasons, "every refusal reason has a transcript: \(reasons)")
    }

    /// The curriculum facts the fixture relies on (the five levels' chambers, packets and traps).
    @Test func levelFactsMatchTheFixture() throws {
        let facts: [(String, Int, [Int], Int, Int, Int)] = [
            ("pp-001", 1, [0], 1, 0, 0), ("pp-021", 2, [0, 1], 1, 0, 1), ("pp-041", 4, [1, 2], 1, 1, 3),
            ("pp-061", 6, [0, 2, 4, 5], 2, 0, 3), ("pp-081", 6, [0, 2, 3, 5], 2, 1, 6),
        ]
        for (id, chambers, adjustable, packets, adjustablePackets, traps) in facts {
            let level: Level = try Self.level(id)
            var found: [Int] = []
            for index in 0..<level.chambers.count where level.chambers[index].adjustable { found.append(index) }
            var turning: Int = 0
            for packet in level.packets where packet.isAdjustable { turning += 1 }
            #expect(level.chambers.count == chambers && found == adjustable, "\(id): chambers \(found)")
            #expect(level.packets.count == packets && turning == adjustablePackets, "\(id): packets")
            #expect(level.traps.count == traps, "\(id): traps")
        }
        #expect(try Self.level("pp-001").budget == 5, "pp-001: budget 5")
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
        #expect(intents == 16, "the 16 touch intents of SC-R03G0806-001")
        #expect(edges == 4, "the edge transcripts")
    }

    /// Research D3 (plan.md stale assumption): a 30-point sweep to the right on every dial of pp-001 and pp-041 at
    /// the authored view sends +1, to the left −1, through the same touch path as the transcripts; a locked dial
    /// sends nothing. Chamber 0 of pp-001 is the task's named case.
    @Test func sweepRightIsPlusOneOnEveryDial() throws {
        let viewport: Vec2 = try Self.landscape()
        var steppable: Int = 0
        var pp001Chamber0: Int = 0
        for id in ["pp-001", "pp-041"] {
            let level: Level = try Self.level(id)
            var names: [String] = []
            for chamber in 0..<level.chambers.count { names.append("chamber \(chamber)") }
            for packet in 0..<level.packets.count { names.append("source \(packet)") }
            for name in names {
                for direction in [1, -1] {
                    var rig: Rig = try Rig(level: level, viewport: viewport)
                    var clock: Clock = Clock()
                    let start: Vec2 = try Self.point(rig, name, viewport: viewport)
                    let ring: RingTwist? = Self.downRing(name, location: start, rig: rig, viewport: viewport)
                    let points: [Vec2] = Self.sweepPoints(from: start, direction: direction, points: 30, ring: ring)
                    _ = try Self.stroke(&rig, from: start, through: points, viewport: viewport, clock: &clock)
                    let parts: [Substring] = name.split(separator: " ")
                    let index: Int = Int(parts[1]) ?? 0
                    let variable: PrismVariable = parts[0] == "chamber" ? .chamber(index) : .harmonic(packet: index)
                    let legal: Bool = PhasePrismCrystal.stepped(level, level.startSetting, variable: variable,
                                                                direction: direction) != nil
                    let control: String = parts[0] == "chamber" ? "chamber.\(index)" : "harmonic.\(index)"
                    let wanted: [String] = legal ? ["\(control) \(direction > 0 ? "+1" : "-1") 1"] : []
                    #expect(Self.describe(rig.sent) == wanted, "\(id) \(name) \(direction): \(Self.describe(rig.sent))")
                    #expect(rig.refusals.isEmpty, "\(id) \(name): accepted")
                    if legal { steppable += 1 }
                    if id == "pp-001" && name == "chamber 0" && legal { pp001Chamber0 += 1 }
                    print("PROBE sweep \(id) \(name) \(direction) ring \(ring == nil ? "nil" : "usable")")
                }
            }
        }
        #expect(pp001Chamber0 == 2, "chamber 0 of pp-001 steps both ways")
        #expect(steppable == 8, "pp-001 chamber 0, pp-041 chambers 1 and 2 and packet 0, both directions")
    }

    /// Research D3 at a close zoom: on pp-001 pinched to its nearest distance, chamber 0's hub circle is usable; a
    /// quarter turn clockwise round the hub as seen on screen sends +1, anticlockwise −1; the shared ring equals the
    /// independent one (axis −z seen from the front: sense −1).
    @Test func clockwiseRoundTheHubIsPlusOneAtCloseZoom() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("pp-001")
        for turn in [Double.pi / 2, -Double.pi / 2] {
            var rig: Rig = try Rig(level: level, viewport: viewport)
            var clock: Clock = Clock()
            for _ in 0..<2 {
                let spot: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                try Self.pinch(&rig, at: spot, from: 20, to: 300, viewport: viewport, clock: &clock)
            }
            #expect(rig.sent.isEmpty, "the pinches send nothing")
            print("PROBE close-zoom distance \(rig.orbit.distance) lower \(rig.orbit.limits.distance.lowerBound)")
            let shared: RingTwist? = API.twist(chamber: 0, level: level, viewport: viewport, camera: rig.camera)
            let independent: RingTwist? = Self.independentRing(level, chamber: 0, camera: rig.camera,
                                                               viewport: viewport)
            #expect(Self.sameRing(shared, independent), "the shared ring equals the independent ring")
            guard let ring = independent else {
                Issue.record("pp-001 chamber 0: no usable hub ring at the closest zoom")
                return
            }
            #expect(ring.sense == -1, "axis −z seen from the front")
            let away: (centre: Vec2, distance: Double) = (ring.centre, Self.touchRadius + 4)
            guard let start = Self.partPoint(rig.snapshot, level: level, wanted: .control(.dial(.chamber(0))),
                                             camera: rig.camera, viewport: viewport, away: away) else {
                Issue.record("pp-001 chamber 0: no visible point outside the hub's touch radius")
                return
            }
            let points: [Vec2] = Self.arcPoints(from: start, centre: ring.centre, turn: turn, moves: 24)
            var travel: Double = 0
            var previous: Vec2 = start
            for p in points {
                travel += ring.travel(at: previous, delta: p - previous)
                previous = p
            }
            let sign: Int = turn > 0 ? 1 : -1
            #expect(travel * Double(sign) >= Self.stepTravel / 2, "the arc passes half a step: \(travel)")
            _ = try Self.stroke(&rig, from: start, through: points, viewport: viewport, clock: &clock)
            #expect(Self.describe(rig.sent) == ["chamber.0 \(sign > 0 ? "+1" : "-1") 1"],
                    "clockwise is +1: \(Self.describe(rig.sent))")
            print("PROBE close-zoom turn \(sign) travel \(travel) extent \(ring.extent)")
        }
    }

    /// Research D3: the twist ring of every chamber of the five levels at the authored view equals the shared
    /// `RingTwist` built from the explicit initializer (centre the hub at z −0.64, axis −z, radius 0.16).
    @Test func twistRingMatchesIndependentRing() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            for chamber in 0..<level.chambers.count {
                let shared: RingTwist? = API.twist(chamber: chamber, level: level, viewport: viewport,
                                                   camera: rig.camera)
                let independent: RingTwist? = Self.independentRing(level, chamber: chamber, camera: rig.camera,
                                                                   viewport: viewport)
                #expect(Self.sameRing(shared, independent), "\(id) chamber \(chamber): the same ring")
                print("PROBE twist-ring \(id) chamber \(chamber) "
                      + (shared == nil ? "nil" : "extent \(shared?.extent ?? 0)"))
            }
        }
    }

    /// Research D4 (fail closed): `commitAction` sends one step for ±1 on a steppable dial and nothing for a count
    /// beyond ±1 on a dial of three or more places, a count of 0, a fixed chamber or a one-harmonic packet.
    @Test func commitActionSendsOneStepOrNothing() throws {
        let one: Level = try Self.level("pp-001")
        let four: Level = try Self.level("pp-041")
        let eight: Level = try Self.level("pp-081")
        let cases: [(Level, PrismVariable, Int, Action?)] = [
            (one, .chamber(0), 1, .phase(chamber: 0, direction: 1, tick: 7)),
            (one, .chamber(0), -1, .phase(chamber: 0, direction: -1, tick: 7)),
            (one, .chamber(0), 0, nil), (one, .chamber(0), 2, nil), (one, .chamber(0), -3, nil),
            (one, .harmonic(packet: 0), 1, nil), (one, .chamber(1), 1, nil),
            (four, .chamber(0), 1, nil), (four, .chamber(3), -1, nil),
            (four, .harmonic(packet: 0), 1, .harmonic(packet: 0, direction: 1, tick: 7)),
            (eight, .harmonic(packet: 0), -1, .harmonic(packet: 0, direction: -1, tick: 7)),
            (eight, .harmonic(packet: 0), 2, nil), (eight, .harmonic(packet: 1), 1, nil),
        ]
        for (level, variable, count, wanted) in cases {
            let found: Action? = API.commitAction(variable, count: count, level: level, setting: level.startSetting,
                                                  tick: 7)
            #expect(found == wanted, "\(level.id) \(variable) count \(count): \(String(describing: found))")
        }
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            for chamber in 0..<level.chambers.count where level.chambers[chamber].adjustable {
                let current: Int = level.startSetting.phases[chamber]
                #expect(SteppedCommit.unitStep(current: current, count: 1, places: 4) == 1, "\(id) \(chamber) +1")
                #expect(SteppedCommit.unitStep(current: current, count: -1, places: 4) == -1, "\(id) \(chamber) -1")
                #expect(SteppedCommit.unitStep(current: current, count: 0, places: 4) == nil, "\(id) \(chamber) 0")
            }
        }
    }

    // MARK: T-R03G0806-014 — locked dials answer instead of moving (US2)

    /// The 8 blocked transcripts (each fixed chamber of pp-041, pp-061 and pp-081; the one-harmonic sources of pp-001
    /// and pp-021): lockDial and the text once, the camera orbits, nothing sent; then a tap on each of them selects
    /// it and reads it, with no cue and no action.
    @Test func lockedDialsAnswerAndOrbit() throws {
        let fixture: Fixture = try Self.fixture.get()
        var blocked: Int = 0
        var wanted: Set<String> = []
        for id in ["pp-041", "pp-061", "pp-081"] {
            let level: Level = try Self.level(id)
            for chamber in 0..<level.chambers.count where !level.chambers[chamber].adjustable {
                wanted.insert("\(id) chamber \(chamber)")
            }
        }
        wanted.insert("pp-001 source 0")
        wanted.insert("pp-021 source 0")
        var covered: Set<String> = []
        for spec in fixture.transcripts where spec.kind == "blocked" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.isEmpty && run.rig.sent.isEmpty, "\(spec.name): nothing sent")
            let setup: (fingerprint: String, moves: Int) = Self.expectedEnd(run.level, run.setup)
            #expect(run.fingerprint == setup.fingerprint, "\(spec.name): the fingerprint is unchanged")
            if let at = spec.steps.first?.at { covered.insert(spec.level + " " + at) }
            blocked += 1
        }
        #expect(blocked == 8, "the blocked transcripts")
        #expect(covered == wanted, "every fixed chamber and one-harmonic source of T-014: \(covered.sorted())")
        let viewport: Vec2 = Self.vec(fixture.viewport)
        for name in wanted.sorted() {
            let parts: [Substring] = name.split(separator: " ")
            let level: Level = try Self.level(String(parts[0]))
            let part: String = parts[1] + " " + parts[2]
            var rig: Rig = try Rig(level: level, viewport: viewport)
            var clock: Clock = Clock()
            let at: Vec2 = try Self.point(rig, part, viewport: viewport)
            let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
            #expect(rig.selection == part, "\(name): the tap selects it")
            let reading: String = Self.expectedReading(part, level: level, setting: level.startSetting)
            #expect(Self.heard(outputs) == [reading] && reading.contains("fixed"), "\(name): \(Self.heard(outputs))")
            #expect(Self.cues(outputs).isEmpty && rig.sent.isEmpty, "\(name): no cue, no action")
        }
    }

    /// FR-R03G0806-007, 009: a locked dial reached by a key press and by an accessibility adjustment gives the cue
    /// and the text and sends nothing.
    @Test func lockedDialsByKeyAndAdjustment() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("pp-041")
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let before: String = rig.play.state.fingerprint
        _ = try rig.press(API.nextChamber, until: "chamber 0")
        let key: Output = try rig.key(API.stepPlus)
        #expect(Self.visibleCues(API.feedback(key)) == ["lockDial"], "→ on a fixed chamber: lockDial")
        #expect(Self.spoken(API.feedback(key)) == [Self.fixedText(0)], "→ on a fixed chamber: the text")
        let adjust: Output = try rig.access(.decrement, control: 3)
        #expect(Self.visibleCues(API.feedback(adjust)) == ["lockDial"], "decrement on chamber 3: lockDial")
        #expect(Self.spoken(API.feedback(adjust)) == [Self.fixedText(3)], "decrement on chamber 3: the text")
        var one: Rig = try Rig(level: try Self.level("pp-001"), viewport: viewport)
        _ = try one.press(API.nextSource, until: "source 0")
        let locked: Output = try one.key(API.stepMinus)
        #expect(Self.visibleCues(API.feedback(locked)) == ["lockDial"], "← on a one-harmonic source")
        #expect(Self.spoken(API.feedback(locked)) == [Self.oneHarmonicText(0)], "← on a one-harmonic source")
        let lockedAdjust: Output = try one.access(.increment, control: Self.sourceBase)
        #expect(Self.spoken(API.feedback(lockedAdjust)) == [Self.oneHarmonicText(0)], "increment on packet 1")
        #expect(rig.sent.isEmpty && one.sent.isEmpty && rig.play.state.fingerprint == before, "nothing sent")
    }

    // MARK: T-R03G0806-016 — picking (US3, SC-R03G0806-002)

    @Test func pickablesCoverEveryPart() throws {
        let viewport: Vec2 = try Self.landscape()
        #expect(API.ids == [Self.sourceBase, Self.lightBase, Self.ringsID, Self.cagesID, Self.frameID,
                            Self.ringElementBase, Self.cageElementBase], "research D2 and D7 ids")
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            var wanted: [Int] = []
            for chamber in 0..<level.chambers.count { wanted.append(chamber) }
            for packet in 0..<level.packets.count { wanted.append(Self.sourceBase + packet) }
            for packet in 0..<level.packets.count { wanted.append(Self.lightBase + packet) }
            wanted.append(Self.ringsID)
            if !level.traps.isEmpty { wanted.append(Self.cagesID) }
            wanted.append(Self.frameID)
            var found: [Int] = []
            for pickable in API.pickables(rig.snapshot) { found.append(pickable.id) }
            #expect(found.sorted() == wanted, "\(id): pickable ids \(found)")
            #expect(found.count <= 33, "\(id): at most 33 pickables")
            // The independent places equal the compiler's (R03-G08-04).
            for chamber in 0..<level.chambers.count {
                let mine: Vec3 = Self.chamberCentre(level, chamber)
                let theirs: Vec3 = Compiler.chamberCentre(level, chamber: level.chambers[chamber])
                #expect((mine - theirs).length < 1e-12, "\(id) chamber \(chamber): the body centre")
            }
            for bead in Self.targetBeads(level) {
                let mine: Vec3 = Self.facetCentre(level, layer: bead.facet.layer, lane: bead.facet.lane,
                                                  packet: bead.packet)
                let theirs: Vec3 = Compiler.facetCentre(level, layer: bead.facet.layer, lane: bead.facet.lane,
                                                        packet: bead.packet)
                #expect((mine - theirs).length < 1e-12, "\(id): the facet centre")
            }
        }
    }

    /// Research D1: the flow target of every pick (a bead is selectable: a tap reads it, a drag orbits).
    @Test func targetsOfEveryPick() throws {
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let start: Setting = level.startSetting
            for chamber in 0..<level.chambers.count {
                let limit: Int = level.chambers[chamber].adjustable ? 1 : 0
                #expect(API.target(.control(.dial(.chamber(chamber))), level: level, setting: start)
                        == "control dial chamber \(chamber) limit \(limit)", "\(id) chamber \(chamber)")
            }
            for packet in 0..<level.packets.count {
                let limit: Int = level.packets[packet].isAdjustable ? 1 : 0
                #expect(API.target(.control(.dial(.harmonic(packet: packet))), level: level, setting: start)
                        == "control dial source \(packet) limit \(limit)", "\(id) packet \(packet)")
            }
            for ring in 0..<Self.targetBeads(level).count {
                #expect(API.target(.control(.ring(ring)), level: level, setting: start) == "selectable ring \(ring)",
                        "\(id) ring \(ring)")
            }
            for trap in 0..<level.traps.count {
                #expect(API.target(.control(.cage(trap)), level: level, setting: start) == "selectable cage \(trap)",
                        "\(id) cage \(trap)")
            }
            if let bead = Self.targetBeads(level).first {
                let pick: Pick = .bead(packet: bead.packet, layer: bead.facet.layer, lane: bead.facet.lane)
                let wanted: String = "selectable bead \(bead.packet) \(bead.facet.layer) \(bead.facet.lane)"
                #expect(API.target(pick, level: level, setting: start) == wanted, "\(id) bead")
            }
            #expect(API.target(.frame, level: level, setting: start) == "blocker", "\(id) frame")
            #expect(API.target(PrismPick.none, level: level, setting: start) == "empty", "\(id) none")
        }
    }

    /// Research D2: the ring, cage and facet splits against the independent nearest-centre rules on a 0.1 grid
    /// through the crystal (ties to the lower index).
    @Test func splitsFollowTheIndependentRules() throws {
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let snapshot: Snapshot = try Compiler.compile(level, setting: level.startSetting, tier: 0)
            let halfX: Double = Double(level.lanes) / 2 + 0.3
            let halfY: Double = Self.rowPitch * Double(level.layers) / 2 + 0.3
            var checked: Int = 0
            for xi in 0...Int(2 * halfX * 5) {
                for yi in 0...Int(2 * halfY * 5) {
                    let point: Vec3 = Vec3(-halfX + Double(xi) * 0.2, -halfY + Double(yi) * 0.2,
                                           0.13 * Double((xi + yi) % 3 - 1))
                    #expect(API.ring(nearest: point, level: level) == Self.nearestRing(point, level: level),
                            "\(id) ring at \(point)")
                    #expect(API.cage(nearest: point, level: level) == Self.nearestCage(point, level: level),
                            "\(id) cage at \(point)")
                    for packet in 0..<level.packets.count {
                        let mine: (layer: Int, lane: Int)? = Self.nearestFacet(point, packet: packet, level: level,
                                                                                snapshot: snapshot)
                        let wanted: String = mine.map { (found: (layer: Int, lane: Int)) -> String in
                            "\(found.layer) \(found.lane)"
                        } ?? "none"
                        #expect(API.facet(nearest: point, packet: packet, snapshot: snapshot, level: level) == wanted,
                                "\(id) facet of packet \(packet) at \(point)")
                    }
                    checked += 1
                }
            }
            print("PROBE splits \(id) \(checked) points")
        }
    }

    @Test func pickingAgreesWithTheRayTest() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in Self.pickingLevels {
            let rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            var agree: Int = 0
            var mismatches: [String] = []
            var acted: [String] = []
            var kinds: [String: Int] = [:]
            let points: [Vec2] = Self.lattice(rig.snapshot, camera: camera, viewport: viewport)
            for index in 0..<points.count {
                let point: Vec2 = points[index]
                let expected: Pick = Self.rayTest(point, viewport: viewport, camera: camera, geometry: geometry,
                                                  level: rig.level, snapshot: rig.snapshot).pick
                let actual: Pick = Self.picked(rig, at: point, viewport: viewport)
                let named: String = Self.describe(pick: expected)
                kinds[String(named.split(separator: " ").first ?? ""), default: 0] += 1
                if actual == expected {
                    agree += 1
                } else {
                    mismatches.append("\(index) \(Self.text(point)): ray test \(named), "
                                      + "picked \(Self.describe(pick: actual))")
                }
                // A tap never acts; a drag on anything but a dial never acts either.
                var dialPick: Bool = false
                if case .control(let control) = expected, case .dial = control { dialPick = true }
                var probe: Rig = rig
                var clock: Clock = Clock()
                _ = try Self.tap(&probe, at: point, viewport: viewport, clock: &clock)
                if !dialPick {
                    _ = try Self.drag(&probe, from: point, by: Vec2(72, 0), moves: 4, viewport: viewport,
                                      clock: &clock)
                }
                if !probe.sent.isEmpty {
                    acted.append("\(index) \(named): \(Self.describe(probe.sent))")
                }
            }
            print("PROBE picking \(id) \(agree)/\(points.count) \(kinds.sorted { $0.key < $1.key })")
            #expect(points.count == 64)
            #expect(agree == points.count, "\(id): \(mismatches.prefix(5))")
            #expect(acted.isEmpty, "\(id): taps, and drags off the dials, acted \(acted.prefix(5))")
        }
    }

    /// Counterexample 1: where the beads of two packets overlap on screen, the depth pick reads the packet in front.
    /// Searched over the curriculum levels with two or more packets, at the start and then the target setting, in
    /// catalog order (every triangle of each light part whose centroid's ray hits that light first and another
    /// packet's light behind it): two packets light the same facet only at some settings (pp-061 and pp-081 light
    /// different lanes at their start; implement amendment I7).
    @Test func frontBeadPicksTheFrontPacket() throws {
        let viewport: Vec2 = try Self.landscape()
        var found: (level: String, setup: [Action], point: Vec2, pick: Pick)? = nil
        var searched: Int = 0
        for entry in try Self.loaded.get().entries where found == nil && entry.level.packets.count >= 2 {
          for setup in [[], Self.witnessActions(entry)] where found == nil {
            searched += 1
            let id: String = entry.level.id
            let rig: Rig = try Rig(level: entry.level, setup: setup, viewport: viewport)
            let camera: OrbitCamera = rig.camera
            let geometry: Geometry = Geometry(snapshot: rig.snapshot)
            guard let inverse = Self.viewProjection(camera, viewport).inverse else { continue }
            for packet in 0..<rig.level.packets.count where found == nil {
                guard let part = geometry.part(Self.lightBase + packet) else { continue }
                var k: Int = 0
                while k + 2 < part.indices.count && found == nil {
                    let a: Vec3 = part.positions[Int(part.indices[k])]
                    let b: Vec3 = part.positions[Int(part.indices[k + 1])]
                    let c: Vec3 = part.positions[Int(part.indices[k + 2])]
                    k += 3
                    guard let p = Self.screen((a + b + c) / 3, camera, viewport),
                          Self.inside(p, viewport, margin: Self.edgeMargin),
                          let ray = ScreenProjection.ray(through: p, viewport: viewport,
                                                         inverseViewProjection: inverse) else { continue }
                    let hit: RayHit = Self.rayTest(p, viewport: viewport, camera: camera, geometry: geometry,
                                                   level: rig.level, snapshot: rig.snapshot)
                    guard hit.geometric, case .bead(let front, _, _) = hit.pick, front == packet else { continue }
                    for other in 0..<rig.level.packets.count where other != packet && found == nil {
                        guard let behind = geometry.part(Self.lightBase + other) else { continue }
                        if Self.partEntry(ray.origin, ray.direction.normalized, behind) != nil {
                            found = (id, setup, p, hit.pick)
                        }
                    }
                }
            }
          }
        }
        guard let witness = found, case .bead(let packet, let layer, let lane) = witness.pick else {
            Issue.record("no point where one packet's bead lies in front of another's (\(searched) settings)")
            return
        }
        let level: Level = try Self.level(witness.level)
        var rig: Rig = try Rig(level: level, setup: witness.setup, viewport: viewport)
        let shown: Setting = rig.setting
        #expect(Self.picked(rig, at: witness.point, viewport: viewport) == witness.pick, "the front bead is picked")
        var clock: Clock = Clock()
        let outputs: [Output] = try Self.tap(&rig, at: witness.point, viewport: viewport, clock: &clock)
        let reading: String = Self.beadReading(level, packet: packet, layer: layer, lane: lane, setting: shown)
        #expect(Self.heard(outputs) == [reading], "the tap reads the front packet only: \(Self.heard(outputs))")
        #expect(API.beadText(packet: packet, layer: layer, lane: lane, level: level, setting: shown)
                == reading, "beadText is the spec's reading")
        #expect(rig.selection == "none", "a bead is read, not selected")
        _ = try Self.drag(&rig, from: witness.point, by: Vec2(0, 72), moves: 6, viewport: viewport, clock: &clock)
        #expect(rig.sent.isEmpty, "a tap or drag on a bead sends nothing")
        print("PROBE front-bead \(witness.level) setup \(witness.setup.count) \(Self.text(witness.point)) "
              + "\(Self.describe(pick: witness.pick)) after \(searched) settings")
    }

    // MARK: T-R03G0806-017 — readings and the camera (US3, SC-R03G0806-003, 004)

    /// FR-R03G0806-004 on every chamber, source, ring and cage of the five levels at the start and the target
    /// settings: the values carry the independent fragments, the controls carry the values, and every ring's and
    /// cage's state word equals the snapshot record, the judgement's light and the drawn `PrismStateUniforms`.
    @Test func readingsAgreeWithTheJudgement() throws {
        for id in Self.readingLevels {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            let target: State = Self.played(level, Self.witnessActions(entry))
            #expect(target.setting == entry.target, "\(id): the witness reaches the target")
            for state in [Self.played(level, []), target] {
                let setting: Setting = state.setting
                let snapshot: Snapshot = try Compiler.compile(level, setting: setting, tier: 0)
                let uniforms: PrismStateUniforms = PrismStateUniforms(snapshot: snapshot, level: level,
                                                                      palette: .quartz)
                let tag: String = "\(id) \(setting.canonicalLine)"
                var values: [Int: String] = [:]
                for control in API.controls(level: level, state: state) { values[control.id] = control.value }
                for chamber in 0..<level.chambers.count {
                    let value: String = API.chamberValue(chamber, level: level, setting: setting)
                    let wanted: (fragments: [String], ofFour: [String]) = Self.chamberFragments(level, chamber,
                                                                                               setting: setting)
                    #expect(Self.carries(value, wanted.fragments), "\(tag) chamber \(chamber): \"\(value)\"")
                    #expect(value.contains(wanted.ofFour[0]) || value.contains(wanted.ofFour[1]),
                            "\(tag) chamber \(chamber): d of 4 in \"\(value)\"")
                    let shown: String = values[chamber] ?? ""
                    #expect(!shown.isEmpty && value.contains(shown), "\(tag) chamber \(chamber): the element value")
                }
                for packet in 0..<level.packets.count {
                    let value: String = API.sourceValue(packet, level: level, setting: setting)
                    #expect(Self.carries(value, Self.sourceFragments(level, packet, setting: setting)),
                            "\(tag) packet \(packet): \"\(value)\"")
                    let shown: String = values[Self.sourceBase + packet] ?? ""
                    #expect(!shown.isEmpty && value.contains(shown), "\(tag) packet \(packet): the element value")
                }
                for ring in 0..<Self.targetBeads(level).count {
                    let value: String = API.ringValue(ring, level: level, setting: setting)
                    let wanted: (text: String, full: Bool) = Self.ringFragment(level, ring, setting: setting)
                    #expect(value.contains(wanted.text), "\(tag) ring \(ring): \"\(value)\" wants \(wanted.text)")
                    #expect(value.hasSuffix(wanted.full ? "lit" : "dim"), "\(tag) ring \(ring): the state word")
                    #expect(snapshot.rings[ring].full == wanted.full, "\(tag) ring \(ring): the record")
                    #expect((uniforms.rings[ring] == 1) == wanted.full, "\(tag) ring \(ring): the drawn uniform")
                    let shown: String = values[Self.ringElementBase + ring] ?? ""
                    #expect(!shown.isEmpty && value.contains(shown), "\(tag) ring \(ring): the element value")
                }
                for trap in 0..<level.traps.count {
                    let value: String = API.cageValue(trap, level: level, setting: setting)
                    let wanted: (text: String, packet: Int?) = Self.cageFragment(level, trap, setting: setting)
                    #expect(value.contains(wanted.text), "\(tag) cage \(trap): \"\(value)\" wants \(wanted.text)")
                    #expect(value.hasSuffix("dark") == (wanted.packet == nil), "\(tag) cage \(trap): the state word")
                    let record: PrismCageRecord = snapshot.cages[trap]
                    #expect(record.lit == (wanted.packet != nil) && record.packet == (wanted.packet ?? -1),
                            "\(tag) cage \(trap): the record")
                    #expect((uniforms.cages[trap] == 1) == (wanted.packet != nil), "\(tag) cage \(trap): uniform")
                    let shown: String = values[Self.cageElementBase + trap] ?? ""
                    #expect(!shown.isEmpty && value.contains(shown), "\(tag) cage \(trap): the element value")
                }
            }
        }
    }

    /// A tap on every chamber, source, ring and cage of the five levels selects it and reads it (its reading and its
    /// label), with no action and no cue. Chambers and sources must be tappable at the authored view; a covered ring
    /// or cage is reported (spec: hidden parts give hidden elements; keyboard and VoiceOver reach it).
    @Test func tapsSelectAndRead() throws {
        let viewport: Vec2 = try Self.landscape()
        var taps: Int = 0
        var covered: [String] = []
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let start: Setting = level.startSetting
            var names: [String] = []
            for chamber in 0..<level.chambers.count { names.append("chamber \(chamber)") }
            for packet in 0..<level.packets.count { names.append("source \(packet)") }
            for ring in 0..<Self.targetBeads(level).count { names.append("ring \(ring)") }
            for trap in 0..<level.traps.count { names.append("cage \(trap)") }
            for name in names {
                var rig: Rig = try Rig(level: level, viewport: viewport)
                var clock: Clock = Clock()
                let parts: [Substring] = name.split(separator: " ")
                guard let wanted = Self.parsePick(name),
                      let at = Self.partPoint(rig.snapshot, level: level, wanted: wanted, camera: rig.camera,
                                              viewport: viewport) else {
                    if parts[0] == "chamber" || parts[0] == "source" {
                        Issue.record("\(id) \(name): not tappable at the authored view")
                    }
                    covered.append("\(id) \(name)")
                    continue
                }
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                #expect(rig.selection == name, "\(id): the tap selects \(name), got \(rig.selection)")
                let reading: String = Self.expectedReading(name, level: level, setting: start)
                #expect(Self.heard(outputs) == [reading], "\(id) \(name): \(Self.heard(outputs))")
                #expect(rig.sent.isEmpty && Self.cues(outputs).isEmpty, "\(id) \(name): no action, no cue")
                taps += 1
            }
        }
        print("PROBE taps \(taps) covered \(covered)")
    }

    /// A tap on a bead reads it and keeps the selection; a tap on the frame says nothing and keeps it; a tap on empty
    /// space clears it.
    @Test func beadFrameAndEmptyTaps() throws {
        let viewport: Vec2 = try Self.landscape()
        for id in ["pp-021", "pp-081"] {
            let level: Level = try Self.level(id)
            var rig: Rig = try Rig(level: level, viewport: viewport)
            var clock: Clock = Clock()
            _ = try rig.key(API.nextChamber)
            let selected: String = rig.selection
            #expect(selected == "chamber 0", "\(id): Tab selects chamber 1")
            var beadPoint: Vec2? = nil
            var bead: (packet: Int, layer: Int, lane: Int) = (0, 0, 0)
            for packet in 0..<level.packets.count where beadPoint == nil {
                let numerators: [Int] = rig.snapshot.lights[packet].numerators
                for index in 0..<numerators.count where beadPoint == nil && numerators[index] > 0 {
                    let layer: Int = index / level.lanes + 1
                    let lane: Int = index % level.lanes
                    let wanted: Pick = .bead(packet: packet, layer: layer, lane: lane)
                    if let p = Self.partPoint(rig.snapshot, level: level, wanted: wanted, camera: rig.camera,
                                              viewport: viewport) {
                        beadPoint = p
                        bead = (packet, layer, lane)
                    }
                }
            }
            guard let beadAt = beadPoint else {
                Issue.record("\(id): no visible bead")
                continue
            }
            let read: [Output] = try Self.tap(&rig, at: beadAt, viewport: viewport, clock: &clock)
            let reading: String = Self.beadReading(level, packet: bead.packet, layer: bead.layer, lane: bead.lane,
                                                   setting: level.startSetting)
            #expect(Self.heard(read) == [reading], "\(id): the bead reads \(reading): \(Self.heard(read))")
            #expect(rig.selection == selected, "\(id): the bead tap keeps the selection")
            let frame: Vec2 = try Self.point(rig, "frame", viewport: viewport)
            let framed: [Output] = try Self.tap(&rig, at: frame, viewport: viewport, clock: &clock)
            #expect(Self.heard(framed).isEmpty && Self.cues(framed).isEmpty, "\(id): the frame tap says nothing")
            #expect(rig.selection == selected, "\(id): the frame tap keeps the selection")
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
            for id in ["pp-021", "pp-081"] {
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

    // MARK: T-R03G0806-019 — keyboard and accessibility (US4, SC-R03G0806-004)

    /// The keyboard (Tab to the chamber or P to the source, then the arrow of the intent; Escape for a sweep returned
    /// to 0) or accessibility (increment or decrement on the dial's element; activate for a sweep returned to 0)
    /// transcript of a parity intent.
    static func nonTouch(_ spec: Spec, keyboard: Bool, viewport: Vec2) throws -> Rig {
        guard let intent = spec.intent else { throw FixtureError.missing("\(spec.name): no intent") }
        var rig: Rig = try Rig(level: try Self.level(spec.level), setup: try parseActions(spec.setup ?? []),
                               viewport: viewport)
        let harmonic: Bool = intent.dial == "harmonic"
        let element: Int = harmonic ? sourceBase + intent.index : intent.index
        let part: String = intentPart(intent)
        if keyboard {
            _ = try rig.press(harmonic ? API.nextSource : API.nextChamber, until: part)
            #expect(rig.selection == part, "\(spec.name): the key reaches \(part)")
            if intent.direction == 0 {
                _ = try rig.key(API.clearSelection)
            } else {
                _ = try rig.key(intent.direction > 0 ? API.stepPlus : API.stepMinus)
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
                let same: Bool = sent == touch.sent && rig.play.state.moves == touch.rig.play.state.moves
                    && rig.play.state.fingerprint == touch.fingerprint
                #expect(sent == touch.sent, "\(name): \(sent)")
                #expect(rig.play.state.moves == touch.rig.play.state.moves, "\(name): moves")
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
        #expect(kinds.count == 15, "15 command kinds: \(kinds.sorted())")
        let none: SceneKeyModifiers = []
        let inputs: [String] = ["\t", "\t", "p", "p", "b", "b", "t", "t", SceneKeyInput.rightArrow,
                                SceneKeyInput.leftArrow, SceneKeyInput.escape, "z", "z", "r", " ", "0"]
        let modifiers: [SceneKeyModifiers] = [none, [.shift], none, [.shift], none, [.shift], none, [.shift], none,
                                              none, none, [.command], [.shift, .command], [.command], none, none]
        let wanted: [Key] = [API.nextChamber, API.previousChamber, API.nextSource, API.previousSource, API.nextRing,
                             API.previousRing, API.nextCage, API.previousCage, API.stepPlus, API.stepMinus,
                             API.clearSelection, API.undo, API.redo, API.restart, API.check, API.resetView]
        for index in 0..<inputs.count {
            let found: Key? = API.keyCommand(input: inputs[index], modifiers: modifiers[index])
            #expect(found == wanted[index],
                    "\(inputs[index]) \(modifiers[index].rawValue): \(String(describing: found))")
        }
        let unknownInputs: [String] = ["x", "z", "\t", "r", "0", SceneKeyInput.upArrow]
        let unknownModifiers: [SceneKeyModifiers] = [none, none, [.command], none, [.shift], none]
        for index in 0..<unknownInputs.count {
            #expect(API.keyCommand(input: unknownInputs[index], modifiers: unknownModifiers[index]) == nil,
                    "\(unknownInputs[index]) \(unknownModifiers[index].rawValue)")
        }
    }

    /// FR-R03G0806-007 on pp-081 (6 chambers, 2 packets, 5 rings, 6 cages): with nothing selected Tab starts at
    /// chamber 1 and wraps, ⇧Tab at the last chamber, P, B and T at the first source, ring and cage, their Shift forms
    /// at the last; every selection reads its part; arrows with no dial selected (nothing, or a ring) say "Select a
    /// chamber or a source first" and send nothing.
    @Test func noSelectionKeyStarts() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("pp-081")
        let start: Setting = level.startSetting
        let chambers: Int = level.chambers.count
        var tab: Rig = try Rig(level: level, viewport: viewport)
        var order: [String] = []
        for _ in 0...chambers {
            let output: Output = try tab.key(API.nextChamber)
            order.append(tab.selection)
            let parts: [Substring] = tab.selection.split(separator: " ")
            if parts.count == 2, parts[0] == "chamber", let chamber = Int(parts[1]) {
                let value: String = API.chamberValue(chamber, level: level, setting: start)
                #expect(Self.reads(Self.spoken(API.feedback(output)), [value]), "Tab reads chamber \(chamber)")
            }
        }
        var wantedOrder: [String] = []
        for chamber in 0..<chambers { wantedOrder.append("chamber \(chamber)") }
        wantedOrder.append("chamber 0")
        #expect(order == wantedOrder, "Tab from nothing: chamber 1, then wrapping: \(order)")
        let rings: Int = Self.targetBeads(level).count
        let starts: [(Key, String)] = [
            (API.previousChamber, "chamber \(chambers - 1)"), (API.nextSource, "source 0"),
            (API.previousSource, "source \(level.packets.count - 1)"), (API.nextRing, "ring 0"),
            (API.previousRing, "ring \(rings - 1)"), (API.nextCage, "cage 0"),
            (API.previousCage, "cage \(level.traps.count - 1)"),
        ]
        for (command, wanted) in starts {
            var rig: Rig = try Rig(level: level, viewport: viewport)
            let output: Output = try rig.key(command)
            #expect(rig.selection == wanted, "\(API.kindName(command)) from nothing: \(rig.selection)")
            let parts: [Substring] = wanted.split(separator: " ")
            let index: Int = Int(parts[1]) ?? 0
            let value: String
            switch parts[0] {
            case "chamber": value = API.chamberValue(index, level: level, setting: start)
            case "source": value = API.sourceValue(index, level: level, setting: start)
            case "ring": value = API.ringValue(index, level: level, setting: start)
            default: value = API.cageValue(index, level: level, setting: start)
            }
            #expect(Self.reads(Self.spoken(API.feedback(output)), [value]), "\(wanted) is read")
        }
        var rig: Rig = try Rig(level: level, viewport: viewport)
        for command in [API.stepPlus, API.stepMinus] {
            let output: Output = try rig.key(command)
            #expect(Self.spoken(API.feedback(output)) == [Self.selectDialFirst], "an arrow with nothing selected")
        }
        _ = try rig.key(API.nextRing)
        let onRing: Output = try rig.key(API.stepPlus)
        #expect(Self.spoken(API.feedback(onRing)) == [Self.selectDialFirst], "an arrow with a ring selected")
        #expect(rig.sent.isEmpty, "no action")
        _ = try rig.key(API.clearSelection)
        #expect(rig.selection == "none" && rig.pending == "none", "Escape clears the selection")
    }

    /// Research D7 on pp-041 (fixed chambers 0 and 3, adjustable 1 and 2, an adjustable packet, 3 rings, 3 traps):
    /// one adjustable element per chamber and source, one static element per ring and cage; labels, values and the
    /// custom actions; the elements cover the element pickables; increment, decrement, a locked answer, activate,
    /// the named actions and the container's reset view.
    @Test func accessibilityControls() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("pp-041")
        let start: Setting = level.startSetting
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let list: [ObjectControl] = API.controls(level: level, state: rig.play.state)
        var byID: [Int: ObjectControl] = [:]
        for control in list where control.label != "Reset view" { byID[control.id] = control }
        var wanted: [Int] = []
        for chamber in 0..<level.chambers.count { wanted.append(chamber) }
        for packet in 0..<level.packets.count { wanted.append(Self.sourceBase + packet) }
        for ring in 0..<Self.targetBeads(level).count { wanted.append(Self.ringElementBase + ring) }
        for trap in 0..<level.traps.count { wanted.append(Self.cageElementBase + trap) }
        #expect(byID.keys.sorted() == wanted, "one element per chamber, source, ring and cage")
        for chamber in 0..<level.chambers.count {
            let control: ObjectControl? = byID[chamber]
            #expect(control?.label == "Chamber \(chamber + 1)", "chamber \(chamber): label")
            #expect(control?.kind == .adjustable && control?.actions == Self.commonActions, "chamber \(chamber): kind")
            let value: String = API.chamberValue(chamber, level: level, setting: start)
            #expect(value.contains(control?.value ?? "-"), "chamber \(chamber): value")
        }
        for packet in 0..<level.packets.count {
            let control: ObjectControl? = byID[Self.sourceBase + packet]
            #expect(control?.label == "Packet \(packet + 1)", "packet \(packet): label")
            #expect(control?.kind == .adjustable && control?.actions == Self.commonActions, "packet \(packet): kind")
        }
        for ring in 0..<Self.targetBeads(level).count {
            let control: ObjectControl? = byID[Self.ringElementBase + ring]
            #expect(control?.label == Self.ringLabel(level, ring) && control?.kind == .staticElement, "ring \(ring)")
            #expect(control?.actions == Self.commonActions, "ring \(ring): the custom actions")
        }
        for trap in 0..<level.traps.count {
            let control: ObjectControl? = byID[Self.cageElementBase + trap]
            #expect(control?.label == Self.cageLabel(level, trap) && control?.kind == .staticElement, "cage \(trap)")
            #expect(control?.actions == Self.commonActions, "cage \(trap): the custom actions")
        }
        let sorted: [ObjectControl] = Array(byID.values).sorted { (a: ObjectControl, b: ObjectControl) -> Bool in
            a.id < b.id
        }
        let controls: SceneControls = try SceneControls(sorted)
        let elementPickables: [Pickable] = API.elementPickables(rig.snapshot, level: level)
        let coverage: ControlCoverage = controls.coverage(pickables: elementPickables)
        #expect(coverage.undescribed.isEmpty && coverage.orphans.isEmpty, "coverage \(coverage)")
        let elements: [SceneElement] = controls.elements(pickables: elementPickables,
                                                         viewProjection: Self.viewProjection(rig.camera, viewport),
                                                         viewport: viewport)
        var framed: Int = 0
        for element in elements where !element.isHidden && element.frame.width > 0 && element.frame.height > 0 {
            framed += 1
        }
        #expect(framed == byID.count, "every element has a frame: \(framed)/\(byID.count)")
        // Steps on chamber 1 and packet 0, a locked answer on chamber 0, a ring read, the named actions.
        _ = try rig.access(.increment, control: 1)
        _ = try rig.access(.decrement, control: Self.sourceBase)
        #expect(Self.describe(rig.sent) == ["chamber.1 +1 1", "harmonic.0 -1 2"], "increment, decrement")
        let locked: Output = try rig.access(.increment, control: 0)
        #expect(Self.visibleCues(API.feedback(locked)) == ["lockDial"], "the fixed chamber: the cue")
        #expect(Self.spoken(API.feedback(locked)) == [Self.fixedText(0)], "the fixed chamber: the text")
        let read: Output = try rig.access(.activate, control: Self.ringElementBase)
        #expect(rig.selection == "ring 0", "activate selects ring 0")
        let ringValue: String = API.ringValue(0, level: level, setting: rig.setting)
        #expect(Self.reads(Self.spoken(API.feedback(read)), [ringValue]), "activate reads ring 0")
        for name in Self.commonActions { _ = try rig.access(.named(name), control: 1) }
        var ignored: [Output] = []
        ignored.append(try rig.access(.named("Bogus"), control: 1))
        ignored.append(try rig.access(.activate, control: 9_999))
        ignored.append(try rig.access(.increment, control: Self.ringElementBase))
        let wantedSent: [String] = ["chamber.1 +1 1", "harmonic.0 -1 2", "undo 3", "redo 4", "restart 5",
                                    "commit 6"]
        #expect(Self.describe(rig.sent) == wantedSent, "the named actions: \(Self.describe(rig.sent))")
        #expect(Self.heard(ignored).isEmpty && Self.cues(ignored).isEmpty, "other actions and ids do nothing")
        var clock: Clock = Clock()
        let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
        _ = try Self.drag(&rig, from: empty, by: Vec2(90, 30), moves: 6, viewport: viewport, clock: &clock)
        let reset: Output = try rig.access(.resetView, control: -1)
        #expect(API.cameraChanged(reset) && !rig.orbit.isMoved, "the container's reset view")
    }

    // MARK: T-R03G0806-021 — refusals and announcements (US5, SC-R03G0806-005)

    /// The refusal transcripts (one per `PrismRejectReason`, plus budgetExhausted by release) and the 2 blocked-drag
    /// cases (a fixed chamber, a one-harmonic source): 11 cases with the rules' cue and the table's text; the state
    /// and the selection stay; budgetExhausted by key press.
    @Test func refusalsAnnounceAndKeepTheState() throws {
        let fixture: Fixture = try Self.fixture.get()
        let viewport: Vec2 = Self.vec(fixture.viewport)
        var reasons: Set<String> = []
        for spec in fixture.transcripts where spec.kind == "refusal" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.count == 1, "\(spec.name): one refusal, never retried")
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
        }
        #expect(reasons == Self.allReasons, "every reason refused: \(reasons.sorted())")
        var lockedKinds: Set<String> = []
        for spec in fixture.transcripts where spec.kind == "blocked" && (spec.expect.cues ?? []) == ["lockDial"] {
            if let at = spec.steps.first?.at, let kind = at.split(separator: " ").first {
                lockedKinds.insert(String(kind))
            }
        }
        #expect(lockedKinds == ["chamber", "source"], "blocked drags on a fixed chamber and on a locked source")
        #expect(reasons.count + lockedKinds.count == 11, "the 11 cases of SC-R03G0806-005")
        // budgetExhausted by key press: sent once, refused, flashBudget and the no-moves text; nothing changes.
        let five: [Action] = try Self.parseActions(["chamber.0 +1 1", "chamber.0 -1 2", "chamber.0 +1 3",
                                                    "chamber.0 -1 4", "chamber.0 +1 5"])
        var spent: Rig = try Rig(level: try Self.level("pp-001"), setup: five, viewport: viewport)
        let before: String = spent.play.state.fingerprint
        _ = try spent.press(API.nextChamber, until: "chamber 0")
        let selected: String = spent.selection
        let press: Output = try spent.key(API.stepMinus)
        #expect(Self.describe(spent.sent) == ["chamber.0 -1 6"], "the key sends the step once")
        #expect(spent.refusals.count == 1 && spent.refusals.first?.rejection.reason == .budgetExhausted, "refused")
        #expect(Self.visibleCues(spent.feedback) == ["flashBudget"],
                "flashBudget: \(Self.describe(feedback: spent.feedback))")
        #expect(Self.spoken(spent.refusals.first?.feedback ?? []) == [SceneAnnouncements.noMovesLeft], "no moves")
        #expect(API.actions(press).count == 1, "one action per key press")
        #expect(spent.play.state.fingerprint == before && spent.selection == selected, "state and selection stay")
    }

    /// The fixed refusal and commit texts of the spec's table.
    @Test func refusalAndCommitTexts() throws {
        let level: Level = try Self.level("pp-081")
        let playing: State = Self.played(level, [])
        let rows: [(PrismRejectReason, Action?, String?)] = [
            (.staleTick, .undo(tick: 1), nil),
            (.unknownControl, .phase(chamber: 9, direction: 1, tick: 1), SceneAnnouncements.notPossible),
            (.badDirection, .phase(chamber: 0, direction: 2, tick: 1), SceneAnnouncements.notPossible),
            (.fixedChamber, .phase(chamber: 1, direction: 1, tick: 1), Self.fixedText(1)),
            (.fixedChamber, .phase(chamber: 4, direction: -1, tick: 1), Self.fixedText(4)),
            (.harmonicLocked, .harmonic(packet: 1, direction: 1, tick: 1), Self.oneHarmonicText(1)),
            (.budgetExhausted, .phase(chamber: 0, direction: 1, tick: 1), SceneAnnouncements.noMovesLeft),
            (.nothingToUndo, .undo(tick: 1), SceneAnnouncements.nothingToUndo),
            (.nothingToRedo, .redo(tick: 1), SceneAnnouncements.nothingToRedo),
        ]
        for (reason, action, wanted) in rows {
            let found: String? = API.refusalText(reason, action: action, level: level, state: playing)
            #expect(found == wanted, "\(reason.rawValue): \(String(describing: found))")
        }
        let entry: Entry = try Self.entry("pp-081")
        var actions: [Action] = Self.witnessActions(entry)
        actions.append(.commit(tick: actions.count + 1))
        let solved: State = Self.played(level, actions)
        #expect(solved.outcome == .solved, "the witness and a commit solve pp-081")
        #expect(API.refusalText(.levelEnded, action: .undo(tick: 99), level: level, state: solved)
                == SceneAnnouncements.levelEnded(failed: false), "levelEnded on a solved level")
        let hopeless: Level = try Self.impossibleLevel()
        let ended: State = Self.played(hopeless, [.commit(tick: 1)])
        #expect(ended.outcome == .impossible, "the impossible copy ends at a commit")
        #expect(API.refusalText(.levelEnded, action: .commit(tick: 2), level: hopeless, state: ended)
                == Self.impossibleText, "levelEnded on an impossible level")
        let bead: PrismJudgement = .beadDim(packet: 0, layer: 2, lane: 0, numerator: 8, denominator: 16)
        let trap: PrismJudgement = .trapLit(trap: 2, packet: 1, numerator: 4, denominator: 16)
        let outcomes: [(PrismOutcome, String?)] = [
            (.open, nil), (.solved, SceneAnnouncements.solved), (.impossible, Self.impossibleText),
            (.failedCommit(bead), Self.judgementText(bead, level: level)),
            (.failedCommit(trap), Self.judgementText(trap, level: level)),
        ]
        for (outcome, wanted) in outcomes {
            #expect(API.commitText(outcome, level: level) == wanted, "commit text of \(outcome.canonicalText)")
        }
        let facet: PrismFacet = level.traps[2]
        #expect(Self.judgementText(trap, level: level) == "Not solved yet \u{2014} packet 2 lights the trap at layer "
                + "\(facet.layer), lane \(facet.lane)", "the trapLit form")
        #expect(Self.judgementText(bead, level: level)
                == "Not solved yet \u{2014} packet 1's bead at layer 2, lane 0 has 8 of 16", "the beadDim form")
        let rig: Rig = try Rig(level: level, viewport: try Self.landscape())
        let step: Action = .phase(chamber: 0, direction: 1, tick: 1)
        let budget: [Feedback] = API.rejected(rig.interaction, PrismRejection(reason: .budgetExhausted), action: step,
                                              state: playing)
        #expect(Self.visibleCues(budget) == ["flashBudget"] && Self.spoken(budget) == [SceneAnnouncements.noMovesLeft],
                "budget: cue and text")
        let stale: [Feedback] = API.rejected(rig.interaction, PrismRejection(reason: .staleTick), action: step,
                                             state: playing)
        #expect(Self.spoken(stale).isEmpty && Self.visibleCues(stale).isEmpty, "a stale tick: nothing")
    }

    /// The texts after accepted actions: a step reads the stepped dial; undo and redo read the selection; restart
    /// with nothing selected says nothing; a commit says the spec's text for solved, beadDim, trapLit (live on a
    /// curriculum level whose start or one-step setting lights a trap) and impossible.
    @Test func acceptedTexts() throws {
        let viewport: Vec2 = try Self.landscape()
        let level: Level = try Self.level("pp-041")
        var rig: Rig = try Rig(level: level, viewport: viewport)
        _ = try rig.press(API.nextChamber, until: "chamber 1")
        _ = try rig.key(API.stepPlus)
        let stepped: String = API.chamberValue(1, level: level, setting: rig.setting)
        #expect(Self.spoken(rig.feedback).last?.contains(stepped) == true, "a step reads the stepped chamber")
        _ = try rig.key(API.undo)
        let undone: String = API.chamberValue(1, level: level, setting: rig.setting)
        #expect(Self.spoken(rig.feedback).last?.contains(undone) == true, "undo reads the selected chamber")
        _ = try rig.key(API.nextRing)
        _ = try rig.key(API.redo)
        let ring: String = API.ringValue(0, level: level, setting: rig.setting)
        #expect(Self.spoken(rig.feedback).last?.contains(ring) == true, "redo reads the selected ring")
        _ = try rig.key(API.clearSelection)
        let before: Int = Self.spoken(rig.feedback).count
        _ = try rig.key(API.restart)
        #expect(Self.spoken(rig.feedback).count == before, "restart with nothing selected says nothing")
        _ = try rig.key(API.check)
        let judged: PrismJudgement = PhasePrismCrystal.judge(level, rig.setting)
        #expect(Self.spoken(rig.feedback).last == Self.judgementText(judged, level: level), "the commit's text")
        #expect(Self.describe(rig.sent) == ["chamber.1 +1 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every action accepted")
        // pp-001: a commit at the start (beadDim), the target step and a commit (solved).
        let one: Level = try Self.level("pp-001")
        var start: Rig = try Rig(level: one, viewport: viewport)
        _ = try start.key(API.check)
        let dim: PrismJudgement = PhasePrismCrystal.judge(one, one.startSetting)
        if case .beadDim = dim {} else { Issue.record("pp-001 starts dim: \(dim.canonicalText)") }
        #expect(Self.spoken(start.feedback).last == Self.judgementText(dim, level: one), "the beadDim text")
        var solved: Rig = try Rig(level: one, setup: try Self.parseActions(["chamber.0 +1 1"]), viewport: viewport)
        _ = try solved.key(API.check)
        #expect(solved.play.state.outcome == .solved, "pp-001 solves after one step")
        #expect(Self.spoken(solved.feedback).last == SceneAnnouncements.solved, "the solved text")
        var hopeless: Rig = try Rig(level: try Self.impossibleLevel(), viewport: viewport)
        _ = try hopeless.key(API.check)
        #expect(hopeless.play.state.outcome == .impossible, "the impossible level ends at a commit")
        #expect(Self.spoken(hopeless.feedback).last == Self.impossibleText, "the impossible commit text")
        try hopeless.forge(.phase(chamber: 0, direction: 1, tick: 2))
        #expect(Self.spoken(hopeless.feedback).last == Self.impossibleText, "levelEnded on an impossible level")
        // trapLit live: the first curriculum level whose start, or one step of its first variable, lights a trap.
        var witness: (level: Level, setup: [Action])? = nil
        for entry in try Self.loaded.get().entries where witness == nil {
            let candidate: Level = entry.level
            if case .trapLit = PhasePrismCrystal.judge(candidate, candidate.startSetting) {
                witness = (candidate, [])
                continue
            }
            for variable in PhasePrismCrystal.variables(candidate) where witness == nil {
                guard let next = PhasePrismCrystal.stepped(candidate, candidate.startSetting, variable: variable,
                                                           direction: 1),
                      case .trapLit = PhasePrismCrystal.judge(candidate, next) else { continue }
                switch variable {
                case .chamber(let chamber): witness = (candidate, [.phase(chamber: chamber, direction: 1, tick: 1)])
                case .harmonic(let packet): witness = (candidate, [.harmonic(packet: packet, direction: 1, tick: 1)])
                }
            }
        }
        guard let lit = witness else {
            Issue.record("no curriculum level lights a trap at its start or one step from it")
            return
        }
        var trap: Rig = try Rig(level: lit.level, setup: lit.setup, viewport: viewport)
        _ = try trap.key(API.check)
        let litJudgement: PrismJudgement = PhasePrismCrystal.judge(lit.level, trap.setting)
        #expect(Self.spoken(trap.feedback).last == Self.judgementText(litJudgement, level: lit.level),
                "\(lit.level.id): the trapLit text")
        print("PROBE accepted-texts trapLit \(lit.level.id) after \(lit.setup.count) step")
    }

    // MARK: T-R03G0806-023 — replay determinism and the interaction digest

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.outcome == second.outcome, "\(spec.name): the same outputs twice")
            let played: [Action] = first.setup + first.rig.sent
            let digest: String = PhasePrismReplay.digest(first.level, actions: played)
            let expected: [Action] = first.setup + (try Self.parseActions(spec.expect.actions))
            #expect(digest == PhasePrismReplay.digest(first.level, actions: expected),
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

    // MARK: R03-G17-06 T-R03G1706-014 — a command ends a sweep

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
        var rig: Rig = try Rig(level: try Self.level("pp-001"), viewport: viewport)
        var driver: Driver = Driver(viewport: viewport)
        // One accepted turn, so the undo has something to take back.
        let first: Step = try Self.holdSweep("pp-001-minus", rig: &rig, driver: &driver, fixture: fixture)
        _ = try Self.perform(first, rig: &rig, driver: &driver)
        try #require(Self.describe(rig.sent) == ["chamber.0 -1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second sweep, held at +1.
        let release: Step = try Self.holdSweep("pp-001-plus", rig: &rig, driver: &driver, fixture: fixture)
        try #require(rig.pending == "chamber 0 1", "the sweep is held at +1: \(rig.pending)")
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
        let again: Step = try Self.holdSweep("pp-001-plus", rig: &rig, driver: &driver, fixture: fixture)
        #expect(rig.pending == "chamber 0 1", "the next sweep is pending: \(rig.pending)")
        _ = try Self.perform(again, rig: &rig, driver: &driver)
        #expect(Self.describe(rig.sent) == ["chamber.0 -1 1", "undo 2", "chamber.0 +1 3"],
                "the next sweep acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
        #expect(driver.failures.isEmpty, "\(driver.failures)")
    }
}
