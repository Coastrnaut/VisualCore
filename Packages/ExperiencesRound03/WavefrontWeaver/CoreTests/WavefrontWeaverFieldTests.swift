// WavefrontWeaverFieldTests — feature R03-G18-01 T-R03G1801-009 (FR-R03G1801-004 … 007, 010, 011; SC-R03G1801-004;
// spec decisions 2 … 7; research S2 … S4, S6). The source ids, the cosine table, every cell's distances, arrivals,
// intensity and node flag against the independent evaluation of `WeaverFixtures` (its own |Δx| + |Δy| + |Δz|, literal
// cosine values and `%` arithmetic) on every reachable state of four levels and 200 states of the cube, the named
// judgements, the prefix-sound constraint form (equal to a brute-force check of the decided sources on every prefix),
// the moves and their application, malformed states, the readout hash, the judgement digest and the descriptions.
//
// Predictions of the independent model (model.py and pins.py, outside the repository, 2026-12-23), repeated here:
// - r03-g18-fx-small: 7 moves at the start; no node anywhere at the start (unwoven:0,1,2:); 3,264 reachable states;
//   the first state with a burning forbidden cell in breadth-first order is 1,0,1p4;2,1,0p8 (unwoven:0,1,2:0, 4 steps
//   away); no reachable state has two face-adjacent nodes; domain sizes [18, 18, 12], the one solution [9, 8, 0].
// - r03-g18-cx-coherence: 144 reachable states; target intensity 15 at the start.
// - The readout hashes of the fixture's start 1109a33a…325a94d0 and solution 5aaffb11…a93559e2, the judgement digests
//   of r03-g18-fx-small de6a774a…8a72775a (3,264 states) and r03-g18-cx-coherence d65d0fef…588802eb (144 states),
//   all over the texts written in this file; duo and cube have no digest (more than 4,096 states). The lead compares
//   the printed values with the full predictions.
//
// Pinning rule (tasks.md): a pinned value "RECORD" prints the computed hash and records an Issue; the lead pins the
// value after two host runs agree. Explicit types, plain loops, fixed values.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

@Suite struct WavefrontWeaverFieldTests {
    typealias Level = WavefrontWeaverLevel
    typealias Field = WavefrontWeaverField
    typealias F = WeaverFixtures

    // MARK: Pinned values (RECORD: the lead fills these in after two agreeing host runs)

    /// The pinned readout hash of the r03-g18-fx-small start. "RECORD" until the lead pins the value printed by two
    /// agreeing host runs; a "RECORD" pin records an Issue.
    static let pinnedStartReadout: String =
        "1109a33a6dba08ca8fb054e13375db89229e6b455be8050d5ab1a2fc325a94d0"

    /// The pinned readout hash of the r03-g18-fx-small solution. "RECORD" likewise.
    static let pinnedSolutionReadout: String =
        "5aaffb114e02e79c2b033df1ee20b4eb2fa25d454c55cf46c0777679a93559e2"

    /// The pinned judgement digest of r03-g18-fx-small (3,264 reachable states). "RECORD" likewise.
    static let pinnedSmallDigest: String =
        "de6a774a3c12c4a3e44ba8e911135da28f2e958a7ae78114eecf0f448a72775a"

    /// The pinned judgement digest of r03-g18-cx-coherence (144 reachable states). "RECORD" likewise.
    static let pinnedCoherenceDigest: String =
        "d65d0fefc8db72721345001f47745fa437f3818b0c8a93afd7b45d62588802eb"

    // MARK: Independent helpers

    /// Every vector whose entry i lies in 0 ..< `sizes[i]`, in lexicographic order (a mixed-radix odometer); one
    /// empty vector for no sizes.
    static func vectors(_ sizes: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        var current: [Int] = Array(repeating: 0, count: sizes.count)
        while true {
            result.append(current)
            var position: Int = sizes.count - 1
            while position >= 0 && current[position] == sizes[position] - 1 {
                current[position] = 0
                position -= 1
            }
            if position < 0 { return result }
            current[position] += 1
        }
    }

    /// The plain domain sizes: per source, the cell count if not anchored, then 12 if not locked.
    static func plainSizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        let count: Int = F.plainCells(level).count
        for source in 0..<level.sourceCells.count {
            if !level.anchored.contains(source) { result.append(count) }
            if !level.locked.contains(source) { result.append(12) }
        }
        return result
    }

    /// The state of the full value vector `values` (one value per variable, each inside its domain), by plain
    /// assignment.
    static func plainState(_ level: Level, _ values: [Int]) -> WeaveState {
        let cells: [[Int]] = F.plainCells(level)
        var positions: [[Int]] = level.sourceCells
        var phases: [Int] = level.sourcePhases
        var slot: Int = 0
        for source in 0..<level.sourceCells.count {
            if !level.anchored.contains(source) {
                positions[source] = cells[values[slot]]
                slot += 1
            }
            if !level.locked.contains(source) {
                phases[source] = values[slot]
                slot += 1
            }
        }
        return F.state(positions, phases)
    }

    /// Whether `state` is a legal placement by plain checks: no source on a rock, no two sources on one cell.
    static func plainLegal(_ level: Level, _ state: WeaveState) -> Bool {
        for index in 0..<state.positions.count {
            let cell: [Int] = F.plainTriple(state.positions[index])
            for rock in level.rockCells where rock == cell { return false }
            for other in 0..<index where state.positions[other] == state.positions[index] { return false }
        }
        return true
    }

    /// A kernel move in the plain form (source, kind, arg).
    static func plain(_ move: WeaveMove) -> (source: Int, kind: String, arg: Int) {
        switch move {
        case let .move(source, axis): return (source, "move", axis.rawValue)
        case let .turn(turn): return (turn.control, "turn", turn.direction)
        }
    }

    /// The plain readout text of `state` (the format of `readoutHash`).
    static func plainReadoutText(_ level: Level, _ state: WeaveState) -> String {
        var sources: [String] = []
        for source in 0..<state.positions.count {
            let cell: GridPoint = state.positions[source]
            var part: String = String(source) + ":" + String(cell.x)
            part += "," + String(cell.y) + "," + String(cell.z)
            part += "p" + String(state.phases[source])
            if level.anchored.contains(source) { part += "a" }
            if level.locked.contains(source) { part += "l" }
            sources.append(part)
        }
        var nodes: [String] = []
        var intensities: [String] = []
        for cell in F.plainCells(level) {
            if F.plainIsNode(level, state, cell: cell) {
                nodes.append(String(cell[0]) + "," + String(cell[1]) + "," + String(cell[2]))
            }
            intensities.append(String(F.plainIntensity(level, state, cell: cell)))
        }
        var targets: [String] = []
        for index in 0..<level.targetCells.count {
            let lit: Bool = F.plainIsNode(level, state, cell: level.targetCells[index])
            targets.append(String(index) + ":" + (lit ? "l" : "d"))
        }
        var forbidden: [String] = []
        for index in 0..<level.forbiddenCells.count {
            let burning: Bool = F.plainIsNode(level, state, cell: level.forbiddenCells[index])
            forbidden.append(String(index) + ":" + (burning ? "b" : "q"))
        }
        let size: [Int] = level.size
        var text: String = "lattice \(size[0]),\(size[1]),\(size[2]) lambda \(level.wavelength)\n"
        text += "sources " + sources.joined(separator: ";") + "\n"
        text += "nodes " + nodes.joined(separator: ";") + "\n"
        text += "intensity " + intensities.joined(separator: ",") + "\n"
        text += "targets " + targets.joined(separator: ";") + "\n"
        text += "forbidden " + forbidden.joined(separator: ";") + "\n"
        return text + "judgement " + F.plainJudge(level, state) + "\n"
    }

    /// The independent digest text: one line per reachable state, or nil above `limit`.
    static func plainDigestText(_ level: Level, limit: Int) -> (text: String, states: Int)? {
        guard let reached = F.plainReachable(level, limit: limit) else { return nil }
        var text: String = ""
        for state in reached { text += F.plainLine(state) + " " + F.plainVerdict(level, state) + "\n" }
        return (text, reached.count)
    }

    /// The number of mismatches between the kernel and the independent evaluation at `state`: every cell's
    /// distances, arrivals, intensity and node flag (also through `cell(_:_:at:)`), intensity = 8 · sources exactly on
    /// nodes, every target and forbidden mark, and both judgements.
    static func mismatches(_ level: Level, _ state: WeaveState) -> Int {
        var count: Int = 0
        let readout: WavefrontReadout = Field.readout(level, state)
        let cells: [[Int]] = F.plainCells(level)
        if readout.cells.count != cells.count { return 1 }
        let sources: Int = level.sourceCells.count
        for index in 0..<cells.count {
            let shown: WeaveCellReadout = readout.cells[index]
            let cell: [Int] = cells[index]
            if F.plainTriple(shown.cell) != cell { count += 1 }
            if shown.distances != F.plainDistances(state, cell: cell) { count += 1 }
            if shown.arrivals != F.plainArrivals(level, state, cell: cell) { count += 1 }
            if shown.intensity != F.plainIntensity(level, state, cell: cell) { count += 1 }
            if shown.isNode != F.plainIsNode(level, state, cell: cell) { count += 1 }
            if shown.isNode != (shown.intensity == 8 * sources) { count += 1 }
            if Field.cell(level, state, at: shown.cell) != shown { count += 1 }
        }
        for index in 0..<level.targetCells.count {
            let lit: Bool = F.plainIsNode(level, state, cell: level.targetCells[index])
            let mark: WeaveMarkState = lit ? .lit : .dark
            if readout.targets[index] != mark { count += 1 }
        }
        for index in 0..<level.forbiddenCells.count {
            let burning: Bool = F.plainIsNode(level, state, cell: level.forbiddenCells[index])
            let mark: WeaveMarkState = burning ? .burning : .quiet
            if readout.forbidden[index] != mark { count += 1 }
        }
        if Field.physicalJudge(level, state).canonicalText != F.plainJudge(level, state) { count += 1 }
        if Field.judge(level, state).canonicalText != F.plainVerdict(level, state) { count += 1 }
        return count
    }

    // MARK: Source ids

    @Test func sourceIDsRoundTripAndRefuseNonCanonicalText() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cube(), try F.line()]
        for level in levels {
            var ids: Set<String> = []
            for source in 0..<level.sourceCells.count {
                let expected: String = "s" + String(source)
                #expect(Field.sourceID(level, source: source) == expected, "\(level.id) source \(source)")
                #expect(Field.source(level, id: expected) == source, "\(level.id) \(expected) round-trips")
                ids.insert(expected)
            }
            #expect(ids.count == level.sourceCells.count, "\(level.id): one id per source")
            #expect(Field.sourceID(level, source: -1) == nil, "\(level.id) source −1")
            #expect(Field.sourceID(level, source: level.sourceCells.count) == nil, "\(level.id) past the sources")
        }
        let small: Level = levels[0]
        #expect(Field.source(small, id: "s0") == 0 && Field.source(small, id: "s1") == 1, "s0 and s1 on the fixture")
        let refused: [String] = ["s2", "s01", "s-1", "s+1", "S1", "s", "p1", "", " s1", "s1 ", "ss1", "s 1", "x"]
        for text in refused { #expect(Field.source(small, id: text) == nil, "\(text) is refused") }
        let cube: Level = levels[1]
        #expect(Field.source(cube, id: "s3") == 3 && Field.source(cube, id: "s4") == nil, "four sources")
    }

    // MARK: Cells

    @Test func cosineTableIsTheLiteralTable() {
        #expect(Field.cosineTable == [8, 7, 4, 0, -4, -7, -8, -7, -4, 0, 4, 7])
        #expect(Field.cosineTable == F.plainTable)
    }

    @Test func everyReachableStateOfFourLevelsMatchesTheIndependentEvaluation() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxParity(), try F.cxCoherence(), try F.cxWrap()]
        let expectedCounts: [Int] = [3_264, 36, 144, 12]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let reached: [WeaveState] = F.plainReachable(level, limit: 4_096) ?? []
            #expect(reached.count == expectedCounts[position], "\(level.id) reachable states")
            var count: Int = 0
            for state in reached { count += Self.mismatches(level, state) }
            #expect(count == 0, "\(level.id): cells, marks and judgements equal the plain evaluation")
        }
    }

    @Test func pseudoRandomStatesOfTheCubeMatchTheIndependentEvaluation() throws {
        let cube: Level = try F.cube()
        let cells: [[Int]] = F.plainCells(cube)
        var generator: F.LCG = F.LCG(seed: 1)
        var count: Int = 0
        for _ in 0..<200 {
            var positions: [[Int]] = []
            var phases: [Int] = []
            for _ in 0..<4 {
                positions.append(cells[generator.next(below: 64)])
                phases.append(generator.next(below: 12))
            }
            let state: WeaveState = F.state(positions, phases)
            count += Self.mismatches(cube, state)
        }
        #expect(count == 0, "r03-g18-cube: 200 states from the LCG (seed 1)")
        for level in try F.fixtures() {
            #expect(Self.mismatches(level, level.startState) == 0, "\(level.id) start")
        }
    }

    @Test func cellReadoutsOfTheFixture() throws {
        let small: Level = try F.fxSmall()
        let start: WavefrontReadout = Field.readout(small, small.startState)
        #expect(start.cells.count == 18 && start.targets.count == 3 && start.forbidden.count == 1)
        #expect(start.nodes.isEmpty, "no node anywhere at the start")
        #expect(start.targets == [.dark, .dark, .dark] && start.forbidden == [.quiet])
        let corner: WeaveCellReadout = Field.cell(small, small.startState, at: GridPoint(x: 2, y: 2, z: 0))
        #expect(corner.distances == [5, 2] && corner.arrivals == [0, 6] && corner.intensity == 0 && !corner.isNode)
        let solved: WavefrontReadout = Field.readout(small, F.fxSolution)
        #expect(solved.targets == [.lit, .lit, .lit] && solved.forbidden == [.quiet])
        #expect(solved.nodes.count == 6, "six nodes at the solution")
        let under: WeaveCellReadout = Field.cell(small, F.fxSolution, at: GridPoint(x: 2, y: 2, z: 0))
        #expect(under.distances == [5, 0] && under.arrivals == [0, 0] && under.isNode, "a node under source 1")
        #expect(under.intensity == 16)
        let forbidden: WeaveCellReadout = Field.cell(small, F.fxSolution, at: GridPoint(x: 2, y: 1, z: 1))
        #expect(forbidden.arrivals == [4, 8] && !forbidden.isNode, "source 0 reaches the forbidden cell at index 4")
        let texts: [String] = [WeaveMarkState.lit.text, WeaveMarkState.dark.text, WeaveMarkState.burning.text,
                               WeaveMarkState.quiet.text]
        #expect(texts == ["l", "d", "b", "q"])
    }

    // MARK: Judgements

    /// One named state: a level, a state and the expected judgements (the field's and the verdict with the flag).
    struct Named {
        let label: String
        let level: Level
        let state: WeaveState
        let physical: WeaveJudgement
        let verdict: WeaveJudgement
    }

    /// The first state of the fixture's breadth-first walk with a burning forbidden cell, found by the test's own
    /// search (the model: 1,0,1p4;2,1,0p8).
    static func firstBurning(_ level: Level) -> WeaveState? {
        for state in F.plainReachable(level, limit: 4_096) ?? [] where F.plainJudge(level, state).hasSuffix(":0") {
            return state
        }
        return nil
    }

    /// The fixed states of the task (at least 8), with the independent model's verdicts.
    static func named() throws -> [Named] {
        let small: Level = try F.fxSmall()
        let parity: Level = try F.cxParity()
        let coherence: Level = try F.cxCoherence()
        let wrap: Level = try F.cxWrap()
        let line: Level = try F.line()
        let tall: Level = try F.tall()
        var result: [Named] = []
        func add(_ label: String, _ level: Level, _ state: WeaveState, _ physical: WeaveJudgement,
                 _ verdict: WeaveJudgement) {
            result.append(Named(label: label, level: level, state: state, physical: physical, verdict: verdict))
        }
        func unwoven(_ missing: [Int], _ burning: [Int]) -> WeaveJudgement {
            .unwoven(missing: missing, burning: burning)
        }
        add("the fixture's solution (a node under source 1)", small, F.fxSolution, .woven, .woven)
        add("the fixture's start (no node at all)", small, small.startState, unwoven([0, 1, 2], []),
            unwoven([0, 1, 2], []))
        let burning: WeaveState = F.state([[1, 0, 1], [2, 1, 0]], [4, 8])
        add("a burning forbidden cell", small, burning, unwoven([0, 1, 2], [0]), unwoven([0, 1, 2], [0]))
        add("high intensity, not a node (counterexample 2's start)", coherence, coherence.startState, unwoven([0], []),
            unwoven([0], []))
        add("counterexample 2 woven", coherence, F.state([[0, 0, 0], [2, 0, 0]], [11, 11]), .woven, .woven)
        add("only (2, 0, 0) peaks (counterexample 1's start)", parity, parity.startState, unwoven([0], []), .impossible)
        add("the other target peaks (counterexample 1)", parity, F.state([[0, 0, 0]], [6]), unwoven([1], []),
            .impossible)
        add("counterexample 3's start", wrap, wrap.startState, unwoven([0], []), unwoven([0], []))
        add("counterexample 3 woven after the wrap", wrap, F.state([[0, 0, 0]], [11]), .woven, .woven)
        add("the line's start", line, line.startState, unwoven([0], []), unwoven([0], []))
        add("the line woven", line, F.state([[0, 0, 0]], [4]), .woven, .woven)
        add("a certified tall lattice", tall, tall.startState, unwoven([0, 1], []), .impossible)
        return result
    }

    @Test func namedStatesMatchTheIndependentEvaluation() throws {
        let states: [Named] = try Self.named()
        #expect(states.count >= 8)
        for named in states {
            let physical: WeaveJudgement = Field.physicalJudge(named.level, named.state)
            #expect(physical == named.physical, "\(named.label): \(physical.canonicalText)")
            #expect(physical.canonicalText == F.plainJudge(named.level, named.state), "\(named.label)")
            let verdict: WeaveJudgement = Field.judge(named.level, named.state)
            #expect(verdict == named.verdict, "\(named.label) verdict: \(verdict.canonicalText)")
            #expect(verdict.canonicalText == F.plainVerdict(named.level, named.state), "\(named.label)")
            #expect(Self.mismatches(named.level, named.state) == 0, "\(named.label) readout")
        }
        let small: Level = try F.fxSmall()
        #expect(Self.firstBurning(small) == F.state([[1, 0, 1], [2, 1, 0]], [4, 8]), "the test's own search")
        let coherence: Level = try F.cxCoherence()
        let target: WeaveCellReadout = Field.cell(coherence, coherence.startState, at: GridPoint(x: 1, y: 0, z: 0))
        #expect(target.arrivals == [0, 1] && target.intensity == 15 && !target.isNode, "15 of 16 is not a node")
        #expect(WeaveJudgement.woven.canonicalText == "woven")
        #expect(WeaveJudgement.impossible.canonicalText == "impossible")
        #expect(WeaveJudgement.unwoven(missing: [0, 1, 2], burning: []).canonicalText == "unwoven:0,1,2:")
        #expect(WeaveJudgement.unwoven(missing: [], burning: [0]).canonicalText == "unwoven::0")
        let starts: [String] = ["unwoven:0,1,2:", "impossible", "unwoven:0:", "unwoven:0:", "unwoven:0:", "impossible",
                                "impossible", "unwoven:0,1:", "impossible", "unwoven:0:"]
        let physical: [String] = ["unwoven:0,1,2:", "unwoven:0:", "unwoven:0:", "unwoven:0:", "unwoven:0:",
                                  "unwoven:0,1:", "unwoven:0,1:", "unwoven:0,1:", "unwoven:0,1,2,3,4,5,6,7:",
                                  "unwoven:0:"]
        let levels: [Level] = try F.fixtures()
        for index in 0..<levels.count {
            let level: Level = levels[index]
            #expect(Field.judge(level, level.startState).canonicalText == starts[index], "\(level.id)")
            #expect(Field.physicalJudge(level, level.startState).canonicalText == physical[index], "\(level.id)")
        }
    }

    @Test func faceNeighboursAreNeverBothNodes() throws {
        let levels: [Level] = [try F.cxParity(), try F.fxSmall()]
        for level in levels {
            var pairs: Int = 0
            var woven: Int = 0
            for state in F.plainReachable(level, limit: 4_096) ?? [] {
                let readout: WavefrontReadout = Field.readout(level, state)
                for shown in readout.cells where shown.isNode {
                    for axis in [LatticeAxis.plusX, .plusY, .plusZ] {
                        guard let next = shown.cell.stepped(along: axis), let index = level.cellIndex(next) else {
                            continue
                        }
                        if readout.cells[index].isNode { pairs += 1 }
                    }
                }
                if Field.physicalJudge(level, state) == .woven { woven += 1 }
            }
            #expect(pairs == 0, "\(level.id): no two face-adjacent nodes in any reachable state")
            #expect(woven == (level.certifiedImpossible ? 0 : 1), "\(level.id) woven states")
        }
        let parity: Level = try F.cxParity()
        #expect(Field.readout(parity, parity.startState).nodes == [GridPoint(x: 0, y: 0, z: 0),
                                                                   GridPoint(x: 2, y: 0, z: 0)])
    }

    // MARK: Constraint form

    @Test func domainSizesAndStates() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.constraintCount(small) == 3)
        #expect(Field.domainSizes(small) == [18, 18, 12])
        let parity: Level = try F.cxParity()
        let coherence: Level = try F.cxCoherence()
        let wrap: Level = try F.cxWrap()
        #expect(Field.domainSizes(parity) == [3, 12])
        #expect(Field.domainSizes(coherence) == [12, 12])
        #expect(Field.domainSizes(wrap) == [12])
        for level in try F.fixtures() {
            #expect(Field.domainSizes(level) == Self.plainSizes(level), "\(level.id) domain sizes")
        }
        #expect(Field.state(small, values: [9, 8, 0]) == F.fxSolution)
        #expect(Field.state(small, values: [9, 2, 10]) == small.startState, "the start's values")
        let refused: [[Int]] = [[18, 8, 0], [9, 18, 0], [9, 8, 12], [-1, 8, 0], [9, 8, -1], [9, 8], [9, 8, 0, 0], []]
        for values in refused { #expect(Field.state(small, values: values) == nil, "\(values) is refused") }
        let cube: Level = try F.cube()
        #expect(Field.domainSizes(cube) == [12, 64, 12, 64])
        let cubeState: WeaveState? = Field.state(cube, values: [1, 63, 2, 21])
        #expect(cubeState == F.state([[0, 0, 0], [3, 3, 3], [0, 3, 0], [1, 1, 1]], [1, 3, 2, 9]))
    }

    @Test func constraintFormEqualsTheDecidedSourcesOnEveryPrefix() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxParity(), try F.cxCoherence(), try F.cxWrap()]
        let expectedSolutions: [[[Int]]] = [[[9, 8, 0]], [], [[11, 11]], [[11]]]
        for position in 0..<levels.count {
            let level: Level = levels[position]
            let sizes: [Int] = Field.domainSizes(level)
            var solutions: [[Int]] = []
            var inexact: Int = 0
            var different: Int = 0
            var unreported: Int = 0
            for cut in 0...sizes.count {
                for prefix in Self.vectors(Array(sizes[0..<cut])) {
                    let first: Int? = Field.firstViolation(level, prefix: prefix)
                    if first != F.plainFirstViolation(level, prefix: prefix) { different += 1 }
                    let flags: [Bool] = F.plainFlags(level, prefix: prefix)
                    for constraint in 0..<3 {
                        let violated: Bool = Field.violates(level, prefix: prefix, constraint: constraint)
                        if violated != flags[constraint] { different += 1 }
                    }
                    if let reported = first, !Field.violates(level, prefix: prefix, constraint: reported) {
                        unreported += 1
                    }
                    guard cut == sizes.count else { continue }
                    let state: WeaveState = Self.plainState(level, prefix)
                    let weaves: Bool = Self.plainLegal(level, state) && F.plainJudge(level, state) == "woven"
                    if weaves { solutions.append(prefix) }
                    if (first == nil) != weaves { inexact += 1 }
                    if Field.state(level, values: prefix) != state { different += 1 }
                }
            }
            #expect(solutions == expectedSolutions[position], "\(level.id) solutions")
            #expect(different == 0, "\(level.id): equal to the brute-force check of the decided sources")
            #expect(inexact == 0, "\(level.id): a full prefix is refuted exactly when it is not a legal weave")
            #expect(unreported == 0, "\(level.id): violates is true for every reported constraint")
        }
    }

    @Test func noPrefixOfASolutionIsRefuted() throws {
        let levels: [Level] = [try F.fxSmall(), try F.cxCoherence(), try F.cxWrap(), try F.line(), try F.tall()]
        for level in levels {
            let sizes: [Int] = Field.domainSizes(level)
            var refuted: Int = 0
            var solving: Int = 0
            for values in Self.vectors(sizes) {
                let state: WeaveState = Self.plainState(level, values)
                guard Self.plainLegal(level, state), F.plainJudge(level, state) == "woven" else { continue }
                solving += 1
                for cut in 0...sizes.count where Field.firstViolation(level, prefix: Array(values[0..<cut])) != nil {
                    refuted += 1
                }
            }
            #expect(refuted == 0, "\(level.id): \(solving) solutions, no prefix refuted")
        }
    }

    @Test func constraintFormSpotChecks() throws {
        let small: Level = try F.fxSmall()
        #expect(Field.firstViolation(small, prefix: []) == nil, "nothing decided")
        #expect(Field.firstViolation(small, prefix: [10]) == 1, "source 0 decided at (1, 0, 1) misses a target")
        #expect(Field.firstViolation(small, prefix: [9]) == nil, "source 0 at its start reaches every target in phase")
        #expect(Field.firstViolation(small, prefix: [9, 9]) == nil, "source 1 has no phase yet, so it is undecided")
        #expect(Field.firstViolation(small, prefix: [9, 9, 0]) == 0, "source 1 on source 0's cell")
        #expect(Field.firstViolation(small, prefix: [9, 12, 0]) == 0, "source 1 on the rock (0, 1, 1)")
        #expect(Field.firstViolation(small, prefix: [9, 8, 0]) == nil, "the solution")
        #expect(Field.firstViolation(small, prefix: [9, 8, 0, 99]) == nil, "entries past the variables are ignored")
        #expect(Field.firstViolation(small, prefix: [9, 8, 1]) == 1, "source 1 one twelfth off")
        #expect(Field.firstViolation(small, prefix: [18, 8, 0]) == nil, "18 leaves source 0 undecided")
        #expect(Field.firstViolation(small, prefix: [18, 8, 1]) == 1, "source 0 undecided; source 1 out of phase")
        #expect(Field.firstViolation(small, prefix: [9, -1, 0]) == nil, "−1 leaves source 1 undecided")
        #expect(!Field.violates(small, prefix: [9, 9], constraint: 3), "no constraint 3")
        #expect(!Field.violates(small, prefix: [9, 9], constraint: -1), "no constraint −1")
        let parity: Level = try F.cxParity()
        #expect(Field.firstViolation(parity, prefix: []) == nil, "the certified flag is not a constraint")
        #expect(Field.firstViolation(parity, prefix: [2, 0]) == 1, "only (2, 0, 0) peaks")
        let coherence: Level = try F.cxCoherence()
        #expect(Field.firstViolation(coherence, prefix: [11]) == nil, "source 1 still undecided")
        #expect(Field.firstViolation(coherence, prefix: [10]) == 1, "source 0 out of phase at the target")
        #expect(Field.firstViolation(coherence, prefix: [11, 11]) == nil, "counterexample 2 woven")
    }

    // MARK: Moves

    @Test func movesAtTheFixtureStart() throws {
        let small: Level = try F.fxSmall()
        guard let up = DialTurn(control: 1, direction: 1), let down = DialTurn(control: 1, direction: -1) else {
            Issue.record("source 1 turns")
            return
        }
        let expected: [WeaveMove] = [.move(source: 0, axis: .plusX), .move(source: 0, axis: .minusZ),
                                     .move(source: 1, axis: .plusY), .move(source: 1, axis: .plusZ),
                                     .move(source: 1, axis: .minusX), .turn(up), .turn(down)]
        #expect(Field.moves(small, small.startState) == expected, "7 moves at the start")
        let start: WeaveState = small.startState
        let refused: [WeaveMove] = [.move(source: 0, axis: .plusY), .move(source: 1, axis: .minusY),
                                    .move(source: 2, axis: .plusX), .move(source: -1, axis: .plusX)]
        for move in refused { #expect(Field.applied(small, start, move) == nil, "\(move) is refused") }
        if let lockedUp = DialTurn(control: 0, direction: 1), let stranger = DialTurn(control: 2, direction: 1) {
            #expect(Field.applied(small, start, .turn(lockedUp)) == nil, "source 0's phase is locked")
            #expect(Field.applied(small, start, .turn(stranger)) == nil, "there is no source 2")
        }
        let neighbours: WeaveState = F.state([[1, 0, 0], [2, 0, 0]], [4, 10])
        #expect(Field.applied(small, neighbours, .move(source: 1, axis: .minusX)) == nil, "onto source 0")
        #expect(Field.applied(small, neighbours, .move(source: 0, axis: .plusX)) == nil, "onto source 1")
        let low: WeaveState = F.state([[0, 0, 1], [2, 0, 0]], [4, 0])
        #expect(Field.applied(small, low, .turn(down)) == F.state([[0, 0, 1], [2, 0, 0]], [4, 11]), "0 − 1 wraps to 11")
        let high: WeaveState = F.state([[0, 0, 1], [2, 0, 0]], [4, 11])
        #expect(Field.applied(small, high, .turn(up)) == low, "11 + 1 wraps to 0")
        var walk: WeaveState = start
        let witness: [WeaveMove] = [.move(source: 1, axis: .plusY), .move(source: 1, axis: .plusY), .turn(up),
                                    .turn(up)]
        for move in witness {
            guard let next = Field.applied(small, walk, move) else {
                Issue.record("witness move \(move) refused")
                return
            }
            walk = next
        }
        #expect(walk == F.fxSolution && Field.judge(small, walk) == .woven, "the 4-step witness weaves")
        let line: Level = try F.line()
        #expect(Field.applied(line, line.startState, .move(source: 0, axis: .plusX)) == nil, "an anchored source")
    }

    @Test func movesAndAppliedEqualThePlainRuleOnEveryReachableState() throws {
        let levels: [Level] = [try F.fxSmall(), try F.tall(), try F.cxParity()]
        for level in levels {
            var differences: Int = 0
            var states: Int = 0
            for state in F.plainReachable(level, limit: 4_096) ?? [] {
                states += 1
                let moves: [WeaveMove] = Field.moves(level, state)
                let plain: [(source: Int, kind: String, arg: Int)] = F.plainMoves(level, state)
                if moves.count != plain.count {
                    differences += 1
                    continue
                }
                for index in 0..<moves.count {
                    let mine: (source: Int, kind: String, arg: Int) = Self.plain(moves[index])
                    let theirs: (source: Int, kind: String, arg: Int) = plain[index]
                    if mine.source != theirs.source || mine.kind != theirs.kind || mine.arg != theirs.arg {
                        differences += 1
                    }
                    let expected: WeaveState = F.plainApplied(level, state, source: theirs.source, kind: theirs.kind,
                                                              arg: theirs.arg)
                    if Field.applied(level, state, moves[index]) != expected { differences += 1 }
                }
            }
            #expect(states > 0 && differences == 0, "\(level.id): moves and applied equal the plain rule")
        }
    }

    // MARK: Malformed states (contract §Malformed states)

    @Test func malformedStatesNeverTrap() throws {
        let small: Level = try F.fxSmall()
        let start: WeaveState = small.startState
        let empty: WeaveState = WeaveState(positions: [], phases: [])
        #expect(Field.readout(small, empty) == Field.readout(small, start), "a short state takes the start's values")
        #expect(Field.judge(small, empty) == Field.judge(small, start))
        #expect(Field.readoutHash(small, empty) == Field.readoutHash(small, start))
        #expect(Field.describe(small, empty, source: 1) == Field.describe(small, start, source: 1))
        let half: WeaveState = F.state([[0, 0, 1]], [])
        #expect(Field.readout(small, half) == Field.readout(small, start), "one cell, no phase")
        let five: WeaveState = F.state([[0, 0, 1], [2, 2, 0], [1, 1, 1], [0, 0, 0], [2, 2, 1]], [4, 0, 1, 2, 3])
        #expect(Field.readout(small, five) == Field.readout(small, F.fxSolution), "extra entries are dropped")
        #expect(Field.judge(small, five) == .woven)
        let minus: WeaveState = F.state([[0, 0, 1], [2, 0, 0]], [4, -1])
        let eleven: WeaveState = F.state([[0, 0, 1], [2, 0, 0]], [4, 11])
        #expect(Field.readout(small, minus) == Field.readout(small, eleven), "−1 reads as 11")
        let large: WeaveState = F.state([[0, 0, 1], [2, 0, 0]], [4, 25])
        let one: WeaveState = F.state([[0, 0, 1], [2, 0, 0]], [4, 1])
        #expect(Field.readout(small, large) == Field.readout(small, one), "25 reads as 1")
        #expect(Field.readoutHash(small, large) == Field.readoutHash(small, one))
        let far: WeaveState = F.state([[0, 0, 1], [Int.max, 0, 0]], [4, 10])
        let farCell: WeaveCellReadout = Field.cell(small, far, at: GridPoint(x: 0, y: 0, z: 0))
        #expect(farCell.distances == [1, Int.max] && farCell.arrivals == [8, 6], "an overflowing index gives arrival 6")
        #expect(farCell.intensity == -4 - 8 && !farCell.isNode)
        let lost: WeaveState = F.state([[0, 0, 1], [Int.min, 0, 0]], [4, 10])
        let lostCell: WeaveCellReadout = Field.cell(small, lost, at: GridPoint(x: 1, y: 0, z: 0))
        #expect(lostCell.distances == [2, -1] && lostCell.arrivals == [0, 6], "an overflowing distance gives arrival 6")
        let odd: [WeaveState] = [empty, half, five, minus, large, far, lost,
                                 F.state([[Int.max, Int.min, 0], [Int.min, Int.max, 1]], [Int.max, Int.min])]
        for state in odd {
            #expect(Field.readout(small, state).cells.count == 18)
            #expect(Field.readoutHash(small, state).count == 64)
            #expect(Field.physicalJudge(small, state) != .impossible)
            #expect(!Field.describe(small, state, target: 0).isEmpty)
            #expect(!Field.describe(small, state, forbidden: 0).isEmpty)
            #expect(!Field.describe(small, state, source: 0).isEmpty)
            #expect(!Field.describe(small, state, source: 1).isEmpty)
        }
        #expect(Field.moves(small, empty).isEmpty && Field.moves(small, five).isEmpty, "no moves from malformed states")
        guard let up = DialTurn(control: 1, direction: 1) else { return }
        #expect(Field.applied(small, empty, .turn(up)) == nil, "a malformed state refuses every move")
    }

    // MARK: Hashes

    /// The readout text of the fixture's start, from the independent model.
    static let startText: String = "lattice 3,3,2 lambda 3\n"
        + "sources 0:0,0,1p4l;1:2,0,0p10\n"
        + "nodes \n"
        + "intensity -12,12,0,12,-12,0,0,0,0,0,-12,12,0,12,-12,0,0,0\n"
        + "targets 0:d;1:d;2:d\n"
        + "forbidden 0:q\n"
        + "judgement unwoven:0,1,2:\n"

    /// The readout text of the fixture's solution, from the independent model.
    static let solutionText: String = "lattice 3,3,2 lambda 3\n"
        + "sources 0:0,0,1p4l;1:2,2,0p0\n"
        + "nodes 1,0,0;0,1,0;2,2,0;2,0,1;1,1,1;0,2,1\n"
        + "intensity -8,16,-8,16,-8,-8,-8,-8,16,-8,-8,16,-8,16,-8,16,-8,-8\n"
        + "targets 0:l;1:l;2:l\n"
        + "forbidden 0:q\n"
        + "judgement woven\n"

    @Test func readoutHashIsPinnedAndHashesTheReadout() throws {
        let small: Level = try F.fxSmall()
        #expect(Self.plainReadoutText(small, small.startState) == Self.startText)
        #expect(Self.plainReadoutText(small, F.fxSolution) == Self.solutionText)
        let start: String = Field.readoutHash(small, small.startState)
        let solution: String = Field.readoutHash(small, F.fxSolution)
        #expect(start == StableHash.sha256Hex(Array(Self.startText.utf8)), "the hash of the independent start text")
        #expect(solution == StableHash.sha256Hex(Array(Self.solutionText.utf8)), "the hash of the solution text")
        #expect(start.count == 64 && solution.count == 64 && start != solution)
        for level in try F.fixtures() {
            let plain: String = Self.plainReadoutText(level, level.startState)
            #expect(Field.readoutHash(level, level.startState) == StableHash.sha256Hex(Array(plain.utf8)),
                    "\(level.id) start readout")
        }
        let parity: Level = try F.cxParity()
        let parityText: String = Self.plainReadoutText(parity, parity.startState)
        #expect(parityText.hasSuffix("\njudgement unwoven:0:\n"), "the readout hash uses the physical judgement")
        #expect(parityText.contains("\nnodes 0,0,0;2,0,0\n") && parityText.contains("\nforbidden \n"))
        F.checkPin("readout r03-g18-fx-small start", start, Self.pinnedStartReadout)
        F.checkPin("readout r03-g18-fx-small solution", solution, Self.pinnedSolutionReadout)
    }

    @Test func judgementDigestIsPinnedAndCoversEveryReachableState() throws {
        let small: Level = try F.fxSmall()
        let walk: (text: String, states: Int)? = Self.plainDigestText(small, limit: 4_096)
        #expect(walk?.states == 3_264, "3,264 reachable states")
        let text: String = walk?.text ?? ""
        let firstLines: String = "0,0,1p4;2,0,0p10 unwoven:0,1,2:\n" + "1,0,1p4;2,0,0p10 unwoven:0,1,2:\n"
            + "0,0,0p4;2,0,0p10 unwoven:0,1,2:\n"
        #expect(text.hasPrefix(firstLines), "the first three lines")
        #expect(text.contains("0,0,1p4;2,2,0p0 woven\n"), "the solution is reached")
        let digest: String? = Field.judgementDigest(small)
        #expect(digest == StableHash.sha256Hex(Array(text.utf8)), "the digest hashes the independent text")
        #expect(digest?.count == 64)
        F.checkPin("digest r03-g18-fx-small", digest ?? "nil", Self.pinnedSmallDigest)
        let coherence: Level = try F.cxCoherence()
        let coherenceWalk: (text: String, states: Int)? = Self.plainDigestText(coherence, limit: 4_096)
        #expect(coherenceWalk?.states == 144, "144 reachable states")
        let coherenceText: String = coherenceWalk?.text ?? ""
        #expect(coherenceText.hasPrefix("0,0,0p11;2,0,0p0 unwoven:0:\n0,0,0p0;2,0,0p0 unwoven:0:\n"))
        let coherenceDigest: String? = Field.judgementDigest(coherence)
        #expect(coherenceDigest == StableHash.sha256Hex(Array(coherenceText.utf8)))
        F.checkPin("digest r03-g18-cx-coherence", coherenceDigest ?? "nil", Self.pinnedCoherenceDigest)
        let duo: Level = try F.duo()
        let cube: Level = try F.cube()
        #expect(Field.judgementDigest(duo) == nil, "duo: more than 4,096 states")
        #expect(Field.judgementDigest(cube) == nil, "cube: more than 4,096 states")
        let others: [Level] = [try F.cxParity(), try F.cxWrap(), try F.line(), try F.tall(), try F.slab(),
                               try F.lineLong()]
        let reachable: [Int] = [36, 12, 12, 72, 1_296, 12]
        for index in 0..<others.count {
            let level: Level = others[index]
            let plain: (text: String, states: Int)? = Self.plainDigestText(level, limit: 4_096)
            #expect(plain?.states == reachable[index], "\(level.id) reachable states")
            var expected: String? = nil
            if let plainText = plain?.text { expected = StableHash.sha256Hex(Array(plainText.utf8)) }
            #expect(Field.judgementDigest(level) == expected, "\(level.id) digest")
        }
        let parity: Level = try F.cxParity()
        let parityText: String = Self.plainDigestText(parity, limit: 4_096)?.text ?? ""
        #expect(parityText.hasPrefix("0,0,0p0 impossible\n"), "the digest carries the certified verdict")
    }

    // MARK: Descriptions

    @Test func descriptionsNameCellsTwelfthsAndStates() throws {
        let small: Level = try F.fxSmall()
        let start: WeaveState = small.startState
        #expect(Field.describe(small, start, target: 0)
                == "target 0 at (2, 2, 0): dark, not a node; arrivals source 0 0/12, source 1 6/12")
        #expect(Field.describe(small, F.fxSolution, target: 0)
                == "target 0 at (2, 2, 0): bright node; arrivals source 0 0/12, source 1 0/12")
        #expect(Field.describe(small, start, forbidden: 0)
                == "forbidden cell 0 at (2, 1, 1): quiet, not a node; arrivals source 0 4/12, source 1 6/12")
        let burning: WeaveState = F.state([[1, 0, 1], [2, 1, 0]], [4, 8])
        #expect(Field.describe(small, burning, forbidden: 0)
                == "forbidden cell 0 at (2, 1, 1): burning, a bright node; arrivals source 0 0/12, source 1 0/12")
        #expect(Field.describe(small, start, source: 0) == "source 0 at (0, 0, 1): phase 4/12, movable, locked")
        #expect(Field.describe(small, start, source: 1) == "source 1 at (2, 0, 0): phase 10/12, movable, tunable")
        let wrap: Level = try F.cxWrap()
        #expect(Field.describe(wrap, wrap.startState, source: 0)
                == "source 0 at (0, 0, 0): phase 0/12, anchored, tunable")
        #expect(Field.describe(small, start, target: 3) == "" && Field.describe(small, start, target: -1) == "")
        #expect(Field.describe(small, start, forbidden: 1) == "" && Field.describe(small, start, forbidden: -1) == "")
        #expect(Field.describe(small, start, source: 2) == "" && Field.describe(small, start, source: -1) == "")
        let colours: [String] = ["red", "green", "blue", "yellow", "orange", "purple", "cyan", "magenta", "white"]
        for level in try F.fixtures() {
            let state: WeaveState = level.startState
            var texts: [String] = []
            for target in 0..<level.targetCells.count {
                let text: String = Field.describe(level, state, target: target)
                #expect(text.hasPrefix("target \(target) at (") && text.contains("/12"), "\(level.id) target \(target)")
                texts.append(text)
            }
            for forbidden in 0..<level.forbiddenCells.count {
                let text: String = Field.describe(level, state, forbidden: forbidden)
                #expect(text.hasPrefix("forbidden cell \(forbidden) at ("), "\(level.id) forbidden \(forbidden)")
                texts.append(text)
            }
            for source in 0..<level.sourceCells.count {
                let text: String = Field.describe(level, state, source: source)
                #expect(text.hasPrefix("source \(source) at (") && text.contains("phase "), "\(level.id) \(source)")
                texts.append(text)
            }
            for text in texts {
                // Whole words only: "anchored" contains "red".
                let words: [String] = text.split(whereSeparator: { !$0.isLetter }).map { String($0) }
                for colour in colours { #expect(!words.contains(colour), "\(level.id): no colour word") }
            }
        }
    }
}
