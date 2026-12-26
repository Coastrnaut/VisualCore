// PendulumTimeglassProbeTests — feature R03-G19-03 (tasks T-R03G1903-008, 023, 024, 025, 026; research D14, D16,
// §Tuning), modelled on Wavefront Weaver's probe. Runs the compiler's own candidate step (generate, repair, start,
// build, accept, the idea check; the seen set is empty, so `duplicate` is never reached) on each standard band shape,
// attempt k of band index b from `SeededRandom(seed: derive(0x1903 ^ b, index: k))` (the spec's grounding seeds). By
// default (CI and every `host-core*` run) a band stops at 20 accepted or 1,000 attempts (model 56, 128, 539, 213 and
// 546 attempts); with `VC_PROBE_FULL=1` it runs exactly 1,000 attempts (the grounding of research §Tuning, model
// accepted 404, 135, 43, 106 and 32). As each band finishes it prints one line, band index first:
//
//   PROBE band <b> <name> attempts=… accepted=… rejected=[<reason>:<n> …] moves=[<n>:<count> …] median=…
//   repairs=[<n>:<count> …] repairsMax=… repairKinds=[first:<n> last:<n> lock:<n>] probeStartSynced=…
//   workMedian=… workMax=… certificateMax=… drafts=… positionsChecked=… judgeChecked=…
//   firstToggleChecked=… goalChecked=… walkChecked=… keyImages=… keySeconds=… seconds=… model=[…]
//
// with the model's row last in `model=` (the g1903 lead scripts, `probe_rows.py`: the probe rows of both modes; the
// until-20 row by default, the 1,000-attempt row under `VC_PROBE_FULL=1`). `seconds` is the time spent in the
// candidate step alone, `keySeconds` the time of re-computing the geometry key of every accepted candidate (two key
// images each). `repairKinds` counts the rounds of every repair loop that settled; `probeStartSynced` counts the
// attempts whose last probe round met a synchronizing probe start (the model's 194, 136, 100, 22 and 42 per 1,000).
//
// Every oracle runs on the candidate loop's own drafts (R03-G17-03 T-044): before each attempt the probe copies the
// generator (a value type) and runs the same stages one by one on the copy (`generate`, `repaired`, `started`, the
// "pt-key" level, `accept`, `ideas`), asserting that the stages and `candidate` give the same reason or the same
// accepted value and leave equal generators. On the way the repair loop is replayed round by round through `probe`,
// `CurriculumDraw.competitor`, `schedule(_:values:)` and `repair` (the same rounds, kinds and result as `repaired`),
// and every round's recipe is checked: on its probe level, `draftPositions` against `PendulumTimeglassRun.positions`
// and `TimeglassFixtures.plainPositions`, `draftJudge` against `physicalJudge` for the hidden schedule and, when the
// probe is ambiguous, the competitor, `firstToggle` and `probeStart` against the run's first listed toggle and its
// application, `goal`, `values` and `schedule(_:values:)` against the run and `TimeglassSolverFixtures.values`; on a
// synchronizing probe start, that `draftJudge` synchronizes there and `probe` names that start as the one competitor.
// After the repair the hidden schedule still synchronizes; for each accepted level the witness target is the hidden
// schedule, its moves are at most the drawn walk length with an even difference, and the move count is the Hamming
// distance of start and target. It asserts only that every band accepts at least one candidate, that every oracle
// agrees and that no unreachable reason of research D14 occurs (probe `invalidLevel`, `uncertified`, `targetFails`,
// `unsolvable`, `undecided`; `walk`; acceptance `trivial`, `overBudget`, `noContrast`, `uncertified`, `unsolvable`,
// `undecided`, `targetFails`); the figures are read from the log (no wall-clock assertion).
//
// With `VC_WRITE_CURRICULUM` set ("1" names the module resource, any other value is an output path) `writeCurriculum`
// compiles the standard manifest once through `compile(_:onBand:)`, printing `PROBE compile band <b> seconds=<s>
// attempts=… rejections=[…]` after each band; then the digest (`PROBE curriculum-digest <value>`), `PROBE
// curriculum-model-digest equal|differ` against the model's 1a6bfd92…, every digest line as `PROBE curriculum-line
// <index> <line>` (0-based), the slot-2 attempts, pt-003's line start and pt-100's line end beside the model's, the
// entry count, the rejection totals and the byte count, and writes the canonical bytes; this is the only way the
// stored resource is made (T-R03G1903-026). Without the switch that test does nothing.

import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PendulumTimeglassCore

@Suite struct PendulumTimeglassProbeTests {
    typealias Compiler = PendulumTimeglassCompiler
    typealias Run = PendulumTimeglassRun

    /// The acceptances wanted per band before the default probe stops.
    static let wanted: Int = 20

    /// The attempts per band: the default probe's limit and the full grounding's exact count.
    static let attemptLimit: Int = 1_000

    /// True under `VC_PROBE_FULL=1`: every band runs exactly ``attemptLimit`` attempts.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// The model's catalog digest (research D12; a labelled model constant, never a pin).
    static let modelDigest: String = "1a6bfd925a7e67c4f67e0becf22c8c309ad59a30cc99d5bb7df829aae4411a6b"

    /// The model's until-20 row per band (the default mode; `g1903` probe rows, reasons sorted).
    static let modelUntilWanted: [String] = [
        "attempts=56 accepted=20 rejected=[ambiguous:36] moves=[1:8 2:12] median=2.0 repairs=[0:20]"
            + " repairKinds=[first:0 last:0 lock:0] probeStartSynced=12 workMedian=7.0 workMax=15 certificateMax=8"
            + " drafts=56",
        "attempts=128 accepted=20 rejected=[ambiguous:57 clash:48 outOfBand:3] moves=[2:11 3:8 4:1] median=2.0"
            + " repairs=[0:20] repairKinds=[first:0 last:0 lock:0] probeStartSynced=15 workMedian=15.0 workMax=31"
            + " certificateMax=16 drafts=80",
        "attempts=539 accepted=20 rejected=[ambiguous:328 clash:175 outOfBand:16] moves=[3:15 4:4 5:1] median=3.0"
            + " repairs=[0:12 1:8] repairKinds=[first:1 last:9 lock:0] probeStartSynced=54 workMedian=36.0"
            + " workMax=85 certificateMax=43 drafts=364",
        "attempts=213 accepted=20 rejected=[ambiguous:50 clash:46 invalidLevel:9 outOfBand:88]"
            + " moves=[4:13 5:4 6:2 7:1] median=4.0 repairs=[0:14 1:5 2:1] repairKinds=[first:9 last:16 lock:101]"
            + " probeStartSynced=6 workMedian=43.0 workMax=271 certificateMax=136 drafts=167",
        "attempts=546 accepted=20 rejected=[ambiguous:222 blocked:21 clash:188 invalidLevel:1 outOfBand:94]"
            + " moves=[6:15 7:5] median=6.0 repairs=[0:5 1:12 2:3] repairKinds=[first:7 last:23 lock:124]"
            + " probeStartSynced=17 workMedian=125.0 workMax=249 certificateMax=125 drafts=337",
    ]

    /// The model's 1,000-attempt grounding row per band (research "Band table and probe numbers"), reasons sorted.
    static let modelFull: [String] = [
        "attempts=1000 accepted=404 rejected=[ambiguous:596] moves=[1:201 2:203] median=2.0 repairs=[0:404]"
            + " repairKinds=[first:0 last:0 lock:0] probeStartSynced=194 workMedian=7.0 workMax=15"
            + " certificateMax=8 drafts=1000",
        "attempts=1000 accepted=135 rejected=[ambiguous:469 clash:360 invalidLevel:11 outOfBand:25]"
            + " moves=[2:90 3:41 4:4] median=2.0 repairs=[0:135] repairKinds=[first:0 last:0 lock:0]"
            + " probeStartSynced=136 workMedian=15.0 workMax=31 certificateMax=16 drafts=640",
        "attempts=1000 accepted=43 rejected=[ambiguous:604 clash:329 outOfBand:24] moves=[3:29 4:9 5:5] median=3.0"
            + " repairs=[0:25 1:17 2:1] repairKinds=[first:5 last:19 lock:0] probeStartSynced=100"
            + " workMedian=43.0 workMax=271 certificateMax=136 drafts=671",
        "attempts=1000 accepted=106 rejected=[ambiguous:241 clash:246 invalidLevel:32 outOfBand:375]"
            + " moves=[4:65 5:32 6:6 7:3] median=4.0 repairs=[0:59 1:40 2:7] repairKinds=[first:39 last:73 lock:429]"
            + " probeStartSynced=22 workMedian=31.0 workMax=271 certificateMax=136 drafts=754",
        "attempts=1000 accepted=32 rejected=[ambiguous:420 blocked:35 clash:345 invalidLevel:3 outOfBand:165]"
            + " moves=[6:23 7:8 9:1] median=6.0 repairs=[0:9 1:19 2:4] repairKinds=[first:12 last:43 lock:216]"
            + " probeStartSynced=42 workMedian=125.0 workMax=435 certificateMax=218 drafts=620",
    ]

    /// The model's full compilation per band (research "Full model compilation", `catalog.py`), reasons sorted.
    static let modelCompile: [String] = [
        "attempts=47 rejections=[ambiguous:28 duplicate:1]",
        "attempts=120 rejections=[ambiguous:50 clash:47 invalidLevel:2 outOfBand:3]",
        "attempts=427 rejections=[ambiguous:273 clash:130 outOfBand:6]",
        "attempts=171 rejections=[ambiguous:39 clash:46 invalidLevel:6 outOfBand:62]",
        "attempts=354 rejections=[ambiguous:152 blocked:9 clash:122 invalidLevel:1 outOfBand:52]",
    ]

    /// The model's catalog rejection totals (research "Full model compilation"), reasons sorted.
    static let modelRejections: String =
        "[ambiguous:542 blocked:9 clash:345 duplicate:1 invalidLevel:9 outOfBand:123]"

    /// The model's accepted attempt of each band's slot 2 (research "Full model compilation").
    static let modelSlotTwoAttempts: [Int] = [0, 4, 7, 7, 0]

    /// The model's start of pt-003's digest line (the first generated level).
    static let modelLineThreeStart: String = "b8f4ddb3c1330a48f809"

    /// The model's end of pt-100's digest line.
    static let modelLineHundredEnd: String = " 9 1,2|0,1,2|1,2|0,1,2|1,2"

    /// The probe-stage reasons research D14 proves unreachable for a draft.
    static let unreachableProbe: Set<String> = ["invalidLevel", "uncertified", "targetFails", "unsolvable",
                                                "undecided"]

    /// The acceptance-stage reasons research D14 proves unreachable for a draft.
    static let unreachableAcceptance: Set<String> = ["trivial", "overBudget", "noContrast", "uncertified",
                                                     "unsolvable", "undecided", "targetFails"]

    /// The output path of the write switch, or nil ("1" names the module resource).
    static let writePath: String? = {
        guard let value = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !value.isEmpty else {
            return nil
        }
        if value != "1" { return value }
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let resource: URL = tests.deletingLastPathComponent().appendingPathComponent("Core")
            .appendingPathComponent("Resources")
            .appendingPathComponent(PendulumTimeglassCurriculum.resourceName + ".json")
        return resource.path
    }()

    // MARK: Figures

    /// The counters of one band's probe run.
    struct Tally {
        /// Candidate attempts made.
        var attempts: Int = 0
        /// Rejections by reason.
        var rejections: [String: Int] = [:]
        /// Move counts of the accepted candidates.
        var moves: [Int] = []
        /// Repair rounds of the accepted candidates.
        var repairs: [Int] = []
        /// Repair kinds ("first", "last", "lock") over every repair loop that settled.
        var repairKinds: [String: Int] = [:]
        /// Attempts whose last probe round met a synchronizing probe start.
        var probeStartSynced: Int = 0
        /// Solver work of the accepted candidates.
        var works: [Int] = []
        /// The largest certificate (entries) of an accepted witness.
        var certificateMax: Int = 0
        /// Attempts whose draft succeeded (blocked and clashing drafts excluded).
        var drafts: Int = 0
        /// Position tables compared with the run and the plain reference (one per built probe level).
        var positionsChecked: Int = 0
        /// Judgements compared with `physicalJudge` or checked to synchronize (hidden schedules and competitors).
        var judgeChecked: Int = 0
        /// First toggles (and probe starts) compared with the run.
        var firstToggleChecked: Int = 0
        /// Goal vectors compared with the run and the plain values.
        var goalChecked: Int = 0
        /// Accepted levels checked against the drawn walk length and the Hamming distance.
        var walkChecked: Int = 0
        /// Geometry-key images re-computed (two per accepted candidate).
        var keyImages: Int = 0
        /// Time spent re-computing the keys.
        var keyTime: Duration = .zero
        /// Time spent in the candidate step.
        var candidateTime: Duration = .zero
    }

    /// The outcome of the stages run one by one.
    enum Staged {
        /// Refused at `stage` with this reason.
        case rejected(stage: String, reason: String)
        /// Accepted with these values.
        case accepted(Staging)
    }

    /// The values of a candidate the stages accepted.
    struct Staging {
        /// The repaired recipe with its walked start.
        let recipe: TimeglassRecipe
        /// The acceptance witness.
        let witness: TimeglassWitness
        /// The repair rounds.
        let repairs: Int
        /// The drawn walk length.
        let walk: Int
        /// The "pt-key" level at budget 40.
        let level: PendulumTimeglassLevel
    }

    /// The repair loop replayed round by round: the settled recipe with its rounds and kinds, or the reason.
    struct Replayed {
        /// The settled recipe, or nil when refused.
        var recipe: TimeglassRecipe?
        /// The refusal, or nil when settled.
        var reason: String?
        /// The rounds made.
        var rounds: Int = 0
        /// The kind of each round.
        var kinds: [String] = []
        /// True when the last probe round met a synchronizing probe start.
        var lastSynced: Bool = false
    }

    /// The median of `values` (0 for none).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// Seconds of `duration` as a `Double`.
    static func value(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }

    /// `duration` in seconds with `digits` decimals.
    static func text(_ duration: Duration, digits: Int = 2) -> String {
        String(format: "%.\(digits)f", value(duration))
    }

    /// `[<key>:<count> …]` of `counts`, keys in ascending order.
    static func histogram(_ counts: [String: Int]) -> String {
        var parts: [String] = []
        for key in counts.keys.sorted() { parts.append("\(key):\(counts[key] ?? 0)") }
        return "[" + parts.joined(separator: " ") + "]"
    }

    /// `[<value>:<count> …]` of `values`, values in ascending order.
    static func histogram(_ values: [Int]) -> String {
        var counts: [Int: Int] = [:]
        for item in values { counts[item, default: 0] += 1 }
        var parts: [String] = []
        for key in counts.keys.sorted() { parts.append("\(key):\(counts[key] ?? 0)") }
        return "[" + parts.joined(separator: " ") + "]"
    }

    /// True when `judgement` is `.synced`.
    static func isSynced(_ judgement: TimeglassJudgement) -> Bool {
        if case .synced = judgement { return true }
        return false
    }

    /// The number of hold entries of the free pendulums in which `first` and `second` differ on `level`.
    static func hamming(_ level: PendulumTimeglassLevel, _ first: TimeglassSchedule,
                        _ second: TimeglassSchedule) -> Int {
        let one: [Int] = TimeglassSolverFixtures.values(level, first)
        let two: [Int] = TimeglassSolverFixtures.values(level, second)
        var count: Int = 0
        for index in 0..<min(one.count, two.count) where one[index] != two[index] { count += 1 }
        return count + abs(one.count - two.count)
    }

    // MARK: Oracles

    /// The level-free helpers of `recipe` against the run on its probe level: positions, the hidden judgement, the
    /// first toggle and probe start, the goal and the value maps. A synchronizing probe start is checked to
    /// synchronize under `draftJudge` and to be the one competitor `probe` names.
    static func checkRecipe(_ recipe: TimeglassRecipe, tag: String, tally: inout Tally) {
        let toggle: TimeglassToggle? = Compiler.firstToggle(recipe)
        let start: TimeglassSchedule? = Compiler.probeStart(recipe)
        let goal: [Int]? = Compiler.goal(recipe)
        switch Compiler.probeLevel(recipe) {
        case .failure(let rejection):
            Issue.record("\(tag): no probe level (\(rejection.reason))")
        case .success(.synchronizing(let synced)):
            #expect(synced == start, "\(tag): the synchronizing start is not the probe start")
            #expect(isSynced(Compiler.draftJudge(recipe, synced)), "\(tag): the probe start does not synchronize")
            tally.judgeChecked += 1
            let rival: [Int]? = Compiler.values(recipe, synced)
            #expect(goal != nil && rival != nil, "\(tag): a vector of the synchronizing probe is nil")
            if let goal, let rival {
                let expected: Result<CurriculumProbe, CurriculumRejection> =
                    .success(.ambiguous(goal: goal, solutions: [rival]))
                #expect(Compiler.probe(recipe) == expected, "\(tag): probe differs on a synchronizing start")
                #expect(Compiler.schedule(recipe, values: rival) == synced, "\(tag): schedule(values:) of the start")
                tally.goalChecked += 1
            }
        case .success(.built(let level)):
            let hidden: TimeglassSchedule = recipe.hidden
            let drafted: [[Int]]? = Compiler.draftPositions(
                pivots: recipe.pivots, amplitudes: recipe.amplitudes, offsets: recipe.offsets,
                directions: recipe.directions, loop: recipe.loop, schedule: hidden, through: recipe.window[1])
            #expect(drafted == Run.positions(level, hidden), "\(tag): draftPositions differs from the run")
            #expect(drafted == TimeglassFixtures.plainPositions(level, hidden),
                    "\(tag): draftPositions differs from plainPositions")
            tally.positionsChecked += 1
            let judged: TimeglassJudgement = Compiler.draftJudge(recipe, hidden)
            #expect(judged == Run.physicalJudge(level, hidden), "\(tag): draftJudge differs on the hidden schedule")
            #expect(isSynced(judged), "\(tag): the hidden schedule does not synchronize")
            tally.judgeChecked += 1
            let listed: TimeglassToggle? = Run.moves(level, hidden).first
            #expect(toggle == listed, "\(tag): firstToggle differs from the run's first listed toggle")
            if let listed {
                #expect(start == Run.applied(level, hidden, listed), "\(tag): probeStart differs from the run")
            }
            tally.firstToggleChecked += 1
            let plain: [Int] = TimeglassSolverFixtures.values(level, hidden)
            #expect(goal == plain, "\(tag): goal differs from the plain values")
            #expect(Compiler.values(recipe, hidden) == plain, "\(tag): values of the hidden schedule")
            if let goal {
                #expect(Run.schedule(level, values: goal) == hidden, "\(tag): the run's schedule of the goal")
                #expect(Compiler.schedule(recipe, values: goal) == hidden, "\(tag): schedule(values:) of the goal")
            }
            tally.goalChecked += 1
        }
    }

    /// The competitor of an ambiguous probe against the run on the probe level (when it builds).
    static func checkCompetitor(_ recipe: TimeglassRecipe, rival: [Int], tag: String, tally: inout Tally) {
        guard case .success(.built(let level)) = Compiler.probeLevel(recipe) else { return }
        let mine: TimeglassSchedule? = Compiler.schedule(recipe, values: rival)
        let run: TimeglassSchedule? = Run.schedule(level, values: rival)
        #expect(mine == run, "\(tag): schedule(values:) of the competitor differs from the run")
        guard let mine else { return }
        #expect(Compiler.draftJudge(recipe, mine) == Run.physicalJudge(level, mine),
                "\(tag): draftJudge differs on the competitor \(mine.line)")
        tally.judgeChecked += 1
    }

    /// The repair loop of ``CurriculumRepair`` replayed round by round through the compiler's `probe`, the shared
    /// competitor, `schedule(_:values:)` and `repair`, with ``checkRecipe(_:tag:tally:)`` on every round's recipe.
    static func replayRepair(_ draft: TimeglassRecipe, mostLocked: Int, tag: String,
                             tally: inout Tally) -> Replayed {
        var out: Replayed = Replayed()
        var current: TimeglassRecipe = draft
        while true {
            let round: String = "\(tag) round \(out.rounds)"
            checkRecipe(current, tag: round, tally: &tally)
            if case .success(.synchronizing) = Compiler.probeLevel(current) {
                out.lastSynced = true
            } else {
                out.lastSynced = false
            }
            let answer: CurriculumProbe
            switch Compiler.probe(current) {
            case .failure(let rejection):
                out.reason = rejection.reason
                return out
            case .success(let found):
                answer = found
            }
            guard case .ambiguous(let goal, let solutions) = answer else {
                out.recipe = current
                return out
            }
            guard out.rounds < Compiler.maxRepairs,
                  let rival = CurriculumDraw.competitor(goal: goal, solutions: solutions) else {
                out.reason = "ambiguous"
                return out
            }
            checkCompetitor(current, rival: rival, tag: round, tally: &tally)
            guard let competitor = Compiler.schedule(current, values: rival),
                  let next = Compiler.repair(current, competitor: competitor, mostLocked: mostLocked) else {
                out.reason = "ambiguous"
                return out
            }
            if next.window[0] != current.window[0] {
                out.kinds.append("first")
            } else if next.window[1] != current.window[1] {
                out.kinds.append("last")
            } else if next.locked != current.locked {
                out.kinds.append("lock")
            } else {
                Issue.record("\(round): a repair that changed neither the window nor the locks")
                out.kinds.append("none")
            }
            current = next
            out.rounds += 1
        }
    }

    /// An accepted level against its walk: the witness target is the hidden schedule, moves ≤ the drawn walk length
    /// with an even difference, and the move count is the Hamming distance of the level's start and the target.
    static func checkAccepted(_ staging: Staging, tag: String, tally: inout Tally) {
        let witness: TimeglassWitness = staging.witness
        #expect(witness.target == staging.recipe.hidden, "\(tag): the witness target is not the hidden schedule")
        #expect(witness.moveCount <= staging.walk, "\(tag): \(witness.moveCount) moves after a walk of \(staging.walk)")
        #expect((staging.walk - witness.moveCount) % 2 == 0,
                "\(tag): \(witness.moveCount) moves after a walk of \(staging.walk) (odd difference)")
        let distance: Int = hamming(staging.level, staging.level.startSchedule, witness.target)
        #expect(witness.moveCount == distance, "\(tag): \(witness.moveCount) moves, Hamming distance \(distance)")
        #expect(witness.changedEntries == witness.moveCount, "\(tag): changed entries differ from the moves")
        tally.walkChecked += 1
    }

    // MARK: Stages

    /// The candidate step's stages one by one on `random` (a copy of the attempt's generator), with every oracle on
    /// the way; the same reason or the same accepted values as `candidate` (empty seen set) for an equal generator.
    static func staged(_ shape: TimeglassBandShape, band: Int, attempt: Int, random: inout SeededRandom,
                       tally: inout Tally) -> Staged {
        let tag: String = "band \(band) attempt \(attempt)"
        var drafting: SeededRandom = random
        let drafted: Result<TimeglassRecipe, CurriculumRejection> = Compiler.draft(shape, random: &drafting)
        let generated: Result<TimeglassRecipe, CurriculumRejection> = Compiler.generate(shape, random: &random)
        #expect(drafting == random, "\(tag): generate drew differently from draft")
        #expect(generated == drafted, "\(tag): generate differs from draft")
        let draft: TimeglassRecipe
        switch generated {
        case .failure(let rejection): return .rejected(stage: "draft", reason: rejection.reason)
        case .success(let found): draft = found
        }
        tally.drafts += 1
        let replayed: Replayed = replayRepair(draft, mostLocked: shape.mostLocked, tag: tag, tally: &tally)
        if replayed.lastSynced { tally.probeStartSynced += 1 }
        let fixed: Compiler.Repaired
        switch Compiler.repaired(draft, mostLocked: shape.mostLocked) {
        case .failure(let rejection):
            let rounds: String = replayed.reason ?? "a settled recipe"
            #expect(replayed.reason == rejection.reason, "\(tag): repaired \(rejection.reason), rounds \(rounds)")
            return .rejected(stage: "probe", reason: rejection.reason)
        case .success(let found):
            fixed = found
        }
        #expect(replayed.recipe == fixed.recipe, "\(tag): the replayed repair settled on another recipe")
        #expect(replayed.rounds == fixed.rounds, "\(tag): \(fixed.rounds) repair rounds, replayed \(replayed.rounds)")
        #expect(replayed.kinds == fixed.kinds, "\(tag): repair kinds \(fixed.kinds), replayed \(replayed.kinds)")
        for kind in fixed.kinds { tally.repairKinds[kind, default: 0] += 1 }
        #expect(isSynced(Compiler.draftJudge(fixed.recipe, fixed.recipe.hidden)),
                "\(tag): the hidden schedule does not synchronize after the repair")
        tally.judgeChecked += 1
        var walking: SeededRandom = random
        let walk: Int = walking.int(shape.walk)
        let recipe: TimeglassRecipe
        switch Compiler.started(fixed.recipe, walk: shape.walk, random: &random) {
        case .failure(let rejection): return .rejected(stage: "walk", reason: rejection.reason)
        case .success(let found): recipe = found
        }
        let level: PendulumTimeglassLevel
        do {
            level = try Compiler.level(from: recipe, id: TimeglassCurriculumManifest.keyID,
                                       budget: TimeglassCurriculumManifest.keyBudget)
        } catch {
            return .rejected(stage: "start", reason: "invalidLevel")
        }
        let witness: TimeglassWitness
        switch Compiler.accept(level, target: recipe.hidden, moves: shape.moves, slack: shape.slack) {
        case .failure(let rejection): return .rejected(stage: "acceptance", reason: rejection.reason)
        case .success(let found): witness = found
        }
        let ideas: Set<TimeglassIdea> = Compiler.ideas(level, witness: witness)
        guard Compiler.isTaught(ideas, band: band) else { return .rejected(stage: "idea", reason: "untaught") }
        return .accepted(Staging(recipe: recipe, witness: witness, repairs: fixed.rounds, walk: walk, level: level))
    }

    /// Records an unreachable reason of research D14 as an issue.
    static func checkReachable(stage: String, reason: String, tag: String) {
        var unreachable: Bool = false
        switch stage {
        case "probe": unreachable = unreachableProbe.contains(reason)
        case "walk": unreachable = true
        case "acceptance": unreachable = unreachableAcceptance.contains(reason)
        default: unreachable = false
        }
        if unreachable { Issue.record("\(tag): the unreachable \(stage) reason \(reason) occurred") }
    }

    /// One attempt: the timed candidate step, the stages on an equal generator, their agreement, and the figures.
    static func attempt(_ shape: TimeglassBandShape, band: Int, attempt: Int, tally: inout Tally) {
        let tag: String = "band \(band) attempt \(attempt)"
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(0x1903 ^ UInt64(band),
                                                                            index: UInt64(attempt)))
        var stageRandom: SeededRandom = random
        let start: ContinuousClock.Instant = ContinuousClock.now
        let result: Result<CurriculumCandidate<Compiler.Accepted>, CurriculumRejection> =
            Compiler.candidate(shape, band: band, random: &random, seen: [])
        tally.candidateTime += ContinuousClock.now - start
        let stages: Staged = Self.staged(shape, band: band, attempt: attempt, random: &stageRandom, tally: &tally)
        #expect(random == stageRandom, "\(tag): the stages drew differently")
        switch (result, stages) {
        case (.failure(let rejection), .rejected(let stage, let reason)):
            #expect(rejection.reason == reason, "\(tag): candidate \(rejection.reason), stages \(stage) \(reason)")
            checkReachable(stage: stage, reason: reason, tag: tag)
            tally.rejections[rejection.reason, default: 0] += 1
        case (.success(let found), .accepted(let staging)):
            let accepted: Compiler.Accepted = found.value
            #expect(accepted.recipe == staging.recipe, "\(tag): recipes differ")
            #expect(accepted.witness == staging.witness, "\(tag): witnesses differ")
            #expect(accepted.repairs == staging.repairs, "\(tag): repairs differ")
            #expect(found.order == staging.witness.moveCount, "\(tag): order")
            #expect(found.fingerprint == staging.level.fingerprint, "\(tag): fingerprint")
            checkAccepted(staging, tag: tag, tally: &tally)
            let witness: TimeglassWitness = accepted.witness
            tally.moves.append(witness.moveCount)
            tally.repairs.append(accepted.repairs)
            tally.works.append(witness.work)
            tally.certificateMax = max(tally.certificateMax, witness.certificate?.entries.count ?? 0)
            let keyStart: ContinuousClock.Instant = ContinuousClock.now
            let key: String = Compiler.geometryKey(accepted.recipe)
            tally.keyTime += ContinuousClock.now - keyStart
            #expect(key == found.key, "\(tag): the re-computed key differs")
            tally.keyImages += 2
        case (.failure(let rejection), .accepted):
            Issue.record("\(tag): candidate refused \(rejection.reason), the stages accepted")
            tally.rejections[rejection.reason, default: 0] += 1
        case (.success, .rejected(let stage, let reason)):
            Issue.record("\(tag): candidate accepted, the stages refused at \(stage) with \(reason)")
        }
    }

    // MARK: Tests

    @Test(arguments: 0..<5)
    func probe(band: Int) {
        let shape: TimeglassBandShape = TimeglassCurriculumManifest.standard.shapes[band]
        var tally: Tally = Tally()
        while tally.attempts < Self.attemptLimit && (Self.isFull || tally.moves.count < Self.wanted) {
            Self.attempt(shape, band: band, attempt: tally.attempts, tally: &tally)
            tally.attempts += 1
        }
        let kinds: String = "[first:\(tally.repairKinds["first"] ?? 0) last:\(tally.repairKinds["last"] ?? 0)"
            + " lock:\(tally.repairKinds["lock"] ?? 0)]"
        let model: String = Self.isFull ? Self.modelFull[band] : Self.modelUntilWanted[band]
        print("PROBE band \(band) \(shape.name) attempts=\(tally.attempts) accepted=\(tally.moves.count)"
              + " rejected=\(Self.histogram(tally.rejections)) moves=\(Self.histogram(tally.moves))"
              + " median=\(Self.median(tally.moves)) repairs=\(Self.histogram(tally.repairs))"
              + " repairsMax=\(tally.repairs.max() ?? 0) repairKinds=\(kinds)"
              + " probeStartSynced=\(tally.probeStartSynced) workMedian=\(Self.median(tally.works))"
              + " workMax=\(tally.works.max() ?? 0) certificateMax=\(tally.certificateMax) drafts=\(tally.drafts)"
              + " positionsChecked=\(tally.positionsChecked) judgeChecked=\(tally.judgeChecked)"
              + " firstToggleChecked=\(tally.firstToggleChecked) goalChecked=\(tally.goalChecked)"
              + " walkChecked=\(tally.walkChecked) keyImages=\(tally.keyImages)"
              + " keySeconds=\(Self.text(tally.keyTime, digits: 4)) seconds=\(Self.text(tally.candidateTime))"
              + " model=[\(model)]")
        #expect(!tally.moves.isEmpty, "band \(band): no candidate accepted in \(tally.attempts) attempts")
        #expect(tally.walkChecked == tally.moves.count, "band \(band): an accepted level escaped the walk check")
        #expect(tally.keyImages == 2 * tally.moves.count, "band \(band): a key escaped the re-computation")
    }

    @Test func writeCurriculum() throws {
        guard let path = Self.writePath else { return }
        let manifest: TimeglassCurriculumManifest = TimeglassCurriculumManifest.standard
        let generated: Int = TimeglassCurriculumManifest.perBand - TimeglassCurriculumManifest.authoredPerBand
        let start: ContinuousClock.Instant = ContinuousClock.now
        var bandStart: ContinuousClock.Instant = start
        let fresh: PendulumTimeglassCurriculum = try PendulumTimeglassCompiler.compile(
            manifest,
            onBand: { (band: Int, rejections: [String: Int]) -> Void in
                let now: ContinuousClock.Instant = ContinuousClock.now
                var rejected: Int = 0
                for count in rejections.values { rejected += count }
                let model: String = band < Self.modelCompile.count ? Self.modelCompile[band] : "none"
                print("PROBE compile band \(band) seconds=\(Self.text(now - bandStart))"
                      + " attempts=\(generated + rejected) rejections=\(Self.histogram(rejections))"
                      + " model=[\(model)]")
                bandStart = now
            })
        print("PROBE compile seconds=\(Self.text(ContinuousClock.now - start)) entries=\(fresh.entries.count)")
        let digest: String = fresh.digest
        print("PROBE curriculum-digest \(digest)")
        print("PROBE curriculum-model-digest \(digest == Self.modelDigest ? "equal" : "differ")"
              + " model=\(Self.modelDigest)")
        var lines: [String] = []
        for index in 0..<fresh.entries.count {
            let line: String = PendulumTimeglassCurriculum.digestLine(fresh.entries[index])
            lines.append(line)
            print("PROBE curriculum-line \(index) \(line)")
        }
        var slotTwo: [String] = []
        for band in 0..<TimeglassCurriculumManifest.bandCount {
            var found: String = "none"
            for entry in fresh.entries where entry.band == band && !entry.authored && entry.slot == 2 {
                found = String(entry.attempt)
            }
            slotTwo.append(found)
        }
        var model: [String] = []
        for attempts in Self.modelSlotTwoAttempts { model.append(String(attempts)) }
        print("PROBE curriculum-slot2-attempts [\(slotTwo.joined(separator: " "))]"
              + " \(slotTwo == model ? "equal" : "differ") model=[\(model.joined(separator: " "))]")
        if lines.count > 99 {
            let third: String = String(lines[2].prefix(Self.modelLineThreeStart.count))
            print("PROBE curriculum-model pt-003-start \(third == Self.modelLineThreeStart ? "equal" : "differ")"
                  + " swift=\(third) model=\(Self.modelLineThreeStart)")
            let ending: String = String(lines[99].suffix(Self.modelLineHundredEnd.count))
            print("PROBE curriculum-model pt-100-end \(ending == Self.modelLineHundredEnd ? "equal" : "differ")"
                  + " swift=\"\(ending)\" model=\"\(Self.modelLineHundredEnd)\"")
        }
        print("PROBE curriculum-entries \(fresh.entries.count)")
        print("PROBE curriculum-rejections \(Self.histogram(fresh.rejections)) model=\(Self.modelRejections)")
        let data: Data = fresh.encoded()
        print("PROBE curriculum-bytes \(data.count)")
        try data.write(to: URL(fileURLWithPath: path))
        #expect(fresh.entries.count == TimeglassCurriculumManifest.bandCount * TimeglassCurriculumManifest.perBand)
    }
}
