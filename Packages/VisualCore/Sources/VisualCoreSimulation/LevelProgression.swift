// LevelProgression — feature R03-G02-07 T-R03G0207-004 (agent A) (FR-R03G0207-003, 004, 006, 011; research D1, D4;
// data-model.md §Shared (VisualCoreSimulation); contract
// specs/r03-g02-07-onboarding-progression-and-accessib/contracts/guide.md §VisualCoreSimulation). The game-independent
// progression lifted from Harmonic Helix (R03-G01-07): a player's progress through a catalog of banded levels, the rule
// that opens a level, the level list, the progress's canonical encoding and the three-level hint ladder. A game
// supplies only its constants through ``LevelProgressRules``.
//
// Level ids are the rules' prefix and the level number in three digits ("hh-001" … "hh-100"); the band of level n is
// b = (n − 1) / perBand + 1. Opening rule: level n is open exactly when n = 1, or level n − 1 is solved, or
// n = perBand · b + 1 (b ≥ 1) and at least bandOpening levels of band b are solved. Nothing is stored about openness:
// the rule is a pure function of the solved set, so it cannot drift. The solved and unaided sets only grow;
// unaided ⊆ solved; seen cards ⊆ the rules' card ids; the tutorial step is 0 … finishedStep; the last opened level is
// a catalog id or nil.
//
// Canonical bytes, written by hand rather than by `JSONEncoder` (whose escaping is not a contract):
// {"cards":[…],"last":"<id>"|null,"schema":1,"solved":[…],"tutorialStep":n,"unaided":[…]} — keys sorted, no spaces,
// id lists sorted and unique, ids plain ASCII. The digest is `StableHash.sha256Hex` of exactly those bytes.
// Decode order: more than 16,384 bytes → `tooLarge`; not a JSON object, or a schema that is missing or not an integer →
// `damaged`; schema other than 1 → `schema(n)`; a key missing, an extra key or a mistyped value → `damaged`; then
// solved (unknown id, duplicate), unaided (unknown id, duplicate, not solved), cards (not a card id, duplicate),
// tutorial step (outside 0 … finishedStep), last (unknown id). Id lists that are unique but not sorted are accepted
// and sorted, so the decoded value re-encodes canonically. Integers and fixed strings only; no clock, no random source.
import Foundation
import VisualCoreMath

/// The constants of one game's progression: its id prefix, catalog size, bands, band-opening count, tutorial length,
/// idea-card levels, reason code and complete header. Conforming types are usually caseless enums.
///
/// Range: `idPrefix` non-empty plain ASCII; `levelCount` 1 … 999; `perBand` ≥ 1; `bandOpening` 0 … `perBand`;
/// `finishedStep` ≥ 0; `cardIDs` sorted, unique catalog ids. Cost: O(1) per read. Deterministic.
public protocol LevelProgressRules: Sendable {
    /// The id prefix, e.g. "hh-" or "rc-"; a level id is this prefix and the level number in three digits.
    static var idPrefix: String { get }
    /// The catalog's level count, e.g. 100.
    static var levelCount: Int { get }
    /// Levels per band, e.g. 20.
    static var perBand: Int { get }
    /// Solved levels of band b that open band b + 1, e.g. 10.
    static var bandOpening: Int { get }
    /// The last tutorial step (finished), e.g. 4.
    static var finishedStep: Int { get }
    /// The idea-card level ids, sorted and unique.
    static var cardIDs: [String] { get }
    /// The stable reason code of every progress error, e.g. "r3-g01.progress".
    static var reasonCode: String { get }
    /// The header shown when every level is solved, e.g. "Every braid threaded".
    static var completeHeader: String { get }
}

/// Why a locked or unknown level was not opened. The progress is unchanged.
///
/// Range: `previous` 1 … levelCount − 1, `band` 1 … bands − 1. Cost: O(1). Deterministic.
public enum LevelOpenRefusal: Error, Sendable, Equatable {
    /// The level is not a band opener and level `previous` (the one before it) is not solved.
    case locked(previous: Int)
    /// The level opens band `band` + 1; neither level `previous` nor the band-opening count of band `band` is solved.
    case lockedBand(previous: Int, band: Int)
    /// The id is not a catalog id (the id given).
    case unknownLevel(String)

    /// The sentence shown and announced for a band-opening count of 10, the count of both shipped games:
    /// "Locked: solve level k first.", "Locked: solve level k or 10 levels of band b." or "No such level.".
    /// Equal to `text(bandOpening: 10)`. Cost: O(1). Deterministic.
    public var text: String {
        text(bandOpening: 10)
    }

    /// The sentence shown and announced for rules whose band-opening count is `bandOpening`:
    /// "Locked: solve level k first.", "Locked: solve level k or N levels of band b." (N = `bandOpening`) or
    /// "No such level.". Range: `bandOpening` any integer, printed as given. Cost: O(1). Deterministic.
    public func text(bandOpening: Int) -> String {
        switch self {
        case .locked(let previous): "Locked: solve level \(previous) first."
        case .lockedBand(let previous, let band):
            "Locked: solve level \(previous) or \(bandOpening) levels of band \(band)."
        case .unknownLevel: "No such level."
        }
    }
}

/// Why stored progress bytes were refused. The caller then starts from ``LevelProgress/fresh``. The stable reason
/// code of every case is the rules' ``LevelProgressRules/reasonCode``.
///
/// Cost: O(1). Deterministic.
public enum LevelProgressError: Error, Sendable, Equatable {
    /// Not the progress shape: unreadable JSON, not an object, a missing or extra key, or a mistyped value.
    case damaged
    /// The schema is not 1 (the value found).
    case schema(Int)
    /// An id in `solved`, `unaided` or `last` is not a catalog id.
    case unknownLevel(String)
    /// An id appears twice in one list.
    case duplicate(String)
    /// An unaided id is not solved.
    case unaidedNotSolved(String)
    /// A card id is not one of the rules' card ids.
    case cardNotAuthored(String)
    /// The tutorial step is outside 0 … finishedStep (the value found).
    case tutorialStep(Int)
    /// The input is larger than ``LevelProgress/maxBytes``.
    case tooLarge
}

/// The player's progress under `Rules`: solved and unaided levels, seen idea cards, the tutorial step and the last
/// opened level.
///
/// Invariants: every list holds sorted, unique catalog ids; `unaided` ⊆ `solved`; `cards` ⊆ `Rules.cardIDs`;
/// `tutorialStep` 0 … `Rules.finishedStep`. Every operation returns a new value and keeps the invariants. Encoded size
/// stays below 4 KB for 100 levels and 8 cards. Deterministic; no clock, random source or device read.
public struct LevelProgress<Rules: LevelProgressRules>: Sendable, Equatable {
    /// The stored-form schema: 1. Cost: O(1).
    public static var schema: Int { 1 }
    /// The largest accepted stored form, bytes: 16,384. Cost: O(1).
    public static var maxBytes: Int { 16_384 }

    /// A first-time player's progress: nothing solved, no card seen, tutorial step 0, no last level. Cost: O(1).
    public static var fresh: LevelProgress {
        LevelProgress(solved: [], unaided: [], cards: [], tutorialStep: 0, last: nil)
    }

    /// The solved level ids, sorted and unique; only grows.
    public let solved: [String]
    /// The ids solved without the third hint level, sorted and unique, ⊆ `solved`; only grows.
    public let unaided: [String]
    /// The idea-card level ids whose card was shown, sorted and unique.
    public let cards: [String]
    /// The tutorial step, 0 … `Rules.finishedStep` (the last = finished).
    public let tutorialStep: Int
    /// The id of the last opened level, or nil before the first opening.
    public let last: String?

    /// A progress of already checked values.
    private init(solved: [String], unaided: [String], cards: [String], tutorialStep: Int, last: String?) {
        self.solved = solved
        self.unaided = unaided
        self.cards = cards
        self.tutorialStep = tutorialStep
        self.last = last
    }

    // MARK: Ids

    /// The id of level `number`: the rules' prefix and the number in three digits (1 → "<prefix>001"). Numbers of
    /// more than three digits are written in full. Cost: O(1). Deterministic.
    public static func id(of number: Int) -> String {
        let digits: String = String(number)
        return Rules.idPrefix + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The level number of a catalog id, or nil when `id` is not exactly the prefix and three digits naming a level
    /// 1 … `Rules.levelCount`. Cost: O(1). Deterministic.
    public static func number(of id: String) -> Int? {
        let prefix: String = Rules.idPrefix
        guard id.utf8.count == prefix.utf8.count + 3, id.hasPrefix(prefix) else { return nil }
        guard let number = Int(id.dropFirst(prefix.count)), number >= 1, number <= Rules.levelCount else {
            return nil
        }
        return Self.id(of: number) == id ? number : nil
    }

    /// The band of level `number`: (number − 1) / `Rules.perBand` + 1, 1 … bands for a catalog number.
    /// Cost: O(1). Deterministic.
    public static func band(of number: Int) -> Int {
        (number - 1) / Rules.perBand + 1
    }

    // MARK: Opening rule

    /// Whether level `number` is open by the opening rule (see the file header). Numbers outside
    /// 1 … `Rules.levelCount` are never open.
    ///
    /// Cost: O(solved) (at most levelCount string comparisons for the band count). Deterministic.
    public func isOpen(_ number: Int) -> Bool {
        guard number >= 1, number <= Rules.levelCount else { return false }
        if number == 1 { return true }
        if solved.contains(Self.id(of: number - 1)) { return true }
        if (number - 1) % Rules.perBand == 0 {
            return solvedCount(band: (number - 1) / Rules.perBand) >= Rules.bandOpening
        }
        return false
    }

    /// The number of solved levels of band `band`. Cost: O(solved).
    func solvedCount(band: Int) -> Int {
        var count: Int = 0
        for id in solved {
            if let number = Self.number(of: id), Self.band(of: number) == band { count += 1 }
        }
        return count
    }

    /// Opens level `id`: the progress with `last` set to `id`, or the refusal for an unknown or locked level (the
    /// band opener of band b + 1, b ≥ 1, refuses with `lockedBand(previous: perBand · b, band: b)`). Opening a solved
    /// level keeps its solved mark (the play starts fresh; plays are not part of the progress).
    ///
    /// Cost: O(solved). Deterministic.
    public func open(_ id: String) -> Result<LevelProgress, LevelOpenRefusal> {
        guard let number = Self.number(of: id) else { return .failure(.unknownLevel(id)) }
        guard isOpen(number) else {
            if number > 1 && (number - 1) % Rules.perBand == 0 {
                return .failure(.lockedBand(previous: number - 1, band: (number - 1) / Rules.perBand))
            }
            return .failure(.locked(previous: number - 1))
        }
        return .success(LevelProgress(solved: solved, unaided: unaided, cards: cards, tutorialStep: tutorialStep,
                                      last: id))
    }

    // MARK: Changes

    /// Records a solve of level `id`, marking it unaided when `unaided` is true. The sets only grow: a later aided
    /// solve keeps an earlier unaided mark. An id that is not a catalog id changes nothing.
    ///
    /// Cost: O(solved · log solved). Deterministic.
    public func recordSolve(_ id: String, unaided: Bool) -> LevelProgress {
        guard Self.number(of: id) != nil else { return self }
        let newSolved: [String] = Self.inserting(id, into: solved)
        let newUnaided: [String] = unaided ? Self.inserting(id, into: self.unaided) : self.unaided
        return LevelProgress(solved: newSolved, unaided: newUnaided, cards: cards, tutorialStep: tutorialStep,
                             last: last)
    }

    /// Records that the idea card of level `id` was shown. An id that is not one of `Rules.cardIDs` changes nothing.
    /// Cost: O(cards). Deterministic.
    public func markCardSeen(_ id: String) -> LevelProgress {
        guard Rules.cardIDs.contains(id) else { return self }
        return LevelProgress(solved: solved, unaided: unaided, cards: Self.inserting(id, into: cards),
                             tutorialStep: tutorialStep, last: last)
    }

    /// The idea card shown on opening level `levelID` (R03-G05-07, lifted from the five round-three tutorials): the
    /// level's note in `notes` when `enabled`, the level is one of `Rules.cardIDs` and its card has not been seen
    /// (`cards`), else nil.
    ///
    /// Range: any level id. Cost: O(cards). Deterministic.
    public func ideaCard(levelID: String, notes: [String: String], enabled: Bool) -> String? {
        guard enabled, Rules.cardIDs.contains(levelID), !cards.contains(levelID) else { return nil }
        return notes[levelID]
    }

    /// The progress with tutorial step `step`; a step outside 0 … `Rules.finishedStep` changes nothing.
    /// Cost: O(1). Deterministic.
    public func setTutorialStep(_ step: Int) -> LevelProgress {
        guard step >= 0, step <= Rules.finishedStep else { return self }
        return LevelProgress(solved: solved, unaided: unaided, cards: cards, tutorialStep: step, last: last)
    }

    /// `list` with `id` inserted, sorted and unique. Cost: O(n log n).
    private static func inserting(_ id: String, into list: [String]) -> [String] {
        if list.contains(id) { return list }
        var next: [String] = list
        next.append(id)
        next.sort()
        return next
    }

    // MARK: Canonical encoding

    /// The canonical stored form (see the file header): sorted keys, no spaces, sorted id lists, `null` for no last
    /// level. Deterministic and identical on every platform. Cost: O(ids).
    public func encoded() -> Data {
        var text: String = "{\"cards\":" + Self.list(cards)
        text += ",\"last\":" + (last.map { (id: String) -> String in "\"" + id + "\"" } ?? "null")
        text += ",\"schema\":\(Self.schema)"
        text += ",\"solved\":" + Self.list(solved)
        text += ",\"tutorialStep\":\(tutorialStep)"
        text += ",\"unaided\":" + Self.list(unaided) + "}"
        return Data(text.utf8)
    }

    /// The JSON array of `ids` (plain ASCII ids need no escaping). Cost: O(ids).
    private static func list(_ ids: [String]) -> String {
        var quoted: [String] = []
        for id in ids { quoted.append("\"" + id + "\"") }
        return "[" + quoted.joined(separator: ",") + "]"
    }

    /// The lowercase hex SHA-256 (`StableHash.sha256Hex`) of ``encoded()``: 64 characters. Cost: O(ids).
    /// Deterministic.
    public var digest: String {
        StableHash.sha256Hex(Array(encoded()))
    }

    /// Decodes and re-checks a stored progress in the order of the file header.
    ///
    /// Range: inputs of at most ``maxBytes`` bytes. Cost: O(size + ids · log ids). Deterministic.
    /// - Throws: the first ``LevelProgressError`` in that order.
    public static func decode(_ data: Data) throws(LevelProgressError) -> LevelProgress {
        guard data.count <= maxBytes else { throw .tooLarge }
        let parsed: Any
        do { parsed = try JSONSerialization.jsonObject(with: data, options: []) } catch { throw .damaged }
        guard let object = parsed as? [String: Any] else { throw .damaged }
        guard let schemaValue = object["schema"], let schemaNumber = integer(schemaValue) else { throw .damaged }
        guard schemaNumber == schema else { throw .schema(schemaNumber) }
        let keys: Set<String> = ["cards", "last", "schema", "solved", "tutorialStep", "unaided"]
        guard Set(object.keys) == keys else { throw .damaged }
        guard let solvedRaw = strings(object["solved"]), let unaidedRaw = strings(object["unaided"]),
              let cardsRaw = strings(object["cards"]), let stepValue = object["tutorialStep"],
              let step = integer(stepValue), let lastValue = object["last"] else { throw .damaged }
        let last: String?
        if lastValue is NSNull {
            last = nil
        } else if let text = lastValue as? String {
            last = text
        } else {
            throw .damaged
        }
        let solved: [String] = try checkedLevels(solvedRaw)
        let unaided: [String] = try checkedLevels(unaidedRaw)
        for id in unaided where !solved.contains(id) { throw .unaidedNotSolved(id) }
        var cards: [String] = []
        for id in cardsRaw {
            guard Rules.cardIDs.contains(id) else { throw .cardNotAuthored(id) }
            guard !cards.contains(id) else { throw .duplicate(id) }
            cards.append(id)
        }
        guard step >= 0, step <= Rules.finishedStep else { throw .tutorialStep(step) }
        if let id = last, number(of: id) == nil { throw .unknownLevel(id) }
        return LevelProgress(solved: solved, unaided: unaided, cards: cards.sorted(), tutorialStep: step, last: last)
    }

    /// `ids` checked as catalog ids without duplicates, sorted. Cost: O(n log n).
    private static func checkedLevels(_ ids: [String]) throws(LevelProgressError) -> [String] {
        var seen: Set<String> = []
        for id in ids {
            guard number(of: id) != nil else { throw .unknownLevel(id) }
            guard seen.insert(id).inserted else { throw .duplicate(id) }
        }
        return ids.sorted()
    }

    /// A JSON array of strings, or nil for any other value. Cost: O(n).
    private static func strings(_ value: Any?) -> [String]? {
        guard let array = value as? [Any] else { return nil }
        var out: [String] = []
        for element in array {
            guard let text = element as? String else { return nil }
            out.append(text)
        }
        return out
    }

    /// A JSON integer, or nil for a boolean, a fraction, a string or any other value. `JSONSerialization` gives
    /// numbers as `NSNumber`; booleans carry the Objective-C type "c" and fractions "d" or "f". Cost: O(1).
    private static func integer(_ value: Any) -> Int? {
        guard let number = value as? NSNumber, !(value is String) else { return nil }
        let type: String = String(cString: number.objCType)
        guard type != "c", type != "B", type != "d", type != "f" else { return nil }
        return number.intValue
    }
}

// MARK: - Level list

/// The state of one level in the level list. Cost: O(1). Deterministic.
public enum LevelState: String, Sendable, Equatable {
    /// The opening rule does not open it.
    case locked
    /// Open and not solved.
    case open
    /// Solved (always open).
    case solved
}

/// One level of the level list.
///
/// Range: `number` 1 … levelCount, `band` 1 … bands. Cost: O(1). Deterministic.
public struct LevelListEntry: Sendable, Equatable {
    /// The catalog id.
    public let id: String
    /// The level number, 1 … levelCount.
    public let number: Int
    /// The band, 1 … bands.
    public let band: Int
    /// Locked, open or solved.
    public let state: LevelState
    /// True for a solved level solved without the third hint level.
    public let unaided: Bool

    /// The spoken label: "Level <n>, band <b>, <state>" with the state word "locked", "open" or "solved", plus
    /// ", unaided" for an unaided solved level (e.g. "Level 23, band 2, solved, unaided"). Cost: O(1). Deterministic.
    public var accessibilityLabel: String {
        var text: String = "Level \(number), band \(band), \(state.rawValue)"
        if state == .solved && unaided { text += ", unaided" }
        return text
    }
}

/// Every level in catalog order with its state, derived from a progress under `Rules`.
///
/// Cost: O(levelCount · solved) to build. Deterministic.
public struct LevelList<Rules: LevelProgressRules>: Sendable, Equatable {
    /// The header shown when every level is solved: `Rules.completeHeader`. Cost: O(1).
    public static var completeHeader: String { Rules.completeHeader }

    /// The `Rules.levelCount` entries, level 1 first.
    public let entries: [LevelListEntry]

    /// The list of `progress`: each level's state by the opening rule and its unaided mark.
    /// Cost: O(levelCount · solved). Deterministic.
    public init(progress: LevelProgress<Rules>) {
        var list: [LevelListEntry] = []
        for number in stride(from: 1, through: Rules.levelCount, by: 1) {
            let id: String = LevelProgress<Rules>.id(of: number)
            let state: LevelState
            if progress.solved.contains(id) {
                state = .solved
            } else if progress.isOpen(number) {
                state = .open
            } else {
                state = .locked
            }
            list.append(LevelListEntry(id: id, number: number, band: LevelProgress<Rules>.band(of: number),
                                       state: state, unaided: state == .solved && progress.unaided.contains(id)))
        }
        entries = list
    }

    /// The entries grouped by band: arrays of `Rules.perBand` (the last may be shorter), band 1 first.
    /// Cost: O(levelCount). Deterministic.
    public var bands: [[LevelListEntry]] {
        var groups: [[LevelListEntry]] = []
        var start: Int = 0
        while start < entries.count {
            let end: Int = min(start + Rules.perBand, entries.count)
            groups.append(Array(entries[start..<end]))
            start = end
        }
        return groups
    }

    /// True when every level is solved (the header then reads ``completeHeader``). Cost: O(levelCount).
    /// Deterministic.
    public var allSolved: Bool {
        entries.allSatisfy { (entry: LevelListEntry) -> Bool in entry.state == .solved }
    }
}

// MARK: - Hint ladder

/// The three-level hint ladder of one play (research D4): level 0 (no hint) … 3 (exact target). Reaching level 3
/// marks the play aided; a restart returns the level to 0 and keeps the aided mark; a new play is `HintLadder()`.
///
/// Range: `level` 0 … ``maximumLevel``. Cost: O(1) per operation. Deterministic.
public struct HintLadder: Sendable, Equatable {
    /// The highest hint level: 3.
    public static let maximumLevel: Int = 3

    /// The current hint level, 0 … 3.
    public private(set) var level: Int
    /// True once level 3 was reached in this play; kept by ``reset()``.
    public private(set) var aided: Bool

    /// A new play's ladder: level 0, not aided. Cost: O(1).
    public init() {
        level = 0
        aided = false
    }

    /// The ladder one level higher, capped at 3; `aided` becomes true when the level reaches 3.
    /// Cost: O(1). Deterministic.
    public func advanced() -> HintLadder {
        var next: HintLadder = self
        next.level = min(level + 1, Self.maximumLevel)
        if next.level == Self.maximumLevel { next.aided = true }
        return next
    }

    /// The ladder at level 0 with `aided` kept (a restart). Cost: O(1). Deterministic.
    public func reset() -> HintLadder {
        var next: HintLadder = self
        next.level = 0
        return next
    }
}
