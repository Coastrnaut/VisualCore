// TimeLockLabyrinthCompiler — feature R03-G20-03 T-R03G2003-012, 018, 020, 026 and 030 (agent E) (FR-R03G2003-002 …
// 009, 012; spec clarifications Q2 … Q5, Q10, Q11, §Ideas; research D3, D4, D6; contract
// specs/r03-g20-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Time-Lock
// Labyrinth curriculum: the exact level of a recipe, the hidden timeline (the traveler alone, every free gate holding
// it loop − 1 ticks), the closed level that judges any pattern set before a start exists, the seeded draft (grid,
// route, gates, locked patterns, hold, sentinels among the placements that never meet the hidden traveler), the exact
// timeline counter that probes a recipe and pre-checks a candidate, the catcher-then-lock repair through the shared
// `CurriculumRepair.repaired`, the walked start through the shared `PuzzleWalk.walk` and `PuzzleReplay.replayed`, the
// acceptance checks through the shared `CurriculumAcceptance.accept` after the R03-G20-02 solver, the geometry key over
// the eight grid symmetries (lift L1, `CellGrid.stepImage(axis:sign:under:)`), the ideas a level uses and the
// deterministic compilation of a manifest (one band of it, or one generated slot of a band) through the shared
// `CurriculumBandAssembly` and `CurriculumBandFiller.fillOne`. Modelled on Pendulum Timeglass's compiler (R03-G19-03);
// every game-free step is the shared VisualCore one, never a copy. The hidden-timeline draft, the placement filter,
// the timeline counter, the catcher-and-lock repair, the ideas and the key's image layout are game rules and stay here.
//
// Generation (spec Q2, the normative draw list): every draw is `SeededRandom.int(_:)` over an inclusive range, also for
// a range or list of one value: 1 the pattern index, 2 the loop index, 3 columns, 4 rows, 5 the route (a straight band
// its row; a bent band its length, its entry cell and one draw per further cell over the unused neighbours in
// `CellGrid.neighbours(of:)` order, none `blocked`), 6 one per gate over the unused route indices 1 … n − 1, 7 loop
// per locked gate (no open slot `blocked`), 8 the hold, then the hidden timeline (no draw; exit not reached by tick 120
// or a horizon above 120 `blocked`), 9 the sentinel count, 10 one per sentinel over its placements (axis 0 then 1,
// amplitude ascending, pivot ascending, offset −A … A, +1 before −1, never outward at an end; the corridor in the grid,
// meeting the route, disjoint from earlier corridors and never meeting the hidden traveler by `BodyContact.first` at
// ticks 0 … horizon; none `blocked`). The closed level (`closed`, guard) and the clash test (`clash`, guard) draw
// nothing, nor do the probe and the repair rounds. 11 the walk length and one draw per walk step. A full draft takes
// 4 + route draws + gates + loop · locked + 2 + sentinels draws.
//
// Counter (Q10, Q11; research D6): every pattern set is one timeline (per free gate a wait of 0 … loop − 1 ticks after
// its arrival, open in the slot it leaves, closed in the slots it waits) times 2^(unread slots); each timeline is
// judged once by `TimeLockLabyrinthRun.physicalJudge`, at most ``maxTimelines`` runs. The count equals the solver's
// solution count and the least other completion equals the certificate's first other solution in odometer order.
//
// Candidate (Q2 steps 9 … 11, Q4): draft; probe and repair (catcher while the sentinels are fewer than "Most S", else
// lock while the locked gates are fewer than "Most L" and two or more gates are free, at most ``maxRepairs`` rounds);
// the walked start; the "tl-key" level at budget 40 (`invalidLevel`); the hidden patterns escape (`targetFails`); the
// counter's pre-check (`unsolvable`, `ambiguous`, `targetFails`, `outOfBand`); the solver and the shared acceptance;
// the idea gate (`untaught`); the duplicate check (`duplicate`).
//
// Compilation (Q5): per band the 2 authored recipes in written order, then the 18 generated levels of the shared
// filler sorted by (moves, "tl-key" fingerprint); ids tl-001 … tl-100; budget moves + slack; world index / 10 + 1,
// tier = world; palette and variety from `LevelVarietyPlanner` (scope "r03-g20"). Integers only in the rules; no
// clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Time-Lock Labyrinth level compiler (see the file header for the rules). A namespace without state: every member
/// is pure and deterministic; the costs are given per member.
public enum TimeLockLabyrinthCompiler {
    typealias Level = TimeLockLabyrinthLevel
    typealias Run = TimeLockLabyrinthRun
    typealias Manifest = LabyrinthCurriculumManifest

    /// The solver work budget per acceptance solve: 4,000,000 visited search nodes
    /// (`TimeLockLabyrinthSolver.defaultBudget`).
    ///
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = TimeLockLabyrinthSolver.defaultBudget

    /// The most repair rounds (catcher sentinels and locks) per generated candidate: 8. The stored-catalog decoder
    /// reads this constant for its `repairs` check.
    ///
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The fewest free gates that make a level `relay` and that a lock repair leaves room for: 2.
    static let relayGates: Int = 2
    /// The fewest sentinels that make a level `crossfire`: 2.
    static let crossfireSentinels: Int = 2
    /// The sentinel count of a `trio` level: 3.
    static let trioSentinels: Int = 3
    /// The shortest hold that makes a level `vigil`: 2 ticks.
    static let vigilHold: Int = 2
    /// The smallest amplitude that makes a level `reach`: 3.
    static let reachAmplitude: Int = 3
    /// The shortest loop that makes a level `cycle`: 5 slots.
    static let cycleLoop: Int = 5
    /// The last tick the hidden traveler may reach the exit by, and the largest horizon: 120.
    static let hiddenLimit: Int = TimeLockLabyrinthLevel.maxHorizon
    /// The most timeline runs one count makes: 125 (5³, the largest space of the catalog's shapes).
    static let maxTimelines: Int = 125
    /// The id of the closed level: "tl-closed".
    static let closedID: String = "tl-closed"

    // MARK: Hidden timeline and levels (research D3)

    /// The hidden timeline of a recipe: the patterns of every gate (free gates holding the traveler loop − 1 ticks,
    /// locked gates as stored), the first tick on the exit and the horizon exit + hold.
    struct HiddenTimeline: Sendable, Equatable {
        /// The hidden patterns, one list of `loop` values per gate.
        let patterns: LabyrinthPatterns
        /// The first tick the traveler alone stands on the exit, 1 … 120.
        let exit: Int
        /// The exit tick plus the hold (may exceed 120; the draft refuses such a recipe as `blocked`).
        let horizon: Int
    }

    /// The hidden timeline of `recipe` (spec Q2 step 6; fact 1): with the locked gates at their start patterns and
    /// every free gate not yet decided open in every slot, each free gate in index order gets the one-hot pattern open
    /// in slot (a + loop − 1) mod loop, a its arrival tick (the first tick on the route index before it); then the exit
    /// tick E is the first tick on the exit within 120 ticks and the horizon E + hold. Nil when a free gate or the
    /// exit is not reached by tick 120 or the recipe is malformed (no gate list per gate, a loop below 1, a route of
    /// fewer than 2 cells).
    ///
    /// Deterministic (no random source; sentinels play no part). Cost: free gates + 1 traveler runs of 120 ticks.
    static func hiddenTimeline(_ recipe: LabyrinthRecipe) -> HiddenTimeline? {
        let loop: Int = recipe.loop
        guard loop >= 1, recipe.route.count >= 2, recipe.start.gates.count == recipe.gateIndices.count else {
            return nil
        }
        var gates: [[Int]] = recipe.start.gates
        let free: [Int] = freeGates(recipe)
        for gate in free { gates[gate] = Array(repeating: 1, count: loop) }
        for gate in free {
            let walked: [Int] = travel(recipe, LabyrinthPatterns(gates: gates), through: hiddenLimit)
            guard let arrival = walked.firstIndex(of: recipe.gateIndices[gate] - 1) else { return nil }
            gates[gate] = oneHot(loop, slot: (arrival + loop - 1) % loop)
        }
        let patterns: LabyrinthPatterns = LabyrinthPatterns(gates: gates)
        let walked: [Int] = travel(recipe, patterns, through: hiddenLimit)
        guard let exit = walked.firstIndex(of: recipe.route.count - 1) else { return nil }
        return HiddenTimeline(patterns: patterns, exit: exit, horizon: exit + recipe.hold)
    }

    /// The traveler's route index at ticks 0 … `ticks` under `patterns` by the run's step rule (research D3;
    /// `TimeLockLabyrinthRun.swift:12-21`): at index i < last it moves to i + 1 unless a gate on i + 1 is closed in
    /// slot t mod loop, at the exit it stays. Equal to column 0 of `TimeLockLabyrinthRun.steps(closed, patterns)` for
    /// `ticks` = the horizon. [] for negative `ticks` or an empty route.
    ///
    /// Deterministic. Cost: O(ticks · gates).
    static func travel(_ recipe: LabyrinthRecipe, _ patterns: LabyrinthPatterns, through ticks: Int) -> [Int] {
        indices(routeCount: recipe.route.count, gateIndices: recipe.gateIndices, loop: recipe.loop,
                patterns: patterns, through: ticks)
    }

    /// The step rule of ``travel(_:_:through:)`` over bare level data (shared with the counter).
    static func indices(routeCount: Int, gateIndices: [Int], loop: Int, patterns: LabyrinthPatterns,
                        through ticks: Int) -> [Int] {
        guard ticks >= 0, routeCount >= 1 else { return [] }
        let last: Int = routeCount - 1
        var index: Int = 0
        var result: [Int] = [0]
        result.reserveCapacity(ticks + 1)
        for tick in 0..<ticks {
            if index < last {
                if let gate = gateIndices.firstIndex(of: index + 1), !patterns.isOpen(gate, atTick: tick, loop: loop) {
                    // A closed gate holds the traveler this tick.
                } else {
                    index += 1
                }
            }
            result.append(index)
        }
        return result
    }

    /// The closed start of `recipe`: every free gate closed in every slot, every locked gate at its start pattern.
    ///
    /// Deterministic. Cost: O(gates · loop).
    static func closedStart(_ recipe: LabyrinthRecipe) -> LabyrinthPatterns {
        let loop: Int = max(0, recipe.loop)
        var gates: [[Int]] = []
        for gate in 0..<recipe.gateIndices.count {
            if recipe.locked.contains(gate), gate < recipe.start.gates.count {
                gates.append(recipe.start.gates[gate])
            } else {
                gates.append(Array(repeating: 0, count: loop))
            }
        }
        return LabyrinthPatterns(gates: gates)
    }

    /// The closed level of `recipe` (research D3): the recipe built at ``closedStart(_:)`` with id "tl-closed" and
    /// budget 40; `physicalJudge` and `steps` of it judge and run any pattern set. Nil when the level is refused (the
    /// reason `closed`; never for a draft, a recipe without sentinels always).
    ///
    /// Deterministic. Cost: one hidden timeline, one level validation and one judgement of the closed start.
    static func closedLevel(_ recipe: LabyrinthRecipe) -> TimeLockLabyrinthLevel? {
        do throws(TimeLockLabyrinthError) {
            return try build(recipe, start: closedStart(recipe), id: closedID, budget: Level.maxBudget)
        } catch {
            return nil
        }
    }

    /// The exact level of `recipe` with `id` and `budget`: its grid, route, gates, loop, locked gates, sentinels and
    /// hold as given, the start the recipe's start and the horizon that of its hidden timeline (exit + hold). The
    /// hidden patterns are not read (``accept(_:target:moves:slack:)`` checks them).
    ///
    /// Range: any recipe; the level's own ranges apply (1 … 3 sentinels, horizon 1 … 120, budget 1 … 40).
    /// Deterministic. Cost: one hidden timeline (at most free gates + 1 traveler runs of 120 ticks), one level
    /// validation and one physical judgement of the start (at most 120 traveler moves and 360 shuttle steps).
    /// - Throws: the first ``TimeLockLabyrinthError`` of the level initializer (`startSolved` when the start escapes);
    ///   `horizon` ("no hidden timeline") when the traveler alone reaches no free gate or the exit by tick 120.
    public static func level(from recipe: LabyrinthRecipe, id: String,
                             budget: Int) throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        try build(recipe, start: recipe.start, id: id, budget: budget)
    }

    /// The level of `recipe` whose start patterns are `start` (instead of the recipe's start), with `id` and `budget`:
    /// the probe level, the closed level and the walked start build through it.
    static func build(_ recipe: LabyrinthRecipe, start: LabyrinthPatterns, id: String,
                      budget: Int) throws(TimeLockLabyrinthError) -> TimeLockLabyrinthLevel {
        guard let hidden = hiddenTimeline(recipe) else {
            throw TimeLockLabyrinthError(.horizon, detail: "no hidden timeline")
        }
        return try TimeLockLabyrinthLevel(
            id: id, columns: recipe.columns, rows: recipe.rows, route: recipe.route, gateIndices: recipe.gateIndices,
            gatePatterns: start.gates, loop: recipe.loop, locked: recipe.locked, sentinelPivots: recipe.sentinelPivots,
            sentinelAxes: recipe.sentinelAxes, sentinelAmplitudes: recipe.sentinelAmplitudes,
            sentinelOffsets: recipe.sentinelOffsets, sentinelDirections: recipe.sentinelDirections, hold: recipe.hold,
            horizon: hidden.horizon, budget: budget)
    }

    /// `recipe` with one more sentinel, another locked list and/or another start; everything else kept.
    static func copy(_ recipe: LabyrinthRecipe, adding sentinel: SentinelPlacement? = nil, locked: [Int]? = nil,
                     start: LabyrinthPatterns? = nil) -> LabyrinthRecipe {
        var pivots: [Int] = recipe.sentinelPivots
        var axes: [Int] = recipe.sentinelAxes
        var amplitudes: [Int] = recipe.sentinelAmplitudes
        var offsets: [Int] = recipe.sentinelOffsets
        var directions: [Int] = recipe.sentinelDirections
        if let sentinel {
            pivots.append(sentinel.pivot)
            axes.append(sentinel.axis)
            amplitudes.append(sentinel.amplitude)
            offsets.append(sentinel.offset)
            directions.append(sentinel.direction)
        }
        return LabyrinthRecipe(columns: recipe.columns, rows: recipe.rows, route: recipe.route,
                               gateIndices: recipe.gateIndices, loop: recipe.loop, locked: locked ?? recipe.locked,
                               sentinelPivots: pivots, sentinelAxes: axes, sentinelAmplitudes: amplitudes,
                               sentinelOffsets: offsets, sentinelDirections: directions, hold: recipe.hold,
                               start: start ?? recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The recipe of a catalog entry: the level's grid, route, gates, loop, locked gates, sentinels, hold and start
    /// patterns, the slack budget − moves, its idea and note. Its hidden timeline, geometry key and "tl-key" level are
    /// those the compilation saw.
    static func recipe(of entry: LabyrinthCurriculumEntry) -> LabyrinthRecipe {
        let level: TimeLockLabyrinthLevel = entry.level
        return LabyrinthRecipe(columns: level.columns, rows: level.rows, route: level.route,
                               gateIndices: level.gateIndices, loop: level.loop, locked: level.locked,
                               sentinelPivots: level.sentinelPivots, sentinelAxes: level.sentinelAxes,
                               sentinelAmplitudes: level.sentinelAmplitudes, sentinelOffsets: level.sentinelOffsets,
                               sentinelDirections: level.sentinelDirections, hold: level.hold,
                               start: level.startPatterns, slack: level.budget - entry.moveCount, idea: entry.idea,
                               note: entry.note)
    }

    /// The free gates of `recipe`: the gate indices 0 ..< gates not listed in `locked`, ascending.
    static func freeGates(_ recipe: LabyrinthRecipe) -> [Int] {
        var result: [Int] = []
        for gate in 0..<recipe.gateIndices.count where !recipe.locked.contains(gate) { result.append(gate) }
        return result
    }

    /// The domain vector of `patterns` over `recipe` in `TimeLockLabyrinthRun.domainSizes` order: per free gate
    /// ascending, per slot ascending, its value. Nil unless there is one list per gate and every free gate's list has
    /// `loop` values of 0 or 1.
    ///
    /// Deterministic. Cost: O(free · loop).
    static func values(_ recipe: LabyrinthRecipe, _ patterns: LabyrinthPatterns) -> [Int]? {
        vector(free: freeGates(recipe), gateCount: recipe.gateIndices.count, loop: recipe.loop, patterns: patterns)
    }

    /// The domain vector of the hidden patterns of `recipe` (the probe's goal); nil without a hidden timeline or as
    /// ``values(_:_:)``.
    static func goal(_ recipe: LabyrinthRecipe) -> [Int]? {
        guard let hidden = hiddenTimeline(recipe) else { return nil }
        return values(recipe, hidden.patterns)
    }

    /// The patterns of the domain vector `values` over `recipe` (the inverse of ``values(_:_:)``): every locked gate
    /// at its start pattern, every free gate its `loop` values. Nil unless `values` has one entry per variable, each 0
    /// or 1, and the start has one list per gate.
    ///
    /// Deterministic. Cost: O(gates · loop).
    static func patterns(_ recipe: LabyrinthRecipe, values: [Int]) -> LabyrinthPatterns? {
        let free: [Int] = freeGates(recipe)
        let loop: Int = recipe.loop
        guard loop >= 1, values.count == free.count * loop,
              recipe.start.gates.count == recipe.gateIndices.count else { return nil }
        for value in values where value != 0 && value != 1 { return nil }
        var gates: [[Int]] = recipe.start.gates
        for position in 0..<free.count {
            gates[free[position]] = Array(values[(position * loop)..<((position + 1) * loop)])
        }
        return LabyrinthPatterns(gates: gates)
    }

    /// The domain vector of `patterns` for free gates `free` of a level of `gateCount` gates and loop `loop`.
    static func vector(free: [Int], gateCount: Int, loop: Int, patterns: LabyrinthPatterns) -> [Int]? {
        guard loop >= 1, patterns.gates.count == gateCount else { return nil }
        var result: [Int] = []
        result.reserveCapacity(free.count * loop)
        for gate in free {
            guard patterns.gates[gate].count == loop else { return nil }
            for value in patterns.gates[gate] {
                guard value == 0 || value == 1 else { return nil }
                result.append(value)
            }
        }
        return result
    }

    /// The pattern of `loop` slots open only in `slot`.
    static func oneHot(_ loop: Int, slot: Int) -> [Int] {
        var pattern: [Int] = Array(repeating: 0, count: max(0, loop))
        if slot >= 0 && slot < pattern.count { pattern[slot] = 1 }
        return pattern
    }

    // MARK: Draft (spec Q2 steps 1 … 8; research D4)

    /// One sentinel of a draft or a repair: pivot cell, axis (0 along the row, 1 along the column), amplitude and start
    /// offset and direction of its shuttle.
    struct SentinelPlacement: Sendable, Hashable {
        /// The pivot cell, row-major.
        let pivot: Int
        /// The axis: 0 the column changes, 1 the row changes.
        let axis: Int
        /// The amplitude A, 1 … 4.
        let amplitude: Int
        /// The start offset, −A … +A.
        let offset: Int
        /// The start direction, +1 or −1, never outward at an end.
        let direction: Int
    }

    /// A random draft within `shape` (spec Q2 steps 1 … 8; see the file header), drawing only from `random`: the
    /// recipe (start = the hidden patterns, the shape's slack, no idea and no note) or the first rejection
    /// ("blocked", "closed" and "clash" guards; "invalidLevel" only for a shape the manifest check refuses).
    ///
    /// Deterministic: the same shape and generator state give the same result and leave the same state (4 + route draws
    /// + gates + loop · locked + 2 + sentinels draws for a full draft). Cost: O(route · neighbours) for a bent route,
    /// free gates + 1 traveler runs, and per sentinel O(cells · amplitudes · 2A · horizon) placement tests.
    static func draft(_ shape: LabyrinthBandShape,
                      random: inout SeededRandom) -> Result<LabyrinthRecipe, CurriculumRejection> {
        guard !shape.patterns.isEmpty, !shape.loops.isEmpty, shape.amplitudes.lowerBound >= 1 else {
            return .failure(reject("invalidLevel"))
        }
        // (1) Pattern and loop.
        let pattern: [LabyrinthRole] = shape.patterns[random.int(0...(shape.patterns.count - 1))]
        let loop: Int = shape.loops[random.int(0...(shape.loops.count - 1))]
        guard !pattern.isEmpty, loop >= 1 else { return .failure(reject("invalidLevel")) }
        // (2) Grid.
        let columns: Int = random.int(shape.columns)
        let rows: Int = random.int(shape.rows)
        guard let grid = CellGrid(rows: rows, columns: columns) else { return .failure(reject("invalidLevel")) }
        // (3) Route.
        var route: [Int] = []
        if !shape.bent {
            let row: Int = random.int(0...(rows - 1))
            for column in 0..<columns { route.append(row * columns + column) }
        } else {
            guard let lengths = shape.route else { return .failure(reject("invalidLevel")) }
            let length: Int = random.int(lengths)
            route.append(random.int(0...(grid.count - 1)))
            while route.count < length {
                var open: [Int] = []
                for cell in grid.neighbours(of: route[route.count - 1]) where !route.contains(cell) {
                    open.append(cell)
                }
                guard !open.isEmpty else { return .failure(reject("blocked")) }
                route.append(open[random.int(0...(open.count - 1))])
            }
        }
        guard pattern.count <= route.count - 1 else { return .failure(reject("blocked")) }
        // (4) Gates over the unused route indices 1 … n − 1, then sorted.
        var unused: [Int] = Array(1..<route.count)
        var gateIndices: [Int] = []
        for _ in 0..<pattern.count {
            gateIndices.append(unused.remove(at: random.int(0...(unused.count - 1))))
        }
        gateIndices.sort()
        // (5) Locked patterns per locked gate, per slot ascending.
        var locked: [Int] = []
        var gates: [[Int]] = Array(repeating: Array(repeating: 0, count: loop), count: pattern.count)
        for gate in 0..<pattern.count where pattern[gate].isLocked {
            locked.append(gate)
            for slot in 0..<loop { gates[gate][slot] = random.int(0...1) }
        }
        for gate in locked where !gates[gate].contains(1) { return .failure(reject("blocked")) }
        // (6) Hold and the hidden timeline (no draw).
        let hold: Int = random.int(shape.hold)
        let bare: LabyrinthRecipe = LabyrinthRecipe(
            columns: columns, rows: rows, route: route, gateIndices: gateIndices, loop: loop, locked: locked,
            sentinelPivots: [], sentinelAxes: [], sentinelAmplitudes: [], sentinelOffsets: [], sentinelDirections: [],
            hold: hold, start: LabyrinthPatterns(gates: gates), slack: shape.slack)
        guard let hidden = hiddenTimeline(bare), hidden.horizon <= hiddenLimit else {
            return .failure(reject("blocked"))
        }
        // (7) Sentinels among the placements that never meet the hidden traveler.
        let count: Int = random.int(shape.sentinels)
        var traveler: [Int] = []
        for index in travel(bare, hidden.patterns, through: hidden.horizon) { traveler.append(route[index]) }
        var placed: [SentinelPlacement] = []
        var used: Set<Int> = []
        for _ in 0..<max(0, count) {
            var found: [SentinelPlacement] = []
            for axis in 0...1 {
                for amplitude in shape.amplitudes {
                    found.append(contentsOf: placements(bare, traveler: traveler, used: used, axis: axis,
                                                        amplitude: amplitude))
                }
            }
            guard !found.isEmpty else { return .failure(reject("blocked")) }
            let chosen: SentinelPlacement = found[random.int(0...(found.count - 1))]
            placed.append(chosen)
            for cell in corridor(chosen, grid: grid) ?? [] { used.insert(cell) }
        }
        var recipe: LabyrinthRecipe = copy(bare, start: hidden.patterns)
        for placement in placed { recipe = copy(recipe, adding: placement) }
        // (8) The closed level and the clash test (guards; no draw).
        guard let closed = closedLevel(recipe) else { return .failure(reject("closed")) }
        guard case .escaped = Run.physicalJudge(closed, hidden.patterns) else { return .failure(reject("clash")) }
        return .success(recipe)
    }

    /// Every sentinel of `axis` and `amplitude` that a draft may place (spec Q2 step 7): pivot cell ascending, start
    /// offset −A … +A ascending, direction +1 before −1 (never outward at an end), keeping those whose corridor lies in
    /// the grid, meets the route, shares no cell with `used` and whose cells never meet `traveler` (its cell per tick
    /// 0 … horizon) by `BodyContact.first` (a shared cell or a swap).
    ///
    /// Deterministic. Cost: O(cells · (A + (2A + 1) · 2 · ticks)).
    static func placements(_ recipe: LabyrinthRecipe, traveler: [Int], used: Set<Int>, axis: Int,
                           amplitude: Int) -> [SentinelPlacement] {
        guard let grid = CellGrid(rows: recipe.rows, columns: recipe.columns), amplitude >= 1,
              !traveler.isEmpty else { return [] }
        let routeCells: Set<Int> = Set(recipe.route)
        var result: [SentinelPlacement] = []
        for pivot in 0..<grid.count {
            let frame: SentinelPlacement = SentinelPlacement(pivot: pivot, axis: axis, amplitude: amplitude,
                                                             offset: 0, direction: 1)
            guard let cells = corridor(frame, grid: grid) else { continue }
            var free: Bool = true
            var meets: Bool = false
            for cell in cells {
                if used.contains(cell) { free = false }
                if routeCells.contains(cell) { meets = true }
            }
            guard free, meets else { continue }
            for offset in -amplitude...amplitude {
                for direction in [1, -1] {
                    if (offset == amplitude && direction == 1) || (offset == -amplitude && direction == -1) { continue }
                    let placement: SentinelPlacement = SentinelPlacement(pivot: pivot, axis: axis,
                                                                         amplitude: amplitude, offset: offset,
                                                                         direction: direction)
                    guard let track = sentinelCells(placement, grid: grid, through: traveler.count - 1) else {
                        continue
                    }
                    var clear: Bool = true
                    for tick in 0..<traveler.count {
                        let previous: [Int]? = tick > 0 ? [traveler[tick - 1], track[tick - 1]] : nil
                        if BodyContact.first(previous: previous, current: [traveler[tick], track[tick]]) != nil {
                            clear = false
                            break
                        }
                    }
                    if clear { result.append(placement) }
                }
            }
        }
        return result
    }

    /// The cell of `placement` at ticks 0 … `ticks` (one shared `ShuttleStep.stepped()` per tick, each cell by
    /// `TimeLockLabyrinthLevel.cell(in:pivot:axis:offset:)`); nil when its values form no shuttle, a cell leaves the
    /// grid or `ticks` is negative.
    ///
    /// Deterministic. Cost: O(ticks).
    static func sentinelCells(_ placement: SentinelPlacement, grid: CellGrid, through ticks: Int) -> [Int]? {
        guard ticks >= 0,
              var shuttle = ShuttleStep(amplitude: placement.amplitude, offset: placement.offset,
                                        direction: placement.direction),
              let first = Level.cell(in: grid, pivot: placement.pivot, axis: placement.axis,
                                     offset: shuttle.offset) else { return nil }
        var cells: [Int] = [first]
        cells.reserveCapacity(ticks + 1)
        for _ in 0..<ticks {
            shuttle = shuttle.stepped()
            guard let cell = Level.cell(in: grid, pivot: placement.pivot, axis: placement.axis,
                                        offset: shuttle.offset) else { return nil }
            cells.append(cell)
        }
        return cells
    }

    /// The corridor of `placement` (offsets −A … +A along its axis); nil when a cell leaves the grid.
    static func corridor(_ placement: SentinelPlacement, grid: CellGrid) -> [Int]? {
        guard placement.amplitude >= 0 else { return nil }
        var cells: [Int] = []
        for offset in -placement.amplitude...placement.amplitude {
            guard let cell = Level.cell(in: grid, pivot: placement.pivot, axis: placement.axis,
                                        offset: offset) else { return nil }
            cells.append(cell)
        }
        return cells
    }

    /// The sentinels of `recipe` as placements; [] when its five lists differ in length.
    static func sentinels(_ recipe: LabyrinthRecipe) -> [SentinelPlacement] {
        let count: Int = recipe.sentinelPivots.count
        guard recipe.sentinelAxes.count == count, recipe.sentinelAmplitudes.count == count,
              recipe.sentinelOffsets.count == count, recipe.sentinelDirections.count == count else { return [] }
        var result: [SentinelPlacement] = []
        for index in 0..<count {
            result.append(SentinelPlacement(pivot: recipe.sentinelPivots[index], axis: recipe.sentinelAxes[index],
                                            amplitude: recipe.sentinelAmplitudes[index],
                                            offset: recipe.sentinelOffsets[index],
                                            direction: recipe.sentinelDirections[index]))
        }
        return result
    }

    /// A random recipe within `shape`, drawing only from `random` in the normative order of spec Q2 steps 1 … 8: the
    /// draft (start = the hidden patterns, the shape's slack, no idea and no note) or its rejection ("blocked"; the
    /// guards "closed" and "clash"; "invalidLevel" only for a shape the manifest check refuses).
    ///
    /// Range: any shape. Deterministic: the same shape and generator state give the same result and leave the same
    /// state. Cost: the draft, O(route) draws plus free gates + 1 traveler runs of 120 ticks and the placement tests,
    /// at most 3 · 2 · 4 · 144 placements of at most 121 ticks each.
    public static func generate(_ shape: LabyrinthBandShape,
                                random: inout SeededRandom) -> Result<LabyrinthRecipe, CurriculumRejection> {
        draft(shape, random: &random)
    }

    // MARK: Counter (spec Q10, Q11; research D6)

    /// The answer of the timeline counter: the escaping pattern sets, the least other solution and the runs made.
    struct TimelineCount: Sendable, Equatable {
        /// The number of escaping pattern sets in the whole space (the solver's solution count).
        let count: Int
        /// The first escaping domain vector other than the goal in odometer order; nil when there is none.
        let competitor: [Int]?
        /// The timelines judged, at most ``maxTimelines``.
        let timelines: Int
    }

    /// The exact count of the escaping pattern sets of `level` and its first other solution than `goal` (spec Q10):
    /// every timeline (per free gate in index order a wait w of 0 … loop − 1 ticks after its arrival a: closed in slots
    /// a … a + w − 1, open in slot a + w, the other loop − 1 − w slots unread) is judged once by
    /// `TimeLockLabyrinthRun.physicalJudge` and an escaping one weighs 2^(unread slots); a free gate the traveler does
    /// not reach by the horizon ends that branch (nothing escapes past it). The competitor is the least, in odometer
    /// order, of each escaping timeline's least completion other than `goal`. Nil when `goal` is not one value per
    /// variable or more than ``maxTimelines`` runs would be needed.
    ///
    /// Deterministic (no random source; the level's start plays no part). Cost: at most 125 judgements (each at most
    /// 120 traveler moves, 360 shuttle steps and 726 pair tests) and loop · free traveler runs per branch.
    static func timelines(_ level: TimeLockLabyrinthLevel, goal: [Int]) -> TimelineCount? {
        let free: [Int] = level.freeGates
        let loop: Int = level.loop
        guard loop >= 1, goal.count == free.count * loop else { return nil }
        var gates: [[Int]] = level.gatePatterns
        var count: Int = 0
        var runs: Int = 0
        var best: [Int]? = nil
        var failed: Bool = false
        var arrivals: [Int] = []
        var waits: [Int] = []

        func judgeLeaf() {
            runs += 1
            guard runs <= maxTimelines else {
                failed = true
                return
            }
            guard case .escaped = Run.physicalJudge(level, LabyrinthPatterns(gates: gates)) else { return }
            var vector: [Int] = []
            var unread: [Int] = []
            for position in 0..<free.count {
                vector.append(contentsOf: gates[free[position]])
                var read: Set<Int> = []
                for step in 0...waits[position] { read.insert((arrivals[position] + step) % loop) }
                for slot in 0..<loop where !read.contains(slot) { unread.append(position * loop + slot) }
            }
            count += 1 << unread.count
            var other: [Int]? = nil
            if vector != goal {
                other = vector
            } else if let lastUnread = unread.last {
                var next: [Int] = vector
                next[lastUnread] = 1
                other = next
            }
            if let other, best.map({ (current: [Int]) -> Bool in other.lexicographicallyPrecedes(current) }) ?? true {
                best = other
            }
        }

        func visit(_ depth: Int) {
            if failed { return }
            if depth == free.count {
                judgeLeaf()
                return
            }
            for later in depth..<free.count { gates[free[later]] = oneHot(loop, slot: 0) }
            let gate: Int = free[depth]
            let walked: [Int] = indices(routeCount: level.route.count, gateIndices: level.gateIndices, loop: loop,
                                        patterns: LabyrinthPatterns(gates: gates), through: level.horizon)
            guard let arrival = walked.firstIndex(of: level.gateIndices[gate] - 1) else { return }
            for wait in 0..<loop {
                gates[gate] = oneHot(loop, slot: (arrival + wait) % loop)
                arrivals.append(arrival)
                waits.append(wait)
                visit(depth + 1)
                arrivals.removeLast()
                waits.removeLast()
                if failed { return }
            }
        }

        visit(0)
        if failed { return nil }
        return TimelineCount(count: count, competitor: best, timelines: runs)
    }

    // MARK: Probe (spec Q2 step 9)

    /// The first listed toggle of `recipe` (`TimeLockLabyrinthRun.moves` order): the first free gate, slot 0. Nil
    /// without a free gate or a slot.
    static func firstToggle(_ recipe: LabyrinthRecipe) -> LabyrinthToggle? {
        guard recipe.loop >= 1, let gate = freeGates(recipe).first else { return nil }
        return LabyrinthToggle(gate: gate, slot: 0)
    }

    /// The probe start of `recipe`: its hidden patterns with ``firstToggle(_:)`` applied; nil without a hidden
    /// timeline or a first toggle.
    static func probeStart(_ recipe: LabyrinthRecipe) -> LabyrinthPatterns? {
        guard let toggle = firstToggle(recipe), let hidden = hiddenTimeline(recipe) else { return nil }
        var gates: [[Int]] = hidden.patterns.gates
        guard toggle.slot < gates[toggle.gate].count else { return nil }
        gates[toggle.gate][toggle.slot] = gates[toggle.gate][toggle.slot] == 1 ? 0 : 1
        return LabyrinthPatterns(gates: gates)
    }

    /// The probe level of a recipe, or the probe start that escapes (so the level refuses it).
    enum ProbeLevel: Sendable {
        /// The "tl-key" level at budget 40 built at the probe start.
        case built(TimeLockLabyrinthLevel)
        /// The probe start, which escapes (`startSolved`): a competitor of the hidden patterns itself.
        case escaping(LabyrinthPatterns)
    }

    /// The probe level of `recipe`: its "tl-key" level at budget 40 built at ``probeStart(_:)`` (`.built`); a
    /// `startSolved` refusal gives `.escaping(probeStart)`; any other refusal, or no probe start, "invalidLevel".
    static func probeLevel(_ recipe: LabyrinthRecipe) -> Result<ProbeLevel, CurriculumRejection> {
        guard let start = probeStart(recipe) else { return .failure(reject("invalidLevel")) }
        do throws(TimeLockLabyrinthError) {
            return .success(.built(try build(recipe, start: start, id: Manifest.keyID, budget: Manifest.keyBudget)))
        } catch {
            if error.code == .startSolved { return .success(.escaping(start)) }
            return .failure(reject("invalidLevel"))
        }
    }

    /// One repair round's probe (spec Q2 step 9): `.escaping(s)` gives `ambiguous(goal: the hidden vector,
    /// solutions: [s's vector])`; `.built(level)` counts the escaping pattern sets with ``timelines(_:goal:)``: none
    /// "unsolvable", one that is the hidden patterns `settled`, one other "targetFails", more `ambiguous(goal:
    /// solutions: [the first other solution in odometer order])`; a counter that gives no answer "undecided". The
    /// probe level's "invalidLevel" passes through.
    ///
    /// Deterministic. Cost: one hidden timeline, one level validation and at most 125 judgements.
    static func probe(_ recipe: LabyrinthRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        let level: TimeLockLabyrinthLevel
        switch probeLevel(recipe) {
        case .failure(let rejection):
            return .failure(rejection)
        case .success(.escaping(let start)):
            guard let center = goal(recipe), let rival = values(recipe, start) else {
                return .failure(reject("invalidLevel"))
            }
            return .success(.ambiguous(goal: center, solutions: [rival]))
        case .success(.built(let found)):
            level = found
        }
        guard let center = goal(recipe) else { return .failure(reject("invalidLevel")) }
        guard let counted = timelines(level, goal: center) else { return .failure(reject("undecided")) }
        if counted.count == 0 { return .failure(reject("unsolvable")) }
        if counted.count == 1 {
            return counted.competitor == nil ? .success(.settled) : .failure(reject("targetFails"))
        }
        var solutions: [[Int]] = []
        if let rival = counted.competitor { solutions.append(rival) }
        return .success(.ambiguous(goal: center, solutions: solutions))
    }

    // MARK: Repair (spec Q2 step 9; lift L2)

    /// The catcher sentinel against `competitor` (spec Q2 step 9): over the competitor's ticks t = 1 … horizon at which
    /// its traveler stands on another cell than the hidden traveler, axis 0 then 1, amplitude ascending over
    /// `amplitudes`, pivot cell ascending (the competitor's cell at corridor offset A down to −A), the starts of
    /// `ShuttleStep.starts(amplitude:standingAt:afterTicks:)` (offset ascending, +1 before −1), the first whose
    /// corridor lies in the grid, shares no cell with another corridor, and with which the hidden patterns still escape
    /// on the closed level. Nil when there is none or the recipe has no hidden timeline.
    ///
    /// Deterministic. Cost: two traveler runs, then per candidate O(A) corridor cells and, for a timed start, one
    /// closed level (a hidden timeline, a validation and a judgement) and one judgement.
    static func catcher(_ recipe: LabyrinthRecipe, competitor: LabyrinthPatterns,
                        amplitudes: ClosedRange<Int>) -> SentinelPlacement? {
        guard let hidden = hiddenTimeline(recipe), hidden.horizon >= 1,
              let grid = CellGrid(rows: recipe.rows, columns: recipe.columns) else { return nil }
        let rival: [Int] = travel(recipe, competitor, through: hidden.horizon)
        let own: [Int] = travel(recipe, hidden.patterns, through: hidden.horizon)
        var used: Set<Int> = []
        for sentinel in sentinels(recipe) {
            for cell in corridor(sentinel, grid: grid) ?? [] { used.insert(cell) }
        }
        for tick in 1...hidden.horizon {
            let cell: Int = recipe.route[rival[tick]]
            if cell == recipe.route[own[tick]] { continue }
            for axis in 0...1 {
                for amplitude in amplitudes where amplitude >= 1 {
                    for standing in stride(from: amplitude, through: -amplitude, by: -1) {
                        guard let pivot = Level.cell(in: grid, pivot: cell, axis: axis, offset: -standing) else {
                            continue
                        }
                        let frame: SentinelPlacement = SentinelPlacement(pivot: pivot, axis: axis,
                                                                         amplitude: amplitude, offset: 0,
                                                                         direction: 1)
                        guard let cells = corridor(frame, grid: grid), used.isDisjoint(with: cells) else { continue }
                        for start in ShuttleStep.starts(amplitude: amplitude, standingAt: standing,
                                                        afterTicks: tick) {
                            let placement: SentinelPlacement = SentinelPlacement(
                                pivot: pivot, axis: axis, amplitude: amplitude, offset: start.offset,
                                direction: start.direction)
                            guard let closed = closedLevel(copy(recipe, adding: placement)) else { continue }
                            if case .escaped = Run.physicalJudge(closed, hidden.patterns) { return placement }
                        }
                    }
                }
            }
        }
        return nil
    }

    /// One repair round of `recipe` against `competitor` (spec Q2 step 9): while the sentinels are fewer than the
    /// shape's `mostSentinels`, the recipe with the ``catcher(_:competitor:amplitudes:)`` sentinel added; else, while
    /// the locked gates are fewer than `mostLocked` and two or more gates are free, the first free gate (ascending)
    /// whose competitor pattern differs from the hidden one locked at its hidden pattern; else nil.
    ///
    /// Range: any recipe, patterns and shape (patterns without one list per gate give nil). Deterministic (no random
    /// source). Cost: one hidden timeline, at most one catcher search (see the catcher) and one scan of the free gates.
    public static func repair(_ recipe: LabyrinthRecipe, competitor: LabyrinthPatterns,
                              shape: LabyrinthBandShape) -> LabyrinthRecipe? {
        guard let hidden = hiddenTimeline(recipe), competitor.gates.count == recipe.gateIndices.count else {
            return nil
        }
        if recipe.sentinelPivots.count < shape.mostSentinels,
           let placement = catcher(recipe, competitor: competitor, amplitudes: shape.amplitudes) {
            return copy(recipe, adding: placement)
        }
        let free: [Int] = freeGates(recipe)
        guard recipe.locked.count < shape.mostLocked, free.count >= relayGates else { return nil }
        for gate in free where competitor.gates[gate] != hidden.patterns.gates[gate] {
            var gates: [[Int]] = recipe.start.gates
            guard gate < gates.count else { return nil }
            gates[gate] = hidden.patterns.gates[gate]
            return copy(recipe, locked: (recipe.locked + [gate]).sorted(), start: LabyrinthPatterns(gates: gates))
        }
        return nil
    }

    /// A recipe after the repair loop, the rounds it took and the kind of each round.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: LabyrinthRecipe
        /// The repair rounds made, 0 … the loop's limit.
        let rounds: Int
        /// The kind of each round in order: "catcher" or "lock".
        let kinds: [String]
    }

    /// `recipe` after the repair rounds through the shared `CurriculumRepair.repaired` with `maxRounds` rounds
    /// (default ``maxRepairs``), the probe ``probe(_:)`` and ``repair(_:competitor:shape:)`` against the competitor's
    /// domain vector (the shared `CurriculumDraw.competitor`) read back with ``patterns(_:values:)``; the rounds made
    /// and their kinds.
    ///
    /// Deterministic (no random source). Cost: at most `maxRounds` + 1 probes and `maxRounds` repairs.
    static func repaired(_ recipe: LabyrinthRecipe, shape: LabyrinthBandShape,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        var kinds: [String] = []
        let settled: Result<LabyrinthRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: LabyrinthRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: LabyrinthRecipe, competitor: [Int]) -> LabyrinthRecipe? in
                guard let rival = Self.patterns(current, values: competitor),
                      let fixed = Self.repair(current, competitor: rival, shape: shape) else { return nil }
                rounds += 1
                kinds.append(fixed.sentinelPivots.count > current.sentinelPivots.count ? "catcher" : "lock")
                return fixed
            })
        switch settled {
        case .success(let found): return .success(Repaired(recipe: found, rounds: rounds, kinds: kinds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    // MARK: Start (spec Q2 step 10)

    /// `recipe` with its start walked from the hidden patterns (spec Q2 step 10): the walk length `int(walk)`, then
    /// `PuzzleWalk.walk` over `TimeLockLabyrinthPuzzle(level: probeLevel)` from the hidden patterns (one `int` draw per
    /// step over the listed toggles whose result is not the state before the last toggle; nil "walk"), then
    /// `PuzzleReplay.replayed` from the hidden patterns (nil "walk"). The probe level is always built for a settled
    /// recipe; otherwise "invalidLevel" (or its own rejection) after the length draw.
    ///
    /// Deterministic: 1 + steps `int` draws at most. Cost: one level validation and O(steps · 48) toggle applications.
    static func started(_ recipe: LabyrinthRecipe, walk: ClosedRange<Int>,
                        random: inout SeededRandom) -> Result<LabyrinthRecipe, CurriculumRejection> {
        let steps: Int = random.int(walk)
        let level: TimeLockLabyrinthLevel
        switch probeLevel(recipe) {
        case .success(.built(let found)): level = found
        case .success(.escaping): return .failure(reject("invalidLevel"))
        case .failure(let rejection): return .failure(rejection)
        }
        guard let hidden = hiddenTimeline(recipe) else { return .failure(reject("invalidLevel")) }
        let puzzle: TimeLockLabyrinthPuzzle = TimeLockLabyrinthPuzzle(level: level)
        guard let moves = PuzzleWalk.walk(puzzle, from: hidden.patterns, steps: steps, random: &random) else {
            return .failure(reject("walk"))
        }
        guard let start = PuzzleReplay.replayed(puzzle, moves: moves, from: hidden.patterns) else {
            return .failure(reject("walk"))
        }
        return .success(copy(recipe, start: start))
    }

    // MARK: Acceptance (spec Q2 step 11, Q4)

    /// The counter's pre-check of a candidate level (spec Q2 step 11, Q10): the escaping pattern sets of `level` by
    /// ``timelines(_:goal:)`` with `target`'s vector as goal: none "unsolvable", more than one "ambiguous", one that is
    /// not `target` "targetFails", then the Hamming distance from the level's start to `target` outside `moves`
    /// "outOfBand"; nil when the candidate passes. A target or start that is not a board, or a counter without an
    /// answer, gives "undecided".
    ///
    /// Deterministic. Cost: at most 125 judgements and O(free · loop).
    static func precheck(_ level: TimeLockLabyrinthLevel, target: LabyrinthPatterns,
                         moves: ClosedRange<Int>) -> CurriculumRejection? {
        let free: [Int] = level.freeGates
        guard let center = vector(free: free, gateCount: level.gateCount, loop: level.loop, patterns: target),
              let origin = vector(free: free, gateCount: level.gateCount, loop: level.loop,
                                  patterns: level.startPatterns),
              let counted = timelines(level, goal: center) else { return reject("undecided") }
        if counted.count == 0 { return reject("unsolvable") }
        if counted.count > 1 { return reject("ambiguous") }
        if counted.competitor != nil { return reject("targetFails") }
        var distance: Int = 0
        for index in 0..<center.count where center[index] != origin[index] { distance += 1 }
        return moves.contains(distance) ? nil : reject("outOfBand")
    }

    /// The acceptance checks of a candidate level in order (spec Q4): `physicalJudge` of `target` must be `escaped`
    /// ("targetFails"), then the R03-G20-02 solver from the level's start within ``workBudget`` (a thrown
    /// `LabyrinthSolverError` "invalidLevel") and the shared `CurriculumAcceptance.accept` with the summary of spec Q4,
    /// largest budget 40 and the replay `TimeLockLabyrinthReplay.verify` on the level rebudgeted to moves + `slack`
    /// (the flag kept): the accepted witness, or the rejection key ("trivial", "unsolvable", "undecided",
    /// "uncertified", "ambiguous", "targetFails", "outOfBand", "overBudget", "noContrast" or "unverified"). The idea
    /// and duplicate checks need the band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any patterns (one that does not escape is "targetFails" before any solve);
    /// `moves` any range; `slack` any integer (a replay budget outside 1 … 40 does not replay: "unverified").
    /// Deterministic. Cost: one judgement, one solve within 4,000,000 visited nodes (one timeline run per node at a
    /// whole gate, certificate at most 65,536 entries), at most one level validation and one replay.
    public static func accept(_ level: TimeLockLabyrinthLevel, target: LabyrinthPatterns, moves: ClosedRange<Int>,
                              slack: Int) -> Result<LabyrinthWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel"; a budget below the search's size gives the shared "undecided").
    static func accept(_ level: TimeLockLabyrinthLevel, target: LabyrinthPatterns, moves: ClosedRange<Int>,
                       slack: Int, budget: Int) -> Result<LabyrinthWitness, CurriculumRejection> {
        guard case .escaped = Run.physicalJudge(level, target) else { return .failure(reject("targetFails")) }
        let result: LabyrinthSolverResult
        do throws(LabyrinthSolverError) {
            result = try TimeLockLabyrinthSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: LabyrinthWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial:
            witness = nil
            kind = .trivial
        case .unsolvable:
            witness = nil
            kind = .unsolvable
        case .undecided:
            witness = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: LabyrinthWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: Manifest.keyBudget,
            replays: { (found: LabyrinthWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return TimeLockLabyrinthReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key (spec Q5; lift L1)

    /// One image of a recipe under a grid symmetry for the geometry key (keys sorted by the canonical encoder).
    struct KeyImage: Encodable, Equatable, Sendable {
        /// The image grid's columns.
        let columns: Int
        /// One row per gate in route order: [route index, locked 0 or 1, then the loop bits of a locked gate's
        /// pattern, zeros for a free gate].
        let gates: [[Int]]
        /// The hold.
        let hold: Int
        /// The horizon (exit + hold).
        let horizon: Int
        /// The loop length.
        let loop: Int
        /// The route's image cells in route order.
        let route: [Int]
        /// The image grid's rows.
        let rows: Int
        /// One row per sentinel [pivot image, axis, amplitude, offset, direction] with axis and signs mapped by L1,
        /// sorted ascending.
        let sentinels: [[Int]]
    }

    /// The image of `recipe` under `symmetry` (spec Q5): a symmetry of the grid (``CellGrid/symmetries``) maps cells
    /// with `image(of:under:)` on the same grid; a row-column swap of a rectangle maps them with
    /// `transposedImage(of:under:)` onto the transposed grid. Each sentinel's axis and the sign of its offset and
    /// direction follow `CellGrid.stepImage(axis:sign:under:)` of a +1 step (lift L1). Nil when a cell has no image,
    /// the recipe has no hidden timeline or its gate patterns are malformed.
    ///
    /// Deterministic. Cost: O(route + gates · loop + sentinels log sentinels) plus one hidden timeline.
    static func keyImage(_ recipe: LabyrinthRecipe, under symmetry: GridSymmetry) -> KeyImage? {
        guard let grid = CellGrid(rows: recipe.rows, columns: recipe.columns),
              let hidden = hiddenTimeline(recipe) else { return nil }
        let swaps: Bool = !grid.symmetries.contains(symmetry)
        func image(_ cell: Int) -> Int? {
            swaps ? grid.transposedImage(of: cell, under: symmetry) : grid.image(of: cell, under: symmetry)
        }
        var route: [Int] = []
        for cell in recipe.route {
            guard let mapped = image(cell) else { return nil }
            route.append(mapped)
        }
        var gates: [[Int]] = []
        for gate in 0..<recipe.gateIndices.count {
            let isLocked: Bool = recipe.locked.contains(gate)
            var row: [Int] = [recipe.gateIndices[gate], isLocked ? 1 : 0]
            if isLocked {
                guard gate < recipe.start.gates.count, recipe.start.gates[gate].count == recipe.loop else { return nil }
                row.append(contentsOf: recipe.start.gates[gate])
            } else {
                row.append(contentsOf: Array(repeating: 0, count: max(0, recipe.loop)))
            }
            gates.append(row)
        }
        var rows: [[Int]] = []
        for sentinel in sentinels(recipe) {
            guard let pivot = image(sentinel.pivot),
                  let step = grid.stepImage(axis: sentinel.axis, sign: 1, under: symmetry) else { return nil }
            rows.append([pivot, step.axis, sentinel.amplitude, sentinel.offset * step.sign,
                         sentinel.direction * step.sign])
        }
        let sorted: [[Int]] = rows.sorted { (left: [Int], right: [Int]) -> Bool in
            left.lexicographicallyPrecedes(right)
        }
        return KeyImage(columns: swaps ? recipe.rows : recipe.columns, gates: gates, hold: recipe.hold,
                        horizon: hidden.horizon, loop: recipe.loop, route: route,
                        rows: swaps ? recipe.columns : recipe.rows, sentinels: sorted)
    }

    /// The geometry key of `recipe` (spec Q5): the least `CanonicalJSON` fingerprint over its images under all eight
    /// ``GridSymmetry`` cases (the grid's own symmetries, plus the four row-column swaps of `transposedImage` on a
    /// rectangle). Recipes that differ only by such a symmetry, the order of their sentinels, the start, the free
    /// gates' patterns, slack, idea or note share it; another grid, route, gate, lock bit, loop, hold, horizon or
    /// sentinel changes it.
    ///
    /// Range: any recipe (one without any image is keyed by its unmapped fields). Deterministic (64 lowercase hex
    /// characters). Cost: one hidden timeline per image and 8 images, each one encoding and one SHA-256.
    public static func geometryKey(_ recipe: LabyrinthRecipe) -> String {
        var images: [KeyImage] = []
        for symmetry in GridSymmetry.allCases {
            if let image = keyImage(recipe, under: symmetry) { images.append(image) }
        }
        if let least = CanonicalJSON.leastFingerprint(images) { return least }
        return CanonicalJSON.fingerprint(KeyImage(columns: recipe.columns, gates: [], hold: recipe.hold, horizon: -1,
                                                  loop: recipe.loop, route: recipe.route, rows: recipe.rows,
                                                  sentinels: []))
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "tl-key" level at budget 40 (left out when that level is refused).
    static func seenKeys(of entry: LabyrinthCurriculumEntry) -> [String] {
        let keyed: LabyrinthRecipe = recipe(of: entry)
        var result: [String] = [geometryKey(keyed)]
        do throws(TimeLockLabyrinthError) {
            result.append(try level(from: keyed, id: Manifest.keyID, budget: Manifest.keyBudget).fingerprint)
        } catch {
            // A refused "tl-key" level adds no fingerprint (never for a compiled entry).
        }
        return result
    }

    // MARK: Ideas (spec §Ideas)

    /// The ideas a level uses (spec §Ideas): `wait` for a witness toggle that closes a slot of the start and `open` for
    /// one that opens one; `lock` a locked gate; `vigil` a hold of 2 or more; `relay` 2 or more free gates;
    /// `crossfire` 2 or more sentinels; `bend` a route over 2 or more rows and 2 or more columns; `reach` an amplitude
    /// of 3 or more; `trio` 3 sentinels; `cycle` a loop of 5 or more.
    ///
    /// Range: any checked level and any witness (a toggle outside the start patterns counts as `open`).
    /// Deterministic. Cost: O(moves + route + sentinels).
    public static func ideas(_ level: TimeLockLabyrinthLevel, witness: LabyrinthWitness) -> Set<LabyrinthIdea> {
        var result: Set<LabyrinthIdea> = []
        for toggle in witness.moves {
            let patterns: [[Int]] = level.gatePatterns
            let closes: Bool = toggle.gate >= 0 && toggle.gate < patterns.count && toggle.slot >= 0
                && toggle.slot < patterns[toggle.gate].count && patterns[toggle.gate][toggle.slot] == 1
            result.insert(closes ? .wait : .open)
        }
        if !level.locked.isEmpty { result.insert(.lock) }
        if level.hold >= vigilHold { result.insert(.vigil) }
        if level.freeGates.count >= relayGates { result.insert(.relay) }
        if level.sentinelCount >= crossfireSentinels { result.insert(.crossfire) }
        let grid: CellGrid = level.grid
        var rows: Set<Int> = []
        var columns: Set<Int> = []
        for cell in level.route {
            rows.insert(grid.row(of: cell))
            columns.insert(grid.column(of: cell))
        }
        if rows.count >= 2 && columns.count >= 2 { result.insert(.bend) }
        if (level.sentinelAmplitudes.max() ?? 0) >= reachAmplitude { result.insert(.reach) }
        if level.sentinelCount >= trioSentinels { result.insert(.trio) }
        if level.loop >= cycleLoop { result.insert(.cycle) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec §Ideas): band 0 `wait`, `open`; band 1 `lock`,
    /// `vigil`; band 2 `relay`, `crossfire`; band 3 `bend`, `reach`; band 4 `trio`, `cycle`. Deterministic. Cost: O(1).
    static func introduction(of idea: LabyrinthIdea) -> Int {
        switch idea {
        case .wait, .open: 0
        case .lock, .vigil: 1
        case .relay, .crossfire: 2
        case .bend, .reach: 3
        case .trio, .cycle: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<LabyrinthIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: LabyrinthIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation (spec Q5; T-R03G2003-018, 030)

    /// One accepted level before ordering: its settled recipe (with its walked start), witness, repair rounds, slot
    /// (filler position, or the authored position) and accepted attempt (0 for authored levels), and the kind of each
    /// repair round (the probe test's counts).
    struct Accepted: Sendable {
        /// The settled recipe with its start.
        let recipe: LabyrinthRecipe
        /// The acceptance witness (found on the "tl-key" level; the solver reads neither id nor budget).
        let witness: LabyrinthWitness
        /// The repair rounds made, 0 … 8.
        let repairs: Int
        /// The filler position 2 … 19, or the authored position 0 or 1.
        let slot: Int
        /// The accepted attempt, 0-based (0 for authored levels).
        let attempt: Int
        /// The kind of each repair round in order, "catcher" or "lock" ([] for authored levels).
        var kinds: [String] = []

        /// This value at another slot and attempt.
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(recipe: recipe, witness: witness, repairs: repairs, slot: slot, attempt: attempt, kinds: kinds)
        }
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest (no clock, no system random source,
    /// no file input). Cost: the sum of the band compilations plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``LabyrinthCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: LabyrinthCurriculumManifest)
        throws(LabyrinthCurriculumError) -> TimeLockLabyrinthCurriculum {
        try compile(manifest, onBand: { (_: Int, _: [String: Int]) -> Void in })
    }

    /// ``compile(_:)`` calling `onBand` with each band's index and rejection counts as the band finishes (the probe
    /// test's progress lines); the result is the same.
    static func compile(_ manifest: LabyrinthCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(LabyrinthCurriculumError) -> TimeLockLabyrinthCurriculum {
        let joined: (entries: [LabyrinthCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: LabyrinthCurriculumError.self,
                band: { (band: Int) throws(LabyrinthCurriculumError)
                    -> (entries: [LabyrinthCurriculumEntry], rejections: [String: Int]) in
                    let part: (entries: [LabyrinthCurriculumEntry], rejections: [String: Int]) =
                        try Self.compileDetailed(manifest, band: band)
                    onBand(band, part.rejections)
                    return part
                },
                key: { (entry: LabyrinthCurriculumEntry) -> String in
                    Self.geometryKey(Self.recipe(of: entry))
                },
                position: { (entry: LabyrinthCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return TimeLockLabyrinthCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                           rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its 18 generated levels sorted by (moves,
    /// "tl-key" fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette
    /// and variety exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on the
    /// manifest and `band` (level seeds `derive(seed, 20 · band + position)`, attempt seeds `derive(levelSeed, k)`).
    /// Cost: at most 18 · attempts (at most 10,000) candidates, each one draft, up to ``maxRepairs`` + 1 probes (at
    /// most 125 judgements each), one walk, one pre-check, one acceptance solve within 4,000,000 nodes and one geometry
    /// key (8 images), plus the authored checks, the final builds and one variety plan.
    /// - Throws: ``LabyrinthCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the
    ///   shared filler's shape refusal; ``LabyrinthCurriculumError/manifest(_:)`` ("authored") when the band has fewer
    ///   than 2 authored recipes; ``LabyrinthCurriculumError/recipe(index:reason:)`` for an authored recipe that fails
    ///   its check (see ``checkAuthored(_:index:band:seen:)``);
    ///   ``LabyrinthCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts (no partial catalog).
    public static func compileBand(_ manifest: LabyrinthCurriculumManifest,
                                   band: Int) throws(LabyrinthCurriculumError) -> [LabyrinthCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels. The filler calls the candidate closure for
    /// positions, then attempts, in ascending order and ends a position at its first accepted attempt, so the closure
    /// counts both and stamps every accepted candidate with its slot (2 … 19) and attempt (0-based).
    static func compileDetailed(
        _ manifest: LabyrinthCurriculumManifest, band: Int
    ) throws(LabyrinthCurriculumError) -> (entries: [LabyrinthCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: LabyrinthBandShape = manifest.shapes[band]
        let authored: Int = Manifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: LabyrinthCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(LabyrinthCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                switch Self.candidate(shape, band: band, random: &random, seen: known) {
                case .success(let found):
                    let stamped: CurriculumCandidate<Accepted> = CurriculumCandidate(
                        value: found.value.placed(slot: slot, attempt: attempt), order: found.order,
                        fingerprint: found.fingerprint, key: found.key)
                    slot += 1
                    attempt = 0
                    return .success(stamped)
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let entries: [LabyrinthCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "tl-key" fingerprints plus
    /// those of the generated entries of earlier slots, ``seenKeys(of:)``), exactly as the band compilation fills it.
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, budget, world, tier, palette and variety
    /// of that index), because its final index depends on the sort of the whole band; ``placed(_:manifest:index:)``
    /// moves it to the index the stored catalog gives it, after which it equals the stored entry. Range: any checked
    /// manifest, any band and slot (outside refused). Deterministic. Cost: at most the shape's attempts candidates (see
    /// ``compileBand(_:band:)``), one final build and one variety plan.
    /// - Throws: ``LabyrinthCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest, "position"
    ///   for a slot outside 2 … 19); ``LabyrinthCurriculumError/exhausted(band:level:rejections:)`` when no attempt is
    ///   accepted, with the slot's global index and own counts; ``LabyrinthCurriculumError/recipe(index:reason:)`` when
    ///   the final level is refused (never for an accepted candidate).
    public static func compileSlot(_ manifest: LabyrinthCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(LabyrinthCurriculumError) -> LabyrinthCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = Manifest.perBand
        guard slot >= Manifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: LabyrinthBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: LabyrinthCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, authored: false,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id tl-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    /// - Throws: ``LabyrinthCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's band;
    ///   ``LabyrinthCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled entry);
    ///   ``LabyrinthCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: LabyrinthCurriculumEntry, manifest: LabyrinthCurriculumManifest,
                       index: Int) throws(LabyrinthCurriculumError) -> LabyrinthCurriculumEntry {
        let perBand: Int = Manifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let accepted: Accepted = Accepted(
            recipe: recipe(of: entry),
            witness: LabyrinthWitness(target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
                                      solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                      certificate: nil, contradictsFlag: false),
            repairs: entry.repairs, slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, authored: entry.authored,
                              varieties: varieties(manifest))
    }

    /// Checks one authored recipe (spec Q3; see the file header): the shared repair loop with 0 rounds (the probe's
    /// keys "invalidLevel", "unsolvable", "targetFails", "undecided"; a second escaping pattern set "ambiguous"), the
    /// "tl-key" level at budget 40 (its reason code), the hidden patterns ("target" when there is no hidden timeline),
    /// acceptance with moves 1 … 12 and its own slack, its ideas against `band` ("untaught", before the seen check),
    /// and records its geometry key and fingerprint in `seen` (a known one: "duplicate"). The band shape is never
    /// consulted. Returns the recipe and its witness at its own position in the band, attempt 0, 0 repairs.
    @discardableResult
    static func checkAuthored(_ recipe: LabyrinthRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(LabyrinthCurriculumError) -> Accepted {
        let settled: Result<LabyrinthRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: 0,
            probe: { (current: LabyrinthRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (_: LabyrinthRecipe, _: [Int]) -> LabyrinthRecipe? in nil })
        if case .failure(let rejection) = settled { throw .recipe(index: index, reason: rejection.reason) }
        let level: TimeLockLabyrinthLevel
        do throws(TimeLockLabyrinthError) {
            level = try Self.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard let hidden = hiddenTimeline(recipe) else { throw .recipe(index: index, reason: "target") }
        let witness: LabyrinthWitness
        switch accept(level, target: hidden.patterns, moves: Manifest.moveBounds, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        let position: Int = index - band * Manifest.authoredPerBand
        return Accepted(recipe: recipe, witness: witness, repairs: 0, slot: position, attempt: 0)
    }

    /// One generation attempt for band `band` (spec Q2 steps 1 … 11 then acceptance, `untaught`, `duplicate`, in that
    /// order): generate, the repair loop (the shape's "Most S" and "Most L"), the walked start (the shape's walk), the
    /// "tl-key" level at budget 40 ("invalidLevel"), the hidden patterns escape ("targetFails"), the counter's
    /// pre-check (the shape's moves), acceptance (the shape's moves and slack), the idea check and the duplicate check;
    /// the candidate (order = moves, fingerprint of the "tl-key" level, key the geometry key; slot and attempt 0,
    /// stamped by the caller) or the rejection key.
    ///
    /// Deterministic: draws only from `random` (the draft, the walk length and one draw per walk step). Cost: as one
    /// candidate of ``compileBand(_:band:)``.
    static func candidate(_ shape: LabyrinthBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: LabyrinthRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(draft, shape: shape) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let recipe: LabyrinthRecipe
        switch started(fixed.recipe, walk: shape.walk, random: &random) {
        case .success(let found): recipe = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: TimeLockLabyrinthLevel
        do throws(TimeLockLabyrinthError) {
            level = try Self.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        guard let hidden = hiddenTimeline(recipe) else { return .failure(reject("invalidLevel")) }
        guard case .escaped = Run.physicalJudge(level, hidden.patterns) else { return .failure(reject("targetFails")) }
        if let refusal = precheck(level, target: hidden.patterns, moves: shape.moves) { return .failure(refusal) }
        let witness: LabyrinthWitness
        switch accept(level, target: hidden.patterns, moves: shape.moves, slack: shape.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else { return .failure(reject("untaught")) }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        let accepted: Accepted = Accepted(recipe: recipe, witness: witness, repairs: fixed.rounds, slot: 0, attempt: 0,
                                          kinds: fixed.kinds)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: fingerprint,
                                            key: key))
    }

    /// The entries of `band` in final order: global indices, ids tl-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety. The witness found on the "tl-key" level is the
    /// witness of the final level: the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: LabyrinthCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(LabyrinthCurriculumError) -> [LabyrinthCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [LabyrinthCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * Manifest.perBand + position
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     authored: position < Manifest.authoredPerBand, varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`.
    /// - Throws: ``LabyrinthCurriculumError/recipe(index:reason:)`` when the final level is refused (its reason code)
    ///   or the witness has no contrast ("noContrast"; never for an accepted witness);
    ///   ``LabyrinthCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func entry(_ manifest: LabyrinthCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      authored: Bool, varieties: [LevelVariety]) throws(LabyrinthCurriculumError)
        -> LabyrinthCurriculumEntry {
        let recipe: LabyrinthRecipe = accepted.recipe
        let witness: LabyrinthWitness = accepted.witness
        let level: TimeLockLabyrinthLevel
        do throws(TimeLockLabyrinthError) {
            level = try Self.level(from: recipe,
                                   id: CurriculumText.levelID(prefix: TimeLockLabyrinthCurriculum.idPrefix,
                                                              index: index),
                                   budget: witness.moveCount + recipe.slack)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard let contrast = witness.contrast else { throw .recipe(index: index, reason: "noContrast") }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = TimeLockLabyrinthCurriculum.world(of: index)
        return LabyrinthCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: authored, level: level, target: witness.target, moves: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: contrast, idea: recipe.idea, note: recipe.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    static func varieties(_ manifest: LabyrinthCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }

    /// `level` with another budget (nil when the budget is refused); the `certifiedImpossible` flag is kept.
    static func rebudgeted(_ level: TimeLockLabyrinthLevel, budget: Int) -> TimeLockLabyrinthLevel? {
        do throws(TimeLockLabyrinthError) {
            return try TimeLockLabyrinthLevel(
                version: level.version, id: level.id, columns: level.columns, rows: level.rows, route: level.route,
                gateIndices: level.gateIndices, gatePatterns: level.gatePatterns, loop: level.loop,
                locked: level.locked, sentinelPivots: level.sentinelPivots, sentinelAxes: level.sentinelAxes,
                sentinelAmplitudes: level.sentinelAmplitudes, sentinelOffsets: level.sentinelOffsets,
                sentinelDirections: level.sentinelDirections, hold: level.hold, horizon: level.horizon,
                budget: budget, certifiedImpossible: level.certifiedImpossible)
        } catch {
            return nil
        }
    }

    /// The variety specification of the curriculum: scope "r03-g20", palettes brass, verdigris, ember, nocturne and
    /// aurora; doorGlow 0.8 … 1.2 (door emission), trailOpacity 0.85 … 1.15 (traveler trail transparency), sweepPace
    /// 0.9 … 1.1 (sentinel sweep animation pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g20", palettes: ["brass", "verdigris", "ember", "nocturne", "aurora"],
                                   ranges: [VarietyRange(name: "doorGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "trailOpacity", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "sweepPace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
