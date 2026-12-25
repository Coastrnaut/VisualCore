// StandingWaveGardenField — feature R03-G10-01 T-R03G1001-009 (FR-R03G1001-004 … 007, 010, 011; SC-R03G1001-004,
// 008; spec decisions 2 … 9, clarifications 1 and 3; research G2, G3, G4, G7; contract
// specs/r03-g10-01-domain-rules-normalized-action-cont/contracts/standing-wave-garden-core.md). The exact garden of a
// level at a setting: its beds (boundaries, length, mode, amplitude), every seed's place (a bed or the wall it stands
// on) and integer height from the shared `IntervalModes` sine table, the interval every thorn's seed sweeps on its
// rise (judged through the shared `CyclicProfile.meets`), the judgement with one reported reason, its sound prefix
// form for `ProductSearch` and `RefutationChecker`, the search variables and domains in garden order, one dial step,
// the dial distance, the readout hash, the judgement digest and short text descriptions. CPU integer truth only; the
// renderer portrays it.
//
// Heights (FR-R03G1001-004; decisions 2 … 4): the boundaries are 0, the walls' positions and the width; bed b runs
// from boundary a to boundary e (length L = e − a ≥ 2). A seed at position X equal to a wall's position stands on
// that wall (the first such wall) with height 0; otherwise it lies in the bed with a < X < e and has height
// A · S[q mod 48], q = round-half-away-from-zero(24 · m · (X − a) / L), S the table
// `IntervalModes.sineTable(halfTurnSteps: 24, scale: 16)` (0, 2, 4, 6, 8, 10, 11, 13, 14, 15, 15, 16, 16, 16, …),
// read through `IntervalModes.sample`. A setting entry missing from a short setting reads the start value; values
// outside a level's lists never trap (a height that cannot be sampled reads 0).
//
// Judgement (decision 9): for each seed in position order, seedOutsideSocket when its height lies outside lo … hi;
// then for each thorn in stored order, thornSnagged when the swept interval min(0, h) … max(0, h) of its seed's height
// h meets its band (inclusive, `CyclicProfile.meets`); solved when none fails. A `certifiedImpossible` level reports
// `impossible` for every setting, before the field is read; `physicalJudge` ignores the flag.
//
// Prefix form (research G4; FR-R03G1001-007): `prefix[i]` indexes the domain of the i-th variable of `variables` (the
// adjustable dials in garden order `bed0.mode`, `wall0.position`, `bed1.mode`, …); entries past the variable count
// are ignored and an entry outside its domain leaves its variable unassigned. Fixed dials are always decided.
// Constraints are numbered: seed s is s (0 ..< seeds), thorn t is seeds + t. With every variable assigned (a full
// prefix) the setting is judged exactly: a constraint is violated when it fails there, and `firstViolation` returns
// the constraint of the judgement's first failure (nil exactly when the setting solves). Otherwise a seed is judged
// only when its place is fixed — walls 0, 1, … are decided up to the first one at or right of the seed (or all
// walls are decided and all lie left of it) — and, when it lies in a bed, that bed's mode is decided; the walls'
// allowed lists are ordered and 2 cells apart, so no undecided later wall can come between, and the seed's height is
// exact. A judged seed violates its socket constraint when its height lies outside the socket, and every thorn on it
// whose band its rise meets. Unjudged seeds and their thorns are never violated (sound). Because seeds come before
// thorns and both in stored order, the judgement's first failure is always the lowest violated constraint, and
// `firstViolation` returns the lowest violated constraint on every prefix. `certifiedImpossible` is not a constraint.
//
// Dial steps (decision 5): a mode moves cyclically over its bed's sorted allowed modes (`RingTurns.stepped` over the
// list indices); a wall moves to the next or previous allowed position and stops at both ends. Dial distance: mode
// steps by `RingTurns.distance` over the list indices, wall steps as the index difference. Digest (research G7):
// `ReachableDigest` from the start, successors per variable in order (+1, then −1), one line per board
// "<line> <judgement canonicalText>" + LF, nil above 4,096 boards. Readout hash: `StableHash.sha256Hex` of the UTF-8
// text "beds " + each bed as "<left>...<right>:<mode>:<amplitude>" joined by "," + LF + "places " + each seed's place
// as "bed<b>" or "wall<i>" joined by "," + LF + "heights " + the heights joined by "," + LF + "sweeps " + each thorn's
// sweep as "<low>...<high>" joined by "," + LF.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// One bed of the garden at a setting: its boundaries, its length, its mode and its amplitude.
///
/// Ranges (for settings of a level): 0 ≤ `left` < `right` ≤ width, `length` = right − left ≥ 2, `mode` 1 … 6,
/// `amplitude` 1 … 4. Cost: O(1). Deterministic.
public struct GardenBed: Sendable, Hashable {
    /// The left boundary: 0 or the position of the wall on the left.
    public let left: Int
    /// The right boundary: the position of the wall on the right or the width.
    public let right: Int
    /// The length right − left in cells.
    public let length: Int
    /// The mode (half-waves across the bed).
    public let mode: Int
    /// The amplitude.
    public let amplitude: Int

    /// The bed from `left` to `right` (length right − left) in `mode` at `amplitude`, unchecked. Cost: O(1).
    public init(left: Int, right: Int, mode: Int, amplitude: Int) {
        self.left = left
        self.right = right
        self.length = right - left
        self.mode = mode
        self.amplitude = amplitude
    }
}

/// Where a seed stands: inside a bed or exactly on a wall (where it rests at height 0).
///
/// Cost: O(1). Deterministic.
public enum GardenPlace: Sendable, Hashable {
    /// Inside bed `b` (strictly between its boundaries).
    case bed(Int)
    /// Exactly on wall `i` (a node of both beds beside it).
    case wall(Int)

    /// The stable text "bed<b>" or "wall<i>" (as in the readout hash). Cost: O(1). Deterministic.
    public var text: String {
        switch self {
        case let .bed(index): return "bed\(index)"
        case let .wall(index): return "wall\(index)"
        }
    }
}

/// What the garden shows at a setting: the beds, every seed's place and height, and every thorn's swept interval.
///
/// Cost: O(1) per member. Deterministic.
public struct GardenReadout: Sendable, Equatable {
    /// The beds, left to right (walls + 1).
    public let beds: [GardenBed]
    /// Every seed's place, in seed order.
    public let places: [GardenPlace]
    /// Every seed's height, in seed order: 0 on a wall, A · S[q mod 48] in a bed; −64 … 64.
    public let heights: [Int]
    /// The interval min(0, h) … max(0, h) each thorn's seed sweeps on its rise to height h, in thorn order.
    public let sweeps: [ClosedRange<Int>]

    /// The readout of `beds`, `places`, `heights` and `sweeps`, unchecked. Cost: O(1).
    public init(beds: [GardenBed], places: [GardenPlace], heights: [Int], sweeps: [ClosedRange<Int>]) {
        self.beds = beds
        self.places = places
        self.heights = heights
        self.sweeps = sweeps
    }
}

/// The verdict on a setting: solved, the first failure in the order of decision 9, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum GardenJudgement: Sendable, Hashable {
    /// Every seed's height lies in its socket and no thorn is brushed.
    case solved
    /// Seed `seed` (the first in position order) has height `height`, outside its socket.
    case seedOutsideSocket(seed: Int, height: Int)
    /// Thorn `thorn` (the first in stored order) meets its seed's swept interval `low` … `high`.
    case thornSnagged(thorn: Int, low: Int, high: Int)
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "seedOutsideSocket:<seed>,<height>", "thornSnagged:<thorn>,<low>,<high>" or
    /// "impossible" (for example "seedOutsideSocket:3,0" or "thornSnagged:0,0,22"). Cost: O(1). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .seedOutsideSocket(seed, height):
            return "seedOutsideSocket:\(seed),\(height)"
        case let .thornSnagged(thorn, low, high):
            return "thornSnagged:\(thorn),\(low),\(high)"
        case .impossible:
            return "impossible"
        }
    }
}

/// The exact garden and judgement of a Standing Wave Garden level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum StandingWaveGardenField {
    /// The most boards the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096

    /// The pinned sine table S: `IntervalModes.sineTable(halfTurnSteps: 24, scale: 16)`, round-half-even(16 · sin(k ·
    /// 7.5°)) for k = 0 … 47 from `CyclicProfile.cosineTable(steps: 48, scale: 16)` a quarter turn later (decision 2):
    /// 0, 2, 4, 6, 8, 10, 11, 13, 14, 15, 15, 16, 16, 16, 15, 15, 14, 13, 11, 10, 8, 6, 4, 2, then the same negated.
    /// Computed once. Deterministic.
    public static let table: [Int] = {
        guard let values = IntervalModes.sineTable(halfTurnSteps: StandingWaveGardenLevel.halfTurnSteps,
                                                   scale: StandingWaveGardenLevel.tableScale) else {
            preconditionFailure("24 half-turn steps at scale 16 are inside the table's ranges")
        }
        return values
    }()

    /// The beds at `setting`, left to right: boundaries 0, the wall positions and the width; each bed's mode from the
    /// setting and amplitude from the level. An entry missing from a short setting reads the start value.
    ///
    /// Cost: O(walls + beds). Deterministic; never traps.
    public static func beds(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> [GardenBed] {
        var bounds: [Int] = [0]
        for index in 0..<level.walls.count { bounds.append(wallPosition(level, setting, index)) }
        bounds.append(level.width)
        var result: [GardenBed] = []
        result.reserveCapacity(level.beds.count)
        for index in 0..<level.beds.count {
            result.append(GardenBed(left: bounds[index], right: bounds[index + 1], mode: mode(level, setting, index),
                                    amplitude: level.beds[index].amplitude))
        }
        return result
    }

    /// The readout: the ``beds(_:_:)``, every seed's place and height (0 on a wall; A · S[q mod 48] in its bed through
    /// `IntervalModes.sample`) and every thorn's swept interval min(0, h) … max(0, h).
    ///
    /// Range: every height of a setting of the level lies in −64 … 64. Cost: O(seeds · walls + thorns).
    /// Deterministic; never traps.
    public static func readout(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> GardenReadout {
        let garden: [GardenBed] = beds(level, setting)
        var places: [GardenPlace] = []
        var heights: [Int] = []
        for seed in level.seeds {
            let found: (place: GardenPlace, height: Int) = locate(level, setting, garden, position: seed.position)
            places.append(found.place)
            heights.append(found.height)
        }
        var sweeps: [ClosedRange<Int>] = []
        sweeps.reserveCapacity(level.thorns.count)
        for thorn in level.thorns { sweeps.append(sweep(heights[thorn.seed])) }
        return GardenReadout(beds: garden, places: places, heights: heights, sweeps: sweeps)
    }

    /// The rule height at every cell position of `bed`, left to right: `bed.length + 1` values for the positions
    /// `bed.left … bed.right`, 0 at both ends (the walls are nodes) and amplitude · S[q mod 48] strictly inside, the
    /// same height a seed at that position reads (R03-G10-04, research D1). The scene draws the membrane through these
    /// exact values instead of a second copy of the rule.
    ///
    /// Range: every value lies in −64 … 64 for a bed of a valid setting; an empty array when `bed.length` < 0.
    /// Cost: O(length). Deterministic; never traps.
    public static func profile(_ bed: GardenBed) -> [Int] {
        guard bed.length >= 0 else { return [] }
        var values: [Int] = []
        values.reserveCapacity(bed.length + 1)
        for position in bed.left...bed.right {
            values.append(position == bed.left || position == bed.right ? 0 : height(bed, position: position))
        }
        return values
    }

    /// The verdict on `setting`: ``GardenJudgement/impossible`` on a `certifiedImpossible` level (before the field is
    /// read), otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: O(seeds · walls + thorns). Deterministic.
    public static func judge(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> GardenJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the garden alone, ignoring `certifiedImpossible`, in the order of decision 9.
    ///
    /// Cost: as ``judge(_:_:)``. Deterministic.
    public static func physicalJudge(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> GardenJudgement {
        let shown: GardenReadout = readout(level, setting)
        for index in 0..<level.seeds.count {
            let seed: StandingWaveGardenLevel.Seed = level.seeds[index]
            let height: Int = shown.heights[index]
            if !(seed.lo...seed.hi).contains(height) { return .seedOutsideSocket(seed: index, height: height) }
        }
        for index in 0..<level.thorns.count {
            let thorn: StandingWaveGardenLevel.Thorn = level.thorns[index]
            let swept: ClosedRange<Int> = shown.sweeps[index]
            if CyclicProfile.meets(swept, thorn.lo...thorn.hi) {
                return .thornSnagged(thorn: index, low: swept.lowerBound, high: swept.upperBound)
            }
        }
        return .solved
    }

    /// The number of constraints of the prefix form: seeds + thorns. Cost: O(1).
    public static func constraintCount(_ level: StandingWaveGardenLevel) -> Int {
        level.seeds.count + level.thorns.count
    }

    /// The search variables: the adjustable dials in garden order (clarification 3): for each bed j, `bed<j>.mode`
    /// when it has more than one allowed mode, then `wall<j>.position` when wall j exists and has more than one
    /// allowed position.
    ///
    /// Cost: O(beds). Deterministic.
    public static func variables(_ level: StandingWaveGardenLevel) -> [GardenDial] {
        var result: [GardenDial] = []
        for index in 0..<level.beds.count {
            if level.beds[index].isAdjustable { result.append(.mode(bed: index)) }
            if index < level.walls.count, level.walls[index].isAdjustable { result.append(.wall(index: index)) }
        }
        return result
    }

    /// The values of `dial`: its bed's allowed modes or its wall's allowed positions; empty for a bed or wall outside
    /// the level. A prefix entry is an index into this list. Cost: O(|allowed|). Deterministic.
    public static func domain(_ level: StandingWaveGardenLevel, _ dial: GardenDial) -> [Int] {
        switch dial {
        case let .mode(bed):
            guard bed >= 0, bed < level.beds.count else { return [] }
            return level.beds[bed].allowedModes
        case let .wall(index):
            guard index >= 0, index < level.walls.count else { return [] }
            return level.walls[index].allowedPositions
        }
    }

    /// The full setting whose i-th variable takes `domain(variables[i])[values[i]]`, fixed dials at their start; nil
    /// when `values` does not have one entry per variable or an entry lies outside its domain.
    ///
    /// Cost: O(variables + walls + beds). Deterministic.
    public static func setting(_ level: StandingWaveGardenLevel, values: [Int]) -> GardenSetting? {
        let list: [GardenDial] = variables(level)
        guard values.count == list.count else { return nil }
        var result: GardenSetting = level.startSetting
        for position in 0..<list.count {
            let options: [Int] = domain(level, list[position])
            guard values[position] >= 0, values[position] < options.count else { return nil }
            assign(list[position], options[values[position]], in: &result)
        }
        return result
    }

    /// `setting` with `dial` moved one step in `direction`: a mode to the next (+1) or previous (−1) entry of its
    /// bed's sorted allowed modes, cyclically (`RingTurns.stepped` over the list indices); a wall to the next or
    /// previous allowed position. Nil for a direction other than ±1, a setting without one position per wall and one
    /// mode per bed, a bed or wall outside the level, a fixed dial (one allowed value), a wall step past either end
    /// of its list (wall stop), or a current value not in its allowed list.
    ///
    /// Cost: O(|allowed| + walls + beds). Deterministic; never traps.
    public static func stepped(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, dial: GardenDial,
                               direction: Int) -> GardenSetting? {
        guard direction == 1 || direction == -1, hasShape(level, setting) else { return nil }
        let options: [Int] = domain(level, dial)
        guard options.count > 1 else { return nil }
        var result: GardenSetting = setting
        switch dial {
        case let .mode(bed):
            guard let position = options.firstIndex(of: setting.modes[bed]) else { return nil }
            result.modes[bed] = options[RingTurns.stepped(position, direction: direction, count: options.count)]
        case let .wall(index):
            guard let position = options.firstIndex(of: setting.walls[index]) else { return nil }
            let next: Int = position + direction
            guard next >= 0, next < options.count else { return nil }
            result.walls[index] = options[next]
        }
        return result
    }

    /// The fewest ±1 dial steps that turn setting `from` into setting `to`: the sum over the beds of
    /// `RingTurns.distance` between the modes' indices in the sorted allowed list (a ring of |allowed| entries), plus
    /// the sum over the walls of the difference of the positions' indices in the allowed list (no wrap). Every dial
    /// moves on its own and walls never meet (decision 5), so this equals the shortest move count of the puzzle.
    ///
    /// Nil when either setting lacks one position per wall and one mode per bed, or a value is not in its allowed
    /// list (so a fixed dial that differs gives nil).
    ///
    /// Cost: O(walls · |allowed| + beds · |allowed|). Deterministic; never traps.
    public static func dialSteps(_ level: StandingWaveGardenLevel, from: GardenSetting, to: GardenSetting) -> Int? {
        guard hasShape(level, from), hasShape(level, to) else { return nil }
        var steps: Int = 0
        for (index, wall) in level.walls.enumerated() {
            guard let start = wall.allowedPositions.firstIndex(of: from.walls[index]),
                  let end = wall.allowedPositions.firstIndex(of: to.walls[index]) else { return nil }
            steps += abs(end - start)
        }
        for (index, bed) in level.beds.enumerated() {
            guard let start = bed.allowedModes.firstIndex(of: from.modes[index]),
                  let end = bed.allowedModes.firstIndex(of: to.modes[index]) else { return nil }
            steps += RingTurns.distance(from: start, to: end, count: bed.allowedModes.count)
        }
        return steps
    }

    /// Whether constraint `constraint` (see the file header) fails at search prefix `prefix`: on a full prefix,
    /// whether it fails at that setting (seed s: its height lies outside its socket; thorn t: its seed's swept
    /// interval meets its band); on a partial prefix, true only when the constraint's seed is judged (its place fixed
    /// and, in a bed, its bed's mode decided) and fails. False for a constraint outside 0 ..< ``constraintCount(_:)``.
    ///
    /// Cost: O(variables + seeds · walls + thorns). Deterministic; never traps.
    public static func violates(_ level: StandingWaveGardenLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraintCount(level) else { return false }
        let partial: Partial = partialSetting(level, prefix: prefix)
        let judged: [Int?] = judgedHeights(level, partial)
        return fails(level, judged, constraint: constraint)
    }

    /// The first violated constraint of `prefix`: on a full prefix the constraint of the judgement's first failure (a
    /// seed s outside its socket → s; a brushed thorn t → seeds + t), nil exactly when the setting solves
    /// (`certifiedImpossible` ignored); on a partial prefix the lowest constraint of a judged seed that fails, or nil.
    /// Always the lowest constraint ``violates(_:prefix:constraint:)`` reports.
    ///
    /// Cost: O(variables + seeds · walls + thorns). Deterministic; never traps.
    public static func firstViolation(_ level: StandingWaveGardenLevel, prefix: [Int]) -> Int? {
        let partial: Partial = partialSetting(level, prefix: prefix)
        let judged: [Int?] = judgedHeights(level, partial)
        for constraint in 0..<constraintCount(level) where fails(level, judged, constraint: constraint) {
            return constraint
        }
        return nil
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the UTF-8 text "beds " + each bed as
    /// "<left>...<right>:<mode>:<amplitude>" joined by "," + LF + "places " + each seed's ``GardenPlace/text`` joined
    /// by "," + LF + "heights " + the heights joined by "," + LF + "sweeps " + each thorn's sweep as "<low>...<high>"
    /// joined by "," + LF.
    ///
    /// Cost: O(seeds · walls + thorns). Deterministic and identical on every platform.
    public static func readoutHash(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> String {
        let shown: GardenReadout = readout(level, setting)
        var bedText: [String] = []
        for bed in shown.beds { bedText.append("\(bed.left)...\(bed.right):\(bed.mode):\(bed.amplitude)") }
        var placeText: [String] = []
        for place in shown.places { placeText.append(place.text) }
        var sweepText: [String] = []
        for swept in shown.sweeps { sweepText.append("\(swept.lowerBound)...\(swept.upperBound)") }
        let text: String = "beds " + bedText.joined(separator: ",") + "\nplaces " + placeText.joined(separator: ",")
            + "\nheights " + CurriculumText.joined(shown.heights) + "\nsweeps " + sweepText.joined(separator: ",")
            + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per board reachable from the start (breadth-first through `ReachableDigest`, the
    /// successors of a board every variable in ``variables(_:)`` order stepped +1, then −1, refused steps skipped):
    /// "<line> <judge canonicalText>" + LF. Nil as soon as more than 4,096 boards are reached.
    ///
    /// Cost: O(boards · variables · judge), at most 4,097 boards. Deterministic and identical on every platform.
    public static func judgementDigest(_ level: StandingWaveGardenLevel) -> String? {
        let list: [GardenDial] = variables(level)
        return ReachableDigest.sha256(from: level.startSetting, limit: digestLimit, line: { board in
            board.line + " " + judge(level, board).canonicalText + "\n"
        }, successors: { board in
            var next: [GardenSetting] = []
            for dial in list {
                if let up = stepped(level, board, dial: dial, direction: 1) { next.append(up) }
                if let down = stepped(level, board, dial: dial, direction: -1) { next.append(down) }
            }
            return next
        })
    }

    /// A short text of bed `bed` at `setting`: "bed <j>: cells <left> to <right>, length <L>, mode <m>, amplitude <A>"
    /// + " (adjustable mode)" or " (fixed mode)"; "" for a bed outside the level. Readable without colour.
    /// Cost: O(walls + beds). Deterministic.
    public static func describe(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, bed: Int) -> String {
        guard bed >= 0, bed < level.beds.count else { return "" }
        let item: GardenBed = beds(level, setting)[bed]
        let state: String = level.beds[bed].isAdjustable ? " (adjustable mode)" : " (fixed mode)"
        return "bed \(bed): cells \(item.left) to \(item.right), length \(item.length), mode \(item.mode), "
            + "amplitude \(item.amplitude)" + state
    }

    /// A short text of seed `seed` at `setting`: "seed <s> at cell <X>: " + "in bed <b>, height <h>" or "on wall <i>,
    /// height 0" + ", socket <lo> to <hi>, " + "inside" or "outside"; "" for a seed outside the level.
    /// Cost: O(seeds · walls + thorns). Deterministic.
    public static func describe(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, seed: Int) -> String {
        guard seed >= 0, seed < level.seeds.count else { return "" }
        let item: StandingWaveGardenLevel.Seed = level.seeds[seed]
        let shown: GardenReadout = readout(level, setting)
        let height: Int = shown.heights[seed]
        let place: String
        switch shown.places[seed] {
        case let .bed(index): place = "in bed \(index)"
        case let .wall(index): place = "on wall \(index)"
        }
        let state: String = (item.lo...item.hi).contains(height) ? "inside" : "outside"
        return "seed \(seed) at cell \(item.position): " + place + ", height \(height), socket \(item.lo) to "
            + "\(item.hi), " + state
    }

    /// A short text of thorn `thorn` at `setting`: "thorn <t> on seed <s>: band <lo> to <hi>, rise sweeps <low> to
    /// <high>, " + "brushed" or "clear"; "" for a thorn outside the level. Cost: O(seeds · walls + thorns).
    /// Deterministic.
    public static func describe(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, thorn: Int) -> String {
        guard thorn >= 0, thorn < level.thorns.count else { return "" }
        let item: StandingWaveGardenLevel.Thorn = level.thorns[thorn]
        let swept: ClosedRange<Int> = readout(level, setting).sweeps[thorn]
        let state: String = CyclicProfile.meets(swept, item.lo...item.hi) ? "brushed" : "clear"
        return "thorn \(thorn) on seed \(item.seed): band \(item.lo) to \(item.hi), rise sweeps "
            + "\(swept.lowerBound) to \(swept.upperBound), " + state
    }

    // MARK: Helpers

    /// Wall `index`'s position at `setting`; a missing entry reads the start value.
    private static func wallPosition(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, _ index: Int) -> Int {
        index < setting.walls.count ? setting.walls[index] : level.walls[index].position
    }

    /// Bed `index`'s mode at `setting`; a missing entry reads the start value.
    private static func mode(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, _ index: Int) -> Int {
        index < setting.modes.count ? setting.modes[index] : level.beds[index].mode
    }

    /// The swept interval min(0, h) … max(0, h) of a rise from rest to height `height`.
    private static func sweep(_ height: Int) -> ClosedRange<Int> {
        min(0, height)...max(0, height)
    }

    /// The place and height of a seed at `position`: the first wall at that position (height 0), else the first bed
    /// strictly containing it (height A · `IntervalModes.sample`), else bed 0 at height 0 (only for settings outside
    /// the level).
    private static func locate(_ level: StandingWaveGardenLevel, _ setting: GardenSetting, _ garden: [GardenBed],
                               position: Int) -> (place: GardenPlace, height: Int) {
        for index in 0..<level.walls.count where wallPosition(level, setting, index) == position {
            return (.wall(index), 0)
        }
        for index in 0..<garden.count where garden[index].left < position && position < garden[index].right {
            return (.bed(index), height(garden[index], position: position))
        }
        return (.bed(0), 0)
    }

    /// The height of a seed at `position` strictly inside `bed`: amplitude · S[q mod 48] through
    /// `IntervalModes.sample`; 0 when the sample is undefined (a mode or length outside the level's ranges).
    private static func height(_ bed: GardenBed, position: Int) -> Int {
        guard let sample = IntervalModes.sample(table, mode: bed.mode, position: position - bed.left,
                                                length: bed.length) else { return 0 }
        return bed.amplitude * sample
    }

    /// Whether `setting` holds one position per wall and one mode per bed.
    private static func hasShape(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> Bool {
        setting.walls.count == level.walls.count && setting.modes.count == level.beds.count
    }

    /// Writes `value` into the dial `dial` of `setting`.
    private static func assign(_ dial: GardenDial, _ value: Int, in setting: inout GardenSetting) {
        switch dial {
        case let .mode(bed): setting.modes[bed] = value
        case let .wall(index): setting.walls[index] = value
        }
    }

    /// A search prefix read as a full setting (unassigned variables at their start), which walls and bed modes are
    /// decided (fixed dials always), and whether every variable is assigned.
    private struct Partial {
        let setting: GardenSetting
        let wallDecided: [Bool]
        let modeDecided: [Bool]
        let isFull: Bool
    }

    /// The partial setting of `prefix` (see the file header).
    private static func partialSetting(_ level: StandingWaveGardenLevel, prefix: [Int]) -> Partial {
        let list: [GardenDial] = variables(level)
        var setting: GardenSetting = level.startSetting
        var wallDecided: [Bool] = Array(repeating: true, count: level.walls.count)
        var modeDecided: [Bool] = Array(repeating: true, count: level.beds.count)
        var assignedCount: Int = 0
        for position in 0..<list.count {
            let options: [Int] = domain(level, list[position])
            if position < prefix.count, prefix[position] >= 0, prefix[position] < options.count {
                assign(list[position], options[prefix[position]], in: &setting)
                assignedCount += 1
            } else {
                switch list[position] {
                case let .mode(bed): modeDecided[bed] = false
                case let .wall(index): wallDecided[index] = false
                }
            }
        }
        return Partial(setting: setting, wallDecided: wallDecided, modeDecided: modeDecided,
                       isFull: assignedCount == list.count)
    }

    /// The exact height of every seed the partial setting judges, nil for the others (see the file header). On a full
    /// prefix every seed is judged.
    private static func judgedHeights(_ level: StandingWaveGardenLevel, _ partial: Partial) -> [Int?] {
        let shown: GardenReadout = readout(level, partial.setting)
        var result: [Int?] = []
        result.reserveCapacity(level.seeds.count)
        for index in 0..<level.seeds.count {
            let known: Bool = partial.isFull || isJudged(level, partial, position: level.seeds[index].position)
            result.append(known ? shown.heights[index] : nil)
        }
        return result
    }

    /// Whether a seed at `position` has its place fixed and, in a bed, that bed's mode decided: walls 0, 1, … are
    /// decided up to the first one at or right of `position` (on it: judged; right of it: its bed is that wall's
    /// left bed), or all walls are decided and lie left of it (the last bed).
    private static func isJudged(_ level: StandingWaveGardenLevel, _ partial: Partial, position: Int) -> Bool {
        for index in 0..<level.walls.count {
            guard partial.wallDecided[index] else { return false }
            let wall: Int = partial.setting.walls[index]
            if wall == position { return true }
            if wall > position { return partial.modeDecided[index] }
        }
        return partial.modeDecided[level.beds.count - 1]
    }

    /// Whether constraint `constraint` (in range) fails given the judged heights (nil: not judged, never fails).
    private static func fails(_ level: StandingWaveGardenLevel, _ judged: [Int?], constraint: Int) -> Bool {
        let seeds: Int = level.seeds.count
        if constraint < seeds {
            guard let height = judged[constraint] else { return false }
            let seed: StandingWaveGardenLevel.Seed = level.seeds[constraint]
            return !(seed.lo...seed.hi).contains(height)
        }
        let thorn: StandingWaveGardenLevel.Thorn = level.thorns[constraint - seeds]
        guard let height = judged[thorn.seed] else { return false }
        return CyclicProfile.meets(sweep(height), thorn.lo...thorn.hi)
    }
}
