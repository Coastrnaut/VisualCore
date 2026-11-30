// StarlightSurveyorsPersistenceTests — feature 547 (R02-G25-07) T-R02G2507-004, agent C (FR-R02G2507-001 … 003, 005,
// 007; SC-R02G2507-001 … 003; clarifications Q1 … Q5), modelled on feature 537's CrystalQuarryPersistenceTests. Host
// checks of Starlight Surveyors' persistence through the adapter core:
//   - 500 seeded reachable states (random walks from seeded openings of gimbal.turn, zoom.step, checkpoint.lock,
//     checkpoint.unlock and alignment.commit (any of them may be refused; a commit may fail the level), play.undo,
//     play.redo, a grabbed ring and a preview (presentation), level.next, level.select, mode.daily, mode.practice,
//     mode.campaign, tutorial.dismiss, settings.sound on and off, certified wins played from the certified actions
//     with and without detours, and replay start, step and stop) round-trip through `snapshotPayload()` and
//     `restore(payload:seed:)` with equal states, digests, progress, mode, tutorial step and sound choice, the
//     presentation at its defaults, identical payload bytes and nothing dropped; toggling the sound choice changes the
//     state and the payload but never the digest;
//   - 100 seeded states as schema-1 payloads `{level, records}` and 100 as schema-2 payloads (the schema-3 payload
//     without `sound` and with `trace` and `verified` removed from each solved entry) migrate through
//     `Core.migrations.migrate(_:from:)` (the same object as `migratedToSchemaTwo` / `migratedToSchemaThree`, and the
//     engine's chain for an envelope of that schema) and restore with the level, the records and the progress kept
//     (schema 1: feature 545's rule — no won levels, levels up to the restored one open, campaign, the first tutorial
//     step; schema 2: the frontier, the won levels, actions spent and stars kept, every result unverified with an
//     empty trace), the sound off;
//   - 200 seeded saves with won levels: honest traced results (and honest untraced ones) survive restore; edited ones
//     (stars changed, actions spent below the turns and zooms the trace spends, a trace step changed (the first turn's
//     direction flipped, or the first turn removed), an illegal trace (an unlock with nothing locked first), an action
//     after the commit, the commit removed, a failing trace (the commit alone: a certified start never wins), an
//     unlock-holding trace (a lock and an unlock first), an overlong trace (65 actions) and a verified result without
//     a trace) are dropped and counted in `reconciliationDropped`, the frontier unchanged;
//   - damaged payloads (not JSON, truncated, a missing or mistyped field, invalid progress, an unknown trace action, an
//     unknown mode, a daily or replay mode naming another level, an unknown tutorial step, a saved replay that is not
//     on its trace) are refused `damaged`, a level outside 1 … 100 `levelNumber`, and a schema-4 payload is refused by
//     the chain and by the engine (`snapshot.newer-schema`), which keeps its earlier state;
//   - the shared `SavedStateStore` saves the envelope atomically and loads it back to an equal state, quarantines an
//     unreadable state file before writing over it, and hands a schema-4 file to the engine, which refuses it with
//     the code `snapshot.newer-schema`;
//   - FR-R02G2507-005: the same save restores twice to equal digests, states and payloads; the daily level depends
//     only on the date given (the same date twice agrees, with the count made here with Foundation's UTC calendar, and
//     from every state the adapter opens the same daily level), and 100 consecutive days visit all 100 levels.
// Synthetic data, explicit types, plain loops, no sleep, no clock, no wall-clock assert. The states come from a
// SplitMix64 generator seeded with 5_470 plus a stream number (one stream per group); edited saves are made by editing
// the payload's JSON, as a tampered file would be. A fresh play already holds its begin (and, on the tutorial levels
// 1 … 3, dismissTutorial) records, so record counts are compared through plays, never against empty. Certifying a
// level runs the solver once per process, so each group walks a pool of five levels (the daily dates, level selects
// and openings drawn from it; level.next and a frontier may reach a few more) and stays well under 10 s.
import Foundation
import Testing
@testable import StarlightSurveyorsCore
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

/// A small deterministic integer generator (SplitMix64), so the seeded states depend on this file alone.
struct StarlightSurveyorsPersistenceRandom {
    /// The generator's state.
    private var state: UInt64

    /// A generator seeded with `seed`.
    init(seed: UInt64) {
        state = seed
    }

    /// The next 64-bit value.
    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z: UInt64 = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A value in 0 ..< `bound` (bound > 0).
    mutating func below(_ bound: Int) -> Int {
        Int(next() % UInt64(bound))
    }

    /// A value in `range`.
    mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + below(range.count)
    }
}

/// Feature 547's host checks of Starlight Surveyors' persistence (see the file header).
@Suite struct StarlightSurveyorsPersistenceTests {
    /// The adapter core.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The campaign progress.
    typealias Progress = StarlightSurveyorsProgress
    /// This file's generator.
    typealias Random = StarlightSurveyorsPersistenceRandom
    /// A kernel action.
    typealias Action = StarlightSurveyorsAction
    /// The kernel's play.
    typealias Play = StarlightSurveyorsPlay
    /// A gimbal axis.
    typealias Axis = StarlightSurveyorsAxis

    /// The seed of every generator in this file (each stream adds its own number).
    static let baseSeed: UInt64 = 5_470

    /// The days from 1970-01-01 to 2026-01-01 (20 454), the daily epoch.
    static let epochDays: Int = 20_454

    /// The daily level's multiplier (9).
    static let dailyMultiplier: Int = 9

    /// The inverse of the multiplier modulo 100: 9 × 89 = 801 ≡ 1 (mod 100).
    static let dailyInverse: Int = 89

    /// The kinds of edit made to a saved result.
    enum Edit: CaseIterable {
        /// The stars changed.
        case stars
        /// Actions spent below the turns and zooms the trace spends.
        case actionsBelowTrace
        /// One step changed: the first turn's direction flipped.
        case stepFlipped
        /// One step removed: the first turn (the certified plan is minimal, so one turn fewer never wins).
        case stepRemoved
        /// An unlock with nothing locked put first (never legal).
        case illegal
        /// An action appended after the commit (a won play takes no further action).
        case afterCommit
        /// The final commit removed.
        case commitRemoved
        /// The trace replaced by the commit alone, which fails.
        case failing
        /// A lock and an unlock put first (an unlock never verifies).
        case unlockHolding
        /// The trace padded to 65 actions.
        case overlong
        /// The trace removed while the result stays marked verified.
        case verifiedWithoutTrace
    }

    // MARK: Helpers

    /// The digest of `core` as the engine computes it.
    static func digest(_ core: Core) throws -> StateDigest {
        var builder: DigestBuilder = DigestBuilder(domain: Core.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish()
    }

    /// An action of `control` with `values`.
    static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// The adapter action of a kernel action.
    static func act(_ kernel: Action) -> ExperienceAction {
        switch kernel {
        case .turn(let axis, let step): return Self.act("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step): return Self.act("zoom.step", [Double(step.rawValue)])
        case .lock: return Self.act("checkpoint.lock")
        case .unlock: return Self.act("checkpoint.unlock")
        case .commit: return Self.act("alignment.commit")
        }
    }

    /// The certified actions of level `number`: the solver's turns, zooms and locks, then the commit (the witness's
    /// actions, `StarlightSurveyorsSolver.actions(_:)`).
    static func certifiedActions(_ number: Int) throws -> [Action] {
        StarlightSurveyorsSolver.actions(try Core.generated(number: number).solution.moves)
    }

    /// The certified length of level `number` (the stars' reference: the solution's turns and zooms).
    static func certifiedLength(_ number: Int) throws -> Int {
        Progress.certifiedLength(try Core.generated(number: number).solution.moves)
    }

    /// The five levels of the pool starting at `first` (clamped to 1 … 100).
    static func pool(_ first: Int) -> [Int] {
        var levels: [Int] = []
        var level: Int = min(max(first, 1), 96)
        while levels.count < 5 {
            levels.append(level)
            level += 1
        }
        return levels
    }

    /// The proleptic Gregorian UTC calendar of Foundation (independent of the code under test).
    static func utcCalendar() throws -> Calendar {
        var calendar: Calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        return calendar
    }

    /// The date `offset` days after 2026-01-01 as `[year, month, day]`, counted with Foundation's UTC calendar.
    static func date(offset: Int, _ calendar: Calendar) throws -> [Int] {
        let date: Date = Date(timeIntervalSince1970: Double(Self.epochDays + offset) * 86_400)
        let parts: DateComponents = calendar.dateComponents([.year, .month, .day], from: date)
        return [try #require(parts.year), try #require(parts.month), try #require(parts.day)]
    }

    /// The days from 1970-01-01 to a date, counted with Foundation's UTC calendar.
    static func foundationDays(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) throws -> Int {
        let date: Date = try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
        return Int((date.timeIntervalSince1970 / 86_400).rounded())
    }

    /// The daily level of a date by the rule, counted here: (days since 2026-01-01 × 9) mod 100 + 1.
    static func expectedDaily(_ year: Int, _ month: Int, _ day: Int, _ calendar: Calendar) throws -> Int {
        let days: Int = try Self.foundationDays(year, month, day, calendar) - Self.epochDays
        return ((days * Self.dailyMultiplier) % 100 + 100) % 100 + 1
    }

    /// For every level 1 … 100 (index level − 1) a date whose daily level it is, as `mode.daily` values:
    /// 9 × 89 ≡ 1 (mod 100), so level `l` is the daily level of day ((l − 1) × 89) mod 100 after 2026-01-01.
    static func dailyDates() throws -> [[Double]] {
        let calendar: Calendar = try Self.utcCalendar()
        var dates: [[Double]] = []
        for level in 1...100 {
            let parts: [Int] = try Self.date(offset: ((level - 1) * Self.dailyInverse) % 100, calendar)
            dates.append([Double(parts[0]), Double(parts[1]), Double(parts[2])])
        }
        return dates
    }

    /// The payload's JSON object.
    static func object(_ payload: Data) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: payload) as? [String: Any])
    }

    /// The JSON data of `object`.
    static func data(_ object: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    /// The JSON value of a kernel action, as the payload encodes it.
    static func json(_ kernel: Action) throws -> Any {
        try JSONSerialization.jsonObject(with: try JSONEncoder().encode(kernel), options: [.fragmentsAllowed])
    }

    /// The kernel actions of a trace's JSON value.
    static func actions(_ trace: [Any]) throws -> [Action] {
        let data: Data = try JSONSerialization.data(withJSONObject: trace)
        return try JSONDecoder().decode([Action].self, from: data)
    }

    /// A fresh campaign play of certified level `level`, as an opening holds it (begun, its tutorial dismissed).
    static func freshPlay(level: Int) throws -> Play {
        try Core.freshPlay(of: try Core.generated(number: level).level)
    }

    /// A fresh campaign play of certified level `level` with `trace` applied (the kernel refusing nothing).
    static func played(level: Int, trace: [Action]) throws -> Play {
        var play: Play = try Self.freshPlay(level: level)
        for action in trace {
            try play.apply(action, expecting: play.fingerprint)
        }
        return play
    }

    /// The turns and zooms of `trace` (the actions it spends).
    static func spends(_ trace: [Action]) -> Int {
        var count: Int = 0
        for action in trace {
            switch action {
            case .turn, .zoom: count += 1
            case .lock, .unlock, .commit: break
            }
        }
        return count
    }

    /// A random step: down or up.
    static func randomStep(_ random: inout Random) -> Double {
        random.below(2) == 0 ? -1 : 1
    }

    /// One random kernel action on the current play: a turn (30 %, any axis, so a fixed gimbal may be refused), a zoom
    /// (12 %), a lock (14 %), an unlock (8 %), the commit (8 %), undo (16 %) or redo (12 %). A refused action changes
    /// nothing.
    static func randomKernel(_ core: inout Core, _ random: inout Random) {
        let roll: Int = random.below(100)
        if roll < 30 {
            let axis: Double = Double(random.below(3))
            _ = core.apply(Self.act("gimbal.turn", [axis, Self.randomStep(&random)]))
        } else if roll < 42 {
            _ = core.apply(Self.act("zoom.step", [Self.randomStep(&random)]))
        } else if roll < 56 {
            _ = core.apply(Self.act("checkpoint.lock"))
        } else if roll < 64 {
            _ = core.apply(Self.act("checkpoint.unlock"))
        } else if roll < 72 {
            _ = core.apply(Self.act("alignment.commit"))
        } else if roll < 88 {
            _ = core.apply(Self.act("play.undo"))
        } else {
            _ = core.apply(Self.act("play.redo"))
        }
    }

    /// One random presentation change: a ring grabbed or let go, or a single-step preview shown or cleared (never in
    /// `==`, the digest or the payload).
    static func randomPresentation(_ core: inout Core, _ random: inout Random) {
        let roll: Int = random.below(4)
        if roll == 0 {
            core.grab(nil)
        } else if roll == 1 {
            core.grab(Axis(rawValue: random.below(3)))
        } else if roll == 2 {
            core.clearPreview()
        } else {
            let axis: Axis = Axis(rawValue: random.below(3)) ?? .x
            core.setPreview([Action.turn(axis, .up)])
        }
    }

    /// Re-opens the current level fresh in its mode (campaign, practice or daily), then plays its certified actions
    /// (the commit last), optionally after a detour (`1`: the first action and its undo, one more action spent when it
    /// is a turn or zoom; `2`: the first action, its undo and its redo, the rest after it). The winning trace is
    /// always the certified one. Does nothing in replay mode.
    static func win(_ core: inout Core, detour: Int, dates: [[Double]]) throws {
        switch core.mode {
        case .replay:
            return
        case .practice:
            #expect(core.apply(Self.act("mode.practice")) == .accepted)
        case .campaign:
            #expect(core.apply(Self.act("mode.campaign")) == .accepted)
        case .daily(let level):
            #expect(core.apply(Self.act("mode.daily", dates[level - 1])) == .accepted)
        }
        let steps: [Action] = try Self.certifiedActions(core.levelNumber)
        try #require(steps.count >= 2 && steps.last == .commit)
        var rest: [Action] = steps
        switch detour {
        case 1:
            #expect(core.apply(Self.act(steps[0])) == .accepted)
            #expect(core.apply(Self.act("play.undo")) == .accepted)
        case 2:
            #expect(core.apply(Self.act(steps[0])) == .accepted)
            #expect(core.apply(Self.act("play.undo")) == .accepted)
            #expect(core.apply(Self.act("play.redo")) == .accepted)
            rest.removeFirst()
        default:
            break
        }
        for kernel in rest {
            let result: ActionResult = core.apply(Self.act(kernel))
            #expect(result == .accepted, "level \(core.levelNumber) \(kernel)")
        }
        #expect(core.play.stage == .won, "level \(core.levelNumber)")
    }

    /// The won levels of `core` whose results are verified.
    static func verifiedLevels(_ core: Core) -> [Int] {
        var levels: [Int] = []
        for level in core.progress.solved.keys.sorted() where core.progress.solved[level]?.verified == true {
            levels.append(level)
        }
        return levels
    }

    /// One random action on `core` within the level pool `levels`; level and mode changes and wins are rarer than
    /// kernel actions.
    static func randomStep(_ core: inout Core, _ random: inout Random, dates: [[Double]], levels: [Int]) throws {
        let roll: Int = random.below(100)
        if case .replay = core.mode {
            if roll < 56 {
                _ = core.apply(Self.act("replay.step"))
            } else if roll < 70 {
                _ = core.apply(Self.act("replay.stop"))
            } else if roll < 78 {
                _ = core.apply(Self.act("tutorial.dismiss"))
            } else if roll < 86 {
                Self.randomPresentation(&core, &random)
            } else if roll < 94 {
                _ = core.apply(Self.act("settings.sound", [Double(random.below(2))]))
            } else {
                // Refused during replay (`r02-g25.replay`), changing nothing.
                _ = core.apply(Self.act("alignment.commit"))
            }
            return
        }
        if roll < 42 {
            Self.randomKernel(&core, &random)
        } else if roll < 45 {
            Self.randomPresentation(&core, &random)
        } else if roll < 48 {
            _ = core.apply(Self.act("level.next"))
        } else if roll < 52 {
            _ = core.apply(Self.act("level.select", [Double(levels[random.below(levels.count)])]))
        } else if roll < 55 {
            _ = core.apply(Self.act("mode.practice"))
        } else if roll < 58 {
            _ = core.apply(Self.act("mode.campaign"))
        } else if roll < 61 {
            _ = core.apply(Self.act("mode.daily", dates[levels[random.below(levels.count)] - 1]))
        } else if roll < 64 {
            _ = core.apply(Self.act("tutorial.dismiss"))
        } else if roll < 71 {
            _ = core.apply(Self.act("settings.sound", [Double(random.below(2))]))
        } else if roll < 87 {
            try Self.win(&core, detour: random.below(3), dates: dates)
        } else {
            let verified: [Int] = Self.verifiedLevels(core)
            let level: Int = verified.isEmpty
                ? levels[random.below(levels.count)] : verified[random.below(verified.count)]
            _ = core.apply(Self.act("replay.start", [Double(level)]))
        }
    }

    /// A seeded reachable state: prepared on a level of `levels`, then 0 … 14 random actions.
    static func reachable(_ random: inout Random, dates: [[Double]],
                          levels: [Int]) async throws -> (core: Core, seed: UInt64) {
        let seed: UInt64 = UInt64(levels[random.below(levels.count)] - 1)
        var core: Core = try await Core.prepare(seed: seed)
        let count: Int = random.int(0...14)
        for _ in 0..<count { try Self.randomStep(&core, &random, dates: dates, levels: levels) }
        return (core, seed)
    }

    /// A seeded state with 1 … 3 certified wins (some daily, the rest in campaign) from a level of `levels`, moved on
    /// with level.next after each, and the sound on or off.
    static func winner(_ random: inout Random, dates: [[Double]],
                       levels: [Int]) async throws -> (core: Core, seed: UInt64) {
        let seed: UInt64 = UInt64(levels[random.below(levels.count)] - 1)
        var core: Core = try await Core.prepare(seed: seed)
        let wins: Int = random.int(1...3)
        for _ in 0..<wins {
            if random.below(4) == 0 {
                _ = core.apply(Self.act("mode.daily", dates[levels[random.below(levels.count)] - 1]))
            } else if core.mode != .campaign {
                _ = core.apply(Self.act("mode.campaign"))
            }
            try Self.win(&core, detour: random.below(3), dates: dates)
            _ = core.apply(Self.act("level.next"))
        }
        _ = core.apply(Self.act("settings.sound", [Double(random.below(2))]))
        return (core, seed)
    }

    /// The table of daily dates names every level: `dailyDates()[l − 1]` is a date whose daily level is `l`.
    @Test func theDailyDatesTableNamesEveryLevel() throws {
        #expect((Self.dailyMultiplier * Self.dailyInverse) % 100 == 1)
        let dates: [[Double]] = try Self.dailyDates()
        #expect(dates.count == 100)
        for level in 1...100 {
            let date: [Double] = dates[level - 1]
            let daily: Int? = Progress.dailyLevel(year: Int(date[0]), month: Int(date[1]), day: Int(date[2]))
            #expect(daily == level, "level \(level) \(date)")
        }
    }

    // MARK: SC-R02G2507-001 — 500 seeded reachable states round-trip

    /// Round-trips `count` seeded states of generator stream `stream` on the level pool `levels`; returns how many
    /// verified results, replay, daily, practice and sound-on states they carried.
    static func roundTrips(stream: UInt64, count: Int, levels: [Int]) async throws
        -> (verified: Int, replays: Int, dailies: Int, practices: Int, sounds: Int) {
        let dates: [[Double]] = try Self.dailyDates()
        var random: Random = Random(seed: Self.baseSeed &+ stream)
        var verified: Int = 0
        var replays: Int = 0
        var dailies: Int = 0
        var practices: Int = 0
        var sounds: Int = 0
        for index in 0..<count {
            let state: (core: Core, seed: UInt64) = try await Self.reachable(&random, dates: dates, levels: levels)
            let payload: Data = try state.core.snapshotPayload()
            let restored: Core = try Core.restore(payload: payload, seed: state.seed)
            let digest: StateDigest = try Self.digest(state.core)
            let restoredDigest: StateDigest = try Self.digest(restored)
            #expect(restored == state.core, "stream \(stream) state \(index)")
            #expect(restoredDigest == digest, "stream \(stream) state \(index)")
            #expect(restored.progress == state.core.progress && restored.mode == state.core.mode)
            #expect(restored.levelNumber == state.core.levelNumber, "stream \(stream) state \(index)")
            #expect(restored.tutorial == state.core.tutorial, "stream \(stream) state \(index)")
            #expect(restored.soundOn == state.core.soundOn, "stream \(stream) state \(index)")
            #expect(restored.play.records == state.core.play.records, "stream \(stream) state \(index)")
            #expect(restored.replayPosition == state.core.replayPosition, "stream \(stream) state \(index)")
            #expect(restored.replayLength == state.core.replayLength, "stream \(stream) state \(index)")
            #expect(restored.grabbed == nil && restored.previewed == nil, "stream \(stream) state \(index)")
            #expect(restored.reconciliationDropped == 0, "stream \(stream) state \(index)")
            let again: Data = try restored.snapshotPayload()
            #expect(again == payload, "stream \(stream) state \(index)")
            // The sound choice is state but never digested: toggling it changes `==` and the payload, not the digest.
            var toggled: Core = state.core
            let flipped: Double = state.core.soundOn ? 0 : 1
            let toggleResult: ActionResult = toggled.apply(Self.act("settings.sound", [flipped]))
            #expect(toggleResult == .accepted, "stream \(stream) state \(index)")
            #expect(toggled.soundOn != state.core.soundOn && toggled != state.core, "stream \(stream) \(index)")
            let toggledDigest: StateDigest = try Self.digest(toggled)
            #expect(toggledDigest == digest, "stream \(stream) state \(index)")
            let toggledPayload: Data = try toggled.snapshotPayload()
            #expect(toggledPayload != payload, "stream \(stream) state \(index)")
            let toggledRestored: Core = try Core.restore(payload: toggledPayload, seed: state.seed)
            #expect(toggledRestored == toggled && toggledRestored.soundOn == toggled.soundOn)
            let toggledRestoredDigest: StateDigest = try Self.digest(toggledRestored)
            #expect(toggledRestoredDigest == digest, "stream \(stream) state \(index)")
            for result in state.core.progress.solved.values where result.verified { verified += 1 }
            if state.core.soundOn { sounds += 1 }
            switch state.core.mode {
            case .replay: replays += 1
            case .daily: dailies += 1
            case .practice: practices += 1
            case .campaign: break
            }
        }
        return (verified, replays, dailies, practices, sounds)
    }

    /// States 25 × group + 1 … 25 × group + 25 of the 500 (twenty groups, one generator stream and one pool of five
    /// levels each — levels 5 × group + 1 … 5 × group + 5, so the groups cover all 100 levels — each well under 10 s).
    @Test(arguments: Array(0..<20))
    func fiveHundredSeededStatesRoundTrip(group: Int) async throws {
        let totals: (verified: Int, replays: Int, dailies: Int, practices: Int, sounds: Int) =
            try await Self.roundTrips(stream: UInt64(101 + group), count: 25, levels: Self.pool(5 * group + 1))
        // Every state also round-trips with its sound choice flipped, so both choices are checked in every state.
        #expect(totals.verified > 0 && totals.sounds < 25, "group \(group)")
        #expect(totals.dailies + totals.practices + totals.replays > 0, "group \(group)")
    }

    // MARK: SC-R02G2507-002 — schema 1 and schema 2 payloads migrate

    /// An engine prepared with seed 0 and active, ready to restore envelopes.
    static func activeEngine() async throws -> ExperienceEngine<Core> {
        let id: ExperienceID = try #require(ExperienceID(rawValue: Core.experienceID))
        var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: id)
        try await engine.prepare(seed: 0)
        try engine.activate()
        return engine
    }

    /// Restores `object` as an envelope of schema `version` (seed `seed`, digest `digest`) through `engine`; returns
    /// the engine's core.
    static func engineRestore(_ engine: inout ExperienceEngine<Core>, _ object: [String: Any], version: Int,
                              seed: UInt64, digest: StateDigest) throws -> Core {
        let id: ExperienceID = try #require(ExperienceID(rawValue: Core.experienceID))
        let envelope: ExperienceSnapshot = try ExperienceSnapshot(experience: id, schemaVersion: version, seed: seed,
                                                                  stepIndex: 0, digest: digest,
                                                                  payload: try Self.data(object))
        try engine.restore(envelope)
        return try #require(engine.core)
    }

    /// The schema version this build writes is 3, its digest domain v3, and its chain carries the steps 1 → 2 and
    /// 2 → 3.
    @Test func theSnapshotIsSchemaThree() throws {
        #expect(Core.schemaVersion == 3)
        #expect(Core.migrations.currentVersion == 3)
        #expect(Core.digestDomain == "r02-g25.starlight-surveyors.v3")
    }

    /// Migrates `count` seeded schema-1 payloads `{level, records}` of generator stream `stream` (campaign plays of
    /// random turns, zooms, locks, unlocks, commits, undo and redo on the level pool `levels`, some with the sound on
    /// before saving).
    static func schemaOne(stream: UInt64, count: Int, levels: [Int]) async throws {
        var random: Random = Random(seed: Self.baseSeed &+ stream)
        var engine: ExperienceEngine<Core> = try await Self.activeEngine()
        for index in 0..<count {
            let seed: UInt64 = UInt64(levels[random.below(levels.count)] - 1)
            var core: Core = try await Core.prepare(seed: seed)
            let steps: Int = random.int(0...10)
            for _ in 0..<steps { Self.randomKernel(&core, &random) }
            if random.below(2) == 0 { _ = core.apply(Self.act("settings.sound", [1])) }
            let full: [String: Any] = try Self.object(try core.snapshotPayload())
            var old: [String: Any] = [:]
            old["level"] = full["level"]
            old["records"] = full["records"]
            let chained: [String: Any] = try Core.migrations.migrate(old, from: 1)
            let stepwise: [String: Any] = try Core.migratedToSchemaThree(try Core.migratedToSchemaTwo(old))
            let chainedData: Data = try Self.data(chained)
            let stepwiseData: Data = try Self.data(stepwise)
            #expect(chainedData == stepwiseData, "stream \(stream) state \(index)")
            #expect((chained["sound"] as? Bool) == false, "stream \(stream) state \(index)")
            let restored: Core = try Core.restore(payload: chainedData, seed: seed)
            var expected: Progress = Progress()
            expected.open(through: core.levelNumber)
            let initialStep: StarlightSurveyorsTutorialStep = StarlightSurveyorsTutorialStep.initial(
                level: core.levelNumber)
            #expect(restored.levelNumber == core.levelNumber, "stream \(stream) state \(index)")
            #expect(restored.play.records == core.play.records && restored.play == core.play)
            #expect(restored.mode == .campaign && restored.progress == expected, "stream \(stream) state \(index)")
            #expect(restored.tutorial == initialStep, "stream \(stream) state \(index)")
            #expect(!restored.soundOn && restored.reconciliationDropped == 0, "stream \(stream) state \(index)")
            if core.progress.solved.isEmpty {
                // Without a win the schema-1 state's progress is exactly what migration rebuilds.
                let restoredDigest: StateDigest = try Self.digest(restored)
                let coreDigest: StateDigest = try Self.digest(core)
                #expect(restored.progress == core.progress, "stream \(stream) state \(index)")
                #expect(restoredDigest == coreDigest, "stream \(stream) state \(index)")
            }
            // The engine restores a schema-1 envelope alike.
            let restoredDigest: StateDigest = try Self.digest(restored)
            let viaEngine: Core = try Self.engineRestore(&engine, old, version: 1, seed: seed, digest: restoredDigest)
            let engineDigest: StateDigest = try Self.digest(viaEngine)
            #expect(viaEngine == restored && !viaEngine.soundOn, "stream \(stream) state \(index)")
            #expect(engineDigest == restoredDigest, "stream \(stream) state \(index)")
        }
    }

    /// Schema-1 payloads 25 × group + 1 … 25 × group + 25 of the 100 (pools at levels 1, 26, 51 and 76).
    @Test(arguments: Array(0..<4))
    func schemaOnePayloadsMigrate(group: Int) async throws {
        try await Self.schemaOne(stream: UInt64(11 + group), count: 25, levels: Self.pool(25 * group + 1))
    }

    /// The schema-2 object of a schema-3 payload: no `sound`, and `trace` and `verified` removed from each solved
    /// entry.
    static func schemaTwoObject(_ payload: Data) throws -> [String: Any] {
        var object: [String: Any] = try Self.object(payload)
        object["sound"] = nil
        var progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        let solved: [[String: Any]] = try #require(progress["solved"] as? [[String: Any]])
        var stripped: [[String: Any]] = []
        for var entry in solved {
            entry["trace"] = nil
            entry["verified"] = nil
            stripped.append(entry)
        }
        progress["solved"] = stripped
        object["progress"] = progress
        return object
    }

    /// Migrates `count` seeded schema-2 payloads of generator stream `stream` (states with won levels on the level pool
    /// `levels`, the sound on or off before saving); returns how many results were carried over.
    static func schemaTwo(stream: UInt64, count: Int, levels: [Int]) async throws -> Int {
        let dates: [[Double]] = try Self.dailyDates()
        var random: Random = Random(seed: Self.baseSeed &+ stream)
        var engine: ExperienceEngine<Core> = try await Self.activeEngine()
        var results: Int = 0
        let noReplay: ActionResult = .rejected(.rule(code: StarlightSurveyorsExperienceRule.noReplay))
        for index in 0..<count {
            var state: (core: Core, seed: UInt64) = try await Self.winner(&random, dates: dates, levels: levels)
            let steps: Int = random.int(0...4)
            for _ in 0..<steps { try Self.randomStep(&state.core, &random, dates: dates, levels: levels) }
            let core: Core = state.core
            #expect(!core.progress.solved.isEmpty, "stream \(stream) state \(index)")
            let object: [String: Any] = try Self.schemaTwoObject(try core.snapshotPayload())
            let chained: [String: Any] = try Core.migrations.migrate(object, from: 2)
            let stepwise: [String: Any] = try Core.migratedToSchemaThree(object)
            let chainedData: Data = try Self.data(chained)
            let stepwiseData: Data = try Self.data(stepwise)
            #expect(chainedData == stepwiseData, "stream \(stream) state \(index)")
            #expect((chained["sound"] as? Bool) == false, "stream \(stream) state \(index)")
            let restored: Core = try Core.restore(payload: chainedData, seed: state.seed)
            let restoredLevels: [Int] = restored.progress.solved.keys.sorted()
            let savedLevels: [Int] = core.progress.solved.keys.sorted()
            #expect(restored.progress.frontier == core.progress.frontier, "stream \(stream) state \(index)")
            #expect(restoredLevels == savedLevels, "stream \(stream) state \(index)")
            for (level, result) in core.progress.solved {
                let kept: Progress.Result = try #require(restored.progress.solved[level])
                #expect(kept.actionsSpent == result.actionsSpent && kept.stars == result.stars, "level \(level)")
                #expect(!kept.verified && kept.trace.isEmpty, "level \(level)")
                results += 1
            }
            #expect(!restored.soundOn && restored.reconciliationDropped == 0, "stream \(stream) state \(index)")
            if case .replay(let level) = core.mode {
                // The replayed result is unverified now, so restore returns to campaign at that level (the frontier
                // when it is not open: a daily win opens nothing) with a fresh play and the level's first tutorial
                // step.
                let back: Int = core.progress.isOpen(level) ? level : core.progress.frontier
                let fresh: Play = try Self.freshPlay(level: back)
                let initialStep: StarlightSurveyorsTutorialStep = StarlightSurveyorsTutorialStep.initial(level: back)
                #expect(restored.mode == .campaign && restored.levelNumber == back, "stream \(stream) \(index)")
                #expect(restored.play == fresh && restored.tutorial == initialStep, "stream \(stream) \(index)")
            } else {
                #expect(restored.levelNumber == core.levelNumber, "stream \(stream) state \(index)")
                #expect(restored.play.records == core.play.records, "stream \(stream) state \(index)")
                #expect(restored.mode == core.mode && restored.play == core.play, "stream \(stream) \(index)")
                #expect(restored.tutorial == core.tutorial, "stream \(stream) state \(index)")
            }
            // A schema-2 result carries no trace, so it cannot be replayed until it is won again.
            var replayTry: Core = restored
            let replayLevel: Int = savedLevels[0]
            #expect(!replayTry.canReplay(level: replayLevel), "stream \(stream) state \(index)")
            let replayResult: ActionResult = replayTry.apply(Self.act("replay.start", [Double(replayLevel)]))
            #expect(replayResult == noReplay && replayTry == restored, "stream \(stream) state \(index)")
            // The engine applies the same chain to a schema-2 envelope.
            let restoredDigest: StateDigest = try Self.digest(restored)
            let viaEngine: Core = try Self.engineRestore(&engine, object, version: 2, seed: state.seed,
                                                         digest: restoredDigest)
            let engineDigest: StateDigest = try Self.digest(viaEngine)
            #expect(viaEngine == restored && !viaEngine.soundOn, "stream \(stream) state \(index)")
            #expect(engineDigest == restoredDigest, "stream \(stream) state \(index)")
        }
        return results
    }

    /// Schema-2 payloads 25 × group + 1 … 25 × group + 25 of the 100 (pools at levels 6, 31, 56 and 81).
    @Test(arguments: Array(0..<4))
    func schemaTwoPayloadsMigrateUnverified(group: Int) async throws {
        let results: Int = try await Self.schemaTwo(stream: UInt64(21 + group), count: 25,
                                                    levels: Self.pool(25 * group + 6))
        #expect(results >= 25, "group \(group)")
    }

    // MARK: SC-R02G2507-003 — honest results survive, edited ones are dropped and counted

    /// `entry` (a traced result of `level`, the certified actions) edited by `edit`. Each edit fails the check for a
    /// reason that does not depend on the code under test: the stars differ from the stars rule for the honest actions
    /// spent; actions spent below the turns and zooms the trace spends (the stars set by rule for them) claim less than
    /// the trace proves (a trace spending a single action cannot go below it while staying a valid result, so its stars
    /// are edited instead); a flipped or removed turn is not the certified plan, which is minimal and pose-exact, so it
    /// does not win; an unlock with nothing locked is never legal; a won play takes no further action after its
    /// commit; a trace must end with its commit; the commit alone from the opening fails (a certified start never
    /// wins); an unlock never verifies; a trace over 64 actions never verifies; a verified result needs its trace.
    static func edited(_ entry: [String: Any], level: Int, _ edit: Edit) throws -> [String: Any] {
        var changed: [String: Any] = entry
        let stars: Int = try #require(entry["stars"] as? Int)
        var trace: [Any] = try #require(entry["trace"] as? [Any])
        try #require(trace.count >= 2)
        let saved: [Action] = try Self.actions(trace)
        try #require(saved.last == .commit)
        let play: Play = try Self.played(level: level, trace: saved)
        #expect(play.stage == .won, "level \(level)")
        let spent: Int = Self.spends(saved)
        try #require(spent >= 1)
        let raised: Int = stars < 3 ? stars + 1 : 2
        var firstTurn: Int = -1
        for (index, action) in saved.enumerated() where firstTurn < 0 {
            if case .turn = action { firstTurn = index }
        }
        switch edit {
        case .stars:
            // Raised when it can be; a three-star result is lowered instead (stars stay in 1 … 3).
            changed["stars"] = raised
        case .actionsBelowTrace:
            if spent >= 2 {
                changed["actionsSpent"] = spent - 1
                changed["stars"] = Progress.stars(actionsSpent: spent - 1, certified: try Self.certifiedLength(level))
            } else {
                changed["stars"] = raised
            }
        case .stepFlipped:
            try #require(firstTurn >= 0, "level \(level) has no turn")
            if case .turn(let axis, let step) = saved[firstTurn] {
                trace[firstTurn] = try Self.json(Action.turn(axis, step == .up ? .down : .up))
            }
            changed["trace"] = trace
        case .stepRemoved:
            try #require(firstTurn >= 0, "level \(level) has no turn")
            trace.remove(at: firstTurn)
            changed["trace"] = trace
        case .illegal:
            trace.insert(try Self.json(Action.unlock), at: 0)
            changed["trace"] = trace
        case .afterCommit:
            trace.append(try Self.json(Action.commit))
            changed["trace"] = trace
        case .commitRemoved:
            trace.removeLast()
            changed["trace"] = trace
        case .failing:
            changed["trace"] = [try Self.json(Action.commit)]
        case .unlockHolding:
            trace.insert(try Self.json(Action.unlock), at: 0)
            trace.insert(try Self.json(Action.lock), at: 0)
            changed["trace"] = trace
        case .overlong:
            var long: [Any] = []
            while long.count < StarlightSurveyorsReconciliation.maxTraceLength + 1 - trace.count {
                long.append(try Self.json(long.count % 2 == 0 ? Action.lock : Action.unlock))
            }
            long.append(contentsOf: trace)
            changed["trace"] = long
        case .verifiedWithoutTrace:
            changed["trace"] = nil
            changed["verified"] = true
        }
        return changed
    }

    /// Checks `count` seeded saves of generator stream `stream` on the level pool `levels`; returns (honest, edited)
    /// totals.
    static func reconciledSaves(stream: UInt64, count: Int, levels: [Int]) async throws -> (honest: Int, edited: Int) {
        let dates: [[Double]] = try Self.dailyDates()
        var random: Random = Random(seed: Self.baseSeed &+ stream)
        var honestTotal: Int = 0
        var editedTotal: Int = 0
        let edits: [Edit] = Edit.allCases
        for index in 0..<count {
            let state: (core: Core, seed: UInt64) = try await Self.winner(&random, dates: dates, levels: levels)
            let core: Core = state.core
            var object: [String: Any] = try Self.object(try core.snapshotPayload())
            var progress: [String: Any] = try #require(object["progress"] as? [String: Any])
            let solved: [[String: Any]] = try #require(progress["solved"] as? [[String: Any]])
            #expect(!solved.isEmpty, "stream \(stream) save \(index)")
            var entries: [[String: Any]] = []
            var honest: [Int: Progress.Result] = [:]
            var editedCount: Int = 0
            for entry in solved {
                let level: Int = try #require(entry["level"] as? Int)
                let saved: Progress.Result = try #require(core.progress.solved[level])
                #expect(saved.verified && saved.trace.last == .commit, "level \(level)")
                #expect(saved.trace == (try Self.certifiedActions(level)), "level \(level)")
                let spent: Int = try Self.played(level: level, trace: saved.trace).actionsSpent
                #expect(spent == Self.spends(saved.trace) && spent <= saved.actionsSpent, "level \(level)")
                let roll: Int = random.below(5)
                if roll < 2 {
                    let edit: Edit = edits[random.below(edits.count)]
                    entries.append(try Self.edited(entry, level: level, edit))
                    editedCount += 1
                } else if roll < 3 {
                    // An honest untraced result (as written before schema 3): kept, unverified.
                    var untraced: [String: Any] = entry
                    untraced["trace"] = nil
                    untraced["verified"] = nil
                    entries.append(untraced)
                    honest[level] = Progress.Result(actionsSpent: saved.actionsSpent, stars: saved.stars, trace: [],
                                                    verified: false)
                } else {
                    entries.append(entry)
                    honest[level] = saved
                }
            }
            progress["solved"] = entries
            object["progress"] = progress
            let restored: Core = try Core.restore(payload: try Self.data(object), seed: state.seed)
            let restoredLevels: [Int] = restored.progress.solved.keys.sorted()
            let honestLevels: [Int] = honest.keys.sorted()
            #expect(restored.reconciliationDropped == editedCount, "stream \(stream) save \(index)")
            #expect(restoredLevels == honestLevels, "stream \(stream) save \(index)")
            for (level, result) in honest {
                let kept: Progress.Result? = restored.progress.solved[level]
                #expect(kept == result, "stream \(stream) save \(index) level \(level)")
            }
            #expect(restored.progress.frontier == core.progress.frontier, "stream \(stream) save \(index)")
            #expect(restored.levelNumber == core.levelNumber && restored.play == core.play)
            #expect(restored.mode == core.mode && restored.tutorial == core.tutorial)
            #expect(restored.soundOn == core.soundOn, "stream \(stream) save \(index)")
            // The unedited save restores every result with nothing dropped.
            let clean: Core = try Core.restore(payload: try core.snapshotPayload(), seed: state.seed)
            #expect(clean.reconciliationDropped == 0 && clean.progress == core.progress, "save \(index)")
            honestTotal += honest.count
            editedTotal += editedCount
        }
        return (honestTotal, editedTotal)
    }

    /// Saves 25 × group + 1 … 25 × group + 25 of the 200 (pools at levels 11, 23, 35, … 95).
    @Test(arguments: Array(0..<8))
    func twoHundredSavesReconcileExactly(group: Int) async throws {
        let totals: (honest: Int, edited: Int) =
            try await Self.reconciledSaves(stream: UInt64(31 + group), count: 25, levels: Self.pool(12 * group + 11))
        #expect(totals.honest > 0 && totals.edited > 0, "group \(group)")
    }

    /// Every kind of edit is dropped on its own (one traced win of level 1, a tutorial level, and one of level 82, one
    /// of the longest witnesses; each edit alone), so no edit relies on another being present in the same save.
    @Test(arguments: [1, 82])
    func eachEditAloneIsDropped(level: Int) async throws {
        let dates: [[Double]] = try Self.dailyDates()
        var core: Core = try await Core.prepare(seed: UInt64(level - 1))
        try Self.win(&core, detour: 0, dates: dates)
        let object: [String: Any] = try Self.object(try core.snapshotPayload())
        for edit in Edit.allCases {
            var copy: [String: Any] = object
            var progress: [String: Any] = try #require(copy["progress"] as? [String: Any])
            let solved: [[String: Any]] = try #require(progress["solved"] as? [[String: Any]])
            try #require(solved.count == 1)
            progress["solved"] = [try Self.edited(solved[0], level: level, edit)]
            copy["progress"] = progress
            let restored: Core = try Core.restore(payload: try Self.data(copy), seed: UInt64(level - 1))
            #expect(restored.reconciliationDropped == 1 && restored.progress.solved.isEmpty, "\(edit)")
            #expect(restored.progress.frontier == core.progress.frontier, "\(edit)")
            #expect(restored.levelNumber == core.levelNumber && restored.play == core.play, "\(edit)")
        }
    }

    // MARK: Damaged and newer payloads refused

    /// Damaged variants of a valid schema-3 payload `payload` (with at least one won level): not JSON, truncated, a
    /// JSON array, the level, the records, the progress or the mode missing, a mistyped level, a frontier of 0, stars
    /// of 4, actions spent of 0, an unknown trace action, an unknown mode, a daily and a replay mode naming another
    /// level and an unknown tutorial step.
    static func damagedVariants(_ payload: Data, level: Int) throws -> [Data] {
        let object: [String: Any] = try Self.object(payload)
        var variants: [Data] = [Data("not json".utf8), payload.prefix(payload.count / 2), Data("[1, 2]".utf8)]
        for key in ["level", "records", "progress", "mode"] {
            var missing: [String: Any] = object
            missing[key] = nil
            variants.append(try Self.data(missing))
        }
        var mistyped: [String: Any] = object
        mistyped["level"] = String(level)
        variants.append(try Self.data(mistyped))
        let progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        let solved: [[String: Any]] = try #require(progress["solved"] as? [[String: Any]])
        try #require(!solved.isEmpty)
        var frontier: [String: Any] = object
        var frontierProgress: [String: Any] = progress
        frontierProgress["frontier"] = 0
        frontier["progress"] = frontierProgress
        variants.append(try Self.data(frontier))
        for (key, value) in [("stars", 4), ("actionsSpent", 0)] {
            var bad: [String: Any] = object
            var badProgress: [String: Any] = progress
            var entries: [[String: Any]] = solved
            entries[0][key] = value
            badProgress["solved"] = entries
            bad["progress"] = badProgress
            variants.append(try Self.data(bad))
        }
        var unknownAction: [String: Any] = object
        var actionProgress: [String: Any] = progress
        var actionEntries: [[String: Any]] = solved
        var trace: [Any] = try #require(actionEntries[0]["trace"] as? [Any])
        try #require(!trace.isEmpty)
        trace[0] = ["warp": [String: Any]()]
        actionEntries[0]["trace"] = trace
        actionProgress["solved"] = actionEntries
        unknownAction["progress"] = actionProgress
        variants.append(try Self.data(unknownAction))
        var unknownMode: [String: Any] = object
        unknownMode["mode"] = ["mode": "arcade"]
        variants.append(try Self.data(unknownMode))
        var otherDaily: [String: Any] = object
        otherDaily["mode"] = ["mode": "daily", "level": level % 100 + 1]
        variants.append(try Self.data(otherDaily))
        var otherReplay: [String: Any] = object
        otherReplay["mode"] = ["mode": "replay", "level": level % 100 + 1]
        variants.append(try Self.data(otherReplay))
        var badTutorial: [String: Any] = object
        badTutorial["tutorial"] = "finale"
        variants.append(try Self.data(badTutorial))
        return variants
    }

    /// 25 seeded saves with won levels: every damaged variant is refused `damaged`, a level of 0 or 101 is refused
    /// `levelNumber`, a schema-4 payload is refused by the chain, and the engine refuses a damaged and a schema-4
    /// envelope (`snapshot.newer-schema`), keeping the state it had (the earlier save).
    @Test func damagedAndNewerPayloadsAreRefused() async throws {
        let dates: [[Double]] = try Self.dailyDates()
        var random: Random = Random(seed: Self.baseSeed &+ 61)
        let id: ExperienceID = try #require(ExperienceID(rawValue: Core.experienceID))
        var engine: ExperienceEngine<Core> = try await Self.activeEngine()
        let levels: [Int] = Self.pool(1)
        for index in 0..<25 {
            let state: (core: Core, seed: UInt64) = try await Self.winner(&random, dates: dates, levels: levels)
            let payload: Data = try state.core.snapshotPayload()
            for (variant, damaged) in try Self.damagedVariants(payload, level: state.core.levelNumber).enumerated() {
                #expect(throws: StarlightSurveyorsRestoreRefusal.damaged, "save \(index) variant \(variant)") {
                    try Core.restore(payload: damaged, seed: state.seed)
                }
            }
            var object: [String: Any] = try Self.object(payload)
            for level in [0, 101] {
                object["level"] = level
                let outside: Data = try Self.data(object)
                #expect(throws: StarlightSurveyorsRestoreRefusal.levelNumber(level), "save \(index)") {
                    try Core.restore(payload: outside, seed: state.seed)
                }
            }
            let current: [String: Any] = try Self.object(payload)
            #expect(throws: MigrationError.newerVersion(4)) { try Core.migrations.migrate(current, from: 4) }
            // The engine holds the honest save, then refuses a damaged and a newer envelope without changing it.
            let digest: StateDigest = try Self.digest(state.core)
            let held: Core = try Self.engineRestore(&engine, current, version: 3, seed: state.seed, digest: digest)
            #expect(held == state.core, "save \(index)")
            let newer: ExperienceSnapshot = try ExperienceSnapshot(experience: id, schemaVersion: 4, seed: state.seed,
                                                                   stepIndex: 0, digest: digest, payload: payload)
            var newerRefused: Bool = false
            do {
                try engine.restore(newer)
            } catch {
                newerRefused = error == .snapshot(.newerSchema(found: 4, current: 3))
            }
            #expect(newerRefused, "save \(index)")
            #expect(engine.core == held, "save \(index)")
            let broken: ExperienceSnapshot = try ExperienceSnapshot(experience: id, schemaVersion: 3, seed: state.seed,
                                                                    stepIndex: 0, digest: digest,
                                                                    payload: Data("{\"level\":\"x\"}".utf8))
            var brokenRefused: Bool = false
            do {
                try engine.restore(broken)
            } catch {
                brokenRefused = true
            }
            #expect(brokenRefused && engine.core == held, "save \(index)")
        }
    }

    /// A saved replay is restored only on its trace: a replay of level 1 one step in restores as saved, while the same
    /// save with the level's stored trace changed (its first action removed, so the applied step is no longer the
    /// trace's first) is refused `damaged` before reconciliation.
    @Test func aSavedReplayOffItsTraceIsRefused() async throws {
        let dates: [[Double]] = try Self.dailyDates()
        var core: Core = try await Core.prepare(seed: 0)
        try Self.win(&core, detour: 0, dates: dates)
        #expect(core.apply(Self.act("replay.start", [1])) == .accepted)
        #expect(core.apply(Self.act("replay.step")) == .accepted)
        #expect(core.replayPosition == 1 && core.mode == .replay(level: 1))
        let payload: Data = try core.snapshotPayload()
        let restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored == core && restored.replayPosition == 1 && restored.reconciliationDropped == 0)
        var object: [String: Any] = try Self.object(payload)
        var progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        var solved: [[String: Any]] = try #require(progress["solved"] as? [[String: Any]])
        var trace: [Any] = try #require(solved[0]["trace"] as? [Any])
        try #require(trace.count >= 2)
        let first: [Action] = try Self.actions([trace[0]])
        let second: [Action] = try Self.actions([trace[1]])
        try #require(first != second)
        trace.removeFirst()
        solved[0]["trace"] = trace
        progress["solved"] = solved
        object["progress"] = progress
        let edited: Data = try Self.data(object)
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) { try Core.restore(payload: edited, seed: 0) }
    }

    // MARK: FR-R02G2507-001 — the shared store

    /// The shared `SavedStateStore` round-trips a won state with the sound on (written atomically: no temporary file
    /// is left beside `state.json`), quarantines an unreadable state file before writing over it, and keeps a schema-4
    /// file for the engine to refuse with the code `snapshot.newer-schema`.
    @Test func theSharedStoreSavesQuarantinesAndRefusesNewer() async throws {
        let id: ExperienceID = try #require(ExperienceID(rawValue: Core.experienceID))
        let root: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("starlight-surveyors-persistence-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let store: SavedStateStore = SavedStateStore(root: root)
        #expect(store.load(id) == .none)
        var core: Core = try await Core.prepare(seed: 0)
        try Self.win(&core, detour: 0, dates: try Self.dailyDates())
        #expect(core.apply(Self.act("settings.sound", [1])) == .accepted)
        let digest: StateDigest = try Self.digest(core)
        let envelope: ExperienceSnapshot = try ExperienceSnapshot(experience: id, schemaVersion: 3, seed: 0,
                                                                  stepIndex: 0, digest: digest,
                                                                  payload: try core.snapshotPayload())
        #expect(try store.save(envelope))
        let names: [String] = try FileManager.default.contentsOfDirectory(atPath: store.folder(for: id).path)
        #expect(names == [SavedStateStore.stateFileName], "\(names)")
        guard case .state(let loaded) = store.load(id) else {
            Issue.record("the saved state did not load")
            return
        }
        var engine: ExperienceEngine<Core> = try await Self.activeEngine()
        try engine.restore(loaded)
        let restored: Core = try #require(engine.core)
        #expect(restored == core && restored.soundOn && restored.reconciliationDropped == 0)
        // An unreadable file is reported, kept, and moved aside before the next save writes the state.
        try Data("{ not a snapshot".utf8).write(to: store.stateURL(for: id))
        guard case .unreadable = store.load(id) else {
            Issue.record("a damaged state file was not reported unreadable")
            return
        }
        #expect(try store.save(envelope))
        #expect(store.quarantined(id).count == 1)
        #expect(store.load(id) == .state(envelope))
        // A schema-4 file loads as a snapshot; the engine refuses it as newer and keeps its state.
        let newer: ExperienceSnapshot = try ExperienceSnapshot(experience: id, schemaVersion: 4, seed: 0,
                                                               stepIndex: 0, digest: digest,
                                                               payload: try core.snapshotPayload())
        #expect(try store.save(newer))
        guard case .state(let newerLoaded) = store.load(id) else {
            Issue.record("the schema-4 state did not load")
            return
        }
        var code: String = ""
        do {
            try engine.restore(newerLoaded)
        } catch {
            if case .snapshot(let snapshotError) = error { code = SavedStateProblem(error: snapshotError).code }
        }
        #expect(code == SavedStateProblem.newerSchemaCode && engine.core == restored)
    }

    // MARK: FR-R02G2507-005 — deterministic restore and daily level

    /// The same payload restores twice to equal digests, states, dropped counts and payloads (50 seeded states).
    @Test func theSamePayloadRestoresTwiceToEqualDigests() async throws {
        let dates: [[Double]] = try Self.dailyDates()
        var random: Random = Random(seed: Self.baseSeed &+ 41)
        let levels: [Int] = Self.pool(41)
        for index in 0..<50 {
            let state: (core: Core, seed: UInt64) = index % 2 == 0
                ? try await Self.reachable(&random, dates: dates, levels: levels)
                : try await Self.winner(&random, dates: dates, levels: levels)
            let payload: Data = try state.core.snapshotPayload()
            let first: Core = try Core.restore(payload: payload, seed: state.seed)
            let second: Core = try Core.restore(payload: payload, seed: state.seed)
            let firstDigest: StateDigest = try Self.digest(first)
            let secondDigest: StateDigest = try Self.digest(second)
            let firstPayload: Data = try first.snapshotPayload()
            let secondPayload: Data = try second.snapshotPayload()
            #expect(firstDigest == secondDigest, "state \(index)")
            #expect(first == second && first.reconciliationDropped == second.reconciliationDropped, "state \(index)")
            #expect(firstPayload == secondPayload, "state \(index)")
        }
    }

    /// The daily level is a function of the given date alone: repeated calls agree with the count made here, 100
    /// consecutive days (from 2026-01-01 and from 2031-06-15) visit every level, and every state (fresh, won, sound on,
    /// practising) opens the same daily level; a replay refuses it until stopped, then opens the same level.
    @Test func theDailyLevelDependsOnlyOnTheDate() async throws {
        #expect(Progress.dailyMultiplier == Self.dailyMultiplier && Progress.dailyEpochYear == 2026)
        let calendar: Calendar = try Self.utcCalendar()
        let starts: [Int] = [0, try Self.foundationDays(2031, 6, 15, calendar) - Self.epochDays]
        for start in starts {
            var seen: Set<Int> = []
            for offset in start..<(start + 100) {
                let parts: [Int] = try Self.date(offset: offset, calendar)
                let first: Int? = Progress.dailyLevel(year: parts[0], month: parts[1], day: parts[2])
                let second: Int? = Progress.dailyLevel(year: parts[0], month: parts[1], day: parts[2])
                let expected: Int = ((offset * Self.dailyMultiplier) % 100 + 100) % 100 + 1
                #expect(first == expected && second == expected, "\(parts)")
                if let first { seen.insert(first) }
            }
            #expect(seen.count == 100, "from day \(start)")
        }
        let dates: [[Int]] = [[2026, 1, 1], [2026, 11, 29], [2025, 12, 31], [2024, 2, 29], [2030, 7, 4],
                              [2000, 3, 1], [2099, 12, 31], [1970, 1, 1]]
        var cores: [Core] = []
        let seeds: [UInt64] = [0, 1, 57, 99]
        for seed in seeds { cores.append(try await Core.prepare(seed: seed)) }
        var won: Core = try await Core.prepare(seed: 0)
        try Self.win(&won, detour: 0, dates: try Self.dailyDates())
        #expect(!won.progress.solved.isEmpty)
        _ = won.apply(Self.act("settings.sound", [1]))
        #expect(won.soundOn)
        cores.append(won)
        var replaying: Core = won
        #expect(replaying.apply(Self.act("replay.start", [1])) == .accepted)
        var practising: Core = try await Core.prepare(seed: 2)
        _ = practising.apply(Self.act("mode.practice"))
        cores.append(practising)
        let replayRefusal: ActionResult = .rejected(.rule(code: StarlightSurveyorsExperienceRule.replay))
        for date in dates {
            let expected: Int = try Self.expectedDaily(date[0], date[1], date[2], calendar)
            let first: Int? = Progress.dailyLevel(year: date[0], month: date[1], day: date[2])
            let second: Int? = Progress.dailyLevel(year: date[0], month: date[1], day: date[2])
            #expect(first == expected && second == expected, "\(date)")
            let values: [Double] = [Double(date[0]), Double(date[1]), Double(date[2])]
            for var core in cores {
                let opened: ActionResult = core.apply(Self.act("mode.daily", values))
                #expect(opened == .accepted, "\(date)")
                #expect(core.levelNumber == expected && core.mode == .daily(level: expected), "\(date)")
                // Twice with the same date from the state it reached: the same level again.
                let reopened: ActionResult = core.apply(Self.act("mode.daily", values))
                #expect(reopened == .accepted && core.levelNumber == expected, "\(date)")
            }
            // A replay refuses the daily level (stop it first) and stays as it was.
            var inReplay: Core = replaying
            let refused: ActionResult = inReplay.apply(Self.act("mode.daily", values))
            #expect(refused == replayRefusal && inReplay == replaying, "\(date)")
            #expect(inReplay.apply(Self.act("replay.stop")) == .accepted, "\(date)")
            #expect(inReplay.apply(Self.act("mode.daily", values)) == .accepted && inReplay.levelNumber == expected)
        }
    }
}
