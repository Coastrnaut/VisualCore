// PolarWaveglassInteractionTests — feature R03-G09-06 T-R03G0906-010, 012, 014, 015, 017, 019 and 021 (agent D)
// (FR-R03G0906-001 … 011; SC-R03G0906-001 … 006; spec US1 … US5, Edge Cases and Counterexamples 1 … 3; research
// D0 … D5, D7, D9, D10; data-model.md; contracts/interaction.md §PolarWaveglassScene). Host tests of the pure Polar
// Waveglass input controller, modelled on PhasePrismInteractionTests (R03-G08-06).
//
// Fixture: Fixtures/interaction-transcripts.json (schema 1, sorted keys, viewport 390 × 844, synthetic timestamps).
// Per transcript a name, a kind (plus, minus, longSweep, returned — the 16 touch intents of SC-001 —, edge, blocked or
// refusal), a level, optional setup actions applied to the play first, the parity intent (lens, dial "twist",
// "petals" or "amplitude" and the direction, 0 for a sweep returned to 0), a note with the derivation of the expected
// values, and steps:
//   - `pointer` {id, phase, at, offset}: `at` names "twist i", "petals i", "amplitude i", "crest c", "gate g",
//     "shard s", "spoke s", "disk", "frame", "empty" or "here" (the pointer's last point);
//   - `sweep` {direction, points}: the finger moves `points` points of twist travel in moves of at most 8 points:
//     along screen +x (× direction) when the dial taken at touch-down has no usable ring twist (petals and amplitude
//     always; a twist when `twist(lens:…)` is nil or the finger is within the touch radius of the hub's image), else
//     along the screen circle about the ring's projected centre through the finger, in the sense whose shared travel
//     is +direction (research D3, D9: sweeps are expressed by intent, so a framing change does not break them);
//   - `drift` {to, minTravel}: three moves onto the named part's point, the x kept at least `minTravel` points right
//     of the touch-down (counterexample 2);
//   - `cancel` (the system cancel); `key` {command}; `accessibility` {id, action}; `forge` {action} (an action no
//     input produced); `time` {t}; `tick` {n} (the presenter's tick);
// and per step optional checks after it: `selection` ("twist i", "petals i", "amplitude i", "crest c", "gate g",
// "shard s", "none"), `pending` ("<dial> i k" or "none"), `preview` ("<dial> i k":
// `PolarWaveglassRim.stepped(level, setting, variable:, direction: k)`, or "none"), `pick` (what the independent ray
// test and the controller's `pick` both name at the pointer's last point). Expected: the sent actions as text
// ("lens<i>.<dial> ±d t", "undo t", "redo t", "restart t", "commit t"), the moves spent, the refusals
// ("<reason> <cue>") with their announcements, and where given every announcement, every visible cue and whether the
// camera moved. Announcements starting with "@" name a shared text. The final fingerprint and the replay digest are
// not stored: they are recomputed by a fresh `PolarWaveglassPlay` and `PolarWaveglassReplay.digest` applying setup +
// expected actions (independent of the controller), and all of them are hashed into the `PROBE interaction-digest`.
//
// Pointer locations are computed, never stored. A named piece resolves to the projected centroid of one of its
// triangles, nearest the piece's anchor first, that the independent ray test names as that piece by a surface hit;
// "empty" is the first point of a coarse scan the ray test names empty. The ray test: the coded parts of
// `WaveglassPartCodes.codedParts` are cut into pieces by `VertexCode.triangles(of:codes:scale:)` with the ids of
// research D2 (frame 0, disk 1, tube 10, crest c 20 + c, lens i dial d 100 + 10 i + d with d 0 twist (codes 0 … 1),
// 1 petals (2), 2 amplitude (3), gate g 200 + g, shard s 300 + s), and a ray is tested against every piece's
// triangles with `SceneTestGeometry.triangleEntry`, nearest in depth (ties within 1e-9 · max(1, t): the lower id).
// A tube hit is the spoke whose point at the hit's radius is nearest the hit (ties: the lower spoke). Without a
// surface hit, the dial, crest, gate or shard piece whose projected triangles come nearest within 22 points
// (FR-R03G0906-002: the frame, disk and tube take no part). World places (R03-G09-04, written independently): the
// lens hubs from `PolarWaveglassSceneCompiler.hubCentre`, the pointer 0.28 towards 2π · twist ÷ 24, petal marks on a
// ring of 0.22 at π ÷ 2 + π k ÷ 3, amplitude marks from 0.38 below the hub, beads at z 0.12, gate posts at z 0.14.
//
// The harness plays the presenter: it applies every returned action to `PolarWaveglassPlay` at a tick that starts
// after the setup's last tick and grows by 1 per sent action, recompiles the snapshot (tier 0, `PolarSceneCache`) when
// the setting changes, reports an accepted action with `accepted(_:play:snapshot:)` and a refusal with
// `rejected(_:action:play:)`. Taps start 1 s after the previous event; moves are 0.02 s apart.
//
// API (contracts/interaction.md, aligned with the drafted Picking and InputMap of agents B and C on 2026-12-11). Every
// call goes through `API` below, so a rename is one edit. Behaviour these tests rely on beyond the contract (spec
// FR-R03G0906-004, 007 … 009, research D7, D10): the output carries `actions`, `feedback`, `cameraChanged`,
// `selection` and `pending`; a tap or selection announces exactly the item's reading (`dialReading` = label + " " +
// value, `crestReading` and `shardReading` = label + ", " + value, `gateReading` = label + " " + value) and a tube tap
// `spokeText` without selecting; refusal and commit texts are the spec's fixed table; "Select a dial first" for arrows
// with no dial selected. Explicit types, plain loops, synthetic timestamps, no wall clock, no long runs.
//
// The pinned interaction digest is a placeholder (empty) until the lead pins the printed value after two agreeing host
// runs (T-R03G0906-021, `--name interaction-host-1` and `interaction-host-2`).
import Foundation
import PolarWaveglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PolarWaveglassScene

@Suite("PolarWaveglassInteraction")
struct PolarWaveglassInteractionTests {
    typealias Level = PolarWaveglassLevel
    typealias Snapshot = PolarSceneSnapshot
    typealias Setting = PolarSetting
    typealias Action = PolarWaveglassAction
    typealias Play = PolarWaveglassPlay
    typealias Compiler = PolarWaveglassSceneCompiler
    typealias Interaction = PolarWaveglassInteraction
    typealias Output = PolarInteractionOutput
    typealias Feedback = PolarFeedback
    typealias Key = PolarKeyCommand
    typealias Pick = PolarPick
    typealias Entry = PolarCurriculumEntry

    // MARK: Constants

    /// The pinned interaction digest (T-R03G0906-021): the value printed as `PROBE interaction-digest <hex>` by two
    /// agreeing host runs (interaction-host-1 and interaction-host-2, 2026-12-11).
    static let pinnedInteractionDigest: String = "7205d0a3b8d0cc005ed50e6ba6277350d5792dfc28d8cf4766757b00f2ddac53"
    /// The shared picker's minimum touch radius and the standard step travel (data-model.md), points.
    static let touchRadius: Double = 22
    static let stepTravel: Double = 24
    /// The levels of the touch transcripts, the readings and the picking lattice (SC-001 … 004).
    static let transcriptLevels: [String] = ["pw-001", "pw-021", "pw-041", "pw-081"]
    static let readingLevels: [String] = ["pw-001", "pw-021", "pw-041", "pw-061", "pw-081"]
    static let pickingLevels: [String] = ["pw-001", "pw-041", "pw-081"]
    /// Every level a fixture transcript may name.
    static let fixtureLevels: Set<String> = ["pw-001", "pw-021", "pw-041", "pw-061", "pw-081"]
    /// Lattice points per axis.
    static let latticeSize: Int = 8
    /// The distance a resolved point keeps from the viewport edge, points.
    static let edgeMargin: Double = 20
    /// The most candidate triangles tried per named piece.
    static let candidateLimit: Int = 600
    /// The longest pointer move of a sweep, points.
    static let sweepMove: Double = 8
    /// The custom actions of every element (data-model.md, research D7).
    static let commonActions: [String] = ["Undo", "Redo", "Restart", "Check"]
    /// The input settings' reason code.
    static let inputReasonCode: String = "r3-g09.input"
    /// World geometry of R03-G09-04 (written independently).
    static let pointerLength: Double = 0.28
    static let petalRing: Double = 0.22
    static let amplitudeTop: Double = 0.38
    static let beadZ: Double = 0.12
    static let beadRadius: Double = 0.08
    static let postZ: Double = 0.14
    static let postRadius: Double = 0.035
    static let tubeZ: Double = 0.05
    static let tubeRadius: Double = 0.035
    static let bandZ: Double = 0.09
    /// Pick ids of research D2 (the element ids are the same).
    static let frameID: Int = 0
    static let diskID: Int = 1
    static let tubeID: Int = 10
    static let crestBase: Int = 20
    static let lensBase: Int = 100
    static let gateBase: Int = 200
    static let shardBase: Int = 300
    /// Code scales of R03-G09-05.
    static let rimScale: Int = 16
    static let gateScale: Int = 16
    static let shardScale: Int = 32
    static let lensScale: Int = 8
    /// The fixture's transcript kinds.
    static let parityKinds: Set<String> = ["plus", "minus", "longSweep", "returned"]
    static let allKinds: Set<String> = parityKinds.union(["edge", "blocked", "refusal"])
    /// Every refusal reason of the rules (SC-R03G0906-005).
    static let allReasons: Set<String> = ["levelEnded", "staleTick", "unknownControl", "badDirection", "fixedDial",
                                          "budgetExhausted", "nothingToUndo", "nothingToRedo"]
    /// Fixed texts of the spec (FR-R03G0906-007, the refusal and commit tables).
    static let selectDialFirst: String = "Select a dial first"
    static let impossibleText: String = "No setting solves this iris"
    static let notSolvedPrefix: String = "Not solved yet \u{2014} "
    static let degree: String = "\u{00B0}"
    /// The dial order within a lens for Tab (FR-R03G0906-007): petals, amplitude, twist.
    static let tabOrder: [PolarDial] = [.petals, .amplitude, .twist]

    /// A missing level, fixture or geometric precondition.
    enum FixtureError: Error, Sendable {
        case missing(String)
    }

    // MARK: Assumed API (one place for every call of agents B's and C's pure layer)

    /// Every call of an assumed signature; the lead aligns the names here.
    enum API {
        static func interaction(level: Level, snapshot: Snapshot, aspect: Double) -> Interaction {
            PolarWaveglassInteraction(level: level, snapshot: snapshot, settings: PolarInputSettings.standard,
                                      aspect: aspect)
        }

        static func handle(_ interaction: inout Interaction, _ event: PointerEvent, viewport: Vec2,
                           snapshot: Snapshot, play: Play, tick: Int) -> Output {
            interaction.handle(event, viewport: viewport, snapshot: snapshot, play: play, tick: tick)
        }

        static func command(_ interaction: inout Interaction, _ command: Key, play: Play, snapshot: Snapshot,
                            tick: Int) -> Output {
            interaction.command(command, play: play, snapshot: snapshot, tick: tick)
        }

        static func accessibility(_ interaction: inout Interaction, _ action: ControlAction, control: Int, play: Play,
                                  snapshot: Snapshot, tick: Int) -> Output {
            interaction.accessibility(action, control: control, play: play, snapshot: snapshot, tick: tick)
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

        static func accepted(_ interaction: Interaction, _ action: Action, play: Play,
                             snapshot: Snapshot) -> [Feedback] {
            interaction.accepted(action, play: play, snapshot: snapshot)
        }

        static func rejected(_ interaction: Interaction, _ rejection: ActionRejected, action: Action,
                             play: Play) -> [Feedback] {
            interaction.rejected(rejection, action: action, play: play)
        }

        static func preview(_ interaction: Interaction, _ play: Play) -> Setting? {
            interaction.previewSetting(play)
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

        /// "<dial> i", "crest c", "gate g", "shard s" or "none" (0-based).
        static func describe(selection: PolarSelection?) -> String {
            guard let selection else { return "none" }
            switch selection {
            case .dial(let variable): return describe(variable: variable)
            case .crest(let crest): return "crest \(crest)"
            case .gate(let gate): return "gate \(gate)"
            case .shard(let shard): return "shard \(shard)"
            }
        }

        /// "<dial> i k" or "none" (a count of 0 reads as none, as the output reports).
        static func describe(pending: PolarPendingStep?) -> String {
            guard let pending, pending.count != 0 else { return "none" }
            return describe(variable: pending.variable) + " \(pending.count)"
        }

        /// "twist i", "petals i" or "amplitude i".
        static func describe(variable: PolarVariable) -> String {
            variable.dial.rawValue + " \(variable.lens)"
        }

        static func actions(_ output: Output) -> [Action] { output.actions }
        static func feedback(_ output: Output) -> [Feedback] { output.feedback }
        static func cameraChanged(_ output: Output) -> Bool { output.cameraChanged }
        static func outputSelection(_ output: Output) -> String { describe(selection: output.selection) }
        static func outputPending(_ output: Output) -> String { describe(pending: output.pending) }

        static func pickables(_ snapshot: Snapshot, level: Level) -> [Pickable] {
            PolarWaveglassPicking.pickables(snapshot, level: level)
        }

        static func elementPickables(_ snapshot: Snapshot, level: Level) -> [Pickable] {
            PolarWaveglassPicking.elementPickables(snapshot, level: level)
        }

        static func pick(at point: Vec2, viewport: Vec2, camera: OrbitCamera, pickables: [Pickable], level: Level,
                         snapshot: Snapshot) -> Pick {
            PolarWaveglassPicking.pick(at: point, viewport: viewport, camera: camera, pickables: pickables,
                                       level: level, snapshot: snapshot,
                                       touchRadius: PolarWaveglassInteractionTests.touchRadius)
        }

        static func spoke(nearest point: Vec3) -> Int? {
            PolarWaveglassPicking.spoke(nearest: point)
        }

        static func twist(lens: Int, level: Level, viewport: Vec2, camera: OrbitCamera) -> RingTwist? {
            PolarWaveglassPicking.twist(lens: lens, level: level, viewport: viewport, camera: camera,
                                        minimumExtent: PolarWaveglassInteractionTests.touchRadius)
        }

        static func target(_ pick: Pick, level: Level, setting: Setting, snapshot: Snapshot) -> String {
            describe(target: PolarWaveglassPicking.target(pick, level: level, setting: setting, snapshot: snapshot))
        }

        static func describe(control: PolarControl) -> String {
            switch control {
            case .dial(let variable): return "dial " + describe(variable: variable)
            case .crest(let crest): return "crest \(crest)"
            case .gate(let gate): return "gate \(gate)"
            case .shard(let shard): return "shard \(shard)"
            case .spoke(let spoke): return "spoke \(spoke)"
            }
        }

        /// "control <c> limit <n>", "selectable <c>", "blocker" or "empty" (the ring twist is the controller's).
        static func describe(target: TwistTarget<PolarControl>) -> String {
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
            [PolarWaveglassPicking.frameID, PolarWaveglassPicking.diskID, PolarWaveglassPicking.tubeID,
             PolarWaveglassPicking.crestBase, PolarWaveglassPicking.lensBase, PolarWaveglassPicking.gateBase,
             PolarWaveglassPicking.shardBase]
        }

        static var bindings: [SceneKeyBinding<Key>] {
            PolarWaveglassInputMap.bindings
        }

        static func keyCommand(input: String, modifiers: SceneKeyModifiers) -> Key? {
            PolarWaveglassInputMap.command(input: input, modifiers: modifiers)
        }

        static func controls(level: Level, play: Play, snapshot: Snapshot) -> [ObjectControl] {
            PolarWaveglassInputMap.controls(level: level, play: play, snapshot: snapshot)
        }

        static func dialLabel(_ variable: PolarVariable) -> String {
            PolarWaveglassInputMap.dialLabel(variable)
        }

        static func dialValue(_ variable: PolarVariable, level: Level, setting: Setting) -> String {
            PolarWaveglassInputMap.dialValue(variable, level: level, setting: setting)
        }

        static func dialReading(_ variable: PolarVariable, level: Level, setting: Setting) -> String {
            PolarWaveglassInputMap.dialReading(variable, level: level, setting: setting)
        }

        static func crestValue(_ crest: Int, snapshot: Snapshot, level: Level) -> String {
            PolarWaveglassInputMap.crestValue(crest, snapshot: snapshot, level: level)
        }

        static func crestReading(_ crest: Int, snapshot: Snapshot, level: Level) -> String {
            PolarWaveglassInputMap.crestReading(crest, snapshot: snapshot, level: level)
        }

        static func gateValue(_ gate: Int, snapshot: Snapshot) -> String {
            PolarWaveglassInputMap.gateValue(gate, snapshot: snapshot)
        }

        static func gateReading(_ gate: Int, snapshot: Snapshot) -> String {
            PolarWaveglassInputMap.gateReading(gate, snapshot: snapshot)
        }

        static func shardValue(_ shard: Int, snapshot: Snapshot) -> String {
            PolarWaveglassInputMap.shardValue(shard, snapshot: snapshot)
        }

        static func shardReading(_ shard: Int, snapshot: Snapshot) -> String {
            PolarWaveglassInputMap.shardReading(shard, snapshot: snapshot)
        }

        static func spokeText(_ spoke: Int, snapshot: Snapshot) -> String {
            PolarWaveglassInputMap.spokeText(spoke, snapshot: snapshot)
        }

        static func blockedText(_ variable: PolarVariable) -> String {
            PolarWaveglassInputMap.blockedText(variable)
        }

        static func refusalText(_ reason: ActionRejected.Reason, action: Action?, play: Play) -> String? {
            PolarWaveglassInputMap.refusalText(reason, action: action, play: play)
        }

        static func commitText(_ outcome: Play.Outcome, level: Level) -> String? {
            PolarWaveglassInputMap.commitText(outcome, level: level)
        }

        static func commitAction(_ variable: PolarVariable, count: Int, level: Level, setting: Setting,
                                 tick: Int) -> Action? {
            PolarWaveglassInteraction.commitAction(variable, count: count, level: level, setting: setting, tick: tick)
        }

        static func standardSettings() -> (stepTravel: Double, touchRadius: Double, highlightGain: Double) {
            let standard: PolarInputSettings = PolarInputSettings.standard
            return (standard.stepTravel, standard.touchRadius, standard.highlightGain)
        }

        /// nil when the settings are accepted, else "<name> <reason code>".
        static func settingsRefusal(_ stepTravel: Double, _ touchRadius: Double, _ highlightGain: Double) -> String? {
            do {
                _ = try PolarInputSettings(stepTravel: stepTravel, touchRadius: touchRadius,
                                           highlightGain: highlightGain)
                return nil
            } catch {
                switch error {
                case .setting(let name, _): return name + " " + error.reasonCode
                }
            }
        }

        static let nextDial: Key = .nextDial
        static let previousDial: Key = .previousDial
        static let nextCrest: Key = .nextCrest
        static let previousCrest: Key = .previousCrest
        static let nextGate: Key = .nextGate
        static let previousGate: Key = .previousGate
        static let nextShard: Key = .nextShard
        static let previousShard: Key = .previousShard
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

    /// The intent of a parity transcript: lens, dial ("twist", "petals" or "amplitude") and direction (0: returned).
    struct Intent: Decodable, Sendable {
        let lens: Int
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
        let to: String?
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
    static let loaded: Result<PolarCurriculum, PolarCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<PolarCurriculum, PolarCurriculumError> {
        do {
            return .success(try PolarCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The curriculum entry of level `id`.
    static func entry(_ id: String) throws -> Entry {
        let curriculum: PolarCurriculum = try loaded.get()
        for entry in curriculum.entries where entry.level.id == id { return entry }
        throw FixtureError.missing("level \(id)")
    }

    /// The level `id`.
    static func level(_ id: String) throws -> Level {
        try entry(id).level
    }

    /// pw-001's iris marked certified impossible (no curriculum level carries the flag; T-019 needs one).
    static func impossibleLevel() throws -> Level {
        let base: Level = try level("pw-001")
        return try Level(id: "r03-g09-06-impossible", base: base.base, lenses: base.lenses, gates: base.gates,
                         shards: base.shards, budget: base.budget, certifiedImpossible: true)
    }

    /// The step action of a puzzle move at `tick`.
    static func stepAction(_ variable: PolarVariable, _ direction: Int, tick: Int) -> Action {
        .step(control: variable.controlID, direction: direction, tick: tick)
    }

    /// The play actions of an entry's witness moves on ticks 1, 2, … (no commit).
    static func witnessActions(_ entry: Entry) -> [Action] {
        var actions: [Action] = []
        for move in entry.moves {
            actions.append(stepAction(move.variable, move.direction, tick: actions.count + 1))
        }
        return actions
    }

    /// A fresh play of `level` after `actions` (refused ones change nothing).
    static func played(_ level: Level, _ actions: [Action]) -> Play {
        var play: Play = Play(level: level)
        for action in actions { _ = play.apply(action) }
        return play
    }

    // MARK: Actions and feedback as text

    /// The action of "lens<i>.<dial> ±d t", "undo t", "redo t", "restart t" or "commit t".
    static func parseAction(_ text: String) -> Action? {
        var parts: [String] = []
        for part in text.split(separator: " ") { parts.append(String(part)) }
        guard let name = parts.first else { return nil }
        if name.contains(".") {
            guard parts.count == 3, let direction = Int(parts[1]), let tick = Int(parts[2]) else { return nil }
            return .step(control: name, direction: direction, tick: tick)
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
        case .step(let control, let direction, let tick): return "\(control) \(signed(direction)) \(tick)"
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
        let names: [String] = ["nextDial", "previousDial", "nextCrest", "previousCrest", "nextGate", "previousGate",
                               "nextShard", "previousShard", "stepPlus", "stepMinus", "clearSelection", "undo",
                               "redo", "restart", "check", "resetView"]
        let keys: [Key] = [API.nextDial, API.previousDial, API.nextCrest, API.previousCrest, API.nextGate,
                           API.previousGate, API.nextShard, API.previousShard, API.stepPlus, API.stepMinus,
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
        let play: Play = played(level, actions)
        return (play.fingerprint, play.moves)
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
        for name in cueNames(feedback) where name != ActionRejected.Cue.none.rawValue { names.append(name) }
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

    /// A pick as text: "<dial> i", "crest c", "gate g", "shard s", "spoke s", "disk", "frame" or "none".
    static func describe(pick: Pick) -> String {
        switch pick {
        case .control(let control):
            switch control {
            case .dial(let variable): return API.describe(variable: variable)
            case .crest(let crest): return "crest \(crest)"
            case .gate(let gate): return "gate \(gate)"
            case .shard(let shard): return "shard \(shard)"
            case .spoke(let spoke): return "spoke \(spoke)"
            }
        case .spoke(let spoke): return "spoke \(spoke)"
        case .disk: return "disk"
        case .frame: return "frame"
        case .none: return "none"
        }
    }

    /// The dial of "twist", "petals" or "amplitude".
    static func parseDial(_ text: Substring) -> PolarDial? {
        PolarDial(rawValue: String(text))
    }

    /// The pick of a fixture text.
    static func parsePick(_ text: String) -> Pick? {
        var parts: [String] = []
        for part in text.split(separator: " ") { parts.append(String(part)) }
        if parts.count == 1 {
            switch parts[0] {
            case "disk": return .disk
            case "frame": return .frame
            case "none": return PolarPick.none
            default: return nil
            }
        }
        guard parts.count == 2, let index = Int(parts[1]) else { return nil }
        if let dial = PolarDial(rawValue: parts[0]) { return .control(.dial(PolarVariable(lens: index, dial: dial))) }
        switch parts[0] {
        case "crest": return .control(.crest(index))
        case "gate": return .control(.gate(index))
        case "shard": return .control(.shard(index))
        case "spoke": return .spoke(index)
        default: return nil
        }
    }

    /// The variable of "<dial> i", or nil.
    static func parseVariable(_ text: String) -> PolarVariable? {
        guard let pick = parsePick(text), case .control(let control) = pick, case .dial(let variable) = control else {
            return nil
        }
        return variable
    }

    /// The element (and pick) id of a dial: 100 + 10 i + d, d 0 twist, 1 petals, 2 amplitude (research D2).
    static func dialID(_ variable: PolarVariable) -> Int {
        let slot: Int
        switch variable.dial {
        case .twist: slot = 0
        case .petals: slot = 1
        case .amplitude: slot = 2
        }
        return lensBase + 10 * variable.lens + slot
    }

    // MARK: Iris geometry and texts (R03-G09-04 and the spec's tables, written independently)

    /// The hub of lens `lens`.
    static func hub(_ level: Level, _ lens: Int) -> Vec3 {
        Compiler.hubCentre(lens, lenses: level.lenses.count, reach: Compiler.reach(level))
    }

    /// The unit direction of angle `angle` in the disk plane.
    static func direction(_ angle: Double) -> Vec3 {
        Vec3(cos(angle), sin(angle), 0)
    }

    /// The angle of spoke `spoke`: 2π · spoke ÷ 24.
    static func spokeAngle(_ spoke: Int) -> Double {
        2 * Double.pi * Double(spoke) / Double(Level.spokes)
    }

    /// The degrees of spoke (or twist) `steps`: 15 · steps.
    static func degrees(_ steps: Int) -> String {
        "\(15 * steps)" + degree
    }

    /// "k of n" (k counted from 1) for a value in an allowed list of two or more, else "fixed".
    static func listWords(_ value: Int, allowed: [Int]) -> String {
        guard allowed.count > 1, let index = allowed.firstIndex(of: value) else { return "fixed" }
        return "\(index + 1) of \(allowed.count)"
    }

    /// The spec's reading of a dial (FR-R03G0906-004): "Lens i + 1 twist t, d°, adjustable|fixed", "Lens i + 1
    /// petals p, k of n|fixed", "Lens i + 1 amplitude a, k of n|fixed".
    static func dialReading(_ level: Level, _ variable: PolarVariable, setting: Setting) -> String {
        let lens: Level.Lens = level.lenses[variable.lens]
        let label: String = "Lens \(variable.lens + 1) " + variable.dial.rawValue
        switch variable.dial {
        case .twist:
            let twist: Int = setting.twists[variable.lens]
            return label + " \(twist), " + degrees(twist) + ", " + (lens.twistAdjustable ? "adjustable" : "fixed")
        case .petals:
            let petals: Int = setting.petals[variable.lens]
            return label + " \(petals), " + listWords(petals, allowed: lens.allowedPetals)
        case .amplitude:
            let amplitude: Int = setting.amplitudes[variable.lens]
            return label + " \(amplitude), " + listWords(amplitude, allowed: lens.allowedAmplitudes)
        }
    }

    /// The state of crest `crest` from the level's gates and the rules' radii: 0 held, 1 misplaced, 2 stray, and the
    /// gate on its spoke (independent of the snapshot's records).
    static func crestState(_ level: Level, setting: Setting, crest spoke: Int) -> (state: Int, gate: Int?) {
        let radii: [Int] = PolarWaveglassRim.radii(level, setting)
        for gate in 0..<level.gates.count where level.gates[gate].spoke == spoke {
            let radius: Int = radii[spoke]
            let held: Bool = level.gates[gate].lo <= radius && radius <= level.gates[gate].hi
            return (held ? 0 : 1, gate)
        }
        return (2, nil)
    }

    /// The spec's crest reading: "Crest at spoke s, d°: radius r, " + "held by gate g + 1 (lo to hi)" | "misplaced,
    /// gate g + 1 wants lo to hi" | "stray, no gate here".
    static func crestReading(_ level: Level, setting: Setting, crest: Int) -> String {
        let readout: PolarReadout = PolarWaveglassRim.readout(level, setting)
        let spoke: Int = readout.crests[crest]
        let head: String = "Crest at spoke \(spoke), " + degrees(spoke) + ": radius \(readout.radii[spoke]), "
        let found: (state: Int, gate: Int?) = crestState(level, setting: setting, crest: spoke)
        guard let gate = found.gate else { return head + "stray, no gate here" }
        let window: Level.Gate = level.gates[gate]
        if found.state == 0 { return head + "held by gate \(gate + 1) (\(window.lo) to \(window.hi))" }
        return head + "misplaced, gate \(gate + 1) wants \(window.lo) to \(window.hi)"
    }

    /// The spec's gate reading: "Gate g + 1 at spoke s, d°, window lo to hi, " + "holds, crest radius r" | "no crest
    /// here, radius r" | "crest radius r is outside".
    static func gateReading(_ level: Level, setting: Setting, gate: Int) -> String {
        let readout: PolarReadout = PolarWaveglassRim.readout(level, setting)
        let window: Level.Gate = level.gates[gate]
        let radius: Int = readout.radii[window.spoke]
        let head: String = "Gate \(gate + 1) at spoke \(window.spoke), " + degrees(window.spoke)
            + ", window \(window.lo) to \(window.hi), "
        guard readout.crests.contains(window.spoke) else { return head + "no crest here, radius \(radius)" }
        if window.lo <= radius && radius <= window.hi { return head + "holds, crest radius \(radius)" }
        return head + "crest radius \(radius) is outside"
    }

    /// Whether the swept interval `sweep` meets the band lo … hi.
    static func meets(_ sweep: ClosedRange<Int>, lo: Int, hi: Int) -> Bool {
        sweep.lowerBound <= hi && lo <= sweep.upperBound
    }

    /// The spec's shard reading: "Shard s + 1, spokes a to a + 1, band lo to hi, " + "clear" | "crossed, the rim
    /// sweeps low to high" (a + 1 taken mod 24).
    static func shardReading(_ level: Level, setting: Setting, shard: Int) -> String {
        let readout: PolarReadout = PolarWaveglassRim.readout(level, setting)
        let band: Level.Shard = level.shards[shard]
        let sweep: ClosedRange<Int> = readout.sweeps[shard]
        let head: String = "Shard \(shard + 1), spokes \(band.sector) to \((band.sector + 1) % Level.spokes), band "
            + "\(band.lo) to \(band.hi), "
        guard meets(sweep, lo: band.lo, hi: band.hi) else { return head + "clear" }
        return head + "crossed, the rim sweeps \(sweep.lowerBound) to \(sweep.upperBound)"
    }

    /// The spec's rim reading: "Rim at spoke s, d°: radius r".
    static func rimReading(_ level: Level, setting: Setting, spoke: Int) -> String {
        "Rim at spoke \(spoke), " + degrees(spoke) + ": radius \(PolarWaveglassRim.radii(level, setting)[spoke])"
    }

    /// The fixed text of a fixed dial (spec User Story 2).
    static func fixedText(_ variable: PolarVariable) -> String {
        let head: String = "Lens \(variable.lens + 1)'s "
        switch variable.dial {
        case .twist: return head + "twist is fixed"
        case .petals: return head + "petals are fixed"
        case .amplitude: return head + "amplitude is fixed"
        }
    }

    /// The commit text of a judgement (spec §After an accepted action), the window from the level.
    static func judgementText(_ judgement: PolarJudgement, level: Level) -> String {
        switch judgement {
        case .solved:
            return SceneAnnouncements.solved
        case .impossible:
            return impossibleText
        case .gateMissed(let gate):
            return notSolvedPrefix + "no crest at gate \(gate + 1)"
        case .crestOutsideWindow(let gate, let radius):
            return notSolvedPrefix + "the crest at gate \(gate + 1) has radius \(radius), outside "
                + "\(level.gates[gate].lo) to \(level.gates[gate].hi)"
        case .strayCrest(let spoke, let radius):
            return notSolvedPrefix + "a stray crest at spoke \(spoke), radius \(radius)"
        case .shardCrossed(let shard, let low, let high):
            return notSolvedPrefix + "the rim crosses shard \(shard + 1) from \(low) to \(high)"
        }
    }

    /// The kind of a judgement ("solved", "gateMissed", …).
    static func kind(_ judgement: PolarJudgement) -> String {
        String(judgement.canonicalText.split(separator: ":").first ?? "")
    }

    /// Whether the variable's dial turns on `level` (independent of `PolarWaveglassRim.stepped`).
    static func turns(_ level: Level, _ variable: PolarVariable) -> Bool {
        guard variable.lens >= 0, variable.lens < level.lenses.count else { return false }
        let lens: Level.Lens = level.lenses[variable.lens]
        switch variable.dial {
        case .twist: return lens.twistAdjustable
        case .petals: return lens.allowedPetals.count > 1
        case .amplitude: return lens.allowedAmplitudes.count > 1
        }
    }

    /// Every dial of `level` in Tab order (lens order; petals, amplitude, twist within a lens).
    static func dials(_ level: Level) -> [PolarVariable] {
        var list: [PolarVariable] = []
        for lens in 0..<level.lenses.count {
            for dial in tabOrder { list.append(PolarVariable(lens: lens, dial: dial)) }
        }
        return list
    }

    // MARK: Small helpers and ray-test oracles (the shared SceneTestGeometry)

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

    /// The independent twist ring of lens `lens` (research D3): centre the hub, axis +z, radius 0.28, the camera's
    /// view-projection and eye, minimum extent the touch radius.
    static func independentRing(_ level: Level, lens: Int, camera: OrbitCamera, viewport: Vec2) -> RingTwist? {
        RingTwist(centre: hub(level, lens), axis: Vec3(0, 0, 1), radius: pointerLength, viewport: viewport,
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

    /// Up to 32 consecutive triangles of a piece with their bounding box.
    struct Chunk {
        let low: Vec3
        let high: Vec3
        let begin: Int
        let end: Int
    }

    /// One piece of the ray test: its pick id, its triangles (corner list) and chunk boxes.
    struct Piece {
        let id: Int
        let positions: [Vec3]
        let indices: [UInt32]
        let chunks: [Chunk]

        /// Whether the 22-point screen fallback may pick this piece (dials, crests, gates, shards; FR-R03G0906-002).
        var fallback: Bool { id != PolarWaveglassInteractionTests.frameID && id != PolarWaveglassInteractionTests.diskID
            && id != PolarWaveglassInteractionTests.tubeID }
    }

    /// Every piece of a snapshot in ascending id order, cut from the coded parts.
    struct Geometry {
        let pieces: [Piece]
        /// The coding failure of `codedParts`, nil when every part was coded.
        let reason: String?

        init(snapshot: Snapshot, level: Level) {
            let coded: (parts: [PolarScenePart], reason: String?) = WaveglassPartCodes.codedParts(snapshot,
                                                                                                level: level)
            var pieces: [Piece] = []
            for part in coded.parts {
                let mesh: Mesh = part.mesh
                switch part.kind {
                case .frame:
                    pieces.append(Self.piece(PolarWaveglassInteractionTests.frameID, mesh, triangles: nil))
                case .disk:
                    pieces.append(Self.piece(PolarWaveglassInteractionTests.diskID, mesh, triangles: nil))
                case .rim:
                    let scale: Int = PolarWaveglassInteractionTests.rimScale
                    pieces.append(Self.piece(PolarWaveglassInteractionTests.tubeID, mesh,
                                             triangles: VertexCode.triangles(of: mesh, codes: 0...0, scale: scale)))
                    for crest in 0..<snapshot.rim.crests.count {
                        let triangles: [Int] = VertexCode.triangles(of: mesh, codes: (crest + 1)...(crest + 1),
                                                                    scale: scale)
                        pieces.append(Self.piece(PolarWaveglassInteractionTests.crestBase + crest, mesh,
                                                 triangles: triangles))
                    }
                case .lens:
                    let scale: Int = PolarWaveglassInteractionTests.lensScale
                    let base: Int = PolarWaveglassInteractionTests.lensBase + 10 * part.index
                    let ranges: [ClosedRange<Int>] = [0...1, 2...2, 3...3]
                    for slot in 0..<ranges.count {
                        pieces.append(Self.piece(base + slot, mesh,
                                                 triangles: VertexCode.triangles(of: mesh, codes: ranges[slot],
                                                                                 scale: scale)))
                    }
                case .gates:
                    for gate in 0..<level.gates.count {
                        let triangles: [Int] = VertexCode.triangles(of: mesh, codes: (gate + 1)...(gate + 1),
                                                                    scale: PolarWaveglassInteractionTests.gateScale)
                        pieces.append(Self.piece(PolarWaveglassInteractionTests.gateBase + gate, mesh,
                                                 triangles: triangles))
                    }
                case .shards:
                    for shard in 0..<level.shards.count {
                        let triangles: [Int] = VertexCode.triangles(of: mesh, codes: (shard + 1)...(shard + 1),
                                                                    scale: PolarWaveglassInteractionTests.shardScale)
                        pieces.append(Self.piece(PolarWaveglassInteractionTests.shardBase + shard, mesh,
                                                 triangles: triangles))
                    }
                }
            }
            var kept: [Piece] = []
            for piece in pieces where !piece.indices.isEmpty { kept.append(piece) }
            kept.sort { (a: Piece, b: Piece) -> Bool in a.id < b.id }
            self.pieces = kept
            self.reason = coded.reason
        }

        /// The piece `id` of `mesh`: every triangle when `triangles` is nil, else the listed ones.
        static func piece(_ id: Int, _ mesh: Mesh, triangles: [Int]?) -> Piece {
            var indices: [UInt32] = []
            if let triangles {
                for triangle in triangles {
                    for corner in 0..<3 { indices.append(mesh.indices[triangle * 3 + corner]) }
                }
            } else {
                let usable: Int = mesh.indices.count - mesh.indices.count % 3
                for k in 0..<usable { indices.append(mesh.indices[k]) }
            }
            var chunks: [Chunk] = []
            var corner: Int = 0
            while corner + 2 < indices.count {
                let end: Int = min(indices.count, corner + 96)
                var low: Vec3 = Vec3(Double.infinity, Double.infinity, Double.infinity)
                var high: Vec3 = Vec3(-Double.infinity, -Double.infinity, -Double.infinity)
                for k in corner..<end {
                    let p: Vec3 = mesh.positions[Int(indices[k])]
                    low = Vec3(min(low.x, p.x), min(low.y, p.y), min(low.z, p.z))
                    high = Vec3(max(high.x, p.x), max(high.y, p.y), max(high.z, p.z))
                }
                let pad: Vec3 = Vec3(1e-6, 1e-6, 1e-6)
                chunks.append(Chunk(low: low - pad, high: high + pad, begin: corner, end: end))
                corner = end
            }
            return Piece(id: id, positions: mesh.positions, indices: indices, chunks: chunks)
        }

        /// The piece with pick id `id`, or nil.
        func piece(_ id: Int) -> Piece? {
            for piece in pieces where piece.id == id { return piece }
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

    /// The two-sided Möller–Trumbore distance of the ray (unit `d`) to triangle a, b, c, or nil (shared oracle).
    static func triangleEntry(_ o: Vec3, _ d: Vec3, _ a: Vec3, _ b: Vec3, _ c: Vec3) -> Double? {
        SceneTestGeometry.triangleEntry(o, d, a, b, c)
    }

    /// The nearest entry of the ray (unit `d`) into `piece`, or nil.
    static func pieceEntry(_ o: Vec3, _ d: Vec3, _ piece: Piece) -> Double? {
        var best: Double? = nil
        for chunk in piece.chunks where SceneTestGeometry.rayHitsBox(o, d, chunk.low, chunk.high) {
            var k: Int = chunk.begin
            while k + 2 < chunk.end {
                let a: Vec3 = piece.positions[Int(piece.indices[k])]
                let b: Vec3 = piece.positions[Int(piece.indices[k + 1])]
                let c: Vec3 = piece.positions[Int(piece.indices[k + 2])]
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

    /// The screen distance from `touch` to the projected triangles of `piece` and the world point of the nearest
    /// triangle point (triangles with a vertex behind the camera skipped), or nil when none projects.
    static func screenNearest(_ touch: Vec2, piece: Piece, viewProjection vp: Mat4,
                              viewport: Vec2) -> (distance: Double, point: Vec3)? {
        var projected: [Int: Vec2?] = [:]
        var best: (distance: Double, point: Vec3)? = nil
        var k: Int = 0
        while k + 2 < piece.indices.count {
            var corners: [Vec2] = []
            var positions: [Vec3] = []
            for corner in 0..<3 {
                let index: Int = Int(piece.indices[k + corner])
                if projected[index] == nil {
                    projected[index] = ScreenProjection.project(piece.positions[index], viewProjection: vp,
                                                                viewport: viewport)?.point
                }
                if let found = projected[index] ?? nil { corners.append(found) }
                positions.append(piece.positions[index])
            }
            k += 3
            guard corners.count == 3 else { continue }
            let near: (distance: Double, weights: Vec3) = closest(touch, corners[0], corners[1], corners[2])
            if let current = best, current.distance <= near.distance { continue }
            let point: Vec3 = positions[0] * near.weights.x + positions[1] * near.weights.y
                + positions[2] * near.weights.z
            best = (near.distance, point)
        }
        return best
    }

    /// The spoke whose point at `point`'s radius is nearest `point` (ties: the lower spoke), nil at the axis.
    static func nearestSpoke(_ point: Vec3) -> Int? {
        let radius: Double = (point.x * point.x + point.y * point.y).squareRoot()
        guard radius.isFinite, radius * radius >= 1e-8 else { return nil }
        var best: Int? = nil
        var bestDistance: Double = Double.infinity
        for spoke in 0..<Level.spokes {
            let p: Vec3 = direction(spokeAngle(spoke)) * radius
            let dx: Double = p.x - point.x
            let dy: Double = p.y - point.y
            let distance: Double = dx * dx + dy * dy
            if distance < bestDistance {
                best = spoke
                bestDistance = distance
            }
        }
        return best
    }

    /// The pick of piece id `id` hit at `point`.
    static func pickOf(_ id: Int, point: Vec3, level: Level, snapshot: Snapshot) -> Pick {
        if id == frameID { return .frame }
        if id == diskID { return .disk }
        if id == tubeID {
            guard let spoke = nearestSpoke(point) else { return PolarPick.none }
            return .spoke(spoke)
        }
        if id >= crestBase && id < crestBase + snapshot.rim.crests.count { return .control(.crest(id - crestBase)) }
        if id >= lensBase && id < lensBase + 10 * level.lenses.count {
            let lens: Int = (id - lensBase) / 10
            let dials: [PolarDial] = [.twist, .petals, .amplitude]
            let slot: Int = (id - lensBase) % 10
            guard slot < dials.count else { return PolarPick.none }
            return .control(.dial(PolarVariable(lens: lens, dial: dials[slot])))
        }
        if id >= gateBase && id < gateBase + level.gates.count { return .control(.gate(id - gateBase)) }
        if id >= shardBase && id < shardBase + level.shards.count { return .control(.shard(id - shardBase)) }
        return PolarPick.none
    }

    /// The ray test at `touch` (see the file header).
    static func rayTest(_ touch: Vec2, viewport: Vec2, camera: OrbitCamera, geometry: Geometry, level: Level,
                        snapshot: Snapshot) -> RayHit {
        let none: RayHit = RayHit(pick: PolarPick.none, geometric: false, id: nil, point: nil)
        let vp: Mat4 = viewProjection(camera, viewport)
        guard let inverse = vp.inverse,
              let ray = ScreenProjection.ray(through: touch, viewport: viewport, inverseViewProjection: inverse) else {
            return none
        }
        let o: Vec3 = ray.origin
        let d: Vec3 = ray.direction.normalized
        var best: (id: Int, t: Double)? = nil
        for piece in geometry.pieces {
            guard let t = pieceEntry(o, d, piece) else { continue }
            if let current = best {
                let tolerance: Double = 1e-9 * max(1, max(t, current.t))
                if t < current.t - tolerance { best = (piece.id, t) }
            } else {
                best = (piece.id, t)
            }
        }
        if let hit = best {
            let point: Vec3 = o + d * hit.t
            return RayHit(pick: pickOf(hit.id, point: point, level: level, snapshot: snapshot), geometric: true,
                          id: hit.id, point: point)
        }
        guard touch.x >= 0, touch.x <= viewport.x, touch.y >= 0, touch.y <= viewport.y else { return none }
        var fallback: (id: Int, screen: Double, point: Vec3)? = nil
        for piece in geometry.pieces where piece.fallback {
            guard let near = screenNearest(touch, piece: piece, viewProjection: vp, viewport: viewport),
                  near.distance <= touchRadius else { continue }
            if let current = fallback {
                let tolerance: Double = 1e-9 * max(1, max(near.distance, current.screen))
                if near.distance >= current.screen - tolerance { continue }
            }
            fallback = (piece.id, near.distance, near.point)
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

    /// The piece id of a named pick, or nil for "none".
    static func pieceID(_ wanted: Pick) -> Int? {
        switch wanted {
        case .control(let control):
            switch control {
            case .dial(let variable): return dialID(variable)
            case .crest(let crest): return crestBase + crest
            case .gate(let gate): return gateBase + gate
            case .shard(let shard): return shardBase + shard
            case .spoke: return tubeID
            }
        case .spoke: return tubeID
        case .disk: return diskID
        case .frame: return frameID
        case .none: return nil
        }
    }

    /// The world anchor a named piece's candidate triangles are ordered by (its face towards the viewer, +z).
    static func anchor(_ wanted: Pick, level: Level, snapshot: Snapshot) -> Vec3? {
        let radii: [Int] = snapshot.rim.radii
        switch wanted {
        case .control(let control):
            switch control {
            case .dial(let variable):
                guard variable.lens >= 0, variable.lens < snapshot.lenses.count else { return nil }
                let centre: Vec3 = hub(level, variable.lens)
                let pointer: Double = spokeAngle(snapshot.lenses[variable.lens].twist)
                switch variable.dial {
                case .twist:
                    return centre + direction(pointer) * (petalRing + 0.02) + Vec3(0, 0, 0.03)
                case .petals:
                    var best: (angle: Double, gap: Double) = (Double.pi / 2, -1)
                    for k in 0..<snapshot.lenses[variable.lens].petals {
                        let angle: Double = Double.pi / 2 + Double.pi * Double(k) / 3
                        let gap: Double = abs(remainder(angle - pointer, 2 * Double.pi))
                        if gap > best.gap { best = (angle, gap) }
                    }
                    return centre + direction(best.angle) * petalRing + Vec3(0, 0, 0.04)
                case .amplitude:
                    return centre + Vec3(0, -amplitudeTop, 0.04)
                }
            case .crest(let crest):
                guard crest >= 0, crest < snapshot.rim.crests.count else { return nil }
                let spoke: Int = snapshot.rim.crests[crest]
                return Compiler.spokePoint(spoke, radius: radii[spoke], z: beadZ + beadRadius)
            case .gate(let gate):
                guard gate >= 0, gate < level.gates.count else { return nil }
                let window: Level.Gate = level.gates[gate]
                return Compiler.spokePoint(window.spoke, radius: (window.lo + window.hi) / 2, z: postZ + postRadius)
            case .shard(let shard):
                guard shard >= 0, shard < level.shards.count else { return nil }
                let band: Level.Shard = level.shards[shard]
                let middle: Double = Double(band.lo + band.hi) / 128
                let angle: Double = 2 * Double.pi * (Double(band.sector) + 0.5) / Double(Level.spokes)
                return direction(angle) * middle + Vec3(0, 0, bandZ + 0.0005 * Double(shard) + 0.02)
            case .spoke(let spoke):
                return anchor(.spoke(spoke), level: level, snapshot: snapshot)
            }
        case .spoke(let spoke):
            guard spoke >= 0, spoke < radii.count else { return nil }
            return Compiler.spokePoint(spoke, radius: radii[spoke], z: tubeZ + tubeRadius)
        case .disk:
            return Compiler.spokePoint(3, radius: radii[3] / 2, z: 0.05)
        case .frame:
            return direction(spokeAngle(6)) * (Compiler.reach(level) + 0.35) + Vec3(0, 0, 0.02)
        case .none:
            return nil
        }
    }

    /// A screen point the ray test names `wanted` by a surface hit: the projected centroid of one of the piece's
    /// triangles, nearest the piece's anchor first, at least `edgeMargin` inside the viewport and, when `away` is
    /// given, at least its distance from its centre.
    static func partPoint(_ snapshot: Snapshot, geometry: Geometry, level: Level, wanted: Pick, camera: OrbitCamera,
                          viewport: Vec2, away: (centre: Vec2, distance: Double)? = nil) -> Vec2? {
        guard let id = pieceID(wanted), let target = anchor(wanted, level: level, snapshot: snapshot),
              let piece = geometry.piece(id) else { return nil }
        var candidates: [(distance: Double, index: Int, centroid: Vec3)] = []
        var k: Int = 0
        while k + 2 < piece.indices.count {
            let a: Vec3 = piece.positions[Int(piece.indices[k])]
            let b: Vec3 = piece.positions[Int(piece.indices[k + 1])]
            let c: Vec3 = piece.positions[Int(piece.indices[k + 2])]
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
    static func emptyPoint(_ snapshot: Snapshot, geometry: Geometry, level: Level, camera: OrbitCamera,
                           viewport: Vec2) -> Vec2? {
        let dx: Double = (viewport.x - 60) / 13
        let dy: Double = (viewport.y - 60) / 19
        for row in 0..<20 {
            for column in 0..<14 {
                let p: Vec2 = Vec2(30 + dx * Double(column), 30 + dy * Double(row))
                let hit: RayHit = rayTest(p, viewport: viewport, camera: camera, geometry: geometry, level: level,
                                          snapshot: snapshot)
                if hit.pick == PolarPick.none { return p }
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
    /// rig's tick, an accepted one reported with `accepted(_:play:snapshot:)`, a refusal with `rejected`.
    struct Rig {
        let level: Level
        var play: Play
        var cache: PolarSceneCache
        var snapshot: Snapshot
        var geometry: Geometry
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
            var cache: PolarSceneCache = PolarSceneCache(level: level)
            let snapshot: Snapshot = try cache.snapshot(setting: play.setting, tier: 0)
            self.play = play
            self.cache = cache
            self.snapshot = snapshot
            self.geometry = Geometry(snapshot: snapshot, level: level)
            self.interaction = API.interaction(level: level, snapshot: snapshot, aspect: viewport.x / viewport.y)
            self.tick = (play.tick ?? 0) + 1
        }

        var camera: OrbitCamera { API.camera(interaction) }
        var orbit: BoundedOrbit { API.orbit(interaction) }
        var selection: String { API.selection(interaction) }
        var pending: String { API.pending(interaction) }
        var preview: Setting? { API.preview(interaction, play) }
        var setting: Setting { play.setting }

        mutating func pointer(_ event: PointerEvent, viewport: Vec2) throws -> Output {
            let output: Output = API.handle(&interaction, event, viewport: viewport, snapshot: snapshot, play: play,
                                            tick: tick)
            try settle(output)
            return output
        }

        mutating func key(_ command: Key) throws -> Output {
            let output: Output = API.command(&interaction, command, play: play, snapshot: snapshot, tick: tick)
            try settle(output)
            return output
        }

        mutating func access(_ action: ControlAction, control: Int) throws -> Output {
            let output: Output = API.accessibility(&interaction, action, control: control, play: play,
                                                   snapshot: snapshot, tick: tick)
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

        /// Presses `command` until the selection reads `wanted` (at most one round of every item).
        mutating func press(_ command: Key, until wanted: String) throws -> [Output] {
            var outputs: [Output] = []
            var presses: Int = 0
            let limit: Int = 3 * level.lenses.count + snapshot.rim.crests.count + level.gates.count
                + level.shards.count + 1
            while selection != wanted && presses <= limit {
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
            if !PolarWaveglassInteractionTests.within(orbit) {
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
            case .success:
                if play.setting != snapshot.setting {
                    snapshot = try cache.snapshot(setting: play.setting, tier: 0)
                    geometry = Geometry(snapshot: snapshot, level: level)
                }
                feedback += API.accepted(interaction, action, play: play, snapshot: snapshot)
            case .failure(let rejection):
                let answer: [Feedback] = API.rejected(interaction, rejection, action: action, play: play)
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
        let side: Double = start.y < viewport.y / 2 ? 1 : -1
        _ = try rig.pointer(event(1, .began, start, &clock, gap: 1.0), viewport: viewport)
        _ = try rig.pointer(event(2, .began, start + Vec2(0, side * from), &clock), viewport: viewport)
        for i in 1...8 {
            let span: Double = from + (to - from) * Double(i) / 8
            _ = try rig.pointer(event(2, .moved, start + Vec2(0, side * span), &clock), viewport: viewport)
        }
        _ = try rig.pointer(event(2, .ended, start + Vec2(0, side * to), &clock), viewport: viewport)
        _ = try rig.pointer(event(1, .ended, start, &clock), viewport: viewport)
    }

    /// The screen point of a named piece or "empty" with the rig's camera.
    static func point(_ rig: Rig, _ name: String, viewport: Vec2) throws -> Vec2 {
        if name == "empty" {
            guard let p = emptyPoint(rig.snapshot, geometry: rig.geometry, level: rig.level, camera: rig.camera,
                                     viewport: viewport) else {
                throw FixtureError.missing("\(rig.level.id): no empty point")
            }
            return p
        }
        guard let wanted = parsePick(name),
              let p = partPoint(rig.snapshot, geometry: rig.geometry, level: rig.level, wanted: wanted,
                                camera: rig.camera, viewport: viewport) else {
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

        var sent: [String] { PolarWaveglassInteractionTests.describe(rig.sent) }
        var fingerprint: String { rig.play.fingerprint }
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
        API.pick(at: point, viewport: viewport, camera: rig.camera,
                 pickables: API.pickables(rig.snapshot, level: rig.level), level: rig.level, snapshot: rig.snapshot)
    }

    /// The location of a pointer step: a named piece, "empty" or "here", plus its offset. A named piece is also
    /// picked by the controller; a disagreement with the ray test is a failure.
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

    /// The usable ring twist of a touch-down on a turning twist dial at `location` (research D3), else nil (petals
    /// and amplitude never have one).
    static func downRing(_ at: String, location: Vec2, rig: Rig, viewport: Vec2) -> RingTwist? {
        guard let variable = parseVariable(at), variable.dial == .twist, turns(rig.level, variable) else { return nil }
        let ring: RingTwist? = API.twist(lens: variable.lens, level: rig.level, viewport: viewport, camera: rig.camera)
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
            guard let from = driver.last[id], let down = driver.down[id], let to = step.to else {
                throw FixtureError.missing("drift of pointer \(id)")
            }
            let named: Vec2 = try point(rig, to, viewport: driver.viewport)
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

    /// The expected preview of "<dial> i k": `stepped` of the shown setting (nil when it is nil).
    static func expectedPreview(_ text: String, rig: Rig) -> Setting? {
        let parts: [Substring] = text.split(separator: " ")
        guard parts.count == 3, let dial = parseDial(parts[0]), let lens = Int(parts[1]),
              let count = Int(parts[2]) else { return nil }
        return PolarWaveglassRim.stepped(rig.level, rig.setting, variable: PolarVariable(lens: lens, dial: dial),
                                         direction: count)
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
                    driver.failures.append("\(label): the preview \(shown?.line ?? "nil") is not stepped "
                                           + "\(preview) = \(expected.line)")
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
            let hit: RayHit = rayTest(at, viewport: driver.viewport, camera: rig.camera, geometry: rig.geometry,
                                      level: rig.level, snapshot: rig.snapshot)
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
        #expect(run.rig.play.moves == spec.expect.moves && end.moves == spec.expect.moves,
                "\(name): moves \(run.rig.play.moves)")
        let digest: String = PolarWaveglassReplay.digest(run.level, actions: run.setup + run.rig.sent)
        let wanted: String = PolarWaveglassReplay.digest(run.level, actions: run.setup + expected)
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

    /// The standard portrait viewport of the fixture.
    static func standardViewport() throws -> Vec2 {
        vec(try fixture.get().viewport)
    }

    /// The actions an intent gives: none for direction 0, else one step at tick 1.
    static func intentActions(_ intent: Intent) -> [String] {
        guard intent.direction != 0 else { return [] }
        return ["lens\(intent.lens).\(intent.dial) \(intent.direction > 0 ? "+1" : "-1") 1"]
    }

    /// The fixture name of an intent's dial: "<dial> i".
    static func intentPart(_ intent: Intent) -> String {
        "\(intent.dial) \(intent.lens)"
    }

    /// The spoken reading of a named item at the snapshot's setting, built independently from the spec's table; it
    /// must equal the input map's reading too.
    static func expectedReading(_ name: String, level: Level, snapshot: Snapshot) -> String {
        let setting: Setting = snapshot.setting
        if let variable = parseVariable(name) {
            let built: String = dialReading(level, variable, setting: setting)
            let shared: String = API.dialReading(variable, level: level, setting: setting)
            #expect(shared == built, "\(level.id) \(name): the reading \"\(shared)\"")
            return built
        }
        let parts: [Substring] = name.split(separator: " ")
        let index: Int = parts.count == 2 ? Int(parts[1]) ?? 0 : 0
        let built: String
        let shared: String
        switch parts.first ?? "" {
        case "crest":
            built = crestReading(level, setting: setting, crest: index)
            shared = API.crestReading(index, snapshot: snapshot, level: level)
        case "gate":
            built = gateReading(level, setting: setting, gate: index)
            shared = API.gateReading(index, snapshot: snapshot)
        case "shard":
            built = shardReading(level, setting: setting, shard: index)
            shared = API.shardReading(index, snapshot: snapshot)
        default:
            built = rimReading(level, setting: setting, spoke: index)
            shared = API.spokeText(index, snapshot: snapshot)
        }
        #expect(shared == built, "\(level.id) \(name): the reading \"\(shared)\"")
        return built
    }

    /// Every tappable item name of a snapshot: dials, crests, gates and shards.
    static func itemNames(_ level: Level, snapshot: Snapshot) -> [String] {
        var names: [String] = []
        for variable in dials(level) { names.append(API.describe(variable: variable)) }
        for crest in 0..<snapshot.rim.crests.count { names.append("crest \(crest)") }
        for gate in 0..<level.gates.count { names.append("gate \(gate)") }
        for shard in 0..<level.shards.count { names.append("shard \(shard)") }
        return names
    }

    // MARK: T-R03G0906-010 — the fixture, the settings and the 16 touch intents (US1, SC-R03G0906-001)

    @Test func fixtureIsWellFormed() throws {
        let fixture: Fixture = try Self.fixture.get()
        #expect(fixture.schema == 1)
        #expect(fixture.viewport == [390, 844])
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
                if let to = step.to { #expect(Self.parsePick(to) != nil, "\(spec.name): drift target \(to)") }
            }
            kinds[spec.kind, default: 0] += 1
            for refusal in spec.expect.refusals ?? [] {
                if let reason = refusal.split(separator: " ").first { reasons.insert(String(reason)) }
            }
            guard Self.parityKinds.contains(spec.kind) else { continue }
            guard let intent = spec.intent, let direction = intentKinds[spec.kind],
                  let dial = PolarDial(rawValue: intent.dial) else {
                Issue.record("\(spec.name): a parity transcript names its intent")
                continue
            }
            #expect(Self.transcriptLevels.contains(spec.level), "\(spec.name): a transcript level")
            parity[spec.level + " " + spec.kind, default: 0] += 1
            #expect(intent.direction == direction, "\(spec.name): the intent's direction")
            #expect(spec.expect.actions == Self.intentActions(intent), "\(spec.name): the action")
            let variable: PolarVariable = PolarVariable(lens: intent.lens, dial: dial)
            #expect(PolarWaveglassRim.stepped(level, level.startSetting, variable: variable, direction: 1) != nil,
                    "\(spec.name): the intent's dial turns at the start")
            // The dial rule of SC-001: lens 0's twist for plus, longSweep and returned on every level and for minus
            // on pw-001; a petal or amplitude dial for minus on pw-021, pw-041 and pw-081.
            if spec.kind == "minus" && spec.level != "pw-001" {
                #expect(dial != .twist, "\(spec.name): a petal or amplitude dial")
            } else {
                #expect(dial == .twist && intent.lens == 0, "\(spec.name): lens 0's twist")
            }
            #expect(spec.steps.first?.at == Self.intentPart(intent), "\(spec.name): the touch-down part")
        }
        var once: Bool = parity.count == 16
        for count in parity.values where count != 1 { once = false }
        #expect(once, "one plus, minus, long and returned sweep per level: \(parity)")
        #expect(kinds["edge"] == 4 && kinds["blocked"] == 14 && kinds["refusal"] == 9, "kinds \(kinds)")
        #expect(reasons == Self.allReasons, "every refusal reason has a transcript: \(reasons)")
    }

    /// The curriculum facts the fixture relies on (the five levels' lenses, turning dials, gates, shards, budgets)
    /// and that every part was coded (research D0).
    @Test func levelFactsMatchTheFixture() throws {
        let facts: [(String, Int, [String], Int, Int, Int)] = [
            ("pw-001", 1, ["twist 0"], 1, 0, 6),
            ("pw-021", 1, ["petals 0", "twist 0"], 3, 0, 6),
            ("pw-041", 2, ["twist 0", "petals 1", "amplitude 1"], 2, 1, 7),
            ("pw-061", 2, ["amplitude 0", "twist 0", "twist 1"], 1, 2, 8),
            ("pw-081", 4, ["twist 0", "amplitude 1", "twist 2", "petals 3"], 2, 2, 11),
        ]
        let viewport: Vec2 = try Self.standardViewport()
        for (id, lenses, turning, gates, shards, budget) in facts {
            let level: Level = try Self.level(id)
            var found: [String] = []
            for variable in Self.dials(level) where Self.turns(level, variable) {
                found.append(API.describe(variable: variable))
            }
            #expect(level.lenses.count == lenses, "\(id): lenses")
            #expect(found.sorted() == turning.sorted(), "\(id): turning dials \(found)")
            #expect(level.gates.count == gates && level.shards.count == shards && level.budget == budget,
                    "\(id): gates, shards, budget")
            let rig: Rig = try Rig(level: level, viewport: viewport)
            #expect(rig.geometry.reason == nil, "\(id): every part coded (\(rig.geometry.reason ?? ""))")
            print("PROBE level \(id) crests \(rig.snapshot.rim.crests) judgement \(rig.snapshot.judgement)")
        }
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
        #expect(intents == 16, "the 16 touch intents of SC-R03G0906-001")
        #expect(edges == 4, "the edge transcripts")
    }

    /// Research D3: on pw-001 at 390 × 844 a counter-clockwise turn round lens 0's hub as seen by the viewer sends
    /// +1, a clockwise one −1; the shared ring equals the independent one (axis +z seen from the front: sense +1).
    /// The portrait authored view frames the iris by aspect, so the hub ring there is below the touch radius (the
    /// research D0 table measured the compiler's still camera); the player first pinches in (at most four spreads on
    /// empty space, which never act) until the ring is usable.
    @Test func counterClockwiseRoundTheHubIsPlusOneOnPw001() throws {
        let viewport: Vec2 = Vec2(390, 844)
        let level: Level = try Self.level("pw-001")
        for turn in [-Double.pi / 2, Double.pi / 2] {
            var rig: Rig = try Rig(level: level, viewport: viewport)
            let authored: RingTwist? = RingTwist(centre: Self.hub(level, 0), axis: Vec3(0, 0, 1),
                                                 radius: Self.pointerLength, camera: rig.camera, viewport: viewport,
                                                 minimumExtent: 0)
            var clock: Clock = Clock()
            var spreads: Int = 0
            while API.twist(lens: 0, level: level, viewport: viewport, camera: rig.camera) == nil && spreads < 4 {
                let start: Vec2 = try Self.point(rig, "empty", viewport: viewport)
                try Self.pinch(&rig, at: start, from: 40, to: 200, viewport: viewport, clock: &clock)
                spreads += 1
            }
            print("PROBE ring-authored pw-001 extent \(authored?.extent ?? 0) spreads \(spreads)")
            #expect(rig.sent.isEmpty && rig.selection == "none", "the pinches never act or select")
            let shared: RingTwist? = API.twist(lens: 0, level: level, viewport: viewport, camera: rig.camera)
            let independent: RingTwist? = Self.independentRing(level, lens: 0, camera: rig.camera, viewport: viewport)
            #expect(Self.sameRing(shared, independent), "the shared ring equals the independent ring")
            guard let ring = independent else {
                Issue.record("pw-001 lens 0: no usable hub ring after \(spreads) spreads")
                return
            }
            #expect(ring.sense == 1, "axis +z seen from the front")
            let away: (centre: Vec2, distance: Double) = (ring.centre, Self.touchRadius + 4)
            let wanted: Pick = .control(.dial(PolarVariable(lens: 0, dial: .twist)))
            guard let start = Self.partPoint(rig.snapshot, geometry: rig.geometry, level: level, wanted: wanted,
                                             camera: rig.camera, viewport: viewport, away: away) else {
                Issue.record("pw-001 twist 0: no visible point outside the hub's touch radius")
                return
            }
            let points: [Vec2] = Self.arcPoints(from: start, centre: ring.centre, turn: turn, moves: 24)
            var travel: Double = 0
            var previous: Vec2 = start
            for p in points {
                travel += ring.travel(at: previous, delta: p - previous)
                previous = p
            }
            // A negative turn is anticlockwise on the y-down screen: counter-clockwise as seen by the viewer.
            let sign: Int = turn < 0 ? 1 : -1
            #expect(travel * Double(sign) >= Self.stepTravel / 2, "the arc passes half a step: \(travel)")
            _ = try Self.stroke(&rig, from: start, through: points, viewport: viewport, clock: &clock)
            #expect(Self.describe(rig.sent) == ["lens0.twist \(sign > 0 ? "+1" : "-1") 1"],
                    "counter-clockwise is +1: \(Self.describe(rig.sent))")
            print("PROBE ring-turn pw-001 \(sign) travel \(travel) extent \(ring.extent)")
        }
    }

    /// Research D3: on pw-081 lens 0's hub ring is below the touch radius at the authored view (no ring twist), so a
    /// sweep to the right sends +1 and to the left −1 (the shared screen +x fallback).
    @Test func rightSweepIsPlusOneOnPw081() throws {
        let viewport: Vec2 = try Self.standardViewport()
        let level: Level = try Self.level("pw-081")
        for direction in [1, -1] {
            var rig: Rig = try Rig(level: level, viewport: viewport)
            #expect(API.twist(lens: 0, level: level, viewport: viewport, camera: rig.camera) == nil,
                    "pw-081 lens 0: the ring is below the touch radius")
            let start: Vec2 = try Self.point(rig, "twist 0", viewport: viewport)
            let points: [Vec2] = Self.sweepPoints(from: start, direction: direction, points: 30, ring: nil)
            var clock: Clock = Clock()
            _ = try Self.stroke(&rig, from: start, through: points, viewport: viewport, clock: &clock)
            #expect(Self.describe(rig.sent) == ["lens0.twist \(direction > 0 ? "+1" : "-1") 1"],
                    "right is +1: \(Self.describe(rig.sent))")
        }
    }

    /// Research D3: the twist ring of every lens of the five levels at the authored view equals the shared
    /// `RingTwist` built from the explicit initializer (centre the hub, axis +z, radius 0.28).
    @Test func twistRingMatchesIndependentRing() throws {
        let viewport: Vec2 = try Self.standardViewport()
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            for lens in 0..<level.lenses.count {
                let shared: RingTwist? = API.twist(lens: lens, level: level, viewport: viewport, camera: rig.camera)
                let independent: RingTwist? = Self.independentRing(level, lens: lens, camera: rig.camera,
                                                                   viewport: viewport)
                #expect(Self.sameRing(shared, independent), "\(id) lens \(lens): the same ring")
                print("PROBE twist-ring \(id) lens \(lens) "
                      + (shared == nil ? "nil" : "extent \(shared?.extent ?? 0)"))
            }
        }
    }

    /// Research D4 (fail closed): `commitAction` sends one step for ±1 on a steppable dial and nothing for a count
    /// beyond ±1 on a dial of three or more places, a count of 0, a fixed dial or a lens the level does not have.
    @Test func commitActionSendsOneStepOrNothing() throws {
        let one: Level = try Self.level("pw-001")
        let two: Level = try Self.level("pw-021")
        let four: Level = try Self.level("pw-041")
        let eight: Level = try Self.level("pw-081")
        let twist0: PolarVariable = PolarVariable(lens: 0, dial: .twist)
        let cases: [(Level, PolarVariable, Int, Action?)] = [
            (one, twist0, 1, .step(control: "lens0.twist", direction: 1, tick: 7)),
            (one, twist0, -1, .step(control: "lens0.twist", direction: -1, tick: 7)),
            (one, twist0, 0, nil), (one, twist0, 2, nil), (one, twist0, -3, nil),
            (one, PolarVariable(lens: 0, dial: .petals), 1, nil),
            (one, PolarVariable(lens: 0, dial: .amplitude), -1, nil),
            (one, PolarVariable(lens: 1, dial: .twist), 1, nil),
            (two, PolarVariable(lens: 0, dial: .petals), -1, .step(control: "lens0.petals", direction: -1, tick: 7)),
            (two, PolarVariable(lens: 0, dial: .petals), 2, nil),
            (four, PolarVariable(lens: 1, dial: .twist), 1, nil),
            (four, PolarVariable(lens: 1, dial: .amplitude), -1,
             .step(control: "lens1.amplitude", direction: -1, tick: 7)),
            (eight, PolarVariable(lens: 1, dial: .amplitude), -1,
             .step(control: "lens1.amplitude", direction: -1, tick: 7)),
            (eight, PolarVariable(lens: 1, dial: .amplitude), 2, nil),
            (eight, PolarVariable(lens: 3, dial: .twist), 1, nil),
        ]
        for (level, variable, count, wanted) in cases {
            let found: Action? = API.commitAction(variable, count: count, level: level, setting: level.startSetting,
                                                  tick: 7)
            #expect(found == wanted, "\(level.id) \(variable.controlID) count \(count): \(String(describing: found))")
        }
    }

    // MARK: T-R03G0906-012 — fixed dials answer instead of moving (US2)

    /// The 14 blocked transcripts (every fixed dial of pw-001, pw-021, pw-041 and pw-081): lockDial and the text
    /// once, the camera orbits, nothing sent, the fingerprint unchanged; then a tap on each of them selects and reads
    /// it, with no cue and no action.
    @Test func fixedDialsAnswerAndOrbit() throws {
        let fixture: Fixture = try Self.fixture.get()
        var wanted: Set<String> = []
        for id in Self.transcriptLevels {
            let level: Level = try Self.level(id)
            for variable in Self.dials(level) where !Self.turns(level, variable) {
                wanted.insert("\(id) \(API.describe(variable: variable))")
            }
        }
        var covered: Set<String> = []
        var blocked: Int = 0
        for spec in fixture.transcripts where spec.kind == "blocked" {
            let run: Run = try Self.run(spec, fixture: fixture)
            try Self.checkCommon(spec, run)
            #expect(run.rig.refusals.isEmpty && run.rig.sent.isEmpty, "\(spec.name): nothing sent")
            let setup: (fingerprint: String, moves: Int) = Self.expectedEnd(run.level, run.setup)
            #expect(run.fingerprint == setup.fingerprint, "\(spec.name): the fingerprint is unchanged")
            if let at = spec.steps.first?.at, let variable = Self.parseVariable(at) {
                covered.insert(spec.level + " " + at)
                #expect(spec.expect.spoken == [Self.fixedText(variable)], "\(spec.name): the fixed text")
                #expect(API.blockedText(variable) == Self.fixedText(variable), "\(spec.name): blockedText")
            }
            blocked += 1
        }
        #expect(blocked == 14, "the blocked transcripts")
        #expect(covered == wanted, "every fixed dial of T-012: \(covered.sorted())")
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
            let reading: String = Self.expectedReading(part, level: level, snapshot: rig.snapshot)
            #expect(Self.heard(outputs) == [reading] && reading.hasSuffix("fixed"), "\(name): \(Self.heard(outputs))")
            #expect(Self.cues(outputs).isEmpty && rig.sent.isEmpty, "\(name): no cue, no action")
        }
    }

    /// FR-R03G0906-007, 009: a fixed dial reached by a key press and by an accessibility adjustment gives the cue and
    /// the text and sends nothing.
    @Test func fixedDialsByKeyAndAdjustment() throws {
        let viewport: Vec2 = try Self.standardViewport()
        let level: Level = try Self.level("pw-041")
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let before: String = rig.play.fingerprint
        _ = try rig.press(API.nextDial, until: "twist 1")
        let key: Output = try rig.key(API.stepPlus)
        let twist1: PolarVariable = PolarVariable(lens: 1, dial: .twist)
        #expect(Self.visibleCues(API.feedback(key)) == ["lockDial"], "→ on a fixed twist: lockDial")
        #expect(Self.spoken(API.feedback(key)) == [Self.fixedText(twist1)], "→ on a fixed twist: the text")
        let petals0: PolarVariable = PolarVariable(lens: 0, dial: .petals)
        let adjust: Output = try rig.access(.decrement, control: Self.dialID(petals0))
        #expect(Self.visibleCues(API.feedback(adjust)) == ["lockDial"], "decrement on fixed petals: lockDial")
        #expect(Self.spoken(API.feedback(adjust)) == [Self.fixedText(petals0)], "decrement on fixed petals: the text")
        let amplitude0: PolarVariable = PolarVariable(lens: 0, dial: .amplitude)
        let raise: Output = try rig.access(.increment, control: Self.dialID(amplitude0))
        #expect(Self.spoken(API.feedback(raise)) == [Self.fixedText(amplitude0)], "increment on a fixed amplitude")
        #expect(rig.sent.isEmpty && rig.play.fingerprint == before, "nothing sent")
    }

    // MARK: T-R03G0906-014 — picking (US3, SC-R03G0906-002)

    @Test func pickablesCoverEveryPiece() throws {
        let viewport: Vec2 = try Self.standardViewport()
        #expect(API.ids == [Self.frameID, Self.diskID, Self.tubeID, Self.crestBase, Self.lensBase, Self.gateBase,
                            Self.shardBase], "research D2 ids")
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            var wanted: [Int] = [Self.frameID, Self.diskID, Self.tubeID]
            for crest in 0..<rig.snapshot.rim.crests.count { wanted.append(Self.crestBase + crest) }
            for variable in Self.dials(level) { wanted.append(Self.dialID(variable)) }
            for gate in 0..<level.gates.count { wanted.append(Self.gateBase + gate) }
            for shard in 0..<level.shards.count { wanted.append(Self.shardBase + shard) }
            var found: [Int] = []
            for pickable in API.pickables(rig.snapshot, level: level) { found.append(pickable.id) }
            var mine: [Int] = []
            for piece in rig.geometry.pieces { mine.append(piece.id) }
            #expect(found.sorted() == wanted.sorted(), "\(id): pickable ids \(found)")
            #expect(mine == wanted.sorted(), "\(id): the oracle's pieces \(mine)")
            #expect(found.count <= 33, "\(id): at most 33 pickables (research D0)")
            var elements: [Int] = []
            for pickable in API.elementPickables(rig.snapshot, level: level) { elements.append(pickable.id) }
            var elementWanted: [Int] = []
            for id in wanted where id != Self.frameID && id != Self.diskID && id != Self.tubeID {
                elementWanted.append(id)
            }
            #expect(elements.sorted() == elementWanted.sorted(), "\(id): element pickables \(elements)")
        }
    }

    /// Research D1: the flow target of every pick (the tube is selectable as its spoke: a tap reads it).
    @Test func targetsOfEveryPick() throws {
        let viewport: Vec2 = try Self.standardViewport()
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            let start: Setting = level.startSetting
            let snapshot: Snapshot = rig.snapshot
            for variable in Self.dials(level) {
                let limit: Int = Self.turns(level, variable) ? 1 : 0
                let name: String = API.describe(variable: variable)
                #expect(API.target(.control(.dial(variable)), level: level, setting: start, snapshot: snapshot)
                        == "control dial \(name) limit \(limit)", "\(id) \(name)")
            }
            for crest in 0..<snapshot.rim.crests.count {
                #expect(API.target(.control(.crest(crest)), level: level, setting: start, snapshot: snapshot)
                        == "selectable crest \(crest)", "\(id) crest \(crest)")
            }
            for gate in 0..<level.gates.count {
                #expect(API.target(.control(.gate(gate)), level: level, setting: start, snapshot: snapshot)
                        == "selectable gate \(gate)", "\(id) gate \(gate)")
            }
            for shard in 0..<level.shards.count {
                #expect(API.target(.control(.shard(shard)), level: level, setting: start, snapshot: snapshot)
                        == "selectable shard \(shard)", "\(id) shard \(shard)")
            }
            #expect(API.target(.spoke(5), level: level, setting: start, snapshot: snapshot) == "selectable spoke 5",
                    "\(id) spoke")
            #expect(API.target(.disk, level: level, setting: start, snapshot: snapshot) == "blocker", "\(id) disk")
            #expect(API.target(.frame, level: level, setting: start, snapshot: snapshot) == "blocker", "\(id) frame")
            #expect(API.target(PolarPick.none, level: level, setting: start, snapshot: snapshot) == "empty",
                    "\(id) none")
        }
    }

    /// Research D2: the tube's spoke rule against the independent nearest-spoke rule on a grid of points around the
    /// rim, at the spoke midpoints (ties to the lower spoke), at the axis and for non-finite points.
    @Test func spokeSplitFollowsTheIndependentRule() {
        var checked: Int = 0
        for step in 0..<480 {
            let angle: Double = 2 * Double.pi * Double(step) / 480
            for radius in [0.4, 1.3, 2.7] {
                let point: Vec3 = Vec3(radius * cos(angle), radius * sin(angle), 0.05)
                #expect(API.spoke(nearest: point) == Self.nearestSpoke(point), "spoke at \(point)")
                checked += 1
            }
        }
        #expect(API.spoke(nearest: Vec3(0, 0, 0.05)) == nil, "the axis has no spoke")
        #expect(API.spoke(nearest: Vec3(Double.nan, 1, 0)) == nil, "a non-finite point has no spoke")
        #expect(API.spoke(nearest: Vec3(1, 0, 0)) == 0 && API.spoke(nearest: Vec3(0, 1, 0)) == 6, "spokes 0 and 6")
        #expect(API.spoke(nearest: Vec3(-1, -1e-12, 0)) == 12, "spoke 12")
        print("PROBE spoke-split \(checked) points")
    }

    @Test func pickingAgreesWithTheRayTest() throws {
        let viewport: Vec2 = try Self.standardViewport()
        for id in Self.pickingLevels {
            let rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            let camera: OrbitCamera = rig.camera
            var agree: Int = 0
            var mismatches: [String] = []
            var acted: [String] = []
            var kinds: [String: Int] = [:]
            let points: [Vec2] = Self.lattice(rig.snapshot, camera: camera, viewport: viewport)
            for index in 0..<points.count {
                let point: Vec2 = points[index]
                let expected: Pick = Self.rayTest(point, viewport: viewport, camera: camera, geometry: rig.geometry,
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

    /// Counterexample 1: a touch on a held crest bead standing on its gate post reads the crest, not the gate.
    /// Searched over the five fixture levels at their target settings (every gate holds there), in level order.
    @Test func crestOnItsGatePostReadsTheCrest() throws {
        let viewport: Vec2 = try Self.standardViewport()
        var found: (level: String, setup: [Action], point: Vec2, crest: Int, gate: Int)? = nil
        for id in Self.readingLevels where found == nil {
            let entry: Entry = try Self.entry(id)
            let setup: [Action] = Self.witnessActions(entry)
            let rig: Rig = try Rig(level: entry.level, setup: setup, viewport: viewport)
            let camera: OrbitCamera = rig.camera
            guard let inverse = Self.viewProjection(camera, viewport).inverse else { continue }
            for crest in 0..<rig.snapshot.rim.crests.count where found == nil {
                let spoke: Int = rig.snapshot.rim.crests[crest]
                guard let gate = entry.level.gates.firstIndex(where: { (g: Level.Gate) -> Bool in g.spoke == spoke }),
                      rig.snapshot.gates[gate].holds,
                      let bead = rig.geometry.piece(Self.crestBase + crest),
                      let post = rig.geometry.piece(Self.gateBase + gate) else { continue }
                var k: Int = 0
                while k + 2 < bead.indices.count && found == nil {
                    let a: Vec3 = bead.positions[Int(bead.indices[k])]
                    let b: Vec3 = bead.positions[Int(bead.indices[k + 1])]
                    let c: Vec3 = bead.positions[Int(bead.indices[k + 2])]
                    k += 3
                    guard let p = Self.screen((a + b + c) / 3, camera, viewport),
                          Self.inside(p, viewport, margin: Self.edgeMargin),
                          let ray = ScreenProjection.ray(through: p, viewport: viewport,
                                                         inverseViewProjection: inverse) else { continue }
                    let hit: RayHit = Self.rayTest(p, viewport: viewport, camera: camera, geometry: rig.geometry,
                                                   level: rig.level, snapshot: rig.snapshot)
                    guard hit.geometric, hit.pick == .control(.crest(crest)),
                          Self.pieceEntry(ray.origin, ray.direction.normalized, post) != nil else { continue }
                    found = (id, setup, p, crest, gate)
                }
            }
        }
        guard let witness = found else {
            Issue.record("no point where a held crest bead lies in front of its gate post")
            return
        }
        let level: Level = try Self.level(witness.level)
        var rig: Rig = try Rig(level: level, setup: witness.setup, viewport: viewport)
        #expect(Self.picked(rig, at: witness.point, viewport: viewport) == .control(.crest(witness.crest)),
                "the bead in front is picked")
        var clock: Clock = Clock()
        let outputs: [Output] = try Self.tap(&rig, at: witness.point, viewport: viewport, clock: &clock)
        let reading: String = Self.expectedReading("crest \(witness.crest)", level: level, snapshot: rig.snapshot)
        #expect(Self.heard(outputs) == [reading], "the tap reads the crest only: \(Self.heard(outputs))")
        #expect(reading.contains("held by gate \(witness.gate + 1)"), "the crest is held: \(reading)")
        #expect(rig.selection == "crest \(witness.crest)" && rig.sent.isEmpty, "selected, nothing sent")
        print("PROBE crest-on-post \(witness.level) crest \(witness.crest) gate \(witness.gate) "
              + Self.text(witness.point))
    }

    /// A tap on the rim tube reads the spoke nearest its hit (`spokeText`) and keeps the selection; the controller's
    /// pick names the same spoke as the ray test.
    @Test func tubeTapReadsTheNearestSpoke() throws {
        let viewport: Vec2 = try Self.standardViewport()
        var read: Int = 0
        for id in Self.pickingLevels {
            let level: Level = try Self.level(id)
            var rig: Rig = try Rig(level: level, viewport: viewport)
            _ = try rig.key(API.nextDial)
            let selected: String = rig.selection
            #expect(selected != "none", "\(id): Tab selects a dial")
            for spoke in [3, 9, 15, 21] {
                guard let at = Self.partPoint(rig.snapshot, geometry: rig.geometry, level: level,
                                              wanted: .spoke(spoke), camera: rig.camera, viewport: viewport) else {
                    print("PROBE tube \(id) spoke \(spoke) covered")
                    continue
                }
                #expect(Self.picked(rig, at: at, viewport: viewport) == .spoke(spoke), "\(id) spoke \(spoke): picked")
                var clock: Clock = Clock()
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                let reading: String = Self.expectedReading("spoke \(spoke)", level: level, snapshot: rig.snapshot)
                #expect(Self.heard(outputs) == [reading], "\(id) spoke \(spoke): \(Self.heard(outputs))")
                #expect(rig.selection == selected, "\(id) spoke \(spoke): the selection is kept")
                read += 1
            }
            #expect(rig.sent.isEmpty, "\(id): nothing sent")
        }
        #expect(read > 0, "at least one tube tap")
    }

    // MARK: T-R03G0906-015 — readings and the camera (US3, SC-R03G0906-003, 004)

    /// FR-R03G0906-004 on every dial, crest, gate and shard of the five levels at the start and the target settings:
    /// the input map's readings equal the spec's, the element values end their readings, and every crest's, gate's
    /// and shard's state word equals the snapshot record, the drawn `WaveglassStateUniforms` and the judgement.
    @Test func readingsAgreeWithTheJudgement() throws {
        for id in Self.readingLevels {
            let entry: Entry = try Self.entry(id)
            let level: Level = entry.level
            let target: Play = Self.played(level, Self.witnessActions(entry))
            #expect(target.setting == entry.target, "\(id): the witness reaches the target")
            for play in [Self.played(level, []), target] {
                let setting: Setting = play.setting
                let snapshot: Snapshot = try Compiler.compile(level, setting: setting, tier: 0)
                let uniforms: WaveglassStateUniforms = WaveglassStateUniforms(snapshot: snapshot, level: level)
                let readout: PolarReadout = PolarWaveglassRim.readout(level, setting)
                let judgement: PolarJudgement = PolarWaveglassRim.judge(level, setting)
                let tag: String = "\(id) \(setting.line)"
                #expect(snapshot.rim.crests == readout.crests && snapshot.rim.radii == readout.radii,
                        "\(tag): the rim record")
                var values: [Int: String] = [:]
                var labels: [Int: String] = [:]
                for control in API.controls(level: level, play: play, snapshot: snapshot) {
                    values[control.id] = control.value
                    labels[control.id] = control.label
                }
                for variable in Self.dials(level) {
                    let name: String = API.describe(variable: variable)
                    let reading: String = Self.expectedReading(name, level: level, snapshot: snapshot)
                    let value: String = values[Self.dialID(variable)] ?? ""
                    #expect(!value.isEmpty && reading.hasSuffix(value), "\(tag) \(name): the element value")
                    #expect(value == API.dialValue(variable, level: level, setting: setting), "\(tag) \(name): value")
                    #expect(labels[Self.dialID(variable)] == API.dialLabel(variable)
                            && reading.hasPrefix(API.dialLabel(variable)), "\(tag) \(name): the label")
                }
                for crest in 0..<snapshot.rim.crests.count {
                    let reading: String = Self.expectedReading("crest \(crest)", level: level, snapshot: snapshot)
                    let state: (state: Int, gate: Int?) = Self.crestState(level, setting: setting,
                                                                          crest: readout.crests[crest])
                    #expect(Int(uniforms.beads[crest]) == state.state, "\(tag) crest \(crest): the drawn bead")
                    let words: [String] = ["held by", "misplaced", "stray"]
                    #expect(reading.contains(words[state.state]), "\(tag) crest \(crest): the state word")
                    if case .strayCrest(let spoke, _) = judgement, spoke == readout.crests[crest] {
                        #expect(state.state == 2, "\(tag) crest \(crest): stray as judged")
                    }
                    if judgement == .solved { #expect(state.state == 0, "\(tag) crest \(crest): held when solved") }
                    let value: String = values[Self.crestBase + crest] ?? ""
                    #expect(!value.isEmpty && reading.hasSuffix(value), "\(tag) crest \(crest): the element value")
                    #expect(value == API.crestValue(crest, snapshot: snapshot, level: level), "\(tag) crest value")
                    #expect(labels[Self.crestBase + crest] == "Crest at spoke \(readout.crests[crest])",
                            "\(tag) crest \(crest): the label")
                }
                for gate in 0..<level.gates.count {
                    let reading: String = Self.expectedReading("gate \(gate)", level: level, snapshot: snapshot)
                    let record: PolarGateRecord = snapshot.gates[gate]
                    #expect((uniforms.gates[gate] == 1) == record.holds, "\(tag) gate \(gate): the drawn flag")
                    #expect(reading.contains("holds") == record.holds, "\(tag) gate \(gate): the state word")
                    #expect(reading.contains("no crest here") == !record.crest, "\(tag) gate \(gate): no crest")
                    switch judgement {
                    case .gateMissed(let missed) where missed == gate:
                        #expect(!record.crest, "\(tag) gate \(gate): missed as judged")
                    case .crestOutsideWindow(let outside, _) where outside == gate:
                        #expect(reading.hasSuffix("is outside"), "\(tag) gate \(gate): outside as judged")
                    case .solved:
                        #expect(record.holds, "\(tag) gate \(gate): holds when solved")
                    default:
                        break
                    }
                    let value: String = values[Self.gateBase + gate] ?? ""
                    #expect(!value.isEmpty && reading.hasSuffix(value), "\(tag) gate \(gate): the element value")
                    #expect(value == API.gateValue(gate, snapshot: snapshot), "\(tag) gate value")
                    #expect(labels[Self.gateBase + gate] == "Gate \(gate + 1)", "\(tag) gate \(gate): the label")
                }
                for shard in 0..<level.shards.count {
                    let reading: String = Self.expectedReading("shard \(shard)", level: level, snapshot: snapshot)
                    let record: PolarShardRecord = snapshot.shards[shard]
                    let band: Level.Shard = level.shards[shard]
                    let crossed: Bool = Self.meets(readout.sweeps[shard], lo: band.lo, hi: band.hi)
                    #expect(record.crossed == crossed, "\(tag) shard \(shard): the record")
                    #expect((uniforms.shards[shard] == 1) == crossed, "\(tag) shard \(shard): the drawn flag")
                    #expect(reading.hasSuffix("clear") == !crossed, "\(tag) shard \(shard): the state word")
                    if case .shardCrossed(let judged, _, _) = judgement, judged == shard {
                        #expect(crossed, "\(tag) shard \(shard): crossed as judged")
                    }
                    let value: String = values[Self.shardBase + shard] ?? ""
                    #expect(!value.isEmpty && reading.hasSuffix(value), "\(tag) shard \(shard): the element value")
                    #expect(value == API.shardValue(shard, snapshot: snapshot), "\(tag) shard value")
                    #expect(labels[Self.shardBase + shard] == "Shard \(shard + 1)", "\(tag) shard \(shard): label")
                }
                for spoke in [0, 7, 23] {
                    _ = Self.expectedReading("spoke \(spoke)", level: level, snapshot: snapshot)
                }
            }
        }
    }

    /// A tap on every dial, crest, gate and shard of the five levels selects it and reads it, with no action and no
    /// cue. Dials must be tappable at the authored view; a covered crest, gate or shard is reported (spec: hidden
    /// parts give hidden elements; keyboard and VoiceOver reach it).
    @Test func tapsSelectAndRead() throws {
        let viewport: Vec2 = try Self.standardViewport()
        var taps: Int = 0
        var covered: [String] = []
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let base: Rig = try Rig(level: level, viewport: viewport)
            for name in Self.itemNames(level, snapshot: base.snapshot) {
                var rig: Rig = base
                var clock: Clock = Clock()
                guard let wanted = Self.parsePick(name),
                      let at = Self.partPoint(rig.snapshot, geometry: rig.geometry, level: level, wanted: wanted,
                                              camera: rig.camera, viewport: viewport) else {
                    if Self.parseVariable(name) != nil {
                        Issue.record("\(id) \(name): not tappable at the authored view")
                    }
                    covered.append("\(id) \(name)")
                    continue
                }
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                #expect(rig.selection == name, "\(id): the tap selects \(name), got \(rig.selection)")
                let reading: String = Self.expectedReading(name, level: level, snapshot: rig.snapshot)
                #expect(Self.heard(outputs) == [reading], "\(id) \(name): \(Self.heard(outputs))")
                #expect(rig.sent.isEmpty && Self.cues(outputs).isEmpty, "\(id) \(name): no action, no cue")
                taps += 1
            }
        }
        print("PROBE taps \(taps) covered \(covered)")
    }

    /// A tap on the disk or the frame says nothing and keeps the selection; a tap on empty space clears it.
    @Test func diskFrameAndEmptyTaps() throws {
        let viewport: Vec2 = try Self.standardViewport()
        for id in ["pw-021", "pw-081"] {
            let level: Level = try Self.level(id)
            var rig: Rig = try Rig(level: level, viewport: viewport)
            var clock: Clock = Clock()
            _ = try rig.key(API.nextDial)
            let selected: String = rig.selection
            #expect(selected == "petals 0", "\(id): Tab selects lens 1's petals first")
            for name in ["disk", "frame"] {
                let at: Vec2 = try Self.point(rig, name, viewport: viewport)
                let outputs: [Output] = try Self.tap(&rig, at: at, viewport: viewport, clock: &clock)
                #expect(Self.heard(outputs).isEmpty && Self.cues(outputs).isEmpty, "\(id): the \(name) tap is silent")
                #expect(rig.selection == selected, "\(id): the \(name) tap keeps the selection")
            }
            let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
            _ = try Self.tap(&rig, at: empty, viewport: viewport, clock: &clock)
            #expect(rig.selection == "none", "\(id): a tap on empty space clears the selection")
            #expect(rig.sent.isEmpty, "\(id): nothing sent")
        }
    }

    @Test func cameraStaysWithinLimits() throws {
        let viewport: Vec2 = try Self.standardViewport()
        for id in Self.transcriptLevels {
            var rig: Rig = try Rig(level: try Self.level(id), viewport: viewport)
            let before: String = rig.play.fingerprint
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
            #expect(rig.sent.isEmpty && rig.play.fingerprint == before, "\(id): the camera never acts")
        }
    }

    /// A double tap on empty space, the 0 key and the container's reset view return exactly to
    /// `SphereFraming.authoredCamera(centre:radius:aspect:)` of the snapshot bounds at the viewport's aspect,
    /// portrait and landscape (through `reframe(viewport:)`).
    @Test func resetReturnsTheAuthoredView() throws {
        let portrait: Vec2 = try Self.standardViewport()
        let landscape: Vec2 = Vec2(portrait.y, portrait.x)
        for viewport in [portrait, landscape] {
            for id in ["pw-021", "pw-081"] {
                var rig: Rig = try Rig(level: try Self.level(id), viewport: portrait)
                API.reframe(&rig.interaction, viewport: viewport)
                let before: String = rig.play.fingerprint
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
                #expect(rig.sent.isEmpty && rig.play.fingerprint == before, "\(id): no action")
            }
        }
    }

    /// At rest the controller's camera is the compiler's still camera (landscape) and the aspect-framed authored
    /// camera (portrait).
    @Test func authoredOrbitCameraEqualsStillCamera() throws {
        let portrait: Vec2 = try Self.standardViewport()
        let landscape: Vec2 = Vec2(portrait.y, portrait.x)
        for id in Self.readingLevels {
            let wide: Rig = try Rig(level: try Self.level(id), viewport: landscape)
            #expect(!wide.orbit.isMoved, "\(id): starts at the authored view")
            #expect(Self.sameView(wide.camera, Compiler.camera(wide.snapshot)), "\(id): the compiler's camera")
            let tall: Rig = try Rig(level: try Self.level(id), viewport: portrait)
            let authored: OrbitCamera = SphereFraming.authoredCamera(centre: tall.snapshot.boundsCentre,
                                                                     radius: tall.snapshot.boundsRadius,
                                                                     aspect: portrait.x / portrait.y)
            #expect(Self.sameView(tall.camera, authored), "\(id): the portrait authored view")
        }
    }

    // MARK: T-R03G0906-017 — keyboard and accessibility (US4, SC-R03G0906-004)

    /// The keyboard (Tab to the dial, then the arrow of the intent; Escape for a sweep returned to 0) or
    /// accessibility (increment or decrement on the dial's element; activate for a sweep returned to 0) transcript of
    /// a parity intent.
    static func nonTouch(_ spec: Spec, keyboard: Bool, viewport: Vec2) throws -> Rig {
        guard let intent = spec.intent, let dial = PolarDial(rawValue: intent.dial) else {
            throw FixtureError.missing("\(spec.name): no intent")
        }
        var rig: Rig = try Rig(level: try Self.level(spec.level), setup: try parseActions(spec.setup ?? []),
                               viewport: viewport)
        let element: Int = dialID(PolarVariable(lens: intent.lens, dial: dial))
        let part: String = intentPart(intent)
        if keyboard {
            _ = try rig.press(API.nextDial, until: part)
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
                let same: Bool = sent == touch.sent && rig.play.moves == touch.rig.play.moves
                    && rig.play.fingerprint == touch.fingerprint
                #expect(sent == touch.sent, "\(name): \(sent)")
                #expect(rig.play.moves == touch.rig.play.moves, "\(name): moves")
                #expect(rig.play.fingerprint == touch.fingerprint, "\(name): fingerprint")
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
        let inputs: [String] = ["\t", "\t", "c", "c", "g", "g", "s", "s", SceneKeyInput.rightArrow,
                                SceneKeyInput.leftArrow, SceneKeyInput.escape, "z", "z", "r", " ", "0"]
        let modifiers: [SceneKeyModifiers] = [none, [.shift], none, [.shift], none, [.shift], none, [.shift], none,
                                              none, none, [.command], [.shift, .command], [.command], none, none]
        let wanted: [Key] = [API.nextDial, API.previousDial, API.nextCrest, API.previousCrest, API.nextGate,
                             API.previousGate, API.nextShard, API.previousShard, API.stepPlus, API.stepMinus,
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

    /// FR-R03G0906-007 on pw-081 (4 lenses, 2 gates, 2 shards): with nothing selected Tab starts at lens 1's petals
    /// and runs petals, amplitude, twist per lens, wrapping; ⇧Tab starts at the last lens's twist; C, G and S at the
    /// first crest, gate and shard, their Shift forms at the last; every selection reads its item; arrows with no
    /// dial selected (nothing, or a crest) say "Select a dial first" and send nothing.
    @Test func noSelectionKeyStarts() throws {
        let viewport: Vec2 = try Self.standardViewport()
        let level: Level = try Self.level("pw-081")
        let base: Rig = try Rig(level: level, viewport: viewport)
        let snapshot: Snapshot = base.snapshot
        let order: [PolarVariable] = Self.dials(level)
        var tab: Rig = base
        var seen: [String] = []
        for _ in 0...order.count {
            let output: Output = try tab.key(API.nextDial)
            seen.append(tab.selection)
            if let variable = Self.parseVariable(tab.selection) {
                let reading: String = Self.dialReading(level, variable, setting: level.startSetting)
                #expect(Self.spoken(API.feedback(output)) == [reading], "Tab reads \(tab.selection)")
            }
        }
        var wantedOrder: [String] = []
        for variable in order { wantedOrder.append(API.describe(variable: variable)) }
        wantedOrder.append(API.describe(variable: order[0]))
        #expect(seen == wantedOrder, "Tab from nothing, then wrapping: \(seen)")
        var starts: [(Key, String)] = [(API.previousDial, API.describe(variable: order[order.count - 1]))]
        let crests: Int = snapshot.rim.crests.count
        if crests > 0 { starts += [(API.nextCrest, "crest 0"), (API.previousCrest, "crest \(crests - 1)")] }
        starts += [(API.nextGate, "gate 0"), (API.previousGate, "gate \(level.gates.count - 1)"),
                   (API.nextShard, "shard 0"), (API.previousShard, "shard \(level.shards.count - 1)")]
        for (command, wanted) in starts {
            var rig: Rig = base
            let output: Output = try rig.key(command)
            #expect(rig.selection == wanted, "\(API.kindName(command)) from nothing: \(rig.selection)")
            let reading: String = Self.expectedReading(wanted, level: level, snapshot: snapshot)
            #expect(Self.spoken(API.feedback(output)) == [reading], "\(wanted) is read")
        }
        var rig: Rig = base
        for command in [API.stepPlus, API.stepMinus] {
            let output: Output = try rig.key(command)
            #expect(Self.spoken(API.feedback(output)) == [Self.selectDialFirst], "an arrow with nothing selected")
        }
        _ = try rig.key(API.nextGate)
        let onGate: Output = try rig.key(API.stepPlus)
        #expect(Self.spoken(API.feedback(onGate)) == [Self.selectDialFirst], "an arrow with a gate selected")
        #expect(rig.sent.isEmpty, "no action")
        _ = try rig.key(API.clearSelection)
        #expect(rig.selection == "none" && rig.pending == "none", "Escape clears the selection")
    }

    /// Research D7 on the five levels: one adjustable element per dial, one static element per crest, gate and shard,
    /// with the stated labels and the custom actions, covering the element pickables with a frame each. On pw-041:
    /// increment, decrement, a fixed answer, activate, the named actions and the container's reset view.
    @Test func accessibilityControls() throws {
        let viewport: Vec2 = try Self.standardViewport()
        for id in Self.readingLevels {
            let level: Level = try Self.level(id)
            let rig: Rig = try Rig(level: level, viewport: viewport)
            let snapshot: Snapshot = rig.snapshot
            var byID: [Int: ObjectControl] = [:]
            for control in API.controls(level: level, play: rig.play, snapshot: snapshot)
            where control.label != "Reset view" {
                #expect(byID[control.id] == nil, "\(id): one element per id \(control.id)")
                byID[control.id] = control
            }
            var wanted: [Int] = []
            for variable in Self.dials(level) { wanted.append(Self.dialID(variable)) }
            for crest in 0..<snapshot.rim.crests.count { wanted.append(Self.crestBase + crest) }
            for gate in 0..<level.gates.count { wanted.append(Self.gateBase + gate) }
            for shard in 0..<level.shards.count { wanted.append(Self.shardBase + shard) }
            #expect(byID.keys.sorted() == wanted.sorted(), "\(id): one element per dial, crest, gate and shard")
            for variable in Self.dials(level) {
                let control: ObjectControl? = byID[Self.dialID(variable)]
                let label: String = "Lens \(variable.lens + 1) " + variable.dial.rawValue
                #expect(control?.label == label && control?.kind == .adjustable, "\(id) \(label)")
                #expect(control?.actions == Self.commonActions, "\(id) \(label): the custom actions")
            }
            for crest in 0..<snapshot.rim.crests.count {
                let control: ObjectControl? = byID[Self.crestBase + crest]
                #expect(control?.label == "Crest at spoke \(snapshot.rim.crests[crest])"
                        && control?.kind == .staticElement && control?.actions == Self.commonActions,
                        "\(id) crest \(crest)")
            }
            for gate in 0..<level.gates.count {
                let control: ObjectControl? = byID[Self.gateBase + gate]
                #expect(control?.label == "Gate \(gate + 1)" && control?.kind == .staticElement
                        && control?.actions == Self.commonActions, "\(id) gate \(gate)")
            }
            for shard in 0..<level.shards.count {
                let control: ObjectControl? = byID[Self.shardBase + shard]
                #expect(control?.label == "Shard \(shard + 1)" && control?.kind == .staticElement
                        && control?.actions == Self.commonActions, "\(id) shard \(shard)")
            }
            let sorted: [ObjectControl] = Array(byID.values).sorted { (a: ObjectControl, b: ObjectControl) -> Bool in
                a.id < b.id
            }
            let controls: SceneControls = try SceneControls(sorted)
            let elementPickables: [Pickable] = API.elementPickables(snapshot, level: level)
            let coverage: ControlCoverage = controls.coverage(pickables: elementPickables)
            #expect(coverage.undescribed.isEmpty && coverage.orphans.isEmpty, "\(id): coverage \(coverage)")
            let elements: [SceneElement] = controls.elements(pickables: elementPickables,
                                                             viewProjection: Self.viewProjection(rig.camera,
                                                                                                 viewport),
                                                             viewport: viewport)
            var framed: Int = 0
            for element in elements where !element.isHidden && element.frame.width > 0 && element.frame.height > 0 {
                framed += 1
            }
            #expect(framed == byID.count, "\(id): every element has a frame: \(framed)/\(byID.count)")
        }
        // pw-041: steps on lens 0's twist and lens 1's amplitude, a fixed answer on lens 1's twist, a crest read,
        // the named actions.
        let level: Level = try Self.level("pw-041")
        var rig: Rig = try Rig(level: level, viewport: viewport)
        let twist0: Int = Self.dialID(PolarVariable(lens: 0, dial: .twist))
        _ = try rig.access(.increment, control: twist0)
        _ = try rig.access(.decrement, control: Self.dialID(PolarVariable(lens: 1, dial: .amplitude)))
        #expect(Self.describe(rig.sent) == ["lens0.twist +1 1", "lens1.amplitude -1 2"], "increment, decrement")
        let twist1: PolarVariable = PolarVariable(lens: 1, dial: .twist)
        let locked: Output = try rig.access(.increment, control: Self.dialID(twist1))
        #expect(Self.visibleCues(API.feedback(locked)) == ["lockDial"], "the fixed twist: the cue")
        #expect(Self.spoken(API.feedback(locked)) == [Self.fixedText(twist1)], "the fixed twist: the text")
        if !rig.snapshot.rim.crests.isEmpty {
            let read: Output = try rig.access(.activate, control: Self.crestBase)
            #expect(rig.selection == "crest 0", "activate selects crest 0")
            let reading: String = Self.expectedReading("crest 0", level: level, snapshot: rig.snapshot)
            #expect(Self.spoken(API.feedback(read)) == [reading], "activate reads crest 0")
        }
        for name in Self.commonActions { _ = try rig.access(.named(name), control: twist0) }
        var ignored: [Output] = []
        ignored.append(try rig.access(.named("Bogus"), control: twist0))
        ignored.append(try rig.access(.activate, control: 9_999))
        ignored.append(try rig.access(.increment, control: Self.gateBase))
        let wantedSent: [String] = ["lens0.twist +1 1", "lens1.amplitude -1 2", "undo 3", "redo 4", "restart 5",
                                    "commit 6"]
        #expect(Self.describe(rig.sent) == wantedSent, "the named actions: \(Self.describe(rig.sent))")
        #expect(Self.heard(ignored).isEmpty && Self.cues(ignored).isEmpty, "other actions and ids do nothing")
        var clock: Clock = Clock()
        let empty: Vec2 = try Self.point(rig, "empty", viewport: viewport)
        _ = try Self.drag(&rig, from: empty, by: Vec2(90, 30), moves: 6, viewport: viewport, clock: &clock)
        let reset: Output = try rig.access(.resetView, control: -1)
        #expect(API.cameraChanged(reset) && !rig.orbit.isMoved, "the container's reset view")
    }

    // MARK: T-R03G0906-019 — refusals and announcements (US5, SC-R03G0906-005)

    /// The refusal transcripts (one per `ActionRejected.Reason`, plus budgetExhausted by release) and the 3 blocked
    /// drag kinds (a fixed twist, fixed petals, a fixed amplitude): 11 cases with the rules' cue and the table's text;
    /// the state and the selection stay; budgetExhausted by key press.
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
        #expect(lockedKinds == ["twist", "petals", "amplitude"], "blocked drags on each kind of fixed dial")
        #expect(reasons.count + lockedKinds.count == 11, "the 11 cases of SC-R03G0906-005")
        // budgetExhausted by key press: sent once, refused, flashBudget and the no-moves text; nothing changes.
        let six: [Action] = try Self.parseActions(["lens0.twist +1 1", "lens0.twist -1 2", "lens0.twist +1 3",
                                                   "lens0.twist -1 4", "lens0.twist +1 5", "lens0.twist -1 6"])
        var spent: Rig = try Rig(level: try Self.level("pw-001"), setup: six, viewport: viewport)
        let before: String = spent.play.fingerprint
        _ = try spent.press(API.nextDial, until: "twist 0")
        let selected: String = spent.selection
        let press: Output = try spent.key(API.stepMinus)
        #expect(Self.describe(spent.sent) == ["lens0.twist -1 7"], "the key sends the step once")
        #expect(spent.refusals.count == 1 && spent.refusals.first?.rejection.reason == .budgetExhausted, "refused")
        #expect(Self.visibleCues(spent.feedback) == ["flashBudget"],
                "flashBudget: \(Self.describe(feedback: spent.feedback))")
        #expect(Self.spoken(spent.refusals.first?.feedback ?? []) == [SceneAnnouncements.noMovesLeft], "no moves")
        #expect(API.actions(press).count == 1, "one action per key press")
        #expect(spent.play.fingerprint == before && spent.selection == selected, "state and selection stay")
    }

    /// The fixed refusal and commit texts of the spec's table.
    @Test func refusalAndCommitTexts() throws {
        let level: Level = try Self.level("pw-081")
        let playing: Play = Self.played(level, [])
        let rows: [(ActionRejected.Reason, Action?, String?)] = [
            (.staleTick, .undo(tick: 1), nil),
            (.unknownControl, .step(control: "lens9.twist", direction: 1, tick: 1), SceneAnnouncements.notPossible),
            (.badDirection, .step(control: "lens0.twist", direction: 2, tick: 1), SceneAnnouncements.notPossible),
            (.fixedDial, .step(control: "lens1.twist", direction: 1, tick: 1),
             Self.fixedText(PolarVariable(lens: 1, dial: .twist))),
            (.fixedDial, .step(control: "lens2.petals", direction: -1, tick: 1),
             Self.fixedText(PolarVariable(lens: 2, dial: .petals))),
            (.fixedDial, .step(control: "lens3.amplitude", direction: 1, tick: 1),
             Self.fixedText(PolarVariable(lens: 3, dial: .amplitude))),
            (.budgetExhausted, .step(control: "lens0.twist", direction: 1, tick: 1), SceneAnnouncements.noMovesLeft),
            (.nothingToUndo, .undo(tick: 1), SceneAnnouncements.nothingToUndo),
            (.nothingToRedo, .redo(tick: 1), SceneAnnouncements.nothingToRedo),
        ]
        for (reason, action, wanted) in rows {
            let found: String? = API.refusalText(reason, action: action, play: playing)
            #expect(found == wanted, "\(reason.rawValue): \(String(describing: found))")
        }
        let entry: Entry = try Self.entry("pw-081")
        var actions: [Action] = Self.witnessActions(entry)
        actions.append(.commit(tick: actions.count + 1))
        let solved: Play = Self.played(level, actions)
        #expect(solved.outcome == .solved, "the witness and a commit solve pw-081")
        #expect(API.refusalText(.levelEnded, action: .undo(tick: 99), play: solved)
                == SceneAnnouncements.levelEnded(failed: false), "levelEnded on a solved level")
        let hopeless: Level = try Self.impossibleLevel()
        let ended: Play = Self.played(hopeless, [.commit(tick: 1)])
        #expect(ended.outcome == .impossible, "the impossible copy ends at a commit")
        #expect(API.refusalText(.levelEnded, action: .commit(tick: 2), play: ended) == Self.impossibleText,
                "levelEnded on an impossible level")
        let judgements: [PolarJudgement] = [
            .gateMissed(gate: 1), .crestOutsideWindow(gate: 0, radius: 170), .strayCrest(spoke: 6, radius: 150),
            .shardCrossed(shard: 1, low: 160, high: 172),
        ]
        var outcomes: [(Play.Outcome, String?)] = [
            (.open, nil), (.solved, SceneAnnouncements.solved), (.impossible, Self.impossibleText),
        ]
        for judgement in judgements {
            outcomes.append((.failedCommit(judgement), Self.judgementText(judgement, level: level)))
        }
        for (outcome, wanted) in outcomes {
            #expect(API.commitText(outcome, level: level) == wanted, "commit text of \(outcome.canonicalText)")
        }
        #expect(Self.judgementText(judgements[1], level: level)
                == "Not solved yet \u{2014} the crest at gate 1 has radius 170, outside 174 to 178",
                "the crestOutsideWindow form")
        #expect(Self.judgementText(judgements[3], level: level)
                == "Not solved yet \u{2014} the rim crosses shard 2 from 160 to 172", "the shardCrossed form")
        let rig: Rig = try Rig(level: level, viewport: try Self.standardViewport())
        let step: Action = .step(control: "lens0.twist", direction: 1, tick: 1)
        let budget: [Feedback] = API.rejected(rig.interaction, ActionRejected(reason: .budgetExhausted), action: step,
                                              play: playing)
        #expect(Self.visibleCues(budget) == ["flashBudget"] && Self.spoken(budget) == [SceneAnnouncements.noMovesLeft],
                "budget: cue and text")
        let stale: [Feedback] = API.rejected(rig.interaction, ActionRejected(reason: .staleTick), action: step,
                                             play: playing)
        #expect(Self.spoken(stale).isEmpty && Self.visibleCues(stale).isEmpty, "a stale tick: nothing")
    }

    /// The first curriculum setting (start, target, or one step from either) whose judgement is of kind `wanted`,
    /// with the actions that reach it from the start.
    static func judgementWitness(_ wanted: String) throws -> (level: Level, setup: [Action])? {
        for entry in try loaded.get().entries {
            let level: Level = entry.level
            let toTarget: [Action] = witnessActions(entry)
            for base in [[], toTarget] {
                let setting: Setting = played(level, base).setting
                if kind(PolarWaveglassRim.judge(level, setting)) == wanted { return (level, base) }
                for variable in PolarWaveglassRim.variables(level) {
                    for direction in [1, -1] {
                        guard let next = PolarWaveglassRim.stepped(level, setting, variable: variable,
                                                                   direction: direction),
                              kind(PolarWaveglassRim.judge(level, next)) == wanted else { continue }
                        return (level, base + [stepAction(variable, direction, tick: base.count + 1)])
                    }
                }
            }
        }
        return nil
    }

    /// The texts after accepted actions: a step reads the stepped dial; undo and redo read the selection; restart
    /// with nothing selected says nothing; a commit says the spec's text for solved, gateMissed, crestOutsideWindow,
    /// strayCrest, shardCrossed (live on curriculum settings) and impossible.
    @Test func acceptedTexts() throws {
        let viewport: Vec2 = try Self.standardViewport()
        let level: Level = try Self.level("pw-041")
        var rig: Rig = try Rig(level: level, viewport: viewport)
        _ = try rig.press(API.nextDial, until: "twist 0")
        _ = try rig.key(API.stepPlus)
        let twist0: PolarVariable = PolarVariable(lens: 0, dial: .twist)
        #expect(Self.spoken(rig.feedback).last == Self.dialReading(level, twist0, setting: rig.setting),
                "a step reads the stepped dial: \(Self.spoken(rig.feedback).last ?? "-")")
        _ = try rig.key(API.undo)
        #expect(Self.spoken(rig.feedback).last == Self.dialReading(level, twist0, setting: rig.setting),
                "undo reads the selected dial")
        _ = try rig.key(API.nextGate)
        _ = try rig.key(API.redo)
        #expect(Self.spoken(rig.feedback).last == Self.gateReading(level, setting: rig.setting, gate: 0),
                "redo reads the selected gate")
        _ = try rig.key(API.clearSelection)
        let before: Int = Self.spoken(rig.feedback).count
        _ = try rig.key(API.restart)
        #expect(Self.spoken(rig.feedback).count == before, "restart with nothing selected says nothing")
        _ = try rig.key(API.check)
        let judged: PolarJudgement = PolarWaveglassRim.judge(level, rig.setting)
        #expect(Self.spoken(rig.feedback).last == Self.judgementText(judged, level: level), "the commit's text")
        #expect(Self.describe(rig.sent) == ["lens0.twist +1 1", "undo 2", "redo 3", "restart 4", "commit 5"])
        #expect(rig.refusals.isEmpty, "every action accepted")
        // pw-001: the target and a commit (solved); the impossible copy (impossible, then levelEnded).
        let one: Level = try Self.level("pw-001")
        var solved: Rig = try Rig(level: one, setup: try Self.parseActions(["lens0.twist -1 1", "lens0.twist -1 2"]),
                                  viewport: viewport)
        _ = try solved.key(API.check)
        #expect(solved.play.outcome == .solved, "pw-001 solves at twist 0")
        #expect(Self.spoken(solved.feedback).last == SceneAnnouncements.solved, "the solved text")
        var hopeless: Rig = try Rig(level: try Self.impossibleLevel(), viewport: viewport)
        _ = try hopeless.key(API.check)
        #expect(hopeless.play.outcome == .impossible, "the impossible level ends at a commit")
        #expect(Self.spoken(hopeless.feedback).last == Self.impossibleText, "the impossible commit text")
        try hopeless.forge(.step(control: "lens0.twist", direction: 1, tick: 2))
        #expect(Self.spoken(hopeless.feedback).last == Self.impossibleText, "levelEnded on an impossible level")
        // The four failing judgements, live.
        for wanted in ["gateMissed", "crestOutsideWindow", "strayCrest", "shardCrossed"] {
            guard let witness = try Self.judgementWitness(wanted) else {
                Issue.record("no curriculum setting near a start or target judges \(wanted)")
                continue
            }
            var live: Rig = try Rig(level: witness.level, setup: witness.setup, viewport: viewport)
            _ = try live.key(API.check)
            let judgement: PolarJudgement = PolarWaveglassRim.judge(witness.level, live.setting)
            #expect(Self.kind(judgement) == wanted, "\(witness.level.id): judged \(judgement.canonicalText)")
            #expect(Self.spoken(live.feedback).last == Self.judgementText(judgement, level: witness.level),
                    "\(witness.level.id): the \(wanted) text \(Self.spoken(live.feedback).last ?? "-")")
            #expect(live.refusals.isEmpty && live.play.moves == Self.played(witness.level, witness.setup).moves,
                    "\(witness.level.id): a failed commit changes nothing")
            print("PROBE accepted-texts \(wanted) \(witness.level.id) after \(witness.setup.count) actions")
        }
    }

    // MARK: T-R03G0906-021 — replay determinism and the interaction digest

    /// T-R03G0906-030: after an accepted step a selected crest follows its spoke (re-indexed while that spoke is
    /// still a crest, cleared otherwise), and a preview snapshot changes nothing. Walks the witness steps of the
    /// curriculum until both a vanishing crest and a shifted index have been seen on at least 10 levels.
    @Test func selectedCrestFollowsItsSpoke() throws {
        let curriculum: PolarCurriculum = try Self.loaded.get()
        var vanished: Int = 0
        var shifted: Int = 0
        var followed: Int = 0
        var levels: Int = 0
        for entry in curriculum.entries {
            if levels >= 10 && vanished > 0 && shifted > 0 { break }
            levels += 1
            let level: Level = entry.level
            var rig: Rig = try Rig(level: level, viewport: Vec2(390, 844))
            for action in Self.witnessActions(entry) {
                let before: Snapshot = try rig.cache.snapshot(setting: rig.play.setting, tier: 0)
                var play: Play = rig.play
                guard case .success = play.apply(action) else { continue }
                let after: Snapshot = try rig.cache.snapshot(setting: play.setting, tier: 0)
                for crest in 0..<before.rim.crests.count {
                    var interaction: Interaction = rig.interaction
                    interaction.selection = .crest(crest)
                    interaction.lastSnapshot = before
                    // A preview snapshot (setting other than the play's) changes nothing.
                    interaction.refresh(snapshot: after, play: rig.play)
                    #expect(interaction.selection == .crest(crest))
                    interaction.refresh(snapshot: after, play: play)
                    let spoke: Int = before.rim.crests[crest]
                    if let index = after.rim.crests.firstIndex(of: spoke) {
                        #expect(interaction.selection == .crest(index), "\(level.id) crest \(crest) spoke \(spoke)")
                        if index != crest { shifted += 1 } else { followed += 1 }
                    } else {
                        #expect(interaction.selection == nil, "\(level.id) crest \(crest) spoke \(spoke)")
                        vanished += 1
                    }
                }
                rig.play = play
            }
        }
        print("PROBE crest-follow levels \(levels) kept \(followed) shifted \(shifted) cleared \(vanished)")
        #expect(vanished > 0)
        #expect(shifted > 0)
    }

    @Test func transcriptsReplayAndDigestIsPinned() throws {
        let fixture: Fixture = try Self.fixture.get()
        var lines: String = ""
        for spec in fixture.transcripts {
            let first: Run = try Self.run(spec, fixture: fixture)
            let second: Run = try Self.run(spec, fixture: fixture)
            #expect(first.outcome == second.outcome, "\(spec.name): the same outputs twice")
            let played: [Action] = first.setup + first.rig.sent
            let digest: String = PolarWaveglassReplay.digest(first.level, actions: played)
            let expected: [Action] = first.setup + (try Self.parseActions(spec.expect.actions))
            #expect(digest == PolarWaveglassReplay.digest(first.level, actions: expected),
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

    // MARK: R03-G17-06 T-R03G1706-015 — a command ends a sweep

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
        var rig: Rig = try Rig(level: try Self.level("pw-001"), viewport: viewport)
        var driver: Driver = Driver(viewport: viewport)
        // One accepted turn, so the undo has something to take back.
        let first: Step = try Self.holdSweep("pw-001-minus", rig: &rig, driver: &driver, fixture: fixture)
        _ = try Self.perform(first, rig: &rig, driver: &driver)
        try #require(Self.describe(rig.sent) == ["lens0.twist -1 1"], "one turn sent: \(Self.describe(rig.sent))")
        try #require(rig.refusals.isEmpty, "the first turn was accepted")
        // A second sweep, held at +1.
        let release: Step = try Self.holdSweep("pw-001-plus", rig: &rig, driver: &driver, fixture: fixture)
        try #require(rig.pending == "twist 0 1", "the sweep is held at +1: \(rig.pending)")
        let undo: Output = try rig.key(API.undo)
        #expect(Self.describe(API.actions(undo)) == ["undo 2"], "the undo is the only action")
        #expect(rig.pending == "none", "nothing is pending after the undo: \(rig.pending)")
        try #require(rig.refusals.isEmpty, "the undo was accepted")
        let after: String = rig.play.fingerprint
        var late: [String] = []
        for output in try Self.perform(release, rig: &rig, driver: &driver) {
            late += Self.describe(API.actions(output))
        }
        #expect(late.isEmpty, "the release after an undo sends no turn: \(late)")
        #expect(rig.play.fingerprint == after, "the release changes nothing in the play")
        #expect(rig.pending == "none", "nothing is pending after the release: \(rig.pending)")
        // The next touch turns again.
        let again: Step = try Self.holdSweep("pw-001-plus", rig: &rig, driver: &driver, fixture: fixture)
        #expect(rig.pending == "twist 0 1", "the next sweep is pending: \(rig.pending)")
        _ = try Self.perform(again, rig: &rig, driver: &driver)
        #expect(Self.describe(rig.sent) == ["lens0.twist -1 1", "undo 2", "lens0.twist +1 3"],
                "the next sweep acts: \(Self.describe(rig.sent))")
        #expect(rig.refusals.isEmpty && rig.problems.isEmpty, "no refusal, one action per output: \(rig.problems)")
        #expect(driver.failures.isEmpty, "\(driver.failures)")
    }
}
