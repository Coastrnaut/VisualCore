// RippleClockworkSolverTests — feature R03-G02-02 T-R03G0202-002 (agent A) (FR-R03G0202-001 … 007, 011;
// SC-R03G0202-001 … 004, 007; clarifications 1 … 4; research D1 … D4; contracts/ripple-clockwork-solver.md). The
// solver against an in-test brute force that uses only the public `RippleClockworkField.judge`: every R03-G02-01
// fixture level with at most 4,096 settings and 24 small levels built by a fixed integer formula of their index (1 … 3
// gears, dials of 4 … 16 steps, selectors of 2 … 4 ratios, 1 … 3 nodes, 0 … 2 volumes, at most 256 settings; nodes
// centred on the path of a chosen setting, so at least 14 are solvable by construction) give the same target, move
// count and solving count; the brute force is the unpruned reference, so these comparisons also prove the pruning
// sound, on a level whose only solution touches a node's radius exactly (squared distance equal to radius²) and on a
// lift-dominated level among others (counterexample 2). Results: `trivial` with no moves, `unsolvable` with the exact
// work of a level whose node is out of every reach, `undecided(work: 10)` and the witness of the same level with the
// default budget, and a level where every setting solves (no pruning) whose work equals the node count computed here
// and which reports `noContrast`. Moves are dials then selectors, the shorter way round, + on an exact half; the
// moves reach the target through `RippleClockworkPuzzle.apply`. Seven refusals carry "r3-g02.solver". The contrast is
// the first failing puzzle move (−1 before +1, dials then selectors, nil applies skipped) and its reason is the block a
// commit reports; a certifiedImpossible level gives `unsolvable` and the same geometry in reach gives a witness;
// every solvable small level's move budget covers its witness; two solves are equal.
//
// Provable outcomes: a gear of radius A and ratio 1 whose dial moves by one step of a 2^k-step dial shifts the whole
// path by the chord 2A · sin(π / steps) at every tick, so when that chord exceeds twice the node radius plus the
// rounding, only one dial step can hold the node (the half-turn, trivial, exact-radius and certified levels rely on
// this and check it). Explicit types, plain loops; no random source.
import Testing
@testable import RippleClockworkCore
import VisualCoreMath

@Suite struct RippleClockworkSolverTests {
    typealias Level = RippleClockworkLevel
    typealias Solver = RippleClockworkSolver
    typealias Field = RippleClockworkField

    /// The number of small formula levels.
    static let smallCount: Int = 24
    /// The largest settings product of a small formula level.
    static let smallCap: Int = 256
    /// The largest settings product of an R03-G02-01 fixture compared with the brute force here.
    static let fixtureCap: Int = 4_096

    // MARK: Geometry helpers

    /// A point.
    static func p(_ x: Int, _ y: Int, _ z: Int) -> GridPoint {
        GridPoint(x: x, y: y, z: z)
    }

    /// The exact squared distance between two points.
    static func squared(_ a: GridPoint, _ b: GridPoint) -> Int64 {
        let dx: Int64 = Int64(a.x - b.x)
        let dy: Int64 = Int64(a.y - b.y)
        let dz: Int64 = Int64(a.z - b.z)
        return dx * dx + dy * dy + dz * dz
    }

    /// ⌊√n⌋ for n ≥ 0, exact.
    static func isqrt(_ n: Int64) -> Int64 {
        var r: Int64 = Int64(Double(n).squareRoot())
        while r > 0 && r * r > n { r -= 1 }
        while (r + 1) * (r + 1) <= n { r += 1 }
        return r
    }

    /// The effective gears of `settings` on a probe level with the given gears and controls.
    static func effective(_ gears: [ClockGear], _ dials: [PhaseDial], _ ratios: [RatioSelector],
                         _ settings: ClockSettings) throws -> [ClockGear] {
        let probeNode: ClockNode = ClockNode(order: 0, centre: p(0, 0, 0), radius: 1, tick: 0)
        let probe: Level = try Level(id: "probe", gears: gears, dials: dials, ratios: ratios, nodes: [probeNode],
                                     volumes: [], budget: 50)
        return Field.effectiveGears(probe, settings)
    }

    /// A node of `order` at `tick` centred on the path of `gears` at tick + 2, with a radius just above the largest
    /// distance to the path over its 5 hold ticks plus `margin`, so the path holds it.
    static func node(order: Int, gears: [ClockGear], tick: Int, margin: Int) -> ClockNode {
        let centre: GridPoint = Field.position(gears, tick: (tick + 2) % Level.cycle)
        var most: Int64 = 0
        for h in 0..<Level.hold {
            let point: GridPoint = Field.position(gears, tick: (tick + h) % Level.cycle)
            most = max(most, squared(point, centre))
        }
        return ClockNode(order: order, centre: centre, radius: Int(isqrt(most)) + 1 + margin, tick: tick)
    }

    // MARK: Brute force

    /// What the brute force over every setting finds.
    struct Brute {
        /// The solving setting of least cost, lexicographically least control vector on a tie; nil when none solves.
        let target: ClockSettings?
        /// Its cost from the start (0 when none solves).
        let moves: Int
        /// The number of solving settings.
        let count: Int
        /// Whether the start solves.
        let startSolves: Bool
    }

    /// The control radices: each dial's steps, then each selector's list length.
    static func radices(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in level.dials { result.append(dial.steps) }
        for selector in level.ratios { result.append(selector.allowed.count) }
        return result
    }

    /// The number of settings (product of the radices).
    static func settingsCount(_ level: Level) -> Int {
        var product: Int = 1
        for radix in radices(level) { product *= radix }
        return product
    }

    /// The settings of a control vector (dial steps, then ratio indices).
    static func settings(_ level: Level, _ vector: [Int]) -> ClockSettings {
        var steps: [Int] = []
        for d in 0..<level.dials.count { steps.append(vector[d]) }
        var indices: [Int] = []
        for s in 0..<level.ratios.count { indices.append(vector[level.dials.count + s]) }
        return ClockSettings(dialSteps: steps, ratioIndices: indices)
    }

    /// The move cost, written independently of the solver: Σ dial min(d, steps − d) + Σ selector |Δ|.
    static func bruteCost(_ level: Level, from a: ClockSettings, to b: ClockSettings) -> Int {
        var total: Int = 0
        for d in 0..<level.dials.count {
            let steps: Int = level.dials[d].steps
            let forward: Int = ((b.dialSteps[d] - a.dialSteps[d]) % steps + steps) % steps
            total += min(forward, steps - forward)
        }
        for s in 0..<level.ratios.count {
            let difference: Int = b.ratioIndices[s] - a.ratioIndices[s]
            total += difference < 0 ? -difference : difference
        }
        return total
    }

    /// Enumerates every setting in lexicographic control-vector order (first control slowest) and judges it with the
    /// public `judge` only; the first setting of least cost is the target.
    static func bruteForce(_ level: Level, start: ClockSettings) -> Brute {
        let bases: [Int] = radices(level)
        let total: Int = settingsCount(level)
        var vector: [Int] = Array(repeating: 0, count: bases.count)
        var target: ClockSettings? = nil
        var best: Int = Int.max
        var count: Int = 0
        for _ in 0..<total {
            let setting: ClockSettings = settings(level, vector)
            if Field.judge(level, setting).isSolved {
                count += 1
                let cost: Int = bruteCost(level, from: start, to: setting)
                if cost < best {
                    best = cost
                    target = setting
                }
            }
            var i: Int = bases.count - 1
            while i >= 0 {
                vector[i] += 1
                if vector[i] < bases[i] { break }
                vector[i] = 0
                i -= 1
            }
        }
        return Brute(target: target, moves: target == nil ? 0 : best, count: count,
                     startSolves: Field.judge(level, start).isSolved)
    }

    /// The search nodes of a search that prunes nothing: Σ over gears g of the product of the options of gears 0 … g
    /// (a gear's options are its dial steps times its selector's list length, 1 without controls).
    static func unprunedNodes(_ level: Level) -> Int {
        var options: [Int] = Array(repeating: 1, count: level.gears.count)
        for dial in level.dials { options[dial.gear] *= dial.steps }
        for selector in level.ratios { options[selector.gear] *= selector.allowed.count }
        var total: Int = 0
        var product: Int = 1
        for option in options {
            product *= option
            total += product
        }
        return total
    }

    // MARK: Expected witness parts

    /// The moves by the contract, written independently: per dial d = (target − start) mod steps, d moves of +1 when
    /// d ≤ steps − d, else steps − d moves of −1; then per selector |Δ| moves of the sign of Δ.
    static func expectedMoves(_ level: Level, from a: ClockSettings, to b: ClockSettings) -> [ClockMove] {
        var moves: [ClockMove] = []
        for d in 0..<level.dials.count {
            let steps: Int = level.dials[d].steps
            let forward: Int = ((b.dialSteps[d] - a.dialSteps[d]) % steps + steps) % steps
            if forward == 0 { continue }
            if forward <= steps - forward {
                for _ in 0..<forward { moves.append(ClockMove(control: d, delta: 1)) }
            } else {
                for _ in 0..<(steps - forward) { moves.append(ClockMove(control: d, delta: -1)) }
            }
        }
        for s in 0..<level.ratios.count {
            let difference: Int = b.ratioIndices[s] - a.ratioIndices[s]
            if difference > 0 {
                for _ in 0..<difference { moves.append(ClockMove(control: level.dials.count + s, delta: 1)) }
            } else if difference < 0 {
                for _ in 0..<(-difference) { moves.append(ClockMove(control: level.dials.count + s, delta: -1)) }
            }
        }
        return moves
    }

    /// The contrast by the contract, written independently: controls in order, −1 then +1; a dial wraps, a selector
    /// move past an end is skipped; the first whose judgement does not solve, with the play's block rule.
    static func expectedContrast(_ level: Level, target: ClockSettings) -> ClockContrast? {
        let controls: Int = level.dials.count + level.ratios.count
        let deltas: [Int] = [-1, 1]
        for control in 0..<controls {
            for delta in deltas {
                var next: ClockSettings = target
                if control < level.dials.count {
                    let steps: Int = level.dials[control].steps
                    next.dialSteps[control] = ((target.dialSteps[control] + delta) % steps + steps) % steps
                } else {
                    let s: Int = control - level.dials.count
                    let index: Int = target.ratioIndices[s] + delta
                    if index < 0 || index >= level.ratios[s].allowed.count { continue }
                    next.ratioIndices[s] = index
                }
                let judgement: ClockJudgement = Field.judge(level, next)
                if !judgement.isSolved {
                    return ClockContrast(move: ClockMove(control: control, delta: delta),
                                         reason: RippleClockworkPlay.block(of: judgement, in: level))
                }
            }
        }
        return nil
    }

    // MARK: Checks

    /// The moves are as the contract lists them and reach the target through `RippleClockworkPuzzle.apply`.
    static func checkMoves(_ level: Level, start: ClockSettings, witness: ClockWitness, label: String) {
        #expect(witness.moves == expectedMoves(level, from: start, to: witness.target), "\(label): moves")
        #expect(witness.moveCount == witness.moves.count, "\(label): moveCount")
        #expect(witness.moveCount == Solver.cost(level, from: start, to: witness.target), "\(label): cost")
        var previous: Int = -1
        for move in witness.moves {
            #expect(move.control >= previous, "\(label): control order")
            #expect(move.delta == 1 || move.delta == -1, "\(label): single moves")
            previous = move.control
        }
        let puzzle: RippleClockworkPuzzle = RippleClockworkPuzzle(level: level)
        var state: ClockSettings = start
        for move in witness.moves {
            guard let next = puzzle.apply(move, to: state) else {
                Issue.record("\(label): move \(move) refused")
                return
            }
            state = next
        }
        #expect(state == witness.target, "\(label): the moves reach the target")
        #expect(Field.judge(level, witness.target).isSolved, "\(label): the target solves")
    }

    /// The contrast is the first failing candidate, its reason the block rule; when the level's budget allows, the
    /// play of the moves, the contrast and a commit reports exactly that block.
    static func checkContrast(_ level: Level, witness: ClockWitness, playable: Bool, label: String) {
        let expected: ClockContrast? = expectedContrast(level, target: witness.target)
        #expect(witness.contrast == expected, "\(label): contrast")
        #expect(witness.noContrast == (witness.contrast == nil), "\(label): noContrast flag")
        if witness.moveCount > 0 {
            // The move back toward the start is one move cheaper, so by minimality it does not solve.
            #expect(witness.contrast != nil, "\(label): a solved witness has a contrast")
        }
        guard let contrast = witness.contrast else { return }
        let puzzle: RippleClockworkPuzzle = RippleClockworkPuzzle(level: level)
        guard let moved = puzzle.apply(contrast.move, to: witness.target) else {
            Issue.record("\(label): contrast move refused")
            return
        }
        let judgement: ClockJudgement = Field.judge(level, moved)
        #expect(!judgement.isSolved, "\(label): the contrast does not solve")
        #expect(contrast.reason == RippleClockworkPlay.block(of: judgement, in: level), "\(label): block rule")
        guard playable, !level.certifiedImpossible, witness.moveCount + 1 < level.budget else { return }
        var play: RippleClockworkPlay = RippleClockworkPlay(level: level)
        var actions: [RippleClockworkAction] = []
        for move in witness.moves { actions.append(action(level, move, tick: actions.count)) }
        actions.append(action(level, contrast.move, tick: actions.count))
        for item in actions {
            if case .failure(let rejection) = play.apply(item) {
                Issue.record("\(label): action refused: \(rejection.reason)")
            }
        }
        _ = play.apply(.commit(tick: actions.count))
        #expect(play.state.status == .blocked(contrast.reason), "\(label): the commit reports the contrast reason")
    }

    /// A puzzle move as a play action at `tick`: a dial `turn`, a selector `shift`.
    static func action(_ level: Level, _ move: ClockMove, tick: Int) -> RippleClockworkAction {
        if move.control < level.dials.count {
            return .turn(dial: move.control, by: move.delta, tick: tick)
        }
        return .shift(selector: move.control - level.dials.count, by: move.delta, tick: tick)
    }

    /// Solves `level` from its start with the default budget and compares everything with the brute force.
    @discardableResult
    static func check(_ level: Level, label: String) throws -> ClockSolveResult {
        let start: ClockSettings = level.startSettings
        let brute: Brute = bruteForce(level, start: start)
        let result: ClockSolveResult = try Solver.solve(level)
        switch result {
        case .trivial(let witness):
            #expect(brute.startSolves, "\(label): trivial")
            #expect(witness.target == start, "\(label): trivial target")
            #expect(witness.moves.isEmpty, "\(label): trivial moves")
            #expect(witness.solvingSettings == UInt64(brute.count), "\(label): solving settings")
            #expect(witness.work >= 1, "\(label): work")
            checkContrast(level, witness: witness, playable: true, label: label)
        case .solved(let witness):
            #expect(!brute.startSolves, "\(label): the start does not solve")
            #expect(witness.target == brute.target, "\(label): target")
            #expect(witness.moveCount == brute.moves, "\(label): move count")
            #expect(witness.solvingSettings == UInt64(brute.count), "\(label): solving settings")
            #expect(witness.work >= 1 && witness.work <= unprunedNodes(level), "\(label): work")
            checkMoves(level, start: start, witness: witness, label: label)
            checkContrast(level, witness: witness, playable: true, label: label)
        case .unsolvable(let work):
            #expect(brute.count == 0, "\(label): unsolvable")
            #expect(work >= 1 && work <= unprunedNodes(level), "\(label): unsolvable work")
        case .undecided(let work):
            Issue.record("\(label): undecided with work \(work)")
        }
        return result
    }

    /// The refusal of a solve, or nil when it succeeds.
    static func refusal(_ level: Level, start: ClockSettings?, budget: Int) -> ClockSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Small formula levels

    /// The `i`-th small level (0 … 23), every value a fixed integer formula of `i`:
    /// - gears 1 + i mod 3: radius 1,024 + 512 · ((i + 2g) mod 5), lift 256 · ((7i + 3g) mod 5 − 2), ratio
    ///   1 + (i + 2g) mod 3, phase (4,099i + 8,191g) mod 65,536;
    /// - a dial on every gear except gear 1 when i mod 4 = 2 (a gear without controls), steps 4, 8 or 16 for one
    ///   gear, 4 or 8 for two, 4 for three; the dials listed in reverse gear order when i mod 5 = 4;
    /// - a selector when i is odd, on gear (i / 2) mod gears, over one of [1, 2], [1, 2, 3], [2, 3, 4, 5], [1, 3, 8]
    ///   by (i / 2) mod 4; with 3 gears (then i mod 6 = 5) it is over [1, 2] and a second one over [1, 2] sits on the
    ///   next gear (at most 4³ · 2 · 2 = 256 settings);
    /// - 1 + (i / 3) mod 3 nodes at ticks b + 160k, b = 37i mod 100, on the path of the chosen setting (node 1 on
    ///   another setting's path when i mod 6 = 4); a sphere of radius 200 on the other path when i mod 4 = 3, and a
    ///   capsule of radius 150 too when i mod 8 = 7; budget 50.
    static func smallLevel(_ i: Int) throws -> (level: Level, chosen: ClockSettings) {
        let gearCount: Int = 1 + i % 3
        var gears: [ClockGear] = []
        for g in 0..<gearCount {
            gears.append(ClockGear(radius: 1_024 + 512 * ((i + 2 * g) % 5), lift: 256 * ((7 * i + 3 * g) % 5 - 2),
                                   ratio: 1 + (i + 2 * g) % 3, phase: (4_099 * i + 8_191 * g) % 65_536))
        }
        var stepChoices: [Int] = [4]
        if gearCount == 1 { stepChoices = [4, 8, 16] }
        if gearCount == 2 { stepChoices = [4, 8] }
        var dials: [PhaseDial] = []
        // Gear 2 of a three-gear level has no dial (at most 64 settings), so the brute force stays short.
        for g in 0..<gearCount where !(g == 1 && i % 4 == 2) && g < 2 {
            let steps: Int = stepChoices[(i + g) % stepChoices.count]
            dials.append(PhaseDial(gear: g, steps: steps, start: (3 * i + g) % steps))
        }
        if i % 5 == 4 { dials.reverse() }
        var lists: [[Int]] = []
        lists.append([1, 2])
        lists.append([1, 2, 3])
        lists.append([2, 3, 4, 5])
        lists.append([1, 3, 8])
        var ratios: [RatioSelector] = []
        if i % 2 == 1 {
            let pair: Bool = i % 6 == 5 && gearCount == 3
            let allowed: [Int] = pair ? [1, 2] : lists[(i / 2) % 4]
            ratios.append(RatioSelector(gear: (i / 2) % gearCount, allowed: allowed, start: (i + 1) % allowed.count))
            if pair {
                ratios.append(RatioSelector(gear: ((i / 2) + 1) % gearCount, allowed: [1, 2], start: 0))
            }
        }
        var chosenSteps: [Int] = []
        var otherSteps: [Int] = []
        for d in 0..<dials.count {
            chosenSteps.append((5 * i + 3 * d + 1) % dials[d].steps)
            otherSteps.append((11 * i + 7 * d + 2) % dials[d].steps)
        }
        var chosenIndices: [Int] = []
        var otherIndices: [Int] = []
        for s in 0..<ratios.count {
            chosenIndices.append((i + 2 * s) % ratios[s].allowed.count)
            otherIndices.append((i + s + 1) % ratios[s].allowed.count)
        }
        let chosen: ClockSettings = ClockSettings(dialSteps: chosenSteps, ratioIndices: chosenIndices)
        let other: ClockSettings = ClockSettings(dialSteps: otherSteps, ratioIndices: otherIndices)
        let chosenGears: [ClockGear] = try effective(gears, dials, ratios, chosen)
        let otherGears: [ClockGear] = try effective(gears, dials, ratios, other)
        let nodeCount: Int = 1 + (i / 3) % 3
        let base: Int = (37 * i) % 100
        var nodes: [ClockNode] = []
        for k in 0..<nodeCount {
            let path: [ClockGear] = (i % 6 == 4 && k == 1) ? otherGears : chosenGears
            nodes.append(node(order: k, gears: path, tick: base + 160 * k, margin: 8 * (i % 4)))
        }
        var volumes: [ClockVolume] = []
        if i % 4 == 3 {
            let centre: GridPoint = Field.position(otherGears, tick: (base + 80) % Level.cycle)
            volumes.append(ClockVolume(a: centre, b: centre, radius: 200))
            if i % 8 == 7 {
                let a: GridPoint = Field.position(otherGears, tick: (base + 240) % Level.cycle)
                volumes.append(ClockVolume(a: a, b: p(a.x, a.y, a.z + 400), radius: 150))
            }
        }
        let level: Level = try Level(id: "solver-small-\(i)", gears: gears, dials: dials, ratios: ratios,
                                     nodes: nodes, volumes: volumes, budget: 50)
        return (level, chosen)
    }

    /// Whether the `i`-th small level is solvable by construction: every node on the chosen path, no volume.
    static func solvableByConstruction(_ i: Int) -> Bool {
        i % 6 != 4 && i % 4 != 3
    }

    // MARK: Special levels

    /// One gear of radius 2,048, ratio 1, phase 0, in the floor plane, with a dial of `steps` starting at `start`,
    /// and one node on the path of dial step `chosen` at tick 100 (radius just above its hold motion, about 51).
    /// A dial step moves the path by at least 2 · 2,048 · sin(π / steps) (1,567 for 8 steps), far more than twice the
    /// node radius, so exactly the chosen step solves.
    static func oneDialLevel(id: String, steps: Int, start: Int, chosen: Int,
                             impossible: Bool = false) throws -> Level {
        let gears: [ClockGear] = [ClockGear(radius: 2_048, lift: 0, ratio: 1, phase: 0)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: steps, start: start)]
        let path: [ClockGear] = try effective(gears, dials, [], ClockSettings(dialSteps: [chosen], ratioIndices: []))
        let target: ClockNode = node(order: 0, gears: path, tick: 100, margin: 0)
        return try Level(id: id, gears: gears, dials: dials, ratios: [], nodes: [target], volumes: [], budget: 50,
                         certifiedImpossible: impossible)
    }

    /// A dial of 8 steps on a gear of radius 2,048 and a selector over [1, 2, 3] on a small gear of radius 256 (start
    /// dial 0, selector index 2); two nodes on the path of (step 2, index 0) at ticks 100 and 300. Another dial step
    /// moves the big gear by ≥ 1,567 while the small gear changes by ≤ 512; at tick 102 the ratios 2 and 3 move the
    /// small gear by about 300 and 485 from ratio 1, more than twice the node radius, so exactly (2, 0) solves.
    static func dialAndSelectorLevel() throws -> Level {
        let gears: [ClockGear] = [ClockGear(radius: 2_048, lift: 0, ratio: 1, phase: 0),
                                  ClockGear(radius: 256, lift: 0, ratio: 1, phase: 0)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 8, start: 0)]
        let ratios: [RatioSelector] = [RatioSelector(gear: 1, allowed: [1, 2, 3], start: 2)]
        let path: [ClockGear] = try effective(gears, dials, ratios, ClockSettings(dialSteps: [2], ratioIndices: [0]))
        var nodes: [ClockNode] = []
        nodes.append(node(order: 0, gears: path, tick: 100, margin: 0))
        nodes.append(node(order: 1, gears: path, tick: 300, margin: 0))
        return try Level(id: "solver-dial-selector", gears: gears, dials: dials, ratios: ratios, nodes: nodes,
                         volumes: [], budget: 50)
    }

    /// The exact-radius level: gear 0 (radius 2,048, ratio 1) with a dial of 16 steps starting at 0, gear 1 (radius
    /// 1,024, lift 300, ratio 3, phase 5,000) without controls; one node at tick 200 whose centre is the path of step
    /// 11 at tick 202 plus the first offset w (|w| ≤ 40 per axis, x slowest) for which the largest squared distance
    /// over the hold ticks is a perfect square r²; the node radius is r, so the path touches the radius exactly.
    static func exactRadiusLevel() throws -> (level: Level, radiusSquared: Int64) {
        let gears: [ClockGear] = [ClockGear(radius: 2_048, lift: 0, ratio: 1, phase: 0),
                                  ClockGear(radius: 1_024, lift: 300, ratio: 3, phase: 5_000)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 16, start: 0)]
        let path: [ClockGear] = try effective(gears, dials, [], ClockSettings(dialSteps: [11], ratioIndices: []))
        let tick: Int = 200
        var points: [GridPoint] = []
        for h in 0..<Level.hold { points.append(Field.position(path, tick: tick + h)) }
        let middle: GridPoint = points[2]
        for wx in -40...40 {
            for wy in -40...40 {
                for wz in -40...40 {
                    let centre: GridPoint = p(middle.x + wx, middle.y + wy, middle.z + wz)
                    var most: Int64 = 0
                    for point in points { most = max(most, squared(point, centre)) }
                    let r: Int64 = isqrt(most)
                    guard r >= 1, r * r == most else { continue }
                    let target: ClockNode = ClockNode(order: 0, centre: centre, radius: Int(r), tick: tick)
                    let level: Level = try Level(id: "solver-exact-radius", gears: gears, dials: dials, ratios: [],
                                                 nodes: [target], volumes: [], budget: 50)
                    return (level, most)
                }
            }
        }
        throw ExactRadiusNotFound()
    }

    /// No offset in the box gave a perfect-square largest distance (never expected).
    struct ExactRadiusNotFound: Error {}

    /// The lift-dominated level: gear 0 of radius 64 and lift 8,192 (dial 8 steps, selector over [1, 2, 3]), gear 1
    /// of radius 1,500 in the floor plane (dial 4 steps); two nodes on the path of (5, 2; index 2) at ticks 30 and 300.
    static func liftLevel() throws -> Level {
        let gears: [ClockGear] = [ClockGear(radius: 64, lift: 8_192, ratio: 2, phase: 0),
                                  ClockGear(radius: 1_500, lift: 0, ratio: 1, phase: 0)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 8, start: 0), PhaseDial(gear: 1, steps: 4, start: 1)]
        let ratios: [RatioSelector] = [RatioSelector(gear: 0, allowed: [1, 2, 3], start: 0)]
        let path: [ClockGear] = try effective(gears, dials, ratios,
                                              ClockSettings(dialSteps: [5, 2], ratioIndices: [2]))
        var nodes: [ClockNode] = []
        nodes.append(node(order: 0, gears: path, tick: 30, margin: 0))
        nodes.append(node(order: 1, gears: path, tick: 300, margin: 0))
        return try Level(id: "solver-lift", gears: gears, dials: dials, ratios: ratios, nodes: nodes, volumes: [],
                         budget: 50)
    }

    /// Two gears with dials of 8 and 4 steps (radius 2,048 and 1,024, lift 256) and a node at (900,000, 0, 0) of
    /// radius 10: the particle stays within 3,330 of the origin, so every assignment of gear 0 is pruned.
    static func farLevel() throws -> Level {
        let gears: [ClockGear] = [ClockGear(radius: 2_048, lift: 0, ratio: 1, phase: 0),
                                  ClockGear(radius: 1_024, lift: 256, ratio: 2, phase: 0)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 8, start: 0), PhaseDial(gear: 1, steps: 4, start: 0)]
        let far: ClockNode = ClockNode(order: 0, centre: p(900_000, 0, 0), radius: 10, tick: 50)
        return try Level(id: "solver-far", gears: gears, dials: dials, ratios: [], nodes: [far], volumes: [],
                         budget: 50)
    }

    /// Every setting solves: gears of reach 1,100, 500 and 500 (gear 0 dial 8 steps start 2; gear 1 no controls;
    /// gear 2 dial 4 steps start 1 and selector [1, 2] start 1) and one node at the origin of radius 2,200 at tick 0.
    /// The particle stays within 2,103 of the origin, so every setting holds the node; and with R at least 2 the
    /// bound (2,200 + R)² is never exceeded, so nothing is pruned: 8 + 8 + 64 = 80 nodes, 64 settings.
    static func allSolveLevel() throws -> Level {
        let gears: [ClockGear] = [ClockGear(radius: 1_000, lift: 100, ratio: 1, phase: 0),
                                  ClockGear(radius: 500, lift: 0, ratio: 2, phase: 0),
                                  ClockGear(radius: 300, lift: -200, ratio: 1, phase: 0)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 8, start: 2), PhaseDial(gear: 2, steps: 4, start: 1)]
        let ratios: [RatioSelector] = [RatioSelector(gear: 2, allowed: [1, 2], start: 1)]
        let centre: ClockNode = ClockNode(order: 0, centre: p(0, 0, 0), radius: 2_200, tick: 0)
        return try Level(id: "solver-all", gears: gears, dials: dials, ratios: ratios, nodes: [centre],
                         volumes: [], budget: 50)
    }

    // MARK: Tests

    @Test func constants() {
        #expect(Solver.defaultBudget == 1_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.solvingCap == 1 << 62)
        #expect(ClockSolverError.budget(0).reasonCode == "r3-g02.solver")
        #expect(ClockSolverError.start("dial 0").reasonCode == "r3-g02.solver")
    }

    @Test func fixtureLevelsMatchBruteForce() throws {
        let levels: [Level] = try RippleClockworkLevelTests.fixtures()
        var checked: Int = 0
        for level in levels where Self.settingsCount(level) <= Self.fixtureCap {
            try Self.check(level, label: level.id)
            checked += 1
        }
        // Fixture 5 (16,384 settings) and 7 (the maximal level) are beyond the cap; the other eight are checked.
        #expect(checked == 8)
    }

    /// Each small level is its own test case, so the cases run in parallel and the class stays well under 30 s.
    @Test(arguments: Array(0..<24))
    func smallLevelsMatchBruteForce(index: Int) throws {
        for i in [index] {
            let built: (level: Level, chosen: ClockSettings) = try Self.smallLevel(i)
            let level: Level = built.level
            let count: Int = Self.settingsCount(level)
            #expect(count <= Self.smallCap, "\(level.id): \(count) settings")
            #expect(level.nodes.count >= 1 && level.nodes.count <= 3, "\(level.id): nodes")
            #expect(level.volumes.count <= 2, "\(level.id): volumes")
            if Self.solvableByConstruction(i) {
                #expect(Field.judge(level, built.chosen).isSolved, "\(level.id): the chosen setting solves")
            }
            let result: ClockSolveResult = try Self.check(level, label: level.id)
            switch result {
            case .solved(let witness), .trivial(let witness):
                // Fixture budgets: the level's move budget covers the minimal witness, so the checker can play it.
                #expect(level.budget >= witness.moveCount, "\(level.id): budget covers the witness")
            case .unsolvable, .undecided:
                #expect(!Self.solvableByConstruction(i), "\(level.id): solvable by construction has a witness")
            }
        }
    }

    /// At least 14 of the small levels are solvable by construction (each then has a witness, checked per chunk).
    @Test func mostSmallLevelsAreSolvableByConstruction() {
        var solvable: Int = 0
        for i in 0..<Self.smallCount where Self.solvableByConstruction(i) { solvable += 1 }
        #expect(solvable >= 14, "solvable \(solvable) of \(Self.smallCount)")
    }

    @Test func exactRadiusOnlySolutionIsKept() throws {
        let built: (level: Level, radiusSquared: Int64) = try Self.exactRadiusLevel()
        let level: Level = built.level
        let target: ClockNode = level.nodes[0]
        // 2r + 4 < 799 (the 16-step chord of radius 2,048), so no other dial step can hold the node.
        #expect(2 * target.radius + 4 < 799, "radius \(target.radius)")
        #expect(Int64(target.radius) * Int64(target.radius) == built.radiusSquared)
        let chosen: ClockSettings = ClockSettings(dialSteps: [11], ratioIndices: [])
        let path: [ClockGear] = Field.effectiveGears(level, chosen)
        var touches: Int = 0
        for h in 0..<Level.hold {
            let d2: Int64 = Self.squared(Field.position(path, tick: target.tick + h), target.centre)
            #expect(d2 <= built.radiusSquared)
            if d2 == built.radiusSquared { touches += 1 }
        }
        #expect(touches >= 1, "the path touches the radius exactly")
        let brute: Brute = Self.bruteForce(level, start: level.startSettings)
        #expect(brute.count == 1)
        #expect(brute.target == chosen)
        let result: ClockSolveResult = try Self.check(level, label: level.id)
        guard case .solved(let witness) = result else {
            Issue.record("expected solved, got \(result)")
            return
        }
        #expect(witness.target == chosen)
        #expect(witness.solvingSettings == 1)
        // From 0 to 11 of 16: 5 steps back.
        var back: [ClockMove] = []
        for _ in 0..<5 { back.append(ClockMove(control: 0, delta: -1)) }
        #expect(witness.moves == back)
    }

    @Test func liftDominatedLevelMatchesBruteForce() throws {
        let level: Level = try Self.liftLevel()
        #expect(Field.judge(level, ClockSettings(dialSteps: [5, 2], ratioIndices: [2])).isSolved)
        let result: ClockSolveResult = try Self.check(level, label: level.id)
        switch result {
        case .solved, .trivial:
            break
        case .unsolvable, .undecided:
            Issue.record("expected a witness, got \(result)")
        }
    }

    @Test func trivialStart() throws {
        let level: Level = try Self.oneDialLevel(id: "solver-trivial", steps: 8, start: 3, chosen: 3)
        let result: ClockSolveResult = try Solver.solve(level)
        guard case .trivial(let witness) = result else {
            Issue.record("expected trivial, got \(result)")
            return
        }
        #expect(witness.target == ClockSettings(dialSteps: [3], ratioIndices: []))
        #expect(witness.moves.isEmpty)
        #expect(witness.moveCount == 0)
        #expect(witness.solvingSettings == 1)
        // One gear, no pruning possible beyond its 8 options: work is 8.
        #expect(witness.work == 8)
        // Turning the dial back one step leaves the node (chord 1,567), so the first candidate is the contrast.
        #expect(witness.contrast?.move == ClockMove(control: 0, delta: -1))
        #expect(!witness.noContrast)
        Self.checkContrast(level, witness: witness, playable: true, label: "trivial")
    }

    @Test func unsolvableReportsWork() throws {
        let level: Level = try Self.farLevel()
        // Each of gear 0's 8 assignments is a node and is pruned, so the work is 8.
        let solved1: ClockSolveResult = try Solver.solve(level)
        #expect(solved1 == .unsolvable(work: 8))
        #expect(Self.bruteForce(level, start: level.startSettings).count == 0)
    }

    @Test func budgetCutIsUndecided() throws {
        let built: (level: Level, radiusSquared: Int64) = try Self.exactRadiusLevel()
        let level: Level = built.level
        // Gear 0 alone has 16 assignments, each a node, so a budget of 10 is exceeded.
        let solved2: ClockSolveResult = try Solver.solve(level, budget: 10)
        #expect(solved2 == .undecided(work: 10))
        let full: ClockSolveResult = try Solver.solve(level)
        guard case .solved(let witness) = full else {
            Issue.record("expected solved, got \(full)")
            return
        }
        #expect(witness.work > 10)
        let solved3: ClockSolveResult = try Solver.solve(level, budget: witness.work)
        #expect(solved3 == full)
        let solved4: ClockSolveResult = try Solver.solve(level, budget: witness.work - 1)
        #expect(solved4 == .undecided(work: witness.work - 1))
    }

    @Test func everySettingSolvesGivesNoContrastAndExactWork() throws {
        let level: Level = try Self.allSolveLevel()
        #expect(Self.settingsCount(level) == 64)
        #expect(Self.unprunedNodes(level) == 80)
        let brute: Brute = Self.bruteForce(level, start: level.startSettings)
        #expect(brute.count == 64)
        let result: ClockSolveResult = try Solver.solve(level)
        guard case .trivial(let witness) = result else {
            Issue.record("expected trivial, got \(result)")
            return
        }
        #expect(witness.target == level.startSettings)
        #expect(witness.solvingSettings == 64)
        #expect(witness.work == 80)
        #expect(witness.contrast == nil)
        #expect(witness.noContrast)
        let solved5: ClockSolveResult = try Solver.solve(level, budget: 79)
        #expect(solved5 == .undecided(work: 79))
        let solved6: ClockSolveResult = try Solver.solve(level, budget: 80)
        #expect(solved6 == result)
        // From another start every setting still solves: trivial again, with that start as the target.
        let other: ClockSettings = ClockSettings(dialSteps: [7, 0], ratioIndices: [0])
        let moved: ClockSolveResult = try Solver.solve(level, start: other)
        guard case .trivial(let otherWitness) = moved else {
            Issue.record("expected trivial, got \(moved)")
            return
        }
        #expect(otherWitness.target == other)
        #expect(otherWitness.noContrast)
    }

    @Test func turnsTakeTheShorterWayAndPlusOnAHalf() throws {
        let half: Level = try Self.oneDialLevel(id: "solver-half", steps: 8, start: 0, chosen: 4)
        var plusFour: [ClockMove] = []
        for _ in 0..<4 { plusFour.append(ClockMove(control: 0, delta: 1)) }
        let halfResult: ClockSolveResult = try Self.check(half, label: half.id)
        guard case .solved(let halfWitness) = halfResult else {
            Issue.record("expected solved, got \(halfResult)")
            return
        }
        #expect(halfWitness.target == ClockSettings(dialSteps: [4], ratioIndices: []))
        #expect(halfWitness.moves == plusFour)

        let back: Level = try Self.oneDialLevel(id: "solver-back", steps: 8, start: 0, chosen: 5)
        var minusThree: [ClockMove] = []
        for _ in 0..<3 { minusThree.append(ClockMove(control: 0, delta: -1)) }
        let backResult: ClockSolveResult = try Self.check(back, label: back.id)
        guard case .solved(let backWitness) = backResult else {
            Issue.record("expected solved, got \(backResult)")
            return
        }
        #expect(backWitness.moves == minusThree)
        // The contrast is the first puzzle move from the target, dial −1, which misses the node.
        #expect(backWitness.contrast?.move == ClockMove(control: 0, delta: -1))
    }

    @Test func movesListDialsThenSelectors() throws {
        let level: Level = try Self.dialAndSelectorLevel()
        let result: ClockSolveResult = try Self.check(level, label: level.id)
        guard case .solved(let witness) = result else {
            Issue.record("expected solved, got \(result)")
            return
        }
        #expect(witness.target == ClockSettings(dialSteps: [2], ratioIndices: [0]))
        var expected: [ClockMove] = []
        expected.append(ClockMove(control: 0, delta: 1))
        expected.append(ClockMove(control: 0, delta: 1))
        expected.append(ClockMove(control: 1, delta: -1))
        expected.append(ClockMove(control: 1, delta: -1))
        #expect(witness.moves == expected)
        #expect(witness.moveCount == 4)
    }

    @Test func costCountsCircularDialsAndLinearSelectors() throws {
        let level: Level = try Self.dialAndSelectorLevel()
        let start: ClockSettings = ClockSettings(dialSteps: [0], ratioIndices: [2])
        #expect(Solver.cost(level, from: start, to: ClockSettings(dialSteps: [2], ratioIndices: [0])) == 4)
        #expect(Solver.cost(level, from: start, to: ClockSettings(dialSteps: [7], ratioIndices: [2])) == 1)
        #expect(Solver.cost(level, from: start, to: ClockSettings(dialSteps: [4], ratioIndices: [1])) == 5)
        #expect(Solver.cost(level, from: start, to: start) == 0)
    }

    @Test func refusalsCarryTheSolverReasonCode() throws {
        let level: Level = try Self.dialAndSelectorLevel()
        var cases: [(ClockSettings?, Int, ClockSolverError)] = []
        cases.append((nil, 0, .budget(0)))
        cases.append((nil, 100_000_001, .budget(100_000_001)))
        cases.append((ClockSettings(dialSteps: [], ratioIndices: [0]), 10, .start("dial count")))
        cases.append((ClockSettings(dialSteps: [8], ratioIndices: [0]), 10, .start("dial 0")))
        cases.append((ClockSettings(dialSteps: [-1], ratioIndices: [0]), 10, .start("dial 0")))
        cases.append((ClockSettings(dialSteps: [0], ratioIndices: [3]), 10, .start("ratio 0")))
        cases.append((ClockSettings(dialSteps: [0], ratioIndices: []), 10, .start("ratio count")))
        // The budget is checked before the start.
        cases.append((ClockSettings(dialSteps: [], ratioIndices: []), -5, .budget(-5)))
        for (start, budget, expected) in cases {
            let error: ClockSolverError? = Self.refusal(level, start: start, budget: budget)
            #expect(error == expected, "start \(String(describing: start)), budget \(budget)")
            #expect(error?.reasonCode == "r3-g02.solver")
        }
        #expect(cases.count >= 4)
        // The largest budget is accepted.
        #expect(Self.refusal(level, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(level, start: nil, budget: 1) == nil)
    }

    @Test func certifiedImpossibleIsUnsolvableAndInReachIsSolved() throws {
        let gears: [ClockGear] = [ClockGear(radius: 2_048, lift: 0, ratio: 1, phase: 0)]
        let dials: [PhaseDial] = [PhaseDial(gear: 0, steps: 8, start: 0)]
        let away: ClockNode = ClockNode(order: 0, centre: Self.p(0, 0, 200_000), radius: 100, tick: 50)
        let impossible: Level = try Level(id: "solver-impossible", gears: gears, dials: dials, ratios: [],
                                          nodes: [away], volumes: [], budget: 50, certifiedImpossible: true)
        // The flag is honest: the path stays within 2,050 of the origin.
        let solved7: ClockSolveResult = try Solver.solve(impossible)
        #expect(solved7 == .unsolvable(work: 8))
        #expect(Self.bruteForce(impossible, start: impossible.startSettings).count == 0)

        let path: [ClockGear] = try Self.effective(gears, dials, [], ClockSettings(dialSteps: [3], ratioIndices: []))
        let near: ClockNode = Self.node(order: 0, gears: path, tick: 50, margin: 0)
        let reachable: Level = try Level(id: "solver-reachable", gears: gears, dials: dials, ratios: [],
                                         nodes: [near], volumes: [], budget: 50, certifiedImpossible: true)
        let result: ClockSolveResult = try Self.check(reachable, label: reachable.id)
        guard case .solved(let witness) = result else {
            Issue.record("expected solved, got \(result)")
            return
        }
        #expect(witness.target == ClockSettings(dialSteps: [3], ratioIndices: []))
        #expect(witness.moveCount == 3)
    }

    @Test func solvingFromAnotherStart() throws {
        let level: Level = try Self.dialAndSelectorLevel()
        let start: ClockSettings = ClockSettings(dialSteps: [7], ratioIndices: [1])
        let result: ClockSolveResult = try Solver.solve(level, start: start)
        guard case .solved(let witness) = result else {
            Issue.record("expected solved, got \(result)")
            return
        }
        #expect(witness.target == ClockSettings(dialSteps: [2], ratioIndices: [0]))
        // 7 → 2 of 8 is 3 forward (+1 three times), then the selector 1 → 0.
        var expected: [ClockMove] = []
        for _ in 0..<3 { expected.append(ClockMove(control: 0, delta: 1)) }
        expected.append(ClockMove(control: 1, delta: -1))
        #expect(witness.moves == expected)
        Self.checkMoves(level, start: start, witness: witness, label: "another start")
    }

    @Test func solvesAreDeterministic() throws {
        var levels: [Level] = []
        for i in 0..<6 { levels.append(try Self.smallLevel(i).level) }
        levels.append(try Self.dialAndSelectorLevel())
        levels.append(try Self.liftLevel())
        for level in levels {
            let first: ClockSolveResult = try Solver.solve(level)
            let second: ClockSolveResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
            let cut: ClockSolveResult = try Solver.solve(level, budget: 3)
            let again: ClockSolveResult = try Solver.solve(level, budget: 3)
            #expect(cut == again, "\(level.id): budget 3")
        }
    }
}
