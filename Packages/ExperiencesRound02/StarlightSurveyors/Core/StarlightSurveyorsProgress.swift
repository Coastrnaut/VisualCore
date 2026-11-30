// StarlightSurveyorsProgress — feature 545 (R02-G25-05) T-R02G2505-003 (FR-R02G2505-001, 004, 005, 006, 007, 009;
// SC-R02G2505-001, 004; clarifications Q2, Q4, Q5; research R6 … R10). Player teaching and progression of Starlight
// Surveyors: the three-instruction tutorial (aim, lock, commit) shown on levels 1 … 3 in every mode — the first
// accepted turn, zoom or lock moves `aim` on, `lock` becomes `commit` once a lock record is in this opening's records
// (undone ones included; so a first lock goes from `aim` straight to `commit`), the end of the level (a won or failed
// commit, or a redo that commits again) moves any step to `done` — which unlock, undo and redo never move, never back;
// the play mode (campaign, practice, daily); and the campaign progress — per won level the least turns and zooms spent
// (every accepted turn and zoom record of the play, undone ones included) and the stars (3 at most the certified
// plan's turns and zooms, 2 at most that + 2, otherwise 1), and the open frontier (level 1 open; a campaign win opens
// the next level, up to 100). No level is ever gated by payment: locked means not yet unlocked (FR-R02G2505-006). The
// daily level is a function of a calendar day given as integers: (days from 2026-01-01 × 9) mod 100 + 1, negative day
// counts wrapped into 0 … 99, in integer arithmetic on the proleptic Gregorian calendar. Every type is Codable with a
// stable, explicit form, and decoding refuses a damaged payload (a frontier or won level outside 1 … 100, a won level
// listed twice, stars outside 1 … 3, a count below 1, an unknown mode or step, a daily level outside 1 … 100).
// Modelled on feature 535's CrystalQuarryProgress. Integers only; no clock, no random source.
// Feature 547 (R02-G25-07) T-R02G2507-002 (FR-R02G2507-003, 004; clarifications Q1 … Q3; research R2, R3, R13): each
// keeps the trace of its win (the winning effective actions, ``StarlightSurveyorsReconciliation/winningTrace(_:)``: the
// turns, zooms and locks not undone and not taken back by an unlock, in the order played, then the one `.commit`) and
// whether it is verified (a win recorded under schema 3 with its trace); `drop(level:)` removes a result that failed
// reconciliation (the frontier is kept); the replay mode (a saved trace played back with the campaign budget) awards
// nothing and opens nothing and is encoded `{"level": n, "mode": "replay"}`. Encodings without trace or verified
// (snapshot schemas 1 and 2) decode as unverified results with an empty trace; an untraced, unverified result is
// encoded without both keys, exactly as before, so its schema-2 bytes (and every digest over them) are unchanged.
// Modelled on feature 537's CrystalQuarryProgress.
import Foundation

/// The step of the Starlight Surveyors tutorial (levels 1 … 3, the levels whose ``StarlightSurveyorsLevel/tutorial``
/// is set).
///
/// The tutorial shows one instruction at a time: `aim` → `lock` → `commit` → `done`. `aim` advances on the first
/// accepted turn, zoom or lock; `lock` advances once a lock has been accepted in this opening (undone ones included);
/// `commit` lasts until the level ends. After an accepted action the step advances as far as these rules allow, so a
/// first lock goes from `aim` straight to `commit`. Every step ends when the level ends (a won or failed commit, or a
/// redo that commits again). Dismissing ends it. Unlock, undo and redo never move the step (a redo only by ending the
/// level), never back. Encoded as its raw name.
public enum StarlightSurveyorsTutorialStep: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
    /// Teaches turning a gimbal or changing the zoom and reading the preview.
    case aim
    /// Teaches locking a pose when every required star of the checkpoint sits inside its lens, and unlocking.
    case lock
    /// Teaches committing, what fails it (depth, edge, aperture, glare, an unlocked checkpoint) and how to undo it.
    case commit
    /// The tutorial is over.
    case done

    /// The levels that carry the tutorial: 1 … 3 (``StarlightSurveyorsLevel/tutorial``).
    public static let tutorialLevels: ClosedRange<Int> = 1...3

    /// The step a play starts at: `aim` on a tutorial level, else `done`.
    ///
    /// - Parameter tutorial: whether the level carries the tutorial (``StarlightSurveyorsLevel/tutorial``).
    public static func initial(tutorial: Bool) -> Self {
        tutorial ? .aim : .done
    }

    /// The step a play of level number `level` starts at: `aim` on the tutorial levels 1 … 3, else `done`.
    public static func initial(level: Int) -> Self {
        initial(tutorial: tutorialLevels.contains(level))
    }

    /// Whether an accepted `action` counts for the tutorial: a turn, a zoom or a lock. Unlock and the commit never do.
    public static func advances(_ action: StarlightSurveyorsAction) -> Bool {
        switch action {
        case .turn, .zoom, .lock: true
        case .unlock, .commit: false
        }
    }

    /// The lock records of `play` (this opening): one per accepted lock, undone ones included (an undo removes no
    /// record; undo, redo, unlock and every other record count 0).
    public static func locksThisOpening(_ play: StarlightSurveyorsPlay) -> Int {
        var locks: Int = 0
        for record in play.records where record.kind == .lock { locks += 1 }
        return locks
    }

    /// The instruction shown for the step (clarification Q2, word for word); empty for `done`.
    public var text: String {
        switch self {
        case .aim:
            "Aim the observatory: turn a gimbal (Turn X, Y or Z, or drag a ring) or change the zoom (Zoom or pinch); "
                + "the preview shows where each required star lands against its lens"
        case .lock:
            "When every required star of the checkpoint sits inside its lens, press Lock to keep that pose; Unlock "
                + "takes the last lock back — a hint shows what to do next"
        case .commit:
            "With every checkpoint locked, press Commit. A star behind the near depth or off the viewport, a star "
                + "outside its lens, a bright star glaring through a lens or an unlocked checkpoint fails it: undo and "
                + "try another pose"
        case .done: ""
        }
    }

    /// The step after an accepted action, an unlock, an undo, a redo or the end of the level, in order, never back.
    ///
    /// - Parameters:
    ///   - afterAction: whether an accepted turn, zoom or lock (``advances(_:)``) was just applied; false for an
    ///     unlock, a commit, an undo or a redo.
    ///   - locksThisOpening: the lock records of this opening so far, the one just applied and undone ones included
    ///     (``locksThisOpening(_:)``); `aim` and `lock` move to `commit` only when it is at least 1. Ignored when
    ///     `afterAction` is false.
    ///   - ended: whether the level has ended (the play won or failed); then the step is `done` whatever the other
    ///     values are.
    ///   An undo or a redo passes false for `afterAction` and the play's real end: an undo always lands before the
    ///   end, so it never ends the tutorial, while a redo that commits again ends it; no call ever moves the step back.
    public func advanced(afterAction: Bool, locksThisOpening: Int, ended: Bool) -> Self {
        if ended { return .done }
        guard afterAction else { return self }
        switch self {
        case .aim, .lock: return locksThisOpening >= 1 ? .commit : .lock
        case .commit, .done: return self
        }
    }

    /// The step after the player dismissed the tutorial (`tutorial.dismiss`): always `done` (a no-op at `done`).
    public func dismissed() -> Self { .done }
}

/// The mode a level is played in (clarification Q4).
public enum StarlightSurveyorsMode: Sendable, Equatable, Hashable, Codable {
    /// The campaign: the level's budget; a win records the best result and stars and opens the next level.
    case campaign
    /// Practice: the budget raised to the kernel maximum (24) on a copy of the level; never awards stars or opens
    /// levels.
    case practice
    /// The daily level `level` (1 … 100) of ``StarlightSurveyorsProgress/dailyLevel(year:month:day:)``: campaign
    /// rules (a win records the level's best result and stars), but a win never opens a level.
    case daily(level: Int)
    /// The replay of the saved verified trace of level `level` (1 … 100, feature 547): the campaign budget; never
    /// records a result, awards stars or opens a level.
    case replay(level: Int)

    /// The budget of practice mode: the kernel's maximum, 24 (``StarlightSurveyorsLevel/budgets``).
    public static let practiceBudget: Int = StarlightSurveyorsLevel.budgets.upperBound

    /// The budget a level with budget `base` is played with: ``practiceBudget`` in practice, `base` otherwise
    /// (campaign, daily and replay).
    public func budget(base: Int) -> Int {
        self == .practice ? Self.practiceBudget : base
    }

    /// Whether a win in this mode records a result and stars: campaign and daily (never practice or replay).
    public var awardsStars: Bool {
        switch self {
        case .campaign, .daily: true
        case .practice, .replay: false
        }
    }

    /// Whether a win in this mode opens the next level: campaign only.
    public var opensLevels: Bool { self == .campaign }

    /// Whether the mode is well formed: always for campaign and practice; a daily or replayed level within 1 … 100.
    public var isValid: Bool {
        switch self {
        case .campaign, .practice: true
        case .daily(let level), .replay(let level): StarlightSurveyorsProgress.levels.contains(level)
        }
    }

    /// The keys of the encoded mode.
    private enum CodingKeys: String, CodingKey {
        /// The mode name: `campaign`, `practice`, `daily` or `replay`.
        case mode
        /// The daily or replayed level, 1 … 100 (daily and replay only).
        case level
    }

    /// Decodes `{"mode": "campaign"}`, `{"mode": "practice"}`, `{"level": n, "mode": "daily"}` or
    /// `{"level": n, "mode": "replay"}`.
    ///
    /// - Throws: `DecodingError.dataCorrupted` for an unknown mode name or a daily or replay level outside 1 … 100;
    ///   `DecodingError.keyNotFound` for a daily or replay mode without a level or a payload without a mode.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let name: String = try container.decode(String.self, forKey: .mode)
        switch name {
        case "campaign": self = .campaign
        case "practice": self = .practice
        case "daily":
            let level: Int = try container.decode(Int.self, forKey: .level)
            guard StarlightSurveyorsProgress.levels.contains(level) else {
                throw DecodingError.dataCorruptedError(forKey: .level, in: container,
                                                       debugDescription: "daily level outside 1 … 100")
            }
            self = .daily(level: level)
        case "replay":
            let level: Int = try container.decode(Int.self, forKey: .level)
            guard StarlightSurveyorsProgress.levels.contains(level) else {
                throw DecodingError.dataCorruptedError(forKey: .level, in: container,
                                                       debugDescription: "replay level outside 1 … 100")
            }
            self = .replay(level: level)
        default:
            throw DecodingError.dataCorruptedError(forKey: .mode, in: container,
                                                   debugDescription: "unknown mode \(name)")
        }
    }

    /// Encodes the mode as `{"mode": <name>}`, with `"level"` for `daily` and `replay`.
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .campaign: try container.encode("campaign", forKey: .mode)
        case .practice: try container.encode("practice", forKey: .mode)
        case .daily(let level):
            try container.encode("daily", forKey: .mode)
            try container.encode(level, forKey: .level)
        case .replay(let level):
            try container.encode("replay", forKey: .mode)
            try container.encode(level, forKey: .level)
        }
    }
}

/// The campaign progress of Starlight Surveyors: the won levels with their best results and the open frontier.
///
/// Encoded as `{"frontier": n, "solved": [{"actionsSpent": a, "level": l, "stars": s, "trace": [...], "verified": v},
/// …]}` with the won levels as an array sorted by level, so equal progress gives equal JSON (``encoded()`` also sorts
/// the keys). `trace` is written only when it is not empty and `verified` only when it is true, so an untraced,
/// unverified result keeps its schema-2 form; an entry without them decodes with an empty trace, unverified.
public struct StarlightSurveyorsProgress: Sendable, Equatable, Hashable, Codable {
    /// The best result of one won level.
    public struct Result: Sendable, Equatable, Hashable, Codable {
        /// The least turns and zooms spent at a win (``StarlightSurveyorsProgress/actionsSpent(_:)``: every accepted
        /// turn and zoom record, undone ones included), at least 1.
        public let actionsSpent: Int
        /// The stars of that best result, 1 … 3.
        public let stars: Int
        /// The winning effective actions of the play (``StarlightSurveyorsReconciliation/winningTrace(_:)``): the
        /// turns, zooms and locks not undone and not taken back by an unlock (that unlock left out too), no failed
        /// commit, in the order played, then `.commit`; empty for a result recorded without a trace (feature 547).
        public let trace: [StarlightSurveyorsAction]
        /// Whether the result is a win recorded under schema 3 with its trace (reconciliation replays it on restore;
        /// feature 547).
        public let verified: Bool

        /// A result of the given values without a trace, unverified (not checked).
        public init(actionsSpent: Int, stars: Int) {
            self.init(actionsSpent: actionsSpent, stars: stars, trace: [], verified: false)
        }

        /// A result of the given values (not checked).
        public init(actionsSpent: Int, stars: Int, trace: [StarlightSurveyorsAction], verified: Bool) {
            self.actionsSpent = actionsSpent
            self.stars = stars
            self.trace = trace
            self.verified = verified
        }

        /// The keys of an encoded result.
        private enum CodingKeys: String, CodingKey {
            /// The least turns and zooms spent.
            case actionsSpent
            /// The stars.
            case stars
            /// The winning effective actions (absent when empty).
            case trace
            /// Whether the result is verified (absent when false).
            case verified
        }

        /// Decodes a result; a missing `trace` is empty and a missing `verified` is false.
        ///
        /// - Throws: a decoding error for a missing count or stars, or an unknown trace action.
        public init(from decoder: any Decoder) throws {
            let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
            actionsSpent = try container.decode(Int.self, forKey: .actionsSpent)
            stars = try container.decode(Int.self, forKey: .stars)
            trace = try container.decodeIfPresent([StarlightSurveyorsAction].self, forKey: .trace) ?? []
            verified = try container.decodeIfPresent(Bool.self, forKey: .verified) ?? false
        }

        /// Encodes the count and the stars, the trace when it is not empty and the verified flag when true.
        public func encode(to encoder: any Encoder) throws {
            var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(actionsSpent, forKey: .actionsSpent)
            try container.encode(stars, forKey: .stars)
            if !trace.isEmpty { try container.encode(trace, forKey: .trace) }
            if verified { try container.encode(verified, forKey: .verified) }
        }
    }

    /// The number of levels.
    static let levelCount: Int = 100
    /// The level numbers, 1 … 100.
    public static let levels: ClosedRange<Int> = 1...100
    /// The number of levels per difficulty band.
    public static let levelsPerBand: Int = 20
    /// The difficulty bands, 1 … 5, of 20 levels each ("Band b of 5").
    public static let bands: ClosedRange<Int> = 1...5
    /// The stars a result can hold, 1 … 3.
    public static let starRange: ClosedRange<Int> = 1...3
    /// The year of the daily level's day 0 (2026-01-01).
    public static let dailyEpochYear: Int = 2026
    /// The multiplier of the daily level (coprime with 100, so 100 consecutive days visit every level once; it differs
    /// from every other multiplier in use: 3 and every prime below 100 coprime with 100).
    public static let dailyMultiplier: Int = 9
    /// The calendar years accepted by the daily level.
    public static let dailyYears: ClosedRange<Int> = 1...9999

    /// The won levels (1 … 100) and their best results.
    public private(set) var solved: [Int: Result]
    /// The highest open level, 1 … 100; every level 1 … `frontier` is open.
    public private(set) var frontier: Int

    /// No level won; level 1 open.
    public init() {
        solved = [:]
        frontier = 1
    }

    /// Whether a stored result is well formed: turns and zooms spent at least 1 and stars 1 … 3.
    static func isValidResult(actionsSpent: Int, stars: Int) -> Bool {
        actionsSpent >= 1 && starRange.contains(stars)
    }

    /// The best (least) turns and zooms spent of won level `level`, or nil when it has not been won.
    public func best(_ level: Int) -> Int? { solved[level]?.actionsSpent }

    /// The stars of won level `level` (1 … 3), or 0 when it has not been won.
    public func stars(of level: Int) -> Int { solved[level]?.stars ?? 0 }

    /// The band (1 … 5) of level `level` (1 … 100): levels 1 … 20 are band 1, …, 81 … 100 band 5; clamped outside.
    public static func band(of level: Int) -> Int {
        let clamped: Int = min(max(level, 1), levelCount)
        return (clamped - 1) / levelsPerBand + 1
    }

    /// Opens every level up to `level` (clamped to 1 … 100); the frontier never falls. The adapter opens the level an
    /// opening chose (a fresh opening of level N opens 1 … N), so a session that starts beyond level 1 can play it.
    public mutating func open(through level: Int) {
        frontier = max(frontier, min(max(level, 1), Self.levelCount))
    }

    /// Whether `level` is open: 1 ≤ level ≤ ``frontier``.
    public func isOpen(_ level: Int) -> Bool { level >= 1 && level <= frontier }

    /// The next open level after `level` (`level + 1` when it is open), or nil when there is none (never past 100; no
    /// wrap to 1).
    public func nextOpen(after level: Int) -> Int? {
        let next: Int = max(level + 1, 1)
        return isOpen(next) ? next : nil
    }

    /// The stars of a win that spent `actionsSpent` turns and zooms on a level whose certified plan has `certified`
    /// turns and zooms (``certifiedLength(_:)``): 3 when `actionsSpent ≤ certified`, 2 when
    /// `actionsSpent ≤ certified + 2`, otherwise 1.
    public static func stars(actionsSpent: Int, certified: Int) -> Int {
        if actionsSpent <= certified { return 3 }
        if actionsSpent <= certified + 2 { return 2 }
        return 1
    }

    /// The turns and zooms spent in `play` for the stars: one per accepted turn or zoom record, undone ones included
    /// (an undo refunds no effort; a redo re-applies an action already counted and spends nothing new; lock, unlock,
    /// commit, undo, redo and event records count 0). It can exceed ``StarlightSurveyorsPlay/actionsSpent``, which an
    /// undo restores.
    public static func actionsSpent(_ play: StarlightSurveyorsPlay) -> Int {
        var spent: Int = 0
        for record in play.records {
            switch record.kind {
            case .turn, .zoom: spent += 1
            case .lock, .unlock, .commit, .undo, .redo, .begin, .dismissTutorial, .pause, .resume, .showResult: break
            }
        }
        return spent
    }

    /// The certified length of a certified plan's puzzle `moves` (the solution's `moves`: turns, zooms and locks, no
    /// commit): its turns and zooms, locks excluded (3, 4, 5, 6 or 7 by band for the 100 certified levels).
    public static func certifiedLength(_ moves: [StarlightSurveyorsMove]) -> Int {
        var length: Int = 0
        for move in moves {
            switch move {
            case .turn, .zoom: length += 1
            case .lock: break
            }
        }
        return length
    }

    /// Records a win of `level` in `mode` that spent `actionsSpent` turns and zooms (certified length `certified`).
    ///
    /// Practice and replay record nothing. The result has no trace and is unverified. The new result replaces a
    /// stored one only when it is better (fewer turns and zooms spent, then more stars); a worse or equal result keeps
    /// the stored one. A campaign win raises the frontier to `level + 1` (at most 100); it never falls; a daily win
    /// opens nothing (a daily level still locked stays locked). A level outside 1 … 100 or a count below 1 is ignored.
    ///
    /// - Returns: whether the stored result of `level` changed (a first or a better result).
    @discardableResult
    public mutating func record(level: Int, actionsSpent: Int, certified: Int, mode: StarlightSurveyorsMode) -> Bool {
        let result: Result = Result(actionsSpent: actionsSpent,
                                    stars: Self.stars(actionsSpent: actionsSpent, certified: certified))
        return store(result, level: level, mode: mode)
    }

    /// Records a verified win of `level` in `mode` that spent `actionsSpent` turns and zooms (certified length
    /// `certified`), with `trace`, the winning effective actions of the play
    /// (``StarlightSurveyorsReconciliation/winningTrace(_:)``).
    ///
    /// The rules of ``record(level:actionsSpent:certified:mode:)`` apply: practice and replay record nothing; the
    /// result replaces a stored one only when it spends fewer turns and zooms (at an equal count the stars are equal
    /// for the same certified length), so a tie keeps the earlier result and its trace; a campaign win raises the
    /// frontier; a daily win opens nothing; a level outside 1 … 100 or a count below 1 is ignored. The trace is stored
    /// as given (the adapter passes `winningTrace(play)`; reconciliation checks it on restore).
    ///
    /// - Returns: whether the stored result of `level` changed (a first or a better result).
    @discardableResult
    public mutating func record(level: Int, actionsSpent: Int, certified: Int, mode: StarlightSurveyorsMode,
                                trace: [StarlightSurveyorsAction]) -> Bool {
        let result: Result = Result(actionsSpent: actionsSpent,
                                    stars: Self.stars(actionsSpent: actionsSpent, certified: certified),
                                    trace: trace, verified: true)
        return store(result, level: level, mode: mode)
    }

    /// Removes the result of `level` (reconciliation drops a result whose trace does not replay,
    /// ``StarlightSurveyorsReconciliation/reconcile(_:)``); the frontier is unchanged, so no level closes. Nothing
    /// happens when `level` has no result.
    public mutating func drop(level: Int) {
        solved[level] = nil
    }

    /// Stores `result` for `level` won in `mode` under the rules of ``record(level:actionsSpent:certified:mode:)``.
    ///
    /// - Returns: whether the stored result of `level` changed.
    private mutating func store(_ result: Result, level: Int, mode: StarlightSurveyorsMode) -> Bool {
        guard mode.awardsStars, Self.levels.contains(level), result.actionsSpent >= 1 else { return false }
        var improved: Bool = false
        if let old = solved[level] {
            let fewer: Bool = result.actionsSpent < old.actionsSpent
            let moreStars: Bool = result.actionsSpent == old.actionsSpent && result.stars > old.stars
            if fewer || moreStars {
                solved[level] = result
                improved = true
            }
        } else {
            solved[level] = result
            improved = true
        }
        if mode.opensLevels { frontier = max(frontier, min(level + 1, Self.levelCount)) }
        return improved
    }

    /// The daily level (1 … 100) of a calendar day: (d × 9) mod 100 + 1, where d is the days from 2026-01-01 to the
    /// given day (negative before it) and the modulo is wrapped into 0 … 99, counted in integer arithmetic on the
    /// proleptic Gregorian calendar (no clock, no time zone, no Foundation calendar). nil for an impossible day (year
    /// outside 1 … 9999, month outside 1 … 12, day outside the month, leap years included).
    public static func dailyLevel(year: Int, month: Int, day: Int) -> Int? {
        guard let days = daysFromEpoch(year: year, month: month, day: day) else { return nil }
        return ((days * dailyMultiplier) % levelCount + levelCount) % levelCount + 1
    }

    /// The days from 2026-01-01 to the given proleptic Gregorian day (negative before it), or nil for an impossible
    /// day (as ``dailyLevel(year:month:day:)``).
    public static func daysFromEpoch(year: Int, month: Int, day: Int) -> Int? {
        guard dailyYears.contains(year), month >= 1 && month <= 12 else { return nil }
        guard day >= 1 && day <= daysIn(month: month, year: year) else { return nil }
        return daysFromCivil(year: year, month: month, day: day) - daysFromCivil(year: dailyEpochYear, month: 1, day: 1)
    }

    /// The days in `month` (1 … 12) of `year` in the proleptic Gregorian calendar.
    static func daysIn(month: Int, year: Int) -> Int {
        switch month {
        case 2:
            let leap: Bool = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
            return leap ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    /// The days from 1970-01-01 to the proleptic Gregorian day (H. Hinnant's days-from-civil; years 1 … 9999).
    static func daysFromCivil(year: Int, month: Int, day: Int) -> Int {
        let y: Int = month <= 2 ? year - 1 : year
        let era: Int = y / 400
        let yoe: Int = y - era * 400
        let mp: Int = (month + 9) % 12
        let doy: Int = (153 * mp + 2) / 5 + day - 1
        let doe: Int = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }

    /// The JSON encoding with sorted keys; equal progress gives equal data.
    public func encoded() throws -> Data {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    /// One won level as encoded; `trace` and `verified` are absent in snapshot schema 1 and 2 encodings and for an
    /// untraced, unverified result.
    private struct Entry: Codable {
        /// The level, 1 … 100.
        let level: Int
        /// The least turns and zooms spent, at least 1.
        let actionsSpent: Int
        /// The stars, 1 … 3.
        let stars: Int
        /// The winning effective actions (nil when empty; the synthesized encoding leaves a nil key out, and an
        /// unknown action is a decoding error).
        let trace: [StarlightSurveyorsAction]?
        /// Whether the result is verified (nil when false; the synthesized encoding leaves a nil key out).
        let verified: Bool?
    }

    /// The keys of the encoded progress.
    private enum CodingKeys: String, CodingKey {
        /// The won levels, an array sorted by level.
        case solved
        /// The highest open level.
        case frontier
    }

    /// Decodes progress; the won levels are an array of `{actionsSpent, level, stars, trace, verified}`, where a
    /// missing trace is empty and a missing verified flag is false.
    ///
    /// - Throws: `DecodingError.dataCorrupted` for a frontier outside 1 … 100, a won level outside 1 … 100 or listed
    ///   twice, stars outside 1 … 3 or a count below 1; `DecodingError.keyNotFound` for a missing key.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let frontier: Int = try container.decode(Int.self, forKey: .frontier)
        let entries: [Entry] = try container.decode([Entry].self, forKey: .solved)
        guard Self.levels.contains(frontier) else {
            throw DecodingError.dataCorruptedError(forKey: .frontier, in: container,
                                                   debugDescription: "frontier outside 1 … 100")
        }
        var solved: [Int: Result] = [:]
        for entry in entries {
            guard Self.levels.contains(entry.level), solved[entry.level] == nil,
                  Self.isValidResult(actionsSpent: entry.actionsSpent, stars: entry.stars) else {
                throw DecodingError.dataCorruptedError(forKey: .solved, in: container,
                                                       debugDescription: "invalid won level \(entry.level)")
            }
            solved[entry.level] = Result(actionsSpent: entry.actionsSpent, stars: entry.stars,
                                         trace: entry.trace ?? [], verified: entry.verified ?? false)
        }
        self.solved = solved
        self.frontier = frontier
    }

    /// Encodes the frontier and the won levels as an array sorted by level (trace only when not empty, verified only
    /// when true).
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(frontier, forKey: .frontier)
        var entries: [Entry] = []
        for level in solved.keys.sorted() {
            guard let result = solved[level] else { continue }
            entries.append(Entry(level: level, actionsSpent: result.actionsSpent, stars: result.stars,
                                 trace: result.trace.isEmpty ? nil : result.trace,
                                 verified: result.verified ? true : nil))
        }
        try container.encode(entries, forKey: .solved)
    }
}
