// BesselFountainSolverTests — feature R03-G07-02 T-R03G0702-007 (agent D) (FR-R03G0702-001 … 007, 011;
// SC-R03G0702-001 … 003; clarifications 1 … 8, second-session clarifications 1 … 4; spec §Edge cases and
// §Counterexamples 1 … 3; research D2 … D5, D13, D14; contracts/bessel-fountain-solver.md). The solver against an
// in-test brute force that judges every setting with `BesselFountainBasin.judge(...).rises` and Σ |level| ≤ pump only:
// odometer order over the domain index vectors of the adjustable slots (`BesselFountainBasin.domain`, the last
// adjustable slot fastest), each vector turned into a setting by `BesselFountainBasin.assigned`; cost Σ over the
// adjustable slots of `RingTurns.distance` on the allowed-mode list plus |Δlevel| from the start, ties by the changed
// slots, then by the first vector met (the lexicographically least). Every R03-G07-01 fixture (all ten have at most
// 4,096 settings), the four counterexample levels of `FountainCounterexampleFixture`, `r03-g07-cx-pump-forgotten`
// (research D14) and the 24 small levels of `FountainSolverFixtures` give the same result kind, target, step count,
// changed slots and raising count; the steps follow the pump-safe order of research D5 and are accepted one by one by
// `BesselFountainPuzzle.apply` from the start, ending at the target. `isBoard` accepts exactly the domain vectors
// within the pump; the pruning search equals plain enumeration (the internal `checkAtFullDepth` variant, whose work is
// 1 + Π₁ + Π₂ + … over the domain sizes); `constraintCount` and `stepCount` are hand-worked on three levels. Budget:
// `undecided(work: budget)` below the need (`ProductSearch` stops before the node that would exceed it), the full
// result from the need on. `r03-g07-cx-pump`, `r03-g07-cx-pump-forgotten` and bf-s05-root-dead give `unsolvable` with
// hand-derived certificates; a rising start gives `trivial` with 0 steps; refusals carry "r3-g07.solver", the budget
// checked first.
// The brute force (`brute`, `bruteIfSmall`), `r03-g07-cx-pump-forgotten` and the hand-worked certificates of it and of
// `r03-g07-cx-pump` (`FountainSolverFixtures`) are shared with `BesselFountainReplayTests`.
//
// The small levels (budget 20; R 8, 12 and 16; L 1 … 3; 1 … 3 slots; fixed, amplitude and full slots; lids; each
// checked before the run with an independent model of the R03-G07-01 rules: legal, the start not risen, and the
// raising settings, target, step count and changed slots noted per level): s01 one amplitude slot; s02 the sign change
// (+2 → −1) whose slot-order plan would overrun the pump; s03 half of a four-mode list (+1 on the tie); s04 a five-mode
// list wrapping backward (counterexample 1); s05 a fixed slot that alone fails the crown (one root dead end); s06 …
// s12 found by a seeded search for: a backward mode step with lid dead ends, lowering, a long sign change, a value
// tie, rising settings blocked by the pump, a three-slot level with a half-list tie, a changed-slot tie; s13 … s24
// one per (R, L, slot count, fixed, lid, verdict) class (s13, s16 and s19 unsolvable). Explicit types, plain loops,
// fixed values; no random source.
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

/// The small levels of the solver tests (budget 20), the pump-forgotten level of research D14 and the hand-worked
/// certificates of the two pump counterexamples; shared with `BesselFountainReplayTests`.
enum FountainSolverFixtures {
    typealias Level = BesselFountainLevel
    typealias E = BesselFountainError
    typealias F = BesselFountainLevelTests

    /// The ids of the small levels, in test order.
    static let ids: [String] = [
        "bf-s01-single", "bf-s02-sign", "bf-s03-half", "bf-s04-wrap", "bf-s05-root-dead", "bf-s06-mode-back",
        "bf-s07-lowering", "bf-s08-sign-long", "bf-s09-vector-tie", "bf-s10-pump-blocked", "bf-s11-mode-half",
        "bf-s12-changed-tie", "bf-s13-fixed-none", "bf-s14-twelve-fixed", "bf-s15-twelve-three",
        "bf-s16-sixteen-none", "bf-s17-twelve-lid", "bf-s18-eight-three", "bf-s19-sixteen-none-two",
        "bf-s20-twelve-pair", "bf-s21-eight-fixed", "bf-s22-sixteen-fixed", "bf-s23-twelve-amps", "bf-s24-eight-lid",
    ]

    /// Every small level, in ``ids`` order.
    static func smallLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// A level with budget 20.
    static func make(_ id: String, rings: Int, limit: Int, pump: Int, slots: [FountainSlot], crowns: [FountainCrown],
                     lids: [FountainLid]) throws(E) -> Level {
        try Level(id: id, rings: rings, limit: limit, pump: pump, slots: slots, crowns: crowns, lids: lids,
                  budget: 20)
    }

    /// `r03-g07-cx-pump-forgotten` (spec counterexample 2, research D14): R 8, L 2, pump 2; amplitude slots of modes 1
    /// and 2 at level 0; crowns (0, 2,944 … 3,200) and (1, 2,844 … 2,972); no lid; budget 6. Its only rising setting,
    /// (1, +2), (2, +1) (heights 3,072 and 2,908 at rings 0 and 1), draws 3 from a pump of 2.
    static func pumpForgotten() throws(E) -> Level {
        try Level(id: "r03-g07-cx-pump-forgotten", rings: 8, limit: 2, pump: 2,
                  slots: [F.slot(.amplitude, [1], 1, 0), F.slot(.amplitude, [2], 2, 0)],
                  crowns: [F.crown(0, 2_944, 3_200), F.crown(1, 2_844, 2_972)], lids: [], budget: 6)
    }

    /// The hand-worked certificate of r03-g07-cx-pump-forgotten (domain index i is level i − 2). Crown 0 (constraint
    /// 0) needs 1,024 (a + b) in 2,944 … 3,200, crown 1 (constraint 1) needs 1,001 a + 906 b in 2,844 … 2,972, the pump
    /// (constraint 2) Σ |level| ≤ 2. a ≤ 0: ring 0 reaches at most 1,024 a + 2,048 < 2,944. a = 1: ring 1 reaches at
    /// most 1,001 + 1,812 = 2,813 < 2,844. a = 2: b = −2, −1, 0, 2 give 0, 1,024, 2,048, 4,096 at ring 0; b = 1 rises
    /// (3,072 and 2,908) but draws 3.
    static func pumpForgottenCertificate() -> ProductRefutation {
        let entries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 0),
            .deadEnd(prefix: [2], constraint: 0), .deadEnd(prefix: [3], constraint: 1),
            .deadEnd(prefix: [4, 0], constraint: 0), .deadEnd(prefix: [4, 1], constraint: 0),
            .deadEnd(prefix: [4, 2], constraint: 0), .deadEnd(prefix: [4, 3], constraint: 2),
            .deadEnd(prefix: [4, 4], constraint: 0),
        ]
        return ProductRefutation(domainSizes: [5, 5], entries: entries)
    }

    /// The hand-worked certificate of r03-g07-cx-pump (amplitude modes 1 and 3; crown 0 needs 1,024 (a + b) in
    /// 1,920 … 2,176, so a + b = 2; crown 1 needs h(4) = 686 a − 365 b in −128 … 128). a ≤ −1: ring 0 reaches at most
    /// 1,024 a + 2,048 < 1,920. a = 2: ring 4 is at least 1,372 − 730 = 642 > 128. a = 0: only b = 2 passes crown 0,
    /// and h(4) = −730. a = 1: only b = 1 passes crown 0, and h(4) = 321. 13 dead ends.
    static func pumpCertificate() -> ProductRefutation {
        let entries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 0),
            .deadEnd(prefix: [2, 0], constraint: 0), .deadEnd(prefix: [2, 1], constraint: 0),
            .deadEnd(prefix: [2, 2], constraint: 0), .deadEnd(prefix: [2, 3], constraint: 0),
            .deadEnd(prefix: [2, 4], constraint: 1), .deadEnd(prefix: [3, 0], constraint: 0),
            .deadEnd(prefix: [3, 1], constraint: 0), .deadEnd(prefix: [3, 2], constraint: 0),
            .deadEnd(prefix: [3, 3], constraint: 1), .deadEnd(prefix: [3, 4], constraint: 0),
            .deadEnd(prefix: [4], constraint: 1),
        ]
        return ProductRefutation(domainSizes: [5, 5], entries: entries)
    }

    /// The small level `id` (see the file header; terms are written (mode, level) in slot order).
    static func small(_ id: String) throws(E) -> Level {
        switch id {
        case "bf-s01-single":
            // Start (2, 0); 1 raising setting(s); target (2, -1): 1 step(s), 1 changed slot(s).
            return try make(id, rings: 8, limit: 1, pump: 1,
                            slots: [F.slot(.amplitude, [2], 2, 0)],
                            crowns: [F.crown(0, -1_074, -974)],
                            lids: [])
        case "bf-s02-sign":
            // Start (2, 0), (1, +2); 1 raising setting(s); target (2, +1), (1, -1): 4 step(s), 2 changed slot(s).
            return try make(id, rings: 8, limit: 2, pump: 2,
                            slots: [F.slot(.amplitude, [2], 2, 0), F.slot(.amplitude, [1], 1, 2)],
                            crowns: [F.crown(0, -50, 50), F.crown(4, -908, -808)],
                            lids: [])
        case "bf-s03-half":
            // Start (1, 0); 1 raising setting(s); target (3, +1): 3 step(s), 1 changed slot(s).
            return try make(id, rings: 8, limit: 1, pump: 2,
                            slots: [F.slot(.full, [1, 2, 3, 4], 1, 0)],
                            crowns: [F.crown(0, 974, 1_074), F.crown(2, 84, 184)],
                            lids: [])
        case "bf-s04-wrap":
            // Start (1, +1); 1 raising setting(s); target (5, +1): 1 step(s), 1 changed slot(s).
            return try make(id, rings: 12, limit: 1, pump: 2,
                            slots: [F.slot(.full, [1, 2, 3, 4, 5], 1, 1)],
                            crowns: [F.crown(0, 974, 1_074), F.crown(2, -94, 6)],
                            lids: [])
        case "bf-s05-root-dead":
            // Start (1, +3), (2, 0); no setting within the pump rises: the fixed slot alone puts ring 0 at 0 … 6,144,
            // above the crown, so the root is the one dead end (constraint 0).
            return try make(id, rings: 8, limit: 3, pump: 6,
                            slots: [F.slot(.fixed, [1], 1, 3), F.slot(.amplitude, [2], 2, 0)],
                            crowns: [F.crown(0, -2_000, -1_000)],
                            lids: [])
        case "bf-s06-mode-back":
            // Start (2, -1), (1, +1); 5 raising setting(s); target (1, -1), (1, +1): 1 step(s), 1 changed slot(s).
            return try make(id, rings: 8, limit: 1, pump: 3,
                            slots: [F.slot(.full, [1, 2, 3], 2, -1), F.slot(.amplitude, [1], 1, 1)],
                            crowns: [F.crown(4, -200, 200), F.crown(5, -200, 200)],
                            lids: [F.lid(7, 7, 1)])
        case "bf-s07-lowering":
            // Start (3, +1); 2 raising setting(s); target (3, 0): 1 step(s), 1 changed slot(s).
            return try make(id, rings: 16, limit: 1, pump: 1,
                            slots: [F.slot(.full, [3, 4], 3, 1)],
                            crowns: [F.crown(0, -20, 20), F.crown(9, -20, 20)],
                            lids: [])
        case "bf-s08-sign-long":
            // Start (2, +2); 1 raising setting(s); target (4, -2): 5 step(s), 1 changed slot(s).
            return try make(id, rings: 8, limit: 2, pump: 2,
                            slots: [F.slot(.full, [1, 2, 4], 2, 2)],
                            crowns: [F.crown(2, 476, 516), F.crown(5, -598, -558)],
                            lids: [])
        case "bf-s09-vector-tie":
            // Start (1, -2); 13 raising setting(s); target (1, 0): 2 step(s), 1 changed slot(s).
            return try make(id, rings: 8, limit: 2, pump: 3,
                            slots: [F.slot(.full, [1, 2, 3, 4, 5], 1, -2)],
                            crowns: [F.crown(3, -400, 400), F.crown(5, -400, 400), F.crown(7, -400, 400)],
                            lids: [])
        case "bf-s10-pump-blocked":
            // Start (4, +2), (4, +1), (2, +2); 11 raising setting(s); target (4, 0), (4, +1), (2, +2): 2 step(s), 1
            // changed slot(s).
            return try make(id, rings: 16, limit: 2, pump: 5,
                            slots: [F.slot(.amplitude, [4], 4, 2),
                                    F.slot(.amplitude, [4], 4, 1),
                                    F.slot(.fixed, [2], 2, 2)],
                            crowns: [F.crown(4, 784, 1_584), F.crown(6, -24, 776), F.crown(15, -644, 156)],
                            lids: [])
        case "bf-s11-mode-half":
            // Start (5, +1), (3, +1), (3, +1); 1 raising setting(s); target (5, -1), (1, +1), (1, +1): 6 step(s), 3
            // changed slot(s).
            return try make(id, rings: 12, limit: 1, pump: 3,
                            slots: [F.slot(.amplitude, [5], 5, 1),
                                    F.slot(.full, [1, 2, 3, 4, 5], 3, 1),
                                    F.slot(.full, [1, 2, 3, 4], 3, 1)],
                            crowns: [F.crown(4, 1_902, 1_942)],
                            lids: [F.lid(9, 9, 830)])
        case "bf-s12-changed-tie":
            // Start (5, +1), (4, 0), (3, -1); 32 raising setting(s); target (5, +1), (4, 0), (3, +1): 2 step(s), 1
            // changed slot(s).
            return try make(id, rings: 8, limit: 1, pump: 4,
                            slots: [F.slot(.full, [4, 5], 5, 1),
                                    F.slot(.amplitude, [4], 4, 0),
                                    F.slot(.full, [2, 3, 5], 3, -1)],
                            crowns: [F.crown(1, 448, 1_248), F.crown(6, -589, 211)],
                            lids: [F.lid(0, 0, 2_098)])
        case "bf-s13-fixed-none":
            // Start (5, 0), (4, +1); no setting within the pump rises.
            return try make(id, rings: 8, limit: 1, pump: 1,
                            slots: [F.slot(.amplitude, [5], 5, 0), F.slot(.fixed, [4], 4, 1)],
                            crowns: [F.crown(2, -38, 362)],
                            lids: [F.lid(5, 7, 507)])
        case "bf-s14-twelve-fixed":
            // Start (1, -2), (4, +2); 1 raising setting(s); target (1, 0), (4, +2): 2 step(s), 1 changed slot(s).
            return try make(id, rings: 12, limit: 3, pump: 7,
                            slots: [F.slot(.amplitude, [1], 1, -2), F.slot(.fixed, [4], 4, 2)],
                            crowns: [F.crown(3, -516, -476), F.crown(8, 396, 436), F.crown(9, -124, -84)],
                            lids: [])
        case "bf-s15-twelve-three":
            // Start (4, -2), (2, +2), (2, 0); 2 raising setting(s); target (4, -2), (2, 0), (1, -1): 4 step(s), 2
            // changed slot(s).
            return try make(id, rings: 12, limit: 2, pump: 4,
                            slots: [F.slot(.amplitude, [4], 4, -2),
                                    F.slot(.full, [2, 5], 2, 2),
                                    F.slot(.full, [1, 2], 2, 0)],
                            crowns: [F.crown(3, -488, -388), F.crown(7, -1_237, -1_137), F.crown(10, 203, 303)],
                            lids: [F.lid(11, 11, 305)])
        case "bf-s16-sixteen-none":
            // Start (4, +1), (4, 0); no setting within the pump rises.
            return try make(id, rings: 16, limit: 1, pump: 1,
                            slots: [F.slot(.amplitude, [4], 4, 1), F.slot(.full, [1, 4], 4, 0)],
                            crowns: [F.crown(7, 433, 833), F.crown(8, 610, 1_010), F.crown(13, -154, 246)],
                            lids: [F.lid(7, 8, 860)])
        case "bf-s17-twelve-lid":
            // Start (4, +1); 1 raising setting(s); target (4, -1): 2 step(s), 1 changed slot(s).
            return try make(id, rings: 12, limit: 1, pump: 1,
                            slots: [F.slot(.amplitude, [4], 4, 1)],
                            crowns: [F.crown(9, 2, 102)],
                            lids: [F.lid(5, 7, 261)])
        case "bf-s18-eight-three":
            // Start (2, -2), (2, +1), (4, -2); 1 raising setting(s); target (2, +3), (2, +1), (4, +1): 8 step(s), 2
            // changed slot(s).
            return try make(id, rings: 8, limit: 3, pump: 9,
                            slots: [F.slot(.amplitude, [2], 2, -2),
                                    F.slot(.fixed, [2], 2, 1),
                                    F.slot(.amplitude, [4], 4, -2)],
                            crowns: [F.crown(1, 3_963, 4_363), F.crown(7, -1_401, -1_001)],
                            lids: [F.lid(7, 7, -1_200)])
        case "bf-s19-sixteen-none-two":
            // Start (2, -1); no setting within the pump rises.
            return try make(id, rings: 16, limit: 3, pump: 2,
                            slots: [F.slot(.amplitude, [2], 2, -1)],
                            crowns: [F.crown(1, 2_782, 3_182), F.crown(4, 1_576, 1_976)],
                            lids: [])
        case "bf-s20-twelve-pair":
            // Start (4, 0), (4, +2); 4 raising setting(s); target (4, -1), (4, +2): 1 step(s), 1 changed slot(s).
            return try make(id, rings: 12, limit: 2, pump: 3,
                            slots: [F.slot(.amplitude, [4], 4, 0), F.slot(.amplitude, [4], 4, 2)],
                            crowns: [F.crown(1, 741, 841), F.crown(4, -460, -360)],
                            lids: [])
        case "bf-s21-eight-fixed":
            // Start (4, +1), (1, +1), (5, -1); 3 raising setting(s); target (4, +1), (1, +1), (2, -2): 2 step(s), 1
            // changed slot(s).
            return try make(id, rings: 8, limit: 2, pump: 6,
                            slots: [F.slot(.amplitude, [4], 4, 1),
                                    F.slot(.fixed, [1], 1, 1),
                                    F.slot(.full, [2, 5], 5, -1)],
                            crowns: [F.crown(5, 1_375, 1_775)],
                            lids: [])
        case "bf-s22-sixteen-fixed":
            // Start (5, +1), (2, +2); 1 raising setting(s); target (3, -1), (2, +2): 3 step(s), 1 changed slot(s).
            return try make(id, rings: 16, limit: 2, pump: 3,
                            slots: [F.slot(.full, [3, 4, 5], 5, 1), F.slot(.fixed, [2], 2, 2)],
                            crowns: [F.crown(4, 516, 1_316), F.crown(6, 656, 1_456), F.crown(10, -1_086, -286)],
                            lids: [F.lid(11, 12, -904)])
        case "bf-s23-twelve-amps":
            // Start (3, +1), (1, +2), (5, -2); 1 raising setting(s); target (3, +2), (1, 0), (5, +1): 6 step(s), 3
            // changed slot(s).
            return try make(id, rings: 12, limit: 3, pump: 9,
                            slots: [F.slot(.amplitude, [3], 3, 1),
                                    F.slot(.amplitude, [1], 1, 2),
                                    F.slot(.amplitude, [5], 5, -2)],
                            crowns: [F.crown(4, -658, -618), F.crown(8, -102, -62)],
                            lids: [F.lid(10, 10, 942)])
        case "bf-s24-eight-lid":
            // Start (1, +1); 7 raising setting(s); target (1, 0): 1 step(s), 1 changed slot(s).
            return try make(id, rings: 8, limit: 3, pump: 3,
                            slots: [F.slot(.full, [1, 3, 4, 5], 1, 1)],
                            crowns: [F.crown(6, -148, 252)],
                            lids: [F.lid(5, 7, 254)])
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct BesselFountainSolverTests {
    typealias Level = BesselFountainLevel
    typealias Solver = BesselFountainSolver
    typealias Basin = BesselFountainBasin
    typealias Puzzle = BesselFountainPuzzle
    typealias F = BesselFountainLevelTests
    typealias Small = FountainSolverFixtures
    typealias Counter = FountainCounterexampleFixture

    /// The most settings a brute-forced level may have: 4,096.
    static let settingLimit: Int = 4_096

    /// The most boards a level may have for the every-board-as-start test: 200.
    static let startLimit: Int = 200

    // MARK: Variables and settings

    /// The domain size of each adjustable slot, in slot order (the certificate's domain sizes).
    static func domainSizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for slot in level.adjustableSlots { result.append(Basin.domain(level, slot: slot).count) }
        return result
    }

    /// The number of domain index vectors, or nil above ``settingLimit``.
    static func settingCount(_ level: Level) -> Int? {
        var total: Int = 1
        for size in domainSizes(level) {
            total *= size
            if total > settingLimit { return nil }
        }
        return total
    }

    /// The domain index vector number `index` in odometer order (the last adjustable slot fastest).
    static func values(_ level: Level, index: Int) -> [Int] {
        let sizes: [Int] = domainSizes(level)
        var result: [Int] = Array(repeating: 0, count: sizes.count)
        var rest: Int = index
        var position: Int = sizes.count - 1
        while position >= 0 {
            result[position] = rest % sizes[position]
            rest /= sizes[position]
            position -= 1
        }
        return result
    }

    /// The setting of a full domain index vector (`BesselFountainBasin.assigned`; fixed slots at their term).
    static func setting(_ level: Level, values: [Int]) -> FountainSetting {
        var terms: [DrumTerm] = []
        for entry in Basin.assigned(level, prefix: values) {
            guard let entry else { preconditionFailure("\(level.id): \(values) leaves a slot unknown") }
            terms.append(entry)
        }
        return FountainSetting(slots: terms)
    }

    /// Σ |level| over every slot of `setting`, fixed slots included.
    static func pumpUsed(_ setting: FountainSetting) -> Int {
        var used: Int = 0
        for term in setting.slots { used += abs(term.level) }
        return used
    }

    /// Every domain index vector's setting within the pump (every board), in odometer order.
    static func boards(_ level: Level) -> [FountainSetting] {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var result: [FountainSetting] = []
        for index in 0..<total {
            let board: FountainSetting = setting(level, values: values(level, index: index))
            if pumpUsed(board) <= level.pump { result.append(board) }
        }
        return result
    }

    /// A term (mode, level).
    static func term(_ mode: Int, _ level: Int) -> DrumTerm {
        DrumTerm(mode: mode, level: level)
    }

    /// The setting of the given terms in slot order.
    static func terms(_ list: [DrumTerm]) -> FountainSetting {
        FountainSetting(slots: list)
    }

    // MARK: Brute force

    /// What the brute force found from one start (shared with `BesselFountainReplayTests`).
    struct Brute {
        /// The best raising setting within the pump, nil when none.
        let target: FountainSetting?
        /// Its step count from the start (0 when there is none).
        let steps: Int
        /// Its adjustable slots whose term differs from the start.
        let changed: Int
        /// Every raising domain index vector within the pump, in odometer order.
        let solutions: [[Int]]
        /// The number of raising settings when the pump is ignored (counterexample 2).
        let pumpBlind: Int
        /// The number of settings within the pump (every board), rising or not.
        let withinPump: Int

        /// The fewest steps from the start to a raising setting within the pump, nil when there is none.
        var fewestSteps: Int? { target == nil ? nil : steps }
    }

    /// The step count and changed slots from `start` to `target` over the adjustable slots: `RingTurns.distance` on
    /// the allowed-mode list (index positions) plus |Δlevel|. Both must be boards.
    static func cost(_ level: Level, from start: FountainSetting,
                     to target: FountainSetting) -> (steps: Int, changed: Int) {
        var steps: Int = 0
        var changed: Int = 0
        for slot in level.adjustableSlots {
            let modes: [Int] = level.slots[slot].modes
            let from: DrumTerm = start.slots[slot]
            let to: DrumTerm = target.slots[slot]
            guard let a = modes.firstIndex(of: from.mode), let b = modes.firstIndex(of: to.mode) else {
                preconditionFailure("\(level.id): a mode outside the list")
            }
            let slotSteps: Int = RingTurns.distance(from: a, to: b, count: modes.count) + abs(to.level - from.level)
            steps += slotSteps
            if slotSteps > 0 { changed += 1 }
        }
        return (steps, changed)
    }

    /// Every setting of `level` judged with the public judgement and the pump only; the best is the least (steps,
    /// changed slots), the first met (the least index vector) on a tie.
    static func brute(_ level: Level, start: FountainSetting) -> Brute {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var target: FountainSetting? = nil
        var bestSteps: Int = 0
        var bestChanged: Int = 0
        var solutions: [[Int]] = []
        var pumpBlind: Int = 0
        var withinPump: Int = 0
        for index in 0..<total {
            let vector: [Int] = values(level, index: index)
            let candidate: FountainSetting = setting(level, values: vector)
            let within: Bool = pumpUsed(candidate) <= level.pump
            if within { withinPump += 1 }
            guard Basin.judge(level, setting: candidate).rises else { continue }
            pumpBlind += 1
            guard within else { continue }
            solutions.append(vector)
            let c: (steps: Int, changed: Int) = cost(level, from: start, to: candidate)
            if target == nil || c.steps < bestSteps || (c.steps == bestSteps && c.changed < bestChanged) {
                target = candidate
                bestSteps = c.steps
                bestChanged = c.changed
            }
        }
        return Brute(target: target, steps: bestSteps, changed: bestChanged, solutions: solutions,
                     pumpBlind: pumpBlind, withinPump: withinPump)
    }

    /// ``brute(_:start:)`` from the level's start, or nil when the level has more than ``settingLimit`` settings.
    static func bruteIfSmall(_ level: Level) -> Brute? {
        guard settingCount(level) != nil else { return nil }
        return brute(level, start: level.startSetting)
    }

    /// The steps of research D5 from `start` to `target`: first, slot by slot, the mode steps (`RingTurns.plan` on
    /// the list index, its delta repeated its count) and the level steps towards 0 (down to 0 on a sign change, else
    /// down to a target nearer 0); second, slot by slot, the level steps away from 0 up to the target.
    static func expectedSteps(_ level: Level, from start: FountainSetting,
                              to target: FountainSetting) -> [FountainMove] {
        var first: [FountainMove] = []
        var current: [Int] = []
        for term in start.slots { current.append(term.level) }
        for slot in level.adjustableSlots {
            let from: DrumTerm = start.slots[slot]
            let to: DrumTerm = target.slots[slot]
            if level.slots[slot].kind == .full {
                let modes: [Int] = level.slots[slot].modes
                guard let a = modes.firstIndex(of: from.mode), let b = modes.firstIndex(of: to.mode) else {
                    preconditionFailure("\(level.id): a mode outside the list")
                }
                let plan: (delta: Int, count: Int) = RingTurns.plan(from: a, to: b, count: modes.count)
                for _ in 0..<plan.count { first.append(FountainMove(slot: slot, dial: .mode, direction: plan.delta)) }
            }
            let signChange: Bool = (from.level > 0 && to.level < 0) || (from.level < 0 && to.level > 0)
            let stop: Int = signChange ? 0 : to.level
            while abs(current[slot]) > abs(stop) {
                let direction: Int = current[slot] > 0 ? -1 : 1
                first.append(FountainMove(slot: slot, dial: .level, direction: direction))
                current[slot] += direction
            }
        }
        var second: [FountainMove] = []
        for slot in level.adjustableSlots {
            let goal: Int = target.slots[slot].level
            while current[slot] != goal {
                let direction: Int = goal > current[slot] ? 1 : -1
                second.append(FountainMove(slot: slot, dial: .level, direction: direction))
                current[slot] += direction
            }
        }
        return first + second
    }

    /// A mode-dial step of `slot` by `direction`.
    static func mode(_ slot: Int, _ direction: Int) -> FountainMove {
        FountainMove(slot: slot, dial: .mode, direction: direction)
    }

    /// A level-dial step of `slot` by `direction`.
    static func step(_ slot: Int, _ direction: Int) -> FountainMove {
        FountainMove(slot: slot, dial: .level, direction: direction)
    }

    /// `count` level-dial steps of `slot` by `direction`.
    static func steps(_ slot: Int, _ direction: Int, _ count: Int) -> [FountainMove] {
        Array(repeating: step(slot, direction), count: count)
    }

    /// The first puzzle move from `target` (`moves(in:)` order) that the puzzle accepts and whose setting does not
    /// rise, with the judgement's reason; nil when every accepted single step still rises.
    static func expectedContrast(_ level: Level, target: FountainSetting) -> FountainContrast? {
        let puzzle: Puzzle = Puzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            guard let reason = Basin.judge(level, setting: next).reason else { continue }
            return FountainContrast(move: move, reason: reason)
        }
        return nil
    }

    /// The moves applied one by one through the puzzle from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: FountainSetting, _ moves: [FountainMove]) -> FountainSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: FountainSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: FountainSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: FountainSolverResult) -> FountainWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: FountainSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: FountainSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts both search modes must agree on (not the work, not the dead ends).
    struct Summary: Equatable {
        let kind: String
        let target: FountainSetting?
        let steps: [FountainMove]
        let changed: Int
        let raising: Int
        let contrast: FountainContrast?
        let solutions: [[Int]]?
        let sizes: [Int]?
    }

    /// The summary of `result`.
    static func summary(_ result: FountainSolverResult) -> Summary {
        let proof: ProductRefutation? = certificate(result)
        guard let w = witness(result) else {
            return Summary(kind: kind(result), target: nil, steps: [], changed: -1, raising: 0, contrast: nil,
                           solutions: proof?.solutions, sizes: proof?.domainSizes)
        }
        return Summary(kind: kind(result), target: w.target, steps: w.steps, changed: w.changedSlots,
                       raising: w.raisingSettings, contrast: w.contrast, solutions: proof?.solutions,
                       sizes: proof?.domainSizes)
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: FountainSetting?, budget: Int) -> FountainSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The nodes of plain enumeration: the root plus, per depth d, the product of the first d domain sizes.
    static func plainNodes(_ level: Level) -> Int {
        var nodes: Int = 1
        var layer: Int = 1
        for size in domainSizes(level) {
            layer *= size
            nodes += layer
        }
        return nodes
    }

    /// The certificate count of `certificate` by the shared checker with the basin's public judgements.
    static func checkedCount(_ level: Level, _ certificate: ProductRefutation) throws -> Int {
        let variables: Int = level.adjustableSlots.count
        return try RefutationChecker.verify(certificate, violates: { prefix, constraint in
            guard prefix.count <= variables else { return false }
            return Basin.violates(level, assigned: Basin.assigned(level, prefix: prefix), constraint: constraint)
        }, solves: { values in
            guard values.count == variables else { return false }
            return Basin.firstViolation(level, assigned: Basin.assigned(level, prefix: values)) == nil
        })
    }

    // MARK: Levels

    /// The R03-G07-01 fixtures with at most 4,096 settings, the four counterexample levels and the pump-forgotten
    /// level.
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where settingCount(level) != nil { result.append(level) }
        result.append(try Counter.small())
        result.append(try Counter.first())
        result.append(try Counter.second())
        result.append(try Counter.third())
        result.append(try Small.pumpForgotten())
        return result
    }

    /// The fixtures, the counterexample levels and the small levels.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + Small.smallLevels()
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 2_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
    }

    @Test func levelCountsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try Self.fixtureLevels() { fixtureIDs.append(level.id) }
        let expected: [String] = [
            "r03-g07-fx-small", "bf-02-lid", "bf-03-pump", "bf-04-greedy", "bf-05-single", "bf-06-fixed-jet",
            "bf-07-four", "bf-08-sixteen", "bf-09-twelve", "bf-10-rim", "r03-g07-fx-small", "r03-g07-cx-lid",
            "r03-g07-cx-pump", "r03-g07-cx-greedy", "r03-g07-cx-pump-forgotten",
        ]
        #expect(fixtureIDs == expected)
        let small: [Level] = try Small.smallLevels()
        #expect(small.count == 24)
        var seen: Set<String> = []
        var rings: Set<Int> = []
        var limits: Set<Int> = []
        var slotCounts: Set<Int> = []
        var fixed: Int = 0
        var full: Int = 0
        var lidded: Int = 0
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var pumpBlocked: Int = 0
        for level in small {
            #expect(Self.settingCount(level) != nil, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            rings.insert(level.rings)
            limits.insert(level.limit)
            slotCounts.insert(level.slots.count)
            var hasFixed: Bool = false
            var hasFull: Bool = false
            for slot in level.slots {
                if slot.kind == .fixed { hasFixed = true }
                if slot.kind == .full { hasFull = true }
            }
            if hasFixed { fixed += 1 }
            if hasFull { full += 1 }
            if !level.lids.isEmpty { lidded += 1 }
            let brute: Brute = Self.brute(level, start: level.startSetting)
            if brute.solutions.isEmpty { unsolvable += 1 }
            if brute.solutions.count == 1 { unique += 1 }
            if brute.solutions.count >= 2 { several += 1 }
            if brute.pumpBlind > brute.solutions.count { pumpBlocked += 1 }
        }
        #expect(rings == [8, 12, 16])
        #expect(limits == [1, 2, 3])
        #expect(slotCounts == [1, 2, 3])
        #expect(fixed == 7)
        #expect(full >= 10)
        #expect(lidded == 11)
        #expect(unsolvable == 4)
        #expect(unique == 11)
        #expect(several == 9)
        #expect(pumpBlocked >= 3)
    }

    // MARK: The board rule

    /// Settings that are not boards of `level`: wrong counts, a moved fixed slot, an amplitude slot at another mode,
    /// a full slot's mode outside its list, a level of ±(L + 1) and a mode outside 1 … 5.
    static func nonBoards(_ level: Level) -> [FountainSetting] {
        let start: [DrumTerm] = level.startSetting.slots
        var probes: [[DrumTerm]] = []
        probes.append(Array(start.dropLast()))                       // one term too few
        probes.append(start + [start[0]])                           // one term too many
        probes.append([])
        for slot in 0..<level.slots.count {
            let kind: SlotKind = level.slots[slot].kind
            let modes: [Int] = level.slots[slot].modes
            let here: DrumTerm = start[slot]
            if kind == .fixed {
                var moved: [DrumTerm] = start
                moved[slot] = Self.term(here.mode, here.level == 0 ? 1 : 0)   // a fixed level moved
                probes.append(moved)
            }
            if kind != .full {
                var other: [DrumTerm] = start
                other[slot] = Self.term(here.mode % 5 + 1, here.level)      // another mode
                probes.append(other)
            } else {
                for candidate in 1...5 where !modes.contains(candidate) {
                    var outside: [DrumTerm] = start
                    outside[slot] = Self.term(candidate, here.level)       // a mode outside the list
                    probes.append(outside)
                }
            }
            if kind != .fixed {
                var high: [DrumTerm] = start
                high[slot] = Self.term(here.mode, level.limit + 1)          // L + 1
                probes.append(high)
                var low: [DrumTerm] = start
                low[slot] = Self.term(here.mode, -level.limit - 1)          // −(L + 1)
                probes.append(low)
            }
            var zero: [DrumTerm] = start
            zero[slot] = Self.term(0, here.level)                           // no such mode
            probes.append(zero)
        }
        var result: [FountainSetting] = []
        for probe in probes { result.append(FountainSetting(slots: probe)) }
        return result
    }

    @Test func boardRuleAcceptsSettingsWithinThePumpOnly() throws {
        for level in try Self.allLevels() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            guard let total = Self.settingCount(level) else { continue }
            var accepted: Int = 0
            for index in 0..<total {
                let candidate: FountainSetting = Self.setting(level, values: Self.values(level, index: index))
                let within: Bool = Self.pumpUsed(candidate) <= level.pump
                #expect(puzzle.isBoard(candidate) == within, "\(level.id) \(candidate.slots)")
                if within { accepted += 1 }
            }
            #expect(accepted == Self.boards(level).count, "\(level.id)")
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.slots)")
            }
        }
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g07-fx-small: L 2, pump 3; slot 0 full over 1, 2, 3; slot 1 amplitude of mode 2.
        let small: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: small)
        #expect(puzzle.isBoard(Self.terms([Self.term(1, 0), Self.term(2, 0)])))
        #expect(puzzle.isBoard(Self.terms([Self.term(3, 1), Self.term(2, -1)])))
        #expect(puzzle.isBoard(Self.terms([Self.term(2, -2), Self.term(2, 1)])))      // Σ 3 = pump
        #expect(!puzzle.isBoard(Self.terms([Self.term(1, 2), Self.term(2, -2)])))     // Σ 4 > pump 3
        #expect(!puzzle.isBoard(Self.terms([Self.term(1, 3), Self.term(2, 0)])))      // level L + 1
        #expect(!puzzle.isBoard(Self.terms([Self.term(1, 0), Self.term(2, -3)])))     // level −(L + 1)
        #expect(!puzzle.isBoard(Self.terms([Self.term(4, 0), Self.term(2, 0)])))      // mode 4 not in 1, 2, 3
        #expect(!puzzle.isBoard(Self.terms([Self.term(1, 0), Self.term(1, 0)])))      // amplitude slot at mode 1
        #expect(!puzzle.isBoard(Self.terms([Self.term(1, 0)])))                       // one term for two slots
        #expect(!puzzle.isBoard(Self.terms([Self.term(1, 0), Self.term(2, 0), Self.term(2, 0)])))
        // bf-06-fixed-jet: the fixed slot 0 stays at (1, +2); pump 12.
        let jet: Level = try F.fixedJet()
        let jetPuzzle: Puzzle = Puzzle(level: jet)
        #expect(jetPuzzle.isBoard(Self.terms([Self.term(1, 2), Self.term(4, 1), Self.term(2, -1)])))
        #expect(!jetPuzzle.isBoard(Self.terms([Self.term(1, 1), Self.term(4, 1), Self.term(2, -1)])))
        #expect(!jetPuzzle.isBoard(Self.terms([Self.term(2, 2), Self.term(4, 1), Self.term(2, -1)])))
        #expect(!jetPuzzle.isBoard(Self.terms([Self.term(1, 2), Self.term(4, 1), Self.term(3, -1)])))
    }

    // MARK: Witness against the brute force

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try Self.allLevels() {
            let start: FountainSetting = level.startSetting
            let brute: Brute = Self.brute(level, start: start)
            let result: FountainSolverResult = try Solver.solve(level)
            #expect(Self.work(result) >= 1 && Self.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                #expect(Self.certificate(result) != nil, "\(level.id)")
                continue
            }
            // A valid level never starts risen, so a solvable one is solved, never trivial.
            #expect(Self.kind(result) == "solved", "\(level.id)")
            guard let w = Self.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(w.stepCount == brute.steps, "\(level.id)")
            #expect(w.steps.count == w.stepCount, "\(level.id)")
            #expect(Solver.stepCount(level, from: start, to: target) == brute.steps, "\(level.id)")
            #expect(w.changedSlots == brute.changed, "\(level.id)")
            #expect(w.raisingSettings == brute.solutions.count, "\(level.id)")
            #expect(w.isUnique == (brute.solutions.count == 1), "\(level.id)")
            #expect(w.work == Self.work(result), "\(level.id)")
            #expect(w.steps == Self.expectedSteps(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == Self.expectedContrast(level, target: target), "\(level.id)")
            // Every step is accepted one by one by the puzzle contract and the last setting is the target.
            #expect(Self.replay(level, from: start, w.steps) == target, "\(level.id)")
        }
    }

    @Test func raisingCountsMatchTheFixtureNotes() throws {
        // BesselFountainLevelTests.risingCounts counts the rising settings among the settings within the pump
        // (reachableCounts), exactly the solver's raising settings.
        let fixtures: [Level] = try F.fixtures()
        #expect(fixtures.count == F.risingCounts.count)
        for index in 0..<fixtures.count {
            let level: Level = fixtures[index]
            #expect(Self.boards(level).count == F.reachableCounts[index], "\(level.id)")
            #expect(Self.brute(level, start: level.startSetting).solutions.count == F.risingCounts[index],
                    "\(level.id)")
            let result: FountainSolverResult = try Solver.solve(level)
            if F.risingCounts[index] == 0 {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
            } else {
                #expect(Self.witness(result)?.raisingSettings == F.risingCounts[index], "\(level.id)")
            }
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try Self.allLevels() {
            let result: FountainSolverResult = try Solver.solve(level)
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.domainSizes == Self.domainSizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == Self.brute(level, start: level.startSetting).solutions, "\(level.id)")
        }
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from any board of a small level: a rising board is trivial with 0 steps; otherwise the witness is
        // the brute force's from that board. The search does not depend on the start, so the raising count does not
        // either.
        for level in try Small.smallLevels() {
            let boards: [FountainSetting] = Self.boards(level)
            guard boards.count <= Self.startLimit else { continue }
            for start in boards {
                let brute: Brute = Self.brute(level, start: start)
                let result: FountainSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.slots)"
                guard let target = brute.target else {
                    #expect(Self.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(Self.kind(result) == (brute.steps == 0 ? "trivial" : "solved"), "\(label)")
                let w: FountainWitness? = Self.witness(result)
                #expect(w?.target == target, "\(label)")
                #expect(w?.stepCount == brute.steps, "\(label)")
                #expect(w?.changedSlots == brute.changed, "\(label)")
                #expect(w?.raisingSettings == brute.solutions.count, "\(label)")
                #expect(w?.steps == Self.expectedSteps(level, from: start, to: target), "\(label)")
                #expect(Self.replay(level, from: start, w?.steps ?? []) == target, "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try Self.allLevels() {
            let first: FountainSolverResult = try Solver.solve(level)
            let second: FountainSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes

    /// A hand-worked solved outcome from the level's start.
    struct Outcome {
        let level: Level
        let target: [DrumTerm]
        let steps: [FountainMove]
        let raising: Int
        let changed: Int
    }

    /// The hand-worked outcomes (heights from the drum-mode table rows quoted per level).
    static func outcomes() throws -> [Outcome] {
        var result: [Outcome] = []
        // r03-g07-fx-small (acceptance scenario 1, counterexample 1): mode 1 → 3 on the list 1, 2, 3 is one step −1
        // (index 0 → 2 wraps back), then the raising steps level(0, +1) and level(1, −1).
        result.append(Outcome(level: try F.fxSmall(), target: [term(3, 1), term(2, -1)],
                              steps: [mode(0, -1), step(0, 1), step(1, -1)], raising: 1, changed: 2))
        // bf-s01-single: D₈(2, 0) = 1,024; only level −1 gives −1,024 in −1,074 … −974.
        result.append(Outcome(level: try Small.small("bf-s01-single"), target: [term(2, -1)],
                              steps: [step(0, -1)], raising: 1, changed: 1))
        // bf-s02-sign: ring 0 reads 1,024 (l₀ + l₁), so l₁ = −l₀; ring 4 reads −172 l₀ + 686 l₁ = −858 l₀ in
        // −908 … −808, so l₀ = +1, l₁ = −1. Phase 1 lowers slot 1 from +2 to 0, phase 2 raises slot 0 to +1 and
        // slot 1 to −1 (research D5).
        result.append(Outcome(level: try Small.small("bf-s02-sign"), target: [term(2, 1), term(1, -1)],
                              steps: steps(1, -1, 2) + [step(0, 1), step(1, -1)], raising: 1, changed: 2))
        // bf-s03-half: ring 0 forces level +1 (every mode reads 1,024); ring 2 reads 934, 592, 134, −248 for modes
        // 1 … 4, so only mode 3 lies in 84 … 184. Index 0 → 2 on a list of 4 is 2 either way: +1 twice.
        result.append(Outcome(level: try Small.small("bf-s03-half"), target: [term(3, 1)],
                              steps: [mode(0, 1), mode(0, 1), step(0, 1)], raising: 1, changed: 1))
        // bf-s04-wrap: R 12, ring 0 forces +1; ring 2 reads 983, 819, 557, 250, −44, so only mode 5 lies in
        // −94 … 6. Index 0 → 4 on a list of 5 is one step −1 (a forward-only count gives 4).
        result.append(Outcome(level: try Small.small("bf-s04-wrap"), target: [term(5, 1)],
                              steps: [mode(0, -1)], raising: 1, changed: 1))
        // bf-s08-sign-long: ring 2 needs 476 … 516: only mode 4 (−248) at −2 gives 496; ring 5 then reads
        // −2 · 289 = −578 in −598 … −558. Mode 2 → 4 is +1; level +2 → −2 is two lowering and two raising steps.
        result.append(Outcome(level: try Small.small("bf-s08-sign-long"), target: [term(4, -2)],
                              steps: [mode(0, 1)] + steps(0, -1, 4), raising: 1, changed: 1))
        // bf-s11-mode-half: ring 4 reads −190 · (−1) + 866 · 2 = 1,922 in 1,902 … 1,942; ring 9 reads
        // 137 + 692 = 829 below the lid's 830. Slot 0 +1 → −1 (lower, then raise); slot 1 index 2 → 0 of 5 is −1
        // twice; slot 2 index 2 → 0 of 4 is 2 either way: +1 twice.
        result.append(Outcome(level: try Small.small("bf-s11-mode-half"), target: [term(5, -1), term(1, 1), term(1, 1)],
                              steps: [step(0, -1), mode(1, -1), mode(1, -1), mode(2, 1), mode(2, 1), step(0, -1)],
                              raising: 1, changed: 3))
        // r03-g07-cx-greedy (counterexample 3): D₁₂(3, 0) · 2 + D₁₂(1, 0) = 3,072 in 2,944 … 3,200; mode 2 → 3 is +1.
        result.append(Outcome(level: try Counter.third(), target: [term(3, 2), term(1, 1)],
                              steps: [mode(0, 1), step(0, 1), step(0, 1), step(1, 1)], raising: 1, changed: 2))
        return result
    }

    @Test func namedLevelsHaveTheirOutcomes() throws {
        for outcome in try Self.outcomes() {
            let level: Level = outcome.level
            let result: FountainSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "solved", "\(level.id)")
            let w: FountainWitness? = Self.witness(result)
            #expect(w?.target == FountainSetting(slots: outcome.target), "\(level.id)")
            #expect(w?.steps == outcome.steps, "\(level.id)")
            #expect(w?.stepCount == outcome.steps.count, "\(level.id)")
            #expect(w?.raisingSettings == outcome.raising, "\(level.id)")
            #expect(w?.isUnique == (outcome.raising == 1), "\(level.id)")
            #expect(w?.changedSlots == outcome.changed, "\(level.id)")
            let target: FountainSetting = FountainSetting(slots: outcome.target)
            #expect(Self.replay(level, from: level.startSetting, outcome.steps) == target, "\(level.id)")
        }
        for id in ["bf-s05-root-dead", "bf-s13-fixed-none", "bf-s16-sixteen-none", "bf-s19-sixteen-none-two"] {
            #expect(Self.kind(try Solver.solve(try Small.small(id))) == "unsolvable", "\(id)")
        }
    }

    @Test func acceptanceScenarioOneWrapsTheModeDial() throws {
        // r03-g07-fx-small: the target is slot 0 mode 3 level +1 and slot 1 level −1, reached in 3 steps; a count
        // forward only (mode 1 → 2 → 3) would give 4.
        let level: Level = try Counter.small()
        let w: FountainWitness? = Self.witness(try Solver.solve(level))
        #expect(w?.target == Self.terms([Self.term(3, 1), Self.term(2, -1)]))
        #expect(w?.steps == [Self.mode(0, -1), Self.step(0, 1), Self.step(1, -1)])
        #expect(w?.stepCount == 3)
        #expect(w?.raisingSettings == 1)
        #expect(w?.isUnique == true)
        #expect(w?.certificate?.solutions == [[13, 1]])         // mode 3 at +1: 2 · 5 + 3; level −1: index 1
        let forwardOnly: Int = 2 + 1 + 1
        #expect(w?.stepCount != forwardOnly)
    }

    @Test func signChangeLowersBeforeItRaises() throws {
        // bf-s02-sign: pump 2, start (2, 0), (1, +2), target (2, +1), (1, −1). Raising slot 0 first (slot order)
        // would draw 1 + 2 = 3 > 2, which the puzzle refuses; the witness lowers slot 1 to 0 first, so every step is
        // accepted and the pump in use never exceeds 2.
        let level: Level = try Small.small("bf-s02-sign")
        let puzzle: Puzzle = Puzzle(level: level)
        let start: FountainSetting = level.startSetting
        let target: FountainSetting = Self.terms([Self.term(2, 1), Self.term(1, -1)])
        let w: FountainWitness? = Self.witness(try Solver.solve(level))
        #expect(w?.target == target)
        #expect(w?.steps == [Self.step(1, -1), Self.step(1, -1), Self.step(0, 1), Self.step(1, -1)])
        #expect(puzzle.apply(Self.step(0, 1), to: start) == nil)
        let slotOrder: [FountainMove] = [Self.step(0, 1)] + Self.steps(1, -1, 3)
        #expect(Self.replay(level, from: start, slotOrder) == nil)
        var state: FountainSetting = start
        for move in w?.steps ?? [] {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("refused \(move)")
                break
            }
            #expect(Self.pumpUsed(next) <= level.pump)
            state = next
        }
        #expect(state == target)
    }

    // MARK: Counterexamples and impossibility

    @Test func pumpForgottenLevelIsUnsolvable() throws {
        // Counterexample 2 (research D14). Ring 0 reads 1,024 (l₀ + l₁) and ring 1 reads 1,001 l₀ + 906 l₁; only
        // (+2, +1) passes both crowns (3,072 and 2,908), and it draws 3 > 2. Search over 5 × 5: l₀ ∈ {−2, −1, 0}
        // misses crown 0 (at most 1,024 l₀ + 2,048 < 2,944); l₀ = +1 misses crown 1 (1,001 + 1,812 = 2,813 < 2,844);
        // under l₀ = +2 the full settings fail crown 0 except l₁ = +1, which fails the pump (constraint 2). Work
        // 1 + 5 + 5 = 11.
        let level: Level = try Small.pumpForgotten()
        let brute: Brute = Self.brute(level, start: level.startSetting)
        #expect(brute.pumpBlind == 1)
        #expect(brute.solutions.isEmpty)
        let rising: FountainSetting = Self.terms([Self.term(1, 2), Self.term(2, 1)])
        #expect(Basin.judge(level, setting: rising).rises)
        #expect(Basin.judge(level, setting: rising).pumpUsed == 3)
        #expect(!Puzzle(level: level).isBoard(rising))
        let expected: ProductRefutation = Small.pumpForgottenCertificate()
        let result: FountainSolverResult = try Solver.solve(level)
        #expect(result == .unsolvable(work: 11, certificate: expected))
        #expect(try Self.checkedCount(level, expected) == 0)
        let plain: FountainSolverResult = try Solver.solve(level, start: nil, budget: 100, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 1 + 5 + 25)
    }

    @Test func certifiedImpossibleLevelIsUnsolvable() throws {
        // r03-g07-cx-pump (certifiedImpossible): ring 0 reads 1,024 (l₀ + l₁) in 1,920 … 2,176, ring 4 reads
        // 686 l₀ − 365 l₁ in −128 … 128. l₀ ∈ {−2, −1} misses crown 0 (1,024 l₀ + 2,048 < 1,920); l₀ = +2 misses
        // crown 1 (1,372 − 730 = 642 > 128). Under l₀ = 0 only l₁ = +2 passes crown 0 and then reads −730 at ring 4;
        // under l₀ = +1 only l₁ = +1 passes crown 0 and reads 321. Work 1 + 5 + 10 = 16, 13 dead ends.
        let level: Level = try Counter.second()
        #expect(level.id == "r03-g07-cx-pump")
        #expect(level.certifiedImpossible)
        let expected: ProductRefutation = Small.pumpCertificate()
        #expect(try Solver.solve(level) == .unsolvable(work: 16, certificate: expected))
        #expect(try Self.checkedCount(level, expected) == 0)
        let plain: FountainSolverResult = try Solver.solve(level, start: nil, budget: 100, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 1 + 5 + 25)
    }

    @Test func greedyBoundKeepsTheRaisingSetting() throws {
        // Counterexample 3. r03-g07-cx-greedy: slot 0 at mode 3 level +2 with slot 1 read as 0 gives 2,048 at ring 0,
        // below 2,944, yet slot 1 at +1 lifts it to 3,072. The interval bound keeps that branch.
        let level: Level = try Counter.third()
        let half: FountainSetting = Self.terms([Self.term(3, 2), Self.term(1, 0)])
        #expect(Basin.heights(level, setting: half)[0] == 2_048)
        #expect(!Basin.judge(level, setting: half).rises)
        let result: FountainSolverResult = try Solver.solve(level)
        let w: FountainWitness? = Self.witness(result)
        #expect(w?.target == Self.terms([Self.term(3, 2), Self.term(1, 1)]))
        #expect(w?.raisingSettings == 1)
        #expect(Self.certificate(result)?.solutions == [[12, 4]])   // mode 3 at +2: 7 + 5; level +1: index 4
        let plain: FountainSolverResult = try Solver.solve(level, start: nil, budget: 1_000, checkAtFullDepth: true)
        #expect(Self.summary(plain) == Self.summary(result))
    }

    @Test func pruningEqualsPlainEnumeration() throws {
        for level in try Self.allLevels() {
            let pruned: FountainSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                                checkAtFullDepth: false)
            let plain: FountainSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                               checkAtFullDepth: true)
            #expect(Self.summary(pruned) == Self.summary(plain), "\(level.id)")
            #expect(pruned == (try Solver.solve(level)), "\(level.id)")
            #expect(Self.work(plain) == Self.plainNodes(level), "\(level.id)")
            #expect(Self.work(pruned) <= Self.work(plain), "\(level.id)")
        }
    }

    @Test func fixedSlotAloneIsOneRootDeadEnd() throws {
        // bf-s05-root-dead: the fixed slot (1, +3) puts ring 0 at 3,072 and the unknown amplitude slot of mode 2
        // adds ±3 · 1,024, so ring 0 lies in 0 … 6,144, above the crown's −2,000 … −1,000 for every completion: the
        // root is a dead end of constraint 0 covering all 7 settings, work 1. Plain enumeration visits the root and
        // the 7 settings.
        let level: Level = try Small.small("bf-s05-root-dead")
        #expect(Basin.firstViolation(level, assigned: Basin.assigned(level, prefix: []))?.constraint == 0)
        let expected: ProductRefutation = ProductRefutation(domainSizes: [7],
                                                            entries: [.deadEnd(prefix: [], constraint: 0)])
        let result: FountainSolverResult = try Solver.solve(level)
        #expect(result == .unsolvable(work: 1, certificate: expected))
        #expect(Self.certificate(result)?.entries.count == 1)
        #expect(try Self.checkedCount(level, expected) == 0)
        let plain: FountainSolverResult = try Solver.solve(level, start: nil, budget: 100, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 8)
        #expect(Self.certificate(plain)?.entries.count == 7)
    }

    // MARK: Hand-worked counts

    @Test func constraintAndStepCountsHandWorked() throws {
        // Constraints: crowns + lids + 1 (the pump).
        // r03-g07-fx-small: 3 + 1 + 1 = 5. Start (1, 0), (2, 0):
        //   → (3, +1), (2, −1): mode index 0 → 2 of 3 is 1, + 1, + 1 = 3 (and 3 back);
        //   → (2, −2), (2, +1): 1 + 2 + 1 = 4.
        let small: Level = try F.fxSmall()
        let start: FountainSetting = small.startSetting
        let target: FountainSetting = Self.terms([Self.term(3, 1), Self.term(2, -1)])
        #expect(Solver.constraintCount(small) == 5)
        #expect(Solver.stepCount(small, from: start, to: target) == 3)
        #expect(Solver.stepCount(small, from: target, to: start) == 3)
        #expect(Solver.stepCount(small, from: start, to: start) == 0)
        #expect(Solver.stepCount(small, from: start, to: Self.terms([Self.term(2, -2), Self.term(2, 1)])) == 4)
        #expect(Solver.stepCount(small, from: start, to: Self.terms([Self.term(1, 2), Self.term(2, -2)])) == nil)
        #expect(Solver.stepCount(small, from: start, to: Self.terms([Self.term(4, 0), Self.term(2, 0)])) == nil)
        #expect(Solver.stepCount(small, from: Self.terms([Self.term(1, 0)]), to: start) == nil)
        // bf-06-fixed-jet: 3 + 1 + 1 = 5. Start (1, +2), (4, 0), (5, 0):
        //   → (1, +2), (4, +1), (2, −1): 1 + (list 2, 5: index 1 → 0 is 1) + 1 = 3;
        //   → (1, +2), (4, −3), (2, +3): 3 + 1 + 3 = 7 (pump 8 ≤ 12).
        let jet: Level = try F.fixedJet()
        #expect(Solver.constraintCount(jet) == 5)
        let jetTarget: FountainSetting = Self.terms([Self.term(1, 2), Self.term(4, 1), Self.term(2, -1)])
        #expect(Solver.stepCount(jet, from: jet.startSetting, to: jetTarget) == 3)
        let jetFar: FountainSetting = Self.terms([Self.term(1, 2), Self.term(4, -3), Self.term(2, 3)])
        #expect(Solver.stepCount(jet, from: jet.startSetting, to: jetFar) == 7)
        let jetMoved: FountainSetting = Self.terms([Self.term(1, 1), Self.term(4, 1), Self.term(2, -1)])
        #expect(Solver.stepCount(jet, from: jet.startSetting, to: jetMoved) == nil)
        // bf-07-four: 5 + 3 + 1 = 9. Start (3, −1), (1, +1), (2, 0), (5, +1):
        //   → (3, −1), (1, +2), (4, +1), (3, +1): 1 + (1 + 1) + (list 1, 3, 5: index 2 → 1 is 1) = 4;
        //   → (3, −1), (1, −2), (4, −2), (1, −2): 3 + (1 + 2) + (index 2 → 0 is 1, + 3) = 10 (pump 7 ≤ 8).
        let four: Level = try F.four()
        #expect(Solver.constraintCount(four) == 9)
        let fourTarget: FountainSetting = Self.terms([Self.term(3, -1), Self.term(1, 2), Self.term(4, 1),
                                                      Self.term(3, 1)])
        #expect(Solver.stepCount(four, from: four.startSetting, to: fourTarget) == 4)
        let fourFar: FountainSetting = Self.terms([Self.term(3, -1), Self.term(1, -2), Self.term(4, -2),
                                                   Self.term(1, -2)])
        #expect(Solver.stepCount(four, from: four.startSetting, to: fourFar) == 10)
        // The solver's witnesses agree.
        #expect(Self.witness(try Solver.solve(jet))?.stepCount == 3)
        #expect(Self.witness(try Solver.solve(four))?.stepCount == 4)
    }

    // MARK: Budget and trivial starts

    @Test func budgetIsHonoured() throws {
        // r03-g07-cx-pump needs 16 nodes (see certifiedImpossibleLevelIsUnsolvable): below that the search stops
        // before the node that would exceed the budget, with work equal to the budget, and never says unsolvable.
        let pump: Level = try Counter.second()
        for budget in 1..<16 {
            #expect(try Solver.solve(pump, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(Self.kind(try Solver.solve(pump, budget: 16)) == "unsolvable")
        #expect(try Solver.solve(pump, budget: 16) == (try Solver.solve(pump)))
        // r03-g07-fx-small: the need is the ample run's work.
        let small: Level = try F.fxSmall()
        let ample: FountainSolverResult = try Solver.solve(small, budget: 10_000)
        #expect(ample == (try Solver.solve(small)))
        #expect(Self.kind(ample) == "solved")
        let needed: Int = Self.work(ample)
        #expect(needed > 1)
        for budget in 1..<needed {
            #expect(try Solver.solve(small, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(small, budget: needed) == ample)
        #expect(try Solver.solve(small, budget: Solver.maxBudget) == ample)
        // r03-g07-cx-pump-forgotten needs 11.
        let forgotten: Level = try Small.pumpForgotten()
        #expect(try Solver.solve(forgotten, budget: 10) == .undecided(work: 10))
        #expect(Self.kind(try Solver.solve(forgotten, budget: 11)) == "unsolvable")
    }

    @Test func risingStartIsTrivial() throws {
        // r03-g07-fx-small from its only raising setting (3, +1), (2, −1): trivial, 0 steps, unique.
        let small: Level = try F.fxSmall()
        let rising: FountainSetting = Self.terms([Self.term(3, 1), Self.term(2, -1)])
        #expect(Puzzle(level: small).isSolved(rising))
        let result: FountainSolverResult = try Solver.solve(small, start: rising)
        #expect(Self.kind(result) == "trivial")
        let w: FountainWitness? = Self.witness(result)
        #expect(w?.target == rising)
        #expect(w?.steps.isEmpty == true)
        #expect(w?.stepCount == 0)
        #expect(w?.changedSlots == 0)
        #expect(w?.raisingSettings == 1)
        #expect(w?.isUnique == true)
        #expect(w?.certificate?.solutions == [[13, 1]])
        // bf-09-twelve from its last raising setting (odometer order): trivial, not unique (3 raising settings).
        let twelve: Level = try F.twelve()
        let solutions: [[Int]] = Self.brute(twelve, start: twelve.startSetting).solutions
        #expect(solutions.count == 3)
        guard let last = solutions.last else { return }
        let other: FountainSetting = Self.setting(twelve, values: last)
        let fromOther: FountainSolverResult = try Solver.solve(twelve, start: other)
        #expect(Self.kind(fromOther) == "trivial")
        #expect(Self.witness(fromOther)?.target == other)
        #expect(Self.witness(fromOther)?.stepCount == 0)
        #expect(Self.witness(fromOther)?.raisingSettings == 3)
        #expect(Self.witness(fromOther)?.isUnique == false)
    }

    // MARK: Refusals

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        let jet: Level = try F.fixedJet()
        let levels: [Level] = [small, small, small, small, small, small, small, small, small, small, jet]
        var starts: [FountainSetting?] = [nil, nil, nil]
        starts.append(Self.terms([Self.term(1, 0)]))                                     // one term for two slots
        starts.append(Self.terms([Self.term(1, 0), Self.term(2, 0), Self.term(2, 0)]))   // three terms
        starts.append(Self.terms([]))                                                    // no terms
        starts.append(Self.terms([Self.term(1, 0), Self.term(3, 0)]))                    // amplitude at mode 3
        starts.append(Self.terms([Self.term(4, 0), Self.term(2, 0)]))                    // mode outside 1, 2, 3
        starts.append(Self.terms([Self.term(1, 3), Self.term(2, 0)]))                    // level L + 1
        starts.append(Self.terms([Self.term(1, 2), Self.term(2, -2)]))                   // Σ 4 > pump 3
        starts.append(Self.terms([Self.term(1, 1), Self.term(4, 0), Self.term(5, 0)]))   // fixed slot moved
        let budgets: [Int] = [0, -1, Solver.maxBudget + 1, 100, 100, 100, 100, 100, 100, 100, 100]
        var errors: [FountainSolverError] = [.budget(0), .budget(-1), .budget(100_000_001)]
        for _ in 3..<levels.count { errors.append(.start("board")) }
        for index in 0..<errors.count {
            let error: FountainSolverError? = Self.refusal(levels[index], start: starts[index],
                                                           budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g07.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: Self.terms([Self.term(1, 0)]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: Self.terms([Self.term(4, 0), Self.term(2, 0)]),
                             budget: Solver.maxBudget + 1) == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: Self.terms([Self.term(2, -2), Self.term(2, 1)]), budget: 1) == nil)
        #expect(Self.refusal(jet, start: jet.startSetting, budget: 100) == nil)
    }
}
