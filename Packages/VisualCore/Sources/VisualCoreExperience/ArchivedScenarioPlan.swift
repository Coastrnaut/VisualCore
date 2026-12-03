// ArchivedScenarioPlan — feature R03-G02-10 T-R03G0210-002 (agent A) (FR-R03G0210-012; data-model.md §Archived
// scenario plan; research R2, R3; contract specs/r03-g02-10-implementation-lock-and-device-read/contracts/api.md).
// The archived acceptance rows S001 … S080 and fault cases F001 … F050 of a round-three game, lifted from Harmonic
// Helix (`HarmonicHelixScenarios`, R03-G01-10) so every round-three game names and titles its 141 scenarios the same
// way. The twelve conditions and 25 fault kinds are the same for every round-three game; a game supplies only its
// code, its level prefix and its 80 archived seeds. Helix's titles are reproduced byte for byte for gameCode
// "R03-G01" and prefix "hh". Fixed strings and integer arithmetic only; no clock, no random source, no file access.

/// The round-three archived acceptance-row and fault-case plan of one game.
///
/// Row r (1 … 80) has condition (r − 1) mod 12, archived level (13 · r) mod 100 + 1, config group r mod 8 and runs on
/// level (r − 1) mod 5 + 1; case f (1 … 50) has kind (f − 1) mod 25, archived level (17 · f) mod 100 + 1, ticks 9 · f,
/// quality f mod 3 and runs on level (f − 1) mod 5 + 1. Fail-closed: ``init(gameCode:levelPrefix:seeds:)`` refuses
/// malformed input; the title of a row outside 1 … 80 uses "?" for the seed. Cost: O(1) to store (80 short strings).
/// Deterministic: equal inputs give equal plans and equal titles.
public struct ArchivedScenarioPlan: Sendable, Equatable {
    /// The number of archived acceptance rows: 80 (S001 … S080).
    public static let acceptanceRows: Int = 80
    /// The number of archived fault cases: 50 (F001 … F050).
    public static let faultCases: Int = 50
    /// The levels a row or case may run on: 5 (at most four certified wins from the opening level).
    public static let reachableLevels: Int = 5

    /// The twelve archived acceptance conditions, in the order the archived rows cycle through them (row r has
    /// condition (r − 1) mod 12).
    public static let conditions: [String] = [
        "Load/reset", "Win", "Failure", "Undo/redo", "Replay", "Gesture", "Accessibility", "Graphics", "Performance",
        "Privacy", "Backgrounding", "iOS compatibility",
    ]

    /// The 25 archived fault kinds (the mutation text after "inject"), in case order: case f has kind (f − 1) mod 25.
    public static let faultKinds: [String] = [
        "EGL context recreation", "rapid pause/resume", "invalid zero tick", "NaN input payload",
        "negative parameter", "excess object count", "end-of-level save", "graphics thermal tier switch",
        "display rotation", "motion reduction", "screen reader focus", "corrupt save checksum",
        "shader variant compile fail", "out of memory warning", "double tap during drag", "level catalog mismatch",
        "unavailable optional feature", "camera clipping", "two fingers release simultaneously",
        "multiple undo stacks", "lost GL surface", "disk write interruption", "restarted process",
        "keyboard focus handoff", "long procedural scene",
    ]

    /// The archived game code, for example "R03-G02" (Harmonic Helix "R03-G01").
    public let gameCode: String
    /// The level id prefix, for example "rc" (Harmonic Helix "hh").
    public let levelPrefix: String
    /// The archived seeds of rows S001 … S080, verbatim: 80 strings of 12 lowercase hexadecimal digits.
    public let seeds: [String]

    /// A plan for `gameCode`, `levelPrefix` and `seeds`; nil when the code does not match `R<dd>-G<dd>`, the prefix is
    /// not 1 … 8 lowercase ASCII letters, or the seeds are not exactly 80 strings of 12 lowercase hexadecimal digits.
    /// Cost: O(total seed length). Deterministic.
    public init?(gameCode: String, levelPrefix: String, seeds: [String]) {
        guard Self.isGameCode(gameCode), Self.isLevelPrefix(levelPrefix), seeds.count == Self.acceptanceRows else {
            return nil
        }
        for seed in seeds where !Self.isSeed(seed) { return nil }
        self.gameCode = gameCode
        self.levelPrefix = levelPrefix
        self.seeds = seeds
    }

    // MARK: Names and numbers

    /// `number` written with at least `width` digits (zeros in front), for example `padded(7, 3)` "007".
    /// Cost: O(width). Deterministic.
    public static func padded(_ number: Int, _ width: Int) -> String {
        let digits: String = String(number)
        return String(repeating: "0", count: max(0, width - digits.count)) + digits
    }

    /// The scenario name of acceptance row `row` (1 … 80): `acceptance-01` … `acceptance-80`. Cost: O(1).
    public static func acceptanceName(_ row: Int) -> String { "acceptance-" + padded(row, 2) }

    /// The scenario name of fault case `number` (1 … 50): `fault-01` … `fault-50`. Cost: O(1).
    public static func faultName(_ number: Int) -> String { "fault-" + padded(number, 2) }

    /// The level a row or case runs on: (n − 1) mod 5 + 1, in 1 … 5 for every `number`. Cost: O(1).
    public static func analogLevel(_ number: Int) -> Int {
        ((number - 1) % reachableLevels + reachableLevels) % reachableLevels + 1
    }

    /// The archived condition of acceptance row `row`, for example "Load/reset" for rows 1 and 13. Cost: O(1).
    public static func condition(_ row: Int) -> String {
        let count: Int = conditions.count
        return conditions[((row - 1) % count + count) % count]
    }

    /// The archived level of acceptance row `row`: (13 · row) mod 100 + 1 (014, 027, 040, …). Cost: O(1).
    public static func archivedLevel(_ row: Int) -> Int { (13 * row % 100 + 100) % 100 + 1 }

    /// The archived kind of fault case `number`, for example "EGL context recreation" for cases 1 and 26. Cost: O(1).
    public static func faultKind(_ number: Int) -> String {
        let count: Int = faultKinds.count
        return faultKinds[((number - 1) % count + count) % count]
    }

    /// The archived tick count of fault case `number`: 9 · max(number, 0) (the steps before its injection entry).
    /// Cost: O(1).
    public static func faultTicks(_ number: Int) -> Int { 9 * max(number, 0) }

    /// The archived level of fault case `number`: (17 · number) mod 100 + 1 (018, 035, 052, …). Cost: O(1).
    public static func faultArchivedLevel(_ number: Int) -> Int { (17 * number % 100 + 100) % 100 + 1 }

    // MARK: Titles

    /// The id of level `number` of this game: the prefix, "-" and three digits, for example "rc-001". Cost: O(1).
    public func levelID(_ number: Int) -> String { levelPrefix + "-" + Self.padded(number, 3) }

    /// The title of acceptance row `row` (1 … 80): the archived id, condition, level, seed and config group, and the
    /// level it runs on, for example "R03-G01-S001 Load/reset: archived level 014, seed 518e0c5841c4, config group 1;
    /// runs on hh-001". A row outside 1 … 80 shows the seed as "?". Cost: O(1). Deterministic.
    public func acceptanceTitle(_ row: Int) -> String {
        let seed: String = (1...seeds.count).contains(row) ? seeds[row - 1] : "?"
        return gameCode + "-S" + Self.padded(row, 3) + " " + Self.condition(row) + ": archived level "
            + Self.padded(Self.archivedLevel(row), 3) + ", seed " + seed + ", config group " + String(row % 8)
            + "; runs on " + levelID(Self.analogLevel(row))
    }

    /// The title of fault case `number` (1 … 50), for example "F001 EGL context recreation: archived level 018 after
    /// 9 fixed ticks, quality 1; runs on hh-001". Cost: O(1). Deterministic.
    public func faultTitle(_ number: Int) -> String {
        "F" + Self.padded(number, 3) + " " + Self.faultKind(number) + ": archived level "
            + Self.padded(Self.faultArchivedLevel(number), 3) + " after " + String(Self.faultTicks(number))
            + " fixed ticks, quality " + String(number % 3) + "; runs on " + levelID(Self.analogLevel(number))
    }

    // MARK: Validation

    /// Whether `code` is "R", two ASCII digits, "-G" and two ASCII digits. Cost: O(length).
    private static func isGameCode(_ code: String) -> Bool {
        let bytes: [UInt8] = Array(code.utf8)
        guard bytes.count == 7, bytes[0] == UInt8(ascii: "R"), bytes[3] == UInt8(ascii: "-"),
              bytes[4] == UInt8(ascii: "G") else { return false }
        for index in [1, 2, 5, 6] where !isDigit(bytes[index]) { return false }
        return true
    }

    /// Whether `prefix` is 1 … 8 lowercase ASCII letters. Cost: O(length).
    private static func isLevelPrefix(_ prefix: String) -> Bool {
        let bytes: [UInt8] = Array(prefix.utf8)
        guard (1...8).contains(bytes.count) else { return false }
        for byte in bytes where !(UInt8(ascii: "a")...UInt8(ascii: "z")).contains(byte) { return false }
        return true
    }

    /// Whether `seed` is exactly 12 lowercase hexadecimal digits. Cost: O(length).
    private static func isSeed(_ seed: String) -> Bool {
        let bytes: [UInt8] = Array(seed.utf8)
        guard bytes.count == 12 else { return false }
        for byte in bytes where !(isDigit(byte) || (UInt8(ascii: "a")...UInt8(ascii: "f")).contains(byte)) {
            return false
        }
        return true
    }

    /// Whether `byte` is an ASCII digit. Cost: O(1).
    private static func isDigit(_ byte: UInt8) -> Bool { (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) }
}
