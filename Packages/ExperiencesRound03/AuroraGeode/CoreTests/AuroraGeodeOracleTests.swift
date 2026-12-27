// AuroraGeodeOracleTests — feature R03-G23-03 T-R03G2303-022 and T-R03G2303-023 (agent C) (User Story 3;
// FR-R03G2303-006, 007, 008; SC-R03G2303-001, 002, 003; research D7; tasks.md §Range tables). Two halves over the
// stored catalog, each one case per ``ProofRange``; a place is a band-order position, index = 20 · band + place.
//
// Proof half: the R03-G23-02 solver at its default budget gives `solved` with the stored target, edits, work, solution
// count and contrast; the count is f! for f free sources (f at most 2) and every certificate solution is a relabeling
// of the stored target; `verifyCertificate` re-checks the certificate to f! and `verify` accepts both witnesses. The
// work is at most the model's largest, 38,168.
//
// Oracle half: independent plain evaluations that call no compiler, counter or solver. Every setting of the free
// sources (`AuroraGeodeFixtures.allSettings`) is judged with `AuroraGeodeReference.aurora`: exactly f! light the
// targets, and they form one placement, the stored one. A plain breadth-first search over
// `AuroraGeodeReference.successors` first meets a solving setting at depth = moves. `PuzzleValidator.certify`
// (uniqueness `.none`, depth = moves) answers `valid` with shortest = moves and one solved state, or two on exactly the
// six levels whose swapped setting lies within the move count. The stored catalog itself comes from
// `AuroraGeodeCurriculumTests.stored`, decoded once per process.
//
// Seconds are printed (`PROBE proof` and `PROBE oracle`), never asserted. Plain loops, explicit types.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

/// A band index and a range of its band-order places 0 … 19 that one proof case and one oracle case check.
struct ProofRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The places within the band, inside 0 … 19 (catalog index mod 20).
    let places: ClosedRange<Int>

    /// The case's name in the printed lines and the test log: "band=<b> places=<x>…<y>".
    var testDescription: String { "band=\(band) places=\(places.lowerBound)…\(places.upperBound)" }
}

@Suite struct AuroraGeodeOracleTests {
    typealias Level = AuroraGeodeLevel
    typealias Setting = AuroraGeodeSetting
    typealias Entry = AuroraGeodeCurriculumEntry
    typealias Compiler = AuroraGeodeCompiler
    typealias Plain = AuroraGeodeReference

    // MARK: The range table (tasks.md §Range tables)

    /// The proof and oracle cases: band indices 0 … 3 whole, band index 4 in places 0…4, 5…9, 10, 11…14 and 15…19.
    /// A case over 10 s serial is split further by places, never merged.
    static let ranges: [ProofRange] = {
        var table: [ProofRange] = []
        for band in 0..<4 { table.append(ProofRange(band: band, places: 0...19)) }
        table.append(ProofRange(band: 4, places: 0...4))
        table.append(ProofRange(band: 4, places: 5...9))
        table.append(ProofRange(band: 4, places: 10...10))
        table.append(ProofRange(band: 4, places: 11...14))
        table.append(ProofRange(band: 4, places: 15...19))
        return table
    }()

    /// The largest work of a stored level in the independent model (ag-091).
    static let modelMostWork: Int = 38_168
    /// The levels whose two solving settings both lie within the move count (FR-R03G2303-007).
    static let bothWithinMoves: Set<String> = ["ag-074", "ag-076", "ag-091", "ag-096", "ag-097", "ag-100"]

    // MARK: Helpers of both halves (no compiler, counter or solver)

    /// The stored entries of `range` in catalog order.
    static func entries(of range: ProofRange) throws -> [Entry] {
        let all: [Entry] = try AuroraGeodeCurriculumTests.stored.get().entries
        try #require(all.count == 100, "the catalog has \(all.count) entries")
        var result: [Entry] = []
        for place in range.places { result.append(all[20 * range.band + place]) }
        return result
    }

    /// The free sources of `level`, ascending, from its locked list alone.
    static func free(_ level: Level) -> [Int] {
        var result: [Int] = []
        for source in 0..<level.aims.count where !level.locked.contains(source) { result.append(source) }
        return result
    }

    /// The number of orders of `count` interchangeable sources: count!.
    static func orders(_ count: Int) -> Int {
        var product: Int = 1
        for factor in 1..<(max(count, 1) + 1) { product *= factor }
        return product
    }

    /// The placement of `setting`: the texts of its `free` sources, sorted, so swapped sources give one placement.
    static func placement(_ setting: Setting, free: [Int]) -> [String] {
        var texts: [String] = []
        for source in free where source < setting.sources.count { texts.append(setting.sources[source].text) }
        return texts.sorted()
    }

    /// Whether the locked sources of `setting` stand at their stored points and aims.
    static func keepsLocks(_ level: Level, _ setting: Setting) -> Bool {
        let start: [AuroraGeodeSource] = level.startSetting.sources
        guard setting.sources.count == start.count else { return false }
        for source in level.locked where setting.sources[source] != start[source] { return false }
        return true
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    // MARK: The table

    /// The range table covers each of the 100 levels exactly once.
    @Test func rangesCoverEveryLevelOnce() {
        var covered: [Int] = []
        for range in Self.ranges {
            #expect(range.band >= 0 && range.band < 5, "\(range.testDescription)")
            #expect(range.places.lowerBound >= 0 && range.places.upperBound < 20, "\(range.testDescription)")
            for place in range.places { covered.append(20 * range.band + place) }
        }
        #expect(Self.ranges.count == 9)
        #expect(covered.sorted() == Array(0..<100))
    }

    // MARK: Proof half (T-R03G2303-022)

    @Test(arguments: AuroraGeodeOracleTests.ranges)
    func rangeIsProvenBySolverAndCertificate(range: ProofRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for entry in try Self.entries(of: range) {
            let level: Level = entry.level
            let id: String = level.id
            let free: [Int] = Self.free(level)
            #expect(free.count == 1 || free.count == 2, "\(id) has \(free.count) free sources")
            let expected: Int = Self.orders(free.count)
            #expect(entry.solutionCount == expected, "\(id) stored count \(entry.solutionCount)")
            #expect(entry.work <= Self.modelMostWork, "\(id) stored work \(entry.work)")
            let result: AuroraGeodeSolverResult = try AuroraGeodeSolver.solve(level)
            guard case .solved(let found) = result else {
                Issue.record("\(id) is not solved at the default budget")
                continue
            }
            #expect(found.target == entry.target, "\(id) target \(found.target.line) stored \(entry.target.line)")
            #expect(found.moves == entry.moves, "\(id) edits")
            #expect(found.moveCount == entry.moveCount, "\(id) moves \(found.moveCount)")
            #expect(found.solutionCount == expected, "\(id) solutions \(found.solutionCount)")
            #expect(found.work == entry.work, "\(id) work \(found.work) stored \(entry.work)")
            #expect(found.contrast == entry.contrast, "\(id) contrast")
            #expect(!found.contradictsFlag, "\(id) is flagged")
            #expect(AuroraGeodeReplay.verify(level, witness: found), "\(id) solver witness")
            #expect(AuroraGeodeReplay.verify(level, witness: AuroraGeodeCurriculum.witness(entry)),
                    "\(id) stored witness")
            guard let certificate = found.certificate else {
                Issue.record("\(id) has no certificate")
                continue
            }
            let recounted: Int = try AuroraGeodeReplay.verifyCertificate(level, certificate)
            #expect(recounted == expected, "\(id) certificate count \(recounted)")
            let solutions: [[Int]] = certificate.solutions
            #expect(solutions.count == expected, "\(id) certificate solutions \(solutions.count)")
            let stored: [String] = Self.placement(entry.target, free: free)
            for values in solutions {
                guard let setting = AuroraGeodeCrystal.setting(level, values: values) else {
                    Issue.record("\(id) certificate solution \(values) is no setting")
                    continue
                }
                #expect(Self.placement(setting, free: free) == stored, "\(id) solution \(setting.line)")
                #expect(Self.keepsLocks(level, setting), "\(id) solution \(setting.line) moves a locked source")
            }
        }
        print("PROBE proof \(range.testDescription) seconds=\(Self.seconds(clock.now - started))")
    }

    /// FR-R03G2303-008, SC-R03G2303-003: 100 distinct geometry keys and "ag-key" fingerprints; at most 2 levels per
    /// goal in a band; the model's distinct goals per band and 95 in all.
    @Test func keysAreDistinctAndGoalsAreCapped() throws {
        let entries: [Entry] = try AuroraGeodeCurriculumTests.stored.get().entries
        try #require(entries.count == 100)
        var keys: Set<String> = []
        var fingerprints: Set<String> = []
        var goals: Set<String> = []
        var perBand: [[String: Int]] = [[:], [:], [:], [:], [:]]
        for index in 0..<entries.count {
            let level: Level = entries[index].level
            keys.insert(Compiler.geometryKey(level))
            fingerprints.insert(try AuroraGeodeCurriculumTests.keyFingerprint(level))
            let goal: String = Compiler.goalKey(level)
            goals.insert(goal)
            perBand[index / 20][goal, default: 0] += 1
        }
        #expect(keys.count == 100)
        #expect(fingerprints.count == 100)
        #expect(goals.count == 95)
        var distinct: [Int] = []
        for band in 0..<5 {
            distinct.append(perBand[band].count)
            for (_, count) in perBand[band] { #expect(count <= 2, "band index \(band) repeats a goal \(count) times") }
        }
        #expect(distinct == [16, 19, 20, 20, 20])
        #expect(AuroraGeodeCurriculum.hasDistinctKeys(entries))
    }

    // MARK: Oracle half (T-R03G2303-023; no compiler, counter or solver below this line)

    /// Whether the plain aurora of `setting` is exactly the level's targets.
    static func lights(_ level: Level, _ setting: Setting) -> Bool {
        Plain.aurora(level, setting) == level.targets
    }

    /// Every setting of the free sources that lights the targets, by plain enumeration.
    static func plainSolutions(_ level: Level) -> [Setting] {
        var result: [Setting] = []
        for setting in AuroraGeodeFixtures.allSettings(level) where lights(level, setting) { result.append(setting) }
        return result
    }

    /// The depth at which a plain breadth-first search from the start first meets a setting that lights the targets;
    /// nil when none is reachable.
    static func plainDepth(_ level: Level) -> Int? {
        let start: Setting = level.startSetting
        if lights(level, start) { return 0 }
        var seen: Set<Setting> = [start]
        var layer: [Setting] = [start]
        var depth: Int = 0
        while !layer.isEmpty {
            depth += 1
            var next: [Setting] = []
            for setting in layer {
                for found in Plain.successors(level, setting) where seen.insert(found).inserted {
                    if lights(level, found) { return depth }
                    next.append(found)
                }
            }
            layer = next
        }
        return nil
    }

    /// `PuzzleValidator.certify` of the stored edits with uniqueness `.none` and depth = moves.
    static func certified(_ entry: Entry) throws -> PuzzleCertificate {
        let rules: AuroraGeodePuzzle = AuroraGeodePuzzle(level: entry.level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: entry.moves.count, maxBranching: 32,
                                                        nodeBudget: FairnessBudget.maxNodes)
        let level: PuzzleLevel<AuroraGeodePuzzle> = try PuzzleLevel<AuroraGeodePuzzle>(
            rulesID: rules.rulesID, start: entry.level.startSetting, solution: entry.moves, uniqueness: .none,
            budget: budget)
        return PuzzleValidator.certify(level, rules: rules)
    }

    @Test(arguments: AuroraGeodeOracleTests.ranges)
    func plainOraclesAgree(range: ProofRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        for entry in try Self.entries(of: range) {
            let level: Level = entry.level
            let id: String = level.id
            let free: [Int] = Self.free(level)
            let expected: Int = Self.orders(free.count)
            let solutions: [Setting] = Self.plainSolutions(level)
            #expect(solutions.count == expected, "\(id) plain count \(solutions.count)")
            #expect(solutions.contains(entry.target), "\(id) target \(entry.target.line) is no plain solution")
            var placements: Set<[String]> = []
            for setting in solutions { placements.insert(Self.placement(setting, free: free)) }
            #expect(placements == [Self.placement(entry.target, free: free)], "\(id) placements \(placements)")
            let depth: Int? = Self.plainDepth(level)
            #expect(depth == entry.moveCount, "\(id) plain depth \(String(describing: depth))")
            let certificate: PuzzleCertificate = try Self.certified(entry)
            #expect(certificate.verdict == .valid, "\(id) verdict \(certificate.verdict.name)")
            #expect(certificate.shortest == entry.moveCount, "\(id) certified shortest")
            let states: Int = Self.bothWithinMoves.contains(id) ? 2 : 1
            #expect(certificate.solvedStates == states, "\(id) solved states \(certificate.solvedStates)")
        }
        print("PROBE oracle \(range.testDescription) seconds=\(Self.seconds(clock.now - started))")
    }
}
