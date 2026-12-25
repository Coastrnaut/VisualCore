// StandingWaveGardenCompiler — feature R03-G10-03 T-R03G1003-010, 017 and 021 (agent C) (FR-R03G1003-001, 003 … 009,
// 012; SC-R03G1003-001 … 003, 005, 007; spec clarifications 2 … 4 and the clarify session; research D2 … D6, D10;
// contract specs/r03-g10-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Standing
// Wave Garden curriculum: the exact level of a recipe, the constructive seeded generator of a band shape from a hidden
// target with its twin exclusion and aimed thorns, the uniqueness repair, the acceptance checks through the shared
// `CurriculumAcceptance.accept`, the geometry key (the exact mirror image included), the ideas a level uses and the
// deterministic compilation of a manifest (or one band of it) through the shared `CurriculumBandAssembly`. Modelled on
// Polar Waveglass's compiler (R03-G09-03); the repair loop, the domain-index vector, the acceptance from a witness,
// the least fingerprint, the catalog driver, the start draw and the competitor pick are the shared VisualCoreSimulation
// steps (research D1), never a copy; the idea gate and the twin search forward to the shared `CurriculumIdeas`
// (R03-G11-03).
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order, at most 64 garden draws; a
// draw that breaks a rule below is redrawn. (1) The wall count `int(walls)`, the width `int(widths)` and the dial count
// `int(dials)`. (2) The dial slots: `partialShuffle` of every dial in garden order (bed i's mode, then wall i), taken
// in that order, a wall beyond the shape's wall dials or a mode beyond its mode dials skipped, until the dial count is
// met (too few: redraw). (3) The target walls: the sorted first wall-count entries of `partialShuffle(2 … width − 2)`;
// a bed shorter than 4 cells redraws; an adjustable wall gets the contiguous list of `int(wallList)` positions holding
// the target at offset `int(0 … size − 1)`, a fixed wall the target alone. (4) Per bed in order: the target mode
// `int(1 … 6)`, the amplitude `int(1 … maxAmplitude)`; an adjustable mode's list is the target and the first
// `int(modeList)` − 1 entries of a `partialShuffle` of the other modes, sorted. (5) The seeds: `int(seeds)`; per bed
// whose mode turns, in order, one position `int(left + 1 … right − 1)` strictly inside it at the target (a repeat is
// dropped); the rest the first entries of a `partialShuffle` of the free cells 1 … width − 1; sorted; more than 12
// redraws; without `bedChange` among the shape's ideas a seed inside an adjustable wall's span redraws. (6) The level
// with every socket −64 … 64 at budget 60 must validate and hold at most 4,096 settings (else redraw); the twin rule:
// every setting's heights (`StandingWaveGardenField.readout`) are compared with the target's, and another setting with
// the same vector redraws. (7) The sockets: per seed the target height widened by `int(halfWidth)` below, then by
// `int(halfWidth)` above, clamped to −64 … 64; without `trough` a socket wholly below 0 redraws, without `restingSeed`
// a socket containing 0 redraws. (8) The aimed thorns (research D3): `int(thorns)` times a seed `int(0 … seeds − 1)`
// with target height h; the heights hc beyond h (above when h ≥ 0, below when h ≤ 0) that the seed takes in a setting
// whose other seeds sit in their sockets, ascending; none skips the thorn without another draw; one hc by `int`; the
// band from h + `int(1 … hc − h)` to max(that, hc) + `int(0 … 4)` above (mirrored below 0: from min(that, hc) −
// `int(0 … 4)` to h − `int(1 … h − hc)`); a band leaving −64 … 64 or repeating a thorn is skipped; else the seed's
// socket widens to hc, so the thorn alone refutes that setting. Thorns are stored sorted by (seed, lo, hi). (9) The
// "swg-key" level at budget 60 must validate and its target must be a board that the judgement solves (else redraw).
// (10) The start: `CurriculumDraw.start` on the target's domain-index vector with half widths ⌊|allowed| / 2⌋ (mode)
// and |allowed| − 1 (wall), indices modulo the list size, the shape's moves and 64 tries, `distance` =
// `StandingWaveGardenField.dialSteps` to the target and `solves` = the judgement; none: nil (`noCandidate`). Slack is
// the shape's; idea and note nil.
//
// Repair (research D4): `CurriculumRepair.repaired` with at most 16 rounds; the probe builds the "swg-key" level at
// budget 60 ("invalidLevel"), solves it ("invalidLevel" when the solver throws), settles unless it is solved with more
// than one solving setting, refuses "uncertified" without a certificate, settles when the target has no domain-index
// vector, else reports the certificate's solutions. The competitor (`CurriculumDraw.competitor`, odometer order) is
// separated by ``StandingWaveGardenCompiler/repair(_:competitor:)``: the lowest seed whose competitor height differs
// from the target's has its socket narrowed to exclude it (hi = competitor − 1 above, lo = competitor + 1 below). No
// separator, or 16 rounds without uniqueness: "ambiguous".
//
// Acceptance (contract; clarify Q2): the target is a board of the level that the judgement solves ("targetFails");
// then `StandingWaveGardenSolver.solve` with the 4,000,000 work budget (a thrown `GardenSolverError` is
// "invalidLevel"); then `CurriculumAcceptance.accept` with every check ("trivial", "unsolvable", "undecided",
// "uncertified", "ambiguous", "targetFails", "outOfBand", "overBudget" above 60, "noContrast", "unverified"), its
// replay `StandingWaveGardenReplay.verify` on the level rebuilt with budget moves + slack. The candidate step adds
// "noCandidate" (a generate nil), "invalidLevel" (a refused level), "ambiguous" and "uncertified" from the repair, then
// "untaught" (an idea introduced after the band) and "duplicate" (the fingerprint or the geometry key already in the
// filler's seen set).
//
// Geometry key (research D6): `CanonicalJSON.leastFingerprint` over the key garden {width, walls, beds, seeds, thorns
// sorted by (seed, lo, hi)} of the level and, when ``StandingWaveGardenCompiler/mirror(_:)`` is not nil, of its mirror
// image. The mirror (X → width − X; walls reversed with mirrored lists, beds reversed, seeds reversed and mirrored,
// thorns on the mirrored seed index) keeps sockets and thorn bands when every allowed mode of the level is odd and
// negates them (lo … hi → −hi … −lo) when every one is even; it counts only when enumeration over every setting (at
// most 4,096) shows each mirrored setting's heights equal to the original's reversed (and negated for even modes).
// Start values and sockets are part of the key; id, budget, version and `certifiedImpossible` are not.
//
// Ideas (spec "Ideas"): `wallDial` an adjustable wall; `modeDial` an adjustable mode; `thorn` at least one thorn;
// `trough` a seed whose socket has hi < 0; `restingSeed` a seed whose socket has lo ≤ 0 ≤ hi; `twoWalls` 2 or more
// adjustable walls; `bedChange` a seed within the first … last allowed positions of an adjustable wall; `twoModes` 2
// or more adjustable modes; `fourWalls` 4 walls; never `practice`. Introduced (band indices 0 … 4 = spec bands 1 … 5):
// band 0 `wallDial`, `modeDial`; band 1 `thorn`, `trough`; band 2 `restingSeed`, `twoWalls`; band 3 `bedChange`,
// `twoModes`; band 4 `fourWalls`, `practice`.
//
// Compilation (clarifications 3, 4; research D5, D10): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order (checked at budget 60 with moves 1 … 60 and their own slack, never repaired and never
// against the band shape, then the idea and duplicate checks; refused with `recipe(index:reason:)`), then the 18
// generated levels of the shared filler (seeds from the manifest seed by the global level index, then by the attempt;
// sorted by (moves, fingerprint of the "swg-key" level at budget 60)); ids swg-001 … swg-100 from the global index
// (`CurriculumText.levelID`); final budget moves + slack; world index / 10 + 1 and tier equal to the world; variety
// from `LevelVarietyPlanner.planCurriculum` over all levels of the manifest, so `compileBand` depends only on the
// manifest and the band index; `compile` joins the bands through `CurriculumBandAssembly.joinBands`, which refuses a
// geometry key repeated across bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Standing Wave Garden level compiler (see the file header for the rules). Pure and deterministic.
public enum StandingWaveGardenCompiler {
    typealias Level = StandingWaveGardenLevel
    typealias Field = StandingWaveGardenField

    /// The solver work budget per solve: 4,000,000 visited search nodes (`StandingWaveGardenSolver.defaultBudget`;
    /// every level of the band table holds at most 3,072 settings).
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds per candidate: 16.
    static let maxRepairs: Int = 16
    /// The id of the solve and key levels ("swg-key", the manifest's).
    static let keyID: String = GardenCurriculumManifest.keyID
    /// The id prefix of catalog levels.
    static let idPrefix: String = "swg"
    /// The budget levels are solved with before their final budget is known (60, the manifest's key budget; also the
    /// largest budget).
    static let solveBudget: Int = GardenCurriculumManifest.keyBudget
    /// The garden draws per candidate.
    static let drawTries: Int = 64
    /// The draws for a start whose dial steps lie in the shape's moves.
    static let startTries: Int = 64
    /// The shortest bed of a drawn target, in cells: 4.
    static let minimumBed: Int = 4
    /// The most a thorn band reaches beyond its aimed height: 4.
    static let thornReach: Int = 4
    /// The most settings a draft of the generator or an exact-mirror check enumerates: 4,096 (the judgement digest's
    /// bound; the band table keeps every level at most 3,072).
    static let enumerationLimit: Int = 4_096
    /// The most adjustable dials a shape may ask for: 9 (4 walls and 5 beds).
    static let maxDials: Int = 9
    /// The longest wall list a shape may ask for: 16.
    static let maxWallList: Int = 16
    /// The widest socket half-width a shape may draw: 16.
    static let maxHalfWidth: Int = 16
    /// The longest move range a shape may ask for: 32.
    static let maxMoves: Int = 32

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its width, walls (with their start positions and allowed
    /// lists), beds (start modes, allowed lists, amplitudes), seeds and thorns as given. The target is not read
    /// (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation,
    /// O(walls · |allowed| + beds · |allowed| + seeds + thorns²).
    /// - Throws: the first ``StandingWaveGardenError`` of the level initializer.
    public static func level(from recipe: GardenRecipe, id: String,
                             budget: Int) throws(StandingWaveGardenError) -> StandingWaveGardenLevel {
        try StandingWaveGardenLevel(id: id, width: recipe.width, walls: recipe.walls, beds: recipe.beds,
                                    seeds: recipe.seeds, thorns: recipe.thorns, budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2 and D3; see the file header), drawing only from `random` in a fixed
    /// order; nil when no candidate fits: a shape outside the level ranges (before any draw), 64 garden draws that
    /// each break a rule, or no start within the shape's moves after 64 start draws.
    ///
    /// The target has no identical-outcome twin, every socket holds the target's height, every thorn lies beyond the
    /// target's rise and refutes a setting the sockets alone accept, and the judgement solves the target, a board of
    /// the level. The start differs from the target, does not solve and lies within the shape's moves of it.
    /// Deterministic: the same shape and generator state give the same recipe and leave the same state. Cost: at most
    /// 64 garden draws, each at most two level validations and O(settings · seeds · (walls + thorns)) integer steps
    /// over at most 4,096 settings, then at most 64 start draws, each one dial-step count and one judgement.
    public static func generate(_ shape: GardenBandShape, random: inout SeededRandom) -> GardenRecipe? {
        guard fits(shape) else { return nil }
        for _ in 0..<drawTries {
            guard let draft = drawGarden(shape, random: &random) else { continue }
            guard let start = drawStart(draft.level, target: draft.target, moves: shape.moves,
                                        random: &random) else { return nil }
            var walls: [Level.Wall] = []
            for index in 0..<draft.level.walls.count {
                walls.append(Level.Wall(position: start.walls[index],
                                        allowedPositions: draft.level.walls[index].allowedPositions))
            }
            var beds: [Level.Bed] = []
            for index in 0..<draft.level.beds.count {
                let bed: Level.Bed = draft.level.beds[index]
                beds.append(Level.Bed(mode: start.modes[index], allowedModes: bed.allowedModes,
                                      amplitude: bed.amplitude))
            }
            return GardenRecipe(width: draft.level.width, walls: walls, beds: beds, seeds: draft.level.seeds,
                                thorns: draft.level.thorns, target: draft.target, slack: shape.slack, idea: nil,
                                note: nil)
        }
        return nil
    }

    /// A garden and its hidden target, before the start is drawn.
    struct Draft {
        /// The "swg-key" level at budget 60 with every wall and bed at its target value.
        let level: StandingWaveGardenLevel
        /// The hidden target setting.
        let target: GardenSetting
    }

    /// One setting of a level with its seed heights (`StandingWaveGardenField.readout`). Equatable (synthesized) so
    /// that the shared `CurriculumIdeas.firstTwin` can walk a height table (R03-G11-03).
    struct HeightRow: Equatable {
        /// The setting.
        let setting: GardenSetting
        /// Its seed heights in seed order.
        let heights: [Int]
    }

    /// One garden draw (steps 1 … 9 of the file header): the draft, or nil when it breaks a rule (redraw).
    static func drawGarden(_ shape: GardenBandShape, random: inout SeededRandom) -> Draft? {
        // (1) Wall, width and dial counts.
        let wallCount: Int = random.int(shape.walls)
        let width: Int = random.int(shape.widths)
        let dialCount: Int = random.int(shape.dials)
        // (2) Dial slots in garden order.
        var slots: [GardenDial] = []
        for index in 0...wallCount {
            slots.append(.mode(bed: index))
            if index < wallCount { slots.append(.wall(index: index)) }
        }
        let shuffled: [GardenDial] = random.partialShuffle(slots, count: slots.count)
        var chosen: Set<GardenDial> = []
        var wallDials: Int = 0
        var modeDials: Int = 0
        for slot in shuffled {
            if chosen.count == dialCount { break }
            switch slot {
            case .wall:
                if wallDials >= shape.wallDials { continue }
                wallDials += 1
            case .mode:
                if modeDials >= shape.modeDials { continue }
                modeDials += 1
            }
            chosen.insert(slot)
        }
        guard chosen.count == dialCount else { return nil }
        // (3) Target walls and wall lists.
        let cuts: [Int] = random.partialShuffle(Array(2...(width - 2)), count: wallCount).sorted()
        let bounds: [Int] = [0] + cuts + [width]
        for index in 0...wallCount where bounds[index + 1] - bounds[index] < minimumBed { return nil }
        var walls: [Level.Wall] = []
        for index in 0..<wallCount {
            let target: Int = cuts[index]
            var allowed: [Int] = [target]
            if chosen.contains(.wall(index: index)) {
                let size: Int = random.int(shape.wallList)
                let offset: Int = random.int(0...(size - 1))
                allowed = Array((target - offset)..<(target - offset + size))
            }
            walls.append(Level.Wall(position: target, allowedPositions: allowed))
        }
        // (4) Target modes, amplitudes and mode lists.
        var beds: [Level.Bed] = []
        for index in 0...wallCount {
            let mode: Int = random.int(Level.modeRange)
            let amplitude: Int = random.int(1...shape.maxAmplitude)
            var allowed: [Int] = [mode]
            if chosen.contains(.mode(bed: index)) {
                let size: Int = random.int(shape.modeList)
                var others: [Int] = []
                for candidate in Level.modeRange where candidate != mode { others.append(candidate) }
                allowed.append(contentsOf: random.partialShuffle(others, count: size - 1))
                allowed.sort()
            }
            beds.append(Level.Bed(mode: mode, allowedModes: allowed, amplitude: amplitude))
        }
        // (5) Seed positions.
        guard let positions = drawPositions(shape, width: width, bounds: bounds, chosen: chosen, walls: walls,
                                            random: &random) else { return nil }
        // (6) The open level, its height table and the twin rule.
        var open: [Level.Seed] = []
        for position in positions {
            open.append(Level.Seed(position: position, lo: Level.heightRange.lowerBound,
                                   hi: Level.heightRange.upperBound))
        }
        guard let base = try? Level(id: keyID, width: width, walls: walls, beds: beds, seeds: open,
                                    budget: solveBudget), base.settingCount <= enumerationLimit else { return nil }
        var modes: [Int] = []
        for bed in beds { modes.append(bed.mode) }
        let target: GardenSetting = GardenSetting(walls: cuts, modes: modes)
        let table: [HeightRow] = heightTable(base)
        let wanted: [Int] = heights(base, target)
        guard firstTwin(table, target: target, heights: wanted) == nil else { return nil }
        // (7) Sockets.
        var seeds: [Level.Seed] = []
        for index in 0..<positions.count {
            let lo: Int = max(Level.heightRange.lowerBound, wanted[index] - random.int(shape.halfWidth))
            let hi: Int = min(Level.heightRange.upperBound, wanted[index] + random.int(shape.halfWidth))
            seeds.append(Level.Seed(position: positions[index], lo: lo, hi: hi))
        }
        for seed in seeds {
            if !shape.ideas.contains(.trough) && seed.hi < 0 { return nil }
            if !shape.ideas.contains(.restingSeed) && seed.lo <= 0 && 0 <= seed.hi { return nil }
        }
        // (8) Aimed thorns.
        let thorns: [Level.Thorn] = drawThorns(shape, table: table, wanted: wanted, seeds: &seeds, random: &random)
        // (9) The level and its target.
        guard let level = try? Level(id: keyID, width: width, walls: walls, beds: beds, seeds: seeds, thorns: thorns,
                                     budget: solveBudget) else { return nil }
        guard StandingWaveGardenPuzzle(level: level).isBoard(target), Field.judge(level, target) == .solved else {
            return nil
        }
        return Draft(level: level, target: target)
    }

    /// Step 5 of the file header: the sorted seed positions, or nil when more than 12 are drawn or, without
    /// `bedChange` among the shape's ideas, a seed lies within an adjustable wall's span.
    static func drawPositions(_ shape: GardenBandShape, width: Int, bounds: [Int], chosen: Set<GardenDial>,
                              walls: [Level.Wall], random: inout SeededRandom) -> [Int]? {
        let seedCount: Int = random.int(shape.seeds)
        var positions: [Int] = []
        for index in 0..<(bounds.count - 1) where chosen.contains(.mode(bed: index)) {
            let position: Int = random.int((bounds[index] + 1)...(bounds[index + 1] - 1))
            if !positions.contains(position) { positions.append(position) }
        }
        var free: [Int] = []
        for cell in 1..<width where !positions.contains(cell) { free.append(cell) }
        positions.append(contentsOf: random.partialShuffle(free, count: max(0, seedCount - positions.count)))
        positions.sort()
        guard positions.count <= Level.seedRange.upperBound else { return nil }
        if !shape.ideas.contains(.bedChange) {
            for wall in walls where wall.isAdjustable {
                guard let first = wall.allowedPositions.first, let last = wall.allowedPositions.last else { continue }
                for position in positions where first <= position && position <= last { return nil }
            }
        }
        return positions
    }

    /// Step 8 of the file header: the aimed thorns, sorted by (seed, lo, hi), each widening its seed's socket in
    /// `seeds` to the aimed height.
    static func drawThorns(_ shape: GardenBandShape, table: [HeightRow], wanted: [Int], seeds: inout [Level.Seed],
                           random: inout SeededRandom) -> [Level.Thorn] {
        var thorns: [Level.Thorn] = []
        let count: Int = random.int(shape.thorns)
        for _ in 0..<count {
            let seed: Int = random.int(0...(seeds.count - 1))
            let height: Int = wanted[seed]
            let beyond: [Int] = aimedHeights(table, seeds: seeds, seed: seed, height: height)
            guard !beyond.isEmpty else { continue }
            let aim: Int = beyond[random.int(0...(beyond.count - 1))]
            let up: Bool = aim > height
            let lo: Int
            let hi: Int
            if up {
                lo = height + random.int(1...(aim - height))
                hi = max(lo, aim) + random.int(0...thornReach)
            } else {
                hi = height - random.int(1...(height - aim))
                lo = min(hi, aim) - random.int(0...thornReach)
            }
            guard Level.heightRange.contains(lo), Level.heightRange.contains(hi) else { continue }
            let thorn: Level.Thorn = Level.Thorn(seed: seed, lo: lo, hi: hi)
            if thorns.contains(thorn) { continue }
            thorns.append(thorn)
            let old: Level.Seed = seeds[seed]
            seeds[seed] = up ? Level.Seed(position: old.position, lo: old.lo, hi: max(old.hi, aim))
                : Level.Seed(position: old.position, lo: min(old.lo, aim), hi: old.hi)
        }
        return thorns.sorted(by: thornOrder)
    }

    /// The distinct heights, ascending, that seed `seed` takes in a setting of `table` whose other seeds sit in their
    /// sockets and that lie beyond `height` (above when `height` ≥ 0, below when `height` ≤ 0).
    static func aimedHeights(_ table: [HeightRow], seeds: [Level.Seed], seed: Int, height: Int) -> [Int] {
        var found: Set<Int> = []
        for row in table {
            var seated: Bool = true
            for other in 0..<seeds.count where other != seed {
                if row.heights[other] < seeds[other].lo || row.heights[other] > seeds[other].hi {
                    seated = false
                    break
                }
            }
            guard seated else { continue }
            let value: Int = row.heights[seed]
            if (height >= 0 && value > height) || (height <= 0 && value < height) { found.insert(value) }
        }
        return found.sorted()
    }

    /// Up to 64 start draws (step 10 of the file header): `CurriculumDraw.start` on the target's domain-index vector
    /// with half widths ⌊|allowed| / 2⌋ (mode) and |allowed| − 1 (wall), the first draw that differs from the target,
    /// does not solve and lies within `moves` dial steps of it, as a setting; nil otherwise.
    static func drawStart(_ level: StandingWaveGardenLevel, target: GardenSetting, moves: ClosedRange<Int>,
                          random: inout SeededRandom) -> GardenSetting? {
        guard let goal = domainVector(level, target) else { return nil }
        var sizes: [Int] = []
        var halfWidths: [Int] = []
        for dial in Field.variables(level) {
            let size: Int = Field.domain(level, dial).count
            sizes.append(size)
            switch dial {
            case .mode: halfWidths.append(size / 2)
            case .wall: halfWidths.append(size - 1)
            }
        }
        let distance: ([Int]) -> Int? = { (values: [Int]) -> Int? in
            guard let setting = Field.setting(level, values: values) else { return nil }
            return Field.dialSteps(level, from: setting, to: target)
        }
        let solves: ([Int]) -> Bool = { (values: [Int]) -> Bool in
            guard let setting = Field.setting(level, values: values) else { return false }
            return Field.judge(level, setting) == .solved
        }
        guard let drawn = CurriculumDraw.start(target: goal, sizes: sizes, halfWidths: halfWidths, moves: moves,
                                               tries: startTries, random: &random, distance: distance,
                                               solves: solves) else { return nil }
        return Field.setting(level, values: drawn)
    }

    // MARK: Twin exclusion

    /// The first setting of `level` (odometer order over the domains of ``StandingWaveGardenField/variables(_:)``,
    /// the last variable fastest) other than `target` whose seed heights equal the target's: an identical-outcome twin
    /// that no socket or thorn can separate (research D2); nil when there is none.
    ///
    /// Range: any checked level and setting (heights of a setting that is not a board are still read). Deterministic.
    /// Cost: one readout per setting, at most `level.settingCount` (≤ 1,000,000; ≤ 3,072 by the band table), each
    /// O(seeds · walls + thorns).
    public static func twin(_ level: StandingWaveGardenLevel, target: GardenSetting) -> GardenSetting? {
        firstTwin(heightTable(level), target: target, heights: heights(level, target))
    }

    /// The first row of `table` other than `target` whose heights equal `heights`, as a setting. Forwards to the
    /// shared `CurriculumIdeas.firstTwin` with the target row (target, heights) and the heights as key (R03-G11-03):
    /// table order, the walk stops at the first twin. Cost: O(|table| · seeds).
    static func firstTwin(_ table: [HeightRow], target: GardenSetting, heights: [Int]) -> GardenSetting? {
        CurriculumIdeas.firstTwin(table, target: HeightRow(setting: target, heights: heights), key: \.heights)?.setting
    }

    /// Every setting of `level` with its seed heights, in odometer order (see ``twin(_:target:)``).
    static func heightTable(_ level: StandingWaveGardenLevel) -> [HeightRow] {
        var rows: [HeightRow] = []
        for setting in settings(level) { rows.append(HeightRow(setting: setting, heights: heights(level, setting))) }
        return rows
    }

    /// Every setting of `level` in odometer order over the domains of ``StandingWaveGardenField/variables(_:)``, the
    /// last variable fastest; `level.settingCount` settings.
    static func settings(_ level: StandingWaveGardenLevel) -> [GardenSetting] {
        var sizes: [Int] = []
        for dial in Field.variables(level) { sizes.append(Field.domain(level, dial).count) }
        var total: Int = 1
        for size in sizes { total *= size }
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var result: [GardenSetting] = []
        result.reserveCapacity(total)
        for _ in 0..<total {
            if let setting = Field.setting(level, values: values) { result.append(setting) }
            var position: Int = sizes.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < sizes[position] { break }
                values[position] = 0
                position -= 1
            }
        }
        return result
    }

    /// The seed heights of `setting` in `level` (``StandingWaveGardenField/readout(_:_:)``), in seed order.
    static func heights(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> [Int] {
        Field.readout(level, setting).heights
    }

    // MARK: Repair

    /// `recipe` with one socket narrowed that separates its target from `competitor` (research D4): the lowest seed
    /// whose competitor height differs from the target's has its socket narrowed to exclude the competitor's height
    /// (hi = competitor − 1 above the target, lo = competitor + 1 below; the target's stays inside). Nil when the
    /// recipe's level is refused, `competitor` or the target is not a board of it, `competitor` equals the target, or
    /// every seed height of `competitor` equals the target's (an identical-outcome twin).
    ///
    /// Range: any recipe and setting. Deterministic (no random source). Cost: one level validation, two readouts and
    /// O(seeds).
    public static func repair(_ recipe: GardenRecipe, competitor: GardenSetting) -> GardenRecipe? {
        guard let level = try? Self.level(from: recipe, id: keyID, budget: solveBudget) else { return nil }
        let puzzle: StandingWaveGardenPuzzle = StandingWaveGardenPuzzle(level: level)
        guard competitor != recipe.target, puzzle.isBoard(competitor), puzzle.isBoard(recipe.target) else {
            return nil
        }
        let wanted: [Int] = heights(level, recipe.target)
        let rival: [Int] = heights(level, competitor)
        for index in 0..<recipe.seeds.count where wanted[index] != rival[index] {
            let seed: Level.Seed = recipe.seeds[index]
            var seeds: [Level.Seed] = recipe.seeds
            if rival[index] > wanted[index] {
                seeds[index] = Level.Seed(position: seed.position, lo: seed.lo, hi: min(seed.hi, rival[index] - 1))
            } else {
                seeds[index] = Level.Seed(position: seed.position, lo: max(seed.lo, rival[index] + 1), hi: seed.hi)
            }
            return replacing(recipe, seeds: seeds)
        }
        return nil
    }

    /// `recipe` after the repair rounds of the candidate step (research D4; see the file header) through the shared
    /// `CurriculumRepair.repaired` with ``maxRepairs`` rounds: the recipe as it stands when its level is unique, not
    /// solved (acceptance reports why) or its target has no domain-index vector; "invalidLevel" for a refused level
    /// or solve; "uncertified" for a solve with more than one solving setting and no certificate; "ambiguous" when no
    /// competitor, no separator or no round is left.
    ///
    /// Deterministic. Cost: at most ``maxRepairs`` + 1 level validations and solves within ``workBudget``.
    static func repaired(_ recipe: GardenRecipe) -> Result<GardenRecipe, CurriculumRejection> {
        CurriculumRepair.repaired(
            recipe, maxRounds: maxRepairs,
            probe: { (current: GardenRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: GardenRecipe, competitor: [Int]) -> GardenRecipe? in
                Self.repair(current, vector: competitor)
            })
    }

    /// One repair round's probe (research D4): the level build and solve ("invalidLevel"), `settled` unless solved
    /// with more than one solving setting, "uncertified" without a certificate, `settled` when the target has no
    /// domain-index vector, else the target's vector and the certificate's solutions.
    static func probe(_ recipe: GardenRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        let level: StandingWaveGardenLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let result: GardenSolverResult
        do {
            result = try StandingWaveGardenSolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        guard case .solved(let witness) = result, witness.solutionCount > 1 else { return .success(.settled) }
        guard let certificate = witness.certificate else {
            return .failure(CurriculumRejection(reason: "uncertified"))
        }
        guard let goal = domainVector(level, recipe.target) else { return .success(.settled) }
        return .success(.ambiguous(goal: goal, solutions: certificate.solutions))
    }

    /// ``repair(_:competitor:)`` with the competitor given as a domain-index vector of the recipe's level; nil when
    /// the level is refused or the vector is not one of its settings.
    static func repair(_ recipe: GardenRecipe, vector: [Int]) -> GardenRecipe? {
        guard let level = try? Self.level(from: recipe, id: keyID, budget: solveBudget),
              let rival = Field.setting(level, values: vector) else { return nil }
        return repair(recipe, competitor: rival)
    }

    /// The domain-index vector of `setting` over ``StandingWaveGardenField/variables(_:)`` through the shared
    /// `CurriculumDraw.indices`; nil when a value is not in its variable's domain or `setting` does not hold one
    /// position per wall and one mode per bed.
    static func domainVector(_ level: StandingWaveGardenLevel, _ setting: GardenSetting) -> [Int]? {
        guard setting.walls.count == level.walls.count, setting.modes.count == level.beds.count else { return nil }
        var values: [Int] = []
        var domains: [[Int]] = []
        for dial in Field.variables(level) {
            values.append(StandingWaveGardenSolver.value(of: dial, in: setting))
            domains.append(Field.domain(level, dial))
        }
        return CurriculumDraw.indices(values: values, domains: domains)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The idea and duplicate checks need the
    /// band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (not a board of the level, or not solved, is "targetFails");
    /// `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay: "unverified").
    /// Deterministic. Cost: one judgement, one solve within ``workBudget`` (with its contrast judgements), at most one
    /// level validation and one replay.
    public static func accept(_ level: StandingWaveGardenLevel, target: GardenSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<GardenWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: StandingWaveGardenLevel, target: GardenSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<GardenWitness, CurriculumRejection> {
        guard StandingWaveGardenPuzzle(level: level).isBoard(target), Field.judge(level, target) == .solved else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: GardenSolverResult
        do {
            result = try StandingWaveGardenSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: GardenWitness?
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
            summary: { (found: GardenWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil,
                                       unique: found.solutionCount == 1, targetMatches: found.target == target,
                                       moveCount: found.moveCount, hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: GardenWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return StandingWaveGardenReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// The geometry key of `level` (research D6; see the file header): the smallest (as strings) of the
    /// `CanonicalJSON` fingerprints of its key garden and, when ``mirror(_:)`` gives one, of its exact mirror image's,
    /// thorns sorted by (seed, lo, hi). Levels that differ only in id, budget, version or flag, that list the same
    /// thorns in another order, or that are exact mirror images of each other share it; a moved socket, thorn, wall
    /// list or start value changes it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: one ``mirror(_:)`` (at most 4,096 pairs of readouts) and
    /// at most two encodings and hashes of at most 4 walls, 5 beds, 12 seeds and 12 thorns.
    public static func geometryKey(_ level: StandingWaveGardenLevel) -> String {
        var images: [KeyGarden] = [keyGarden(level)]
        if let image = mirror(level) { images.append(keyGarden(image)) }
        return CanonicalJSON.leastFingerprint(images) ?? CanonicalJSON.fingerprint(images[0])
    }

    /// The garden of the geometry key: width, walls, beds, seeds and the thorns sorted by (seed, lo, hi).
    struct KeyGarden: Encodable {
        let width: Int
        let walls: [StandingWaveGardenLevel.Wall]
        let beds: [StandingWaveGardenLevel.Bed]
        let seeds: [StandingWaveGardenLevel.Seed]
        let thorns: [StandingWaveGardenLevel.Thorn]
    }

    /// The key garden of `level`.
    static func keyGarden(_ level: StandingWaveGardenLevel) -> KeyGarden {
        KeyGarden(width: level.width, walls: level.walls, beds: level.beds, seeds: level.seeds,
                  thorns: level.thorns.sorted(by: thornOrder))
    }

    /// The exact mirror image of `level` (research D6; see the file header): X → width − X, walls reversed with
    /// their start positions and lists mirrored (lists re-sorted), beds reversed, seeds reversed and mirrored, each
    /// thorn on the mirrored seed index (seeds − 1 − index) in the level's thorn order; sockets and thorn bands kept
    /// when every allowed mode of every bed is odd and negated (lo … hi → −hi … −lo) when every one is even. Nil for
    /// modes of both parities, a level of more than 4,096 settings, an image the level rules refuse, or an image that
    /// is not exact: some setting whose mirrored setting's heights differ from its own reversed (and negated for even
    /// modes), as at a rounding tie in a bed of length 16, 32, 48, 64 or 80 (spec counterexample 3). Id, budget and
    /// flag are kept.
    ///
    /// Deterministic. Cost: O(walls · |allowed| + beds + seeds + thorns) plus 2 · `settingCount` readouts.
    public static func mirror(_ level: StandingWaveGardenLevel) -> StandingWaveGardenLevel? {
        var odd: Bool = true
        var even: Bool = true
        for bed in level.beds {
            for mode in bed.allowedModes {
                if mode % 2 == 0 { odd = false } else { even = false }
            }
        }
        guard odd != even, level.settingCount <= enumerationLimit,
              let image = reflected(level, negate: even) else { return nil }
        for setting in settings(level) {
            let original: [Int] = heights(level, setting)
            let shown: [Int] = heights(image, reflected(setting, width: level.width))
            var expected: [Int] = []
            for height in original.reversed() { expected.append(even ? -height : height) }
            guard shown == expected else { return nil }
        }
        return image
    }

    /// The mirror image of `level` without the parity and exactness checks of ``mirror(_:)`` (sockets and thorn
    /// bands negated when `negate`); nil when the level rules refuse it.
    static func reflected(_ level: StandingWaveGardenLevel, negate: Bool) -> StandingWaveGardenLevel? {
        let width: Int = level.width
        var walls: [Level.Wall] = []
        for wall in level.walls.reversed() {
            var allowed: [Int] = []
            for position in wall.allowedPositions.reversed() { allowed.append(width - position) }
            walls.append(Level.Wall(position: width - wall.position, allowedPositions: allowed))
        }
        var seeds: [Level.Seed] = []
        for seed in level.seeds.reversed() {
            seeds.append(Level.Seed(position: width - seed.position, lo: negate ? -seed.hi : seed.lo,
                                    hi: negate ? -seed.lo : seed.hi))
        }
        var thorns: [Level.Thorn] = []
        for thorn in level.thorns {
            thorns.append(Level.Thorn(seed: level.seeds.count - 1 - thorn.seed, lo: negate ? -thorn.hi : thorn.lo,
                                      hi: negate ? -thorn.lo : thorn.hi))
        }
        return try? Level(id: level.id, width: width, walls: walls, beds: Array(level.beds.reversed()), seeds: seeds,
                          thorns: thorns, budget: level.budget, certifiedImpossible: level.certifiedImpossible)
    }

    /// `setting` mirrored in a garden of `width`: wall positions width − p in reversed order, modes reversed.
    static func reflected(_ setting: GardenSetting, width: Int) -> GardenSetting {
        var walls: [Int] = []
        for position in setting.walls.reversed() { walls.append(width - position) }
        return GardenSetting(walls: walls, modes: Array(setting.modes.reversed()))
    }

    // MARK: Ideas

    /// The ideas a level uses (spec "Ideas"; see the file header): `wallDial`, `modeDial`, `thorn`, `trough`,
    /// `restingSeed`, `twoWalls`, `bedChange`, `twoModes` and `fourWalls` by their rules; never `practice`.
    ///
    /// Range: any checked level. Deterministic. Cost: O(walls · seeds + beds + thorns).
    public static func ideas(_ level: StandingWaveGardenLevel) -> Set<GardenIdea> {
        var result: Set<GardenIdea> = []
        var wallDials: Int = 0
        for wall in level.walls where wall.isAdjustable {
            wallDials += 1
            guard let first = wall.allowedPositions.first, let last = wall.allowedPositions.last else { continue }
            for seed in level.seeds where first <= seed.position && seed.position <= last {
                result.insert(.bedChange)
            }
        }
        var modeDials: Int = 0
        for bed in level.beds where bed.isAdjustable { modeDials += 1 }
        if wallDials >= 1 { result.insert(.wallDial) }
        if modeDials >= 1 { result.insert(.modeDial) }
        if !level.thorns.isEmpty { result.insert(.thorn) }
        for seed in level.seeds {
            if seed.hi < 0 { result.insert(.trough) }
            if seed.lo <= 0 && 0 <= seed.hi { result.insert(.restingSeed) }
        }
        if wallDials >= 2 { result.insert(.twoWalls) }
        if modeDials >= 2 { result.insert(.twoModes) }
        if level.walls.count >= 4 { result.insert(.fourWalls) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `wallDial`, `modeDial`; band 1
    /// `thorn`, `trough`; band 2 `restingSeed`, `twoWalls`; band 3 `bedChange`, `twoModes`; band 4 `fourWalls`,
    /// `practice`. Deterministic. Cost: O(1).
    static func introduction(of idea: GardenIdea) -> Int {
        switch idea {
        case .wallDial, .modeDial: 0
        case .thorn, .trough: 1
        case .restingSeed, .twoWalls: 2
        case .bedChange, .twoModes: 3
        case .fourWalls, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier: forwards to the shared
    /// `CurriculumIdeas.isTaught` with ``introduction(of:)`` (R03-G11-03). Deterministic. Cost: O(|ideas|).
    static func isTaught(_ ideas: Set<GardenIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: introduction(of:))
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: GardenRecipe
        let witness: GardenWitness
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``GardenCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: GardenCurriculumManifest)
        throws(GardenCurriculumError) -> StandingWaveGardenCurriculum {
        let joined: (entries: [GardenCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: GardenCurriculumError.self,
                band: { (band: Int) throws(GardenCurriculumError)
                    -> (entries: [GardenCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: GardenCurriculumEntry) -> String in Self.geometryKey(entry.level) },
                position: { (entry: GardenCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return StandingWaveGardenCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                            rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation (at most 64 garden and 64 start draws), up to
    /// ``maxRepairs`` + 2 level builds and solves and one acceptance, plus the authored checks, the final builds and
    /// one variety plan of the manifest.
    /// - Throws: ``GardenCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the shared
    ///   filler's shape refusal; ``GardenCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2
    ///   authored recipes; ``GardenCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses
    ///   (its refused field's reason code), that fails acceptance (the rejection key), that uses an idea introduced
    ///   after its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``GardenCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: GardenCurriculumManifest,
                                   band: Int) throws(GardenCurriculumError) -> [GardenCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: GardenCurriculumManifest, band: Int
    ) throws(GardenCurriculumError) -> (entries: [GardenCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: GardenBandShape = manifest.shapes[band]
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: GardenCurriculumManifest.perBand,
            authored: GardenCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: shape.attempts, seed: manifest.seed, as: GardenCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(GardenCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let entries: [GardenCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 60 with moves 1 … 60 and its own slack (never repaired; a recipe with more
    /// than one solving setting fails as "ambiguous"), then its ideas against `band`, and records its key and
    /// fingerprint in `seen` (a known one: "duplicate"). The band shape is never consulted.
    @discardableResult
    static func checkAuthored(_ recipe: GardenRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(GardenCurriculumError) -> Accepted {
        let level: StandingWaveGardenLevel
        do throws(StandingWaveGardenError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: GardenWitness
        switch accept(level, target: recipe.target, moves: 1...solveBudget, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        guard isTaught(ideas(level), band: band) else {
            throw .recipe(index: index, reason: "untaught")
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return Accepted(recipe: recipe, witness: witness)
    }

    /// One generation attempt for band `band`: generate, build, repair, rebuild, accept, the idea check and the
    /// duplicate check; the candidate (order = moves, fingerprint and key of the "swg-key" level at budget 60) or the
    /// rejection key.
    static func candidate(_ shape: GardenBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let fixed: GardenRecipe
        switch repaired(recipe) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: StandingWaveGardenLevel
        do {
            level = try Self.level(from: fixed, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: GardenWitness
        switch accept(level, target: fixed.target, moves: shape.moves, slack: fixed.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard isTaught(ideas(level), band: band) else {
            return .failure(CurriculumRejection(reason: "untaught"))
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: fixed, witness: witness),
                                            order: witness.moveCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids swg-001 …, final budgets moves + slack, world, tier,
    /// witness fields and variety.
    private static func finalEntries(_ manifest: GardenCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(GardenCurriculumError) -> [GardenCurriculumEntry] {
        let perBand: Int = GardenCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [GardenCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: GardenRecipe = ordered[position].recipe
            let witness: GardenWitness = ordered[position].witness
            let level: StandingWaveGardenLevel
            do throws(StandingWaveGardenError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: witness.moveCount + recipe.slack)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            // The stored work is the solver's visited count on the final level; the search does not read the
            // budget, so it equals the accepted witness's work.
            let result: GardenSolverResult
            do throws(GardenSolverError) {
                result = try StandingWaveGardenSolver.solve(level, start: nil, budget: workBudget)
            } catch {
                throw .recipe(index: index, reason: "unverified")
            }
            guard case .solved(let final) = result else { throw .recipe(index: index, reason: "unverified") }
            let world: Int = index / 10 + 1
            entries.append(GardenCurriculumEntry(
                index: index, band: band, world: world, tier: world,
                authored: position < GardenCurriculumManifest.authoredPerBand, level: level, target: witness.target,
                moves: witness.moves, moveCount: witness.moveCount, changedVariables: witness.changedVariables,
                solutionCount: witness.solutionCount, work: final.work, contrast: witness.contrast,
                idea: recipe.idea, note: recipe.note, palette: varieties[index].paletteID,
                variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D10): scope "r03-g10", palettes meadow, tidewater,
    /// dusk, coral and frost; ripple 0.85 … 1.15 (membrane ripple), glow 0.8 … 1.2 (crest glow), seedSize
    /// 0.9 … 1.1 (seed size).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g10", palettes: ["meadow", "tidewater", "dusk", "coral", "frost"],
                                   ranges: [VarietyRange(name: "ripple", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "glow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "seedSize", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    // MARK: Helpers

    /// Whether `shape` can give a checked level at all: walls within 1 … 4; widths within 8 … 96; dials within 1 … 9;
    /// wall dials within 0 … walls.upper and mode dials within 0 … walls.upper + 1; wall lists within 2 … 16; mode
    /// lists within 2 … 6; maxAmplitude within 1 … 4; seeds within 1 … 12; thorns within 0 … 12; half widths within
    /// 0 … 16; moves within 1 … 32.
    static func fits(_ shape: GardenBandShape) -> Bool {
        guard CurriculumText.isWithin(shape.walls, Level.wallRange),
              CurriculumText.isWithin(shape.widths, Level.widthRange),
              CurriculumText.isWithin(shape.dials, 1...maxDials),
              shape.wallDials >= 0, shape.wallDials <= shape.walls.upperBound,
              shape.modeDials >= 0, shape.modeDials <= shape.walls.upperBound + 1,
              CurriculumText.isWithin(shape.wallList, 2...maxWallList),
              CurriculumText.isWithin(shape.modeList, 2...Level.modeRange.upperBound),
              Level.amplitudeRange.contains(shape.maxAmplitude),
              CurriculumText.isWithin(shape.seeds, Level.seedRange),
              CurriculumText.isWithin(shape.thorns, 0...Level.maxThorns),
              CurriculumText.isWithin(shape.halfWidth, 0...maxHalfWidth) else { return false }
        return CurriculumText.isWithin(shape.moves, 1...maxMoves)
    }

    /// The order of thorns: seed, then lo, then hi.
    static func thornOrder(_ a: StandingWaveGardenLevel.Thorn, _ b: StandingWaveGardenLevel.Thorn) -> Bool {
        if a.seed != b.seed { return a.seed < b.seed }
        if a.lo != b.lo { return a.lo < b.lo }
        return a.hi < b.hi
    }

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: StandingWaveGardenLevel, budget: Int) -> StandingWaveGardenLevel? {
        try? StandingWaveGardenLevel(id: level.id, width: level.width, walls: level.walls, beds: level.beds,
                                     seeds: level.seeds, thorns: level.thorns, budget: budget,
                                     certifiedImpossible: level.certifiedImpossible)
    }

    /// `recipe` with `seeds` in place of its own.
    private static func replacing(_ recipe: GardenRecipe, seeds: [StandingWaveGardenLevel.Seed]) -> GardenRecipe {
        GardenRecipe(width: recipe.width, walls: recipe.walls, beds: recipe.beds, seeds: seeds, thorns: recipe.thorns,
                     target: recipe.target, slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }
}
