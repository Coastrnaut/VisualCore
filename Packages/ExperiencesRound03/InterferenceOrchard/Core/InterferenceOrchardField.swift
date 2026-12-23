// InterferenceOrchardField — feature R03-G15-01 T-R03G1501-011 (FR-R03G1501-004 … 007, 010, 011; SC-R03G1501-004,
// 008; spec decisions 1 … 5, 7; research S1 … S3, S5; contract
// specs/r03-g15-01-domain-rules-normalized-action-cont/contracts/interference-orchard-core.md). The exact interference
// field of a level at a setting: every travel distance by the shared `GridPoint.manhattanDistance`, every spot's
// intensity by the shared `CyclicProfile.weightedSum` over the shared 24-step cosine table, the readout, the judgement
// (scorched, unlit and woken spots), its constraint form for `ProductSearch` and `RefutationChecker`, the search
// variables, the dial turns as the shared `DialTurn` (power steps stopping at 0 and 3, phase steps through
// `RingTurns.stepped`), the dial ids, the readout hash, the judgement digest (`ReachableDigest`) and short text
// descriptions. CPU integer truth only; the renderer portrays it.
//
// Intensity (decisions 1, 2; research S1, S2): spot s's intensity is Σ power · C[(k · d + 2 · phase) mod 24] over the
// emitters in order, C = `CyclicProfile.cosineTable(steps: 24, scale: 16)`, k the wave number and d the Manhattan
// distance from the emitter's cell to the spot's cell (the phase is in twelfths of a turn and the table in 24ths,
// hence 2 · phase). A setting shorter than the emitters reads the level's start value for every missing entry; extra
// entries are ignored. For a setting of the level every intensity lies in −192 … 192 (d ≤ 14, index ≤ 106); an
// unchecked setting whose index or sum overflows gives intensity 0 at that spot instead of trapping.
//
// Spot state (decisions 3, 4): scorched above the scorch cap S, lit at the light threshold T … S, dark below T (an
// intensity far below zero is simply dark).
//
// Judgement (decision 5): `impossible` on a `certifiedImpossible` level, before the sum; otherwise solved when no spot
// is scorched, every growth spot is lit and every dormant spot is dark, else unripe(scorched:, unlit:, woken:): the
// scorched spots (listed only there), the other growth spots below T and the other dormant spots at or above T. All
// three lists in spot order. `physicalJudge` ignores the flag.
//
// Constraint form (FR-R03G1501-007; research S3): the variables are the turnable emitters in order, each domain the 48
// values 12 · power + phase. Every intensity depends on every emitter, so a prefix shorter than the variable count, or
// one holding a value outside 0 … 47 among its first variable-count entries, is never refuted; entries past the
// variable count are ignored. A full prefix is judged exactly by the physical judgement: constraint 0 a scorched spot,
// 1 an unlit growth spot, 2 a woken dormant spot; `firstViolation` reports the smallest and is nil exactly when the
// setting solves. `certifiedImpossible` is not a constraint.
//
// Turns (FR-R03G1501-010): control 2k is emitter k's power dial and 2k + 1 its phase dial. `turns` lists, for each
// turnable emitter in order, power +1, power −1, phase +1, phase −1, leaving out a power turn past 0 or 3. `turned`
// refuses (nil) exactly what play refuses on the setting: an unknown or pinned emitter, a direction other than ±1, a
// power stop.
//
// Dial ids: "a<k>" (power) and "p<k>" (phase) for every emitter k of the level (pinned included), k a canonical
// decimal (no sign, no leading zero; `CurriculumText.canonicalInteger`).
//
// Readout hash: `StableHash.sha256Hex` of the UTF-8 text "orchard <w>x<h> k<k> t<T> s<S>" + LF + "emitters " + every
// emitter "<i>:<x>,<y>a<power>p<phase>" (+ "#" when pinned) joined by ";" + LF + "spots " + every spot
// "<i>:<x>,<y><g|d>=<intensity>[<contributions joined by ,>]<s|l|d>" joined by ";" + LF + "judgement " + the physical
// judgement's canonical text + LF. Example (the fixture's start): "orchard 6x6 k2 t24 s40\nemitters
// 0:5,0a1p3;1:4,3a3p4;2:1,2a2p8#\nspots 0:0,0g=62[-8,42,28]s;1:2,0g=12[-16,0,28]d;2:4,5d=-32[0,-48,16]d;
// 3:3,0d=-6[-14,-24,32]d\njudgement unripe:0:1:\n" (the spots line is one line).
//
// Digest: `ReachableDigest` from the start setting, successors the ``InterferenceOrchardField/turns(_:_:)`` of each
// setting applied in order, one line per setting "<line> <judge canonicalText>" + LF; nil above 4,096 settings (more
// than 2 turnable emitters; every setting is reachable, so the reachable and the possible settings agree).

import VisualCoreMath
import VisualCoreSimulation

/// What one emitter shows at a setting.
///
/// Cost: O(1) per member. Deterministic.
public struct OrchardEmitterReadout: Sendable, Hashable {
    /// The emitter's cell: `GridPoint(x: pair[0], y: pair[1], z: 0)` of the stored pair.
    public let cell: GridPoint
    /// The emitter's power at the setting, 0 … 3 for settings of the level.
    public let power: Int
    /// The emitter's phase at the setting, 0 … 11 for settings of the level.
    public let phase: Int
    /// Whether the emitter is pinned (never turns).
    public let isPinned: Bool

    /// The readout of an emitter, unchecked. Cost: O(1).
    public init(cell: GridPoint, power: Int, phase: Int, isPinned: Bool) {
        self.cell = cell
        self.power = power
        self.phase = phase
        self.isPinned = isPinned
    }
}

/// The state of a spot by its intensity alone: scorched above the scorch cap, lit at the light threshold up to the
/// cap, dark below the threshold.
///
/// Cost: O(1). Deterministic.
public enum OrchardSpotState: String, Sendable, Hashable {
    /// The intensity lies above the scorch cap S.
    case scorched
    /// The intensity lies in T … S.
    case lit
    /// The intensity lies below the light threshold T.
    case dark
}

/// What one spot shows at a setting: where it is, its kind, the waves that reach it and its state.
///
/// Cost: O(1) per member. Deterministic.
public struct OrchardSpotReadout: Sendable, Hashable {
    /// The spot's cell: `GridPoint(x: pair[0], y: pair[1], z: 0)` of the stored pair.
    public let cell: GridPoint
    /// Whether the spot is a growth spot (must light) rather than a dormant one (must stay dark).
    public let isGrowth: Bool
    /// The Manhattan distance from every emitter, in emitter order (0 … 14 on a checked level).
    public let distances: [Int]
    /// Every emitter's contribution power · C[(k · d + 2 · phase) mod 24], in emitter order.
    public let contributions: [Int]
    /// The intensity: the sum of the contributions.
    public let intensity: Int
    /// The spot's state by its intensity.
    public let state: OrchardSpotState

    /// The readout of a spot, unchecked. Cost: O(emitters).
    public init(cell: GridPoint, isGrowth: Bool, distances: [Int], contributions: [Int], intensity: Int,
                state: OrchardSpotState) {
        self.cell = cell
        self.isGrowth = isGrowth
        self.distances = distances
        self.contributions = contributions
        self.intensity = intensity
        self.state = state
    }
}

/// What the orchard shows at a setting: every emitter and every spot.
///
/// Cost: O(1) per member. Deterministic.
public struct OrchardReadout: Sendable, Equatable {
    /// Every emitter in emitter order.
    public let emitters: [OrchardEmitterReadout]
    /// Every spot in spot order.
    public let spots: [OrchardSpotReadout]

    /// The readout of `emitters` and `spots`, unchecked. Cost: O(1).
    public init(emitters: [OrchardEmitterReadout], spots: [OrchardSpotReadout]) {
        self.emitters = emitters
        self.spots = spots
    }
}

/// The verdict on a setting: solved, the wrong spots, or impossible on a certified level.
///
/// Cost: O(1). Deterministic.
public enum OrchardJudgement: Sendable, Hashable {
    /// No spot is scorched, every growth spot is lit and every dormant spot is dark.
    case solved
    /// `scorched`: the spots above the scorch cap; `unlit`: the other growth spots below the light threshold;
    /// `woken`: the other dormant spots at or above it. Each in spot order, not all empty.
    case unripe(scorched: [Int], unlit: [Int], woken: [Int])
    /// The level carries `certifiedImpossible`: no setting solves it.
    case impossible

    /// The stable text: "solved", "impossible" or "unripe:" + the scorched spots joined by "," + ":" + the unlit
    /// spots + ":" + the woken spots (an empty list is empty text, for example "unripe:0:1:").
    /// Cost: O(spots). Deterministic.
    public var canonicalText: String {
        switch self {
        case .solved:
            return "solved"
        case let .unripe(scorched, unlit, woken):
            let first: String = "unripe:" + CurriculumText.joined(scorched)
            let second: String = ":" + CurriculumText.joined(unlit)
            return first + second + ":" + CurriculumText.joined(woken)
        case .impossible:
            return "impossible"
        }
    }
}

/// The exact interference field and judgement of an Interference Orchard level at a setting (see the file header).
///
/// Every member is a pure function of its arguments: deterministic on every platform, integer arithmetic only.
public enum InterferenceOrchardField {
    /// The most settings the judgement digest walks: 4,096.
    static let digestLimit: Int = 4_096
    /// The number of constraints of the constraint form: 0 a scorched spot, 1 an unlit spot, 2 a woken spot.
    static let constraints: Int = 3

    /// The shared 24-step cosine table at scale 16 (`CyclicProfile.cosineTable(steps: 24, scale: 16)`): 16, 15, 14,
    /// 11, 8, 4, 0, −4, −8, −11, −14, −15, −16, … Cost: computed once. Deterministic.
    public static let table: [Int] = {
        guard let values = CyclicProfile.cosineTable(steps: InterferenceOrchardLevel.tableSteps, scale: 16) else {
            preconditionFailure("24 steps at scale 16 lie inside the table ranges")
        }
        return values
    }()

    /// The size of every variable's domain: 48, the value 12 · power + phase for power 0 … 3 and phase 0 … 11.
    public static let domainSize: Int = 48

    /// The Manhattan distance (`GridPoint.manhattanDistance`) from emitter `emitter`'s cell to spot `spot`'s cell,
    /// 0 … 14 on a checked level; 0 for an index outside the emitters or the spots.
    ///
    /// Cost: O(1). Deterministic; never traps.
    public static func distance(_ level: InterferenceOrchardLevel, emitter: Int, spot: Int) -> Int {
        guard emitter >= 0, emitter < level.emitterCells.count, spot >= 0, spot < level.spotCells.count else {
            return 0
        }
        return level.emitterPoint(emitter).manhattanDistance(to: level.spotPoint(spot)) ?? 0
    }

    /// Emitter `emitter`'s contribution at spot `spot`: power · C[(k · d + 2 · phase) mod 24] (one-term
    /// `CyclicProfile.weightedSum`); 0 for an index outside the emitters or the spots, or an unchecked setting whose
    /// index or product overflows.
    ///
    /// Cost: O(emitters) (the setting is normalized). Deterministic; never traps.
    public static func contribution(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting, emitter: Int,
                                    spot: Int) -> Int {
        guard emitter >= 0, emitter < level.emitterCells.count, spot >= 0, spot < level.spotCells.count else {
            return 0
        }
        let dials: (powers: [Int], phases: [Int]) = normalized(level, setting)
        guard let index = tableIndex(level, distance: distance(level, emitter: emitter, spot: spot),
                                     phase: dials.phases[emitter]) else { return 0 }
        return CyclicProfile.weightedSum(table: table, weights: [dials.powers[emitter]], indices: [index]) ?? 0
    }

    /// Every spot's intensity at `setting`, in spot order: `CyclicProfile.weightedSum(table: C, weights: powers,
    /// indices: k · d + 2 · phase)` over the emitters (see the file header); 0 at a spot whose index or sum overflows
    /// for an unchecked setting.
    ///
    /// Cost: O(spots · emitters). Deterministic; never traps.
    public static func intensities(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> [Int] {
        let dials: (powers: [Int], phases: [Int]) = normalized(level, setting)
        var result: [Int] = []
        for spot in 0..<level.spotCells.count {
            result.append(intensity(level, dials, spot: spot))
        }
        return result
    }

    /// The readout: every emitter (cell, power, phase, pin) and every spot (cell, growth, distances, contributions,
    /// intensity, state).
    ///
    /// Cost: O(spots · emitters). Deterministic.
    public static func readout(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> OrchardReadout {
        let dials: (powers: [Int], phases: [Int]) = normalized(level, setting)
        var emitters: [OrchardEmitterReadout] = []
        for emitter in 0..<level.emitterCells.count {
            emitters.append(OrchardEmitterReadout(cell: level.emitterPoint(emitter), power: dials.powers[emitter],
                                                  phase: dials.phases[emitter],
                                                  isPinned: level.pinned.contains(emitter)))
        }
        var spots: [OrchardSpotReadout] = []
        for spot in 0..<level.spotCells.count {
            var distances: [Int] = []
            var contributions: [Int] = []
            for emitter in 0..<level.emitterCells.count {
                let travelled: Int = distance(level, emitter: emitter, spot: spot)
                distances.append(travelled)
                contributions.append(term(dials, emitter: emitter, distance: travelled, level: level))
            }
            let value: Int = intensity(level, dials, spot: spot)
            spots.append(OrchardSpotReadout(cell: level.spotPoint(spot), isGrowth: level.growth[spot],
                                            distances: distances, contributions: contributions, intensity: value,
                                            state: state(level, intensity: value)))
        }
        return OrchardReadout(emitters: emitters, spots: spots)
    }

    /// The verdict on `setting`: ``OrchardJudgement/impossible`` on a `certifiedImpossible` level (before the sum),
    /// otherwise ``physicalJudge(_:_:)``.
    ///
    /// Cost: as ``physicalJudge(_:_:)``. Deterministic.
    public static func judge(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> OrchardJudgement {
        if level.certifiedImpossible { return .impossible }
        return physicalJudge(level, setting)
    }

    /// The verdict of the field alone, ignoring `certifiedImpossible`: solved, or unripe with the scorched, the unlit
    /// and the woken spots (see the file header).
    ///
    /// Cost: O(spots · emitters). Deterministic.
    public static func physicalJudge(_ level: InterferenceOrchardLevel,
                                     _ setting: OrchardSetting) -> OrchardJudgement {
        let values: [Int] = intensities(level, setting)
        var scorched: [Int] = []
        var unlit: [Int] = []
        var woken: [Int] = []
        for spot in 0..<values.count {
            let shown: OrchardSpotState = state(level, intensity: values[spot])
            if shown == .scorched {
                scorched.append(spot)
            } else if level.growth[spot] && shown == .dark {
                unlit.append(spot)
            } else if !level.growth[spot] && shown == .lit {
                woken.append(spot)
            }
        }
        if scorched.isEmpty && unlit.isEmpty && woken.isEmpty { return .solved }
        return .unripe(scorched: scorched, unlit: unlit, woken: woken)
    }

    /// The turns the level allows at `setting`: for each turnable emitter k in order, (2k, +1), (2k, −1), (2k + 1, +1),
    /// (2k + 1, −1), leaving out a power turn past 0 or 3 (the moves of the puzzle contract; 3 or 4 turns per
    /// turnable emitter).
    ///
    /// Cost: O(emitters · pinned). Deterministic.
    public static func turns(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> [DialTurn] {
        let dials: (powers: [Int], phases: [Int]) = normalized(level, setting)
        var result: [DialTurn] = []
        for emitter in level.turnableEmitters {
            for direction in [1, -1] where stepsPower(dials.powers[emitter], direction: direction) != nil {
                if let turn = DialTurn(control: 2 * emitter, direction: direction) { result.append(turn) }
            }
            for direction in [1, -1] {
                if let turn = DialTurn(control: 2 * emitter + 1, direction: direction) { result.append(turn) }
            }
        }
        return result
    }

    /// `setting` with dial `turn.control` stepped by `turn.direction`: a power dial (even control) by ±1 within 0 … 3,
    /// a phase dial (odd control) on the 12-step ring (`RingTurns.stepped`: 11 + 1 → 0, 0 − 1 → 11). Nil for a
    /// control outside 0 ..< 2 · emitters, a pinned emitter, a direction other than ±1, a power turn past 0 or 3, or a
    /// setting that does not hold one power and one phase per emitter.
    ///
    /// Cost: O(emitters + pinned). Deterministic; never traps.
    public static func turned(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting,
                              _ turn: DialTurn) -> OrchardSetting? {
        let count: Int = level.emitterCells.count
        guard turn.direction == 1 || turn.direction == -1, turn.control >= 0, turn.control < 2 * count,
              setting.powers.count == count, setting.phases.count == count else { return nil }
        let emitter: Int = turn.control / 2
        guard !level.pinned.contains(emitter) else { return nil }
        var result: OrchardSetting = setting
        if turn.control % 2 == 0 {
            guard let power = stepsPower(setting.powers[emitter], direction: turn.direction) else { return nil }
            result.powers[emitter] = power
        } else {
            let ring: Int = InterferenceOrchardLevel.phaseSteps
            let phase: Int = RingTurns.wrapped(setting.phases[emitter], count: ring)
            result.phases[emitter] = RingTurns.stepped(phase, direction: turn.direction, count: ring)
        }
        return result
    }

    /// The number of constraints of the constraint form: 3 (0 a scorched spot, 1 an unlit growth spot, 2 a woken
    /// dormant spot). Cost: O(1).
    public static func constraintCount(_ level: InterferenceOrchardLevel) -> Int {
        constraints
    }

    /// The search variables: the turnable emitters in order (``InterferenceOrchardLevel/turnableEmitters``).
    /// Cost: O(emitters · pinned). Deterministic.
    public static func variables(_ level: InterferenceOrchardLevel) -> [Int] {
        level.turnableEmitters
    }

    /// The full setting whose i-th variable takes domain value `values[i]` (power values[i] / 12, phase
    /// values[i] mod 12), pinned emitters at their level values; nil unless `values` has one entry per variable, each
    /// 0 … 47.
    ///
    /// Cost: O(emitters · pinned). Deterministic.
    public static func setting(_ level: InterferenceOrchardLevel, values: [Int]) -> OrchardSetting? {
        let emitters: [Int] = variables(level)
        guard values.count == emitters.count else { return nil }
        var result: OrchardSetting = level.startSetting
        for position in 0..<emitters.count {
            let value: Int = values[position]
            guard value >= 0, value < domainSize else { return nil }
            result.powers[emitters[position]] = value / InterferenceOrchardLevel.phaseSteps
            result.phases[emitters[position]] = value % InterferenceOrchardLevel.phaseSteps
        }
        return result
    }

    /// The smallest constraint violated at search prefix `prefix` (see the file header): nil for a prefix that leaves
    /// a variable undecided; on a full prefix 0 when a spot is scorched, otherwise 1 when a growth spot is unlit,
    /// otherwise 2 when a dormant spot is woken, otherwise nil (the setting solves; `certifiedImpossible` ignored).
    ///
    /// Cost: one judgement, O(spots · emitters). Deterministic; never traps.
    public static func firstViolation(_ level: InterferenceOrchardLevel, prefix: [Int]) -> Int? {
        guard let found = violations(level, prefix: prefix) else { return nil }
        for constraint in 0..<constraints where found[constraint] { return constraint }
        return nil
    }

    /// Whether constraint `constraint` fails at search prefix `prefix`: 0 a scorched spot, 1 an unlit growth spot,
    /// 2 a woken dormant spot, judged only on a full prefix (see the file header). False for a prefix that leaves a
    /// variable undecided or a constraint outside 0 ..< 3. True for every constraint ``firstViolation(_:prefix:)``
    /// reports.
    ///
    /// Cost: one judgement. Deterministic; never traps.
    public static func violates(_ level: InterferenceOrchardLevel, prefix: [Int], constraint: Int) -> Bool {
        guard constraint >= 0, constraint < constraints, let found = violations(level, prefix: prefix) else {
            return false
        }
        return found[constraint]
    }

    /// The id of dial `control`: "a<k>" for control 2k (emitter k's power dial) and "p<k>" for control 2k + 1 (its
    /// phase dial), for every emitter of the level, pinned included; nil outside 0 ..< 2 · emitters.
    /// Cost: O(1). Deterministic.
    public static func dialID(_ level: InterferenceOrchardLevel, control: Int) -> String? {
        guard control >= 0, control < 2 * level.emitterCells.count else { return nil }
        let kind: String = control % 2 == 0 ? "a" : "p"
        return kind + String(control / 2)
    }

    /// The dial of id `id`: "a" or "p" followed by a canonical emitter index (no sign, no leading zero, no other
    /// character) of an emitter of the level; nil for any other text. Exactly the inverse of ``dialID(_:control:)``.
    /// Cost: O(length of `id`). Deterministic.
    public static func control(_ level: InterferenceOrchardLevel, id: String) -> Int? {
        guard let first = id.first else { return nil }
        let kind: Int
        switch first {
        case "a": kind = 0
        case "p": kind = 1
        default: return nil
        }
        let digits: Substring = id[id.index(after: id.startIndex)...]
        guard let emitter = CurriculumText.canonicalInteger(digits), emitter < level.emitterCells.count else {
            return nil
        }
        return 2 * emitter + kind
    }

    /// The SHA-256 (`StableHash.sha256Hex`, 64 lowercase hex characters) of the readout text of the file header:
    /// the orchard line, every emitter, every spot and the ``physicalJudge(_:_:)`` canonical text, each on its own
    /// LF-terminated line.
    ///
    /// Cost: as ``readout(_:_:)``. Deterministic and identical on every platform.
    public static func readoutHash(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting) -> String {
        let shown: OrchardReadout = readout(level, setting)
        var emitters: [String] = []
        for index in 0..<shown.emitters.count {
            let emitter: OrchardEmitterReadout = shown.emitters[index]
            let place: String = "\(index):\(emitter.cell.x),\(emitter.cell.y)"
            let dials: String = "a\(emitter.power)p\(emitter.phase)"
            emitters.append(place + dials + (emitter.isPinned ? "#" : ""))
        }
        var spots: [String] = []
        for index in 0..<shown.spots.count {
            let spot: OrchardSpotReadout = shown.spots[index]
            let place: String = "\(index):\(spot.cell.x),\(spot.cell.y)" + (spot.isGrowth ? "g" : "d")
            let sum: String = "=\(spot.intensity)[" + CurriculumText.joined(spot.contributions) + "]"
            spots.append(place + sum + stateLetter(spot.state))
        }
        let size: String = "orchard \(level.width)x\(level.height) k\(level.waveNumber)"
        var text: String = size + " t\(level.lightThreshold) s\(level.scorchCap)\n"
        text += "emitters " + emitters.joined(separator: ";") + "\n"
        text += "spots " + spots.joined(separator: ";") + "\n"
        text += "judgement " + physicalJudge(level, setting).canonicalText + "\n"
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// The SHA-256 of one line per setting reachable from the start (breadth-first through `ReachableDigest`,
    /// successors the ``turns(_:_:)`` of each setting applied in order): "<line> <judge canonicalText>" + LF. Nil when
    /// the level has more than 4,096 settings (more than 2 turnable emitters); every setting is reachable, so this is
    /// exactly when the walk would pass 4,096 settings.
    ///
    /// Cost: O(settings · (turns + judgement)), at most 4,096 settings. Deterministic and identical on every
    /// platform.
    public static func judgementDigest(_ level: InterferenceOrchardLevel) -> String? {
        guard level.settingCount <= digestLimit else { return nil }
        return ReachableDigest.sha256(from: level.startSetting, limit: digestLimit, line: { setting in
            setting.line + " " + judge(level, setting).canonicalText + "\n"
        }, successors: { setting in
            var next: [OrchardSetting] = []
            for turn in turns(level, setting) {
                if let moved = turned(level, setting, turn) { next.append(moved) }
            }
            return next
        })
    }

    /// A short text of spot `spot` at `setting`, readable without colour: "spot <i>: growth" or "dormant" + " at
    /// <x>,<y>, intensity <n>, " + "scorched", "lit" or "dark" + ", " + "too bright" (scorched), "needs light" (a dark
    /// growth spot), "must stay dark" (a lit dormant spot) or "as it should be". "" for a spot index outside the
    /// spots.
    ///
    /// Cost: O(emitters). Deterministic.
    public static func describe(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting, spot: Int) -> String {
        guard spot >= 0, spot < level.spotCells.count else { return "" }
        let dials: (powers: [Int], phases: [Int]) = normalized(level, setting)
        let value: Int = intensity(level, dials, spot: spot)
        let shown: OrchardSpotState = state(level, intensity: value)
        let growing: Bool = level.growth[spot]
        let cell: GridPoint = level.spotPoint(spot)
        var verdict: String = "as it should be"
        if shown == .scorched {
            verdict = "too bright"
        } else if growing && shown == .dark {
            verdict = "needs light"
        } else if !growing && shown == .lit {
            verdict = "must stay dark"
        }
        let head: String = "spot \(spot): " + (growing ? "growth" : "dormant") + " at \(cell.x),\(cell.y)"
        return head + ", intensity \(value), " + shown.rawValue + ", " + verdict
    }

    /// A short text of emitter `emitter` at `setting`: "emitter <k>: at <x>,<y>, power <p>, phase <φ>" + ", pinned"
    /// or ", turnable". "" for an emitter index outside the emitters.
    ///
    /// Cost: O(emitters). Deterministic.
    public static func describe(_ level: InterferenceOrchardLevel, _ setting: OrchardSetting,
                                emitter: Int) -> String {
        guard emitter >= 0, emitter < level.emitterCells.count else { return "" }
        let dials: (powers: [Int], phases: [Int]) = normalized(level, setting)
        let cell: GridPoint = level.emitterPoint(emitter)
        let head: String = "emitter \(emitter): at \(cell.x),\(cell.y)"
        let body: String = ", power \(dials.powers[emitter]), phase \(dials.phases[emitter])"
        let tail: String = level.pinned.contains(emitter) ? ", pinned" : ", turnable"
        return head + body + tail
    }

    // MARK: Helpers

    /// One power and one phase per emitter: the setting's entry, or the level's start value where the setting is too
    /// short; extra entries are dropped.
    static func normalized(_ level: InterferenceOrchardLevel,
                           _ setting: OrchardSetting) -> (powers: [Int], phases: [Int]) {
        var powers: [Int] = level.powers
        var phases: [Int] = level.phases
        for emitter in 0..<min(powers.count, setting.powers.count) { powers[emitter] = setting.powers[emitter] }
        for emitter in 0..<min(phases.count, setting.phases.count) { phases[emitter] = setting.phases[emitter] }
        return (powers, phases)
    }

    /// The table index k · d + 2 · phase (unwrapped; `weightedSum` wraps it), or nil when it overflows.
    static func tableIndex(_ level: InterferenceOrchardLevel, distance: Int, phase: Int) -> Int? {
        let delay: (partialValue: Int, overflow: Bool) = level.waveNumber.multipliedReportingOverflow(by: distance)
        let doubled: (partialValue: Int, overflow: Bool) = phase.multipliedReportingOverflow(by: 2)
        guard !delay.overflow, !doubled.overflow else { return nil }
        let sum: (partialValue: Int, overflow: Bool) = delay.partialValue.addingReportingOverflow(doubled.partialValue)
        return sum.overflow ? nil : sum.partialValue
    }

    /// One emitter's contribution at `distance` with the normalized `dials`; 0 on an overflow.
    static func term(_ dials: (powers: [Int], phases: [Int]), emitter: Int, distance: Int,
                     level: InterferenceOrchardLevel) -> Int {
        guard let index = tableIndex(level, distance: distance, phase: dials.phases[emitter]) else { return 0 }
        return CyclicProfile.weightedSum(table: table, weights: [dials.powers[emitter]], indices: [index]) ?? 0
    }

    /// Spot `spot`'s intensity with the normalized `dials`: one `weightedSum` over every emitter; 0 on an overflow.
    static func intensity(_ level: InterferenceOrchardLevel, _ dials: (powers: [Int], phases: [Int]),
                          spot: Int) -> Int {
        var indices: [Int] = []
        for emitter in 0..<level.emitterCells.count {
            let travelled: Int = distance(level, emitter: emitter, spot: spot)
            guard let index = tableIndex(level, distance: travelled, phase: dials.phases[emitter]) else { return 0 }
            indices.append(index)
        }
        return CyclicProfile.weightedSum(table: table, weights: dials.powers, indices: indices) ?? 0
    }

    /// The state of `intensity`: scorched above the scorch cap, lit at the light threshold or above, dark below it.
    static func state(_ level: InterferenceOrchardLevel, intensity: Int) -> OrchardSpotState {
        if intensity > level.scorchCap { return .scorched }
        if intensity >= level.lightThreshold { return .lit }
        return .dark
    }

    /// The readout-hash letter of `state`: "s" scorched, "l" lit, "d" dark.
    static func stateLetter(_ state: OrchardSpotState) -> String {
        switch state {
        case .scorched: return "s"
        case .lit: return "l"
        case .dark: return "d"
        }
    }

    /// `power` stepped by `direction` (±1) when the result lies in 0 … 3 (the power dial's stops), else nil. Never
    /// overflows: an unchecked power outside −1 … 4 gives nil.
    static func stepsPower(_ power: Int, direction: Int) -> Int? {
        guard power >= -1, power <= 4, direction == 1 || direction == -1 else { return nil }
        let stepped: Int = power + direction
        return InterferenceOrchardLevel.powerRange.contains(stepped) ? stepped : nil
    }

    /// The three constraint flags (scorched, unlit, woken) of a full prefix, or nil when the prefix leaves a variable
    /// undecided (shorter than the variables, or a value outside 0 … 47 among its first entries).
    private static func violations(_ level: InterferenceOrchardLevel, prefix: [Int]) -> [Bool]? {
        let count: Int = variables(level).count
        guard prefix.count >= count,
              let full = setting(level, values: Array(prefix[0..<count])) else { return nil }
        switch physicalJudge(level, full) {
        case .solved, .impossible:
            return [false, false, false]
        case let .unripe(scorched, unlit, woken):
            return [!scorched.isEmpty, !unlit.isEmpty, !woken.isEmpty]
        }
    }
}
