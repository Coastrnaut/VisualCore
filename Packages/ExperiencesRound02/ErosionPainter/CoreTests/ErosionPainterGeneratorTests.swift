// ErosionPainterGeneratorTests — feature 522 (R02-G23-02) T-R02G2302-005 (FR-R02G2302-001, 007, 009;
// SC-R02G2302-001, 003, 004, 007; clarifications Q1, Q2). Host checks of the level generator: the manifest (100
// entries, numbers 1 … 100, 20 per band, budgets 8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19 by band, distinct planned
// seeds, five emphases × 20, five concepts × 20); the band profiles pinned to clarification Q2; generation determinism
// (the same entry generated twice gives equal levels and fingerprints, a candidate drawn twice is equal); the generated
// levels against their band profile and manifest entry (grid side, floor 0, ceiling 40, one bottom-edge outlet, start
// heights of the table-land with the band's relief, editable cells, rain sites, one fixed rain cell, rain, rate,
// capacity and epoch ranges, reserve, canyon length, ridge and basin counts and their exclusions, tolerances, cloud
// limit, budget = manifest budget, tutorial on levels 1 … 3, the id `erosion-painter-NNN`, difficulty = band); the
// emphasised kind `place rain` seen through the cloud limit it leaves; the skip reasons (every candidate before the
// accepted one is nil, a start never already wins, the plan is p actions long within the work bound and wins through
// the play); the neighbour rule (FR-R02G2302-007): consecutive generated levels never share a grid (start heights,
// outlet, editable cells, rain sites), and the accepted candidate is skipped when the previous level is the accepted
// level itself; the refusal `.generation(n)` for an entry whose band the level rules refuse; the digest; and the
// content pipeline's sources (Core/Content) hold no clock, floating point or run-time trigonometry. Only a few entries
// per band are generated (cached in a `static let`), never the whole catalog. Explicit types and plain loops keep the
// type checker fast on CI. Modelled on `MyceliumArchitectGeneratorTests` (feature 512).
import Foundation
import Testing
import VisualCoreSimulation
@testable import ErosionPainterCore

@Suite struct ErosionPainterGeneratorTests {
    typealias Generator = ErosionPainterGenerator
    typealias Generated = ErosionPainterGeneratedLevel
    typealias Profile = ErosionPainterBandProfile
    typealias Level = ErosionPainterLevel
    typealias Cell = ErosionPainterCell

    /// The sampled manifest numbers, chained in runs of consecutive numbers (each previous is the one before it).
    /// Every band has an entry whose emphasis is `place rain` (5, 25, 45, 65, 85).
    static let sampleRuns: [[Int]] = [[1, 2, 3, 4, 5], [23, 24, 25], [43, 44, 45], [63, 64, 65], [83, 84, 85]]

    /// The budget range of each band, 1 … 5.
    static let bandBudgets: [ClosedRange<Int>] = [8...11, 10...13, 12...15, 14...17, 16...19]

    /// The five control emphases.
    static let emphases: [String] = ["raise terrain", "lower terrain", "place rain", "dig spillway", "simulate erosion"]

    /// The five required concepts.
    static let concepts: [String] = ["terrain+sediment ledger", "positive water volumes", "flow downhill constraint",
                                     "outlet graph reachability", "protected ridge preservation"]

    /// The manifest entry of `number`.
    static func entry(_ number: Int) -> ErosionPainterManifestEntry {
        ErosionPainterManifest.entries[number - 1]
    }

    /// The generated levels of `sampleRuns`, keyed by number; a refused entry is left out (and fails `sampled`).
    static let generated: [Int: Generated] = {
        var result: [Int: Generated] = [:]
        for run in sampleRuns {
            var previous: Level? = nil
            for number in run {
                let level: Generated? = try? Generator.generate(entry(number), previous: previous)
                if let level { result[number] = level }
                previous = level?.level
            }
        }
        return result
    }()

    /// Every sampled number in manifest order.
    static var sampledNumbers: [Int] {
        var numbers: [Int] = []
        for run in sampleRuns { numbers.append(contentsOf: run) }
        return numbers
    }

    /// Whether two levels share a grid (FR-R02G2302-007): size, start heights, outlets, editable cells, rain sites.
    static func sameGrid(_ a: Level, _ b: Level) -> Bool {
        a.width == b.width && a.height == b.height && a.heights == b.heights && a.outlets == b.outlets
            && a.editable == b.editable && a.rainSites == b.rainSites
    }

    /// The number of rain actions in `actions`.
    static func rains(_ actions: [ErosionPainterAction]) -> Int {
        var count: Int = 0
        for action in actions {
            if case .rain = action { count += 1 }
        }
        return count
    }

    // MARK: - Manifest

    /// The manifest has 100 entries numbered 1 … 100, 20 per band, budgets in the band's range, distinct seeds.
    @Test func manifestShape() {
        let entries: [ErosionPainterManifestEntry] = ErosionPainterManifest.entries
        #expect(entries.count == 100)
        var perBand: [Int] = [0, 0, 0, 0, 0]
        var seeds: Set<UInt64> = []
        for (offset, entry) in entries.enumerated() {
            #expect(entry.number == offset + 1)
            let expectedBand: Int = offset / 20 + 1
            #expect(entry.band == expectedBand, "entry \(entry.number) band")
            if (1...5).contains(entry.band) {
                perBand[entry.band - 1] += 1
                #expect(Self.bandBudgets[entry.band - 1].contains(entry.budget), "entry \(entry.number) budget")
            }
            #expect(Level.budgets.contains(entry.budget), "entry \(entry.number) budget outside the kernel range")
            seeds.insert(entry.plannedSeed)
        }
        #expect(perBand == [20, 20, 20, 20, 20])
        #expect(seeds.count == 100)
        #expect(entries.first?.plannedSeed == 0xba79_d2bc_2380_15be)
        #expect(entries.first?.budget == 9)
        #expect(entries.first?.emphasis == "dig spillway")
    }

    /// Five emphases and five concepts, 20 entries each.
    @Test func manifestEmphasesAndConcepts() {
        var emphasisCounts: [String: Int] = [:]
        var conceptCounts: [String: Int] = [:]
        for entry in ErosionPainterManifest.entries {
            emphasisCounts[entry.emphasis, default: 0] += 1
            conceptCounts[entry.concept, default: 0] += 1
        }
        #expect(emphasisCounts.count == 5)
        #expect(conceptCounts.count == 5)
        for emphasis in Self.emphases { #expect(emphasisCounts[emphasis] == 20, "\(emphasis)") }
        for concept in Self.concepts { #expect(conceptCounts[concept] == 20, "\(concept)") }
    }

    // MARK: - Band profiles (clarification Q2)

    /// The band profiles hold the values of clarification Q2 (a value changed by research R4 is written back there
    /// and here in the same commit).
    @Test func bandProfilesPinned() {
        let sides: [Int] = [6, 7, 8, 9, 10]
        let reliefs: [Int] = [1, 2, 2, 3, 3]
        let editable: [Int] = [3, 4, 5, 6, 6]
        let sites: [Int] = [2, 3, 3, 4, 4]
        let rain: [ClosedRange<Int>] = [2...3, 2...3, 2...4, 3...4, 3...5]
        let rate: [ClosedRange<Int>] = [1...1, 1...2, 1...2, 1...2, 1...2]
        let capacity: [ClosedRange<Int>] = [2...3, 2...4, 2...4, 3...5, 3...6]
        let epochs: [ClosedRange<Int>] = [4...6, 5...7, 5...8, 2...4, 1...3]
        let reserves: [Int] = [4, 6, 8, 10, 12]
        let canyon: [Int] = [6, 8, 10, 12, 12]
        let ridges: [ClosedRange<Int>] = [1...1, 1...2, 2...2, 2...3, 3...3]
        let basin: [ClosedRange<Int>] = [1...1, 1...2, 2...2, 2...2, 2...3]
        let drainage: [ClosedRange<Int>] = [0...0, 0...1, 0...1, 0...1, 0...0]
        let depth: [ClosedRange<Int>] = [1...1, 1...1, 0...1, 0...1, 0...1]
        let plans: [Int] = [1, 2, 3, 3, 4]
        for band in 1...5 {
            let profile: Profile = Profile.band(band)
            let index: Int = band - 1
            #expect(profile.side == sides[index], "band \(band) side")
            #expect(profile.relief == reliefs[index], "band \(band) relief")
            #expect(profile.editableCells == editable[index], "band \(band) editable cells")
            #expect(profile.rainSites == sites[index], "band \(band) rain sites")
            #expect(profile.rain == rain[index], "band \(band) rain")
            #expect(profile.rate == rate[index], "band \(band) rate")
            #expect(profile.capacity == capacity[index], "band \(band) capacity")
            #expect(profile.epochs == epochs[index], "band \(band) epochs")
            #expect(profile.reserve == reserves[index], "band \(band) reserve")
            #expect(profile.canyonLength == canyon[index], "band \(band) canyon length")
            #expect(profile.ridges == ridges[index], "band \(band) ridges")
            #expect(profile.basinCells == basin[index], "band \(band) basin cells")
            #expect(profile.drainageTolerance == drainage[index], "band \(band) t_d")
            #expect(profile.depthTolerance == depth[index], "band \(band) t_h")
            #expect(profile.plan == plans[index], "band \(band) plan")
        }
        #expect(Generator.candidateBound == 4096)
        #expect(Generator.catalogID == "erosion-painter")
    }

    // MARK: - Generation

    /// Every sampled entry generates.
    @Test func sampled() {
        for number in Self.sampledNumbers {
            #expect(Self.generated[number] != nil, "entry \(number) refused")
        }
    }

    /// Generating the same entry twice gives equal levels and fingerprints; a candidate drawn twice is equal.
    @Test func deterministic() throws {
        let numbers: [Int] = [1, 23, 43, 63, 83]
        for number in numbers {
            let first: Generated = try Generator.generate(Self.entry(number), previous: nil)
            let second: Generated = try Generator.generate(Self.entry(number), previous: nil)
            #expect(first == second, "entry \(number)")
            #expect(first.level.fingerprint == second.level.fingerprint)
            #expect(first.level.encoded() == second.level.encoded())
            #expect(first.level == Self.generated[number]?.level)
            let again: Generated? = Generator.candidate(Self.entry(number), index: first.skipped, previous: nil)
            #expect(again == first)
        }
    }

    /// The generated levels respect their band profile and their manifest entry: the grid and its features.
    @Test func bandProfilesGrid() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let entry: ErosionPainterManifestEntry = Self.entry(number)
            let level: Level = generated.level
            let profile: Profile = Profile.band(entry.band)
            #expect(generated.entry == entry)
            #expect(level.width == profile.side, "entry \(number) width")
            #expect(level.height == profile.side, "entry \(number) height")
            #expect(level.floor == 0, "entry \(number) floor")
            #expect(level.ceiling == 40, "entry \(number) ceiling")
            #expect(level.outlets.count == 1, "entry \(number) outlets")
            let outlet: Cell = try #require(level.outlets.first)
            #expect(outlet.row == level.height - 1, "entry \(number) outlet row")
            #expect((1...(level.width - 2)).contains(outlet.column), "entry \(number) outlet column")
            for row in 0..<level.height {
                for column in 0..<level.width {
                    let distance: Int = abs(column - outlet.column)
                    let base: Int = 10 + 2 * (level.height - 1 - row) + distance
                    let value: Int = level.heights[row][column]
                    #expect(value >= min(base, 40) && value <= min(base + profile.relief, 40),
                            "entry \(number) height at (\(column), \(row))")
                }
            }
            #expect(level.editable.count == profile.editableCells, "entry \(number) editable cells")
            #expect(Set(level.editable).count == level.editable.count, "entry \(number) editable distinct")
            #expect(!level.editable.contains(outlet), "entry \(number) editable outlet")
            let sites: [Cell] = try #require(level.rainSites, "entry \(number) rain sites")
            #expect(sites.count == profile.rainSites, "entry \(number) rain site count")
            #expect(sites == sites.sorted() && Set(sites).count == sites.count, "entry \(number) rain site order")
            #expect(!sites.contains(outlet), "entry \(number) rain site on the outlet")
            #expect(level.fixedRain.count == 1, "entry \(number) fixed rain")
            for cell in level.fixedRain {
                #expect(cell != outlet && !sites.contains(cell), "entry \(number) fixed rain cell")
            }
        }
    }

    /// The generated levels respect their band profile and their manifest entry: the law, goals and limits.
    @Test func bandProfilesLawAndGoals() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let entry: ErosionPainterManifestEntry = Self.entry(number)
            let level: Level = generated.level
            let profile: Profile = Profile.band(entry.band)
            #expect(profile.rain.contains(level.rainAmount), "entry \(number) rain")
            #expect(profile.rate.contains(level.erosionRate), "entry \(number) rate")
            #expect(profile.capacity.contains(level.capacity), "entry \(number) capacity")
            #expect(level.capacity >= level.erosionRate, "entry \(number) capacity below rate")
            #expect(profile.epochs.contains(level.epochs), "entry \(number) epochs")
            #expect(level.reserve == profile.reserve, "entry \(number) reserve")
            #expect(profile.drainageTolerance.contains(level.drainageTolerance), "entry \(number) t_d")
            #expect(profile.depthTolerance.contains(level.depthTolerance), "entry \(number) t_h")
            #expect(level.canyon.count >= 1 && level.canyon.count <= profile.canyonLength, "entry \(number) canyon")
            #expect(level.ridges.count <= profile.ridges.upperBound, "entry \(number) ridges")
            #expect(level.basin.count <= profile.basinCells.upperBound, "entry \(number) basin")
            let outlets: Set<Cell> = Set(level.outlets)
            let editable: Set<Cell> = Set(level.editable)
            var canyonCells: [Cell] = []
            for item in level.canyon { canyonCells.append(item.cell) }
            #expect(canyonCells == canyonCells.sorted(), "entry \(number) canyon order")
            let canyon: Set<Cell> = Set(canyonCells)
            for cell in canyonCells { #expect(!outlets.contains(cell), "entry \(number) canyon on the outlet") }
            var ridgeCells: Set<Cell> = []
            for ridge in level.ridges {
                ridgeCells.insert(ridge.cell)
                let cell: Cell = ridge.cell
                #expect(!outlets.contains(cell) && !canyon.contains(cell) && !editable.contains(cell),
                        "entry \(number) ridge \(cell.words)")
                #expect(ridge.guardHeight <= level.heights[cell.row][cell.column], "entry \(number) guard")
            }
            for cell in level.basin {
                #expect(!outlets.contains(cell) && !ridgeCells.contains(cell) && !canyon.contains(cell)
                        && !editable.contains(cell), "entry \(number) basin \(cell.words)")
            }
            let p: Int = profile.plan
            #expect(level.maxClouds >= 1 && level.maxClouds <= min(p + 1, 6), "entry \(number) cloud limit")
            #expect(level.budget == entry.budget, "entry \(number) budget")
            #expect(level.tutorial == (number <= 3), "entry \(number) tutorial")
            #expect(level.id == String(format: "erosion-painter-%03d", number))
            #expect(level.difficulty == entry.band)
            #expect(level.seed == entry.plannedSeed)
            #expect(generated.skipped >= 0 && generated.skipped < Generator.candidateBound)
        }
    }

    /// The emphasis `place rain` puts a rain first in the generator's plan; the plan is not stored, so it shows through
    /// the cloud limit it leaves (the plan's rains plus 1, so at least 2). The solver's plan never rains more than the
    /// cloud limit allows.
    @Test func emphasisedRainInPlan() throws {
        var checked: Int = 0
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            if Self.entry(number).emphasis == "place rain" {
                #expect(level.maxClouds >= 2, "entry \(number)")
                checked += 1
            }
            #expect(Self.rains(generated.solution.actions) <= level.maxClouds, "entry \(number)")
        }
        #expect(checked == 5)
    }

    // MARK: - Skip reasons

    /// The accepted candidate passed every skip rule: the level rules (its start does not already win), the solver's
    /// plan is the band's p actions long within the work bound, and the plan wins through the play while a run from
    /// the start does not.
    @Test func acceptedCandidatePassesSkipRules() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let p: Int = Profile.band(level.difficulty).plan
            #expect(!level.startReport.wins, "entry \(number) already won")
            #expect(generated.solution.actions.count - 1 == p, "entry \(number) plan length")
            #expect(generated.solution.work <= ErosionPainterSolver.workBound, "entry \(number) work")
            #expect(Generator.replayWins(level, generated.solution.actions), "entry \(number)")
            #expect(generated.solution.actions.last == .run)
            #expect(!Generator.replayWins(level, [.run]), "entry \(number) won without a plan")
        }
    }

    /// Every candidate before the accepted one was skipped: it is nil for the same previous level.
    @Test func earlierCandidatesSkipped() throws {
        let numbers: [Int] = [1, 23, 43, 63, 83]
        for number in numbers {
            let entry: ErosionPainterManifestEntry = Self.entry(number)
            let accepted: Generated = try #require(Self.generated[number])
            var index: Int = 0
            while index < accepted.skipped {
                #expect(Generator.candidate(entry, index: index, previous: nil) == nil, "entry \(number) \(index)")
                index += 1
            }
        }
    }

    // MARK: - Neighbour rule (FR-R02G2302-007)

    /// The generator's grid comparison agrees with the grid of FR-R02G2302-007; a level with other goals and budget on
    /// the same grid still shares it.
    @Test func sameGridDirect() throws {
        let a: Level = try #require(Self.generated[1]).level
        let b: Level = try #require(Self.generated[2]).level
        #expect(Generator.sameBoard(a, a))
        #expect(Generator.sameBoard(b, b))
        #expect(Generator.sameBoard(a, b) == Self.sameGrid(a, b))
        #expect(!Generator.sameBoard(a, b))
        let retuned: Level = try Level(
            id: "retuned", seed: 1, difficulty: a.difficulty, width: a.width, height: a.height, heights: a.heights,
            floor: a.floor, ceiling: a.ceiling, outlets: a.outlets, ridges: a.ridges, basin: a.basin, canyon: a.canyon,
            drainageTolerance: a.drainageTolerance, depthTolerance: a.depthTolerance, editable: a.editable,
            reserve: a.reserve, maxClouds: a.maxClouds, fixedRain: a.fixedRain, rainAmount: a.rainAmount,
            erosionRate: a.erosionRate, capacity: a.capacity, epochs: a.epochs, budget: a.budget == 8 ? 9 : 8,
            tutorial: !a.tutorial, rainSites: a.rainSites)
        #expect(Generator.sameBoard(a, retuned))
        #expect(Self.sameGrid(a, retuned))
        #expect(a.fingerprint != retuned.fingerprint)
    }

    /// Consecutive generated levels never share a grid.
    @Test func consecutiveGridsDiffer() throws {
        for run in Self.sampleRuns {
            var index: Int = 1
            while index < run.count {
                let before: Level = try #require(Self.generated[run[index - 1]]).level
                let after: Level = try #require(Self.generated[run[index]]).level
                #expect(!Self.sameGrid(before, after), "entries \(run[index - 1]) and \(run[index])")
                #expect(!Generator.sameBoard(before, after), "entries \(run[index - 1]) and \(run[index])")
                index += 1
            }
        }
    }

    /// With the accepted level itself as the previous one, the accepted candidate is skipped deterministically: it
    /// is nil against its own grid and `generate` moves past it to a level on another grid.
    @Test func ownGridIsSkipped() throws {
        let numbers: [Int] = [1, 43]
        for number in numbers {
            let entry: ErosionPainterManifestEntry = Self.entry(number)
            let accepted: Generated = try #require(Self.generated[number])
            #expect(Generator.candidate(entry, index: accepted.skipped, previous: accepted.level) == nil)
            let next: Generated = try Generator.generate(entry, previous: accepted.level)
            #expect(next.skipped > accepted.skipped, "entry \(number)")
            #expect(!Self.sameGrid(next.level, accepted.level))
            let again: Generated = try Generator.generate(entry, previous: accepted.level)
            #expect(again == next)
        }
    }

    /// An entry whose band the level rules refuse (difficulty 6) yields no candidate; `generate` throws
    /// `.generation(number)` after the candidate bound.
    @Test func impossibleBandRefused() {
        let impossible: ErosionPainterManifestEntry = ErosionPainterManifestEntry(
            number: 77, plannedSeed: 0x0123_4567_89ab_cdef, band: 6, budget: 12, emphasis: "simulate erosion",
            concept: "terrain+sediment ledger")
        #expect(Generator.candidate(impossible, index: 0, previous: nil) == nil)
        var refused: ErosionPainterError? = nil
        do {
            _ = try Generator.generate(impossible, previous: nil)
        } catch {
            refused = error
        }
        #expect(refused == .generation(77))
        #expect(refused?.reasonCode == "r02-g23.generation")
    }

    // MARK: - Digest and sources

    /// The digest is deterministic and depends on the order of the levels.
    @Test func digestDeterministic() throws {
        let a: Level = try #require(Self.generated[1]).level
        let b: Level = try #require(Self.generated[2]).level
        #expect(Generator.digest([a, b]) == Generator.digest([a, b]))
        #expect(Generator.digest([a, b]) != Generator.digest([b, a]))
        #expect(Generator.digest([a]) != Generator.digest([a, b]))
    }

    /// The content sources hold no clock, floating point, run-time trigonometry or system randomness.
    @Test func contentSourcesHaveNoClockOrFloat() throws {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let content: URL = tests.deletingLastPathComponent().appendingPathComponent("Core/Content")
        let names: [String] = try FileManager.default.contentsOfDirectory(atPath: content.path)
            .filter { $0.hasSuffix(".swift") }.sorted()
        #expect(names.count >= 4)
        let forbidden: [String] = ["Date(", "Double", "Float", "random()", "CFAbsoluteTime", "DispatchTime",
                                   "ContinuousClock", "SystemRandomNumberGenerator"]
        // Trigonometry as whole words only, so names such as `basin(` are not mistaken for `sin(`.
        let functions: [String] = ["\\bsin\\(", "\\bcos\\(", "\\bsqrt\\(", "\\batan2\\("]
        for name in names {
            let text: String = try String(contentsOf: content.appendingPathComponent(name), encoding: .utf8)
            let cleaned: String = text.replacingOccurrences(of: "SeededRandom", with: "")
            for token in forbidden {
                #expect(!cleaned.contains(token), "\(name) contains \(token)")
            }
            for pattern in functions {
                #expect(cleaned.range(of: pattern, options: .regularExpression) == nil, "\(name) matches \(pattern)")
            }
        }
    }
}
