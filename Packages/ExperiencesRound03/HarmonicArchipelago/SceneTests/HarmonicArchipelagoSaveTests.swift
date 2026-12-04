// HarmonicArchipelagoSaveTests — feature R03-G04-08 tasks (agent H): T-R03G0408-011 and T-R03G0408-015
// (FR-R03G0408-001, 002, 003, 011; SC-R03G0408-001, 002, 003; US1, US2; clarifications 1, 2, 3, 4; counterexamples 1
// and 2; research D3, D4, D5; data-model §HarmonicArchipelagoSave; contracts/persistence.md). Written before the code
// it proves. Mirrors Prism Symphony's R03-G03-08 save tests.
// - The 12 saved states of US1 are built here by driving `HarmonicArchipelagoExperienceCore` with its own actions on
//   the bundled catalog: fresh; mid-level ha-023 with 2 moves; a tuned phase; a set mode; out of moves; blocked by a
//   missed stone, by a touched volume and by a crossing (each from the first catalog level, and the first setting
//   near its start or its witness target, whose commit gives that reason); solved; all 100 solved; aided by hint
//   level 3; settings changed (tutorial off, clues off). The witnesses are played as
//   `HarmonicArchipelagoReplay.tuneActions` sent as `island.tuneMode` / `island.tunePhase` and `play.commit`. Each
//   state encodes canonically (keys exactly `kept`, `level`, `play`, `progress`, `settings`; `play` exactly `aided`,
//   `lastTick`, `modes`, `movesSpent`, `status`, `steps`; sorted, compact), decodes equal and re-encodes byte for byte;
//   the SHA-256 of each save is printed `PROBE save-digest <name> <hex>` and compared with the fixture's `sha256` of
//   that state (pinned by the lead after two agreeing host runs).
// - The 6 schema 1 progress fixtures of R03-G04-07 (copied into `Fixtures/save-fixtures.json` under `migrations`)
//   migrate through the core's `migrations` and through `HarmonicArchipelagoSave.migrateOneToTwo` to schema 2 with
//   every progress fact kept, the level `last` (or ha-001) at its start, unaided, default settings and no kept
//   solutions; a schema 3 save is refused as newer; a schema 1 progress that fails its own decode fails the step.
// - The malformed saves of the fixture (raw bodies and edits of built saves) and a few generated in code (a wrong
//   blocked reason, a kept solution above 64 actions, a duplicate and an unsorted kept list) give their typed
//   refusals; the size limit is checked on the raw bytes (65,536 accepted, 65,537 refused as too large before
//   parsing); a mode index and a phase step at the end of their ranges are accepted.
// The shared builder of the states (`ArchipelagoSaveStates`, `ArchipelagoCoreDriver`) is used by
// `HarmonicArchipelagoExperienceCoreTests` too. Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation
import VisualCoreDiagnostics
@testable import HarmonicArchipelagoCore
@testable import HarmonicArchipelagoScene

/// Why building or reading a test state failed.
enum ArchipelagoStateError: Error, Sendable {
    case missing(String)
    case refused(String)
    case unexpected(String)
}

/// A core and the tick of the next action: every action carries a tick one above the one before, so the play never
/// refuses it as stale.
struct ArchipelagoCoreDriver: Sendable {
    /// The core being driven.
    var core: HarmonicArchipelagoExperienceCore
    /// The tick of the last action sent.
    var tick: Int

    /// A driver of `core` whose next action is at `tick` + 1.
    init(core: HarmonicArchipelagoExperienceCore, tick: Int = 0) {
        self.core = core
        self.tick = tick
    }

    /// Sends `control` with `values` at the next tick.
    mutating func act(_ control: String, _ values: [Double] = []) -> ActionResult {
        tick += 1
        return core.apply(ExperienceAction(control: control, values: values, step: tick))
    }

    /// Sends `control` with `values`; throws when it is refused.
    mutating func must(_ control: String, _ values: [Double] = []) throws {
        let result: ActionResult = act(control, values)
        guard result == .accepted else {
            throw ArchipelagoStateError.refused("\(control) \(values): \(result.code)")
        }
    }

    /// Sends one play action as its core control (`island.*` or `play.*`); the action's own tick is replaced by the
    /// driver's next tick.
    mutating func send(_ action: HarmonicArchipelagoAction) throws {
        switch action {
        case .tuneMode(let island, let by, _): try must("island.tuneMode", [Double(island), Double(by)])
        case .tunePhase(let island, let by, _): try must("island.tunePhase", [Double(island), Double(by)])
        case .setMode(let island, let index, _): try must("island.setMode", [Double(island), Double(index)])
        case .setPhase(let island, let step, _): try must("island.setPhase", [Double(island), Double(step)])
        case .undo: try must("play.undo")
        case .redo: try must("play.redo")
        case .restart: try must("play.restart")
        case .commit: try must("play.commit")
        }
    }

    /// Plays `HarmonicArchipelagoReplay.tuneActions` of `entry`'s witness on the open level: its ±1 tunes in witness
    /// order, then the commit (research D9).
    mutating func playWitness(_ entry: ArchipelagoCurriculumEntry) throws {
        for action in ArchipelagoSaveStates.witnessActions(entry) { try send(action) }
    }

    /// Opens the level of `entry`, plays its witness tunes and commits; throws unless the play ends solved.
    mutating func solve(_ entry: ArchipelagoCurriculumEntry) throws {
        try must("level.open", [Double(entry.index + 1)])
        try playWitness(entry)
        guard core.save.play.status == .solved else {
            throw ArchipelagoStateError.unexpected("\(entry.level.id) ended \(core.save.play.status)")
        }
    }

    /// Sets every control of `settings` that differs from `level`'s start, in control order (one move each).
    mutating func set(_ settings: ArchipelagoSettings, on level: HarmonicArchipelagoLevel) throws {
        let start: ArchipelagoSettings = level.startSettings
        for control in ArchipelagoSaveStates.controls(level) {
            let value: Int = ArchipelagoSaveStates.value(settings, control)
            if value == ArchipelagoSaveStates.value(start, control) { continue }
            let name: String = control.phase ? "island.setPhase" : "island.setMode"
            try must(name, [Double(control.island), Double(value)])
        }
    }
}

/// One adjustable control of a level: an island's mode list (`phase` false) or phase ring (`phase` true).
struct ArchipelagoSearchControl: Sendable, Equatable {
    /// The island index.
    let island: Int
    /// Whether this is the phase control.
    let phase: Bool
    /// The number of values, at least 2.
    let size: Int
}

/// The blocked reason a probe looks for.
enum ArchipelagoBlockWanted: String, Sendable, CaseIterable {
    /// `blocked missedStone <bridge> <stone>`.
    case missedStone
    /// `blocked touchedVolume <bridge> <volume>`.
    case touchedVolume
    /// `blocked crossing <first> <second>`.
    case crossing
}

/// A level and a setting whose commit is blocked in the wanted way, reached with fewer sets than the budget.
struct ArchipelagoBlockProbe: Sendable {
    /// The reason looked for.
    let wanted: ArchipelagoBlockWanted
    /// The catalog index of the level.
    let index: Int
    /// The setting committed.
    let settings: ArchipelagoSettings
    /// The judge's reason at that setting.
    let reason: ArchipelagoReason
    /// The sets needed from the level's start (controls that differ).
    let moves: Int
}

/// One named saved state.
struct ArchipelagoNamedState: Sendable {
    /// The state's name, used in the probes and the pinned digests.
    let name: String
    /// The driver holding the core in that state.
    let driver: ArchipelagoCoreDriver
}

/// The 12 saved states of US1 (and two extra bases for the counterexamples), built once per process by driving the
/// core on the bundled catalog.
enum ArchipelagoSaveStates {
    /// The experience id used as the digest builder's domain (the engine's convention).
    static let experienceID: String = "r03-g04.harmonic-archipelago"
    /// The names of the 12 states, in build order.
    static let names: [String] = ["fresh", "mid-ha-023", "tuned-phase", "set-mode", "out-of-moves",
                                  "blocked-missed-stone", "blocked-touched-volume", "blocked-crossing", "solved",
                                  "all-100", "aided", "settings-changed"]
    /// Bases of the malformed saves beyond the 12: ha-002 and ha-082 opened at their start along the witness run.
    static let extraNames: [String] = ["ha-002-start", "ha-082-start"]
    /// The most controls a probe changes from a level's start.
    static let startDepth: Int = 3
    /// The most controls a probe changes from a level's witness target.
    static let targetDepth: Int = 2

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ArchipelagoCurriculum, ArchipelagoCurriculumError> {
        do {
            return .success(try ArchipelagoCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum.
    static func catalog() throws -> ArchipelagoCurriculum {
        try loaded.get()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> ArchipelagoCurriculumEntry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw ArchipelagoStateError.missing("level \(id)")
    }

    /// The id of level `number`: "ha-" and three digits.
    static func id(_ number: Int) -> String {
        let digits: String = String(number)
        return "ha-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The catalog witness of `entry` as an `ArchipelagoWitness` (only its tunes are read by `tuneActions`).
    static func witness(_ entry: ArchipelagoCurriculumEntry) -> ArchipelagoWitness {
        ArchipelagoWitness(target: entry.target, tunes: entry.tunes, fewestMoves: entry.fewestMoves,
                           solvingSettings: entry.solvingSettings, work: 0, contrast: entry.contrast,
                           certificate: nil)
    }

    /// The committed witness actions of `entry`: `HarmonicArchipelagoReplay.tuneActions` (constitution XIII reuse).
    static func witnessActions(_ entry: ArchipelagoCurriculumEntry) -> [HarmonicArchipelagoAction] {
        HarmonicArchipelagoReplay.tuneActions(for: witness(entry))
    }

    /// The state digest of `core` as the engine computes it (domain the experience id).
    static func digest(_ core: HarmonicArchipelagoExperienceCore) throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// The first adjustable island of `level`.
    static func firstAdjustable(_ level: HarmonicArchipelagoLevel) throws -> Int {
        guard let island = level.adjustableIslands.first else {
            throw ArchipelagoStateError.missing("\(level.id) has no adjustable island")
        }
        return island
    }

    /// The first fixed island of `level` (one mode and one step).
    static func firstFixed(_ level: HarmonicArchipelagoLevel) throws -> Int {
        for island in 0..<level.islands.count where !level.islands[island].isAdjustable { return island }
        throw ArchipelagoStateError.missing("\(level.id) has no fixed island")
    }

    /// The adjustable controls of `level`: per island in level order, its mode control, then its phase control.
    static func controls(_ level: HarmonicArchipelagoLevel) -> [ArchipelagoSearchControl] {
        var result: [ArchipelagoSearchControl] = []
        for island in 0..<level.islands.count {
            let shape: ArchipelagoIsland = level.islands[island]
            if shape.modes.count > 1 {
                result.append(ArchipelagoSearchControl(island: island, phase: false, size: shape.modes.count))
            }
            if shape.steps > 1 {
                result.append(ArchipelagoSearchControl(island: island, phase: true, size: shape.steps))
            }
        }
        return result
    }

    /// The value of `control` in `settings`.
    static func value(_ settings: ArchipelagoSettings, _ control: ArchipelagoSearchControl) -> Int {
        control.phase ? settings.steps[control.island] : settings.modes[control.island]
    }

    /// `settings` with `control` at `value`.
    static func with(_ settings: ArchipelagoSettings, _ control: ArchipelagoSearchControl,
                     _ value: Int) -> ArchipelagoSettings {
        var next: ArchipelagoSettings = settings
        if control.phase { next.steps[control.island] = value } else { next.modes[control.island] = value }
        return next
    }

    /// The number of controls of `settings` that differ from `level`'s start: the sets that reach it.
    static func distance(_ level: HarmonicArchipelagoLevel, _ settings: ArchipelagoSettings) -> Int {
        let start: ArchipelagoSettings = level.startSettings
        var count: Int = 0
        for control in controls(level) where value(settings, control) != value(start, control) { count += 1 }
        return count
    }

    /// Whether `reason` is of the `wanted` kind.
    static func matches(_ reason: ArchipelagoReason, _ wanted: ArchipelagoBlockWanted) -> Bool {
        switch reason {
        case .missedStone: return wanted == .missedStone
        case .touchedVolume: return wanted == .touchedVolume
        case .crossing: return wanted == .crossing
        }
    }

    /// A setting with exactly `left` more controls (at or after list position `from`) changed from `base`, reached
    /// with fewer sets than the budget, whose judgement is blocked in the `wanted` way; nil when there is none.
    static func search(_ level: HarmonicArchipelagoLevel, _ base: ArchipelagoSettings,
                       controls: [ArchipelagoSearchControl],
                       from: Int, left: Int, wanted: ArchipelagoBlockWanted) -> ArchipelagoSettings? {
        if left == 0 {
            guard distance(level, base) < level.budget else { return nil }
            let judgement: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: base)
            guard !judgement.isSolved, let reason = judgement.reason, matches(reason, wanted) else { return nil }
            return base
        }
        guard from < controls.count else { return nil }
        for position in from..<controls.count {
            let control: ArchipelagoSearchControl = controls[position]
            let current: Int = value(base, control)
            for next in 0..<control.size where next != current {
                if let found = search(level, with(base, control, next), controls: controls, from: position + 1,
                                      left: left - 1, wanted: wanted) {
                    return found
                }
            }
        }
        return nil
    }

    /// The first catalog level (in order) with a setting blocked in the `wanted` way: within `startDepth` changed
    /// controls of its start (fewest first), else within `targetDepth` of its witness target (fewest first).
    static func blockProbe(_ curriculum: ArchipelagoCurriculum,
                           _ wanted: ArchipelagoBlockWanted) throws -> ArchipelagoBlockProbe {
        for entry in curriculum.entries where !entry.level.certifiedImpossible {
            let level: HarmonicArchipelagoLevel = entry.level
            let list: [ArchipelagoSearchControl] = controls(level)
            var found: ArchipelagoSettings? = nil
            for depth in 0...startDepth where found == nil && depth <= list.count {
                found = search(level, level.startSettings, controls: list, from: 0, left: depth, wanted: wanted)
            }
            for depth in 1...targetDepth where found == nil && depth <= list.count {
                found = search(level, entry.target, controls: list, from: 0, left: depth, wanted: wanted)
            }
            if let settings = found, let reason = HarmonicArchipelagoField.judge(level, settings: settings).reason {
                return ArchipelagoBlockProbe(wanted: wanted, index: entry.index, settings: settings, reason: reason,
                                             moves: distance(level, settings))
            }
        }
        throw ArchipelagoStateError.missing("a level blocked by \(wanted.rawValue) near its start or target")
    }

    /// The three block probes in `ArchipelagoBlockWanted` order, searched once per process.
    static let probed: Task<[ArchipelagoBlockProbe], any Error> = Task { () async throws -> [ArchipelagoBlockProbe] in
        let curriculum: ArchipelagoCurriculum = try catalog()
        var result: [ArchipelagoBlockProbe] = []
        for wanted in ArchipelagoBlockWanted.allCases { result.append(try blockProbe(curriculum, wanted)) }
        return result
    }

    /// The probe of `wanted`.
    static func probe(_ wanted: ArchipelagoBlockWanted) async throws -> ArchipelagoBlockProbe {
        for probe in try await probed.value where probe.wanted == wanted { return probe }
        throw ArchipelagoStateError.missing("probe \(wanted.rawValue)")
    }

    /// The build, started once per process.
    static let built: Task<[ArchipelagoNamedState], any Error> = Task { () async throws -> [ArchipelagoNamedState] in
        try await build()
    }

    /// The 12 states in the order of `names`, then the extra bases in the order of `extraNames`.
    static func everything() async throws -> [ArchipelagoNamedState] {
        try await built.value
    }

    /// The 12 states in the order of `names`.
    static func states() async throws -> [ArchipelagoNamedState] {
        Array(try await everything().prefix(names.count))
    }

    /// The state or extra base named `name`.
    static func state(_ name: String) async throws -> ArchipelagoNamedState {
        for named in try await everything() where named.name == name { return named }
        throw ArchipelagoStateError.missing("state \(name)")
    }

    /// `run` with the level of `probe` opened, its setting made with sets and committed.
    static func blocked(_ run: ArchipelagoCoreDriver, _ probe: ArchipelagoBlockProbe,
                        _ level: HarmonicArchipelagoLevel) throws -> ArchipelagoCoreDriver {
        var copy: ArchipelagoCoreDriver = run
        try copy.must("level.open", [Double(probe.index + 1)])
        try copy.set(probe.settings, on: level)
        try copy.must("play.commit")
        return copy
    }

    /// Builds the states: the settings, aided, tuned, set and out-of-moves states from a fresh core on ha-001; the
    /// others along one run that solves the 100 catalog witnesses in order (research D9).
    static func build() async throws -> [ArchipelagoNamedState] {
        let curriculum: ArchipelagoCurriculum = try catalog()
        let one: HarmonicArchipelagoLevel = try entry("ha-001").level
        if HarmonicArchipelagoField.judge(one, settings: one.startSettings).isSolved {
            throw ArchipelagoStateError.unexpected("ha-001 solves at its start; pick other states")
        }
        let island: Int = try firstAdjustable(one)
        let shape: ArchipelagoIsland = one.islands[island]
        guard shape.hasModeControl && shape.hasPhaseControl else {
            throw ArchipelagoStateError.unexpected("ha-001's first adjustable island lacks a mode or phase control")
        }
        let fresh: ArchipelagoCoreDriver = ArchipelagoCoreDriver(
            core: try await HarmonicArchipelagoExperienceCore.prepare(seed: 0))
        var settingsChanged: ArchipelagoCoreDriver = fresh
        try settingsChanged.must("settings.tutorial", [0])
        try settingsChanged.must("settings.clues", [2])
        var aided: ArchipelagoCoreDriver = fresh
        for _ in 0..<3 { try aided.must("hint.next") }
        var tuned: ArchipelagoCoreDriver = fresh
        try tuned.must("island.tunePhase", [Double(island), 1])
        // The last index of the island's mode list (or 0 when that is its start): a set to another mode.
        var setMode: ArchipelagoCoreDriver = fresh
        let last: Int = shape.modes.count - 1
        try setMode.must("island.setMode", [Double(island), Double(last != shape.startMode ? last : 0)])
        // A set to the current value costs one move and changes nothing: the budget of them, then a commit, fails.
        var outOfMoves: ArchipelagoCoreDriver = fresh
        for _ in 0..<one.budget { try outOfMoves.must("island.setMode", [Double(island), Double(shape.startMode)]) }
        try outOfMoves.must("play.commit")
        let stone: ArchipelagoBlockProbe = try await probe(.missedStone)
        let volume: ArchipelagoBlockProbe = try await probe(.touchedVolume)
        let crossing: ArchipelagoBlockProbe = try await probe(.crossing)
        var run: ArchipelagoCoreDriver = fresh
        var solved: ArchipelagoCoreDriver? = nil
        var blockedStone: ArchipelagoCoreDriver? = nil
        var blockedVolume: ArchipelagoCoreDriver? = nil
        var blockedCrossing: ArchipelagoCoreDriver? = nil
        var mid: ArchipelagoCoreDriver? = nil
        var twoStart: ArchipelagoCoreDriver? = nil
        var eightyTwoStart: ArchipelagoCoreDriver? = nil
        for entry in curriculum.entries {
            // Captured while the level is open and before it is solved.
            if entry.index == stone.index { blockedStone = try blocked(run, stone, entry.level) }
            if entry.index == volume.index { blockedVolume = try blocked(run, volume, entry.level) }
            if entry.index == crossing.index { blockedCrossing = try blocked(run, crossing, entry.level) }
            if entry.index == 22 {
                // ha-023 (3 islands, budget 5): a phase tune of its first adjustable island and a mode tune of its
                // second (or the first again), 2 moves, still playing.
                let adjustable: [Int] = entry.level.adjustableIslands
                guard let first = adjustable.first else { throw ArchipelagoStateError.unexpected("ha-023 is fixed") }
                let second: Int = adjustable.count > 1 ? adjustable[1] : first
                var copy: ArchipelagoCoreDriver = run
                try copy.must("level.open", [23])
                try copy.must("island.tunePhase", [Double(first), 1])
                try copy.must("island.tuneMode", [Double(second), 1])
                mid = copy
            }
            if entry.index == 1 || entry.index == 81 {
                var copy: ArchipelagoCoreDriver = run
                try copy.must("level.open", [Double(entry.index + 1)])
                if entry.index == 1 { twoStart = copy } else { eightyTwoStart = copy }
            }
            try run.solve(entry)
            if entry.index == 0 { solved = run }
        }
        guard let solved, let blockedStone, let blockedVolume, let blockedCrossing, let mid, let twoStart,
              let eightyTwoStart else {
            throw ArchipelagoStateError.missing("a state along the witness run")
        }
        let drivers: [ArchipelagoCoreDriver] = [fresh, mid, tuned, setMode, outOfMoves, blockedStone, blockedVolume,
                                                blockedCrossing, solved, run, aided, settingsChanged, twoStart,
                                                eightyTwoStart]
        let all: [String] = names + extraNames
        var states: [ArchipelagoNamedState] = []
        for index in 0..<all.count {
            states.append(ArchipelagoNamedState(name: all[index], driver: drivers[index]))
        }
        return states
    }
}

@Suite struct HarmonicArchipelagoSaveTests {
    typealias Core = HarmonicArchipelagoExperienceCore
    typealias Choice = VisualCoreExperience.AccessibilityChoice

    /// The top-level keys of a save, sorted.
    static let saveKeys: [String] = ["kept", "level", "play", "progress", "settings"]
    /// The keys of a save's play object, sorted.
    static let playKeys: [String] = ["aided", "lastTick", "modes", "movesSpent", "status", "steps"]

    /// The fixture file, parsed on each use (a small file; a stored static would not be Sendable).
    static var fixture: Result<[String: Any], ArchipelagoStateError> { loadFixture() }

    /// Loads Fixtures/save-fixtures.json from the test bundle as a plain JSON object.
    static func loadFixture() -> Result<[String: Any], ArchipelagoStateError> {
        guard let url = Bundle.module.url(forResource: "save-fixtures", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            return .failure(.missing("Fixtures/save-fixtures.json"))
        }
        do {
            let data: Data = try Data(contentsOf: url)
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return .failure(.missing("the fixture is not a JSON object"))
            }
            return .success(object)
        } catch {
            return .failure(.missing("unreadable fixture: \(error)"))
        }
    }

    /// The fixture's array `key` of objects.
    static func fixtureList(_ key: String) throws -> [[String: Any]] {
        let object: [String: Any] = try fixture.get()
        guard let list = object[key] as? [[String: Any]] else {
            throw ArchipelagoStateError.missing("fixture \(key)")
        }
        return list
    }

    /// The pinned SHA-256 of state `name` in the fixture.
    static func pinnedDigest(_ name: String) throws -> String {
        for spec in try fixtureList("states") where (spec["name"] as? String) == name {
            guard let pinned = spec["sha256"] as? String else {
                throw ArchipelagoStateError.missing("fixture sha256 of \(name)")
            }
            return pinned
        }
        throw ArchipelagoStateError.missing("fixture state \(name)")
    }

    /// Decodes `data` against the catalog (strict decode).
    static func decoded(_ data: Data,
                        _ catalog: ArchipelagoCurriculum) -> Result<HarmonicArchipelagoSave, ArchipelagoSaveRefusal> {
        do {
            return .success(try HarmonicArchipelagoSave.decode(data, catalog: catalog))
        } catch {
            return .failure(error)
        }
    }

    /// The refusal a fixture names, or nil for an unknown name.
    static func refusal(_ name: String, _ value: String) -> ArchipelagoSaveRefusal? {
        switch name {
        case "damaged": return .damaged
        case "tooLarge": return .tooLarge
        case "unknownLevel": return .unknownLevel(value)
        case "lockedLevel": return .lockedLevel(value)
        case "invalidPlay": return .invalidPlay
        case "statusMismatch": return .statusMismatch
        case "badSolution": return .badSolution(value)
        case "badSettings": return .badSettings
        default: return nil
        }
    }

    /// `value` with the edit at `path` applied: `set` puts `newValue` there (adding a key when missing), `remove`
    /// deletes the key or array element. An array index is a decimal string.
    static func edited(_ value: Any, path: ArraySlice<String>, op: String, newValue: Any?) throws -> Any {
        guard let key = path.first else { return newValue ?? NSNull() }
        let rest: ArraySlice<String> = path.dropFirst()
        if var object = value as? [String: Any] {
            if rest.isEmpty && op == "remove" {
                object[key] = nil
                return object
            }
            let child: Any = object[key] ?? NSNull()
            object[key] = try edited(child, path: rest, op: op, newValue: newValue)
            return object
        }
        if var array = value as? [Any], let index = Int(key), index >= 0, index < array.count {
            if rest.isEmpty && op == "remove" {
                array.remove(at: index)
                return array
            }
            array[index] = try edited(array[index], path: rest, op: op, newValue: newValue)
            return array
        }
        throw ArchipelagoStateError.missing("edit path \(Array(path))")
    }

    /// The JSON object of `data`.
    static func object(_ data: Data) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ArchipelagoStateError.unexpected("not a JSON object")
        }
        return object
    }

    /// `object` as compact JSON with sorted keys.
    static func serialized(_ object: Any) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
    }

    /// The encoded save of state `name`, parsed, edited at `path` to `value` and re-serialized.
    static func editedSave(_ name: String, path: [String], value: Any) async throws -> Data {
        let base: Any = try object(try await ArchipelagoSaveStates.state(name).driver.core.save.encoded())
        return try serialized(try edited(base, path: path[...], op: "set", newValue: value))
    }

    /// The JSON form of an action: its own synthesized JSON, parsed back into plain values.
    static func actionObject(_ action: HarmonicArchipelagoAction) throws -> Any {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try JSONSerialization.jsonObject(with: try encoder.encode(action))
    }

    /// The start play state of `level` (its start settings, tick 0, no move, playing).
    static func startState(_ level: HarmonicArchipelagoLevel) -> HarmonicArchipelagoState {
        HarmonicArchipelagoPlay(level: level).state
    }

    // MARK: - US1: the 12 states (T-011)

    /// One case per state (as in Prism Symphony, R03-G03-08): the time allowance applies to each case.
    @Test(arguments: ArchipelagoSaveStates.names)
    func twelveStatesEncodeCanonicallyAndRoundTrip(_ name: String) async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        #expect(try await ArchipelagoSaveStates.states().count == 12)
        #expect(HarmonicArchipelagoSave.schema == 2 && HarmonicArchipelagoSave.maxBytes == 65_536)
        #expect(HarmonicArchipelagoSave.keys == Set(Self.saveKeys))
        let named: ArchipelagoNamedState = try await ArchipelagoSaveStates.state(name)
        let save: HarmonicArchipelagoSave = named.driver.core.save
        let data: Data = save.encoded()
        #expect(data.count <= HarmonicArchipelagoSave.maxBytes, "\(name) size \(data.count)")
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"kept\":["), "\(name) starts with the first sorted key")
        #expect(!text.contains("\n") && !text.contains(": "), "\(name) is compact")
        let object: [String: Any] = try Self.object(data)
        #expect(object.keys.sorted() == Self.saveKeys, "\(name) keys")
        let play: [String: Any] = try #require(object["play"] as? [String: Any])
        #expect(play.keys.sorted() == Self.playKeys, "\(name) play keys")
        #expect((play["aided"] as? Bool) == save.aided, "\(name) play.aided")
        #expect((play["status"] as? String) == save.play.status.canonicalText, "\(name) canonical status text")
        #expect((play["modes"] as? [Int]) == save.play.settings.modes, "\(name) modes")
        #expect((play["steps"] as? [Int]) == save.play.settings.steps, "\(name) steps")
        #expect((play["movesSpent"] as? Int) == save.play.movesSpent, "\(name) moves")
        #expect((play["lastTick"] as? Int) == save.play.lastTick, "\(name) last tick")
        #expect((object["level"] as? String) == save.level, "\(name) level")
        let settings: [String: Any] = try #require(object["settings"] as? [String: Any])
        #expect(settings.keys.sorted() == ["clues", "tutorial"], "\(name) settings keys")
        let progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        #expect(try Self.serialized(progress) == save.progress.encoded(), "\(name) embeds the progress bytes")
        #expect(try Self.serialized(object) == data, "\(name) is sorted-key JSON")
        switch Self.decoded(data, catalog) {
        case .success(let decoded):
            #expect(decoded == save, "\(name) decodes equal")
            #expect(decoded.encoded() == data, "\(name) re-encodes byte for byte")
        case .failure(let refusal):
            Issue.record("\(name) refused: \(refusal.code)")
        }
        let hex: String = StableHash.sha256Hex(Array(data))
        print("PROBE save-digest \(name) \(hex)")
        let pinned: String = try Self.pinnedDigest(name)
        #expect(pinned == hex, "\(name) pinned save digest")
    }

    @Test func theStatesHoldTheirFacts() async throws {
        let first: ArchipelagoCurriculumEntry = try ArchipelagoSaveStates.entry("ha-001")
        let one: HarmonicArchipelagoLevel = first.level
        let island: Int = try ArchipelagoSaveStates.firstAdjustable(one)
        let start: ArchipelagoSettings = one.startSettings
        let fresh: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("fresh").driver.core.save
        #expect(fresh.level == "ha-001" && fresh.play == Self.startState(one) && !fresh.aided)
        #expect(fresh.progress.solved.isEmpty && fresh.progress.unaided.isEmpty && fresh.progress.cards.isEmpty)
        #expect(fresh.kept.isEmpty && fresh.settings == GuideSettings.standard)
        let mid: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("mid-ha-023").driver.core.save
        let midLevel: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-023").level
        #expect(midLevel.islands.count == 3 && midLevel.budget == 5, "ha-023 facts (the catalog)")
        #expect(mid.level == "ha-023" && mid.play.movesSpent == 2 && mid.play.status == .playing)
        #expect(mid.progress.solved.count == 22 && mid.kept.count == 22 && !mid.aided)
        let tuned: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("tuned-phase").driver.core.save
        #expect(tuned.play.movesSpent == 1 && tuned.play.status == .playing)
        let ring: Int = one.islands[island].steps
        #expect(tuned.play.settings.steps[island] == (start.steps[island] + 1) % ring, "a phase was tuned by +1")
        #expect(tuned.play.settings.modes == start.modes)
        let set: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("set-mode").driver.core.save
        #expect(set.play.movesSpent == 1 && set.play.settings.modes[island] != start.modes[island])
        #expect(set.play.settings.steps == start.steps)
        let out: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("out-of-moves").driver.core.save
        #expect(out.play.status == .failed(.noMovesLeft) && out.play.movesSpent == one.budget)
        #expect(out.play.settings == start)
        let names: [String] = ["blocked-missed-stone", "blocked-touched-volume", "blocked-crossing"]
        let prefixes: [String] = ["blocked missedStone ", "blocked touchedVolume ", "blocked crossing "]
        var found: [String] = []
        for position in 0..<names.count {
            let wanted: ArchipelagoBlockWanted = ArchipelagoBlockWanted.allCases[position]
            let probe: ArchipelagoBlockProbe = try await ArchipelagoSaveStates.probe(wanted)
            let save: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state(names[position]).driver.core.save
            let level: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry(save.level).level
            #expect(save.level == ArchipelagoSaveStates.id(probe.index + 1), "\(names[position]) level")
            #expect(save.play.status == .blocked(probe.reason), "\(names[position]): \(save.play.status)")
            #expect(save.play.status.canonicalText.hasPrefix(prefixes[position]), "\(names[position]) text")
            #expect(save.play.movesSpent == probe.moves && probe.moves < level.budget, "\(names[position]) moves")
            #expect(save.play.settings == probe.settings, "\(names[position]) settings")
            found.append("\(wanted.rawValue)=\(save.level):\(save.play.status.canonicalText):moves=\(probe.moves)")
        }
        // ha-001 has no volume and clearance 0, and its start does not solve: its start commit misses a stone.
        #expect(try await ArchipelagoSaveStates.probe(.missedStone).index == 0, "the missed stone is on ha-001")
        print("PROBE blocked-states", found.joined(separator: " "))
        let solved: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("solved").driver.core.save
        #expect(solved.play.status == .solved && solved.progress.solved == ["ha-001"])
        #expect(solved.progress.unaided == ["ha-001"], "a solve without hints is unaided")
        let kept: ArchipelagoKeptSolution = try #require(solved.kept.first)
        #expect(solved.kept.count == 1 && kept.level == "ha-001")
        let witness: [HarmonicArchipelagoAction] = ArchipelagoSaveStates.witnessActions(first)
        #expect(kept.moves == witness.count - 1 && kept.moves == first.tuneCount, "one tune per witness move")
        #expect(kept.actions.count == witness.count, "the witness tunes and one commit")
        var ticks: [Int] = []
        for action in kept.actions { ticks.append(action.tick) }
        #expect(ticks == Array(1...kept.actions.count), "kept ticks renumbered 1 … n")
        if case .commit = kept.actions[kept.actions.count - 1] {} else { Issue.record("the last kept is a commit") }
        let all: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("all-100").driver.core.save
        #expect(all.progress.solved.count == 100 && all.kept.count == 100 && all.level == "ha-100")
        #expect(all.progress.unaided.count == 100)
        #expect(ArchipelagoLevelList(progress: all.progress).allSolved)
        let aided: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("aided").driver.core.save
        #expect(aided.aided && aided.play == fresh.play && aided.level == fresh.level)
        #expect(aided.encoded() != fresh.encoded(), "the aided flag is in the save")
        let changed: HarmonicArchipelagoSave =
            try await ArchipelagoSaveStates.state("settings-changed").driver.core.save
        #expect(!changed.settings.tutorial && changed.settings.clues == Choice.off)
        #expect(changed.play == fresh.play && changed.progress == fresh.progress)
        var sortedLevels: [String] = []
        for solution in all.kept { sortedLevels.append(solution.level) }
        #expect(sortedLevels == sortedLevels.sorted(), "kept sorted by level")
    }

    @Test func theFixtureNamesTheTwelveStates() throws {
        let specs: [[String: Any]] = try Self.fixtureList("states")
        var names: [String] = []
        for spec in specs {
            names.append(try #require(spec["name"] as? String))
            let pinned: String = try #require(spec["sha256"] as? String)
            #expect(pinned.count == 64 && pinned.allSatisfy(\.isHexDigit), "a digest is 64 hex digits")
        }
        #expect(names == ArchipelagoSaveStates.names)
    }

    // MARK: - US2: migration (T-015)

    @Test func schemaOneProgressMigratesToSchemaTwo() throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        let fixtures: [[String: Any]] = try Self.fixtureList("migrations")
        #expect(fixtures.count == 6)
        #expect(Core.migrations.currentVersion == 2 && HarmonicArchipelagoSave.schema == 2)
        #expect(Core.schemaVersion == 2)
        for spec in fixtures {
            let name: String = try #require(spec["name"] as? String)
            let canonical: String = try #require(spec["canonical"] as? String)
            let progress: ArchipelagoProgress = try ArchipelagoProgress.decode(Data(canonical.utf8))
            if let pinned = spec["sha256"] as? String, pinned.count == 64 {
                #expect(progress.digest == pinned, "\(name): the copied fixture is the R03-G04-07 one")
            }
            let input: [String: Any] = try Self.object(Data(canonical.utf8))
            let chained: [String: Any] = try Core.migrations.migrate(input, from: 1)
            let direct: [String: Any] = try HarmonicArchipelagoSave.migrateOneToTwo(input)
            let data: Data = try Self.serialized(chained)
            #expect(data == (try Self.serialized(direct)), "\(name): the chain runs the one step")
            switch Self.decoded(data, catalog) {
            case .success(let save):
                let levelID: String = progress.last ?? "ha-001"
                let level: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry(levelID).level
                #expect(save.progress == progress, "\(name) progress kept")
                #expect(save.progress.solved == progress.solved && save.progress.unaided == progress.unaided)
                #expect(save.progress.cards == progress.cards && save.progress.tutorialStep == progress.tutorialStep)
                #expect(save.progress.encoded() == Data(canonical.utf8), "\(name) progress bytes kept")
                #expect(save.level == levelID, "\(name) level")
                #expect(save.play == Self.startState(level), "\(name) play at the level start")
                #expect(!save.aided, "\(name) unaided")
                #expect(save.kept.isEmpty && save.settings == GuideSettings.standard, "\(name) defaults")
                #expect(save.encoded() == data, "\(name) the migrated object is the canonical save")
            case .failure(let refusal):
                Issue.record("\(name) migrated save refused: \(refusal.code)")
            }
        }
    }

    @Test func newerAndDamagedSchemasAreRefused() throws {
        let fresh: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,\"unaided\":[]}"
        let input: [String: Any] = try Self.object(Data(fresh.utf8))
        #expect(throws: MigrationError.newerVersion(3)) {
            _ = try Core.migrations.migrate(input, from: 3)
        }
        // A schema 1 progress that fails its own decode (a duplicate level) fails the step.
        let duplicate: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[\"ha-001\",\"ha-001\"],"
            + "\"tutorialStep\":0,\"unaided\":[]}"
        let bad: [String: Any] = try Self.object(Data(duplicate.utf8))
        #expect(throws: (any Error).self) { _ = try HarmonicArchipelagoSave.migrateOneToTwo(bad) }
        #expect(throws: (any Error).self) { _ = try Core.migrations.migrate(bad, from: 1) }
        // A progress whose unaided level is not solved fails the step too.
        let unaided: String = "{\"cards\":[],\"last\":null,\"schema\":1,\"solved\":[],\"tutorialStep\":0,"
            + "\"unaided\":[\"ha-002\"]}"
        let notSolved: [String: Any] = try Self.object(Data(unaided.utf8))
        #expect(throws: (any Error).self) { _ = try HarmonicArchipelagoSave.migrateOneToTwo(notSolved) }
    }

    // MARK: - US2: malformed saves (T-015)

    @Test func malformedSavesAreRefusedWithTheirReasons() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        #expect(specs.count >= 10)
        var seen: Set<String> = []
        for spec in specs {
            let name: String = try #require(spec["name"] as? String)
            let refusalName: String = try #require(spec["refusal"] as? String)
            let value: String = (spec["value"] as? String) ?? ""
            let expected: ArchipelagoSaveRefusal = try #require(Self.refusal(refusalName, value), "\(name) refusal")
            let data: Data
            if let raw = spec["raw"] as? String {
                data = Data(raw.utf8)
            } else {
                let base: String = try #require(spec["base"] as? String)
                let edits: [[String: Any]] = try #require(spec["edits"] as? [[String: Any]])
                let saved: Data = try await ArchipelagoSaveStates.state(base).driver.core.save.encoded()
                var object: Any = try Self.object(saved)
                for edit in edits {
                    let op: String = try #require(edit["op"] as? String)
                    let path: [String] = try #require(edit["path"] as? [String])
                    object = try Self.edited(object, path: path[...], op: op, newValue: edit["value"])
                }
                data = try Self.serialized(object)
            }
            switch Self.decoded(data, catalog) {
            case .success:
                Issue.record("\(name) was accepted")
            case .failure(let refusal):
                #expect(refusal == expected, "\(name)")
                #expect(refusal.code == "r03-g04.save." + refusalName, "\(name) code")
                seen.insert(refusalName)
            }
        }
        // One per refusal reason except the size limit, which is generated below.
        let reasons: Set<String> = ["damaged", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                                    "badSolution", "badSettings"]
        #expect(seen == reasons)
    }

    @Test func counterexamplesOneAndTwoUseTheirNamedLevels() throws {
        // Counterexample 1 claims ha-002 solved at its start; counterexample 2 spends 15 moves on ha-082 (budget 14).
        let two: ArchipelagoCurriculumEntry = try ArchipelagoSaveStates.entry("ha-002")
        #expect(!HarmonicArchipelagoField.judge(two.level, settings: two.level.startSettings).isSolved)
        #expect(try ArchipelagoSaveStates.entry("ha-082").level.budget == 14)
        let specs: [[String: Any]] = try Self.fixtureList("malformed")
        var bases: [String: String] = [:]
        for spec in specs {
            if let name = spec["name"] as? String, let base = spec["base"] as? String { bases[name] = base }
        }
        #expect(bases["counterexample-1-ha-002-solved"] == "ha-002-start")
        #expect(bases["counterexample-2-ha-082-over-budget"] == "ha-082-start")
    }

    @Test func generatedMalformedSavesAreRefused() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        // A blocked status naming another reason than the judge gives is a status mismatch: the touched-volume
        // state claims a missed stone of a stone its level has.
        let volumeSave: HarmonicArchipelagoSave =
            try await ArchipelagoSaveStates.state("blocked-touched-volume").driver.core.save
        let volumeLevel: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry(volumeSave.level).level
        let stone: ArchipelagoStone = try #require(volumeLevel.stones.first, "the level has a stone")
        let claim: String = "blocked missedStone \(stone.bridge) \(stone.order)"
        let wrong: Data = try await Self.editedSave("blocked-touched-volume", path: ["play", "status"], value: claim)
        #expect(Self.decoded(wrong, catalog) == .failure(.statusMismatch), "a wrong blocked reason")
        // A mode index and a phase step at the end of their ranges are accepted (playing at any in-range settings).
        let one: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-001").level
        let island: Int = try ArchipelagoSaveStates.firstAdjustable(one)
        let lastMode: Int = one.islands[island].modes.count - 1
        let lastStep: Int = one.islands[island].steps - 1
        let modeEnd: Data = try await Self.editedSave("fresh", path: ["play", "modes", String(island)],
                                                      value: lastMode)
        switch Self.decoded(modeEnd, catalog) {
        case .success(let save): #expect(save.play.settings.modes[island] == lastMode)
        case .failure(let refusal): Issue.record("a mode index at the end of its list was refused: \(refusal.code)")
        }
        let stepEnd: Data = try await Self.editedSave("fresh", path: ["play", "steps", String(island)],
                                                      value: lastStep)
        switch Self.decoded(stepEnd, catalog) {
        case .success(let save): #expect(save.play.settings.steps[island] == lastStep)
        case .failure(let refusal): Issue.record("a phase step at the end of its ring was refused: \(refusal.code)")
        }
        // A fixed island's control at 1 is an invalid play (ha-023's fixed island, mid-level).
        let midLevel: HarmonicArchipelagoLevel = try ArchipelagoSaveStates.entry("ha-023").level
        let fixed: Int = try ArchipelagoSaveStates.firstFixed(midLevel)
        let fixedData: Data = try await Self.editedSave("mid-ha-023", path: ["play", "steps", String(fixed)],
                                                        value: 1)
        #expect(Self.decoded(fixedData, catalog) == .failure(.invalidPlay), "a fixed phase at step 1")
        // A kept solution above 64 actions (64 sets and a commit) is a bad solution in the strict decode.
        let start: Int = one.islands[island].startMode
        var long: [Any] = []
        for tick in 1...64 {
            long.append(try Self.actionObject(.setMode(island: island, index: start, tick: tick)))
        }
        long.append(try Self.actionObject(.commit(tick: 65)))
        let longData: Data = try await Self.editedSave("solved", path: ["kept", "0", "actions"], value: long)
        #expect(Self.decoded(longData, catalog) == .failure(.badSolution("ha-001")), "65 actions")
        // A duplicate kept level is a bad solution.
        let solved: Any = try Self.object(try await ArchipelagoSaveStates.state("solved").driver.core.save.encoded())
        let solvedKept: [Any] = try #require((solved as? [String: Any])?["kept"] as? [Any])
        let twice: Data = try Self.serialized(try Self.edited(solved, path: ["kept"], op: "set",
                                                              newValue: solvedKept + solvedKept))
        #expect(Self.decoded(twice, catalog) == .failure(.badSolution("ha-001")), "a duplicate kept level")
        // An unsorted kept list (the first two of mid-ha-023's 22 swapped) is a bad solution.
        let midData: Data = try await ArchipelagoSaveStates.state("mid-ha-023").driver.core.save.encoded()
        let mid: Any = try Self.object(midData)
        var midKept: [Any] = try #require((mid as? [String: Any])?["kept"] as? [Any])
        #expect(midKept.count >= 2)
        midKept.swapAt(0, 1)
        let unsorted: Data = try Self.serialized(try Self.edited(mid, path: ["kept"], op: "set", newValue: midKept))
        switch Self.decoded(unsorted, catalog) {
        case .failure(.badSolution): break
        case .failure(let refusal): Issue.record("an unsorted kept list gave \(refusal.code)")
        case .success: Issue.record("an unsorted kept list was accepted")
        }
        // The reconciling decode drops the bad entries instead and keeps the rest.
        let reconciled: (save: HarmonicArchipelagoSave, dropped: Int) =
            try HarmonicArchipelagoSave.decodeReconciling(longData, catalog: catalog)
        #expect(reconciled.dropped == 1 && reconciled.save.kept.isEmpty)
        #expect(reconciled.save.progress.solved == ["ha-001"], "the level stays solved")
    }

    @Test func theSizeLimitIsCheckedOnRawBytes() async throws {
        let catalog: ArchipelagoCurriculum = try ArchipelagoSaveStates.catalog()
        #expect(HarmonicArchipelagoSave.maxBytes == 65_536)
        let save: HarmonicArchipelagoSave = try await ArchipelagoSaveStates.state("fresh").driver.core.save
        // A valid save padded with trailing spaces to exactly 64 KiB is accepted (edge case); one byte more is not.
        var exact: Data = save.encoded()
        exact.append(Data(repeating: 0x20, count: HarmonicArchipelagoSave.maxBytes - exact.count))
        #expect(exact.count == 65_536)
        switch Self.decoded(exact, catalog) {
        case .success(let decoded): #expect(decoded == save)
        case .failure(let refusal): Issue.record("a save of exactly 65,536 bytes was refused: \(refusal.code)")
        }
        var over: Data = exact
        over.append(0x20)
        #expect(over.count == 65_537)
        #expect(Self.decoded(over, catalog) == .failure(.tooLarge))
        // Too large is decided before parsing: 65,537 bytes of garbage are too large, not damaged.
        let garbage: Data = Data(repeating: 0x7B, count: 65_537)
        #expect(Self.decoded(garbage, catalog) == .failure(.tooLarge))
        #expect(ArchipelagoSaveRefusal.tooLarge.code == "r03-g04.save.tooLarge")
    }

    @Test func refusalCodesAreStable() {
        #expect(ArchipelagoCodes.codePrefix == "r03-g04")
        let refusals: [ArchipelagoSaveRefusal] = [.damaged, .tooLarge, .unknownLevel("ha-101"), .lockedLevel("ha-005"),
                                                  .invalidPlay, .statusMismatch, .badSolution("ha-001"), .badSettings]
        let names: [String] = ["damaged", "tooLarge", "unknownLevel", "lockedLevel", "invalidPlay", "statusMismatch",
                               "badSolution", "badSettings"]
        for index in 0..<refusals.count { #expect(refusals[index].code == "r03-g04.save." + names[index]) }
    }
}
