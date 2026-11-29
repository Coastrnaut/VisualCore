// CrystalQuarryGeneratorTests — feature 532 (R02-G24-02) T-R02G2402-005 (FR-R02G2402-001, 007; clarifications Q1,
// Q2). Host checks of the level generator: the band profiles pinned to clarification Q2; generation determinism (the
// same entry generated twice gives equal levels, fingerprints and encodings, and the accepted candidate drawn again is
// equal); the generated levels against their band profile and manifest entry (lattice W × H, distinct seeds on the
// lattice, edge-connected chunks, the bedrock as the lowest-index seed whose chunk holds a bottom-row cell, distinct
// cleavage planes, plan length p with nothing shorter winning, target and other node counts, targets below row 0 and
// no node on the bedrock, seams within reach 1 … 3 in (a, b) order, energy = max(1, plan cost + slack) seen through
// `expose gem` entries whose plan is all lifts, budget = manifest budget, tutorial on levels 1 … 3, the id
// `crystal-quarry-NNN`, difficulty = band, seed = the derived candidate seed); `rotate cleavage` seen through the plane
// directions; the skip reasons (every candidate before the accepted one is skipped; `shorter`, `chunks`,
// `unsupported`, `cells` and `notMinimal` occur among the sampled entries' candidates; `draw`, `cells` and `refused`
// forced by a changed profile; `sameRock` by the neighbour rule); the neighbour rule (FR-R02G2402-007): consecutive
// generated levels never share their rock or fingerprint, and with the accepted level itself as the previous one the
// accepted candidate is skipped as `sameRock`; the refusal `.generation(n)` for an impossible profile; the digest; and
// the content pipeline's sources (Core/Content) hold no clock, floating point or run-time trigonometry. Only a few
// entries per band are generated (cached in a `static let`), never the whole catalog. Explicit types and plain loops
// keep the type checker fast on CI. Modelled on `ErosionPainterGeneratorTests` (feature 522).
import Foundation
import Testing
import VisualCoreSimulation
@testable import CrystalQuarryCore

@Suite struct CrystalQuarryGeneratorTests {
    typealias Generator = CrystalQuarryGenerator
    typealias Generated = CrystalQuarryGeneratedLevel
    typealias Profile = CrystalQuarryBandProfile
    typealias Level = CrystalQuarryLevel
    typealias Cell = CrystalQuarryCell
    typealias Entry = CrystalQuarryManifestEntry

    /// The sampled manifest numbers, chained in runs of consecutive numbers (each previous is the one before it).
    /// Every run starts with an `expose gem` entry (1, 21, 41, 61, 81); the first run covers all five emphases.
    static let sampleRuns: [[Int]] = [[1, 2, 3, 4, 5], [21, 22, 23], [41, 42, 43], [61, 62, 63], [81, 82, 83]]

    /// The manifest entry of `number`.
    static func entry(_ number: Int) -> Entry {
        CrystalQuarryManifest.entries[number - 1]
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

    /// The previous level of a sampled number within its run (nil for a run's first number).
    static func previous(_ number: Int) -> Level? {
        for run in sampleRuns {
            var index: Int = 1
            while index < run.count {
                if run[index] == number { return generated[run[index - 1]]?.level }
                index += 1
            }
        }
        return nil
    }

    /// Whether two levels share their rock (FR-R02G2402-007): lattice, seeds, bedrock and cleavage set.
    static func sameRock(_ a: Level, _ b: Level) -> Bool {
        a.width == b.width && a.height == b.height && a.seeds == b.seeds && a.bedrock == b.bedrock
            && a.planes == b.planes
    }

    /// The skip reasons of candidates 0 ..< `count` of `entry` built with `profile`, and whether one qualified.
    static func reasons(_ entry: Entry, count: Int, profile: Profile?) -> (skips: Set<Generator.Skip>, emitted: Bool) {
        var skips: Set<Generator.Skip> = []
        var emitted: Bool = false
        for index in 0..<count {
            let result: Result<Generated, Generator.Skip> =
                Generator.attempt(entry, index: index, previous: nil, profile: profile)
            switch result {
            case .success: emitted = true
            case .failure(let skip): skips.insert(skip)
            }
        }
        return (skips, emitted)
    }

    /// The band 1 profile with one value changed.
    static func bandOne(targets: Int = 1, energySlack: Int = 2) -> Profile {
        Profile(width: 5, height: 4, seeds: 4, planes: 3, plan: 2, targets: targets, otherNodes: 3,
                energySlack: energySlack, criticalNodeChance: 2, criticalSeamChance: 2)
    }

    // MARK: - Band profiles (clarification Q2)

    /// The band profiles hold the values of clarification Q2 (a value changed by research R4 is written back there
    /// and here in the same commit); a band outside 1 … 5 reads as band 5.
    @Test func bandProfilesPinned() {
        let widths: [Int] = [5, 6, 6, 7, 8]
        let heights: [Int] = [4, 5, 5, 6, 6]
        let seeds: [Int] = [4, 4, 5, 5, 6]
        let planes: [Int] = [3, 3, 4, 4, 4]
        let plans: [Int] = [2, 2, 3, 3, 4]
        let targets: [Int] = [1, 2, 2, 3, 3]
        let others: [Int] = [3, 3, 4, 4, 5]
        let slacks: [Int] = [2, 2, 1, 1, 0]
        for band in 1...5 {
            let profile: Profile = Profile.band(band)
            let index: Int = band - 1
            #expect(profile.width == widths[index], "band \(band) width")
            #expect(profile.height == heights[index], "band \(band) height")
            #expect(profile.seeds == seeds[index], "band \(band) seeds")
            #expect(profile.planes == planes[index], "band \(band) planes")
            #expect(profile.plan == plans[index], "band \(band) plan")
            #expect(profile.targets == targets[index], "band \(band) targets")
            #expect(profile.otherNodes == others[index], "band \(band) other nodes")
            #expect(profile.energySlack == slacks[index], "band \(band) energy slack")
            #expect(profile.criticalNodeChance == 2, "band \(band) critical node chance")
            #expect(profile.criticalSeamChance == 2, "band \(band) critical seam chance")
        }
        #expect(Profile.band(6) == Profile.band(5))
        #expect(Profile.band(0) == Profile.band(5))
        #expect(Generator.candidateBound == 1_024)
        #expect(CrystalQuarryCatalog.catalogID == "crystal-quarry")
    }

    // MARK: - Generation

    /// Every sampled entry generates.
    @Test func sampled() {
        for number in Self.sampledNumbers {
            #expect(Self.generated[number] != nil, "entry \(number) refused")
        }
    }

    /// Generating the same entry twice gives equal levels, fingerprints and encodings; the accepted candidate drawn
    /// again is equal.
    @Test func deterministic() throws {
        let numbers: [Int] = [1, 21, 41, 61, 81]
        for number in numbers {
            let first: Generated = try Generator.generate(Self.entry(number), previous: nil)
            let second: Generated = try Generator.generate(Self.entry(number), previous: nil)
            #expect(first == second, "entry \(number)")
            #expect(first.level.fingerprint == second.level.fingerprint)
            #expect(first.level.encoded() == second.level.encoded())
            #expect(first.level == Self.generated[number]?.level)
            let again: Result<Generated, Generator.Skip> =
                Generator.attempt(Self.entry(number), index: first.skipped, previous: nil)
            #expect(again == .success(first), "entry \(number)")
        }
    }

    /// The generated levels respect their band profile and manifest entry: the rock (lattice, seeds, chunks,
    /// bedrock, planes) and the level's identity.
    @Test func bandProfilesRock() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let entry: Entry = Self.entry(number)
            let level: Level = generated.level
            let profile: Profile = Profile.band(entry.band)
            #expect(generated.entry == entry)
            #expect(level.width == profile.width, "entry \(number) width")
            #expect(level.height == profile.height, "entry \(number) height")
            #expect(level.seeds.count == profile.seeds, "entry \(number) seeds")
            #expect(Set(level.seeds).count == level.seeds.count, "entry \(number) seeds distinct")
            for seed in level.seeds { #expect(level.contains(seed), "entry \(number) seed \(seed.words)") }
            let chunks: [[Int]] = CrystalQuarryRock.chunks(level)
            for chunk in 0..<level.seeds.count {
                #expect(Level.isConnected(chunks, chunk: chunk), "entry \(number) chunk \(chunk)")
            }
            var bedrock: Int = Int.max
            for column in 0..<level.width { bedrock = min(bedrock, chunks[level.height - 1][column]) }
            #expect(level.bedrock == [bedrock], "entry \(number) bedrock")
            #expect(level.planes.count == profile.planes, "entry \(number) planes")
            #expect(Set(level.planes).count == level.planes.count, "entry \(number) planes distinct")
            #expect(level.budget == entry.budget, "entry \(number) budget")
            #expect(level.tutorial == (number <= 3), "entry \(number) tutorial")
            #expect(level.id == String(format: "crystal-quarry-%03d", number), "entry \(number) id")
            #expect(level.difficulty == entry.band, "entry \(number) difficulty")
            let seed: UInt64 = SeedDerivation.derive(entry.plannedSeed, index: UInt64(generated.skipped))
            #expect(level.seed == seed, "entry \(number) seed")
            #expect(generated.skipped >= 0 && generated.skipped < Generator.candidateBound)
        }
    }

    /// The generated levels respect their band profile: the gem nodes, seams, energy and the plan length p.
    @Test func bandProfilesGemsAndPlan() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let profile: Profile = Profile.band(level.difficulty)
            let chunks: [[Int]] = CrystalQuarryRock.chunks(level)
            let bedrock: Set<Int> = Set(level.bedrock)
            var targets: Int = 0
            var cells: [Cell] = []
            for node in level.nodes {
                cells.append(node.cell)
                #expect(!bedrock.contains(chunks[node.cell.row][node.cell.column]),
                        "entry \(number) node \(node.cell.words) on the bedrock")
                if node.kind == .target {
                    targets += 1
                    #expect(node.cell.row >= 1, "entry \(number) target \(node.cell.words) in row 0")
                }
            }
            #expect(targets == profile.targets, "entry \(number) targets")
            #expect(level.nodes.count - targets == profile.otherNodes, "entry \(number) other nodes")
            #expect(cells == cells.sorted() && Set(cells).count == cells.count, "entry \(number) node order")
            #expect(level.seams.count >= 1 && level.seams.count <= 24, "entry \(number) seam count")
            var last: (a: Int, b: Int) = (-1, -1)
            for seam in level.seams {
                #expect(seam.a < seam.b, "entry \(number) seam \(seam.a)-\(seam.b)")
                #expect(seam.a > last.a || (seam.a == last.a && seam.b > last.b), "entry \(number) seam order")
                last = (seam.a, seam.b)
                let p: Cell = level.nodes[seam.a].cell
                let q: Cell = level.nodes[seam.b].cell
                let reach: Int = max(abs(p.column - q.column), abs(p.row - q.row))
                #expect((1...3).contains(reach), "entry \(number) seam reach \(reach)")
            }
            // energy = max(1, generating plan cost + slack): at least max(1, slack), and enough for the minimal plan.
            #expect(level.energy >= max(1, profile.energySlack), "entry \(number) energy")
            let plan: CrystalQuarryPlan = try #require(generated.solution.plan(level))
            let report: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: plan)
            #expect(report.wins, "entry \(number) solution")
            #expect(report.energySpent <= level.energy, "entry \(number) energy spent")
            #expect(generated.solution.length == profile.plan, "entry \(number) plan length")
            #expect(generated.solution.actions.last == .commit, "entry \(number) commit")
        }
    }

    /// An `expose gem` entry lifts first, so its whole generating plan is lifts and costs nothing: its energy is
    /// exactly max(1, slack) — 2 in bands 1 and 2, 1 in bands 3 and 4, and 1 in band 5 (slack 0, the max(1, …) rule).
    @Test func exposeGemEnergyIsSlack() throws {
        let numbers: [Int] = [1, 21, 41, 61, 81]
        let expected: [Int] = [2, 2, 1, 1, 1]
        for (offset, number) in numbers.enumerated() {
            let generated: Generated = try #require(Self.generated[number])
            #expect(Self.entry(number).emphasis == "expose gem")
            #expect(generated.level.energy == expected[offset], "entry \(number) energy")
            let slack: Int = Profile.band(generated.level.difficulty).energySlack
            #expect(generated.level.energy == max(1, slack), "entry \(number)")
        }
    }

    /// A `rotate cleavage` entry splits first on a plane whose direction differs from the level's first plane, so its
    /// cleavage set holds at least two directions.
    @Test func rotateCleavageHasTwoDirections() throws {
        let generated: Generated = try #require(Self.generated[4])
        #expect(Self.entry(4).emphasis == "rotate cleavage")
        var directions: Set<CrystalQuarryCleavage> = []
        for plane in generated.level.planes { directions.insert(plane.direction) }
        #expect(directions.count >= 2)
    }

    // MARK: - Skip reasons

    /// The accepted candidate passed every skip rule: the start does not win, the solver's plan is the band's p
    /// actions long within the work bound, nothing shorter wins, and the plan wins through the play.
    @Test func acceptedCandidatePassesSkipRules() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let p: Int = Profile.band(level.difficulty).plan
            #expect(!level.startReport.wins, "entry \(number) already won")
            #expect(generated.solution.length == p, "entry \(number) plan length")
            #expect(generated.solution.work <= CrystalQuarrySolver.workBound, "entry \(number) work")
            #expect(CrystalQuarrySolver.solve(level, maxDepth: p - 1) == nil, "entry \(number) shorter plan")
            #expect(CrystalQuarrySolver.replay(level, generated.solution.actions) != nil, "entry \(number) replay")
            #expect(CrystalQuarrySolver.replay(level, [.commit]) == nil, "entry \(number) won without a plan")
        }
    }

    /// Every candidate before the accepted one was skipped for the same previous level; across the sampled entries
    /// the skips `shorter`, `chunks`, `unsupported`, `cells` and `notMinimal` all occur. (`plan` and `replay` guard
    /// agreement between the generator, the kernel and the play and are not expected to occur.)
    @Test func earlierCandidatesSkipped() throws {
        var seen: Set<Generator.Skip> = []
        for number in Self.sampledNumbers {
            let entry: Entry = Self.entry(number)
            let accepted: Generated = try #require(Self.generated[number])
            let previous: Level? = Self.previous(number)
            var index: Int = 0
            while index < accepted.skipped {
                let result: Result<Generated, Generator.Skip> =
                    Generator.attempt(entry, index: index, previous: previous)
                switch result {
                case .success: Issue.record("entry \(number) candidate \(index) qualified before the accepted one")
                case .failure(let skip): seen.insert(skip)
                }
                index += 1
            }
        }
        let expected: [Generator.Skip] = [.shorter, .chunks, .unsupported, .cells, .notMinimal]
        for skip in expected { #expect(seen.contains(skip), "skip \(skip.rawValue) not seen") }
    }

    /// A profile with more seeds than lattice cells skips every candidate as `draw`.
    @Test func skipDrawForced() {
        let crowded: Profile = Profile(width: 4, height: 4, seeds: 17, planes: 3, plan: 2, targets: 1, otherNodes: 3,
                                       energySlack: 2, criticalNodeChance: 2, criticalSeamChance: 2)
        let found: (skips: Set<Generator.Skip>, emitted: Bool) = Self.reasons(Self.entry(1), count: 16,
                                                                             profile: crowded)
        #expect(found.skips == [.draw])
        #expect(!found.emitted)
    }

    /// A profile asking for more targets than any lattice can expose skips as `cells` and never qualifies.
    @Test func skipCellsForced() {
        let found: (skips: Set<Generator.Skip>, emitted: Bool) = Self.reasons(Self.entry(1), count: 64,
                                                                             profile: Self.bandOne(targets: 30))
        #expect(found.skips.contains(.cells))
        #expect(!found.skips.contains(.refused) && !found.skips.contains(.shorter))
        #expect(!found.emitted)
    }

    /// A profile whose energy slack exceeds the level rules' energy range (1 … 99) is refused as `refused`.
    @Test func skipRefusedForced() {
        let found: (skips: Set<Generator.Skip>, emitted: Bool) = Self.reasons(Self.entry(1), count: 64,
                                                                             profile: Self.bandOne(energySlack: 200))
        #expect(found.skips.contains(.refused))
        #expect(!found.skips.contains(.shorter) && !found.skips.contains(.notMinimal))
        #expect(!found.emitted)
    }

    // MARK: - Neighbour rule (FR-R02G2402-007)

    /// The generator's rock comparison agrees with the rock of FR-R02G2402-007.
    @Test func sameRockDirect() throws {
        let a: Level = try #require(Self.generated[1]).level
        let b: Level = try #require(Self.generated[2]).level
        #expect(Generator.sameRock(a, a))
        #expect(Generator.sameRock(b, b))
        #expect(Generator.sameRock(a, b) == Self.sameRock(a, b))
        #expect(!Generator.sameRock(a, b))
    }

    /// Consecutive generated levels never share their rock or their fingerprint.
    @Test func consecutiveRocksDiffer() throws {
        for run in Self.sampleRuns {
            var index: Int = 1
            while index < run.count {
                let before: Level = try #require(Self.generated[run[index - 1]]).level
                let after: Level = try #require(Self.generated[run[index]]).level
                #expect(!Self.sameRock(before, after), "entries \(run[index - 1]) and \(run[index])")
                #expect(before.fingerprint != after.fingerprint, "entries \(run[index - 1]) and \(run[index])")
                index += 1
            }
        }
    }

    /// With the accepted level itself as the previous one, the accepted candidate is skipped as `sameRock` and
    /// `generate` moves past it, deterministically, to a level on another rock.
    @Test func ownRockIsSkipped() throws {
        let numbers: [Int] = [1, 41]
        for number in numbers {
            let entry: Entry = Self.entry(number)
            let accepted: Generated = try #require(Self.generated[number])
            let own: Result<Generated, Generator.Skip> =
                Generator.attempt(entry, index: accepted.skipped, previous: accepted.level)
            #expect(own == .failure(.sameRock), "entry \(number)")
            let next: Generated = try Generator.generate(entry, previous: accepted.level)
            #expect(next.skipped > accepted.skipped, "entry \(number)")
            #expect(!Self.sameRock(next.level, accepted.level))
            let again: Generated = try Generator.generate(entry, previous: accepted.level)
            #expect(again == next)
        }
    }

    /// An impossible profile yields no candidate; `generate` throws `.generation(number)` after the candidate bound.
    @Test func impossibleProfileRefused() {
        let impossible: Profile = Profile(width: 4, height: 4, seeds: 17, planes: 3, plan: 2, targets: 1,
                                          otherNodes: 3, energySlack: 2, criticalNodeChance: 2, criticalSeamChance: 2)
        let entry: Entry = Self.entry(7)
        var refused: CrystalQuarryError? = nil
        do {
            _ = try Generator.generate(entry, previous: nil, profile: impossible)
        } catch {
            refused = error
        }
        #expect(refused == .generation(7))
        #expect(refused?.reasonCode == "r02-g24.generation")
    }

    // MARK: - Digest and sources

    /// The digest is deterministic and depends on the order of the levels.
    @Test func digestDeterministic() throws {
        let a: Level = try #require(Self.generated[1]).level
        let b: Level = try #require(Self.generated[2]).level
        #expect(CrystalQuarryCatalog.digest([a, b]) == CrystalQuarryCatalog.digest([a, b]))
        #expect(CrystalQuarryCatalog.digest([a, b]) != CrystalQuarryCatalog.digest([b, a]))
        #expect(CrystalQuarryCatalog.digest([a]) != CrystalQuarryCatalog.digest([a, b]))
    }

    /// The content sources hold no clock, floating point, run-time trigonometry or system randomness.
    @Test func contentSourcesHaveNoClockOrFloat() throws {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let content: URL = tests.deletingLastPathComponent().appendingPathComponent("Core/Content")
        var names: [String] = []
        for name in try FileManager.default.contentsOfDirectory(atPath: content.path) where name.hasSuffix(".swift") {
            names.append(name)
        }
        names.sort()
        #expect(names.count >= 5)
        let forbidden: [String] = ["Date(", "Double", "Float", "random()", "CFAbsoluteTime", "DispatchTime",
                                   "ContinuousClock", "SuspendingClock", "SystemRandomNumberGenerator"]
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
