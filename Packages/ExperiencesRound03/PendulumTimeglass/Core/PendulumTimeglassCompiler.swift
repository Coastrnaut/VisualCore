// PendulumTimeglassCompiler — feature R03-G19-03 T-R03G1903-005, 012 and 017 (agent A) (spec clarifications Q1 … Q9,
// the clarify session of 2026-12-25 ("Draws of one attempt" 1 … 11, the decoder), §Ideas; research D2 … D9; contract
// specs/r03-g19-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Pendulum Timeglass
// curriculum: the exact level of a recipe, the seeded generator that drafts a hidden hold schedule (four hold classes
// per free pendulum, a locked pendulum's holds per slot) and reads the marks off its own run, the draft run helper and
// its level-free judgement (built only of the shared `ShuttleStep`, `TimeglassSchedule.isHeld` and `BodyContact`), the
// first listed toggle and the probe level, the probe from the hidden schedule, the window-and-lock repair through the
// shared `CurriculumRepair.repaired`, the walked start through the shared `PuzzleWalk.walk` and
// `PuzzleReplay.replayed`, the acceptance checks through the shared `CurriculumAcceptance.accept`, the geometry key
// over the identity and the line mirror, the ideas a level uses and the deterministic compilation of a manifest (one
// band of it, or one generated slot of a band) through the shared `CurriculumBandAssembly` and
// `CurriculumBandFiller.fillOne`. Modelled on Wavefront Weaver's compiler (R03-G18-03); every game-free step is the
// shared VisualCore one, never a copy. The hidden-schedule draft with its hold classes, the draft run helper and its
// judgement, the window-and-lock repair, the ideas and the key images with their line mirror are game rules and stay
// here. No relabeling twin exists (pivots strictly increase and every pendulum has its own track; spec fact), so no
// twin test is made.
//
// Generation: spec clarify "Draws of one attempt" 1 … 11 is the single source of the draw order (pattern, loop and T;
// per pendulum the amplitude, the margin or overlap, the offset and the direction; the right margin; the hidden holds;
// before and after; then, after the probe and the repair, which draw nothing, the walk length and one draw per walk
// step). Every draw is `SeededRandom.int(_:)` over an inclusive range, also for a range or list of one value. The draft
// has start = hidden, the shape's slack, no idea and no note, or is `blocked` (no offset left, a guard never reached; a
// width above 24) or `clash` (a contact at a tick 0 … T of the hidden run). A shape the manifest check refuses (an
// empty list, an empty pattern, an amplitude below 1) gives "invalidLevel" before or instead of a draw that could not
// be made.
//
// Probe and repair (Q2 step 7; research D3 … D5): the probe start is the hidden schedule after its first listed toggle
// (the first free pendulum, slot 0); the probe level is the recipe's level ("pt-key", budget 40) at the probe start; a
// probe start that synchronizes is the competitor itself (`ambiguous`), any other refusal "invalidLevel"; otherwise the
// probe solves the probe level from the hidden schedule. The repair compares the competitor's synchronizing tick c with
// the hidden one h, both read level-free with ``draftJudge(_:_:)``: c < h narrows the window's first tick to c + 1, c >
// h its last tick to c − 1, c = h locks the first free pendulum whose holds differ while fewer than "most locked" are
// locked and two or more are free; at most ``maxRepairs`` rounds.
//
// Candidate (Q2 steps 8 and 9, Q4): generate; the repair loop; the walk length `int(walk)` and the walk over the probe
// level from the hidden schedule ("walk"); the level at the walked start ("invalidLevel"); acceptance (`physicalJudge`
// of the hidden schedule "targetFails", then `PendulumTimeglassSolver.solve` within the 4,000,000 work budget, a thrown
// `TimeglassSolverError` "invalidLevel", then the shared verdict with largest budget 40 and the replay
// `PendulumTimeglassReplay.verify` on the level rebuilt with budget moves + slack, the flag kept, a refused rebuild
// "unverified"); the idea gate ("untaught"); the geometry key or the "pt-key" fingerprint already seen ("duplicate").
// Rejection keys, in the order they can arise: blocked, clash, invalidLevel, uncertified, targetFails, unsolvable,
// undecided, ambiguous, walk, invalidLevel, targetFails, invalidLevel, trivial, unsolvable, undecided, uncertified,
// ambiguous, targetFails, outOfBand, overBudget, noContrast, unverified, untaught, duplicate.
//
// Geometry key (Q5; research D8): `CanonicalJSON.leastFingerprint` over two images of the recipe at its hidden
// schedule, the identity and the line mirror: {"loop": L, "pendulums": rows, "width": w, "window": [first, last]}, one
// row per pendulum [pivot, A, offset, direction, mark, locked 0 or 1, then one hold bit per slot of a locked pendulum's
// hidden holds (all 0 for a free pendulum)], rows sorted ascending; the mirror maps pivot p → w − 1 − p, mark m → w − 1
// − m, offset o → −o, direction d → −d (hold bits unchanged). The start, the free pendulums' hidden holds, budget,
// slack, id, idea and note are not keyed.
//
// Ideas (spec §Ideas): `hold` a witness toggle that adds a hold; `release` one that removes a hold; `lock` a locked
// pendulum; `dodge` a start whose `physicalJudge` is a contact; `duet` 2 or more free pendulums; `window` a window of 2
// or more ticks; `trio` 3 or more pendulums; `reach` an amplitude of 3 or more; `quartet` 4 pendulums; `cycle` a loop
// of 5 or more. Introduced (band indices 0 … 4): `hold`, `release`; `lock`, `dodge`; `duet`, `window`; `trio`, `reach`;
// `quartet`, `cycle`.
//
// Compilation (Q5; research D9): per band `CurriculumBandAssembly.assemble` with the 2 authored recipes first in
// written order (the repair loop with 0 rounds (its probe's reasons, "ambiguous"), the "pt-key" level at budget 40 (its
// reason code), acceptance with moves 1 … 12 and the recipe's own slack, the idea check against its band, the seen
// check; refused with `recipe(index:reason:)`; never against the band shape), then the 18 generated levels of the
// shared filler sorted by (moves, fingerprint of the "pt-key" level). The filler calls the candidate closure for
// positions in ascending order and attempts in ascending order, ending a position at its first accepted attempt, so the
// closure counts both and stamps every accepted candidate with its slot (filler position 2 … 19) and attempt (0-based).
// An authored entry's slot is its position 0 or 1, its attempt 0. Ids pt-001 … pt-100 (`CurriculumText.levelID`); final
// budget moves + slack; world index / 10 + 1 and tier equal to the world; palette and variety from
// `LevelVarietyPlanner.planCurriculum` over all levels of the manifest (scope "r03-g19"); `compile` joins the bands
// through `CurriculumBandAssembly.joinBands` with the geometry key and the position (band, index). Integers only in the
// rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Pendulum Timeglass level compiler (see the file header for the rules). A namespace without state: every member
/// is pure and deterministic; the costs are given per member.
public enum PendulumTimeglassCompiler {
    typealias Level = PendulumTimeglassLevel
    typealias Run = PendulumTimeglassRun
    typealias Manifest = TimeglassCurriculumManifest

    /// The solver work budget per acceptance solve and per probe solve: 4,000,000 visited search nodes
    /// (`PendulumTimeglassSolver.defaultBudget`). Range: one fixed value. Cost: O(1). Deterministic.
    public static let workBudget: Int = PendulumTimeglassSolver.defaultBudget

    /// The most repair rounds (window narrowings and locks) per generated candidate: 8.
    /// Range: one fixed value. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 8

    /// The fewest free pendulums that make a level `duet` and that a lock repair leaves room for: 2.
    static let duetPendulums: Int = 2
    /// The fewest pendulums that make a level `trio`: 3.
    static let trioPendulums: Int = 3
    /// The pendulum count of a `quartet` level: 4.
    static let quartetPendulums: Int = 4
    /// The smallest amplitude that makes a level `reach`: 3.
    static let reachAmplitude: Int = 3
    /// The shortest loop that makes a level `cycle`: 5 slots.
    static let cycleLoop: Int = 5
    /// The hold classes a free pendulum's hidden holds are drawn from: none, slots 0 ..< r, slots r ..< loop, every
    /// slot (r = T mod loop).
    static let holdClasses: Int = 4

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its width, pendulums, marks, loop, locked pendulums and
    /// window as given, the horizon the window's last tick and the start holds the recipe's start. The hidden schedule
    /// is not read (``accept(_:target:moves:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply (a window without two entries gives horizon 0 and is refused).
    /// Deterministic. Cost: one level validation (O(n² + loop · n), at most 4 pendulums and 8 slots) and one physical
    /// judgement of the start (at most 480 shuttle steps).
    /// - Throws: the first ``PendulumTimeglassError`` of the level initializer (`startSolved` when the start
    ///   synchronizes).
    public static func level(from recipe: TimeglassRecipe, id: String,
                             budget: Int) throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        try build(recipe, start: recipe.start, id: id, budget: budget)
    }

    /// The level of `recipe` whose start holds are `start` (instead of the recipe's start), with `id` and `budget`:
    /// the probe level and the walked start build through it.
    static func build(_ recipe: TimeglassRecipe, start: TimeglassSchedule, id: String,
                      budget: Int) throws(PendulumTimeglassError) -> PendulumTimeglassLevel {
        let horizon: Int = recipe.window.count == 2 ? recipe.window[1] : 0
        return try PendulumTimeglassLevel(id: id, width: recipe.width, pivots: recipe.pivots,
                                          amplitudes: recipe.amplitudes, offsets: recipe.offsets,
                                          directions: recipe.directions, marks: recipe.marks, loop: recipe.loop,
                                          startHolds: start.holds, locked: recipe.locked, horizon: horizon,
                                          window: recipe.window, budget: budget)
    }

    /// `recipe` with another window, locked list and/or start; everything else kept.
    static func copy(_ recipe: TimeglassRecipe, window: [Int]? = nil, locked: [Int]? = nil,
                     start: TimeglassSchedule? = nil) -> TimeglassRecipe {
        TimeglassRecipe(width: recipe.width, pivots: recipe.pivots, amplitudes: recipe.amplitudes,
                        offsets: recipe.offsets, directions: recipe.directions, marks: recipe.marks,
                        loop: recipe.loop, window: window ?? recipe.window, locked: locked ?? recipe.locked,
                        hidden: recipe.hidden, start: start ?? recipe.start, slack: recipe.slack, idea: recipe.idea,
                        note: recipe.note)
    }

    /// The recipe of a catalog entry: the level's lists, window and locked pendulums, the entry's target as the hidden
    /// schedule, the level's start schedule as the start, the slack budget − moves, its idea and note. Its geometry key
    /// and "pt-key" level are those the compilation saw.
    static func recipe(of entry: TimeglassCurriculumEntry) -> TimeglassRecipe {
        let level: PendulumTimeglassLevel = entry.level
        return TimeglassRecipe(width: level.width, pivots: level.pivots, amplitudes: level.amplitudes,
                               offsets: level.offsets, directions: level.directions, marks: level.marks,
                               loop: level.loop, window: level.window, locked: level.locked, hidden: entry.target,
                               start: level.startSchedule, slack: level.budget - entry.moveCount, idea: entry.idea,
                               note: entry.note)
    }

    // MARK: Level-free helpers (research D2, D3)

    /// Whether `recipe` has the shape every level-free helper needs: 1 or more pendulums with one pivot, amplitude,
    /// offset, direction and mark each, a loop of at least 1, exactly `loop` slots in the hidden schedule, a window of
    /// two ticks and locked indices naming pendulums.
    static func isWellFormed(_ recipe: TimeglassRecipe) -> Bool {
        let count: Int = recipe.pivots.count
        guard count >= 1, recipe.amplitudes.count == count, recipe.offsets.count == count,
              recipe.directions.count == count, recipe.marks.count == count else { return false }
        guard recipe.loop >= 1, recipe.hidden.holds.count == recipe.loop, recipe.window.count == 2 else {
            return false
        }
        for pendulum in recipe.locked where pendulum < 0 || pendulum >= count { return false }
        return true
    }

    /// The free pendulums of `recipe`: the indices 0 ..< pendulums not listed in `locked`, ascending.
    static func freePendulums(_ recipe: TimeglassRecipe) -> [Int] {
        var result: [Int] = []
        for pendulum in 0..<recipe.pivots.count where !recipe.locked.contains(pendulum) { result.append(pendulum) }
        return result
    }

    /// The domain vector of `schedule` over `recipe` in `PendulumTimeglassRun.domainSizes` order: per free pendulum
    /// ascending, per slot ascending, 1 when the pendulum is held in that slot. Nil when the recipe is not well formed
    /// or the schedule has another slot count.
    ///
    /// Deterministic. Cost: O(free · loop · slot length).
    static func values(_ recipe: TimeglassRecipe, _ schedule: TimeglassSchedule) -> [Int]? {
        guard isWellFormed(recipe), schedule.holds.count == recipe.loop else { return nil }
        var result: [Int] = []
        for pendulum in freePendulums(recipe) {
            for slot in 0..<recipe.loop { result.append(schedule.holds[slot].contains(pendulum) ? 1 : 0) }
        }
        return result
    }

    /// The domain vector of the hidden schedule of `recipe` (the probe's goal); nil as ``values(_:_:)``.
    static func goal(_ recipe: TimeglassRecipe) -> [Int]? {
        values(recipe, recipe.hidden)
    }

    /// The schedule of the domain vector `values` over `recipe` (the inverse of ``values(_:_:)``): every slot holds the
    /// locked pendulums of the hidden schedule's slot and each free pendulum whose value for that slot is 1, sorted.
    /// Nil unless `values` has one entry per variable, each 0 or 1, or when the recipe is not well formed.
    ///
    /// Deterministic. Cost: O(pendulums · loop).
    static func schedule(_ recipe: TimeglassRecipe, values: [Int]) -> TimeglassSchedule? {
        guard isWellFormed(recipe) else { return nil }
        let free: [Int] = freePendulums(recipe)
        let loop: Int = recipe.loop
        guard values.count == free.count * loop else { return nil }
        for value in values where value != 0 && value != 1 { return nil }
        var holds: [[Int]] = []
        for slot in 0..<loop {
            var listed: [Int] = []
            for pendulum in recipe.hidden.holds[slot] where recipe.locked.contains(pendulum) { listed.append(pendulum) }
            for index in 0..<free.count where values[index * loop + slot] == 1 { listed.append(free[index]) }
            holds.append(listed.sorted())
        }
        return TimeglassSchedule(holds: holds)
    }

    /// Every bob's position at ticks 0 … `last` of the draft run (research D2): row 0 the pivots plus the offsets, then
    /// per tick t every pendulum k with `!schedule.isHeld(k, atTick: t, loop: loop)` takes one shared
    /// `ShuttleStep.stepped()`. Equal to `PendulumTimeglassRun.positions` of any level with these lists, loop and a
    /// horizon of at least `last` on its rows 0 … `last`. Nil when the lists differ in length, a pendulum's values form
    /// no `ShuttleStep` or `last` is negative.
    ///
    /// Deterministic. Cost: O(last · pendulums · slot length), at most 480 shuttle steps for a level's horizon.
    static func draftPositions(pivots: [Int], amplitudes: [Int], offsets: [Int], directions: [Int], loop: Int,
                               schedule: TimeglassSchedule, through last: Int) -> [[Int]]? {
        let count: Int = pivots.count
        guard amplitudes.count == count, offsets.count == count, directions.count == count, last >= 0 else {
            return nil
        }
        var shuttles: [ShuttleStep] = []
        var row: [Int] = []
        for pendulum in 0..<count {
            guard let shuttle = ShuttleStep(amplitude: amplitudes[pendulum], offset: offsets[pendulum],
                                            direction: directions[pendulum]) else { return nil }
            shuttles.append(shuttle)
            row.append(pivots[pendulum] + shuttle.offset)
        }
        var rows: [[Int]] = [row]
        for tick in 0..<last {
            for pendulum in 0..<count where !schedule.isHeld(pendulum, atTick: tick, loop: loop) {
                shuttles[pendulum] = shuttles[pendulum].stepped()
                row[pendulum] = pivots[pendulum] + shuttles[pendulum].offset
            }
            rows.append(row)
        }
        return rows
    }

    /// The level-free judgement of `schedule` over `recipe` (research D3): over ``draftPositions(pivots:amplitudes:
    /// offsets:directions:loop:schedule:through:)`` through the window's last tick, scanning ticks 0 … last, the first
    /// `BodyContact.first` gives `.contact(tick, first, second)`, else the first tick inside the window with every bob
    /// on its mark gives `.synced(tick)`, else `.unsynced` at the end (the run's judgement order; never `.impossible`).
    /// Equal to `PendulumTimeglassRun.physicalJudge` of the recipe's level for every schedule. `.unsynced` for a recipe
    /// that is not well formed.
    ///
    /// Deterministic. Cost: one draft run and O(ticks · pendulums²) pair tests.
    static func draftJudge(_ recipe: TimeglassRecipe, _ schedule: TimeglassSchedule) -> TimeglassJudgement {
        guard isWellFormed(recipe),
              let rows = draftPositions(pivots: recipe.pivots, amplitudes: recipe.amplitudes,
                                        offsets: recipe.offsets, directions: recipe.directions, loop: recipe.loop,
                                        schedule: schedule, through: recipe.window[1]) else { return .unsynced }
        for tick in 0..<rows.count {
            let previous: [Int]? = tick > 0 ? rows[tick - 1] : nil
            if let touch = BodyContact.first(previous: previous, current: rows[tick]) {
                return .contact(tick: tick, first: touch.first, second: touch.second)
            }
            if tick >= recipe.window[0], rows[tick] == recipe.marks { return .synced(tick: tick) }
        }
        return .unsynced
    }

    /// The synchronizing tick of `schedule` over `recipe` (``draftJudge(_:_:)`` `.synced(tick)`); nil otherwise.
    static func syncTick(_ recipe: TimeglassRecipe, _ schedule: TimeglassSchedule) -> Int? {
        if case .synced(let tick) = draftJudge(recipe, schedule) { return tick }
        return nil
    }

    // MARK: Generation

    /// A random draft within `shape` (spec clarify "Draws of one attempt" 1 … 8; see the file header), drawing only
    /// from `random`: the recipe (start = hidden, the shape's slack, no idea, no note) or the first rejection
    /// ("blocked", "clash"; "invalidLevel" only for a shape the manifest check refuses).
    ///
    /// Pivots strictly increase; every offset is free of the earlier start positions; no direction points outward at
    /// an end; the marks are the positions at T of a hidden run without contact at ticks 0 … T, so they are distinct.
    /// Deterministic: the same shape and generator state give the same result and leave the same state (3 + 4 ·
    /// pendulums + 1 + free + loop · locked + 2 draws for a full draft, 2 fewer for `clash`). Cost: O(pendulums ·
    /// amplitude) per pendulum plus one draft run of T ticks.
    static func draft(_ shape: TimeglassBandShape,
                      random: inout SeededRandom) -> Result<TimeglassRecipe, CurriculumRejection> {
        guard !shape.patterns.isEmpty, !shape.loops.isEmpty, shape.amplitudes.lowerBound >= 1 else {
            return .failure(reject("invalidLevel"))
        }
        // (1 … 3) Pattern, loop and the synchronizing tick T.
        let pattern: [TimeglassRole] = shape.patterns[random.int(0...(shape.patterns.count - 1))]
        let loop: Int = shape.loops[random.int(0...(shape.loops.count - 1))]
        let ticks: Int = random.int(shape.ticks)
        guard !pattern.isEmpty, loop >= 1, ticks >= 0 else { return .failure(reject("invalidLevel")) }
        // (4) Per pendulum: amplitude, margin or overlap, offset, direction.
        var pivots: [Int] = []
        var amplitudes: [Int] = []
        var offsets: [Int] = []
        var directions: [Int] = []
        var taken: [Int] = []
        for index in 0..<pattern.count {
            let amplitude: Int = random.int(shape.amplitudes)
            let pivot: Int
            if index == 0 {
                pivot = amplitude + random.int(shape.margin)
            } else {
                pivot = pivots[index - 1] + amplitudes[index - 1] + amplitude + 1 - random.int(shape.overlap)
            }
            var offsetList: [Int] = []
            for offset in -amplitude...amplitude where !taken.contains(pivot + offset) { offsetList.append(offset) }
            guard !offsetList.isEmpty else { return .failure(reject("blocked")) }
            let offset: Int = offsetList[random.int(0...(offsetList.count - 1))]
            var directionList: [Int] = []
            for direction in [1, -1] {
                let outward: Bool = (offset == amplitude && direction == 1) || (offset == -amplitude && direction == -1)
                if !outward { directionList.append(direction) }
            }
            let direction: Int = directionList[random.int(0...(directionList.count - 1))]
            pivots.append(pivot)
            amplitudes.append(amplitude)
            offsets.append(offset)
            directions.append(direction)
            taken.append(pivot + offset)
        }
        // (5) The right margin and the width.
        let lastIndex: Int = pattern.count - 1
        let width: Int = pivots[lastIndex] + amplitudes[lastIndex] + 1 + random.int(shape.margin)
        guard width <= PendulumTimeglassLevel.maxWidth else { return .failure(reject("blocked")) }
        // (6) The hidden holds: a locked pendulum per slot ascending, a free one its class.
        let remainder: Int = ticks % loop
        var locked: [Int] = []
        var holds: [[Int]] = Array(repeating: [], count: loop)
        for index in 0..<pattern.count {
            var slots: [Int] = []
            if pattern[index].isLocked {
                locked.append(index)
                for slot in 0..<loop where random.int(0...1) == 1 { slots.append(slot) }
            } else {
                switch random.int(0...(holdClasses - 1)) {
                case 0: slots = []
                case 1: slots = Array(0..<remainder)
                case 2: slots = Array(remainder..<loop)
                default: slots = Array(0..<loop)
                }
            }
            for slot in slots { holds[slot].append(index) }
        }
        let hidden: TimeglassSchedule = TimeglassSchedule(holds: holds)
        // (7) The clash test and the marks (no draw).
        guard let rows = draftPositions(pivots: pivots, amplitudes: amplitudes, offsets: offsets,
                                        directions: directions, loop: loop, schedule: hidden, through: ticks) else {
            return .failure(reject("invalidLevel"))
        }
        for tick in 0...ticks {
            let previous: [Int]? = tick > 0 ? rows[tick - 1] : nil
            if BodyContact.first(previous: previous, current: rows[tick]) != nil { return .failure(reject("clash")) }
        }
        let marks: [Int] = rows[ticks]
        // (8) The window.
        let first: Int = ticks - random.int(shape.before)
        let last: Int = ticks + random.int(shape.after)
        return .success(TimeglassRecipe(width: width, pivots: pivots, amplitudes: amplitudes, offsets: offsets,
                                        directions: directions, marks: marks, loop: loop, window: [first, last],
                                        locked: locked, hidden: hidden, start: hidden, slack: shape.slack, idea: nil,
                                        note: nil))
    }

    /// A random recipe within `shape`, drawing only from `random` in the fixed order of spec clarify "Draws of one
    /// attempt" 1 … 8: the draft (start = hidden, the shape's slack, no idea and no note) or its rejection ("blocked",
    /// "clash"; "invalidLevel" only for a shape the manifest check refuses). No twin test follows (no relabeling twin
    /// exists, spec fact), so this equals the draft.
    ///
    /// Range: any shape. Deterministic: the same shape and generator state give the same result and leave the same
    /// state. Cost: the draft, O(pendulums · amplitude) plus one run of at most 120 ticks of at most 4 pendulums.
    public static func generate(_ shape: TimeglassBandShape,
                                random: inout SeededRandom) -> Result<TimeglassRecipe, CurriculumRejection> {
        draft(shape, random: &random)
    }

    // MARK: Probe (research D4)

    /// The first listed toggle of `recipe` (`PendulumTimeglassRun.moves` order): the first free pendulum, slot 0. Nil
    /// for a recipe without a free pendulum or without a slot.
    static func firstToggle(_ recipe: TimeglassRecipe) -> TimeglassToggle? {
        guard recipe.loop >= 1, let pendulum = freePendulums(recipe).first else { return nil }
        return TimeglassToggle(pendulum: pendulum, slot: 0)
    }

    /// The probe start of `recipe`: its hidden schedule with ``firstToggle(_:)`` applied (the pendulum added to slot
    /// 0 when absent, removed when present, the list kept sorted); nil without a first toggle or a slot 0.
    static func probeStart(_ recipe: TimeglassRecipe) -> TimeglassSchedule? {
        guard let toggle = firstToggle(recipe), !recipe.hidden.holds.isEmpty else { return nil }
        var holds: [[Int]] = recipe.hidden.holds
        let current: [Int] = holds[toggle.slot]
        if current.contains(toggle.pendulum) {
            holds[toggle.slot] = current.filter { (pendulum: Int) -> Bool in pendulum != toggle.pendulum }
        } else {
            holds[toggle.slot] = (current + [toggle.pendulum]).sorted()
        }
        return TimeglassSchedule(holds: holds)
    }

    /// The probe level of a recipe, or the probe start that synchronizes (so the level refuses it).
    enum ProbeLevel: Sendable {
        /// The "pt-key" level at budget 40 built at the probe start.
        case built(PendulumTimeglassLevel)
        /// The probe start, which synchronizes (`startSolved`): a competitor of the hidden schedule itself.
        case synchronizing(TimeglassSchedule)
    }

    /// The probe level of `recipe`: its "pt-key" level at budget 40 built at ``probeStart(_:)`` (`.built`); a
    /// `startSolved` refusal gives `.synchronizing(probeStart)`; any other refusal, or no probe start, "invalidLevel".
    static func probeLevel(_ recipe: TimeglassRecipe) -> Result<ProbeLevel, CurriculumRejection> {
        guard let start = probeStart(recipe) else { return .failure(reject("invalidLevel")) }
        do throws(PendulumTimeglassError) {
            return .success(.built(try build(recipe, start: start, id: Manifest.keyID, budget: Manifest.keyBudget)))
        } catch {
            if error.code == .startSolved { return .success(.synchronizing(start)) }
            return .failure(reject("invalidLevel"))
        }
    }

    /// One repair round's probe (spec clarify Q2 step 7; research D4): `.synchronizing(s)` gives `ambiguous(goal: the
    /// hidden domain vector, solutions: [s's vector])` (either vector nil "invalidLevel"); `.built(level)` solves the
    /// level from the hidden schedule within ``workBudget`` (a thrown error "invalidLevel"): `trivial` with a
    /// certificate and one solution `settled`; `trivial` with more `ambiguous(goal:solutions:)` with the certificate's
    /// solutions; `trivial` without a certificate "uncertified"; `solved` "targetFails"; `unsolvable` "unsolvable";
    /// `undecided` "undecided". The probe level's "invalidLevel" passes through.
    ///
    /// Deterministic. Cost: one level validation and at most one solve (at most 2^(free · loop + 1) − 1 nodes).
    static func probe(_ recipe: TimeglassRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        let level: PendulumTimeglassLevel
        switch probeLevel(recipe) {
        case .failure(let rejection):
            return .failure(rejection)
        case .success(.synchronizing(let start)):
            guard let center = goal(recipe), let rival = values(recipe, start) else {
                return .failure(reject("invalidLevel"))
            }
            return .success(.ambiguous(goal: center, solutions: [rival]))
        case .success(.built(let found)):
            level = found
        }
        let result: TimeglassSolverResult
        do throws(TimeglassSolverError) {
            result = try PendulumTimeglassSolver.solve(level, start: recipe.hidden, budget: workBudget)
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
        case .unsolvable:
            return .failure(reject("unsolvable"))
        case .undecided:
            return .failure(reject("undecided"))
        }
    }

    // MARK: Repair (research D5)

    /// `recipe` with its window narrowed or one more pendulum locked so that `competitor` no longer synchronizes while
    /// the hidden schedule still does at its own tick h (research D5; spec clarify Q2 step 7), with c the competitor's
    /// ``draftJudge(_:_:)`` tick: c < h sets the window's first tick to c + 1; c > h sets its last tick (and so the
    /// horizon) to c − 1; c = h, while fewer than `mostLocked` pendulums are locked and two or more are free, locks the
    /// first free pendulum (ascending) whose holds differ between the competitor and the hidden schedule (its hidden
    /// holds become level data). Nil when the competitor is not a full schedule of the recipe (``values(_:_:)`` nil) or
    /// equals the hidden schedule, when either does not synchronize under ``draftJudge(_:_:)``, or when c = h and no
    /// lock is allowed. Everything else is kept.
    ///
    /// Range: any recipe and schedule; `mostLocked` any `Int` (0 … 3 for a checked shape). Deterministic (no random
    /// source). Cost: two draft judgements (O(ticks · pendulums²)) and one scan of the free pendulums' holds.
    public static func repair(_ recipe: TimeglassRecipe, competitor: TimeglassSchedule,
                              mostLocked: Int) -> TimeglassRecipe? {
        guard let rival = values(recipe, competitor), let center = goal(recipe), competitor != recipe.hidden,
              let challenger = syncTick(recipe, competitor), let own = syncTick(recipe, recipe.hidden) else {
            return nil
        }
        if challenger < own { return copy(recipe, window: [challenger + 1, recipe.window[1]]) }
        if challenger > own { return copy(recipe, window: [recipe.window[0], challenger - 1]) }
        let free: [Int] = freePendulums(recipe)
        guard recipe.locked.count < mostLocked, free.count >= duetPendulums else { return nil }
        let loop: Int = recipe.loop
        for index in 0..<free.count where rival[(index * loop)..<((index + 1) * loop)]
            != center[(index * loop)..<((index + 1) * loop)] {
            return copy(recipe, locked: (recipe.locked + [free[index]]).sorted())
        }
        return nil
    }

    /// A recipe after the repair loop, the number of rounds it took and the kind of each round.
    struct Repaired: Sendable {
        /// The settled recipe.
        let recipe: TimeglassRecipe
        /// The repair rounds made, 0 … the loop's limit.
        let rounds: Int
        /// The kind of each round in order: "first" (window first tick), "last" (window last tick) or "lock".
        let kinds: [String]
    }

    /// `recipe` after the repair rounds (see the file header) through the shared `CurriculumRepair.repaired` with
    /// `maxRounds` rounds (default ``maxRepairs``), the probe ``probe(_:)`` and
    /// ``repair(_:competitor:mostLocked:)``, the competitor's domain vector (the shared `CurriculumDraw.competitor`)
    /// read back with the level-free ``schedule(_:values:)``; the rounds made and their kinds.
    ///
    /// Deterministic (no random source). Cost: at most `maxRounds` + 1 probes (each one level validation and one solve)
    /// and `maxRounds` repairs.
    static func repaired(_ recipe: TimeglassRecipe, mostLocked: Int,
                         maxRounds: Int = maxRepairs) -> Result<Repaired, CurriculumRejection> {
        var rounds: Int = 0
        var kinds: [String] = []
        let settled: Result<TimeglassRecipe, CurriculumRejection> = CurriculumRepair.repaired(
            recipe, maxRounds: maxRounds,
            probe: { (current: TimeglassRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: TimeglassRecipe, competitor: [Int]) -> TimeglassRecipe? in
                guard let rival = Self.schedule(current, values: competitor),
                      let fixed = Self.repair(current, competitor: rival, mostLocked: mostLocked) else {
                    return nil
                }
                rounds += 1
                if fixed.window.first != current.window.first {
                    kinds.append("first")
                } else if fixed.window.last != current.window.last {
                    kinds.append("last")
                } else {
                    kinds.append("lock")
                }
                return fixed
            })
        switch settled {
        case .success(let found): return .success(Repaired(recipe: found, rounds: rounds, kinds: kinds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    // MARK: Start (research D6)

    /// `recipe` with its start walked from the hidden schedule (research D6): the walk length `int(walk)`, then
    /// `PuzzleWalk.walk` over `PendulumTimeglassPuzzle(level: probeLevel)` from the hidden schedule (one `int` draw per
    /// step over the listed toggles whose schedule is not the one before the last toggle; nil "walk"), then
    /// `PuzzleReplay.replayed` from the hidden schedule (nil "walk", unreachable). The probe level is always built for
    /// a settled recipe; otherwise "invalidLevel" (or its own rejection) after the length draw.
    ///
    /// Deterministic: 1 + steps `int` draws at most. Cost: one level validation and O(steps · 32) toggle applications.
    static func started(_ recipe: TimeglassRecipe, walk: ClosedRange<Int>,
                        random: inout SeededRandom) -> Result<TimeglassRecipe, CurriculumRejection> {
        let steps: Int = random.int(walk)
        let level: PendulumTimeglassLevel
        switch probeLevel(recipe) {
        case .success(.built(let found)): level = found
        case .success(.synchronizing): return .failure(reject("invalidLevel"))
        case .failure(let rejection): return .failure(rejection)
        }
        let puzzle: PendulumTimeglassPuzzle = PendulumTimeglassPuzzle(level: level)
        guard let moves = PuzzleWalk.walk(puzzle, from: recipe.hidden, steps: steps, random: &random) else {
            return .failure(reject("walk"))
        }
        guard let start = PuzzleReplay.replayed(puzzle, moves: moves, from: recipe.hidden) else {
            return .failure(reject("walk"))
        }
        return .success(copy(recipe, start: start))
    }

    // MARK: Acceptance (research D7)

    /// The acceptance checks of a candidate level in order (spec clarify Q4; research D7; see the file header): the
    /// accepted witness, or the rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable",
    /// "undecided", "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The idea and
    /// duplicate checks need the band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any schedule (one that `physicalJudge` does not synchronize is "targetFails",
    /// before any solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 40 does not replay:
    /// "unverified"). Deterministic. Cost: one judgement, one solve from the level's start within ``workBudget`` (at
    /// most 2^(free · loop + 1) − 1 nodes), at most one level validation and one replay.
    public static func accept(_ level: PendulumTimeglassLevel, target: TimeglassSchedule, moves: ClosedRange<Int>,
                              slack: Int) -> Result<TimeglassWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel"; a budget below the search's size gives the shared "undecided").
    static func accept(_ level: PendulumTimeglassLevel, target: TimeglassSchedule, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<TimeglassWitness, CurriculumRejection> {
        guard case .synced = Run.physicalJudge(level, target) else { return .failure(reject("targetFails")) }
        let result: TimeglassSolverResult
        do throws(TimeglassSolverError) {
            result = try PendulumTimeglassSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: TimeglassWitness?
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
            summary: { (found: TimeglassWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: Manifest.keyBudget,
            replays: { (found: TimeglassWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return PendulumTimeglassReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key (research D8)

    /// One image of a recipe at its hidden schedule for the geometry key (keys sorted by the canonical encoder).
    struct KeyImage: Encodable, Equatable, Sendable {
        /// The loop length.
        let loop: Int
        /// One row per pendulum [pivot, A, offset, direction, mark, locked 0 or 1, one hold bit per slot (a locked
        /// pendulum's hidden holds; all 0 for a free one)], sorted ascending.
        let pendulums: [[Int]]
        /// The line's width.
        let width: Int
        /// The window [first, last] (the horizon is its last tick).
        let window: [Int]
    }

    /// The image of `recipe` at its hidden schedule (see the file header): the identity, or the line mirror (pivot
    /// p → w − 1 − p, mark m → w − 1 − m, offset o → −o, direction d → −d; hold bits unchanged). A list shorter than
    /// the pivots reads 0 for a missing entry; a missing slot holds nothing.
    static func keyImage(_ recipe: TimeglassRecipe, mirrored: Bool) -> KeyImage {
        let width: Int = recipe.width
        var rows: [[Int]] = []
        for pendulum in 0..<recipe.pivots.count {
            let isLocked: Bool = recipe.locked.contains(pendulum)
            var pivot: Int = entry(recipe.pivots, pendulum)
            var offset: Int = entry(recipe.offsets, pendulum)
            var direction: Int = entry(recipe.directions, pendulum)
            var mark: Int = entry(recipe.marks, pendulum)
            if mirrored {
                pivot = width - 1 - pivot
                offset = -offset
                direction = -direction
                mark = width - 1 - mark
            }
            var row: [Int] = [pivot, entry(recipe.amplitudes, pendulum), offset, direction, mark, isLocked ? 1 : 0]
            for slot in 0..<max(0, recipe.loop) {
                let held: Bool = slot < recipe.hidden.holds.count && recipe.hidden.holds[slot].contains(pendulum)
                row.append(isLocked && held ? 1 : 0)
            }
            rows.append(row)
        }
        let sorted: [[Int]] = rows.sorted { (left: [Int], right: [Int]) -> Bool in
            left.lexicographicallyPrecedes(right)
        }
        return KeyImage(loop: recipe.loop, pendulums: sorted, width: width, window: recipe.window)
    }

    /// The geometry key of `recipe` (spec clarify Q5; research D8; see the file header): the least `CanonicalJSON`
    /// fingerprint over its identity and line-mirror images at the hidden schedule. Recipes that differ only in the
    /// line mirror, the order of the pendulums, the start, the free pendulums' hidden holds, slack, idea or note share
    /// it; a moved pivot or mark, another amplitude, offset, direction, window, loop, width, lock flag or locked hold
    /// bit changes it.
    ///
    /// Range: any recipe (a missing list entry is keyed as 0). Deterministic (64 lowercase hex characters). Cost: 2
    /// images, each O(pendulums · loop + pendulums log pendulums) to build plus one encoding and one SHA-256.
    public static func geometryKey(_ recipe: TimeglassRecipe) -> String {
        let identity: KeyImage = keyImage(recipe, mirrored: false)
        let mirror: KeyImage = keyImage(recipe, mirrored: true)
        return CanonicalJSON.leastFingerprint([identity, mirror]) ?? CanonicalJSON.fingerprint(identity)
    }

    /// `list[index]`, or 0 outside the list.
    static func entry(_ list: [Int], _ index: Int) -> Int {
        index >= 0 && index < list.count ? list[index] : 0
    }

    /// The seen-set strings of a catalog entry, as the compilation recorded them: its geometry key, then the
    /// fingerprint of its "pt-key" level at budget 40 (left out when that level is refused).
    static func seenKeys(of entry: TimeglassCurriculumEntry) -> [String] {
        let keyed: TimeglassRecipe = Self.recipe(of: entry)
        var result: [String] = [geometryKey(keyed)]
        if let keyLevel = try? Self.level(from: keyed, id: Manifest.keyID, budget: Manifest.keyBudget) {
            result.append(keyLevel.fingerprint)
        }
        return result
    }

    // MARK: Ideas

    /// The ideas a level uses (spec §Ideas; see the file header): `hold` and `release` from `witness`'s toggles against
    /// the level's start holds, `lock`, `dodge`, `duet`, `window`, `trio`, `reach`, `quartet` and `cycle` from the
    /// level.
    ///
    /// Range: any checked level and any witness (a toggle of a slot outside the start holds counts as `hold`).
    /// Deterministic. Cost: O(moves · slot length) plus one physical judgement of the start (at most 480 shuttle
    /// steps).
    public static func ideas(_ level: PendulumTimeglassLevel, witness: TimeglassWitness) -> Set<TimeglassIdea> {
        var result: Set<TimeglassIdea> = []
        for toggle in witness.moves {
            let present: Bool = toggle.slot >= 0 && toggle.slot < level.startHolds.count
                && level.startHolds[toggle.slot].contains(toggle.pendulum)
            result.insert(present ? .release : .hold)
        }
        if !level.locked.isEmpty { result.insert(.lock) }
        if case .contact = Run.physicalJudge(level, level.startSchedule) { result.insert(.dodge) }
        if level.freePendulums.count >= duetPendulums { result.insert(.duet) }
        if level.window.count == 2, level.window[1] > level.window[0] { result.insert(.window) }
        if level.pendulumCount >= trioPendulums { result.insert(.trio) }
        if (level.amplitudes.max() ?? 0) >= reachAmplitude { result.insert(.reach) }
        if level.pendulumCount >= quartetPendulums { result.insert(.quartet) }
        if level.loop >= cycleLoop { result.insert(.cycle) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec §Ideas): band 0 `hold`, `release`; band 1 `lock`,
    /// `dodge`; band 2 `duet`, `window`; band 3 `trio`, `reach`; band 4 `quartet`, `cycle`. Deterministic. Cost: O(1).
    static func introduction(of idea: TimeglassIdea) -> Int {
        switch idea {
        case .hold, .release: 0
        case .lock, .dodge: 1
        case .duet, .window: 2
        case .trio, .reach: 3
        case .quartet, .cycle: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<TimeglassIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: TimeglassIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its settled recipe (with its walked start), witness, repair rounds, slot
    /// (filler position, or the authored position) and accepted attempt (0 for authored levels).
    struct Accepted: Sendable {
        /// The settled recipe with its start.
        let recipe: TimeglassRecipe
        /// The acceptance witness (found on the "pt-key" level; the solver reads neither id nor budget).
        let witness: TimeglassWitness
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
    ///   ``TimeglassCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: TimeglassCurriculumManifest)
        throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum {
        try compile(manifest, onBand: { (_: Int, _: [String: Int]) -> Void in })
    }

    /// ``compile(_:)`` calling `onBand` with each band's index and rejection counts as the band finishes (the probe
    /// test's progress lines); the result is the same.
    static func compile(_ manifest: TimeglassCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(TimeglassCurriculumError) -> PendulumTimeglassCurriculum {
        let joined: (entries: [TimeglassCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: TimeglassCurriculumError.self,
                band: { (band: Int) throws(TimeglassCurriculumError)
                    -> (entries: [TimeglassCurriculumEntry], rejections: [String: Int]) in
                    let part: (entries: [TimeglassCurriculumEntry], rejections: [String: Int]) =
                        try Self.compileDetailed(manifest, band: band)
                    onBand(band, part.rejections)
                    return part
                },
                key: { (entry: TimeglassCurriculumEntry) -> String in
                    Self.geometryKey(Self.recipe(of: entry))
                },
                position: { (entry: TimeglassCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return PendulumTimeglassCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                           rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier, slot, attempt, repairs, palette and variety
    /// exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any `Int` (outside the manifest refused). Deterministic; depends only on the
    /// manifest and `band` (seeds from global level indices). Cost: at most (perBand − 2) · attempts candidates, each
    /// one draft, up to ``maxRepairs`` + 1 probes (one solve each), one walk, one acceptance solve and one geometry key
    /// (2 images), plus the authored checks, the final builds and one variety plan.
    /// - Throws: ``TimeglassCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the
    ///   shared filler's shape refusal; ``TimeglassCurriculumError/manifest(_:)`` ("authored") when the band has fewer
    ///   than 2 authored recipes; ``TimeglassCurriculumError/recipe(index:reason:)`` for an authored recipe whose probe
    ///   fails or finds a second synchronizing schedule (the probe's key, "ambiguous"), that the level refuses (its
    ///   refused field's reason code), that fails acceptance (the rejection key), that uses an idea introduced after
    ///   its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``TimeglassCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: TimeglassCurriculumManifest,
                                   band: Int) throws(TimeglassCurriculumError) -> [TimeglassCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels (see the file header for how each generated
    /// candidate is stamped with its slot and attempt).
    static func compileDetailed(
        _ manifest: TimeglassCurriculumManifest, band: Int
    ) throws(TimeglassCurriculumError) -> (entries: [TimeglassCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: TimeglassBandShape = manifest.shapes[band]
        let authored: Int = Manifest.authoredPerBand
        var slot: Int = authored
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: authored, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: TimeglassCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(TimeglassCurriculumError) -> Accepted in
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
        let entries: [TimeglassCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Compiles the single generated slot `slot` (2 … 19) of band `band` through the shared
    /// `CurriculumBandFiller.fillOne` with the seen set `seen` (the band's authored keys and "pt-key" fingerprints plus
    /// those of the generated entries of earlier slots, ``seenKeys(of:)``), exactly as the band compilation fills it
    /// (research D9).
    ///
    /// The entry is finalized at the slot's filler index band · 20 + slot (id, budget, world, tier, palette and variety
    /// of that index), because its final index depends on the sort of the whole band; ``placed(_:manifest:index:)``
    /// moves it to the index the stored catalog gives it, after which it equals the stored entry. Range: any checked
    /// manifest, any band and slot (outside refused). Deterministic. Cost: at most the shape's attempts candidates (see
    /// ``compileBand(_:band:)``), one final build and one variety plan.
    /// - Throws: ``TimeglassCurriculumError/shape(band:reason:)`` ("band" for a band outside the manifest, "position"
    ///   for a slot outside 2 … 19); ``TimeglassCurriculumError/exhausted(band:level:rejections:)`` when no attempt is
    ///   accepted, with the slot's global index and own counts; ``TimeglassCurriculumError/recipe(index:reason:)`` when
    ///   the final level is refused (never for an accepted candidate).
    public static func compileSlot(_ manifest: TimeglassCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(TimeglassCurriculumError) -> TimeglassCurriculumEntry {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = Manifest.perBand
        guard slot >= Manifest.authoredPerBand && slot < perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: TimeglassBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: perBand, position: slot, attempts: shape.attempts, seed: manifest.seed, seen: seen,
            as: TimeglassCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let accepted: Accepted = filled.candidate.value.placed(slot: slot, attempt: filled.attempt)
        return try entry(manifest, band: band, index: band * perBand + slot, accepted: accepted, authored: false,
                         varieties: varieties(manifest))
    }

    /// `entry` moved to catalog index `index` of its band: the level rebuilt with id pt-<index + 1> and the same
    /// budget, world, tier, palette and variety of `index`; every other field kept.
    /// - Throws: ``TimeglassCurriculumError/shape(band:reason:)`` ("position") for an index outside the entry's band;
    ///   ``TimeglassCurriculumError/recipe(index:reason:)`` when the level is refused (never for a compiled entry);
    ///   ``TimeglassCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func placed(_ entry: TimeglassCurriculumEntry, manifest: TimeglassCurriculumManifest,
                       index: Int) throws(TimeglassCurriculumError) -> TimeglassCurriculumEntry {
        let perBand: Int = Manifest.perBand
        guard index >= 0, index / perBand == entry.band else { throw .shape(band: entry.band, reason: "position") }
        let accepted: Accepted = Accepted(
            recipe: recipe(of: entry),
            witness: TimeglassWitness(target: entry.target, moves: entry.moves, changedEntries: entry.moveCount,
                                      solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                                      certificate: nil, contradictsFlag: false),
            repairs: entry.repairs, slot: entry.slot, attempt: entry.attempt)
        return try Self.entry(manifest, band: entry.band, index: index, accepted: accepted, authored: entry.authored,
                              varieties: varieties(manifest))
    }

    /// Checks one authored recipe (see the file header): the repair loop with 0 rounds (the probe's keys
    /// "invalidLevel", "uncertified", "targetFails", "unsolvable", "undecided"; a second synchronizing schedule
    /// "ambiguous"), the "pt-key" level at budget 40 (its reason code), acceptance with moves 1 … 12 and its own slack,
    /// its ideas against `band` ("untaught", before the seen check), and records its geometry key and fingerprint in
    /// `seen` (a known one: "duplicate"). The band shape is never consulted. Returns the recipe and its witness at its
    /// own position in the band, attempt 0, 0 repairs.
    @discardableResult
    static func checkAuthored(_ recipe: TimeglassRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(TimeglassCurriculumError) -> Accepted {
        switch repaired(recipe, mostLocked: recipe.locked.count, maxRounds: 0) {
        case .success: break
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let level: PendulumTimeglassLevel
        do throws(PendulumTimeglassError) {
            level = try Self.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: TimeglassWitness
        switch accept(level, target: recipe.hidden, moves: Manifest.moveBounds, slack: recipe.slack) {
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

    /// One generation attempt for band `band` (see the file header): generate, the repair loop (the shape's "most
    /// locked"), the walked start (the shape's walk), the "pt-key" level at budget 40 ("invalidLevel"), acceptance
    /// (the shape's moves and slack), the idea check and the duplicate check; the candidate (order = moves, fingerprint
    /// of the "pt-key" level at budget 40, key the geometry key; slot and attempt 0, stamped by the caller) or the
    /// rejection key.
    static func candidate(_ shape: TimeglassBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let draft: TimeglassRecipe
        switch generate(shape, random: &random) {
        case .success(let found): draft = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(draft, mostLocked: shape.mostLocked) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let recipe: TimeglassRecipe
        switch started(fixed.recipe, walk: shape.walk, random: &random) {
        case .success(let found): recipe = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: PendulumTimeglassLevel
        do throws(PendulumTimeglassError) {
            level = try Self.level(from: recipe, id: Manifest.keyID, budget: Manifest.keyBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: TimeglassWitness
        switch accept(level, target: recipe.hidden, moves: shape.moves, slack: shape.slack) {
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

    /// The entries of `band` in final order: global indices, ids pt-001 …, final budgets moves + slack, world, tier,
    /// slot, attempt, repairs, witness fields, palette and variety. The witness found on the "pt-key" level is the
    /// witness of the final level: the solver reads neither the id nor the budget.
    static func finalEntries(
        _ manifest: TimeglassCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(TimeglassCurriculumError) -> [TimeglassCurriculumEntry] {
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [TimeglassCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * Manifest.perBand + position
            entries.append(try entry(manifest, band: band, index: index, accepted: ordered[position],
                                     authored: position < Manifest.authoredPerBand, varieties: plan))
        }
        return entries
    }

    /// The catalog entry of `accepted` at catalog index `index` of band `band`.
    /// - Throws: ``TimeglassCurriculumError/recipe(index:reason:)`` when the final level is refused (its reason code)
    ///   or the witness has no contrast ("noContrast"; never for an accepted witness);
    ///   ``TimeglassCurriculumError/manifest(_:)`` ("variety") when the plan has no such index.
    static func entry(_ manifest: TimeglassCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      authored: Bool, varieties: [LevelVariety]) throws(TimeglassCurriculumError)
        -> TimeglassCurriculumEntry {
        let recipe: TimeglassRecipe = accepted.recipe
        let witness: TimeglassWitness = accepted.witness
        let level: PendulumTimeglassLevel
        do throws(PendulumTimeglassError) {
            level = try Self.level(from: recipe,
                                   id: CurriculumText.levelID(prefix: PendulumTimeglassCurriculum.idPrefix,
                                                              index: index),
                                   budget: witness.moveCount + recipe.slack)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        guard let contrast = witness.contrast else { throw .recipe(index: index, reason: "noContrast") }
        guard index >= 0, index < varieties.count else { throw .manifest("variety") }
        let world: Int = index / 10 + 1
        return TimeglassCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: authored, level: level, target: witness.target, moves: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: contrast, idea: recipe.idea, note: recipe.note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// The variety plan of every level of `manifest` (``varietySpec``, its seed, its band count, 20 per band).
    static func varieties(_ manifest: TimeglassCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }

    /// `level` with another budget (nil when the budget is refused); the `certifiedImpossible` flag is kept.
    static func rebudgeted(_ level: PendulumTimeglassLevel, budget: Int) -> PendulumTimeglassLevel? {
        try? PendulumTimeglassLevel(version: level.version, id: level.id, width: level.width, pivots: level.pivots,
                                    amplitudes: level.amplitudes, offsets: level.offsets,
                                    directions: level.directions, marks: level.marks, loop: level.loop,
                                    startHolds: level.startHolds, locked: level.locked, horizon: level.horizon,
                                    window: level.window, budget: budget,
                                    certifiedImpossible: level.certifiedImpossible)
    }

    /// The variety specification of the curriculum: scope "r03-g19", palettes brass, sandglass, twilight, nocturne and
    /// aurora; ghostGlow 0.8 … 1.2 (ghost-bob emission), echoOpacity 0.85 … 1.15 (trail transparency), swingPace
    /// 0.9 … 1.1 (swing animation pace).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g19", palettes: ["brass", "sandglass", "twilight", "nocturne", "aurora"],
                                   ranges: [VarietyRange(name: "ghostGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "echoOpacity", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "swingPace", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    /// The rejection of `reason`.
    static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}
