// BesselFountainReplayTests — feature R03-G07-02 T-R03G0702-009 and T-R03G0702-011 (agent C) (User Stories 3, 4 and
// 5; FR-R03G0702-010; SC-R03G0702-004 … 007; research D6, D7, D9, D14; analysis amendment A2;
// contracts/bessel-fountain-solver.md). The public checks of Bessel Fountain's solver output, the replay digest and the
// shared pipeline:
// - Certificates: every certificate of the ten R03-G07-01 fixtures (bf-03-pump and r03-g07-cx-pump unsolvable), of
//   r03-g07-cx-pump-forgotten and of r03-g07-r-wide is accepted by `verifyCertificate`, which returns the count of an
//   independent brute force over every domain index vector of the adjustable slots (terms built here, mode-major then
//   level −L … L; judged by `BesselFountainBasin.judge(...).rises` and Σ |level| ≤ pump over every slot); the listed
//   solutions equal the brute force's, and the brute force's within-pump and rising counts equal the R03-G07-01
//   `reachableCounts` and `risingCounts`. fx-small is unique (1), bf-09-twelve (3) and bf-10-rim (107) are
//   multi-solution. Two hand-worked certificates (cx-pump and cx-pump-forgotten) are accepted and equal the solver's.
//   Refused: domain sizes of another level (size), a dead end whose constraint some completion meets (notViolated,
//   also under every constraint number in place of a listed solution), a removed entry (gap), a repeated entry
//   (overlap), a listed solution that does not rise and one that rises beyond the pump (notSolved).
// - Contrast: every reported contrast is the first `BesselFountainPuzzle.moves(in:)` move from the target that the
//   puzzle accepts and whose setting does not rise, and its reason equals the judgement's; where witness steps + 1 <
//   budget and the level is not `certifiedImpossible`, the witness actions, the contrast as one action and a commit
//   give exactly `blocked(reason)`. r03-g07-r-wide solved from a rising start whose accepted neighbours all rise
//   reports `noContrast` (any witness with at least one step has a contrast: undoing its last step gives a cheaper
//   setting, which cannot rise).
// - Witness checks: `verify` is true for every witness the play can follow within the budget; false for a dropped
//   step, a target off by one level, a witness needing more steps than the budget (fx-small with budget 2) and a
//   witness on a level marked `certifiedImpossible`; and false for four steps where three suffice, though the play
//   would solve. `actions(for:)` gives the stated list.
// - Replay digest: a fixed 20-action list on r03-g07-fx-small (steps, 7 refusals, undo, redo, restart, commits) has a
//   pinned digest; it equals `FingerprintChain.digest` of the fingerprints collected here and the SHA-256 of their
//   LF-joined text; one changed action changes it.
// - Shared pipeline: `PuzzleValidator.certify` with the start and the witness steps, budget minLength 1, maxLength =
//   step count, maxBranching = the moves per board and nodeBudget 1,000,000 (amendment A2), gives `valid` with
//   shortest equal to the step count on at least 5 small levels; `pipelineParts` gives (steps, step count, work).
//
// Pinning rule (tasks.md, Fixtures): a pinned value "RECORD" prints the computed digest and records an issue; the lead
// pins the value after two host runs agree.
//
// Levels defined here (hand-worked from the R 8 table rows D₈(1) = 1,024, 1,001, …; D₈(2) = 1,024, 906, …):
// - r03-g07-cx-pump-forgotten (research D14): amplitude slots of modes 1 and 2, L 2, pump 2; crowns (0, 2,944 … 3,200)
//   and (1, 2,844 … 2,972). h(0) = 1,024 (a + b) needs a + b = 3 and h(1) = 1,001 a + 906 b in the window holds only
//   for (a, b) = (2, 1) (2,908; (1, 2) gives 2,813): it rises but draws 3 > 2, so the level is unsolvable.
// - r03-g07-r-wide: two amplitude slots of mode 1, L 2, pump 4; crown (0, 1,024 … 4,096): rises exactly when
//   a + b ∈ 1 … 4, 4 + 3 + 2 + 1 = 10 settings, all within the pump. From (2, 1) the accepted moves (slot 0 −1,
//   slot 1 ±1; slot 0 +1 is refused by ±L) reach a + b = 2, 4 and 2: all rise, so `noContrast`.
// Explicit types, plain loops; no closure literals inside expectations.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainReplayTests {
    typealias Action = BesselFountainAction
    typealias Play = BesselFountainPlay
    typealias Level = BesselFountainLevel
    typealias Puzzle = BesselFountainPuzzle
    typealias Basin = BesselFountainBasin
    typealias Replay = BesselFountainReplay
    typealias Solver = BesselFountainSolver
    typealias LT = BesselFountainLevelTests
    typealias CX = FountainCounterexampleFixture
    typealias PF = FountainPlayFixture

    /// The pinned digest of ``script()`` on r03-g07-fx-small. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs (T-R03G0702-011); the simulators must reproduce it.
    static let pinnedDigest: String = "cb7a784f2cf7dbb494fb583acbf5ee0196921480d2b53d9adee8270cda4d8e09"

    /// The largest setting space the brute force walks: 4,096.
    static let bruteForceLimit: Int = 4_096

    // MARK: - Levels

    /// r03-g07-cx-pump-forgotten (research D14): unsolvable, because its only rising setting draws 3 from a pump of 2.
    static func pumpForgotten() throws -> Level {
        try Level(id: "r03-g07-cx-pump-forgotten", rings: 8, limit: 2, pump: 2,
                  slots: [PF.slot(.amplitude, [1], 1, 0), PF.slot(.amplitude, [2], 2, 0)],
                  crowns: [PF.crown(0, 2_944, 3_200), PF.crown(1, 2_844, 2_972)], lids: [], budget: 6)
    }

    /// r03-g07-r-wide: two amplitude slots of mode 1 (L 2, pump 4) under one wide crown (0, 1,024 … 4,096); 10 of 25
    /// settings rise (a + b in 1 … 4).
    static func wide() throws -> Level {
        try Level(id: "r03-g07-r-wide", rings: 8, limit: 2, pump: 4,
                  slots: [PF.slot(.amplitude, [1], 1, 0), PF.slot(.amplitude, [1], 1, 0)],
                  crowns: [PF.crown(0, 1_024, 4_096)], lids: [], budget: 8)
    }

    /// The solvable levels: the R03-G07-01 fixtures but bf-03-pump, plus r03-g07-r-wide.
    static func solvableLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try LT.fixtures() where !level.certifiedImpossible { result.append(level) }
        result.append(try wide())
        return result
    }

    /// The unsolvable levels: bf-03-pump, r03-g07-cx-pump (both `certifiedImpossible`) and r03-g07-cx-pump-forgotten.
    static func unsolvableLevels() throws -> [Level] {
        var result: [Level] = []
        result.append(try LT.pumped())
        result.append(try CX.second())
        result.append(try pumpForgotten())
        return result
    }

    // MARK: - Helpers

    /// The brute force of a level: the rising settings within the pump (count, index vectors in odometer order and
    /// the fewest steps to one of them), the settings within the pump, and the rising settings ignoring the pump.
    struct Brute {
        let count: Int
        let solutions: [[Int]]
        let fewestSteps: Int?
        let withinPump: Int
        let risingAnyPump: Int
    }

    /// The adjustable slots of `level`, recomputed from the slot kinds.
    static func adjustable(_ level: Level) -> [Int] {
        var result: [Int] = []
        for index in 0..<level.slots.count where level.slots[index].kind != .fixed { result.append(index) }
        return result
    }

    /// The domain of every adjustable slot, built here: mode-major in list order, then level −L … L.
    static func domains(_ level: Level) -> [[DrumTerm]] {
        var result: [[DrumTerm]] = []
        for slot in adjustable(level) {
            var terms: [DrumTerm] = []
            for mode in level.slots[slot].modes {
                for value in -level.limit...level.limit { terms.append(DrumTerm(mode: mode, level: value)) }
            }
            result.append(terms)
        }
        return result
    }

    /// The steps from `from` to `to` on `slot`: the ring distance of the modes on the allowed list plus |Δlevel|.
    static func slotSteps(_ level: Level, slot: Int, from: DrumTerm, to: DrumTerm) -> Int {
        let modes: [Int] = level.slots[slot].modes
        let first: Int = modes.firstIndex(of: from.mode) ?? 0
        let second: Int = modes.firstIndex(of: to.mode) ?? 0
        let forward: Int = abs(second - first)
        return min(forward, modes.count - forward) + abs(to.level - from.level)
    }

    /// The independent brute force over every domain index vector in odometer order (last slot fastest); nil above
    /// 4,096 settings. A setting rises when `judge(...).rises`; it is within the pump when Σ |level| over every slot,
    /// fixed slots included, is at most the pump.
    static func bruteForce(_ level: Level) -> Brute? {
        let slots: [Int] = adjustable(level)
        let terms: [[DrumTerm]] = domains(level)
        var total: Int = 1
        for domain in terms {
            total *= domain.count
            if total > bruteForceLimit { return nil }
        }
        let start: FountainSetting = level.startSetting
        var values: [Int] = Array(repeating: 0, count: slots.count)
        var count: Int = 0
        var solutions: [[Int]] = []
        var fewest: Int? = nil
        var within: Int = 0
        var risingAny: Int = 0
        for _ in 0..<total {
            var setting: FountainSetting = start
            for position in 0..<slots.count { setting.slots[slots[position]] = terms[position][values[position]] }
            var drawn: Int = 0
            for term in setting.slots { drawn += abs(term.level) }
            let rises: Bool = Basin.judge(level, setting: setting).rises
            if drawn <= level.pump { within += 1 }
            if rises { risingAny += 1 }
            if rises && drawn <= level.pump {
                count += 1
                solutions.append(values)
                var steps: Int = 0
                for slot in slots {
                    steps += slotSteps(level, slot: slot, from: start.slots[slot], to: setting.slots[slot])
                }
                if let best = fewest, best <= steps {} else { fewest = steps }
            }
            var position: Int = slots.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < terms[position].count { break }
                values[position] = 0
                position -= 1
            }
        }
        return Brute(count: count, solutions: solutions, fewestSteps: fewest, withinPump: within,
                     risingAnyPump: risingAny)
    }

    /// The solver's witness and certificate of `level` from `start`: the witness of a solved or trivial result (nil
    /// otherwise) and the certificate of the witness or of an unsolvable result (nil when undecided or not kept).
    static func outcome(_ level: Level, start: FountainSetting? = nil) throws
        -> (witness: FountainWitness?, certificate: ProductRefutation?) {
        switch try Solver.solve(level, start: start) {
        case .solved(let found), .trivial(let found):
            return (witness: found, certificate: found.certificate)
        case .unsolvable(_, let certificate):
            return (witness: nil, certificate: certificate)
        case .undecided:
            return (witness: nil, certificate: nil)
        }
    }

    /// The solver's witness of `level` (solved or trivial), or nil.
    static func witness(_ level: Level) throws -> FountainWitness? {
        try outcome(level).witness
    }

    /// The certificate the solver gives for `level`, or nil.
    static func certificate(_ level: Level) throws -> ProductRefutation? {
        try outcome(level).certificate
    }

    /// `witness` with its target and steps replaced, every other field kept.
    static func rebuilt(_ witness: FountainWitness, target: FountainSetting, steps: [FountainMove]) -> FountainWitness {
        FountainWitness(target: target, steps: steps, changedSlots: witness.changedSlots,
                        raisingSettings: witness.raisingSettings, work: witness.work, contrast: witness.contrast,
                        certificate: witness.certificate)
    }

    /// The refusal of `certificate` for `level`, or nil when it is accepted.
    static func refusal(_ level: Level, _ certificate: ProductRefutation) -> RefutationError? {
        do {
            _ = try Replay.verifyCertificate(level, certificate)
            return nil
        } catch {
            return error
        }
    }

    /// Every full setting that starts with `prefix`, in odometer order over the remaining domains.
    static func expanded(_ prefix: [Int], sizes: [Int]) -> [[Int]] {
        var tail: [Int] = Array(repeating: 0, count: sizes.count - prefix.count)
        var result: [[Int]] = []
        while true {
            result.append(prefix + tail)
            var position: Int = tail.count - 1
            while position >= 0 {
                tail[position] += 1
                if tail[position] < sizes[prefix.count + position] { break }
                tail[position] = 0
                position -= 1
            }
            if position < 0 { return result }
        }
    }

    /// The play action of a puzzle move at `tick`, with its canonical control.
    static func action(_ move: FountainMove, tick: Int) -> Action {
        .step(slot: move.slot, dial: move.dial, direction: move.direction,
              control: Action.controlID(slot: move.slot, dial: move.dial), tick: tick)
    }

    /// A move of `dial` of `slot` by `direction`.
    static func move(_ slot: Int, _ dial: FountainDial, _ direction: Int) -> FountainMove {
        FountainMove(slot: slot, dial: dial, direction: direction)
    }

    /// The judgement's reason for a setting of `level` (nil when it rises), as a function value.
    static func reasonOf(_ level: Level) -> (FountainSetting) -> FountainReason? {
        let judgedLevel: Level = level
        return { setting in Basin.judge(judgedLevel, setting: setting).reason }
    }

    /// The number of constraints of `level`, counted here: crowns + lids + 1 (the pump).
    static func constraints(_ level: Level) -> Int {
        level.crowns.count + level.lids.count + 1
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
    /// and h(4) = −730. a = 1: only b = 1 passes crown 0, and h(4) = 321.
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

    // MARK: - Certificates (T-R03G0702-009)

    @Test func bruteForceAgreesWithTheLevelFixtures() throws {
        let levels: [Level] = try LT.fixtures()
        #expect(levels.count == LT.reachableCounts.count)
        for index in 0..<levels.count {
            let level: Level = levels[index]
            guard let brute = Self.bruteForce(level) else {
                Issue.record("\(level.id): more than 4,096 settings")
                continue
            }
            #expect(brute.withinPump == LT.reachableCounts[index], "\(level.id): settings within the pump")
            #expect(brute.count == LT.risingCounts[index], "\(level.id): rising settings")
        }
        let wide: Brute? = Self.bruteForce(try Self.wide())
        #expect(wide?.count == 10)
        #expect(wide?.withinPump == 25)
        let forgotten: Brute? = Self.bruteForce(try Self.pumpForgotten())
        #expect(forgotten?.count == 0)
        #expect(forgotten?.risingAnyPump == 1, "one rising setting, beyond the pump")
        #expect(forgotten?.withinPump == 13)
    }

    @Test func certificatesProveTheBruteForceCount() throws {
        var checked: Int = 0
        var unique: Int = 0
        var multiple: Int = 0
        for level in try Self.solvableLevels() {
            guard let expected = Self.bruteForce(level) else {
                Issue.record("\(level.id): more than 4,096 settings")
                continue
            }
            let found: (witness: FountainWitness?, certificate: ProductRefutation?) = try Self.outcome(level)
            guard let certificate = found.certificate else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == expected.count, "\(level.id): proven count")
            #expect(certificate.solutions == expected.solutions, "\(level.id): listed solutions")
            #expect(certificate.domainSizes == Replay.domainSizes(level), "\(level.id): domain sizes")
            if let witness = found.witness {
                #expect(witness.raisingSettings == expected.count, "\(level.id): raising settings")
                #expect(witness.isUnique == (expected.count == 1), "\(level.id): uniqueness flag")
                #expect(witness.stepCount == expected.fewestSteps, "\(level.id): fewest steps")
            } else {
                Issue.record("\(level.id): solvable")
            }
            if proven == 1 { unique += 1 }
            if proven >= 2 { multiple += 1 }
            checked += 1
        }
        #expect(checked >= 10)
        #expect(unique >= 7)
        #expect(multiple >= 3)
    }

    @Test func unsolvableLevelsAreProvenUnsolvable() throws {
        for level in try Self.unsolvableLevels() {
            #expect(Self.bruteForce(level)?.count == 0, "\(level.id): no rising setting within the pump")
            switch try Solver.solve(level) {
            case .unsolvable(_, let kept):
                guard let certificate = kept else {
                    Issue.record("\(level.id): no certificate kept")
                    continue
                }
                let proven: Int = try Replay.verifyCertificate(level, certificate)
                #expect(proven == 0, "\(level.id)")
                #expect(certificate.solutions.isEmpty, "\(level.id)")
                #expect(certificate.domainSizes == [5, 5], "\(level.id): two amplitude slots, L 2")
            default:
                Issue.record("\(level.id) must be unsolvable")
            }
        }
        // cx-pump-forgotten: (+2, +1) rises, but draws 3 from a pump of 2.
        let forgotten: Level = try Self.pumpForgotten()
        let over: FountainSetting = PF.setting([PF.term(1, 2), PF.term(2, 1)])
        let judgement: FountainJudgement = Basin.judge(forgotten, setting: over)
        #expect(judgement.rises)
        #expect(judgement.heights[0] == 3_072)
        #expect(judgement.heights[1] == 2_908)
        #expect(judgement.pumpUsed == 3)
        let full: [DrumTerm?] = Basin.assigned(forgotten, prefix: [4, 3])
        #expect(Basin.firstViolation(forgotten, assigned: full)?.constraint == 2, "the pump")
    }

    @Test func uniqueAndMultiSolutionLevelsAreProven() throws {
        let cases: [(Level, Int)] = [(try LT.fxSmall(), 1), (try LT.twelve(), 3), (try LT.rim(), 107)]
        for (level, count) in cases {
            #expect(Self.bruteForce(level)?.count == count, "\(level.id): brute force")
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == count, "\(level.id)")
            #expect(certificate.solutions.count == count, "\(level.id): listed solutions")
        }
        // fx-small: slot 0 at (3, +1) is index 2 · 5 + 3 = 13; slot 1 at −1 is index 1.
        let small: ProductRefutation? = try Self.certificate(try LT.fxSmall())
        let expected: [[Int]] = [[13, 1]]
        #expect(small?.solutions == expected)
    }

    @Test func handWrittenCertificatesAreAcceptedAndEqualTheSolvers() throws {
        let cases: [(Level, ProductRefutation)] = [
            (try Self.pumpForgotten(), Self.pumpForgottenCertificate()), (try CX.second(), Self.pumpCertificate()),
        ]
        for (level, certificate) in cases {
            #expect(Self.refusal(level, certificate) == nil, "\(level.id): accepted")
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == 0, "\(level.id): proven count")
            #expect(try Self.certificate(level) == certificate, "\(level.id): the solver's certificate")
        }
    }

    @Test func domainSizesAreComputedFromTheLevel() throws {
        #expect(Replay.domainSizes(try LT.fxSmall()) == [15, 5])
        #expect(Replay.domainSizes(try LT.fixedJet()) == [7, 14])
        #expect(Replay.domainSizes(try LT.rim()) == [5, 10, 5, 10])
        #expect(Replay.domainSizes(try Self.pumpForgotten()) == [5, 5])
        for level in try LT.fixtures() {
            let terms: [[DrumTerm]] = Self.domains(level)
            var sizes: [Int] = []
            for domain in terms { sizes.append(domain.count) }
            #expect(Replay.domainSizes(level) == sizes, "\(level.id)")
        }
    }

    @Test func wrongDomainSizesAreRefused() throws {
        let error: RefutationError? = Self.refusal(try LT.fxSmall(), Self.pumpForgottenCertificate())
        if case .size = error {} else { Issue.record("expected a size refusal, got \(String(describing: error))") }
        #expect(error?.reasonCode == "vc.refutation.size")
        let entries: [RefutationEntry] = Self.pumpForgottenCertificate().entries
        let short: ProductRefutation = ProductRefutation(domainSizes: [5], entries: entries)
        let forgotten: Level = try Self.pumpForgotten()
        if case .size = Self.refusal(forgotten, short) {} else { Issue.record("expected a size refusal") }
        let swapped: ProductRefutation = ProductRefutation(domainSizes: [5, 15], entries: [.deadEnd(prefix: [],
                                                                                                    constraint: 0)])
        if case .size = Self.refusal(try LT.fxSmall(), swapped) {} else { Issue.record("expected a size refusal") }
    }

    @Test func deadEndWhoseConstraintSomeCompletionMeetsIsRefused() throws {
        let level: Level = try Self.pumpForgotten()
        // Prefix [3] (a = +1): crown 0 can still be met (b = +2 gives 3,072).
        var entries: [RefutationEntry] = Self.pumpForgottenCertificate().entries
        entries[3] = .deadEnd(prefix: [3], constraint: 0)
        let met: ProductRefutation = ProductRefutation(domainSizes: [5, 5], entries: entries)
        let error: RefutationError? = Self.refusal(level, met)
        #expect(error == RefutationError.notViolated(entry: 3))
        #expect(error?.reasonCode == "vc.refutation.notViolated")
        // (+2, +1) passes both crowns, so only the pump (constraint 2) is violated there; numbers outside never are.
        for constraint in [0, 1, -1, 3] {
            var tampered: [RefutationEntry] = Self.pumpForgottenCertificate().entries
            tampered[7] = .deadEnd(prefix: [4, 3], constraint: constraint)
            let certificate: ProductRefutation = ProductRefutation(domainSizes: [5, 5], entries: tampered)
            #expect(Self.refusal(level, certificate) == RefutationError.notViolated(entry: 7),
                    "constraint \(constraint)")
        }
        // The root: every crown can still be met by some completion.
        let root: ProductRefutation = ProductRefutation(domainSizes: [5, 5], entries: [.deadEnd(prefix: [],
                                                                                              constraint: 0)])
        #expect(Self.refusal(level, root) == RefutationError.notViolated(entry: 0))
    }

    @Test func deadEndHidingASolutionIsRefused() throws {
        for level in [try LT.fxSmall(), try Self.wide()] {
            guard let certificate = try Self.certificate(level) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            var index: Int = -1
            var setting: [Int] = []
            for (position, entry) in certificate.entries.enumerated() {
                if case .solution(let found) = entry {
                    index = position
                    setting = found
                    break
                }
            }
            #expect(index >= 0, "\(level.id): a listed solution")
            if index < 0 { continue }
            for constraint in 0...Self.constraints(level) {
                var entries: [RefutationEntry] = certificate.entries
                entries[index] = .deadEnd(prefix: setting, constraint: constraint)
                let tampered: ProductRefutation = ProductRefutation(domainSizes: certificate.domainSizes,
                                                                    entries: entries)
                #expect(Self.refusal(level, tampered) == RefutationError.notViolated(entry: index),
                        "\(level.id): constraint \(constraint)")
            }
        }
    }

    @Test func gapIsRefused() throws {
        var entries: [RefutationEntry] = Self.pumpForgottenCertificate().entries
        entries.remove(at: 1)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [5, 5], entries: entries)
        let error: RefutationError? = Self.refusal(try Self.pumpForgotten(), tampered)
        #expect(error == RefutationError.gap(entry: 1))
        #expect(error?.reasonCode == "vc.refutation.gap")
        let small: Level = try LT.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no fx-small certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.remove(at: 1)
        let solverError: RefutationError? = Self.refusal(
            small, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.gap(entry: 1))
    }

    @Test func overlapIsRefused() throws {
        var entries: [RefutationEntry] = Self.pumpForgottenCertificate().entries
        entries.insert(entries[1], at: 2)
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [5, 5], entries: entries)
        let error: RefutationError? = Self.refusal(try Self.pumpForgotten(), tampered)
        #expect(error == RefutationError.overlap(entry: 2))
        #expect(error?.reasonCode == "vc.refutation.overlap")
        let small: Level = try LT.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no fx-small certificate")
            return
        }
        #expect(certificate.entries.count >= 3)
        if certificate.entries.count < 3 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.insert(solverEntries[1], at: 2)
        let solverError: RefutationError? = Self.refusal(
            small, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.overlap(entry: 2))
    }

    @Test func listedSolutionThatDoesNotRiseIsRefused() throws {
        // cx-pump-forgotten: (+2, −2) listed as a solution (ring 0 reads 0).
        var entries: [RefutationEntry] = Self.pumpForgottenCertificate().entries
        entries[4] = .solution([4, 0])
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [5, 5], entries: entries)
        let error: RefutationError? = Self.refusal(try Self.pumpForgotten(), tampered)
        #expect(error == RefutationError.notSolved(entry: 4))
        #expect(error?.reasonCode == "vc.refutation.notSolved")
        // fx-small: the solver's first dead end expanded into listed settings, none of which rises.
        let small: Level = try LT.fxSmall()
        guard let certificate = try Self.certificate(small) else {
            Issue.record("no fx-small certificate")
            return
        }
        var index: Int = -1
        var prefix: [Int] = []
        for (position, entry) in certificate.entries.enumerated() {
            if case .deadEnd(let found, _) = entry {
                index = position
                prefix = found
                break
            }
        }
        #expect(index >= 0)
        if index < 0 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries.remove(at: index)
        var insert: Int = index
        for setting in Self.expanded(prefix, sizes: certificate.domainSizes) {
            solverEntries.insert(.solution(setting), at: insert)
            insert += 1
        }
        let solverError: RefutationError? = Self.refusal(
            small, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.notSolved(entry: index))
    }

    @Test func listedSolutionBeyondThePumpIsRefused() throws {
        // cx-pump-forgotten: (+2, +1) rises (judged by crowns and lids alone) but draws 3 from a pump of 2.
        let level: Level = try Self.pumpForgotten()
        var entries: [RefutationEntry] = Self.pumpForgottenCertificate().entries
        entries[7] = .solution([4, 3])
        let tampered: ProductRefutation = ProductRefutation(domainSizes: [5, 5], entries: entries)
        #expect(Self.refusal(level, tampered) == RefutationError.notSolved(entry: 7))
        // The same tamper on the solver's own certificate, wherever it lists (+2, +1).
        guard let certificate = try Self.certificate(level) else {
            Issue.record("cx-pump-forgotten: no certificate")
            return
        }
        var index: Int = -1
        for (position, entry) in certificate.entries.enumerated() {
            if case .deadEnd(let found, _) = entry, found == [4, 3] { index = position }
        }
        #expect(index >= 0, "the solver's certificate names (+2, +1) as its own dead end")
        if index < 0 { return }
        var solverEntries: [RefutationEntry] = certificate.entries
        solverEntries[index] = .solution([4, 3])
        let solverError: RefutationError? = Self.refusal(
            level, ProductRefutation(domainSizes: certificate.domainSizes, entries: solverEntries))
        #expect(solverError == RefutationError.notSolved(entry: index))
    }

    // MARK: - Contrast (T-R03G0702-009)

    @Test func contrastIsTheFirstFailingStepWithTheJudgesReason() throws {
        var contrasts: Int = 0
        var blocked: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): solvable")
                continue
            }
            guard let contrast = found.contrast else {
                Issue.record("\(level.id): a witness with steps always has a contrast")
                continue
            }
            let puzzle: Puzzle = Puzzle(level: level)
            let listed: [FountainMove] = puzzle.moves(in: found.target)
            #expect(listed.contains(contrast.move), "\(level.id): the contrast is a listed move")
            var firstFailing: FountainMove? = nil
            for move in listed {
                guard let next = puzzle.apply(move, to: found.target) else { continue }
                if !puzzle.isSolved(next) {
                    firstFailing = move
                    break
                }
            }
            #expect(firstFailing == contrast.move, "\(level.id): first failing move")
            guard let moved = puzzle.apply(contrast.move, to: found.target) else {
                Issue.record("\(level.id): the contrast is accepted by apply")
                continue
            }
            #expect(!puzzle.isSolved(moved), "\(level.id): the contrast does not rise")
            let judged: FountainReason? = Basin.judge(level, setting: moved).reason
            #expect(judged == contrast.reason, "\(level.id): reason of the judgement")
            contrasts += 1

            var actions: [Action] = Replay.actions(for: found)
            actions.removeLast()
            let n: Int = actions.count
            actions.append(Self.action(contrast.move, tick: n + 1))
            actions.append(.commit(control: "commit", tick: n + 2))
            var play: Play = Play(level: level)
            var refused: Int = 0
            for action in actions {
                if case .failure = play.apply(action) { refused += 1 }
            }
            if found.stepCount + 1 < level.budget && !level.certifiedImpossible {
                #expect(refused == 0, "\(level.id): every action accepted")
                #expect(play.state.status == .blocked(contrast.reason), "\(level.id): blocked by the contrast")
                blocked += 1
            } else {
                // bf-05-single (budget 1): the contrast step is refused for the budget.
                #expect(refused > 0 || play.state.status != .solved, "\(level.id): the contrast never rises")
            }
        }
        #expect(contrasts >= 10)
        #expect(blocked >= 8)
    }

    @Test func risingStartWithRisingNeighboursHasNoContrast() throws {
        let level: Level = try Self.wide()
        let start: FountainSetting = PF.setting([PF.term(1, 2), PF.term(1, 1)])
        let result: FountainSolverResult = try Solver.solve(level, start: start)
        guard case .trivial(let found) = result else {
            Issue.record("a rising start gives a trivial witness, got \(result)")
            return
        }
        #expect(found.stepCount == 0)
        #expect(found.steps.isEmpty)
        #expect(found.target == start)
        #expect(found.contrast == nil, "noContrast")
        // Slot 0 +1 is refused (level 3 beyond L 2); the other three reach a + b = 2, 4 and 2, which all rise.
        let puzzle: Puzzle = Puzzle(level: level)
        var accepted: Int = 0
        for move in puzzle.moves(in: start) {
            guard let next = puzzle.apply(move, to: start) else { continue }
            #expect(puzzle.isSolved(next), "move \(move) still rises")
            accepted += 1
        }
        #expect(accepted == 3)
        let shared: (move: FountainMove, reason: FountainReason)? = PuzzleContrast.first(puzzle, from: start,
                                                                                         reason: Self.reasonOf(level))
        #expect(shared == nil, "the shared contrast agrees")
        if let certificate = found.certificate {
            let proven: Int = try Replay.verifyCertificate(level, certificate)
            #expect(proven == 10)
        } else {
            Issue.record("r03-g07-r-wide: certificate kept")
        }
    }

    // MARK: - Witness checks (T-R03G0702-009)

    @Test func everyWitnessVerifies() throws {
        var verified: Int = 0
        var levels: [Level] = try Self.solvableLevels()
        levels.append(try CX.first())
        levels.append(try CX.third())
        for level in levels {
            guard let found = try Self.witness(level) else {
                Issue.record("\(level.id): solvable")
                continue
            }
            let expected: Bool = found.stepCount <= level.budget && !level.certifiedImpossible
            #expect(Replay.verify(level, witness: found) == expected, "\(level.id): verify")
            if expected { verified += 1 }
            #expect(found.stepCount == found.steps.count, "\(level.id): step count")
            let reached: FountainSetting? = PuzzleReplay.replayed(Puzzle(level: level), moves: found.steps,
                                                                  from: level.startSetting)
            #expect(reached == found.target, "\(level.id): the steps reach the target")
        }
        #expect(verified >= 12)
    }

    @Test func tamperedWitnessesDoNotVerify() throws {
        var tampered: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level), !found.steps.isEmpty,
                  Replay.verify(level, witness: found) else { continue }
            var dropped: [FountainMove] = found.steps
            dropped.removeLast()
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: found.target, steps: dropped)),
                    "\(level.id): one step dropped")
            let first: Int = Self.adjustable(level)[0]
            var target: FountainSetting = found.target
            let term: DrumTerm = target.slots[first]
            let shifted: Int = term.level + 1 <= level.limit ? term.level + 1 : term.level - 1
            target.slots[first] = DrumTerm(mode: term.mode, level: shifted)
            #expect(!Replay.verify(level, witness: Self.rebuilt(found, target: target, steps: found.steps)),
                    "\(level.id): target off by one level")
            tampered += 1
        }
        #expect(tampered >= 9)
    }

    @Test func witnessBeyondTheBudgetDoesNotVerify() throws {
        // fx-small needs 3 steps; with a budget of 2 the play refuses the third.
        let tight: Level = try PF.small(id: "r03-g07-r-tight", budget: 2)
        guard let found = try Self.witness(tight) else {
            Issue.record("r03-g07-r-tight is solvable")
            return
        }
        #expect(found.stepCount == 3)
        #expect(found.stepCount > tight.budget)
        #expect(!Replay.verify(tight, witness: found))
        let reached: FountainSetting? = PuzzleReplay.replayed(Puzzle(level: tight), moves: found.steps,
                                                              from: tight.startSetting)
        #expect(reached == found.target, "the puzzle contract has no budget")
        var play: Play = Play(level: tight)
        var reasons: [FountainRejectReason] = []
        for action in Replay.actions(for: found) {
            if case .failure(let rejection) = play.apply(action) { reasons.append(rejection.reason) }
        }
        let expectedReasons: [FountainRejectReason] = [.budgetExhausted]
        #expect(reasons == expectedReasons)
        #expect(play.state.status == .failed(.noMovesLeft))
        let roomy: Level = try PF.small(id: "r03-g07-r-tight", budget: 3)
        #expect(Replay.verify(roomy, witness: found))
    }

    @Test func impossibleMarkedLevelDoesNotVerify() throws {
        let small: Level = try LT.fxSmall()
        guard let found = try Self.witness(small) else {
            Issue.record("fx-small is solvable")
            return
        }
        #expect(Replay.verify(small, witness: found))
        let marked: Level = try PF.small(id: "r03-g07-r-marked", impossible: true)
        #expect(!Replay.verify(marked, witness: found))
        var play: Play = Play(level: marked)
        for action in Replay.actions(for: found) { _ = play.apply(action) }
        #expect(play.state.status == .failed(.impossible))
    }

    @Test func actionListIsAsStated() throws {
        let level: Level = try LT.fxSmall()
        let target: FountainSetting = PF.setting([PF.term(3, 1), PF.term(2, -1)])
        let steps: [FountainMove] = [Self.move(0, .mode, -1), Self.move(0, .level, 1), Self.move(1, .level, -1)]
        let short: FountainWitness = FountainWitness(target: target, steps: steps, changedSlots: 2,
                                                     raisingSettings: 1, work: 1, contrast: nil, certificate: nil)
        let expected: [Action] = [
            .step(slot: 0, dial: .mode, direction: -1, control: "slot.0.mode", tick: 1),
            .step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 2),
            .step(slot: 1, dial: .level, direction: -1, control: "slot.1.level", tick: 3),
            .commit(control: "commit", tick: 4),
        ]
        #expect(Replay.actions(for: short) == expected)
        #expect(Replay.verify(level, witness: short), "mode 1 back to 3 in one wrapping step")
        // Four steps (mode 1 → 2 → 3 forward) where three suffice: refused by the count check, though the play solves.
        let forward: [FountainMove] = [Self.move(0, .mode, 1), Self.move(0, .mode, 1), Self.move(0, .level, 1),
                                       Self.move(1, .level, -1)]
        let long: FountainWitness = FountainWitness(target: target, steps: forward, changedSlots: 2,
                                                    raisingSettings: 1, work: 1, contrast: nil, certificate: nil)
        #expect(long.stepCount == 4)
        #expect(!Replay.verify(level, witness: long))
        var play: Play = Play(level: level)
        for action in Replay.actions(for: long) { _ = play.apply(action) }
        #expect(play.state.status == .solved)
        // No steps: only a commit, of a start that does not rise.
        let none: FountainWitness = FountainWitness(target: level.startSetting, steps: [], changedSlots: 0,
                                                    raisingSettings: 1, work: 1, contrast: nil, certificate: nil)
        let commitOnly: [Action] = [.commit(control: "commit", tick: 1)]
        #expect(Replay.actions(for: none) == commitOnly)
        #expect(!Replay.verify(level, witness: none))
        // A target outside the boards (level 3 beyond L 2) has no step count.
        let beyond: FountainSetting = PF.setting([PF.term(3, 3), PF.term(2, -1)])
        let offBoard: FountainWitness = FountainWitness(target: beyond, steps: steps, changedSlots: 2,
                                                        raisingSettings: 1, work: 1, contrast: nil, certificate: nil)
        #expect(!Replay.verify(level, witness: offBoard))
    }

    // MARK: - Replay digest (T-R03G0702-011)

    /// The fixed 20 actions on r03-g07-fx-small (R 8, L 2, pump 3, budget 6; slot 0 full over modes 1, 2, 3 at (1, 0),
    /// slot 1 amplitude mode 2 at 0; only (3, +1), (2, −1) rises). Comments give slot 0's term, slot 1's level and the
    /// moves spent; 7 are refused.
    static func script() -> [Action] {
        var s: [Action] = []
        s.append(.step(slot: 0, dial: .mode, direction: -1, control: "slot.0.mode", tick: 1))   // (3, 0), 0; 1 move
        s.append(.step(slot: 1, dial: .mode, direction: 1, control: "slot.1.mode", tick: 2))    // refused: modeLocked
        s.append(.step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 2))  // (3, 1), 0; 2
        s.append(.step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 3))  // (3, 2), 0; 3
        s.append(.step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 4))  // refused: levelLimit
        s.append(.commit(control: "commit", tick: 4))                                           // blocked, crown 0
        s.append(.step(slot: 1, dial: .level, direction: -1, control: "slot.1.level", tick: 3)) // refused: staleTick
        s.append(.step(slot: 1, dial: .level, direction: -1, control: "slot.1.mode", tick: 5))  // refused: control
        s.append(.undo(control: "undo", tick: 5))                                               // (3, 2), 0; playing
        s.append(.redo(control: "redo", tick: 6))                                               // blocked again
        s.append(.step(slot: 0, dial: .level, direction: -1, control: "slot.0.level", tick: 7)) // (3, 1), 0; 4
        s.append(.step(slot: 1, dial: .level, direction: -1, control: "slot.1.level", tick: 8)) // (3, 1), −1; 5, rises
        s.append(.step(slot: 1, dial: .level, direction: 2, control: "slot.1.level", tick: 8))  // refused: direction
        s.append(.restart(control: "restart", tick: 9))                                         // the start, 0 moves
        s.append(.undo(control: "undo", tick: 10))                                              // (3, 1), −1; 5
        s.append(.commit(control: "commit", tick: 11))                                          // solved
        s.append(.step(slot: 0, dial: .level, direction: 1, control: "slot.0.level", tick: 12)) // refused: levelEnded
        s.append(.undo(control: "undo", tick: 12))                                              // (3, 1), −1; playing
        s.append(.redo(control: "redo", tick: 13))                                              // solved again
        s.append(.commit(control: "commit", tick: 14))                                          // refused: levelEnded
        return s
    }

    /// The fingerprints of a fresh play of `level`, then after each action, collected here.
    static func fingerprints(_ level: Level, actions: [Action]) -> [String] {
        var play: Play = Play(level: level)
        var lines: [String] = [play.state.fingerprint]
        for action in actions {
            _ = play.apply(action)
            lines.append(play.state.fingerprint)
        }
        return lines
    }

    @Test func scriptMixesStepsRefusalsUndoRedoRestartAndCommits() throws {
        let level: Level = try CX.small()
        let actions: [Action] = Self.script()
        #expect(actions.count == 20)
        let solvedSetting: FountainSetting = PF.setting([PF.term(3, 1), PF.term(2, -1)])
        var play: Play = Play(level: level)
        var refused: [Int] = []
        var reasons: [FountainRejectReason] = []
        for index in 0..<actions.count {
            if case .failure(let rejection) = play.apply(actions[index]) {
                refused.append(index)
                reasons.append(rejection.reason)
            }
            if index == 5 {
                #expect(play.state.status == .blocked(.crownUnmet(ring: 0)), "the first commit blocks at the jet")
                #expect(play.state.setting == PF.setting([PF.term(3, 2), PF.term(2, 0)]))
                #expect(play.state.movesSpent == 3)
            }
            if index == 11 {
                #expect(play.state.setting == solvedSetting)
                #expect(play.state.status == .playing, "a step that raises the fountain keeps playing")
            }
            if index == 13 {
                #expect(play.state.setting == level.startSetting, "restart returns to the start")
                #expect(play.state.movesSpent == 0)
            }
            if index == 15 {
                #expect(play.state.status == .solved, "the second commit raises the fountain")
            }
        }
        let expectedRefused: [Int] = [1, 4, 6, 7, 12, 16, 19]
        #expect(refused == expectedRefused)
        let expectedReasons: [FountainRejectReason] = [.modeLocked, .levelLimit, .staleTick, .unknownControl,
                                                       .badDirection, .levelEnded, .levelEnded]
        #expect(reasons == expectedReasons)
        #expect(play.state.setting == solvedSetting)
        #expect(play.state.movesSpent == 5)
        #expect(play.state.status == .solved)
    }

    @Test func digestMatchesPinnedValue() throws {
        let level: Level = try CX.small()
        let hash: String = Replay.digest(level, actions: Self.script())
        if Self.pinnedDigest == "RECORD" {
            print("BesselFountainReplayTests pin digest: \(hash)")
            Issue.record("replay digest not pinned yet: \(hash)")
        } else {
            #expect(hash == Self.pinnedDigest, "pinned replay digest")
        }
    }

    @Test func digestEqualsTheChainOfCollectedFingerprints() throws {
        let level: Level = try CX.small()
        let actions: [Action] = Self.script()
        let value: String = Replay.digest(level, actions: actions)
        let lines: [String] = Self.fingerprints(level, actions: actions)
        #expect(lines.count == 21)
        #expect(value == FingerprintChain.digest(lines))
        var chain: FingerprintChain = FingerprintChain()
        var text: String = ""
        for line in lines {
            #expect(line.count == 64)
            chain.append(line)
            text += line + "\n"
        }
        #expect(value == chain.digest)
        #expect(value == StableHash.sha256Hex(Array(text.utf8)))
        #expect(value.count == 64)
        // A refused action repeats the line before it (the fingerprint excludes the last tick).
        #expect(lines[2] == lines[1], "refused mode step of an amplitude slot")
        #expect(lines[7] == lines[6], "refused stale step")
        let empty: String = Replay.digest(level, actions: [])
        let emptyExpected: String = StableHash.sha256Hex(Array((Play(level: level).state.fingerprint + "\n").utf8))
        #expect(empty == emptyExpected)
    }

    @Test func digestChangesWithOneAction() throws {
        let level: Level = try CX.small()
        let actions: [Action] = Self.script()
        let first: String = Replay.digest(level, actions: actions)
        #expect(Replay.digest(level, actions: actions) == first)
        var changed: [Action] = actions
        changed[0] = .step(slot: 0, dial: .mode, direction: 1, control: "slot.0.mode", tick: 1)
        #expect(Replay.digest(level, actions: changed) != first)
        var lateChanged: [Action] = actions
        lateChanged[11] = .step(slot: 1, dial: .level, direction: 1, control: "slot.1.level", tick: 8)
        #expect(Replay.digest(level, actions: lateChanged) != first)
    }

    // MARK: - Shared pipeline (T-R03G0702-011)

    @Test func certifyAgreesWithWitnesses() throws {
        var certified: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level), found.stepCount >= 1 else { continue }
            let rules: Puzzle = Puzzle(level: level)
            let branching: Int = rules.moves(in: level.startSetting).count
            let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: found.stepCount,
                                                            maxBranching: branching, nodeBudget: 1_000_000)
            let stored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
                rulesID: rules.rulesID, start: level.startSetting, solution: found.steps, budget: budget)
            let certificate: PuzzleCertificate = PuzzleValidator.certify(stored, rules: rules)
            #expect(certificate.verdict == .valid, "\(level.id): verdict")
            #expect(certificate.shortest == found.stepCount, "\(level.id): shortest")
            if certificate.verdict == .valid && certificate.shortest == found.stepCount { certified += 1 }
        }
        #expect(certified >= 5)
    }

    @Test func pipelinePartsCarryStepsCountAndWork() throws {
        var checked: Int = 0
        for level in try Self.solvableLevels() {
            guard let found = try Self.witness(level) else { continue }
            let parts: (solution: [FountainMove], shortest: Int, explored: Int) = Replay.pipelineParts(found)
            #expect(parts.solution == found.steps, "\(level.id): solution")
            #expect(parts.shortest == found.stepCount, "\(level.id): shortest")
            #expect(parts.shortest == found.steps.count, "\(level.id): shortest is the step count")
            #expect(parts.explored == found.work, "\(level.id): explored")
            checked += 1
        }
        #expect(checked >= 10)
    }
}
