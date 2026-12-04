// ArchivedScenarioBuilder — feature R03-G03-10 T-R03G0310-002 (agent A) (FR-R03G0310-012; research R2; contract
// specs/r03-g03-10-implementation-lock-and-device-read/contracts/api.md, section "VisualCoreExperience"). The scenario
// manifest of a round-three game, assembled the same way for every game: the nine standard scenarios,
// `full-playthrough` and `hero`, the 80 archived acceptance rows and the 50 archived fault cases of
// ``ArchivedScenarioPlan``, every expectation derived by play on a ``ScenarioScript``. Lifted from Harmonic Helix
// (R03-G01-10) and Ripple Clockwork (R03-G02-10), which repeated it word for word: the order of the script calls, their
// steps, the `require` checks, where digests start to be recorded and where nil is returned are reproduced exactly, so
// both games' committed `scenario-manifest.json` files regenerate byte-identical. A game supplies only its values and
// its moves (``ArchivedScenarioGame``). Compiles only under DEBUG or VISUALCORE_AUTOMATION, as the manifest types do.
// R03-G04-10 (T-R03G0410-002, research R2 L2) adds the requirements `levelID(number:)` and
// `keptActionCount(_:level:)`; their defaults and those of `open`, `reach`, `watch`, `scenarios()` and `manifest(for:)`
// are in ArchivedScenarioGameDefaults.swift.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation

/// A round-three game whose scenario manifest ``ArchivedScenarioBuilder`` assembles: its values (id, seed, round,
/// plan, probes, the nudge and the injection lists) and its moves on a ``ScenarioScript`` of its core.
///
/// A move marks the script broken (`require(false)`) when it cannot be played as specified (a refused witness move, an
/// unsolved win, a level out of reach); the builder then returns nil instead of a manifest with a wrong expectation.
/// The functions that take a script by value read it as it is at that moment (the builder passes the current script)
/// and must not depend on anything else. Cost: as the game's moves. Deterministic: every member must be.
public protocol ArchivedScenarioGame {
    /// The experience core the scenarios are played on.
    associatedtype Core: ExperienceCore
    /// One action of a game value: the control id and its values.
    typealias Command = (control: String, values: [Double])

    /// The experience id the default manifest is written for, for example "r03-g02.ripple-clockwork".
    static var experienceID: String { get }
    /// The seed of every scenario (0 for every round-three game so far).
    static var manifestSeed: UInt64 { get }
    /// The round of the game in the manifest (3).
    static var manifestRound: Int { get }
    /// The levels `full-playthrough` wins in order, with ``open(_:_:)`` between them.
    static var playthroughLevels: [Int] { get }
    /// The idle steps of an analog that proves the digest does not move without an action.
    static var idleSteps: Int { get }
    /// The teardown and reentry cycles of `teardown-reentry`.
    static var reentryCycles: Int { get }
    /// The archived plan of the game; nil makes ``ArchivedScenarioBuilder/manifest(for:)`` nil.
    static var plan: ArchivedScenarioPlan? { get }
    /// The frame probes `hero` and the Graphics rows expect: probe name → colour class.
    static var frameProbes: [String: String] { get }
    /// The outcome code of a solved level, for example "level-solved".
    static var solvedCode: String { get }

    /// A script on the opening (level 1 fresh, as `prepare(seed:)` gives for ``manifestSeed``); nil when it cannot be
    /// built (the game's catalog does not load).
    static func opening(id: ExperienceID) -> ScenarioScript<Core>?
    /// The first accepted move of Load/reset, Undo/redo, Backgrounding, "unavailable optional feature", "multiple
    /// undo stacks" and the default fault kind, on `script` as it is when the move is sent (Helix and Ripple:
    /// `dial.turn [0, 1]`).
    static func nudge(_ script: ScenarioScript<Core>) -> Command
    /// The divergent move of Undo/redo after the redo, which must be accepted and must clear the redo history
    /// (Helix and Ripple: `dial.turn [0, -1]`).
    static func nudgeBack(_ script: ScenarioScript<Core>) -> Command
    /// The actions played before the win of an Accessibility row, each accepted after one step (Helix:
    /// `settings.clues [1]`; Ripple: `settings.clues [1]`, `hint.next`).
    static func accessibilityPrelude(_ script: ScenarioScript<Core>) -> [Command]
    /// The refused injections of "invalid zero tick"; the first after the case's ticks, the others one step apart.
    static func zeroTickInjections(_ script: ScenarioScript<Core>) -> [Command]
    /// The refused injections of "NaN input payload"; the first after the case's ticks, the others one step apart.
    static func nanInjections(_ script: ScenarioScript<Core>) -> [Command]
    /// The refused injections of "negative parameter"; the first after the case's ticks, the others one step apart.
    static func negativeInjections(_ script: ScenarioScript<Core>) -> [Command]
    /// The refused injections of "excess object count"; the first after the case's ticks, the others one step apart.
    static func excessInjections(_ script: ScenarioScript<Core>) -> [Command]

    /// Opens catalog level `number` (`level.open`), which must be accepted.
    static func open(_ script: inout ScenarioScript<Core>, _ number: Int)
    /// Wins the open level `number` by its certified witness (the first move after `firstSteps` steps, the others
    /// `gap` steps apart) and its commit, which must solve it.
    static func win(_ script: inout ScenarioScript<Core>, _ number: Int, firstSteps: Int, gap: Int)
    /// From the opening, wins levels 1 … `number` − 1 (with ``open(_:_:)`` between them), then opens level `number`.
    static func reach(_ script: inout ScenarioScript<Core>, _ number: Int)
    /// The input entries of input-response, save-restore and reset on the opening; the play stays playing.
    static func playInput(_ script: inout ScenarioScript<Core>)
    /// The rejection entries on the opening: each must be refused, so the digest stays the initial one.
    static func playRejections(_ script: inout ScenarioScript<Core>)
    /// Plays the open level to a failed commit.
    static func fail(_ script: inout ScenarioScript<Core>)
    /// Watches the kept solution of the won level `number` to its end and stops.
    static func watch(_ script: inout ScenarioScript<Core>, _ number: Int)
    /// The longest legal sweep of the open level (its first entry after `firstSteps` steps).
    static func sweep(_ script: inout ScenarioScript<Core>, firstSteps: Int)
    /// Sets the open level `number` straight to its certified target and commits, which must solve it.
    static func setToTarget(_ script: inout ScenarioScript<Core>, _ number: Int)

    /// The catalog id of level `number`, for example "rc-001" (R03-G04-10, research R2 L2). The default
    /// (ArchivedScenarioGameDefaults.swift) is the plan's ``ArchivedScenarioPlan/levelID(_:)``.
    static func levelID(number: Int) -> String
    /// The action count of the kept solution of the level whose catalog id is `id` on `core` (its commit included),
    /// or nil when none is kept (R03-G04-10, research R2 L2). The default ``watch(_:_:)`` plays it; the default of
    /// this member is nil, so a game that keeps the default watch must implement it.
    static func keptActionCount(_ core: Core, level id: String) -> Int?
}

/// The scenario manifest of an ``ArchivedScenarioGame``: kind `game`, the game's round and 141 scenarios in this order:
/// launch-first-frame, input-response, completion, rejection, save-restore, reset, suspend-resume, teardown-reentry,
/// cancel-prepare, `full-playthrough`, `hero`, `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50`.
///
/// Row r runs on level ``ArchivedScenarioPlan/analogLevel(_:)`` after ``ArchivedScenarioGame/reach(_:_:)``, records
/// the digest after every later action and plays the analog of ``ArchivedScenarioPlan/condition(_:)``; case f does
/// the same for ``ArchivedScenarioPlan/faultKind(_:)`` with ``ArchivedScenarioPlan/faultTicks(_:)`` steps before its
/// first injection entry. Fail-closed: every function returns nil (``scenarios()`` an empty list) instead of a
/// manifest with a broken expectation. Cost: one build plays a few thousand actions on value copies of the core plus
/// their digests. Deterministic: two builds are equal; no clock, no random source, no file access of its own.
public enum ArchivedScenarioBuilder<Game: ArchivedScenarioGame> {
    /// The script type of the game.
    private typealias Script = ScenarioScript<Game.Core>

    // MARK: Manifest

    /// The scenarios of the default manifest (experience ``ArchivedScenarioGame/experienceID``), in manifest order;
    /// empty when that id is malformed or the manifest cannot be built (see ``manifest(for:)``).
    ///
    /// Cost: as ``manifest(for:)``. Deterministic.
    public static func scenarios() -> [ScenarioSpec] {
        guard let id = ExperienceID(rawValue: Game.experienceID) else { return [] }
        return manifest(for: id)?.scenarios ?? []
    }

    /// The scenario manifest of the experience `id`: kind `game`, round ``ArchivedScenarioGame/manifestRound``, the
    /// 141 scenarios of the type's documentation with every expectation derived by play. Nil for another experience's
    /// id, when the plan is nil, when the opening cannot be built or its digest written, or when one scenario is nil.
    ///
    /// Cost: a few thousand actions and digests. Deterministic.
    public static func manifest(for id: ExperienceID) -> ScenarioManifest? {
        guard id.rawValue == Game.experienceID, Game.plan != nil else { return nil }
        guard let fresh = Game.opening(id: id), let initial = fresh.digest() else { return nil }
        var specs: [ScenarioSpec] = []
        guard let standard = standardScenarios(id: id, initial: initial) else { return nil }
        specs += standard
        for row in 1...ArchivedScenarioPlan.acceptanceRows {
            guard let spec = acceptanceScenario(row: row, id: id, initial: initial) else { return nil }
            specs.append(spec)
        }
        for number in 1...ArchivedScenarioPlan.faultCases {
            guard let spec = faultScenario(number: number, id: id, initial: initial) else { return nil }
            specs.append(spec)
        }
        return ScenarioManifest(experience: id, kind: .game, round: Game.manifestRound, scenarios: specs)
    }

    // MARK: Standard, playthrough and hero

    /// The nine standard scenarios, `full-playthrough` and `hero`, from the opening whose digest is `initial`:
    /// input-response, save-restore and reset share ``ArchivedScenarioGame/playInput(_:)``'s entries (reset expects
    /// the reset digest); completion wins level 1; rejection's entries must all be refused (final digest `initial`);
    /// suspend-resume and cancel-prepare have no entries; teardown-reentry runs ``ArchivedScenarioGame/reentryCycles``;
    /// `full-playthrough` wins ``ArchivedScenarioGame/playthroughLevels`` with an open between them; `hero` wins
    /// level 1 and expects ``ArchivedScenarioGame/frameProbes``. Completion, `full-playthrough` and `hero` must end
    /// with outcome ``ArchivedScenarioGame/solvedCode``. Nil when one is broken.
    ///
    /// Cost: five scripts' play and their digests. Deterministic.
    public static func standardScenarios(id: ExperienceID, initial: String) -> [ScenarioSpec]? {
        guard var input = Game.opening(id: id), var completion = Game.opening(id: id),
              var rejection = Game.opening(id: id), var playthrough = Game.opening(id: id),
              var hero = Game.opening(id: id) else { return nil }
        let seed: UInt64 = Game.manifestSeed
        let solved: String = Game.solvedCode
        Game.playInput(&input)
        Game.win(&completion, 1, firstSteps: 1, gap: 1)
        Game.playRejections(&rejection)
        for (index, number) in Game.playthroughLevels.enumerated() {
            if index > 0 { Game.open(&playthrough, number) }
            Game.win(&playthrough, number, firstSteps: 1, gap: 1)
        }
        Game.win(&hero, 1, firstSteps: 1, gap: 1)
        guard !input.broken, !rejection.broken, let inputFinal = input.digest(),
              let rejectionFinal = rejection.digest(), rejectionFinal == initial,
              let completionSpec = completion.spec("completion", seed: seed, initial: initial),
              completionSpec.expect.outcome == solved,
              let playthroughSpec = playthrough.spec("full-playthrough", seed: seed, initial: initial),
              playthroughSpec.expect.outcome == solved,
              let heroSpec = hero.spec("hero", seed: seed, initial: initial, probes: Game.frameProbes),
              heroSpec.expect.outcome == solved else { return nil }
        return [
            ScenarioSpec(name: "launch-first-frame", seed: seed, entries: [],
                         expect: ScenarioExpectations(initialDigest: initial)),
            ScenarioSpec(name: "input-response", seed: seed, entries: input.entries,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: inputFinal)),
            completionSpec,
            ScenarioSpec(name: "rejection", seed: seed, entries: rejection.entries,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: initial)),
            ScenarioSpec(name: "save-restore", seed: seed, entries: input.entries,
                         expect: ScenarioExpectations(initialDigest: initial, finalDigest: inputFinal)),
            ScenarioSpec(name: "reset", seed: seed, entries: input.entries,
                         expect: ScenarioExpectations(initialDigest: initial, resetDigest: true)),
            ScenarioSpec(name: "suspend-resume", seed: seed, entries: []),
            ScenarioSpec(name: "teardown-reentry", seed: seed, entries: [], cycles: Game.reentryCycles),
            ScenarioSpec(name: "cancel-prepare", seed: seed, entries: []),
            playthroughSpec,
            heroSpec,
        ]
    }

    // MARK: Acceptance rows

    /// The scenario of acceptance row `row`, named ``ArchivedScenarioPlan/acceptanceName(_:)``: the level reached, the
    /// digest recorded after every later action, then the analog of the row's condition (n the level, d the digest
    /// right after reaching it):
    ///   Load/reset         nudge, `play.restart`: digest d again;
    ///   Win                win n;
    ///   Failure            the game's failure;
    ///   Undo/redo          nudge, `play.undo` (digest d), `play.redo` (the nudged digest), nudge back, `play.redo`
    ///                      refused;
    ///   Replay             win n, watch n;
    ///   Gesture            win n with its moves 0 steps apart;
    ///   Accessibility      the accessibility prelude, each accepted, then win n;
    ///   Graphics           win n; expects ``ArchivedScenarioGame/frameProbes``;
    ///   Performance        the sweep, then ``ArchivedScenarioGame/idleSteps`` idle steps with the digest unchanged;
    ///   Privacy            `settings.tutorial` 0 and 1, `settings.clues` 0, 1 and 2: digest d again;
    ///   Backgrounding      nudge, then the idle steps with the digest unchanged;
    ///   iOS compatibility  set to the target of n.
    /// Nil when the opening cannot be built, a digest cannot be written or the script broke.
    ///
    /// Cost: the reach plus the analog and their digests. Deterministic.
    public static func acceptanceScenario(row: Int, id: ExperienceID, initial: String) -> ScenarioSpec? {
        guard var script = Game.opening(id: id) else { return nil }
        let number: Int = ArchivedScenarioPlan.analogLevel(row)
        Game.reach(&script, number)
        guard let opened = script.digest() else { return nil }
        script.recordsDigests = true
        var probes: [String: String]? = nil
        switch ArchivedScenarioPlan.condition(row) {
        case "Load/reset":
            sendNudge(&script, steps: 1)
            script.send("play.restart", expect: .accepted)
            script.require(script.digest() == opened)
        case "Win":
            Game.win(&script, number, firstSteps: 1, gap: 1)
        case "Failure":
            Game.fail(&script)
        case "Undo/redo":
            sendNudge(&script, steps: 1)
            let turned: String? = script.digest()
            script.send("play.undo", expect: .accepted)
            script.require(script.digest() == opened)
            script.send("play.redo", expect: .accepted)
            script.require(script.digest() == turned)
            let back: Game.Command = Game.nudgeBack(script)
            script.send(back.control, back.values, expect: .accepted)
            script.send("play.redo", expect: .refused)
        case "Replay":
            Game.win(&script, number, firstSteps: 1, gap: 1)
            Game.watch(&script, number)
        case "Gesture":
            Game.win(&script, number, firstSteps: 1, gap: 0)
        case "Accessibility":
            for command in Game.accessibilityPrelude(script) {
                script.send(command.control, command.values, expect: .accepted)
            }
            Game.win(&script, number, firstSteps: 1, gap: 1)
        case "Graphics":
            Game.win(&script, number, firstSteps: 1, gap: 1)
            probes = Game.frameProbes
        case "Performance":
            Game.sweep(&script, firstSteps: 1)
            script.idleUnchanged(Game.idleSteps)
        case "Privacy":
            for value in [0.0, 1.0] { script.send("settings.tutorial", [value], expect: .accepted) }
            for value in [0.0, 1.0, 2.0] { script.send("settings.clues", [value], expect: .accepted) }
            script.require(script.digest() == opened)
        case "Backgrounding":
            sendNudge(&script, steps: 1)
            script.idleUnchanged(Game.idleSteps)
        default:   // iOS compatibility
            Game.setToTarget(&script, number)
        }
        return script.spec(ArchivedScenarioPlan.acceptanceName(row), seed: Game.manifestSeed, initial: initial,
                           probes: probes)
    }

    // MARK: Fault cases

    /// The scenario of fault case `number`, named ``ArchivedScenarioPlan/faultName(_:)``: the level reached, the digest
    /// recorded after every later action, the case's ticks (t = 9 · f) spent before its first entry, then the logic
    /// part of its kind (n the level):
    ///   invalid zero tick, NaN input payload, negative parameter, excess object count
    ///                         the game's injection list, each refused with the digest unchanged (the first after t
    ///                         steps, the others after one step); an empty list breaks the script;
    ///   end-of-level save     win n, its first move after t steps;
    ///   level catalog mismatch  `level.open [101]` and `level.open [n + 1]` refused;
    ///   unavailable optional feature  nudge, `settings.tutorial [0]` with the digest unchanged;
    ///   multiple undo stacks  nudge, `play.undo`, then `play.undo` refused;
    ///   long procedural scene the sweep, then ``ArchivedScenarioGame/idleSteps`` idle steps, digest unchanged;
    ///   every other kind      nudge, then the idle steps with the digest unchanged.
    /// Nil when the opening cannot be built, a digest cannot be written or the script broke.
    ///
    /// Cost: the reach plus the analog and their digests. Deterministic.
    public static func faultScenario(number: Int, id: ExperienceID, initial: String) -> ScenarioSpec? {
        guard var script = Game.opening(id: id) else { return nil }
        let level: Int = ArchivedScenarioPlan.analogLevel(number)
        let ticks: Int = ArchivedScenarioPlan.faultTicks(number)
        Game.reach(&script, level)
        script.recordsDigests = true
        switch ArchivedScenarioPlan.faultKind(number) {
        case "invalid zero tick":
            inject(Game.zeroTickInjections(script), into: &script, ticks: ticks)
        case "NaN input payload":
            inject(Game.nanInjections(script), into: &script, ticks: ticks)
        case "negative parameter":
            inject(Game.negativeInjections(script), into: &script, ticks: ticks)
        case "excess object count":
            inject(Game.excessInjections(script), into: &script, ticks: ticks)
        case "end-of-level save":
            Game.win(&script, level, firstSteps: ticks, gap: 1)
        case "level catalog mismatch":
            script.refusedInjection("level.open", [101], steps: ticks)
            script.refusedInjection("level.open", [Double(level + 1)], steps: 1)
        case "unavailable optional feature":
            sendNudge(&script, steps: ticks)
            let turned: String? = script.digest()
            script.send("settings.tutorial", [0], expect: .accepted)
            script.require(script.digest() == turned)
        case "multiple undo stacks":
            sendNudge(&script, steps: ticks)
            script.send("play.undo", expect: .accepted)
            script.refusedInjection("play.undo", [], steps: 1)
        case "long procedural scene":
            Game.sweep(&script, firstSteps: ticks)
            script.idleUnchanged(Game.idleSteps)
        default:   // nudge, idle ticks: the GL-side and lifecycle kinds, a drag's single move, a two-finger release
            sendNudge(&script, steps: ticks)
            script.idleUnchanged(Game.idleSteps)
        }
        return script.spec(ArchivedScenarioPlan.faultName(number), seed: Game.manifestSeed, initial: initial)
    }

    // MARK: Helpers

    /// Sends the game's nudge, read from `script` as it is now, after `steps` steps; it must be accepted.
    ///
    /// Cost: as `ScenarioScript.send`.
    private static func sendNudge(_ script: inout Script, steps: Int) {
        let nudge: Game.Command = Game.nudge(script)
        script.send(nudge.control, nudge.values, steps: steps, expect: .accepted)
    }

    /// Plays `commands` as refused injections: the first after `ticks` steps, every following one after one step.
    /// The list was read from the script before the first entry; a refused injection changes nothing, so it equals
    /// a list read before each entry. An empty list marks the script broken (the case would inject nothing).
    ///
    /// Cost: as `ScenarioScript.refusedInjection` per command.
    private static func inject(_ commands: [Game.Command], into script: inout Script, ticks: Int) {
        script.require(!commands.isEmpty)
        for (index, command) in commands.enumerated() {
            script.refusedInjection(command.control, command.values, steps: index == 0 ? ticks : 1)
        }
    }
}
#endif
