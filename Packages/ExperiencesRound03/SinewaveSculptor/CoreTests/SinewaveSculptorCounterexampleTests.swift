// SinewaveSculptorCounterexampleTests — feature R03-G11-01 T-R03G1101-015 (agent D) (User Stories 3 and 5;
// FR-R03G1101-007, -010; SC-R03G1101-007; spec §Certified fixture, §Counterexamples 1–3;
// contracts/sinewave-sculptor-core.md). The certified fixture and the three counterexamples, each checked twice: by
// the kernel (loop, play, puzzle, `ProductSearch`, `RefutationChecker`) and by a plain-integer model in this file that
// never calls the kernel (`PlainLoop`):
//
// - sample j is x = Σ a · C[(f · j + p) mod 24], y = Σ a · C[(f · j + p − 6) mod 24] with C[k] = 32 · cos(k · 15°)
//   rounded half even (computed here from `Double` cosines, not copied from the kernel);
// - the windows are met when some start s has samples s ≤ s₀ < s₁ < … < s₀ + 24 inside windows 0, 1, … in order
//   (greedy earliest per start; the failure names the most windows any start meets); then for each void in stored
//   order the first edge in sample order whose closed segment meets the inclusive box. The segment test here is an
//   end-inside check plus four segment–segment tests against the box's sides, unlike the shared `GridBox2`.
//
// `r03-g11-fx-small`: budget 6; harmonic 0 frequency 1, amplitude 6, phase 0 (both fixed); harmonic 1 frequency −2,
// amplitudes 0 … 3, phases 0, 3, … 21; harmonic 2 frequency 3, amplitudes 0 … 2, phases 0, 4, … 20 (all starts 0);
// windows (208 … 240, −16 … 16), (−192 … −160, −128 … −96), (144 … 176, −64 … −32); void (−212 … −188, −68 … −44).
// The start is the circle of radius 192 and misses window 0. Of 576 settings only amplitudes 6, 1, 1 with phases
// 0, 0, 16 solves (samples 1, 14, 22); 574 miss a window (525 on window 0, 37 on 1, 12 on 2) and 1 touches the void.
// The fewest moves are 4 with 12 shortest orderings; all 576 settings are reachable, the farthest 12 moves away.
// Every coordinate of every setting lies in −352 … 352 (both ends reached). The product search visits 358 nodes.
// Counterexample 1: harmonic 0 as above, harmonic 1 frequency −2, amplitudes 0 … 2, phases 0, 3, … 21; windows right,
// lower left, upper left: all 24 settings fail (17 on window 2, 6 on window 0, 1 on window 1) although 17 visit all
// three windows; the empty prefix is refuted. Listed right, upper left, lower left, 17 of the 24 settings solve.
// Counterexample 2: the fixture at amplitudes 6, 1, 1 and phases 0, 6, 20 meets the windows with samples 0, 14, 23,
// has no sample in the void, and its edge 13 from (−201, −12) to (−168, −96) (and no other edge) meets the void.
// Counterexample 3: the fixture with windows (204 … 212, −32 … −24) and (206 … 214, −30 … −20) added fails on
// window 4 at its solution; only sample 0, at (208, −28), lies in either extra window. Over all 576 settings: 525 on
// window 0, 37 on 1, 12 on 2, 1 on 3, 1 on 4.
// Every number was confirmed by an independent exact enumeration (agent D's model) on 2026-12-22. Explicit types,
// plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

/// A loop in plain integers, judged without the kernel (see the file header). Boxes are rows (xLo, xHi, yLo, yHi),
/// points rows (x, y).
fileprivate struct PlainLoop {
    /// 32 · cos(k · 15°) rounded half even, k = 0 … 23.
    static let table: [Int] = PlainLoop.makeTable()
    let frequencies: [Int]
    let windows: [[Int]]
    let voids: [[Int]]

    static func makeTable() -> [Int] {
        var result: [Int] = []
        for step in 0..<24 {
            let angle: Double = Double(step) * Double.pi / 12.0
            result.append(Int((32.0 * cos(angle)).rounded(.toNearestOrEven)))
        }
        return result
    }

    static func wrapped(_ value: Int) -> Int { ((value % 24) + 24) % 24 }

    func samples(amplitudes: [Int], phases: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for sample in 0..<24 {
            var x: Int = 0
            var y: Int = 0
            for harmonic in 0..<frequencies.count {
                let turn: Int = frequencies[harmonic] * sample + phases[harmonic]
                x += amplitudes[harmonic] * Self.table[Self.wrapped(turn)]
                y += amplitudes[harmonic] * Self.table[Self.wrapped(turn - 6)]
            }
            result.append([x, y])
        }
        return result
    }

    static func inside(_ point: [Int], _ box: [Int]) -> Bool {
        box[0] <= point[0] && point[0] <= box[1] && box[2] <= point[1] && point[1] <= box[3]
    }

    /// The most windows any start meets in order, and the samples of the first start (in sample order) that meets
    /// them all (empty when none does).
    func windowMatch(_ points: [[Int]]) -> (best: Int, used: [Int]) {
        var best: Int = 0
        var firstUsed: [Int]? = nil
        for start in 0..<24 {
            var met: Int = 0
            var used: [Int] = []
            for offset in 0..<24 where met < windows.count {
                let sample: Int = (start + offset) % 24
                if Self.inside(points[sample], windows[met]) {
                    used.append(sample)
                    met += 1
                }
            }
            best = max(best, met)
            if met == windows.count && firstUsed == nil { firstUsed = used }
        }
        return (best, firstUsed ?? [])
    }

    static func orientation(_ a: [Int], _ b: [Int], _ c: [Int]) -> Int {
        let cross: Int = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        return cross > 0 ? 1 : (cross < 0 ? -1 : 0)
    }

    /// `c` lies within the bounding box of `a` … `b` (used only when the three are collinear).
    static func within(_ a: [Int], _ b: [Int], _ c: [Int]) -> Bool {
        min(a[0], b[0]) <= c[0] && c[0] <= max(a[0], b[0]) && min(a[1], b[1]) <= c[1] && c[1] <= max(a[1], b[1])
    }

    static func segmentsMeet(_ p: [Int], _ q: [Int], _ r: [Int], _ s: [Int]) -> Bool {
        let d1: Int = orientation(r, s, p)
        let d2: Int = orientation(r, s, q)
        let d3: Int = orientation(p, q, r)
        let d4: Int = orientation(p, q, s)
        if d1 * d2 < 0 && d3 * d4 < 0 { return true }
        if d1 == 0 && within(r, s, p) { return true }
        if d2 == 0 && within(r, s, q) { return true }
        if d3 == 0 && within(p, q, r) { return true }
        if d4 == 0 && within(p, q, s) { return true }
        return false
    }

    /// The closed segment p … q meets the inclusive box: an end inside, or a crossing of one of the four sides.
    static func segmentMeetsBox(_ p: [Int], _ q: [Int], _ box: [Int]) -> Bool {
        if inside(p, box) || inside(q, box) { return true }
        if p == q { return false }
        let corners: [[Int]] = [[box[0], box[2]], [box[1], box[2]], [box[1], box[3]], [box[0], box[3]]]
        for side in 0..<4 where segmentsMeet(p, q, corners[side], corners[(side + 1) % 4]) { return true }
        return false
    }

    /// The edges (in sample order) of the loop through `points` that meet `box`.
    static func contacts(_ points: [[Int]], _ box: [Int]) -> [Int] {
        var result: [Int] = []
        for edge in 0..<24 where segmentMeetsBox(points[edge], points[(edge + 1) % 24], box) { result.append(edge) }
        return result
    }

    /// The first failure as text and its constraint number (windows 0, void v is 1 + v; nil when solved).
    func judgement(amplitudes: [Int], phases: [Int]) -> (text: String, constraint: Int?) {
        let points: [[Int]] = samples(amplitudes: amplitudes, phases: phases)
        let match: (best: Int, used: [Int]) = windowMatch(points)
        if match.best < windows.count { return ("missedWindow:\(match.best)", 0) }
        for index in 0..<voids.count {
            let edges: [Int] = Self.contacts(points, voids[index])
            if let edge = edges.first { return ("voidTouched:\(index),\(edge)", 1 + index) }
        }
        return ("solved", nil)
    }
}

/// The plain twins of the levels below.
fileprivate enum PlainLevels {
    static let fixtureWindows: [[Int]] = [[208, 240, -16, 16], [-192, -160, -128, -96], [144, 176, -64, -32]]
    static let fixtureVoid: [Int] = [-212, -188, -68, -44]
    static let small: PlainLoop = PlainLoop(frequencies: [1, -2, 3], windows: fixtureWindows, voids: [fixtureVoid])
    static let sharedSample: PlainLoop = PlainLoop(frequencies: [1, -2, 3],
                                                   windows: fixtureWindows + [[204, 212, -32, -24],
                                                                              [206, 214, -30, -20]],
                                                   voids: [fixtureVoid])
    static let orderWindows: [[Int]] = [[160, 224, -32, 32], [-128, -64, -192, -128], [-128, -64, 128, 192]]
    static let order: PlainLoop = PlainLoop(frequencies: [1, -2], windows: orderWindows, voids: [])
    static let ownOrder: PlainLoop = PlainLoop(frequencies: [1, -2],
                                               windows: [orderWindows[0], orderWindows[2], orderWindows[1]],
                                               voids: [])
}

/// The kernel levels of this file, written in Swift (spec §Certified fixture, §Counterexamples).
fileprivate enum SculptorCases {
    typealias Level = SinewaveSculptorLevel

    static func box(_ row: [Int]) -> Level.Box { Level.Box(xLo: row[0], xHi: row[1], yLo: row[2], yHi: row[3]) }

    static func boxes(_ rows: [[Int]]) -> [Level.Box] {
        var result: [Level.Box] = []
        for row in rows { result.append(box(row)) }
        return result
    }

    static let fundamental: Level.Harmonic = Level.Harmonic(frequency: 1, amplitude: 6, allowedAmplitudes: [6],
                                                             phase: 0, allowedPhases: [0])

    static func fixtureHarmonics() -> [Level.Harmonic] {
        [fundamental,
         Level.Harmonic(frequency: -2, amplitude: 0, allowedAmplitudes: [0, 1, 2, 3],
                        phase: 0, allowedPhases: [0, 3, 6, 9, 12, 15, 18, 21]),
         Level.Harmonic(frequency: 3, amplitude: 0, allowedAmplitudes: [0, 1, 2],
                        phase: 0, allowedPhases: [0, 4, 8, 12, 16, 20])]
    }

    static func orderHarmonics() -> [Level.Harmonic] {
        [fundamental,
         Level.Harmonic(frequency: -2, amplitude: 0, allowedAmplitudes: [0, 1, 2],
                        phase: 0, allowedPhases: [0, 3, 6, 9, 12, 15, 18, 21])]
    }

    /// `r03-g11-fx-small`, the certified fixture.
    static func fxSmall() throws -> Level {
        try Level(version: 1, id: "r03-g11-fx-small", harmonics: fixtureHarmonics(),
                  windows: boxes(PlainLevels.fixtureWindows), voids: [box(PlainLevels.fixtureVoid)], budget: 6,
                  certifiedImpossible: false)
    }

    /// Counterexample 1: the windows listed against the loop's turning direction (certified impossible).
    static func cxOrder() throws -> Level {
        try Level(version: 1, id: "r03-g11-cx-order", harmonics: orderHarmonics(),
                  windows: boxes(PlainLevels.order.windows), voids: [], budget: 6, certifiedImpossible: true)
    }

    /// Counterexample 1 with the same windows listed in the loop's own order.
    static func cxOwnOrder() throws -> Level {
        try Level(version: 1, id: "r03-g11-cx-own-order", harmonics: orderHarmonics(),
                  windows: boxes(PlainLevels.ownOrder.windows), voids: [], budget: 6, certifiedImpossible: false)
    }

    /// Counterexample 3: the fixture with two more windows that only sample 0 can reach.
    static func cxSharedSample() throws -> Level {
        try Level(version: 1, id: "r03-g11-cx-shared-sample", harmonics: fixtureHarmonics(),
                  windows: boxes(PlainLevels.sharedSample.windows), voids: [box(PlainLevels.fixtureVoid)],
                  budget: 6, certifiedImpossible: false)
    }
}

@Suite struct SinewaveSculptorCounterexampleTests {
    typealias Loop = SinewaveSculptorLoop
    typealias Puzzle = SinewaveSculptorPuzzle
    typealias Level = SinewaveSculptorLevel

    /// The fixture's unique solution.
    static let solution: LoopSetting = LoopSetting(amplitudes: [6, 1, 1], phases: [0, 0, 16])
    /// Counterexample 2's setting: meets the windows, edge 13 cuts the void.
    static let edgeCut: LoopSetting = LoopSetting(amplitudes: [6, 1, 1], phases: [0, 6, 20])

    /// One setting of a level with its domain indices in `Loop.variables` order.
    struct Enumerated {
        let values: [Int]
        let setting: LoopSetting
    }

    /// Every setting of `level` in odometer order of `Loop.variables` (first variable slowest), built from the start
    /// setting by writing each variable's domain value; each must equal `Loop.setting(_:values:)`.
    static func allSettings(_ level: Level) -> [Enumerated] {
        let variables: [LoopDial] = Loop.variables(level)
        var domains: [[Int]] = []
        for variable in variables { domains.append(Loop.domain(level, variable)) }
        var products: [[Int]] = [[]]
        for domain in domains {
            var next: [[Int]] = []
            for prefix in products {
                for index in 0..<domain.count { next.append(prefix + [index]) }
            }
            products = next
        }
        let start: LoopSetting = level.startSetting
        var result: [Enumerated] = []
        for values in products {
            var amplitudes: [Int] = start.amplitudes
            var phases: [Int] = start.phases
            for position in 0..<variables.count {
                let value: Int = domains[position][values[position]]
                switch variables[position] {
                case .amplitude(let harmonic): amplitudes[harmonic] = value
                case .phase(let harmonic): phases[harmonic] = value
                }
            }
            let setting: LoopSetting = LoopSetting(amplitudes: amplitudes, phases: phases)
            #expect(Loop.setting(level, values: values) == setting, "\(values)")
            result.append(Enumerated(values: values, setting: setting))
        }
        return result
    }

    /// The kernel judgement in the plain model's text form.
    static func text(_ judgement: LoopJudgement) -> String {
        switch judgement {
        case .solved: "solved"
        case .missedWindow(let window): "missedWindow:\(window)"
        case .voidTouched(let void, let edge): "voidTouched:\(void),\(edge)"
        case .impossible: "impossible"
        }
    }

    /// The kernel samples as rows (x, y).
    static func rows(_ level: Level, _ setting: LoopSetting) -> [[Int]] {
        var result: [[Int]] = []
        for point in Loop.samples(level, setting) { result.append([point.x, point.y]) }
        return result
    }

    /// The kernel readout's void contacts as rows (void, edge).
    static func contactRows(_ readout: LoopReadout) -> [[Int]] {
        var result: [[Int]] = []
        for contact in readout.contacts { result.append([contact.void, contact.edge]) }
        return result
    }

    /// Checks every setting of `level` against `plain` (samples, physical judgement, `judge`, the full-prefix
    /// `firstViolation` and `violates`) and returns the physical judgement texts in enumeration order.
    fileprivate static func judgedTexts(_ level: Level, _ plain: PlainLoop) -> [String] {
        var result: [String] = []
        for entry in Self.allSettings(level) {
            let line: String = entry.setting.line
            let amplitudes: [Int] = entry.setting.amplitudes
            let phases: [Int] = entry.setting.phases
            let expected: (text: String, constraint: Int?) = plain.judgement(amplitudes: amplitudes, phases: phases)
            #expect(Self.rows(level, entry.setting) == plain.samples(amplitudes: amplitudes, phases: phases), "\(line)")
            let physical: LoopJudgement = Loop.physicalJudge(level, entry.setting)
            #expect(Self.text(physical) == expected.text, "\(line)")
            let judged: LoopJudgement = Loop.judge(level, entry.setting)
            #expect(judged == (level.certifiedImpossible ? LoopJudgement.impossible : physical), "\(line)")
            let violation: Int? = Loop.firstViolation(level, prefix: entry.values)
            #expect(violation == expected.constraint, "\(line)")
            if let constraint = violation {
                #expect(Loop.violates(level, prefix: entry.values, constraint: constraint), "\(line)")
            }
            result.append(Self.text(physical))
        }
        return result
    }

    /// How often each text occurs.
    static func tally(_ texts: [String]) -> [String: Int] {
        var result: [String: Int] = [:]
        for text in texts { result[text, default: 0] += 1 }
        return result
    }

    /// Breadth-first search over `Puzzle.moves` from the start: each reachable setting's depth and the number of
    /// shortest move sequences reaching it.
    static func shortestPaths(_ level: Level) -> (depths: [LoopSetting: Int], paths: [LoopSetting: Int]) {
        let puzzle: Puzzle = Puzzle(level: level)
        var queue: [LoopSetting] = [puzzle.start]
        var depths: [LoopSetting: Int] = [puzzle.start: 0]
        var paths: [LoopSetting: Int] = [puzzle.start: 1]
        var head: Int = 0
        while head < queue.count {
            let state: LoopSetting = queue[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else { continue }
                if let known = depths[next] {
                    if known == depth + 1 { paths[next, default: 0] += count }
                } else {
                    depths[next] = depth + 1
                    paths[next] = count
                    queue.append(next)
                }
            }
        }
        return (depths, paths)
    }

    /// An exhaustive `ProductSearch` with the prefix judgement, its refutation checked by `RefutationChecker`
    /// against `violates` and the kernel's physical judgement; returns the solutions as domain indices and the work.
    static func searchAndVerify(_ level: Level) throws -> (solutions: [[Int]], work: Int) {
        var sizes: [Int] = []
        for variable in Loop.variables(level) { sizes.append(Loop.domain(level, variable).count) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Loop.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return (found, outcome.work)
        }
        #expect(refutation.solutions == found)
        var byValues: [[Int]: LoopSetting] = [:]
        for entry in Self.allSettings(level) { byValues[entry.values] = entry.setting }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Loop.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (setting: [Int]) -> Bool in
                guard let loop = byValues[setting] else { return false }
                return Loop.physicalJudge(level, loop) == .solved
            })
        #expect(solutions == found.count)
        return (found, outcome.work)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [SinewaveSculptorAction]) -> SinewaveSculptorPlay {
        var play: SinewaveSculptorPlay = SinewaveSculptorPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    /// The fixture's 4-move witness as play actions on ticks 1 … 4, then a commit on tick 5 (harmonic 2's phase
    /// 0 → 20 → 16 on its ring).
    static let witnessActions: [SinewaveSculptorAction] = [.step(control: "harmonic1.amplitude", direction: 1, tick: 1),
                                                           .step(control: "harmonic2.amplitude", direction: 1, tick: 2),
                                                           .step(control: "harmonic2.phase", direction: -1, tick: 3),
                                                           .step(control: "harmonic2.phase", direction: -1, tick: 4),
                                                           .commit(tick: 5)]

    // MARK: - The plain model's table

    @Test func plainTableIsThePinnedTable() {
        let pinned: [Int] = [32, 31, 28, 23, 16, 8, 0, -8, -16, -23, -28, -31, -32, -31, -28, -23, -16, -8, 0, 8, 16,
                             23, 28, 31]
        #expect(PlainLoop.table == pinned)
        #expect(Loop.table == pinned)
    }

    // MARK: - r03-g11-fx-small

    @Test func smallFixtureStartIsTheCircleAndMissesWindowZero() throws {
        let level: Level = try SculptorCases.fxSmall()
        #expect(level.id == "r03-g11-fx-small")
        #expect(level.startSetting == LoopSetting(amplitudes: [6, 0, 0], phases: [0, 0, 0]))
        let points: [[Int]] = Self.rows(level, level.startSetting)
        #expect(points == PlainLevels.small.samples(amplitudes: [6, 0, 0], phases: [0, 0, 0]))
        #expect(points[0] == [192, 0])
        #expect(points[1] == [186, 48])
        var widest: Int = Int.min
        for point in points { widest = max(widest, point[0]) }
        #expect(widest == 192)
        let expected: LoopJudgement = .missedWindow(window: 0)
        #expect(Loop.judge(level, level.startSetting) == expected)
        #expect(PlainLevels.small.judgement(amplitudes: [6, 0, 0], phases: [0, 0, 0]).text == "missedWindow:0")
        let play: SinewaveSculptorPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .failedCommit(expected))
    }

    @Test func smallFixtureSolvesAtExactlyOneOfFiveHundredSeventySixSettings() throws {
        let level: Level = try SculptorCases.fxSmall()
        let variables: [LoopDial] = Loop.variables(level)
        #expect(variables == [.amplitude(harmonic: 1), .phase(harmonic: 1), .amplitude(harmonic: 2),
                              .phase(harmonic: 2)])
        #expect(Loop.domain(level, .amplitude(harmonic: 1)) == [0, 1, 2, 3])
        #expect(Loop.domain(level, .phase(harmonic: 1)) == [0, 3, 6, 9, 12, 15, 18, 21])
        #expect(Loop.domain(level, .amplitude(harmonic: 2)) == [0, 1, 2])
        #expect(Loop.domain(level, .phase(harmonic: 2)) == [0, 4, 8, 12, 16, 20])
        #expect(level.settingCount == 576)
        let settings: [Enumerated] = Self.allSettings(level)
        #expect(settings.count == 576)
        let texts: [String] = Self.judgedTexts(level, PlainLevels.small)
        let expected: [String: Int] = ["solved": 1, "voidTouched:0,13": 1, "missedWindow:0": 525,
                                       "missedWindow:1": 37, "missedWindow:2": 12]
        #expect(Self.tally(texts) == expected)
        var solving: [LoopSetting] = []
        var touching: [LoopSetting] = []
        for index in 0..<settings.count {
            if texts[index] == "solved" { solving.append(settings[index].setting) }
            if texts[index].hasPrefix("voidTouched") { touching.append(settings[index].setting) }
        }
        #expect(solving == [Self.solution])
        #expect(touching == [Self.edgeCut])
        let readout: LoopReadout = Loop.readout(level, Self.solution)
        #expect(readout.windowSamples == [1, 14, 22])
        #expect(readout.windowsMet == 3)
        #expect(readout.contacts.isEmpty)
        let points: [[Int]] = Self.rows(level, Self.solution)
        #expect(points[1] == [222, 1])
        #expect(points[14] == [-180, -108])
        #expect(points[22] == [156, -52])
        #expect(PlainLevels.small.windowMatch(points).used == [1, 14, 22])
    }

    @Test func smallFixtureCoordinatesStayWithinThreeHundredFiftyTwo() throws {
        let level: Level = try SculptorCases.fxSmall()
        var lowest: Int = Int.max
        var highest: Int = Int.min
        var plainLowest: Int = Int.max
        var plainHighest: Int = Int.min
        for entry in Self.allSettings(level) {
            for point in Loop.samples(level, entry.setting) {
                lowest = min(lowest, point.x, point.y)
                highest = max(highest, point.x, point.y)
            }
            let plain: [[Int]] = PlainLevels.small.samples(amplitudes: entry.setting.amplitudes,
                                                           phases: entry.setting.phases)
            for point in plain {
                plainLowest = min(plainLowest, point[0], point[1])
                plainHighest = max(plainHighest, point[0], point[1])
            }
        }
        #expect(lowest == -352)
        #expect(highest == 352)
        #expect(plainLowest == -352)
        #expect(plainHighest == 352)
    }

    @Test func smallFixtureFewestMovesIsFourWithTwelveOrderings() throws {
        let level: Level = try SculptorCases.fxSmall()
        let search: (depths: [LoopSetting: Int], paths: [LoopSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths.count == 576)
        var farthest: Int = 0
        for depth in search.depths.values { farthest = max(farthest, depth) }
        #expect(farthest == 12)
        #expect(search.depths[Self.solution] == 4)
        #expect(search.paths[Self.solution] == 12)
        #expect(Loop.dialSteps(level, from: level.startSetting, to: Self.solution) == 4)
        // No solved setting is nearer than 4 moves (the solution is the only one).
        let puzzle: Puzzle = Puzzle(level: level)
        var nearestSolved: Int = Int.max
        for (setting, depth) in search.depths where puzzle.isSolved(setting) {
            nearestSolved = min(nearestSolved, depth)
        }
        #expect(nearestSolved == 4)
        let witness: [Puzzle.Move] = [Puzzle.Move(dial: .amplitude(harmonic: 1), direction: 1),
                                      Puzzle.Move(dial: .amplitude(harmonic: 2), direction: 1),
                                      Puzzle.Move(dial: .phase(harmonic: 2), direction: -1),
                                      Puzzle.Move(dial: .phase(harmonic: 2), direction: -1)]
        var state: LoopSetting = puzzle.start
        for move in witness {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("witness move refused: \(move)")
                return
            }
            state = next
        }
        #expect(state == Self.solution)
        #expect(puzzle.isSolved(state))
        let play: SinewaveSculptorPlay = Self.played(level, Self.witnessActions)
        #expect(play.setting == Self.solution)
        #expect(play.moves == 4)
        #expect(play.outcome == .solved)
    }

    @Test func smallFixtureProductSearchFindsTheOneSolution() throws {
        let level: Level = try SculptorCases.fxSmall()
        // Domain indices: harmonic 1 amplitude 1 is 1, phase 0 is 0; harmonic 2 amplitude 1 is 1, phase 16 is 4.
        let result: (solutions: [[Int]], work: Int) = try Self.searchAndVerify(level)
        #expect(result.solutions == [[1, 0, 1, 4]])
        // 41 partial prefixes refuted on the windows' reach boxes, 576 full settings judged exactly (plan §S4).
        #expect(result.work == 358)
    }

    // MARK: - Counterexample 1: the windows' order is part of the silhouette (SC-R03G1101-007)

    @Test func orderRefutesEveryOneOfTwentyFourSettings() throws {
        let level: Level = try SculptorCases.cxOrder()
        #expect(level.id == "r03-g11-cx-order")
        #expect(level.certifiedImpossible)
        #expect(Loop.variables(level) == [.amplitude(harmonic: 1), .phase(harmonic: 1)])
        #expect(level.settingCount == 24)
        let settings: [Enumerated] = Self.allSettings(level)
        #expect(settings.count == 24)
        let texts: [String] = Self.judgedTexts(level, PlainLevels.order)
        #expect(Self.tally(texts) == ["missedWindow:0": 6, "missedWindow:1": 1, "missedWindow:2": 17])
        #expect(Loop.physicalJudge(level, level.startSetting) == .missedWindow(window: 2))
        // Many settings visit all three windows, only in the loop's own order (plain model).
        var visitingAll: Int = 0
        for entry in settings {
            let points: [[Int]] = PlainLevels.order.samples(amplitudes: entry.setting.amplitudes,
                                                            phases: entry.setting.phases)
            var visited: Int = 0
            for window in PlainLevels.order.windows {
                var hit: Bool = false
                for point in points where PlainLoop.inside(point, window) { hit = true }
                if hit { visited += 1 }
            }
            if visited == 3 { visitingAll += 1 }
        }
        #expect(visitingAll == 17)
    }

    @Test func orderProductSearchRefutesAtTheEmptyPrefix() throws {
        let level: Level = try SculptorCases.cxOrder()
        var sizes: [Int] = []
        for variable in Loop.variables(level) { sizes.append(Loop.domain(level, variable).count) }
        #expect(sizes == [3, 8])
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 1_000, keepLimit: 1_000,
            violated: { (prefix: [Int]) -> Int? in Loop.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == 0)
        #expect(found.isEmpty)
        // The reach of 64 cannot turn the loop around: the empty prefix is refuted on the windows (plan §S4).
        #expect(outcome.work == 1)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return
        }
        #expect(refutation.entries == [.deadEnd(prefix: [], constraint: 0)])
        #expect(refutation.solutions.isEmpty)
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Loop.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (_: [Int]) -> Bool in false })
        #expect(solutions == 0)
    }

    @Test func orderCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try SculptorCases.cxOrder()
        #expect(Loop.judge(level, level.startSetting) == .impossible)
        let play: SinewaveSculptorPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome == .impossible)
        // `certifiedImpossible` is not a constraint: the start (indices 0, 0) fails on the windows.
        #expect(Loop.firstViolation(level, prefix: [0, 0]) == 0)
        #expect(Loop.violates(level, prefix: [0, 0], constraint: 0))
    }

    @Test func ownOrderSolvesSeventeenOfTwentyFourSettings() throws {
        let level: Level = try SculptorCases.cxOwnOrder()
        #expect(!level.certifiedImpossible)
        #expect(level.settingCount == 24)
        let settings: [Enumerated] = Self.allSettings(level)
        let texts: [String] = Self.judgedTexts(level, PlainLevels.ownOrder)
        var solving: [[Int]] = []
        for index in 0..<settings.count where texts[index] == "solved" { solving.append(settings[index].values) }
        // Amplitude 0 at every phase; amplitude 1 at phases 3 … 21; amplitude 2 at phases 3 and 21 (indices).
        let expected: [[Int]] = [[0, 0], [0, 1], [0, 2], [0, 3], [0, 4], [0, 5], [0, 6], [0, 7],
                                 [1, 1], [1, 2], [1, 3], [1, 4], [1, 5], [1, 6], [1, 7],
                                 [2, 1], [2, 7]]
        #expect(solving == expected)
        #expect(try Self.searchAndVerify(level).solutions == expected)
        #expect(Loop.judge(level, level.startSetting) == .solved)
    }

    // MARK: - Counterexample 2: an edge cuts a void between two clear samples

    @Test func edgeThirteenCutsTheVoidBetweenClearSamples() throws {
        let level: Level = try SculptorCases.fxSmall()
        let points: [[Int]] = Self.rows(level, Self.edgeCut)
        #expect(points == PlainLevels.small.samples(amplitudes: [6, 1, 1], phases: [0, 6, 20]))
        #expect(points[13] == [-201, -12])
        #expect(points[14] == [-168, -96])
        // No sample lies in the void: a test of the samples alone would call this loop solved.
        for index in 0..<24 {
            #expect(!PlainLoop.inside(points[index], PlainLevels.fixtureVoid), "sample \(index)")
        }
        #expect(PlainLoop.contacts(points, PlainLevels.fixtureVoid) == [13])
        let readout: LoopReadout = Loop.readout(level, Self.edgeCut)
        #expect(readout.windowsMet == 3)
        #expect(readout.windowSamples == [0, 14, 23])
        #expect(PlainLevels.small.windowMatch(points).used == [0, 14, 23])
        #expect(Self.contactRows(readout) == [[0, 13]])
        let expected: LoopJudgement = .voidTouched(void: 0, edge: 13)
        #expect(Loop.judge(level, Self.edgeCut) == expected)
        #expect(PlainLevels.small.judgement(amplitudes: [6, 1, 1], phases: [0, 6, 20]).text == "voidTouched:0,13")
        // Constraint numbering: void 0 is constraint 1 (indices amplitude 1 → 1, phase 6 → 2, amplitude 1 → 1,
        // phase 20 → 5).
        #expect(Loop.firstViolation(level, prefix: [1, 2, 1, 5]) == 1)
        #expect(Loop.violates(level, prefix: [1, 2, 1, 5], constraint: 1))
        // The same loop reached by play: 5 dial steps within the budget of 6; play stays open.
        let actions: [SinewaveSculptorAction] = [.step(control: "harmonic1.amplitude", direction: 1, tick: 1),
                                                 .step(control: "harmonic1.phase", direction: 1, tick: 2),
                                                 .step(control: "harmonic1.phase", direction: 1, tick: 3),
                                                 .step(control: "harmonic2.amplitude", direction: 1, tick: 4),
                                                 .step(control: "harmonic2.phase", direction: -1, tick: 5),
                                                 .commit(tick: 6)]
        let play: SinewaveSculptorPlay = Self.played(level, actions)
        #expect(play.setting == Self.edgeCut)
        #expect(play.moves == 5)
        #expect(play.outcome == .failedCommit(expected))
    }

    // MARK: - Counterexample 3: one sample cannot serve two windows

    @Test func oneSampleCannotServeTwoWindows() throws {
        let level: Level = try SculptorCases.cxSharedSample()
        #expect(level.id == "r03-g11-cx-shared-sample")
        #expect(level.windows.count == 5)
        let points: [[Int]] = Self.rows(level, Self.solution)
        #expect(points[0] == [208, -28])
        var inExtra: [Int] = []
        for index in 0..<24 {
            let point: [Int] = points[index]
            let windows: [[Int]] = PlainLevels.sharedSample.windows
            if PlainLoop.inside(point, windows[3]) || PlainLoop.inside(point, windows[4]) { inExtra.append(index) }
        }
        #expect(inExtra == [0])
        let readout: LoopReadout = Loop.readout(level, Self.solution)
        #expect(readout.windowsMet == 4)
        #expect(readout.windowSamples.isEmpty)
        #expect(PlainLevels.sharedSample.windowMatch(points).best == 4)
        let expected: LoopJudgement = .missedWindow(window: 4)
        #expect(Loop.judge(level, Self.solution) == expected)
        let plain: (text: String, constraint: Int?) = PlainLevels.sharedSample.judgement(amplitudes: [6, 1, 1],
                                                                                         phases: [0, 0, 16])
        #expect(plain.text == "missedWindow:4")
        #expect(Loop.firstViolation(level, prefix: [1, 0, 1, 4]) == 0)
        let play: SinewaveSculptorPlay = Self.played(level, Self.witnessActions)
        #expect(play.setting == Self.solution)
        #expect(play.outcome == .failedCommit(expected))
        // Over all 576 settings nothing solves; the solution is the only setting that meets four windows.
        let texts: [String] = Self.judgedTexts(level, PlainLevels.sharedSample)
        let tally: [String: Int] = ["missedWindow:0": 525, "missedWindow:1": 37, "missedWindow:2": 12,
                                    "missedWindow:3": 1, "missedWindow:4": 1]
        #expect(Self.tally(texts) == tally)
    }
}
