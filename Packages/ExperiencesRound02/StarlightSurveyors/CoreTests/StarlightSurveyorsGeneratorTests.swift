// StarlightSurveyorsGeneratorTests — feature 542 (R02-G25-02) T-R02G2502-005 (agent C) (FR-R02G2502-001, 007, 009;
// clarifications Q1, Q2; research R2). Host checks of the level generator: the band profiles pinned to clarification
// Q2 (turnable/zooms/checkpoints/pairs/p/bright/plain/radius/near), the candidate bound 1,024 and the draw tries 64;
// the manifest budgets (8 … 11 up to 16 … 19 by band) carried into the levels with a slack of at least 5 … 9;
// generation determinism (the same entry generated twice gives equal levels, fingerprints and encodings, and the
// accepted candidate drawn again is equal); the generated levels against their band profile and manifest entry
// (turnable gimbals, consecutive zoom settings, start pose x, z in 0 … 71 and y in −10 … 10, checkpoints and pairs, one
// new lens and one designated star per pair, bright and plain star counts, near, lens radii, budget, tutorial on
// levels 1 … 3, the id `starlight-surveyors-NNN`, difficulty = band, seed = the derived candidate seed, the difficulty
// record);
// the emphasis rules (`inspect parallax` a zoom first, `rotate observatory` a turn of the lowest turnable gimbal first,
// `move sightline` of the highest, each seen as a winning plan of p turns and zooms that starts with that action;
// `align aperture` the last checkpoint's lenses at the band's radius − 4, the level's tightest; `commit alignment`
// one checkpoint more than the band's); the plan never turns back (every segment of the minimal plan between its
// locks is a shortest path with one direction per kind); bright stars glare at no locked pose; the skip reasons (every
// candidate before the accepted one is skipped, never as `plan` or `solver`; `draw`, `refused` and `shorter` forced by
// a changed profile; `sameSky` by the neighbour rule); the neighbour rule (FR-R02G2502-007): consecutive generated
// levels never share their sky or fingerprint, and with the accepted level itself as the previous one the accepted
// candidate is skipped as `sameSky`; the refusal `.generation(n)` (`r02-g25.generation`) for an impossible profile;
// and the content pipeline's sources (`Core/Content/`) hold no clock or floating point. Only a few entries per band are
// generated (cached in a `static let`), never the whole catalog. Explicit types and plain loops keep the type checker
// fast on CI. Modelled on `CrystalQuarryGeneratorTests` (feature 532).
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsGeneratorTests {
    typealias Generator = StarlightSurveyorsGenerator
    typealias Generated = StarlightSurveyorsGeneratedLevel
    typealias Profile = StarlightSurveyorsBandProfile
    typealias Level = StarlightSurveyorsLevel
    typealias Entry = StarlightSurveyorsManifestEntry
    typealias Pose = StarlightSurveyorsPose
    typealias Move = StarlightSurveyorsMove
    typealias Puzzle = StarlightSurveyorsPuzzle

    /// The sampled manifest numbers, chained in runs of consecutive numbers (each previous is the one before it).
    /// The first run covers all five emphases in band 1; the others reach `inspect parallax`, `commit alignment` and
    /// `rotate observatory` in band 2, `rotate observatory`, `align aperture` and `move sightline` in band 3,
    /// `inspect parallax` and `commit alignment` in band 4, and `align aperture` and `move sightline` in band 5.
    static let sampleRuns: [[Int]] = [[1, 2, 3, 4, 5], [21, 22, 23], [43, 44, 45], [61, 62], [84, 85]]

    /// The manifest entry of `number`.
    static func entry(_ number: Int) -> Entry {
        StarlightSurveyorsManifest.entries[number - 1]
    }

    /// The emphasis of manifest number `n` by clarification Q1 (period 5 in manifest order).
    static func expectedEmphasis(_ n: Int) -> String {
        let names: [String] = ["move sightline", "inspect parallax", "commit alignment", "rotate observatory",
                               "align aperture"]
        return names[n % 5]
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

    /// Whether two levels share their sky (FR-R02G2502-007): stars, lenses, zoom list and turnable gimbals.
    static func sameSky(_ a: Level, _ b: Level) -> Bool {
        a.stars == b.stars && a.lenses == b.lenses && a.zooms == b.zooms && a.turnable == b.turnable
    }

    /// The number of stars of `kind` in `level`.
    static func count(_ level: Level, kind: StarlightSurveyorsStar.Kind) -> Int {
        var result: Int = 0
        for star in level.stars where star.kind == kind { result += 1 }
        return result
    }

    /// The fewest turns and zooms between two poses of `level`: x and z on the 72-step circle, y and the zoom index
    /// on a line.
    static func distance(_ a: Pose, _ b: Pose, level: Level) -> Int {
        var total: Int = abs(b.y - a.y)
        let circular: [(Int, Int)] = [(a.x, b.x), (a.z, b.z)]
        for (from, to) in circular {
            var d: Int = (to - from) % Pose.stepsPerTurn
            if d < 0 { d += Pose.stepsPerTurn }
            total += min(d, Pose.stepsPerTurn - d)
        }
        let i: Int = level.zooms.firstIndex(of: a.zoom) ?? 0
        let j: Int = level.zooms.firstIndex(of: b.zoom) ?? 0
        total += abs(j - i)
        return total
    }

    /// The kind (0 … 2 a gimbal, 3 the zoom) and direction of a turn or a zoom; nil for a lock.
    static func kind(_ move: Move) -> (kind: Int, direction: Int)? {
        switch move {
        case .turn(let axis, let step): return (axis.rawValue, step.rawValue)
        case .zoom(let step): return (3, step.rawValue)
        case .lock: return nil
        }
    }

    /// The puzzle positions after each move of `moves` from the start (start first); nil when a move is refused.
    static func positions(_ level: Level, _ moves: [Move]) -> [Puzzle.Position]? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: Puzzle.Position = puzzle.initialState
        var result: [Puzzle.Position] = [state]
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
            result.append(state)
        }
        return result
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

    /// The band 1 profile with some values changed.
    static func bandOne(turnable: Int = 2, zooms: Int = 2, plain: Int = 4, radius: Int = 16) -> Profile {
        Profile(turnable: turnable, zooms: zooms, checkpoints: 1, pairs: 1, plan: 3, bright: 1, plain: plain,
                radius: radius, near: 16)
    }

    /// A profile no candidate can draw: no turnable gimbal and one zoom setting leave the plan no legal move.
    static var noMove: Profile { bandOne(turnable: 0, zooms: 1) }

    // MARK: - Band profiles and manifest budgets (clarification Q2)

    /// The band profiles hold the values of clarification Q2 (a value changed by research R4 is written back there
    /// and here in the same commit); the candidate bound is 1,024 and the bright-star draw tries 64.
    @Test func bandProfilesPinned() {
        let turnable: [Int] = [2, 2, 3, 3, 3]
        let zooms: [Int] = [2, 3, 3, 4, 5]
        let checkpoints: [Int] = [1, 2, 2, 3, 3]
        let pairs: [Int] = [1, 1, 2, 2, 2]
        let plans: [Int] = [3, 4, 5, 6, 7]
        let bright: [Int] = [1, 1, 2, 2, 3]
        let plain: [Int] = [4, 5, 6, 7, 8]
        let radii: [Int] = [16, 14, 12, 10, 8]
        let nears: [Int] = [16, 32, 48, 64, 64]
        for band in 1...5 {
            let profile: Profile = Profile.band(band)
            let index: Int = band - 1
            #expect(profile.turnable == turnable[index], "band \(band) turnable")
            #expect(profile.zooms == zooms[index], "band \(band) zooms")
            #expect(profile.checkpoints == checkpoints[index], "band \(band) checkpoints")
            #expect(profile.pairs == pairs[index], "band \(band) pairs")
            #expect(profile.plan == plans[index], "band \(band) plan")
            #expect(profile.bright == bright[index], "band \(band) bright")
            #expect(profile.plain == plain[index], "band \(band) plain")
            #expect(profile.radius == radii[index], "band \(band) radius")
            #expect(profile.near == nears[index], "band \(band) near")
        }
        #expect(Generator.candidateBound == 1_024)
        #expect(Generator.drawTries == 64)
        #expect(StarlightSurveyorsCatalog.catalogID == "starlight-surveyors")
    }

    /// The manifest budgets lie in their band's range (8 … 11, 10 … 13, 12 … 15, 14 … 17, 16 … 19), so the slack over
    /// the band's plan length is at least 5, 6, 7, 8, 9; the emphasis repeats with period 5.
    @Test func manifestBudgets() {
        let entries: [Entry] = StarlightSurveyorsManifest.entries
        #expect(entries.count == 100)
        for index in 0..<entries.count {
            let entry: Entry = entries[index]
            let band: Int = index / 20 + 1
            #expect(entry.number == index + 1, "entry \(index + 1) number")
            #expect(entry.band == band, "entry \(entry.number) band")
            let low: Int = 6 + 2 * band
            #expect(entry.budget >= low && entry.budget <= low + 3, "entry \(entry.number) budget \(entry.budget)")
            #expect(entry.budget - Profile.band(band).plan >= band + 4, "entry \(entry.number) slack")
            #expect(entry.emphasis == Self.expectedEmphasis(entry.number), "entry \(entry.number) emphasis")
        }
    }

    // MARK: - Generation

    /// Every sampled entry generates, for its own entry and within the candidate bound.
    @Test func sampled() {
        for number in Self.sampledNumbers {
            let generated: Generated? = Self.generated[number]
            #expect(generated != nil, "entry \(number) refused")
            #expect(generated?.entry == Self.entry(number), "entry \(number) entry")
            if let skipped = generated?.skipped {
                #expect(skipped >= 0 && skipped < Generator.candidateBound, "entry \(number) skipped")
            }
        }
    }

    /// Generating the same entry twice gives equal levels, fingerprints and encodings; the accepted candidate drawn
    /// again is equal.
    @Test func deterministic() throws {
        let numbers: [Int] = [1, 21, 61, 85]
        for number in numbers {
            let previous: Level? = Self.previous(number)
            let first: Generated = try Generator.generate(Self.entry(number), previous: previous)
            let second: Generated = try Generator.generate(Self.entry(number), previous: previous)
            #expect(first == second, "entry \(number)")
            #expect(first.level.fingerprint == second.level.fingerprint)
            #expect(first.level.encoded() == second.level.encoded())
            #expect(first.level == Self.generated[number]?.level)
            let again: Result<Generated, Generator.Skip> =
                Generator.attempt(Self.entry(number), index: first.skipped, previous: previous)
            #expect(again == .success(first), "entry \(number)")
        }
    }

    /// The generated levels respect their manifest entry: budget, tutorial, id, difficulty and the derived seed.
    @Test func manifestIdentity() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let entry: Entry = Self.entry(number)
            let level: Level = generated.level
            #expect(level.budget == entry.budget, "entry \(number) budget")
            #expect(level.tutorial == (number <= 3), "entry \(number) tutorial")
            #expect(level.id == String(format: "starlight-surveyors-%03d", number), "entry \(number) id")
            #expect(level.difficulty == entry.band, "entry \(number) difficulty")
            let seed: UInt64 = SeedDerivation.derive(entry.plannedSeed, index: UInt64(generated.skipped))
            #expect(level.seed == seed, "entry \(number) seed")
        }
    }

    /// The generated levels respect their band profile: gimbals, zoom list, start pose, checkpoints and pairs, one
    /// new lens and one designated star per pair, star counts by kind, near.
    @Test func bandProfilesSky() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let entry: Entry = Self.entry(number)
            let level: Level = generated.level
            let profile: Profile = Profile.band(entry.band)
            #expect(level.turnable.count == profile.turnable, "entry \(number) turnable")
            #expect(level.turnable == level.turnable.sorted(), "entry \(number) turnable order")
            #expect(level.zooms.count == profile.zooms, "entry \(number) zooms")
            let first: Int = try #require(Level.zoomSettings.firstIndex(of: level.zooms[0]))
            #expect(first + level.zooms.count <= Level.zoomSettings.count, "entry \(number) zoom list end")
            if first + level.zooms.count <= Level.zoomSettings.count {
                let consecutive: [Int] = Array(Level.zoomSettings[first..<(first + level.zooms.count)])
                #expect(level.zooms == consecutive, "entry \(number) zoom list")
            }
            #expect(level.zooms.contains(level.start.zoom), "entry \(number) start zoom")
            #expect(level.zoom == level.start.zoom, "entry \(number) zoom")
            #expect(Pose.angles.contains(level.start.x), "entry \(number) start x")
            #expect(Pose.angles.contains(level.start.z), "entry \(number) start z")
            #expect(level.start.y >= -10 && level.start.y <= 10, "entry \(number) start y")
            let extra: Int = entry.emphasis == "commit alignment" ? 1 : 0
            #expect(level.checkpoints.count == profile.checkpoints + extra, "entry \(number) checkpoints")
            var stars: Set<Int> = []
            var lenses: Set<Int> = []
            var pairCount: Int = 0
            for checkpoint in level.checkpoints {
                #expect(checkpoint.count == profile.pairs, "entry \(number) pairs")
                for pair in checkpoint {
                    pairCount += 1
                    stars.insert(pair.star)
                    lenses.insert(pair.lens)
                    #expect(level.stars[pair.star].kind == .designated, "entry \(number) pair star kind")
                }
            }
            #expect(stars.count == pairCount, "entry \(number) one designated star per pair")
            #expect(lenses.count == pairCount, "entry \(number) one lens per pair")
            #expect(level.lenses.count == pairCount, "entry \(number) lenses")
            #expect(Self.count(level, kind: .designated) == pairCount, "entry \(number) designated")
            #expect(Self.count(level, kind: .bright) == profile.bright, "entry \(number) bright")
            #expect(Self.count(level, kind: .plain) == profile.plain, "entry \(number) plain")
            #expect(level.stars.count <= 19, "entry \(number) star count")
            #expect(level.near == profile.near, "entry \(number) near")
        }
    }

    /// The minimal plan is the band's p turns and zooms within the work bound, one lock per checkpoint, then the
    /// commit; nothing shorter wins; it replays through the puzzle contract to a solved position; the difficulty
    /// record agrees with the level, the profile and the budget.
    @Test func bandProfilesPlanAndDifficulty() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let profile: Profile = Profile.band(level.difficulty)
            let solution: StarlightSurveyorsSolution = generated.solution
            let p: Int = profile.plan
            #expect(!level.startReport.wins, "entry \(number) already won")
            #expect(solution.length == p, "entry \(number) plan length")
            #expect(solution.moves.count == p + level.checkpoints.count, "entry \(number) moves")
            #expect(solution.actions.count == solution.moves.count + 1, "entry \(number) actions")
            #expect(solution.actions.last == .commit, "entry \(number) commit")
            #expect(solution.actions == StarlightSurveyorsSolver.actions(solution.moves), "entry \(number) actions")
            #expect(solution.work <= StarlightSurveyorsSolver.workBound, "entry \(number) work")
            #expect(StarlightSurveyorsSolver.solve(level, maxDepth: p - 1) == nil, "entry \(number) shorter plan")
            let states: [Puzzle.Position] = try #require(Self.positions(level, solution.moves), "entry \(number)")
            let last: Puzzle.Position = try #require(states.last)
            #expect(Puzzle(level: level).isSolved(last), "entry \(number) not solved")
            let difficulty: StarlightSurveyorsDifficulty = generated.difficulty
            #expect(difficulty == StarlightSurveyorsDifficulty(level: level, solution: solution), "entry \(number)")
            #expect(difficulty.witnessLength == p, "entry \(number) witness length")
            #expect(difficulty.turns + difficulty.zooms == p, "entry \(number) turns and zooms")
            #expect(difficulty.checkpoints == level.checkpoints.count, "entry \(number) checkpoints")
            #expect(difficulty.pairs == level.checkpoints.count * profile.pairs, "entry \(number) pairs")
            #expect(difficulty.designatedStars == difficulty.pairs, "entry \(number) designated stars")
            #expect(difficulty.lenses == difficulty.pairs, "entry \(number) lenses")
            #expect(difficulty.brightStars == profile.bright, "entry \(number) bright stars")
            #expect(difficulty.plainStars == profile.plain, "entry \(number) plain stars")
            #expect(difficulty.turnable == profile.turnable, "entry \(number) turnable")
            #expect(difficulty.zoomSettings == profile.zooms, "entry \(number) zoom settings")
            #expect(difficulty.budgetSlack == level.budget - p, "entry \(number) slack")
            #expect(difficulty.budgetSlack >= level.difficulty + 4, "entry \(number) slack floor")
            #expect(difficulty.countsByDepth.count == p, "entry \(number) counts by depth")
            #expect(difficulty.work == solution.work, "entry \(number) difficulty work")
        }
    }

    // MARK: - Emphasis rules (clarification Q1)

    /// `align aperture` gives the last checkpoint's lenses the band's radius − 4, the level's tightest; every other
    /// lens (and every lens of another emphasis) has the band's radius.
    @Test func emphasisTightestRadius() throws {
        var seen: Int = 0
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let radius: Int = Profile.band(level.difficulty).radius
            let tight: Bool = Self.entry(number).emphasis == "align aperture"
            if tight { seen += 1 }
            var lastLenses: Set<Int> = []
            let lastCheckpoint: [StarlightSurveyorsPair] = try #require(level.checkpoints.last)
            for pair in lastCheckpoint { lastLenses.insert(pair.lens) }
            var smallest: Int = Int.max
            for index in 0..<level.lenses.count {
                let expected: Int = tight && lastLenses.contains(index) ? radius - 4 : radius
                #expect(level.lenses[index].radius == expected, "entry \(number) lens \(index + 1) radius")
                smallest = min(smallest, level.lenses[index].radius)
            }
            #expect(smallest == (tight ? radius - 4 : radius), "entry \(number) tightest")
            #expect(generated.difficulty.smallestRadius == smallest, "entry \(number) smallest radius")
        }
        #expect(seen >= 3, "align aperture entries sampled")
    }

    /// `commit alignment` gives the level one checkpoint more than the band's.
    @Test func emphasisExtraCheckpoint() throws {
        var seen: Int = 0
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let profile: Profile = Profile.band(generated.level.difficulty)
            if Self.entry(number).emphasis == "commit alignment" {
                seen += 1
                #expect(generated.level.checkpoints.count == profile.checkpoints + 1, "entry \(number)")
            } else {
                #expect(generated.level.checkpoints.count == profile.checkpoints, "entry \(number)")
            }
        }
        #expect(seen >= 3, "commit alignment entries sampled")
    }

    /// The emphasis fixes the generating plan's first action (`inspect parallax` a zoom, `rotate observatory` a turn
    /// of the lowest turnable gimbal, `move sightline` of the highest). No checkpoint is locked at the start (the
    /// checkpoints sit after actions 1 … p), so after that first action, in one of its directions, the rest of a
    /// winning plan of p turns and zooms remains: the level started from the pose after it, with one action less,
    /// is solved in p − 1.
    @Test func emphasisFirstAction() throws {
        var seen: Int = 0
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let emphasis: String = Self.entry(number).emphasis
            let lowest: StarlightSurveyorsAxis = try #require(level.turnable.first)
            let highest: StarlightSurveyorsAxis = try #require(level.turnable.last)
            var firsts: [Move] = []
            switch emphasis {
            case "inspect parallax": firsts = [.zoom(.down), .zoom(.up)]
            case "rotate observatory": firsts = [.turn(lowest, .down), .turn(lowest, .up)]
            case "move sightline": firsts = [.turn(highest, .down), .turn(highest, .up)]
            default: continue
            }
            seen += 1
            let p: Int = Profile.band(level.difficulty).plan
            let puzzle: Puzzle = Puzzle(level: level)
            var found: Bool = false
            for move in firsts {
                guard let next = puzzle.apply(move, to: puzzle.initialState) else { continue }
                let pose: Pose = next.pose
                let after: Level = try Level(
                    id: level.id, seed: level.seed, difficulty: level.difficulty, stars: level.stars,
                    lenses: level.lenses, near: level.near, zooms: level.zooms, zoom: pose.zoom,
                    start: (x: pose.x, y: pose.y, z: pose.z), turnable: level.turnable,
                    checkpoints: level.checkpoints, budget: level.budget - 1, tutorial: level.tutorial,
                    refusingStartWin: false)
                if let rest = StarlightSurveyorsSolver.solve(after, maxDepth: p - 1), rest.length == p - 1 {
                    found = true
                }
            }
            #expect(found, "entry \(number) (\(emphasis)) has no winning plan of \(p) starting with its action")
        }
        #expect(seen >= 6, "first-action entries sampled")
    }

    // MARK: - Plan shape and glare

    /// The plan never turns back: every segment of the minimal plan between the start and its locks (and after the
    /// last lock, none) is a shortest path between its poses, each kind (gimbal or zoom) used in one direction only.
    @Test func planNeverTurnsBack() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let moves: [Move] = generated.solution.moves
            let states: [Puzzle.Position] = try #require(Self.positions(level, moves), "entry \(number)")
            #expect(moves.last == .lock, "entry \(number) ends with a lock")
            var segmentStart: Pose = level.start
            var steps: Int = 0
            var directions: [Int: Int] = [:]
            for index in 0..<moves.count {
                if let step = Self.kind(moves[index]) {
                    steps += 1
                    if let earlier = directions[step.kind] {
                        #expect(earlier == step.direction, "entry \(number) kind \(step.kind) turns back")
                    }
                    directions[step.kind] = step.direction
                } else {
                    let pose: Pose = states[index + 1].pose
                    #expect(steps == Self.distance(segmentStart, pose, level: level),
                            "entry \(number) segment before lock \(states[index + 1].locks.count)")
                    segmentStart = pose
                    steps = 0
                    directions = [:]
                }
            }
        }
    }

    /// Bright stars glare at no locked pose: at every lock of the minimal plan the checkpoint passes alone (every
    /// pair inside its lens, no glare entry) and the committed report wins.
    @Test func brightStarsGlareAtNoLockedPose() throws {
        for number in Self.sampledNumbers {
            let generated: Generated = try #require(Self.generated[number])
            let level: Level = generated.level
            let states: [Puzzle.Position] =
                try #require(Self.positions(level, generated.solution.moves), "entry \(number)")
            let last: Puzzle.Position = try #require(states.last)
            #expect(last.locks.count == level.checkpoints.count, "entry \(number) locks")
            for k in 0..<last.locks.count {
                let report: StarlightSurveyorsCheckpointReport =
                    StarlightSurveyorsSky.checkpointReport(level, checkpoint: k, pose: last.locks[k], locked: true)
                #expect(report.glare.isEmpty, "entry \(number) checkpoint \(k + 1) glares")
                for pair in report.pairs {
                    #expect(pair.insideLens, "entry \(number) checkpoint \(k + 1) pair \(pair.pair + 1)")
                }
                #expect(StarlightSurveyorsSolver.passes(level, checkpoint: k, pose: last.locks[k]),
                        "entry \(number) checkpoint \(k + 1) does not pass")
            }
            let report: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: last.pose,
                                                                                locks: last.locks)
            #expect(report.wins, "entry \(number) commit")
        }
    }

    // MARK: - Skip reasons

    /// Every candidate before the accepted one was skipped for the same previous level, never as `plan` (the
    /// generating plan wins its own commit by construction, research R2) nor `solver` (the generating plan bounds
    /// the solver's depth by p and its work stays far below the bound, clarification Q3).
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
        #expect(!seen.contains(.plan), "a generating plan failed its own commit")
        #expect(!seen.contains(.solver), "the solver found no plan of p within its work bound")
    }

    /// A profile with no turnable gimbal and one zoom setting leaves the plan no legal move: every candidate is
    /// skipped as `draw`.
    @Test func skipDrawForced() {
        let found: (skips: Set<Generator.Skip>, emitted: Bool) = Self.reasons(Self.entry(2), count: 16,
                                                                             profile: Self.noMove)
        #expect(found.skips == [.draw])
        #expect(!found.emitted)
    }

    /// A profile of 30 plain stars (32 in all, the kernel allows 24) is refused by the level's initializer.
    @Test func skipRefusedForced() {
        let found: (skips: Set<Generator.Skip>, emitted: Bool) = Self.reasons(Self.entry(1), count: 16,
                                                                             profile: Self.bandOne(plain: 30))
        #expect(found.skips.contains(.refused))
        #expect(!found.skips.contains(.plan) && !found.skips.contains(.shorter) && !found.skips.contains(.solver))
        #expect(!found.emitted)
    }

    /// A lens of radius 60 passes at poses far from the generating plan's: the solver finds plans shorter than p
    /// and the candidate is skipped as `shorter`.
    @Test func skipShorterForced() {
        let found: (skips: Set<Generator.Skip>, emitted: Bool) = Self.reasons(Self.entry(1), count: 32,
                                                                             profile: Self.bandOne(radius: 60))
        #expect(found.skips.contains(.shorter))
        #expect(!found.skips.contains(.plan))
    }

    // MARK: - Neighbour rule (FR-R02G2502-007)

    /// Consecutive generated levels never share their sky or their fingerprint.
    @Test func consecutiveSkiesDiffer() throws {
        for run in Self.sampleRuns {
            var index: Int = 1
            while index < run.count {
                let before: Level = try #require(Self.generated[run[index - 1]]).level
                let after: Level = try #require(Self.generated[run[index]]).level
                #expect(!Self.sameSky(before, after), "entries \(run[index - 1]) and \(run[index])")
                #expect(before.fingerprint != after.fingerprint, "entries \(run[index - 1]) and \(run[index])")
                index += 1
            }
        }
    }

    /// With the accepted level itself as the previous one, the accepted candidate is skipped as `sameSky` and
    /// `generate` moves past it, deterministically, to a level on another sky.
    @Test func ownSkyIsSkipped() throws {
        let numbers: [Int] = [1, 43]
        for number in numbers {
            let entry: Entry = Self.entry(number)
            let accepted: Generated = try #require(Self.generated[number])
            let own: Result<Generated, Generator.Skip> =
                Generator.attempt(entry, index: accepted.skipped, previous: accepted.level)
            #expect(own == .failure(.sameSky), "entry \(number)")
            let next: Generated = try Generator.generate(entry, previous: accepted.level)
            #expect(next.skipped > accepted.skipped, "entry \(number)")
            #expect(!Self.sameSky(next.level, accepted.level), "entry \(number)")
            #expect(next.level.fingerprint != accepted.level.fingerprint, "entry \(number)")
            let again: Generated = try Generator.generate(entry, previous: accepted.level)
            #expect(again == next, "entry \(number)")
        }
    }

    /// An impossible profile yields no candidate; `generate` throws `.generation(number)` after the candidate bound.
    @Test func impossibleProfileRefused() {
        let entry: Entry = Self.entry(7)
        var refused: StarlightSurveyorsError? = nil
        do {
            _ = try Generator.generate(entry, previous: nil, profile: Self.noMove)
        } catch {
            refused = error
        }
        #expect(refused == .generation(7))
        #expect(refused?.reasonCode == "r02-g25.generation")
    }

    // MARK: - Sources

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
        let functions: [String] = ["\\bsin\\(", "\\bcos\\(", "\\btan\\(", "\\bsqrt\\(", "\\batan2\\("]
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
