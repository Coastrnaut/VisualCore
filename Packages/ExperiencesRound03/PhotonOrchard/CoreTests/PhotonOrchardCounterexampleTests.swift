// PhotonOrchardCounterexampleTests — feature R03-G17-01 T-R03G1701-016 (agent D) (User Stories 3 and 5;
// SC-R03G1701-007, SC-R03G1701-008; spec §Certified fixture, §Counterexamples 1–3; contracts/photon-orchard-core.md).
// The certified fixture and the three counterexamples, each checked twice: by the kernel (`PhotonOrchardField`,
// `PhotonOrchardPlay`, `ProductSearch`, `RefutationChecker`) and by a plain evaluation written here (its own offset
// triples, its own box test, its own modulo 12 and its own loop set, never `LatticeAxis`, `GridPoint.stepped`,
// `isInside`, `HueStep` arithmetic or the kernel's field), over every setting of `OrchardFixtures.allSettings`. The
// judgement variants (recolour only, any one beam, pass-through, loops ignored) are written here too, as flags of
// that plain evaluation.
//
// Assumption (agent B's shared fixtures, written in parallel): `enum OrchardFixtures` provides `fxSmall()`,
// `cxTwin()`, `cxStop()` and `cxLoop()` (each `throws(PhotonOrchardError) -> PhotonOrchardLevel`, exactly as spec
// §Certified fixture and §Counterexamples give them, `cxTwin` with `certifiedImpossible: true`), `allSettings(_:)`
// (every `PhotonSetting` of the level, 6 per turnable prism, pinned prisms at the level's values) and
// `plainJudge(_:_:)` (the physical canonical text).
//
// `r03-g17-fx-small`: the start (directions 3, 0, 0, 3) reports `unripe(dark: [1], bruised: [0], lost: [0])` (beam 0
// back into emitter 0 at hue 3, beam 1 into fruit 0 at hue 7; six turns); all 216 settings are reachable; exactly one
// solves (prisms 0, 1, 2 = 1, 2, 5); solved 1, bruised only 1, dark and bruised 2, dark and lost 174, dark, bruised
// and lost 38. Fewest steps 5 with 30 shortest sequences, farthest 9, all 216 within the budget of 10.
// `ProductSearch`: 19 units, 13 dead ends on constraint 0 and 2 on 1. Recolouring without turning solves none.
// Counterexample 1 `r03-g17-cx-twin`: the start bruises fruit 0 (hues 0 and 3 arrive, target 3), the other five
// settings lose beam 0; none solves; 7 units (5 on 0, 1 on 1); the refutation checks; a commit reports
// `impossible`; ripening on any one matching beam would solve the start.
// Counterexample 2 `r03-g17-cx-stop`: the start reports `unripe(dark: [1], bruised: [], lost: [1])`; only direction
// 4 solves (beam 1 at hue 7 into fruit 1), 3 steps away by 2 sequences; 7 units (5 on 0); letting beams pass
// through fruits solves none.
// Counterexample 3 `r03-g17-cx-loop`: the start reports `unripe(dark: [], bruised: [], lost: [0])`; only direction 0
// solves, 2 steps away by one sequence; at direction 1 beam 0 ends in a loop; 7 units (5 on 0); ignoring loops
// solves directions 0 and 1.
// Every number was confirmed by the independent Python model (lead scripts g1701: model, ps, clar) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhotonOrchardCore

@Suite struct PhotonOrchardCounterexampleTests {
    typealias Field = PhotonOrchardField
    typealias Level = PhotonOrchardLevel

    // MARK: - A plain evaluation, written here

    /// Which parts of the rules the plain evaluation applies; `physical` applies them as written.
    struct Rules {
        /// A prism sends the beam along its direction; when false it only recolours it (recolour only).
        var turning: Bool = true
        /// A fruit is bruised only when no arriving beam has its hue (any one beam ripens it).
        var anyOne: Bool = false
        /// A fruit takes the beam's hue and lets it go on (pass-through) instead of absorbing it.
        var passThrough: Bool = false
        /// A beam caught in a loop is lost; when false a loop is not counted as lost (loops ignored).
        var loopsLost: Bool = true

        /// The rules as written.
        static let physical: Rules = Rules()
    }

    /// One object of the lattice: its kind (`emitter`, `prism`, `fruit`, `leaf`) and index.
    struct PlainObject {
        let kind: String
        let index: Int
    }

    /// One beam's run under the plain evaluation.
    struct PlainRun {
        /// The cells entered inside the lattice, in order.
        var cells: [[Int]] = []
        /// (fruit, hue) for each fruit reached.
        var arrivals: [[Int]] = []
        /// The hue when the run ended.
        var finalHue: Int = 0
        /// `f<i>`, `out`, `leaf`, `emitter` or `loop` (a pass-through beam never ends in a fruit).
        var end: String = ""
        /// Whether the beam counts as lost.
        var lost: Bool = false
    }

    /// The unit steps of directions 0 … 5 (+x, +y, +z, −x, −y, −z).
    static let offsets: [[Int]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]

    /// `value` reduced into 0 ..< 12.
    static func mod12(_ value: Int) -> Int {
        ((value % 12) + 12) % 12
    }

    /// Whether `cell` lies in the box 0 ..< size on every axis.
    static func inBox(_ cell: [Int], _ size: [Int]) -> Bool {
        for axis in 0..<3 where cell[axis] < 0 || cell[axis] >= size[axis] { return false }
        return true
    }

    /// Every occupied cell of `level` and its object.
    static func objects(_ level: Level) -> [[Int]: PlainObject] {
        var result: [[Int]: PlainObject] = [:]
        for (index, cell) in level.emitterCells.enumerated() {
            result[cell] = PlainObject(kind: "emitter", index: index)
        }
        for (index, cell) in level.prismCells.enumerated() { result[cell] = PlainObject(kind: "prism", index: index) }
        for (index, cell) in level.fruitCells.enumerated() { result[cell] = PlainObject(kind: "fruit", index: index) }
        for (index, cell) in level.leafCells.enumerated() { result[cell] = PlainObject(kind: "leaf", index: index) }
        return result
    }

    /// The run of emitter `emitter`'s beam under `rules`.
    static func plainRun(_ level: Level, _ setting: PhotonSetting, emitter: Int,
                         _ rules: Rules = .physical) -> PlainRun {
        let table: [[Int]: PlainObject] = Self.objects(level)
        var run: PlainRun = PlainRun()
        var cell: [Int] = level.emitterCells[emitter]
        var direction: Int = level.emitterDirections[emitter]
        var hue: Int = level.emitterHues[emitter]
        var seen: Set<[Int]> = []
        var steps: Int = 0
        while run.end.isEmpty {
            steps += 1
            if steps > 10_000 {
                Issue.record("plain run of emitter \(emitter) does not end")
                run.end = "runaway"
                break
            }
            let offset: [Int] = Self.offsets[direction]
            cell = [cell[0] + offset[0], cell[1] + offset[1], cell[2] + offset[2]]
            guard Self.inBox(cell, level.size) else {
                run.end = "out"
                break
            }
            run.cells.append(cell)
            guard let object = table[cell] else { continue }
            switch object.kind {
            case "leaf":
                run.end = "leaf"
            case "emitter":
                run.end = "emitter"
            case "fruit":
                run.arrivals.append([object.index, hue])
                if !rules.passThrough { run.end = "f" + String(object.index) }
            default:
                hue = Self.mod12(hue + level.prismShifts[object.index])
                if rules.turning { direction = setting.directions[object.index] }
                let key: [Int] = [object.index, direction, hue]
                if seen.contains(key) {
                    run.end = "loop"
                } else {
                    seen.insert(key)
                }
            }
        }
        run.finalHue = hue
        let caught: Bool = run.end == "loop" && !rules.loopsLost
        run.lost = run.arrivals.isEmpty && !caught
        return run
    }

    /// `values` joined by `,`.
    static func joined(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }

    /// The judgement as canonical text (`solved` or `unripe:<dark>:<bruised>:<lost>`) under `rules`.
    static func ruleText(_ level: Level, _ setting: PhotonSetting, _ rules: Rules = .physical) -> String {
        var arrivals: [[Int]] = Array(repeating: [], count: level.fruitCells.count)
        var lost: [Int] = []
        for emitter in 0..<level.emitterCells.count {
            let run: PlainRun = Self.plainRun(level, setting, emitter: emitter, rules)
            for arrival in run.arrivals { arrivals[arrival[0]].append(arrival[1]) }
            if run.lost { lost.append(emitter) }
        }
        var dark: [Int] = []
        var bruised: [Int] = []
        for (fruit, hues) in arrivals.enumerated() {
            let target: Int = level.fruitHues[fruit]
            if hues.isEmpty {
                dark.append(fruit)
            } else if rules.anyOne {
                if !hues.contains(target) { bruised.append(fruit) }
            } else {
                var wrong: Bool = false
                for hue in hues where hue != target { wrong = true }
                if wrong { bruised.append(fruit) }
            }
        }
        if dark.isEmpty && bruised.isEmpty && lost.isEmpty { return "solved" }
        let darkText: String = Self.joined(dark)
        let bruisedText: String = Self.joined(bruised)
        let lostText: String = Self.joined(lost)
        return "unripe:" + darkText + ":" + bruisedText + ":" + lostText
    }

    /// The prefix values of every setting the plain evaluation calls solved under `rules`, ascending.
    static func solvingUnder(_ level: Level, _ rules: Rules = .physical) -> [[Int]] {
        var result: [[Int]] = []
        for setting in OrchardFixtures.allSettings(level) {
            guard Self.ruleText(level, setting, rules) == "solved" else { continue }
            result.append(Self.values(level, setting))
        }
        result.sort { (a: [Int], b: [Int]) -> Bool in a.lexicographicallyPrecedes(b) }
        return result
    }

    // MARK: - Helpers

    /// The prefix values (the turnable prisms' directions) of `setting` in `Field.variables` order.
    static func values(_ level: Level, _ setting: PhotonSetting) -> [Int] {
        var result: [Int] = []
        for prism in Field.variables(level) { result.append(setting.directions[prism]) }
        return result
    }

    /// The setting of `values`, recording an issue when the kernel refuses them.
    static func setting(_ level: Level, _ values: [Int]) -> PhotonSetting {
        guard let result = Field.setting(level, values: values) else {
            Issue.record("setting(values: \(values)) refused")
            return level.startSetting
        }
        return result
    }

    /// The kernel's end of a beam as text: `f<i>`, `out`, `leaf`, `emitter` or `loop`.
    static func endText(_ end: BeamEnd) -> String {
        switch end {
        case .fruit(let index): return "f" + String(index)
        case .out: return "out"
        case .leaf: return "leaf"
        case .emitter: return "emitter"
        case .loop: return "loop"
        }
    }

    /// The kernel's trace of emitter `emitter` as (cells, final hue, end text).
    static func kernelBeam(_ level: Level, _ setting: PhotonSetting,
                           emitter: Int) -> (cells: [[Int]], finalHue: Int, end: String) {
        let beam: BeamReadout = Field.trace(level, setting, emitter: emitter)
        var cells: [[Int]] = []
        for point in beam.path { cells.append([point.x, point.y, point.z]) }
        return (cells, beam.finalHue.rawValue, Self.endText(beam.end))
    }

    /// Checks that the kernel's trace of emitter `emitter` equals the plain run.
    static func expectBeam(_ level: Level, _ setting: PhotonSetting, emitter: Int, cells: [[Int]], finalHue: Int,
                           end: String) {
        let kernel: (cells: [[Int]], finalHue: Int, end: String) = Self.kernelBeam(level, setting, emitter: emitter)
        #expect(kernel.cells == cells, "beam \(emitter) of \(setting.line)")
        #expect(kernel.finalHue == finalHue, "beam \(emitter) of \(setting.line)")
        #expect(kernel.end == end, "beam \(emitter) of \(setting.line)")
        let plain: PlainRun = Self.plainRun(level, setting, emitter: emitter)
        #expect(plain.cells == cells, "plain beam \(emitter) of \(setting.line)")
        #expect(plain.finalHue == finalHue, "plain beam \(emitter) of \(setting.line)")
        #expect(plain.end == end, "plain beam \(emitter) of \(setting.line)")
    }

    /// The one listed turn of `state` that turns prism `prism` by `direction`, applied, or nil (an issue is recorded)
    /// when no listed turn does.
    static func step(_ level: Level, _ state: PhotonSetting, prism: Int, direction: Int) -> PhotonSetting? {
        for move in Field.turns(level, state) where move.control == prism && move.direction == direction {
            if let next = Field.turned(level, state, move) { return next }
        }
        Issue.record("no turn of prism \(prism) by \(direction) from \(state.line)")
        return nil
    }

    /// Applies `count` turns of prism `prism` by `direction` from `state`; nil when one is missing.
    static func steps(_ level: Level, _ state: PhotonSetting, prism: Int, direction: Int,
                      count: Int) -> PhotonSetting? {
        var current: PhotonSetting = state
        for _ in 0..<count {
            guard let next = Self.step(level, current, prism: prism, direction: direction) else { return nil }
            current = next
        }
        return current
    }

    /// Breadth-first search over `turns` / `turned` from the start: each reachable setting's depth and the number of
    /// shortest turn sequences reaching it.
    static func shortestPaths(_ level: Level) -> (depths: [PhotonSetting: Int], paths: [PhotonSetting: Int]) {
        let start: PhotonSetting = level.startSetting
        var queue: [PhotonSetting] = [start]
        var depths: [PhotonSetting: Int] = [start: 0]
        var paths: [PhotonSetting: Int] = [start: 1]
        var head: Int = 0
        while head < queue.count {
            let state: PhotonSetting = queue[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for move in Field.turns(level, state) {
                guard let next = Field.turned(level, state, move) else {
                    Issue.record("listed turn refused: \(move)")
                    continue
                }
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

    /// Checks every setting of `level` (`level.settingCount` of them, all reachable): the physical judgement equals
    /// the plain evaluation written here and the shared fixtures' one, every kernel beam equals the plain run,
    /// `judge` is `impossible` exactly on a certified level, `setting(values:)` round-trips, the full-prefix
    /// `firstViolation` is nil exactly on solving settings and otherwise the smallest violated constraint (0 lost,
    /// 1 bruised, 2 dark), and `violates` is true exactly for the non-empty lists. Returns the physical judgements.
    static func judged(_ level: Level) -> [PhotonSetting: PhotonJudgement] {
        let reachable: [PhotonSetting: Int] = Self.shortestPaths(level).depths
        let enumerated: [PhotonSetting] = OrchardFixtures.allSettings(level)
        #expect(enumerated.count == level.settingCount)
        #expect(reachable.count == enumerated.count)
        var result: [PhotonSetting: PhotonJudgement] = [:]
        for setting in enumerated {
            let line: String = setting.line
            #expect(reachable[setting] != nil, "unreachable \(line)")
            let physical: PhotonJudgement = Field.physicalJudge(level, setting)
            let plain: String = Self.ruleText(level, setting)
            #expect(physical.canonicalText == plain, "\(line)")
            #expect(OrchardFixtures.plainJudge(level, setting) == plain, "\(line)")
            for emitter in 0..<level.emitterCells.count {
                let run: PlainRun = Self.plainRun(level, setting, emitter: emitter)
                let kernel: (cells: [[Int]], finalHue: Int, end: String) = Self.kernelBeam(level, setting,
                                                                                          emitter: emitter)
                #expect(kernel.cells == run.cells, "\(line) beam \(emitter)")
                #expect(kernel.finalHue == run.finalHue, "\(line) beam \(emitter)")
                #expect(kernel.end == run.end, "\(line) beam \(emitter)")
            }
            let judgement: PhotonJudgement = Field.judge(level, setting)
            #expect(judgement == (level.certifiedImpossible ? PhotonJudgement.impossible : physical), "\(line)")
            let values: [Int] = Self.values(level, setting)
            #expect(Field.setting(level, values: values) == setting, "\(line)")
            let violation: Int? = Field.firstViolation(level, prefix: values)
            var failing: [Bool] = [false, false, false]
            if case let .unripe(dark, bruised, lost) = physical {
                failing = [!lost.isEmpty, !bruised.isEmpty, !dark.isEmpty]
            }
            let expected: Int? = failing.firstIndex(of: true)
            #expect(violation == expected, "\(line)")
            #expect((violation == nil) == (plain == "solved"), "\(line)")
            for constraint in 0..<3 {
                let violates: Bool = Field.violates(level, prefix: values, constraint: constraint)
                #expect(violates == failing[constraint], "\(line) constraint \(constraint)")
            }
            result[setting] = physical
        }
        return result
    }

    /// How often each canonical text occurs.
    static func tally(_ judgements: [PhotonSetting: PhotonJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values { result[judgement.canonicalText, default: 0] += 1 }
        return result
    }

    /// How often each kind of outcome occurs: `solved`, or `dark`, `bruised` and `lost` joined by `+` for the
    /// non-empty lists of an `unripe` judgement.
    static func kinds(_ judgements: [PhotonSetting: PhotonJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .solved:
                result["solved", default: 0] += 1
            case .unripe(let dark, let bruised, let lost):
                var parts: [String] = []
                if !dark.isEmpty { parts.append("dark") }
                if !bruised.isEmpty { parts.append("bruised") }
                if !lost.isEmpty { parts.append("lost") }
                result[parts.joined(separator: "+"), default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The prefix values of the settings whose physical judgement is `wanted`, ascending.
    static func valuesJudged(_ level: Level, _ judgements: [PhotonSetting: PhotonJudgement],
                             _ wanted: PhotonJudgement) -> [[Int]] {
        var result: [[Int]] = []
        for (setting, judgement) in judgements where judgement == wanted { result.append(Self.values(level, setting)) }
        result.sort { (a: [Int], b: [Int]) -> Bool in a.lexicographicallyPrecedes(b) }
        return result
    }

    /// The search's work, solutions (prefix values) and dead ends per constraint.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
    }

    /// An exhaustive `ProductSearch` with the constraint form `Field.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        var sizes: [Int] = []
        for _ in Field.variables(level) { sizes.append(Field.domainSize) }
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Field.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return SearchResult(work: outcome.work, solutions: found, deadEnds: [:])
        }
        #expect(refutation.solutions == found)
        var deadEnds: [Int: Int] = [:]
        for entry in refutation.entries {
            if case .deadEnd(_, let constraint) = entry { deadEnds[constraint, default: 0] += 1 }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Field.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let setting = Field.setting(level, values: values) else { return false }
                return Field.physicalJudge(level, setting) == .solved
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds)
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [PhotonOrchardAction]) -> PhotonOrchardPlay {
        var play: PhotonOrchardPlay = PhotonOrchardPlay(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g17-fx-small

    @Test func smallFixtureStartLeavesFruitOneDarkBruisesFruitZeroAndLosesBeamZero() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(level.id == "r03-g17-fx-small")
        #expect(!level.certifiedImpossible)
        let start: PhotonSetting = level.startSetting
        #expect(start.directions == [3, 0, 0, 3])
        #expect(Self.values(level, start) == [3, 0, 0])
        #expect(Field.turns(level, start).count == 6)
        // Beam 0: (1,0,0), prism 0 (hue 3, sent −x), back through (1,0,0) into emitter 0.
        Self.expectBeam(level, start, emitter: 0, cells: [[1, 0, 0], [2, 0, 0], [1, 0, 0], [0, 0, 0]], finalHue: 3,
                        end: "emitter")
        // Beam 1: prism 2 (hue 7, sent +x) into fruit 0, whose target is 8.
        Self.expectBeam(level, start, emitter: 1, cells: [[1, 1, 1], [2, 1, 1]], finalHue: 7, end: "f0")
        let expected: PhotonJudgement = .unripe(dark: [1], bruised: [0], lost: [0])
        #expect(Field.judge(level, start) == expected)
        #expect(expected.canonicalText == "unripe:1:0:0")
        #expect(Self.ruleText(level, start) == "unripe:1:0:0")
        let play: PhotonOrchardPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:unripe:1:0:0")
    }

    @Test func smallFixtureSolvesAtExactlyOneOfTwoHundredSixteenSettings() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(Field.variables(level) == [0, 1, 2])
        #expect(level.settingCount == 216)
        let judgements: [PhotonSetting: PhotonJudgement] = Self.judged(level)
        #expect(judgements.count == 216)
        #expect(Self.valuesJudged(level, judgements, .solved) == [[1, 2, 5]])
        #expect(Self.kinds(judgements) == ["solved": 1, "bruised": 1, "dark+bruised": 2, "dark+lost": 174,
                                           "dark+bruised+lost": 38])
        let solution: PhotonSetting = Self.setting(level, [1, 2, 5])
        #expect(solution.directions == [1, 2, 5, 3])
        // Beam 0: prism 0 (hue 3, +y), prism 1 (hue 8, +z) into fruit 0.
        Self.expectBeam(level, solution, emitter: 0, cells: [[1, 0, 0], [2, 0, 0], [2, 1, 0], [2, 1, 1]],
                        finalHue: 8, end: "f0")
        // Beam 1: prism 2 (hue 7, −z), pinned prism 3 (hue 8, −x) into fruit 1.
        Self.expectBeam(level, solution, emitter: 1, cells: [[1, 1, 1], [1, 1, 0], [0, 1, 0]], finalHue: 8, end: "f1")
        #expect(Field.judge(level, solution) == .solved)
    }

    @Test func smallFixtureFewestStepsIsFiveWithThirtyShortestSequences() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(level.budget == 10)
        let search: (depths: [PhotonSetting: Int], paths: [PhotonSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths.count == 216)
        var farthest: Int = 0
        var withinBudget: Int = 0
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            if depth <= level.budget { withinBudget += 1 }
        }
        #expect(farthest == 9)
        #expect(withinBudget == 216)
        let solution: PhotonSetting = Self.setting(level, [1, 2, 5])
        #expect(search.depths[solution] == 5)
        #expect(search.paths[solution] == 30)
        // The witness: prism 0 down twice (3 → 1), prism 1 up twice (0 → 2), prism 2 down once (0 → 5);
        // 30 = 5! / (2! 2! 1!) orders.
        guard let first = Self.steps(level, level.startSetting, prism: 0, direction: -1, count: 2) else { return }
        guard let second = Self.steps(level, first, prism: 1, direction: 1, count: 2) else { return }
        guard let state = Self.steps(level, second, prism: 2, direction: -1, count: 1) else { return }
        #expect(state == solution)
    }

    @Test func smallFixtureProductSearchDoesNineteenUnits() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[1, 2, 5]])
        #expect(result.work == 19)
        #expect(result.deadEnds == [0: 13, 1: 2])
    }

    @Test func smallFixtureRecolouringWithoutTurningSolvesNone() throws {
        let level: Level = try OrchardFixtures.fxSmall()
        #expect(Self.solvingUnder(level) == [[1, 2, 5]])
        var recolourOnly: Rules = .physical
        recolourOnly.turning = false
        #expect(Self.solvingUnder(level, recolourOnly).isEmpty)
    }

    // MARK: - Counterexample 1: two beams, one fruit, hues that never agree (SC-R03G1701-007)

    @Test func twinRefusesEveryOneOfSixSettings() throws {
        let level: Level = try OrchardFixtures.cxTwin()
        #expect(level.id == "r03-g17-cx-twin")
        #expect(level.certifiedImpossible)
        #expect(Field.variables(level) == [0])
        #expect(level.settingCount == 6)
        let judgements: [PhotonSetting: PhotonJudgement] = Self.judged(level)
        #expect(judgements.count == 6)
        #expect(Self.valuesJudged(level, judgements, .solved).isEmpty)
        #expect(Self.tally(judgements) == ["unripe::0:": 1, "unripe:::0": 5])
        let bruise: PhotonJudgement = .unripe(dark: [], bruised: [0], lost: [])
        #expect(Self.valuesJudged(level, judgements, bruise) == [[0]])
        let lose: PhotonJudgement = .unripe(dark: [], bruised: [], lost: [0])
        #expect(Self.valuesJudged(level, judgements, lose) == [[1], [2], [3], [4], [5]])
        let start: PhotonSetting = level.startSetting
        #expect(Self.values(level, start) == [0])
        #expect(Field.physicalJudge(level, start) == bruise)
        // Hue 0 through the shift-0 prism and hue 3 straight in both reach fruit 0 (target 3).
        Self.expectBeam(level, start, emitter: 0, cells: [[1, 0, 0], [2, 0, 0]], finalHue: 0, end: "f0")
        Self.expectBeam(level, start, emitter: 1, cells: [[2, 0, 0]], finalHue: 3, end: "f0")
    }

    @Test func twinProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try OrchardFixtures.cxTwin()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.work == 7)
        #expect(result.deadEnds == [0: 5, 1: 1])
    }

    @Test func twinCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try OrchardFixtures.cxTwin()
        #expect(Field.judge(level, level.startSetting) == .impossible)
        let play: PhotonOrchardPlay = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the bruised fruit 0.
        #expect(Field.firstViolation(level, prefix: [0]) == 1)
        #expect(Field.violates(level, prefix: [0], constraint: 1))
        #expect(!Field.violates(level, prefix: [0], constraint: 0))
    }

    @Test func twinRipeningOnAnyOneBeamWouldSolveTheStart() throws {
        let level: Level = try OrchardFixtures.cxTwin()
        #expect(Self.solvingUnder(level).isEmpty)
        var anyOne: Rules = .physical
        anyOne.anyOne = true
        #expect(Self.solvingUnder(level, anyOne) == [[0]])
        #expect(Self.ruleText(level, level.startSetting, anyOne) == "solved")
    }

    // MARK: - Counterexample 2: a fruit absorbs the beam that reaches it

    @Test func stopSolvesAtExactlyOneSettingThreeStepsAwayByTwoSequences() throws {
        let level: Level = try OrchardFixtures.cxStop()
        #expect(level.id == "r03-g17-cx-stop")
        #expect(!level.certifiedImpossible)
        #expect(Field.variables(level) == [0])
        #expect(level.settingCount == 6)
        let start: PhotonSetting = level.startSetting
        #expect(Self.values(level, start) == [1])
        #expect(Field.physicalJudge(level, start) == .unripe(dark: [1], bruised: [], lost: [1]))
        let judgements: [PhotonSetting: PhotonJudgement] = Self.judged(level)
        #expect(judgements.count == 6)
        #expect(Self.tally(judgements) == ["solved": 1, "unripe:1::1": 5])
        #expect(Self.valuesJudged(level, judgements, .solved) == [[4]])
        let solution: PhotonSetting = Self.setting(level, [4])
        // Beam 0 stops in fruit 0; beam 1 passes (1,1,0), the prism (hue 7, −y) into fruit 1.
        Self.expectBeam(level, solution, emitter: 0, cells: [[1, 0, 0]], finalHue: 0, end: "f0")
        Self.expectBeam(level, solution, emitter: 1, cells: [[1, 1, 0], [2, 1, 0], [2, 0, 0]], finalHue: 7, end: "f1")
        let search: (depths: [PhotonSetting: Int], paths: [PhotonSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 3)
        #expect(search.paths[solution] == 2)
        // Direction 1 → 2 → 3 → 4 or 1 → 0 → 5 → 4.
        guard let up = Self.steps(level, start, prism: 0, direction: 1, count: 3) else { return }
        #expect(up == solution)
        guard let down = Self.steps(level, start, prism: 0, direction: -1, count: 3) else { return }
        #expect(down == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[4]])
        #expect(result.work == 7)
        #expect(result.deadEnds == [0: 5])
    }

    @Test func stopPassThroughFruitsSolveNone() throws {
        let level: Level = try OrchardFixtures.cxStop()
        #expect(Self.solvingUnder(level) == [[4]])
        var passThrough: Rules = .physical
        passThrough.passThrough = true
        #expect(Self.solvingUnder(level, passThrough).isEmpty)
    }

    // MARK: - Counterexample 3: a beam caught between two prisms is lost

    @Test func loopSolvesAtExactlyOneSettingTwoStepsAwayByOneSequence() throws {
        let level: Level = try OrchardFixtures.cxLoop()
        #expect(level.id == "r03-g17-cx-loop")
        #expect(!level.certifiedImpossible)
        #expect(Field.variables(level) == [0])
        #expect(level.settingCount == 6)
        let start: PhotonSetting = level.startSetting
        #expect(Self.values(level, start) == [4])
        #expect(Field.physicalJudge(level, start) == .unripe(dark: [], bruised: [], lost: [0]))
        let judgements: [PhotonSetting: PhotonJudgement] = Self.judged(level)
        #expect(judgements.count == 6)
        #expect(Self.tally(judgements) == ["solved": 1, "unripe:::0": 5])
        #expect(Self.valuesJudged(level, judgements, .solved) == [[0]])
        let solution: PhotonSetting = Self.setting(level, [0])
        Self.expectBeam(level, solution, emitter: 0, cells: [[1, 0, 0], [2, 0, 0]], finalHue: 1, end: "f0")
        Self.expectBeam(level, solution, emitter: 1, cells: [[2, 0, 0]], finalHue: 1, end: "f0")
        let caught: PhotonSetting = Self.setting(level, [1])
        #expect(Self.kernelBeam(level, caught, emitter: 0).end == "loop")
        #expect(Self.plainRun(level, caught, emitter: 0).end == "loop")
        let search: (depths: [PhotonSetting: Int], paths: [PhotonSetting: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 2)
        #expect(search.paths[solution] == 1)
        // Direction 4 → 5 → 0.
        guard let state = Self.steps(level, start, prism: 0, direction: 1, count: 2) else { return }
        #expect(state == solution)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[0]])
        #expect(result.work == 7)
        #expect(result.deadEnds == [0: 5])
    }

    @Test func loopIgnoringLoopsWouldSolveTwoSettings() throws {
        let level: Level = try OrchardFixtures.cxLoop()
        #expect(Self.solvingUnder(level) == [[0]])
        var loopsIgnored: Rules = .physical
        loopsIgnored.loopsLost = false
        #expect(Self.solvingUnder(level, loopsIgnored) == [[0], [1]])
    }
}
