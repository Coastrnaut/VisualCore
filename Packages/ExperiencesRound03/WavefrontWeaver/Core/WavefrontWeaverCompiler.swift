// WavefrontWeaverCompiler — feature R03-G18-03 T-R03G1803-005, 012 and 017 (agent A) (spec clarifications Q1 … Q9, the
// clarify session of 2026-12-25 (the nine draw-order details of Q2, the decoder), §Ideas; research D2 … D9; contract
// specs/r03-g18-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Wavefront Weaver
// curriculum: the exact level of a recipe, the constructive seeded generator that drafts a hidden placement and a
// contour of its own nodes, the node helper the draft reads before any level exists, the pair-swap twin test through
// the shared `CurriculumIdeas.firstTwin`, the first listed move and the probe level, the probe from the hidden
// placement, the node-separating repair through the shared `CurriculumRepair.repaired`, the walked start through the
// shared `PuzzleWalk.walk` and `PuzzleReplay.replayed`, the acceptance checks through the shared
// `CurriculumAcceptance.accept`, the geometry key over every lattice symmetry (the shared `LatticeSymmetry`), the
// ideas a level uses and the deterministic compilation of a manifest (one band of it, or one generated slot of a band)
// through the shared `CurriculumBandAssembly` and `CurriculumBandFiller.fillOne`. Modelled on Photon Orchard's compiler
// (R03-G17-03); every game-free step is the shared VisualCore one, never a copy. The hidden-placement draft and its
// phase rule, the pair-swap settings, the node-separating repair, the ideas and the key images are game rules and stay
// here.
//
// Generation: spec clarify Q2 steps 1 … 5 with the clarify session's details 1 … 3 are the single source of the draw
// order (lattice, wavelength and roles; the hidden source cells; the rocks; the contour with the phases; the forbidden
// cells). Every draw is `SeededRandom.int(_:)` over an inclusive range, also for a range or list of one value; cells
// are listed x fastest, then y, then z. Guards the spec leaves implicit draw nothing: a source with no free cell, or no
// open cell for the first target, is `blocked`; a shape whose lists or ranges cannot be drawn (an empty list, a size
// that is not 3 positive sides, a wavelength below 1, an empty pattern, a negative count) is `invalidLevel`. The draft
// has start = target, the shape's slack, no idea and no note. `generate` adds the twin test (step 6), which draws
// nothing.
//
// Probe and repair (Q2 step 7, clarify details 4, 6 and 7): the probe start is the hidden placement after its first
// listed move, found from the recipe in `WavefrontWeaverField.moves` order (none: "frozen"); the probe level is the
// recipe's level ("ww-key", budget 60) at the probe start ("invalidLevel" when refused); the probe solves it from the
// hidden placement. The repair appends one separating target or forbidden cell per round, at most ``maxRepairs``.
//
// Candidate (Q2 steps 6 … 9, Q4): generate; the repair loop; the walk length `int(walk)` and the walk over the probe
// level from the hidden placement ("walk"); the level at the walked start ("invalidLevel"); acceptance (`physicalJudge`
// of the hidden placement "targetFails", then `WavefrontWeaverSolver.solve` within the 4,000,000 work budget, a thrown
// `WeaveSolverError` "invalidLevel", `stranded` "stranded", then the shared verdict with largest budget 60 and the
// replay `WavefrontWeaverReplay.verify` on the level rebuilt with budget moves + slack, the flag kept, a refused
// rebuild "unverified"); the idea gate ("untaught"); the geometry key or the "ww-key" fingerprint already seen
// ("duplicate"). Rejection keys, in the order they can arise: blocked, twin, frozen, invalidLevel, uncertified,
// targetFails, unsolvable, undecided, ambiguous, walk, invalidLevel, targetFails, invalidLevel, stranded, trivial,
// unsolvable, undecided, uncertified, ambiguous, targetFails, outOfBand, overBudget, noContrast, unverified, untaught,
// duplicate.
//
// Geometry key (Q5; research D8): `CanonicalJSON.leastFingerprint` over one image of the recipe at its hidden placement
// per element of `LatticeSymmetry.symmetries(of:)` (8, 16 or 48): {"forbidden": rows [x, y, z], "rocks": rows [x, y,
// z], "size": [sx, sy, sz], "sources": rows [x, y, z, phase, anchored 0 or 1, locked 0 or 1], "targets": rows [x, y,
// z], "wavelength": λ}, each row list sorted ascending; phases, roles and λ are not mapped. The start, budget, slack,
// id, idea and note are not keyed.
//
// Ideas (spec §Ideas): `tune` a witness turn; `slide` a witness move; `rock` a rock; `detour` a source whose witness
// steps ("move" rows only) exceed the taxicab distance from its start cell to its hidden cell; `shadow` a forbidden
// cell; `duet` 2 or more sources that are not beacons; `depth` 2 or more layers; `beacon` a beacon; `trio` 3 or more
// sources; `stride` λ below 12. Introduced (band indices 0 … 4): `tune`, `slide`; `rock`, `detour`; `shadow`, `duet`;
// `depth`, `beacon`; `trio`, `stride`.
//
// Compilation (Q5; research D9): per band `CurriculumBandAssembly.assemble` with the 2 authored recipes first in
// written order (the twin test "twin", the repair loop with 0 rounds (its probe's reasons, "ambiguous"), the "ww-key"
// level at budget 60 (its reason code), acceptance with moves 1 … 12 and the recipe's own slack, the idea check against
// its band, the seen check; refused with `recipe(index:reason:)`; never against the band shape), then the 18 generated
// levels of the shared filler sorted by (moves, fingerprint of the "ww-key" level). The filler calls the candidate
// closure for positions in ascending order and attempts in ascending order, ending a position at its first accepted
// attempt, so the closure counts both and stamps every accepted candidate with its slot (filler position 2 … 19) and
// attempt (0-based). An authored entry's slot is its position 0 or 1, its attempt 0. Ids ww-001 … ww-100
// (`CurriculumText.levelID`); final budget moves + slack; world index / 10 + 1 and tier equal to the world; palette and
// variety from `LevelVarietyPlanner.planCurriculum` over all levels of the manifest (scope "r03-g18"); `compile` joins
// the bands through `CurriculumBandAssembly.joinBands` with the geometry key and the position (band, index). Integers
// only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Wavefront Weaver level compiler (see the file header for the rules). A namespace without state: every member
/// is pure and deterministic; the costs are given per member.
public enum WavefrontWeaverCompiler {
    typealias Level = WavefrontWeaverLevel
    typealias Field = WavefrontWeaverField
    typealias Manifest = WeaveCurriculumManifest

    /// The solver work budget per acceptance solve and per probe solve: 4,000,000 work units
    /// (`WavefrontWeaverSolver.defaultBudget`). Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = WavefrontWeaverSolver.defaultBudget

    /// The most repair rounds (added targets or forbidden cells) per generated candidate: 8.
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The id of the probe, solve and key levels: "ww-key" (``WeaveCurriculumManifest/keyID``).
    static let keyID: String = Manifest.keyID
    /// The id prefix of catalog levels.
    static let idPrefix: String = "ww"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget;
    /// ``WeaveCurriculumManifest/keyBudget``).
    static let solveBudget: Int = Manifest.keyBudget
    /// The move range authored recipes are checked against: 1 … 12 (``WeaveCurriculumManifest/moveBounds``).
    static let authoredMoves: ClosedRange<Int> = Manifest.moveBounds
    /// The phase steps of a turn: 12.
    static let ring: Int = WavefrontWeaverLevel.steps
    /// The arrival of a distance or index that overflows: 6, never a node (the field's rule).
    static let overflowArrival: Int = 6
    /// The fewest non-beacon sources that make a level `duet`: 2.
    static let duetSources: Int = 2
    /// The fewest sources that make a level `trio`: 3.
    static let trioSources: Int = 3

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its size, wavelength, anchored and locked sources, rocks,
    /// targets and forbidden cells as given and its sources at the recipe's start (cells and phases). The hidden
    /// placement is not read (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation (O(cells²), at most
    /// 36 listed cells) and one judgement of the start (at most 16 marked cells of 4 sources).
    /// - Throws: the first ``WavefrontWeaverError`` of the level initializer (`startSolved` when the start weaves).
    public static func level(from recipe: WeaveRecipe, id: String,
                             budget: Int) throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        try build(recipe, state: recipe.start, id: id, budget: budget)
    }

    /// The level of `recipe` whose sources stand at `state` (instead of the recipe's start), with `id` and `budget`:
    /// the probe level and the walked start build through it.
    static func build(_ recipe: WeaveRecipe, state: WeaveState, id: String,
                      budget: Int) throws(WavefrontWeaverError) -> WavefrontWeaverLevel {
        var sourceCells: [[Int]] = []
        for position in state.positions { sourceCells.append(stored(position)) }
        return try WavefrontWeaverLevel(id: id, size: recipe.size, wavelength: recipe.wavelength,
                                        sourceCells: sourceCells, sourcePhases: state.phases,
                                        anchored: recipe.anchored, locked: recipe.locked,
                                        rockCells: recipe.rockCells, targetCells: recipe.targetCells,
                                        forbiddenCells: recipe.forbiddenCells, budget: budget)
    }

    /// `recipe` with other targets, forbidden cells and/or another start; everything else kept.
    static func copy(_ recipe: WeaveRecipe, targetCells: [[Int]]? = nil, forbiddenCells: [[Int]]? = nil,
                     start: WeaveState? = nil) -> WeaveRecipe {
        WeaveRecipe(size: recipe.size, wavelength: recipe.wavelength, anchored: recipe.anchored, locked: recipe.locked,
                    rockCells: recipe.rockCells, targetCells: targetCells ?? recipe.targetCells,
                    forbiddenCells: forbiddenCells ?? recipe.forbiddenCells, target: recipe.target,
                    start: start ?? recipe.start, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// The recipe of a catalog entry: the level's lists, the entry's target, the start = the level's start state, the
    /// slack budget − moves, its idea and note. Its geometry key and "ww-key" level are those the compilation saw.
    static func recipe(of entry: WeaveCurriculumEntry) -> WeaveRecipe {
        let level: WavefrontWeaverLevel = entry.level
        return WeaveRecipe(size: level.size, wavelength: level.wavelength, anchored: level.anchored,
                           locked: level.locked, rockCells: level.rockCells, targetCells: level.targetCells,
                           forbiddenCells: level.forbiddenCells, target: entry.target, start: level.startState,
                           slack: level.budget - entry.moveCount, idea: entry.idea, note: entry.note)
    }

    // MARK: Cells, states and nodes

    /// Whether `recipe` has the shape every walk needs: 3 positive sides, a wavelength of at least 1, at least one
    /// source, one cell and one phase per source in the hidden placement, and anchored and locked indices naming
    /// sources.
    static func isWellFormed(_ recipe: WeaveRecipe) -> Bool {
        guard recipe.size.count == 3, recipe.size[0] >= 1, recipe.size[1] >= 1, recipe.size[2] >= 1 else {
            return false
        }
        let count: Int = recipe.target.positions.count
        guard recipe.wavelength >= 1, count >= 1, recipe.target.phases.count == count else { return false }
        for source in recipe.anchored where source < 0 || source >= count { return false }
        for source in recipe.locked where source < 0 || source >= count { return false }
        return true
    }

    /// The box of a stored size: (sx, sy, sz), or (0, 0, 0) (an empty box) for a list of another length.
    static func boxOf(_ size: [Int]) -> GridPoint {
        guard size.count == 3 else { return GridPoint(x: 0, y: 0, z: 0) }
        return GridPoint(x: size[0], y: size[1], z: size[2])
    }

    /// The cells of the box `size` in draw order: x fastest, then y, then z (index x + sx · (y + sy · z)); none for a
    /// box with a side below 1.
    static func cells(of size: GridPoint) -> [GridPoint] {
        var result: [GridPoint] = []
        guard size.x > 0, size.y > 0, size.z > 0 else { return result }
        for z in 0..<size.z {
            for y in 0..<size.y {
                for x in 0..<size.x { result.append(GridPoint(x: x, y: y, z: z)) }
            }
        }
        return result
    }

    /// The index x + sx · (y + sy · z) of `cell` in the box `size`; nil outside it.
    static func cellIndex(_ cell: GridPoint, in size: GridPoint) -> Int? {
        guard cell.isInside(size: size) else { return nil }
        return cell.x + size.x * (cell.y + size.y * cell.z)
    }

    /// The stored form [x, y, z] of a point.
    static func stored(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    /// The point of a stored cell [x, y, z]; nil for a list of another length.
    static func point(_ cell: [Int]) -> GridPoint? {
        guard cell.count == 3 else { return nil }
        return GridPoint(x: cell[0], y: cell[1], z: cell[2])
    }

    /// The points of the stored cells `list` (cells of another length left out).
    static func points(_ list: [[Int]]) -> Set<GridPoint> {
        var result: Set<GridPoint> = []
        for cell in list {
            if let found = point(cell) { result.insert(found) }
        }
        return result
    }

    /// The node cells of `state` in the box `size` at wavelength `wavelength` (research D2): every cell of
    /// ``cells(of:)``, rocks included, whose arrival from every source is 0, the arrival computed as the field's
    /// `readCell` does it (`GridPoint.manhattanDistance(to:)`, `CyclicProfile.travelIndex(waveNumber:distance:offset:)`
    /// with the wave number 12 / λ and the phase wrapped onto 0 … 11, then `RingTurns.wrapped(_:count: 12)`; an
    /// overflow arrives at 6, never a node). Equal to `WavefrontWeaverField.readout(level, state).nodes` for every
    /// level of that size and wavelength (the readout reads the given state, never the level's start). Pairs are formed
    /// up to the shorter of the state's two lists.
    ///
    /// Deterministic. Cost: O(cells · sources), at most 64 · 4 arrivals.
    static func nodes(_ size: GridPoint, wavelength: Int, state: WeaveState) -> [GridPoint] {
        let waveNumber: Int = wavelength > 0 ? ring / wavelength : 0
        let count: Int = min(state.positions.count, state.phases.count)
        var result: [GridPoint] = []
        for cell in cells(of: size) {
            var node: Bool = true
            for source in 0..<count {
                var arrival: Int = overflowArrival
                let phase: Int = RingTurns.wrapped(state.phases[source], count: ring)
                if let distance = state.positions[source].manhattanDistance(to: cell),
                   let index = CyclicProfile.travelIndex(waveNumber: waveNumber, distance: distance, offset: phase) {
                    arrival = RingTurns.wrapped(index, count: ring)
                }
                if arrival != 0 {
                    node = false
                    break
                }
            }
            if node { result.append(cell) }
        }
        return result
    }

    /// The domain vector of the hidden placement of `recipe` (the probe's goal): per source in order its cell index if
    /// movable, then its phase if tunable (`WavefrontWeaverField.domainSizes` order). Nil when the recipe is not well
    /// formed or a value lies outside its domain.
    static func goal(_ recipe: WeaveRecipe) -> [Int]? {
        guard isWellFormed(recipe) else { return nil }
        let box: GridPoint = boxOf(recipe.size)
        var result: [Int] = []
        for source in 0..<recipe.target.positions.count {
            if !recipe.anchored.contains(source) {
                guard let index = cellIndex(recipe.target.positions[source], in: box) else { return nil }
                result.append(index)
            }
            if !recipe.locked.contains(source) {
                let phase: Int = recipe.target.phases[source]
                guard phase >= 0, phase < ring else { return nil }
                result.append(phase)
            }
        }
        return result
    }

    /// The state of the domain vector `values` over the hidden placement of `recipe`: each movable source at the cell
    /// of its index, each tunable source at its phase, the rest as hidden. Nil on a count mismatch, a value outside its
    /// domain or a recipe that is not well formed.
    static func state(_ recipe: WeaveRecipe, values: [Int]) -> WeaveState? {
        guard isWellFormed(recipe) else { return nil }
        let all: [GridPoint] = cells(of: boxOf(recipe.size))
        var positions: [GridPoint] = recipe.target.positions
        var phases: [Int] = recipe.target.phases
        var slot: Int = 0
        for source in 0..<positions.count {
            if !recipe.anchored.contains(source) {
                guard slot < values.count, values[slot] >= 0, values[slot] < all.count else { return nil }
                positions[source] = all[values[slot]]
                slot += 1
            }
            if !recipe.locked.contains(source) {
                guard slot < values.count, values[slot] >= 0, values[slot] < ring else { return nil }
                phases[source] = values[slot]
                slot += 1
            }
        }
        guard slot == values.count else { return nil }
        return WeaveState(positions: positions, phases: phases)
    }

    /// Whether `state` is a full state of `recipe`: one position and one phase per source, every position inside the
    /// box and every phase 0 … 11.
    static func isFullState(_ recipe: WeaveRecipe, _ state: WeaveState) -> Bool {
        let count: Int = recipe.target.positions.count
        guard state.positions.count == count, state.phases.count == count else { return false }
        let box: GridPoint = boxOf(recipe.size)
        for position in state.positions where !position.isInside(size: box) { return false }
        for phase in state.phases where phase < 0 || phase >= ring { return false }
        return true
    }

    // MARK: Generation

    /// A random draft within `shape` (spec clarify Q2 steps 1 … 5 and details 1 … 3; see the file header), drawing only
    /// from `random`: the recipe (start = target, the shape's slack, no idea, no note) or the first rejection
    /// ("blocked"; "invalidLevel" only for a shape whose lists or ranges cannot be drawn).
    ///
    /// Every hidden phase is the residue (−(12 / λ) · d(s, t₀)) mod 12, so the first target t₀ is a node; every further
    /// target is a node of the hidden placement and every forbidden cell is not; no source, target or forbidden cell
    /// lies on a rock. Deterministic: the same shape and generator state give the same result and leave the same state.
    /// Cost: O(cells) per placement plus one node list (O(cells · sources)).
    static func draft(_ shape: WeaveBandShape, random: inout SeededRandom) -> Result<WeaveRecipe, CurriculumRejection> {
        guard !shape.sizes.isEmpty, !shape.wavelengths.isEmpty, !shape.patterns.isEmpty,
              shape.rocks.lowerBound >= 0, shape.forbidden.lowerBound >= 0 else {
            return .failure(reject("invalidLevel"))
        }
        // (1) Lattice, wave and roles.
        let drawnSize: [Int] = shape.sizes[random.int(0...(shape.sizes.count - 1))]
        let wavelength: Int = shape.wavelengths[random.int(0...(shape.wavelengths.count - 1))]
        let pattern: [WeaveRole] = shape.patterns[random.int(0...(shape.patterns.count - 1))]
        guard drawnSize.count == 3, drawnSize[0] >= 1, drawnSize[1] >= 1, drawnSize[2] >= 1, wavelength >= 1,
              !pattern.isEmpty else {
            return .failure(reject("invalidLevel"))
        }
        let box: GridPoint = boxOf(drawnSize)
        let all: [GridPoint] = cells(of: box)
        // (2) The hidden source cells.
        var sources: [GridPoint] = []
        for _ in 0..<pattern.count {
            var vacant: [GridPoint] = []
            for cell in all where !sources.contains(cell) { vacant.append(cell) }
            guard !vacant.isEmpty else { return .failure(reject("blocked")) }
            sources.append(vacant[random.int(0...(vacant.count - 1))])
        }
        // (3) Rocks.
        var rocks: [GridPoint] = []
        let rockCount: Int = random.int(shape.rocks)
        for _ in 0..<rockCount {
            var vacant: [GridPoint] = []
            for cell in all where !sources.contains(cell) && !rocks.contains(cell) { vacant.append(cell) }
            guard !vacant.isEmpty else { return .failure(reject("blocked")) }
            rocks.append(vacant[random.int(0...(vacant.count - 1))])
        }
        // (4) Contour: the first target, the phases, the further targets.
        var open: [GridPoint] = []
        for cell in all where !rocks.contains(cell) { open.append(cell) }
        guard !open.isEmpty else { return .failure(reject("blocked")) }
        let first: GridPoint = open[random.int(0...(open.count - 1))]
        let waveNumber: Int = ring / wavelength
        var phases: [Int] = []
        for source in sources {
            let distance: Int = source.manhattanDistance(to: first) ?? 0
            phases.append(RingTurns.wrapped(-waveNumber * distance, count: ring))
        }
        let hidden: WeaveState = WeaveState(positions: sources, phases: phases)
        let nodeList: [GridPoint] = nodes(box, wavelength: wavelength, state: hidden)
        var targets: [GridPoint] = [first]
        let wanted: Int = random.int(shape.targets)
        while targets.count < wanted {
            var options: [GridPoint] = []
            for cell in nodeList where !rocks.contains(cell) && !targets.contains(cell) { options.append(cell) }
            if options.isEmpty { break }
            targets.append(options[random.int(0...(options.count - 1))])
        }
        // (5) Forbidden cells.
        let nodeSet: Set<GridPoint> = Set(nodeList)
        var forbidden: [GridPoint] = []
        let forbiddenCount: Int = random.int(shape.forbidden)
        for _ in 0..<forbiddenCount {
            var options: [GridPoint] = []
            for cell in all where !nodeSet.contains(cell) && !rocks.contains(cell) && !forbidden.contains(cell) {
                options.append(cell)
            }
            if options.isEmpty { break }
            forbidden.append(options[random.int(0...(options.count - 1))])
        }
        var anchored: [Int] = []
        var locked: [Int] = []
        for source in 0..<pattern.count {
            if pattern[source].isAnchored { anchored.append(source) }
            if pattern[source].isLocked { locked.append(source) }
        }
        var rockCells: [[Int]] = []
        for rock in rocks { rockCells.append(stored(rock)) }
        var targetCells: [[Int]] = []
        for target in targets { targetCells.append(stored(target)) }
        var forbiddenCells: [[Int]] = []
        for cell in forbidden { forbiddenCells.append(stored(cell)) }
        return .success(WeaveRecipe(size: drawnSize, wavelength: wavelength, anchored: anchored, locked: locked,
                                    rockCells: rockCells, targetCells: targetCells, forbiddenCells: forbiddenCells,
                                    target: hidden, start: hidden, slack: shape.slack, idea: nil, note: nil))
    }

    /// A random recipe within `shape` (spec clarify Q2 steps 1 … 6; see the file header), drawing only from `random`
    /// in the fixed order of the spec: the draft (start = target, the shape's slack, no idea and no note), or the first
    /// rejection ("blocked", then "twin" when a legal pair swap shows the same nodes; "invalidLevel" for a shape whose
    /// lists or ranges cannot be drawn). The twin test draws nothing.
    ///
    /// Range: any shape. Deterministic: the same shape and generator state give the same result and leave the same
    /// state. Cost: the draft (O(cells) per placement) and the twin test (at most 6 pair swaps of 4 sources, one node
    /// list each, O(cells · sources)).
    public static func generate(_ shape: WeaveBandShape,
                                random: inout SeededRandom) -> Result<WeaveRecipe, CurriculumRejection> {
        let recipe: WeaveRecipe
        switch draft(shape, random: &random) {
        case .success(let found): recipe = found
        case .failure(let rejection): return .failure(rejection)
        }
        if twin(recipe) != nil { return .failure(reject("twin")) }
        return .success(recipe)
    }

    // MARK: Twin test

    /// The legal pair swaps of the hidden placement of `recipe` (research D3): for pairs (i, j), i < j, in
    /// lexicographic order, both movable and both tunable or of equal phase, the hidden placement with i and j
    /// exchanging cell and phase. None for a recipe that is not well formed.
    static func pairSwaps(_ recipe: WeaveRecipe) -> [WeaveState] {
        guard isWellFormed(recipe) else { return [] }
        let count: Int = recipe.target.positions.count
        var result: [WeaveState] = []
        for first in 0..<count {
            for second in (first + 1)..<count {
                guard !recipe.anchored.contains(first), !recipe.anchored.contains(second) else { continue }
                let bothTunable: Bool = !recipe.locked.contains(first) && !recipe.locked.contains(second)
                guard bothTunable || recipe.target.phases[first] == recipe.target.phases[second] else { continue }
                var positions: [GridPoint] = recipe.target.positions
                var phases: [Int] = recipe.target.phases
                positions.swapAt(first, second)
                phases.swapAt(first, second)
                result.append(WeaveState(positions: positions, phases: phases))
            }
        }
        return result
    }

    /// The first legal pair swap of the hidden placement of `recipe` that shows the same nodes over the whole lattice
    /// (spec clarify Q2 step 6; research D3): `CurriculumIdeas.firstTwin` over ``pairSwaps(_:)`` with the target the
    /// hidden placement and the key its node list over every cell, rocks included. Any legal relabeling of the sources
    /// contains such a swap, so a nil answer holds for every permutation. Nil when the recipe is malformed (no source,
    /// lists of unequal length, a side below 1, an index naming no source) or has no twin.
    ///
    /// Range: any recipe. Deterministic (no random source). Cost: at most 7 node lists (the target and 6 swaps of 4
    /// sources), each O(cells · sources).
    public static func twin(_ recipe: WeaveRecipe) -> WeaveState? {
        guard isWellFormed(recipe) else { return nil }
        let box: GridPoint = boxOf(recipe.size)
        let wavelength: Int = recipe.wavelength
        return CurriculumIdeas.firstTwin(pairSwaps(recipe), target: recipe.target,
                                         key: { (state: WeaveState) -> [GridPoint] in
                                             Self.nodes(box, wavelength: wavelength, state: state)
                                         })
    }

    // MARK: Probe

    /// The first listed move of the hidden placement of `recipe` (clarify detail 4), found draw-free in the order of
    /// `WavefrontWeaverField.moves`: the first source in order that has a move; if it is movable, its first
    /// `LatticeAxis` step into a cell inside the lattice holding no rock and no source, else, if it is tunable, its
    /// turn +1. Nil when every variable is boxed in ("frozen") or the recipe is not well formed.
    static func firstMove(_ recipe: WeaveRecipe) -> WeaveMove? {
        guard isWellFormed(recipe) else { return nil }
        let box: GridPoint = boxOf(recipe.size)
        let rocks: Set<GridPoint> = points(recipe.rockCells)
        let positions: [GridPoint] = recipe.target.positions
        for source in 0..<positions.count {
            if !recipe.anchored.contains(source) {
                for axis in LatticeAxis.allCases {
                    guard let next = positions[source].stepped(along: axis), next.isInside(size: box),
                          !rocks.contains(next), !positions.contains(next) else { continue }
                    return .move(source: source, axis: axis)
                }
            }
            if !recipe.locked.contains(source), let turn = DialTurn(control: source, direction: 1) {
                return .turn(turn)
            }
        }
        return nil
    }

    /// The probe start of `recipe`: its hidden placement after ``firstMove(_:)`` (a step along the axis, or the phase
    /// turned by +1 and wrapped onto 0 … 11); nil when there is no first move.
    static func probeStart(_ recipe: WeaveRecipe) -> WeaveState? {
        guard let move = firstMove(recipe) else { return nil }
        var positions: [GridPoint] = recipe.target.positions
        var phases: [Int] = recipe.target.phases
        switch move {
        case .move(let source, let axis):
            guard let next = positions[source].stepped(along: axis) else { return nil }
            positions[source] = next
        case .turn(let turn):
            phases[turn.control] = RingTurns.wrapped(phases[turn.control] + turn.direction, count: ring)
        }
        return WeaveState(positions: positions, phases: phases)
    }

    /// The probe level of `recipe`: its "ww-key" level at budget 60 built at the probe start (``probeStart(_:)``);
    /// "frozen" when there is no first move, "invalidLevel" when the level is refused. Its `moves` never read its
    /// start, so its moves at the hidden placement are those of the recipe.
    static func probeLevel(_ recipe: WeaveRecipe) -> Result<WavefrontWeaverLevel, CurriculumRejection> {
        guard let start = probeStart(recipe) else { return .failure(reject("frozen")) }
        do throws(WavefrontWeaverError) {
            return .success(try build(recipe, state: start, id: keyID, budget: solveBudget))
        } catch {
            return .failure(reject("invalidLevel"))
        }
    }

    /// One repair round's probe (spec clarify Q2 step 7; research D4): the probe level (``probeLevel(_:)``: "frozen",
    /// "invalidLevel"), then `WavefrontWeaverSolver.solve(probeLevel, start: hidden placement)` within ``workBudget``
    /// (a thrown error "invalidLevel"): `trivial` with a certificate and one solution `settled`; `trivial` with more
    /// `ambiguous(goal: the hidden placement's domain vector, solutions: the certificate's solutions)`; `trivial`
    /// without a certificate "uncertified"; `solved` "targetFails"; `unsolvable` or `stranded` "unsolvable";
    /// `undecided` "undecided".
    ///
    /// Deterministic. Cost: one level validation and one solve (one placement enumeration, at most 6,912 placements
    /// for the standard shapes).
    static func probe(_ recipe: WeaveRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        let level: WavefrontWeaverLevel
        switch probeLevel(recipe) {
        case .success(let found): level = found
        case .failure(let rejection): return .failure(rejection)
        }
        let result: WeaveSolverResult
        do throws(WeaveSolverError) {
            result = try WavefrontWeaverSolver.solve(level, start: recipe.target, budget: workBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        switch result {
        case .trivial(let witness):
            guard let certificate = witness.certificate else { return .failure(reject("uncertified")) }
            if witness.solutionCount == 1 { return .success(.settled) }
            guard let center = goal(recipe) else { return .failure(reject("invalidLevel")) }
            return .success(.ambiguous(goal: center, solutions: certificate.solutions))
        case .solved:
            return .failure(reject("targetFails"))
        case .unsolvable, .stranded:
            return .failure(reject("unsolvable"))
        case .undecided:
            return .failure(reject("undecided"))
        }
    }

    // MARK: Repair

    /// `recipe` with one cell added so that `competitor` no longer weaves while the hidden placement still does
    /// (research D5; spec clarify Q2 step 7 and detail 6): while the targets are fewer than `mostTargets`, the first
    /// cell (index order) that is a node of the hidden placement, holds no rock, is no target and is no node of the
    /// competitor, appended to the targets; otherwise, while the forbidden cells are fewer than `mostForbidden`, the
    /// first cell that is a node of the competitor, no node of the hidden placement, holds no rock and is not
    /// forbidden, appended to the forbidden cells. Nil when the competitor is not a full state of the recipe (one cell
    /// inside the lattice and one phase 0 … 11 per source) or equals the hidden placement, or when no such cell exists
    /// within the limits (two placements with one node set, counterexample 2). Everything else is kept.
    ///
    /// Range: any recipe and state; the limits any `Int` (at most 8 for a checked shape). Deterministic (no random
    /// source). Cost: two node lists (O(cells · sources)) and one scan of the cells.
    public static func repair(_ recipe: WeaveRecipe, competitor: WeaveState, mostTargets: Int,
                              mostForbidden: Int) -> WeaveRecipe? {
        guard isWellFormed(recipe), isFullState(recipe, competitor), competitor != recipe.target else { return nil }
        let box: GridPoint = boxOf(recipe.size)
        let all: [GridPoint] = cells(of: box)
        let hidden: Set<GridPoint> = Set(nodes(box, wavelength: recipe.wavelength, state: recipe.target))
        let rival: Set<GridPoint> = Set(nodes(box, wavelength: recipe.wavelength, state: competitor))
        let rocks: Set<GridPoint> = points(recipe.rockCells)
        if recipe.targetCells.count < mostTargets {
            let targets: Set<GridPoint> = points(recipe.targetCells)
            for cell in all where hidden.contains(cell) && !rocks.contains(cell) && !targets.contains(cell)
                && !rival.contains(cell) {
                var list: [[Int]] = recipe.targetCells
                list.append(stored(cell))
                return copy(recipe, targetCells: list)
            }
        }
        if recipe.forbiddenCells.count < mostForbidden {
            let forbidden: Set<GridPoint> = points(recipe.forbiddenCells)
            for cell in all where rival.contains(cell) && !hidden.contains(cell) && !rocks.contains(cell)
                && !forbidden.contains(cell) {
                var list: [[Int]] = recipe.forbiddenCells
                list.append(stored(cell))
                return copy(recipe, forbiddenCells: list)
            }
        }
        return nil
    }

    /// A recipe after the repair loop and the number of rounds it took.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: WeaveRecipe
        /// The repair rounds made, 0 … the loop's limit.
        let rounds: Int
    }

    /// `recipe` after the repair rounds (see the file header) through the shared `CurriculumRepair.repaired` with
    /// `maxRounds` rounds (default ``maxRepairs``), the probe ``probe(_:)`` and
    /// ``repair(_:competitor:mostTargets:mostForbidden:)`` with the given limits, the competitor's domain vector read
    /// back with `WavefrontWeaverField.state(probeLevel, values:)`; and the rounds made.
    ///
    /// Deterministic (no random source). Cost: at most `maxRounds` + 1 probes (each one level validation and one solve)
    /// and `maxRounds` repairs.
    static func repaired(_ recipe: WeaveRecipe, mostTargets: Int, mostForbidden: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        let settled: Result<WeaveRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: WeaveRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: WeaveRecipe, competitor: [Int]) -> WeaveRecipe? in
                guard case .success(let level) = Self.probeLevel(current),
                      let rival = Field.state(level, values: competitor),
                      let fixed = Self.repair(current, competitor: rival, mostTargets: mostTargets,
                                              mostForbidden: mostForbidden) else {
                    return nil
                }
                rounds += 1
                return fixed
            })
        switch settled {
        case .success(let found): return .success(Repaired(recipe: found, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    // MARK: Start

    /// `recipe` with its start walked from the hidden placement (research D6; clarify detail 5): the walk length
    /// `int(walk)`, then `PuzzleWalk.walk` over `WavefrontWeaverPuzzle(level: probeLevel)` from the hidden placement
    /// (one `int` draw per step over the listed moves whose state is not the one before the last move; nil "walk"),
    /// then `PuzzleReplay.replayed` from the hidden placement (nil "walk", unreachable). The probe level's rejection
    /// ("frozen", "invalidLevel") is returned after the length draw.
    ///
    /// Deterministic: 1 + steps `int` draws at most. Cost: one level validation and O(steps · 32) move applications.
    static func started(_ recipe: WeaveRecipe, walk: ClosedRange<Int>,
                        random: inout SeededRandom) -> Result<WeaveRecipe, CurriculumRejection> {
        let steps: Int = random.int(walk)
        let level: WavefrontWeaverLevel
        switch probeLevel(recipe) {
        case .success(let found): level = found
        case .failure(let rejection): return .failure(rejection)
        }
        let puzzle: WavefrontWeaverPuzzle = WavefrontWeaverPuzzle(level: level)
        guard let moves = PuzzleWalk.walk(puzzle, from: recipe.target, steps: steps, random: &random) else {
            return .failure(reject("walk"))
        }
        guard let start = PuzzleReplay.replayed(puzzle, moves: moves, from: recipe.target) else {
            return .failure(reject("walk"))
        }
        return .success(copy(recipe, start: start))
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (spec clarify Q4; research D7; see the file header): the
    /// accepted witness, or the rejection with its key ("targetFails", "invalidLevel", "stranded", "trivial",
    /// "unsolvable", "undecided", "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified").
    /// The idea and duplicate checks need the band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any state (one `physicalJudge` does not weave is "targetFails", before any
    /// solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay: "unverified").
    /// Deterministic. Cost: one judgement, one solve from the level's start within ``workBudget`` (at most 6,912
    /// placements and the reachable states), one contrast, at most one level validation and one replay.
    public static func accept(_ level: WavefrontWeaverLevel, target: WeaveState, moves: ClosedRange<Int>,
                              slack: Int) -> Result<WeaveWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: WavefrontWeaverLevel, target: WeaveState, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<WeaveWitness, CurriculumRejection> {
        guard Field.physicalJudge(level, target) == .woven else { return .failure(reject("targetFails")) }
        let result: WeaveSolverResult
        do throws(WeaveSolverError) {
            result = try WavefrontWeaverSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: WeaveWitness?
        let kind: CurriculumSolveKind
        switch result {
        case .solved(let found):
            witness = found
            kind = .solved
        case .trivial:
            witness = nil
            kind = .trivial
        case .stranded:
            return .failure(reject("stranded"))
        case .unsolvable:
            witness = nil
            kind = .unsolvable
        case .undecided:
            witness = nil
            kind = .undecided
        }
        return CurriculumAcceptance.accept(
            witness, kind: kind,
            summary: { (found: WeaveWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: WeaveWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return WavefrontWeaverReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// One image of a recipe at its hidden placement for the geometry key: every list as rows, each sorted ascending.
    struct KeyImage: Encodable, Equatable, Sendable {
        /// Rows [x, y, z] of the forbidden cells.
        let forbidden: [[Int]]
        /// Rows [x, y, z] of the rocks.
        let rocks: [[Int]]
        /// The lattice sides [sx, sy, sz] as given (a kept symmetry maps the box onto itself).
        let size: [Int]
        /// Rows [x, y, z, phase, anchored 0 or 1, locked 0 or 1] of the hidden sources.
        let sources: [[Int]]
        /// Rows [x, y, z] of the targets.
        let targets: [[Int]]
        /// The wavelength λ, unmapped.
        let wavelength: Int
    }

    /// The geometry key of `recipe` (spec clarify Q5; research D8; see the file header): the least `CanonicalJSON`
    /// fingerprint over its images at the hidden placement under every lattice symmetry of its box. Recipes that differ
    /// only in a lattice symmetry applied to every cell, the order of the sources, rocks, targets or forbidden cells,
    /// the start, slack, idea or note share it; a changed cell, phase, role or wavelength changes it.
    ///
    /// Range: any recipe (a cell that is not 3 coordinates inside the box is keyed as [−1, −1, −1], a missing phase as
    /// 0). Deterministic (64 lowercase hex characters). Cost: at most 48 images (8 for three different sides, 16 for
    /// two equal sides), each O(objects log objects) to build plus one encoding and one SHA-256.
    public static func geometryKey(_ recipe: WeaveRecipe) -> String {
        let box: GridPoint = boxOf(recipe.size)
        var images: [KeyImage] = []
        for symmetry in LatticeSymmetry.symmetries(of: box) { images.append(keyImage(recipe, symmetry: symmetry)) }
        let identity: KeyImage = keyImage(recipe, symmetry: LatticeSymmetry.identity)
        return CanonicalJSON.leastFingerprint(images) ?? CanonicalJSON.fingerprint(identity)
    }

    /// The image of `recipe` at its hidden placement under `symmetry` (see the file header).
    static func keyImage(_ recipe: WeaveRecipe, symmetry: LatticeSymmetry) -> KeyImage {
        let box: GridPoint = boxOf(recipe.size)
        var sources: [[Int]] = []
        for source in 0..<recipe.target.positions.count {
            var row: [Int] = mappedPoint(recipe.target.positions[source], symmetry: symmetry, box: box)
            row.append(entry(recipe.target.phases, source))
            row.append(recipe.anchored.contains(source) ? 1 : 0)
            row.append(recipe.locked.contains(source) ? 1 : 0)
            sources.append(row)
        }
        var rocks: [[Int]] = []
        for cell in recipe.rockCells { rocks.append(mappedCell(cell, symmetry: symmetry, box: box)) }
        var targets: [[Int]] = []
        for cell in recipe.targetCells { targets.append(mappedCell(cell, symmetry: symmetry, box: box)) }
        var forbidden: [[Int]] = []
        for cell in recipe.forbiddenCells { forbidden.append(mappedCell(cell, symmetry: symmetry, box: box)) }
        return KeyImage(forbidden: sortedRows(forbidden), rocks: sortedRows(rocks), size: recipe.size,
                        sources: sortedRows(sources), targets: sortedRows(targets), wavelength: recipe.wavelength)
    }

    /// The image [x, y, z] of a point under `symmetry` in `box`; [−1, −1, −1] outside the box.
    static func mappedPoint(_ point: GridPoint, symmetry: LatticeSymmetry, box: GridPoint) -> [Int] {
        guard let image = symmetry.image(of: point, in: box) else { return [-1, -1, -1] }
        return stored(image)
    }

    /// The image [x, y, z] of a stored cell under `symmetry` in `box`; [−1, −1, −1] for a cell that is not 3
    /// coordinates inside the box.
    static func mappedCell(_ cell: [Int], symmetry: LatticeSymmetry, box: GridPoint) -> [Int] {
        guard let found = point(cell) else { return [-1, -1, -1] }
        return mappedPoint(found, symmetry: symmetry, box: box)
    }

    /// `rows` sorted ascending (`lexicographicallyPrecedes`).
    static func sortedRows(_ rows: [[Int]]) -> [[Int]] {
        rows.sorted { (left: [Int], right: [Int]) -> Bool in left.lexicographicallyPrecedes(right) }
    }

    /// `list[index]`, or 0 outside the list.
    static func entry(_ list: [Int], _ index: Int) -> Int {
        index >= 0 && index < list.count ? list[index] : 0
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "ww-key" level at budget 60 (left out when that level is refused).
    static func seenKeys(of entry: WeaveCurriculumEntry) -> [String] {
        let keyed: WeaveRecipe = Self.recipe(of: entry)
        var result: [String] = [geometryKey(keyed)]
        if let keyLevel = try? Self.level(from: keyed, id: keyID, budget: solveBudget) {
            result.append(keyLevel.fingerprint)
        }
        return result
    }

    // MARK: Ideas

    /// The ideas a level uses (spec §Ideas; see the file header): `tune` and `slide` from `witness`'s moves, `detour`
    /// from its "move" rows per source against the taxicab distance from the level's start cell to `witness.target`'s
    /// cell, and `rock`, `shadow`, `duet`, `depth`, `beacon`, `trio` and `stride` from the level.
    ///
    /// Range: any checked level and any witness (a source the target does not list is not counted for `detour`).
    /// Deterministic. Cost: O(moves · sources + sources · (anchored + locked)).
    public static func ideas(_ level: WavefrontWeaverLevel, witness: WeaveWitness) -> Set<WeaveIdea> {
        var result: Set<WeaveIdea> = []
        for move in witness.moves {
            switch move {
            case .turn: result.insert(.tune)
            case .move: result.insert(.slide)
            }
        }
        if !level.rockCells.isEmpty { result.insert(.rock) }
        let start: WeaveState = level.startState
        for source in 0..<min(start.positions.count, witness.target.positions.count) {
            var steps: Int = 0
            for move in witness.moves {
                if case .move(let mover, _) = move, mover == source { steps += 1 }
            }
            if let distance = start.positions[source].manhattanDistance(to: witness.target.positions[source]),
               steps > distance {
                result.insert(.detour)
            }
        }
        if !level.forbiddenCells.isEmpty { result.insert(.shadow) }
        var beacons: Int = 0
        for source in 0..<level.sourceCells.count where level.anchored.contains(source)
            && level.locked.contains(source) {
            beacons += 1
        }
        if level.sourceCells.count - beacons >= duetSources { result.insert(.duet) }
        if level.size.count == 3, level.size[2] >= 2 { result.insert(.depth) }
        if beacons > 0 { result.insert(.beacon) }
        if level.sourceCells.count >= trioSources { result.insert(.trio) }
        if level.wavelength < ring { result.insert(.stride) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec §Ideas): band 0 `tune`, `slide`; band 1 `rock`,
    /// `detour`; band 2 `shadow`, `duet`; band 3 `depth`, `beacon`; band 4 `trio`, `stride`. Deterministic. Cost: O(1).
    static func introduction(of idea: WeaveIdea) -> Int {
        switch idea {
        case .tune, .slide: 0
        case .rock, .detour: 1
        case .shadow, .duet: 2
        case .depth, .beacon: 3
        case .trio, .stride: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<WeaveIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: WeaveIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its settled recipe (with its walked start), witness, repair rounds, slot
    /// (filler position, or the authored position) and accepted attempt (0 for authored levels).
    struct Accepted: Sendable {
        /// The settled recipe with its start.
        let recipe: WeaveRecipe
        /// The acceptance witness (found on the "ww-key" level; the solver reads neither id nor budget).
        let witness: WeaveWitness
        /// The repair rounds made, 0 … 8.
        let repairs: Int
        /// The filler position 2 … 19, or the authored position 0 or 1.
        let slot: Int
        /// The accepted attempt, 0-based (0 for authored levels).
        let attempt: Int

        /// This value at another slot and attempt.
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(recipe: recipe, witness: witness, repairs: repairs, slot: slot, attempt: attempt)
        }
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest (no clock, no system random
    /// source, no file input). Cost: the sum of the band compilations plus one geometry key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``WeaveCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: WeaveCurriculumManifest)
        throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum {
        try compile(manifest, onBand: { (_: Int, _: [String: Int]) -> Void in })
    }

    /// ``compile(_:)`` calling `onBand` with each band's index and rejection counts as the band finishes (the probe
    /// test's progress lines); the result is the same.
    static func compile(_ manifest: WeaveCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(WeaveCurriculumError) -> WavefrontWeaverCurriculum {
        let joined: (entries: [WeaveCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: WeaveCurriculumError.self,
                band: { (band: Int) throws(WeaveCurriculumError)
                    -> (entries: [WeaveCurriculumEntry], rejections: [String: Int]) in
                    let part: (entries: [WeaveCurriculumEntry], rejections: [String: Int]) =
                        try Self.compileDetailed(manifest, band: band)
                    onBand(band, part.rejections)
                    return part
                },
                key: { (entry: WeaveCurriculumEntry) -> String in
                    Self.geometryKey(Self.recipe(of: entry))
                },
                position: { (entry: WeaveCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return WavefrontWeaverCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                         rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette and variety
    /// exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on the
    /// manifest and `band` (seeds from global level indices). Cost: at most (perBand − 2) · attempts candidates, each
    /// one draft and twin test, up to ``maxRepairs`` + 1 probes (one solve each), one walk, one acceptance solve and
    /// one geometry key (at most 48 images), plus the authored checks, the final builds and one variety plan.
    /// - Throws: ``WeaveCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``WeaveCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``WeaveCurriculumError/recipe(index:reason:)`` for an authored recipe whose hidden
    ///   placement has a twin ("twin"), whose probe fails or finds a second weaving placement (the probe's key,
    ///   "ambiguous"), that the level refuses (its refused field's reason code), that fails acceptance (the rejection
    ///   key), that uses an idea introduced after its band ("untaught") or that repeats a key or fingerprint of the
    ///   band ("duplicate"); ``WeaveCurriculumError/exhausted(band:level:rejections:)`` for a generated level without
    ///   an accepted attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: WeaveCurriculumManifest,
                                   band: Int) throws(WeaveCurriculumError) -> [WeaveCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels (see the file header for how each generated
    /// candidate is stamped with its slot and attempt).
    static func compileDetailed(
        _ manifest: WeaveCurriculumManifest, band: Int
    ) throws(WeaveCurriculumError) -> (entries: [WeaveCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: WeaveBandShape = manifest.shapes[band]
        let authored: Int = Manifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: WeaveCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(WeaveCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                // The filler calls this for positions, then attempts, in ascending order and ends a position at its
                // first accepted attempt, so the two counters name the filler's slot and attempt index.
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
        let entries: [WeaveCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "ww-key" fingerprints plus
    /// those of the generated entries of earlier slots, ``seenKeys(of:)``), exactly as the band compilation fills it
    /// (research D9).
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, budget, world, tier, palette and variety
    /// of that index), because its final index depends on the sort of the whole band; ``placed(_:manifest:index:)``
    /// moves it to the index the stored catalog gives it, after which it equals the stored entry. Range: any checked
    /// manifest, any band and slot (outside refused). Deterministic. Cost: at most the shape's attempts candidates (see
    /// ``compileBand(_:band:)``), one final build and one variety plan.
    /// - Throws: ``WeaveCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest, "position" for a
    ///   slot outside 2 … 19); ``WeaveCurriculumError/exhausted(band:level:rejections:)`` when no attempt is accepted,
    ///   with the slot's global index and own counts; ``WeaveCurriculumError/recipe(index:reason:)`` when the final
    ///   level is refused (never for an accepted candidate).
    public static func compileSlot(_ manifest: WeaveCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(WeaveCurriculumError) -> WeaveCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = Manifest.perBand
        guard slot >= Manifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: WeaveBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: WeaveCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, authored: false,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id ww-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    /// - Throws: ``WeaveCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's band;
    ///   ``WeaveCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled entry);
    ///   ``WeaveCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: WeaveCurriculumEntry, manifest: WeaveCurriculumManifest,
                       index: Int) throws(WeaveCurriculumError) -> WeaveCurriculumEntry {
        let perBand: Int = Manifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let accepted: Accepted = Accepted(
            recipe: recipe(of: entry),
            witness: WeaveWitness(target: entry.target, moves: entry.moves, solutionCount: entry.solutionCount,
                                  searchWork: entry.work, states: 0, contrast: entry.contrast, certificate: nil,
                                  contradictsFlag: false),
            repairs: entry.repairs, slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, authored: entry.authored,
                              varieties: varieties(manifest))
    }

    /// Checks one authored recipe (see the file header): the twin test ("twin", before any solve), the repair loop with
    /// 0 rounds (the probe's keys "frozen", "invalidLevel", "uncertified", "targetFails", "unsolvable", "undecided"; a
    /// second weaving placement "ambiguous"), the "ww-key" level at budget 60 (its reason code), acceptance with moves
    /// 1 … 12 and its own slack, its ideas against `band` ("untaught"), and records its geometry key and fingerprint in
    /// `seen` (a known one: "duplicate"). The band shape is never consulted. Returns the recipe and its witness at its
    /// own position in the band, attempt 0, 0 repairs.
    @discardableResult
    static func checkAuthored(_ recipe: WeaveRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(WeaveCurriculumError) -> Accepted {
        if twin(recipe) != nil { throw .recipe(index: index, reason: "twin") }
        switch repaired(recipe, mostTargets: recipe.targetCells.count, mostForbidden: recipe.forbiddenCells.count,
                        maxRounds: 0) {
        case .success: break
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let level: WavefrontWeaverLevel
        do throws(WavefrontWeaverError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: WeaveWitness
        switch accept(level, target: recipe.target, moves: authoredMoves, slack: recipe.slack) {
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

    /// One generation attempt for band `band` (see the file header): generate, the repair loop, the walked start, the
    /// level, acceptance, the idea check and the duplicate check; the candidate (order = moves, fingerprint of the
    /// "ww-key" level at budget 60, key the geometry key; slot and attempt 0, stamped by the caller) or the rejection
    /// key.
    static func candidate(_ shape: WeaveBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: WeaveRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(draft, mostTargets: shape.mostTargets, mostForbidden: shape.mostForbidden) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let recipe: WeaveRecipe
        switch started(fixed.recipe, walk: shape.walk, random: &random) {
        case .success(let found): recipe = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: WavefrontWeaverLevel
        do throws(WavefrontWeaverError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: WeaveWitness
        switch accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level, witness: witness), band: band) else { return .failure(reject("untaught")) }
        let key: String = geometryKey(recipe)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else { return .failure(reject("duplicate")) }
        let accepted: Accepted = Accepted(recipe: recipe, witness: witness, repairs: fixed.rounds, slot: 0, attempt: 0)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: fingerprint,
                                            key: key))
    }

    /// The entries of `band` in final order: global indices, ids ww-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety. The witness found on the "ww-key" level is the
    /// witness of the final level: the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: WeaveCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(WeaveCurriculumError) -> [WeaveCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [WeaveCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * Manifest.perBand + position
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     authored: position < Manifest.authoredPerBand, varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`.
    /// - Throws: ``WeaveCurriculumError/recipe(index:reason:)`` when the final level is refused (its reason code) or
    ///   the witness has no contrast ("noContrast"; never for an accepted witness);
    ///   ``WeaveCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func entry(_ manifest: WeaveCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      authored: Bool, varieties: [LevelVariety]) throws(WeaveCurriculumError)
        -> WeaveCurriculumEntry {
        let recipe: WeaveRecipe = accepted.recipe
        let witness: WeaveWitness = accepted.witness
        let level: WavefrontWeaverLevel
        do throws(WavefrontWeaverError) {
            level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                   budget: witness.moveCount + recipe.slack)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard let contrast = witness.contrast else { throw .recipe(index: index, reason: "noContrast") }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = index / 10 + 1
        return WeaveCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: authored, level: level, target: witness.target, moves: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: contrast, idea: recipe.idea, note: recipe.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    static func varieties(_ manifest: WeaveCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }

    /// `level` with another budget (nil when the budget is refused); the `certifiedImpossible` flag is kept.
    static func rebudgeted(_ level: WavefrontWeaverLevel, budget: Int) -> WavefrontWeaverLevel? {
        try? WavefrontWeaverLevel(version: level.version, id: level.id, size: level.size,
                                  wavelength: level.wavelength, sourceCells: level.sourceCells,
                                  sourcePhases: level.sourcePhases, anchored: level.anchored, locked: level.locked,
                                  rockCells: level.rockCells, targetCells: level.targetCells,
                                  forbiddenCells: level.forbiddenCells, budget: budget,
                                  certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g18", palettes shallows, lagoon, twilight, abyss and
    /// aurora; nodeGlow 0.8 … 1.2 (bright-node emission), shellOpacity 0.85 … 1.15 (wave-shell transparency), wavePace
    /// 0.9 … 1.1 (wave animation pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g18", palettes: ["shallows", "lagoon", "twilight", "abyss", "aurora"],
                                   ranges: [VarietyRange(name: "nodeGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "shellOpacity", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "wavePace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
