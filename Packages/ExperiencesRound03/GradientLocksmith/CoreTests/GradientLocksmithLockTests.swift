// GradientLocksmithLockTests — feature R03-G06-01 T-R03G0601-009 (FR-R03G0601-004 … 007, 011; SC-R03G0601-004, 007;
// clarifications 1 and 5; analysis A1, A2). Every shown hue against the plain integer reading, every turn against a
// brute-force chain walk, every reachable board of every fixture judged equal to an independent evaluation, nine
// named boards with hand-worked facts, the prefix form against an independent prefix judgement, the prefix offsets,
// offsets of another length, the pin and wheel texts (shorter-way turns equal to `RingTurns.distance` on every offset
// of S 3 … 12), and the pinned readout hash and judgement digest with the digest's limit.
//
// Independence: the evaluation never calls the lock, `CellGrid`, `DriveTree` or `HueStep.adding`. A shown hue is
// `hues[w][((p − r) % S + S) % S]` on plain integers; a pin holds when `(inner + δ) % 12 == outer`; conflicts are
// re-found over every wheel pair (u, v) with v − u = 1 and every spoke, skipping pinned places, u-major then spoke; a
// turn walks each wheel's driver chain, multiplying the signs, and moves the wheels whose chain reaches the turned
// wheel. The reachable boards are re-enumerated by a separate breadth-first walk with its own move list.
//
// Boards (worked out before the run with an independent model of the rules):
// - r03-g06-fx-small (0, 1, 2) opens: pins 0 → 6 and 5 → 11; readout bytes 0,6,3 | 3,7,1 | 6,5,11 | 9,3,8 (spoke by
//   spoke, core outward). Its start (0, 0, 0) is pin.0.0 (wheel 1 shows 7, not 6). 16 boards are reachable.
// - gl-short (fx-small with pin (1, 2, δ 7)) at (0, 1, 2): pin 1 shows 11 where 5 + 7 = 0 is needed, one hue step
//   short: pin.1.2.
// - gl-lit (counterexample 1) at offset 5: the pin is lit, but seam places (0, 1) and (0, 4) show hues 2 and 8 on both
//   sides: conflict.0.1.
// - gl-01-wrap (0, 0) opens through δ 11 from hue 0 to hue 11.
// - gl-04-gear-against: turning wheel 1 by +1 from the start gives (0, 1, 0, 5) (wheel 3 against it), pin.0.0 with the
//   conflict (2, 0); (0, 3, 0, 3) opens although wheel 0 at spoke 0 and wheel 1 at spoke 1 both show hue 0 (a
//   diagonal never conflicts).
// - gl-05-chain (0, 6, 0, 0) opens: wheel 3 follows wheel 2 follows wheel 1, sign product +1.
// - gl-06-fixed-middle (0, 4, 0, 2, 4): both pins on seam 1 (outer side the fixed wheel 2) hold, and pin (2, 2, δ 8)
//   with the fixed wheel 2 as its inner side is the first unmet: pin.2.2.
// - Digest: gl-bound-8 reaches exactly 4,096 boards (defined); gl-bound-9 reaches 6,561 (nil).
//
// Pinning rule (tasks.md T-R03G0601-009): a pinned value "RECORD" prints the computed hash and records an issue; the
// lead pins the value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithLockTests {
    typealias Level = GradientLocksmithLevel
    typealias Lock = GradientLocksmithLock
    typealias Fixtures = GradientLocksmithLevelTests
    typealias E = GradientLocksmithError

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g06-fx-small open board (0, 1, 2). "RECORD" until the lead pins the value
    /// printed by two agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedOpenReadout: String =
        "d975066770999408df56c0fd94b779414b2e9d47be5cf452fa677fc0b39e5570"
    /// The pinned judgement digest of r03-g06-fx-small (16 boards). "RECORD" until the lead pins the value printed by
    /// two agreeing host runs; the test records an issue while it is "RECORD".
    static let pinnedSmallDigest: String =
        "c3e6fa5cf3517875e302375457a1d1f979f1b47bdb2aa2e3c828425e043cd834"

    // MARK: Levels of the lock tests

    /// gl-lit (counterexample 1): S 6, wheel 1 free painted 1, 6, 2, 6, 7, 8 over the core 0, 2, … 10, one pin
    /// (0, 0, δ 6).
    static func lit() throws(E) -> Level {
        try Level(id: "gl-lit", sectors: 6,
                  wheels: [Fixtures.fixed([0, 2, 4, 6, 8, 10]), Fixtures.free([1, 6, 2, 6, 7, 8])],
                  pins: [Fixtures.pin(0, 0, 6)], budget: 6)
    }

    /// gl-short: r03-g06-fx-small with its second pin needing δ 7 instead of 6.
    static func short() throws(E) -> Level {
        try Level(id: "gl-short", sectors: 4, wheels: Fixtures.baseWheels,
                  pins: [Fixtures.pin(0, 0, 6), Fixtures.pin(1, 2, 7)], budget: 6)
    }

    /// gl-bound-<S>: S sectors, the core painted 0 … S − 1 and four free wheels w = 1 … 4 painted (k + w) % 12, one
    /// pin (0, 0, δ 2): S⁴ settings are reachable.
    static func bound(sectors: Int) throws(E) -> Level {
        var core: [Int] = []
        for k in 0..<sectors { core.append(k) }
        var wheels: [LockWheel] = [Fixtures.fixed(core)]
        for w in 1...4 {
            var painting: [Int] = []
            for k in 0..<sectors { painting.append((k + w) % 12) }
            wheels.append(Fixtures.free(painting))
        }
        return try Level(id: "gl-bound-\(sectors)", sectors: sectors, wheels: wheels, pins: [Fixtures.pin(0, 0, 2)],
                         budget: 60)
    }

    /// gl-text-<S>: S sectors, the core painted 0 … S − 1, wheel 1 free painted (k + 1) % 12 starting at 2, one pin
    /// (0, 0, δ 1) (unmet at the start: wheel 1 shows S − 1 there).
    static func textLevel(sectors: Int) throws(E) -> Level {
        var core: [Int] = []
        var painting: [Int] = []
        for k in 0..<sectors {
            core.append(k)
            painting.append((k + 1) % 12)
        }
        return try Level(id: "gl-text-\(sectors)", sectors: sectors,
                         wheels: [Fixtures.fixed(core), Fixtures.free(painting, start: 2)],
                         pins: [Fixtures.pin(0, 0, 1)], budget: 10)
    }

    // MARK: Independent evaluation

    /// A judgement recomputed independently: pins as [inner, outer, holds 0 or 1], conflicts as [seam, spoke], the
    /// reason as "-", "pin.<seam>.<spoke>" or "conflict.<seam>.<spoke>".
    struct Brute: Equatable {
        let pins: [[Int]]
        let conflicts: [[Int]]
        let reason: String
    }

    /// The hue wheel `wheel` shows at `spoke`: `hues[w][((p − r) % S + S) % S]` on plain integers.
    static func bruteShown(_ level: Level, _ offsets: [Int], _ wheel: Int, _ spoke: Int) -> Int {
        let s: Int = level.sectors
        let sector: Int = ((spoke - offsets[wheel]) % s + s) % s
        return level.wheels[wheel].hues[sector].rawValue
    }

    /// Whether some pin sits on seam `seam` at `spoke` (a linear scan).
    static func isPinned(_ level: Level, _ seam: Int, _ spoke: Int) -> Bool {
        for pin in level.pins where pin.seam == seam && pin.spoke == spoke { return true }
        return false
    }

    /// The independent judgement of `offsets`.
    static func brute(_ level: Level, _ offsets: [Int]) -> Brute {
        var pins: [[Int]] = []
        var reason: String = "-"
        for pin in level.pins {
            let inner: Int = bruteShown(level, offsets, pin.seam, pin.spoke)
            let outer: Int = bruteShown(level, offsets, pin.seam + 1, pin.spoke)
            let holds: Bool = (inner + pin.delta) % 12 == outer
            pins.append([inner, outer, holds ? 1 : 0])
            if !holds, reason == "-" { reason = "pin.\(pin.seam).\(pin.spoke)" }
        }
        var conflicts: [[Int]] = []
        let count: Int = level.wheels.count
        for u in 0..<count {
            for v in 0..<count where v - u == 1 {
                for p in 0..<level.sectors where !isPinned(level, u, p) {
                    if bruteShown(level, offsets, u, p) == bruteShown(level, offsets, v, p) { conflicts.append([u, p]) }
                }
            }
        }
        if reason == "-", let first = conflicts.first { reason = "conflict.\(first[0]).\(first[1])" }
        return Brute(pins: pins, conflicts: conflicts, reason: reason)
    }

    /// The text of a reported reason: "-", "pin.<seam>.<spoke>" or "conflict.<seam>.<spoke>".
    static func reasonText(_ reason: LockReason?) -> String {
        switch reason {
        case .none: return "-"
        case let .pinUnmet(seam, spoke)?: return "pin.\(seam).\(spoke)"
        case let .conflict(seam, spoke)?: return "conflict.\(seam).\(spoke)"
        }
    }

    /// The kernel's judgement in the independent form.
    static func kernel(_ judgement: LockJudgement) -> Brute {
        var pins: [[Int]] = []
        for state in judgement.pins { pins.append([state.inner.rawValue, state.outer.rawValue, state.holds ? 1 : 0]) }
        var conflicts: [[Int]] = []
        for conflict in judgement.conflicts {
            switch conflict {
            case let .conflict(seam, spoke): conflicts.append([seam, spoke])
            case let .pinUnmet(seam, spoke): conflicts.append([-1, seam, spoke])
            }
        }
        return Brute(pins: pins, conflicts: conflicts, reason: reasonText(judgement.reason))
    }

    /// The offsets after `wheel` turns by `direction`: each wheel whose driver chain reaches `wheel` moves by the
    /// product of the signs along the chain times `direction`, modulo S on plain integers.
    static func bruteTurn(_ level: Level, _ offsets: [Int], _ wheel: Int, _ direction: Int) -> [Int] {
        let s: Int = level.sectors
        var result: [Int] = offsets
        for f in 0..<level.wheels.count {
            var node: Int = f
            var sign: Int = 1
            var reached: Bool = false
            while true {
                if node == wheel {
                    reached = true
                    break
                }
                let link: LockWheel = level.wheels[node]
                guard link.kind == .geared, let driver = link.driver, let linkSign = link.sign else { break }
                sign *= linkSign
                node = driver
            }
            if reached { result[f] = ((result[f] + sign * direction) % s + s) % s }
        }
        return result
    }

    /// The free wheels in wheel order, read from the kinds.
    static func bruteFree(_ level: Level) -> [Int] {
        var result: [Int] = []
        for index in 0..<level.wheels.count where level.wheels[index].kind == .free { result.append(index) }
        return result
    }

    /// The boards reachable from the start by an independent breadth-first walk (free wheels in order, +1 then −1),
    /// in visiting order, or nil when more than `limit` are reached.
    static func bruteBoards(_ level: Level, limit: Int) -> [[Int]]? {
        var start: [Int] = []
        for wheel in level.wheels { start.append(wheel.start) }
        var seen: Set<[Int]> = [start]
        var order: [[Int]] = [start]
        var head: Int = 0
        let free: [Int] = bruteFree(level)
        while head < order.count {
            let board: [Int] = order[head]
            head += 1
            for wheel in free {
                for direction in [1, -1] {
                    let next: [Int] = bruteTurn(level, board, wheel, direction)
                    guard !seen.contains(next) else { continue }
                    seen.insert(next)
                    if seen.count > limit { return nil }
                    order.append(next)
                }
            }
        }
        return order
    }

    /// The first violated pin or seam place among wheels 0 … k as (reason text, constraint index), or nil.
    static func brutePrefix(_ level: Level, _ offsets: [Int], _ k: Int) -> (reason: String, constraint: Int)? {
        for index in 0..<level.pins.count {
            let pin: LockPin = level.pins[index]
            guard pin.seam + 1 <= k else { continue }
            let inner: Int = bruteShown(level, offsets, pin.seam, pin.spoke)
            let outer: Int = bruteShown(level, offsets, pin.seam + 1, pin.spoke)
            if (inner + pin.delta) % 12 != outer { return ("pin.\(pin.seam).\(pin.spoke)", index) }
        }
        let count: Int = level.wheels.count
        for u in 0..<count where u + 1 <= k && u + 1 < count {
            for p in 0..<level.sectors where !isPinned(level, u, p) {
                if bruteShown(level, offsets, u, p) == bruteShown(level, offsets, u + 1, p) {
                    return ("conflict.\(u).\(p)", level.pins.count + u * level.sectors + p)
                }
            }
        }
        return nil
    }

    /// Every offset setting of `level` (each wheel 0 … S − 1), by an odometer.
    static func allSettings(_ level: Level) -> [[Int]] {
        let count: Int = level.wheels.count
        var setting: [Int] = Array(repeating: 0, count: count)
        var result: [[Int]] = []
        while true {
            result.append(setting)
            var digit: Int = count - 1
            while digit >= 0 {
                setting[digit] += 1
                if setting[digit] < level.sectors { break }
                setting[digit] = 0
                digit -= 1
            }
            if digit < 0 { return result }
        }
    }

    /// The lock tests' levels: the ten fixtures, then gl-lit and gl-short.
    static func judgedLevels() throws(E) -> [Level] {
        var levels: [Level] = try Fixtures.fixtures()
        levels.append(try lit())
        levels.append(try short())
        return levels
    }

    // MARK: Shown hues

    @Test func shownEqualsThePlainIntegerReading() throws {
        let levels: [Level] = [try Fixtures.fxSmall(), try Fixtures.gearWith(), try Fixtures.gearAgainst()]
        var checked: Int = 0
        for level in levels {
            for setting in Self.allSettings(level) {
                let offsets: LockOffsets = LockOffsets(wheels: setting)
                for wheel in 0..<level.wheels.count {
                    for spoke in 0..<level.sectors {
                        let hue: HueStep = Lock.shown(level, offsets: offsets, wheel: wheel, spoke: spoke)
                        #expect(hue.rawValue == Self.bruteShown(level, setting, wheel, spoke))
                        checked += 1
                    }
                }
            }
        }
        #expect(checked == 64 * 12 + 125 * 15 + 1_296 * 24, "every setting of the three levels")
        let small: Level = try Fixtures.fxSmall()
        for offset in [-9, -5, -1, 4, 7, 9, 1_000_003] {
            for spoke in -5...9 {
                let offsets: LockOffsets = LockOffsets(wheels: [0, offset, 0])
                let hue: HueStep = Lock.shown(small, offsets: offsets, wheel: 1, spoke: spoke)
                #expect(hue.rawValue == Self.bruteShown(small, [0, offset, 0], 1, spoke), "offset \(offset)")
            }
        }
        for spoke in 0..<4 {
            let missing: HueStep = Lock.shown(small, offsets: LockOffsets(wheels: [0]), wheel: 2, spoke: spoke)
            #expect(missing == small.wheels[2].hues[spoke], "a missing offset reads as 0")
        }
    }

    // MARK: Turns

    @Test func turnsFollowTheGearChain() throws {
        let levels: [Level] = try Fixtures.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            guard let boards = Self.bruteBoards(level, limit: 4_096) else {
                Issue.record("\(level.id) has too many boards")
                continue
            }
            #expect(boards.count == Fixtures.reachableCounts[index], "\(level.id) reachable boards")
            for board in boards {
                for wheel in Self.bruteFree(level) {
                    for direction in [1, -1] {
                        let next: LockOffsets = Lock.turned(level, offsets: LockOffsets(wheels: board), wheel: wheel,
                                                            by: direction)
                        #expect(next.wheels == Self.bruteTurn(level, board, wheel, direction), "\(level.id)")
                        for w in 0..<level.wheels.count {
                            #expect(next.wheels[w] >= 0 && next.wheels[w] < level.sectors, "\(level.id) in range")
                            if level.wheels[w].kind == .fixed { #expect(next.wheels[w] == 0, "fixed never turns") }
                        }
                    }
                }
            }
        }
        let against: Level = try Fixtures.gearAgainst()
        let start: LockOffsets = against.startOffsets
        #expect(Lock.turned(against, offsets: start, wheel: 1, by: 1).wheels == [0, 1, 0, 5], "wheel 3 turns against")
        #expect(Lock.turned(against, offsets: start, wheel: 2, by: 1).wheels == [0, 0, 1, 0], "wheel 2 drags nothing")
        var around: LockOffsets = start
        for _ in 0..<6 { around = Lock.turned(against, offsets: around, wheel: 1, by: 1) }
        #expect(around == start, "S turns of +1 return wheel 1 and its follower")
        let small: Level = try Fixtures.fxSmall()
        #expect(Lock.turned(small, offsets: small.startOffsets, wheel: 1, by: -1).wheels == [0, 3, 0], "−1 from 0")
        var full: LockOffsets = small.startOffsets
        for _ in 0..<4 { full = Lock.turned(small, offsets: full, wheel: 2, by: 1) }
        #expect(full == small.startOffsets, "a full turn of S steps")
        #expect(Lock.judge(small, offsets: full) == Lock.judge(small, offsets: small.startOffsets))
        let chain: Level = try Fixtures.chain()
        #expect(Lock.turned(chain, offsets: chain.startOffsets, wheel: 1, by: 2).wheels == [0, 6, 0, 0],
                "a chain of two gears, each against its driver")
        #expect(Lock.turned(small, offsets: LockOffsets(wheels: [0, 1]), wheel: 1, by: 1).wheels == [0, 1],
                "offsets of another length are returned unchanged")
        #expect(Lock.turned(small, offsets: small.startOffsets, wheel: 3, by: 1) == small.startOffsets,
                "a wheel outside the lock changes nothing")
    }

    // MARK: Judgements

    @Test func everyReachableBoardJudgesLikeTheIndependentEvaluation() throws {
        let levels: [Level] = try Self.judgedLevels()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            guard let boards = Self.bruteBoards(level, limit: 4_096) else {
                Issue.record("\(level.id) has too many boards")
                continue
            }
            var open: [[Int]] = []
            for board in boards {
                let judgement: LockJudgement = Lock.judge(level, offsets: LockOffsets(wheels: board))
                let expected: Brute = Self.brute(level, board)
                #expect(Self.kernel(judgement) == expected, "\(level.id) at \(board)")
                #expect(judgement.isOpen == (expected.reason == "-"))
                if judgement.isOpen { open.append(board) }
            }
            if index < Fixtures.openSettings.count {
                #expect(open == Fixtures.openSettings[index], "\(level.id) open settings")
            }
        }
    }

    /// One named board: a label, its level, the offsets and the expected reason text.
    struct Board {
        let label: String
        let level: Level
        let offsets: [Int]
        let reason: String
    }

    /// The nine named boards of the file header.
    static func boards() throws(E) -> [Board] {
        let small: Level = try Fixtures.fxSmall()
        let against: Level = try Fixtures.gearAgainst()
        let chain: Level = try Fixtures.chain()
        return [
            Board(label: "open", level: small, offsets: [0, 1, 2], reason: "-"),
            Board(label: "a pin one step short", level: try short(), offsets: [0, 1, 2], reason: "pin.1.2"),
            Board(label: "lit pins with a seam conflict", level: try lit(), offsets: [0, 5], reason: "conflict.0.1"),
            Board(label: "δ 11 across the wrap", level: try Fixtures.wrap(), offsets: [0, 0], reason: "-"),
            Board(label: "a sign −1 gear", level: against, offsets: [0, 1, 0, 5], reason: "pin.0.0"),
            Board(label: "a geared-on-geared chain", level: chain, offsets: [0, 6, 0, 0], reason: "-"),
            Board(label: "a diagonal never conflicts", level: against, offsets: [0, 3, 0, 3], reason: "-"),
            Board(label: "a fixed wheel's seam", level: try Fixtures.fixedMiddle(), offsets: [0, 4, 0, 2, 4],
                  reason: "pin.2.2"),
            Board(label: "the start", level: small, offsets: [0, 0, 0], reason: "pin.0.0"),
        ]
    }

    @Test func namedBoardsMatchTheirFacts() throws {
        let list: [Board] = try Self.boards()
        #expect(list.count >= 8)
        var judged: [LockJudgement] = []
        for board in list {
            let judgement: LockJudgement = Lock.judge(board.level, offsets: LockOffsets(wheels: board.offsets))
            #expect(Self.reasonText(judgement.reason) == board.reason, "\(board.label)")
            #expect(Self.kernel(judgement) == Self.brute(board.level, board.offsets), "\(board.label)")
            judged.append(judgement)
        }
        #expect(Self.kernel(judged[0]).pins == [[0, 6, 1], [5, 11, 1]], "both pins of the open board")
        #expect(Self.kernel(judged[1]).pins[1] == [5, 11, 0], "11 where 5 + 7 = 0 is needed")
        #expect(judged[1].reason == .pinUnmet(seam: 1, spoke: 2))
        #expect(Self.kernel(judged[2]).pins == [[0, 6, 1]], "the pin is lit")
        #expect(judged[2].conflicts == [.conflict(seam: 0, spoke: 1), .conflict(seam: 0, spoke: 4)])
        #expect(Self.kernel(judged[3]).pins == [[0, 11, 1]], "hue 0 + 11 is hue 11")
        #expect(judged[4].conflicts == [.conflict(seam: 2, spoke: 0)])
        #expect(judged[4].reason == .pinUnmet(seam: 0, spoke: 0), "a pin before a conflict")
        let against: Level = list[6].level
        let diagonal: LockOffsets = LockOffsets(wheels: [0, 3, 0, 3])
        #expect(Lock.shown(against, offsets: diagonal, wheel: 0, spoke: 0)
                == Lock.shown(against, offsets: diagonal, wheel: 1, spoke: 1), "one hue on a diagonal")
        #expect(judged[6].isOpen && judged[6].conflicts.isEmpty)
        #expect(Self.kernel(judged[7]).pins[1] == [1, 0, 1] && Self.kernel(judged[7]).pins[2] == [9, 10, 1],
                "the fixed wheel 2 is the outer side of both seam-1 pins")
        #expect(Self.kernel(judged[7]).pins[3] == [1, 0, 0], "and the inner side of the unmet pin (2, 2)")
        #expect(Self.kernel(judged[8]).pins == [[0, 7, 0], [3, 3, 0]])
        let start: LockJudgement = Lock.judge(list[3].level, offsets: list[3].level.startOffsets)
        #expect(start.reason == .pinUnmet(seam: 0, spoke: 0), "gl-01-wrap starts closed")
    }

    @Test func offsetsOfAnotherLengthNeverOpenTheLock() throws {
        let small: Level = try Fixtures.fxSmall()
        for wheels in [[0, 1], [0, 1, 2, 0], []] {
            let offsets: LockOffsets = LockOffsets(wheels: wheels)
            let judgement: LockJudgement = Lock.judge(small, offsets: offsets)
            #expect(!judgement.isOpen, "\(wheels)")
            #expect(judgement.reason == .pinUnmet(seam: 0, spoke: 0))
            for state in judgement.pins { #expect(!state.holds) }
            #expect(Lock.firstViolation(small, offsets: offsets, throughWheel: 2)?.constraint == 0)
            #expect(Lock.describe(small, offsets: offsets, wheel: 1) == "No wheel 1")
        }
    }

    // MARK: Prefix form

    @Test func prefixJudgementMatchesTheIndependentPrefix() throws {
        let levels: [Level] = try Self.judgedLevels()
        for level in levels {
            guard let boards = Self.bruteBoards(level, limit: 4_096) else {
                Issue.record("\(level.id) has too many boards")
                continue
            }
            let count: Int = level.wheels.count
            for board in boards {
                let offsets: LockOffsets = LockOffsets(wheels: board)
                let full: LockJudgement = Lock.judge(level, offsets: offsets)
                for k in -1...(count + 1) {
                    let violation: LockViolation? = Lock.firstViolation(level, offsets: offsets, throughWheel: k)
                    let expected: (reason: String, constraint: Int)? = Self.brutePrefix(level, board, k)
                    #expect(Self.reasonText(violation?.reason) == (expected?.reason ?? "-"), "\(level.id) k \(k)")
                    #expect(violation?.constraint == expected?.constraint, "\(level.id) k \(k) constraint")
                    if k >= count - 1 {
                        #expect(violation?.reason == full.reason, "\(level.id): the whole lock at k \(k)")
                    }
                }
            }
        }
    }

    @Test func prefixOffsetsSetTheFreeWheelsInOrder() throws {
        let small: Level = try Fixtures.fxSmall()
        let cases: [(values: [Int], offsets: [Int], through: Int)] = [
            ([], [0, 0, 0], 0), ([2], [0, 2, 0], 1), ([2, 3], [0, 2, 3], 2), ([2, 3, 1], [0, 2, 3], 2),
            ([5], [0, 1, 0], 1), ([-1, 6], [0, 3, 2], 2),
        ]
        for entry in cases {
            let result: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(small, free: entry.values)
            #expect(result.offsets.wheels == entry.offsets, "\(entry.values)")
            #expect(result.throughWheel == entry.through, "\(entry.values)")
        }
        let against: Level = try Fixtures.gearAgainst()
        let one: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(against, free: [1])
        #expect(one.offsets.wheels == [0, 1, 0, 5] && one.throughWheel == 1, "the follower moves with its root")
        let both: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(against, free: [3, 0])
        #expect(both.offsets.wheels == [0, 3, 0, 3] && both.throughWheel == 3)
        let chain: Level = try Fixtures.chain()
        let long: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(chain, free: [6])
        #expect(long.offsets.wheels == [0, 6, 0, 0] && long.throughWheel == 3)
        let levels: [Level] = try Fixtures.fixtures()
        for level in levels {
            guard let boards = Self.bruteBoards(level, limit: 4_096) else { continue }
            let free: [Int] = Self.bruteFree(level)
            for board in boards {
                var values: [Int] = []
                for wheel in free { values.append(board[wheel]) }
                for length in 0...free.count {
                    let prefix: [Int] = Array(values[0..<length])
                    let result: (offsets: LockOffsets, throughWheel: Int) = Lock.prefixOffsets(level, free: prefix)
                    let through: Int = length < free.count ? free[length] - 1 : level.wheels.count - 1
                    #expect(result.throughWheel == through, "\(level.id)")
                    for wheel in 0...through {
                        #expect(result.offsets.wheels[wheel] == board[wheel], "\(level.id) wheel \(wheel) exact")
                    }
                }
            }
        }
    }

    // MARK: Text

    @Test func pinTextsNameTheSeamTheStepsAndBothHues() throws {
        let small: Level = try Fixtures.fxSmall()
        let start: LockOffsets = small.startOffsets
        #expect(Lock.describe(small, offsets: start, pin: 0)
                == "Pin 0, seam 0, spoke 0: needs 6 steps from hue 0 (circle, one mark) to hue 6 (square, one mark); "
                + "shows hue 7 (square, two marks); unmet")
        let open: LockOffsets = LockOffsets(wheels: [0, 1, 2])
        #expect(Lock.describe(small, offsets: open, pin: 1)
                == "Pin 1, seam 1, spoke 2: needs 6 steps from hue 5 (triangle, three marks) to hue 11 (diamond, three "
                + "marks); shows hue 11 (diamond, three marks); holds")
        #expect(Lock.describe(small, offsets: start, pin: 2) == "No pin 2")
        #expect(Lock.describe(small, offsets: start, pin: -1) == "No pin -1")
        let levels: [Level] = try Fixtures.fixtures()
        for level in levels {
            let judgement: LockJudgement = Lock.judge(level, offsets: level.startOffsets)
            for index in 0..<level.pins.count {
                let text: String = Lock.describe(level, offsets: level.startOffsets, pin: index)
                let state: LockPinState = judgement.pins[index]
                let demand: Int = (state.inner.rawValue + level.pins[index].delta) % 12
                #expect(text.contains(state.inner.glyph.text) && text.contains(state.outer.glyph.text), "\(level.id)")
                #expect(text.contains("to hue \(demand) ("), "\(level.id) pin \(index) demand")
                #expect(text.hasSuffix(state.holds ? "holds" : "unmet"))
            }
        }
    }

    @Test func wheelTextsNameKindDriverAndShorterWayTurns() throws {
        let against: Level = try Fixtures.gearAgainst()
        let turned: LockOffsets = LockOffsets(wheels: [0, 1, 0, 5])
        #expect(Lock.describe(against, offsets: turned, wheel: 3)
                == "Wheel 3, geared on wheel 1 against it, offset 5 of 6, 1 turn backward from its start")
        #expect(Lock.describe(against, offsets: turned, wheel: 1)
                == "Wheel 1, free, offset 1 of 6, 1 turn forward from its start")
        #expect(Lock.describe(against, offsets: turned, wheel: 0) == "Wheel 0, fixed, offset 0 of 6, at its start")
        let with: Level = try Fixtures.gearWith()
        #expect(Lock.describe(with, offsets: with.startOffsets, wheel: 2)
                == "Wheel 2, geared on wheel 1 with it, offset 3 of 5, at its start")
        let small: Level = try Fixtures.fxSmall()
        #expect(Lock.describe(small, offsets: LockOffsets(wheels: [0, 2, 0]), wheel: 1)
                == "Wheel 1, free, offset 2 of 4, 2 turns forward from its start", "a tie turns forward")
        #expect(Lock.describe(small, offsets: small.startOffsets, wheel: 3) == "No wheel 3")
        var checked: Int = 0
        for sectors in 3...12 {
            let level: Level = try Self.textLevel(sectors: sectors)
            for offset in 0..<sectors {
                let forward: Int = ((offset - 2) % sectors + sectors) % sectors
                let backward: Int = sectors - forward
                let shorter: Int = forward <= backward ? forward : backward
                #expect(shorter == RingTurns.distance(from: 2, to: offset, count: sectors), "S \(sectors)")
                let way: String = forward <= backward ? "forward" : "backward"
                let noun: String = shorter == 1 ? "turn" : "turns"
                let tail: String = shorter == 0 ? "at its start" : "\(shorter) \(noun) \(way) from its start"
                let text: String = Lock.describe(level, offsets: LockOffsets(wheels: [0, offset]), wheel: 1)
                #expect(text == "Wheel 1, free, offset \(offset) of \(sectors), \(tail)", "S \(sectors)")
                checked += 1
            }
        }
        #expect(checked == 75, "every offset of S 3 … 12")
    }

    // MARK: Readout hash

    @Test func readoutHashIsPinnedAndHashesEverySpokeCoreOutward() throws {
        let small: Level = try Fixtures.fxSmall()
        let open: [Int] = [0, 1, 2]
        var bytes: [UInt8] = []
        for spoke in 0..<small.sectors {
            for wheel in 0..<small.wheels.count { bytes.append(UInt8(Self.bruteShown(small, open, wheel, spoke))) }
        }
        #expect(bytes == [0, 6, 3, 3, 7, 1, 6, 5, 11, 9, 3, 8])
        let hash: String = Lock.readoutHash(small, offsets: LockOffsets(wheels: open))
        #expect(hash == StableHash.sha256Hex(bytes), "one byte per hue, spoke by spoke, core outward")
        #expect(hash.count == 64)
        #expect(Lock.readoutHash(small, offsets: small.startOffsets) != hash, "another setting, another hash")
        if Self.pinnedOpenReadout == "RECORD" {
            print("GradientLocksmithLockTests pin readout r03-g06-fx-small open: \(hash)")
            Issue.record("readout hash of the r03-g06-fx-small open board not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedOpenReadout, "pinned readout hash")
        }
    }

    // MARK: Judgement digest

    /// The digest text of every reachable board, built from the independent walk and evaluation.
    static func bruteDigestText(_ level: Level) -> String {
        var text: String = ""
        for board in bruteBoards(level, limit: 4_096) ?? [] {
            let judged: Brute = brute(level, board)
            var offsets: [String] = []
            for offset in board { offsets.append(String(offset)) }
            var pins: [String] = []
            for pin in judged.pins { pins.append("\(pin[0]).\(pin[1]).\(pin[2])") }
            var conflicts: [String] = []
            for conflict in judged.conflicts { conflicts.append("\(conflict[0]).\(conflict[1])") }
            text += offsets.joined(separator: ",") + "|" + pins.joined(separator: ",") + "|"
                + conflicts.joined(separator: ";") + "|" + judged.reason + "\n"
        }
        return text
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableBoard() throws {
        let small: Level = try Fixtures.fxSmall()
        #expect(Self.bruteBoards(small, limit: 4_096)?.count == 16, "16 reachable boards")
        let text: String = Self.bruteDigestText(small)
        #expect(text.hasPrefix("0,0,0|0.7.0,3.3.0||pin.0.0\n0,1,0|0.6.1,5.3.0||pin.1.2\n"), "the first two lines")
        var lines: Int = 0
        for byte in text.utf8 where byte == 0x0A { lines += 1 }
        #expect(lines == 16, "one line per board")
        let digest: String? = Lock.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        #expect(Lock.judgementDigest(small) == digest, "repeatable")
        let value: String = digest ?? "nil"
        if Self.pinnedSmallDigest == "RECORD" {
            print("GradientLocksmithLockTests pin digest r03-g06-fx-small: \(value)")
            Issue.record("judgement digest of r03-g06-fx-small not pinned yet: \(value)")
        } else {
            #expect(value == Self.pinnedSmallDigest, "pinned judgement digest")
        }
        let eleven: Level = try Fixtures.eleven()
        #expect(Lock.judgementDigest(eleven) == StableHash.sha256Hex(Array(Self.bruteDigestText(eleven).utf8)),
                "1,331 boards with gears on two free wheels")
    }

    @Test func judgementDigestIsBoundedAt4096Boards() throws {
        #expect(Lock.digestLimit == 4_096)
        let under: Level = try Self.bound(sectors: 8)
        #expect(Self.bruteBoards(under, limit: 4_096)?.count == 4_096, "exactly 4,096 boards are reachable")
        let digest: String? = Lock.judgementDigest(under)
        #expect(digest != nil, "defined at the limit")
        #expect(digest == StableHash.sha256Hex(Array(Self.bruteDigestText(under).utf8)))
        let over: Level = try Self.bound(sectors: 9)
        #expect(Self.bruteBoards(over, limit: 4_096) == nil, "6,561 boards are reachable")
        #expect(Lock.judgementDigest(over) == nil, "no digest above the limit")
    }
}
