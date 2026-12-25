// SinewaveSculptorCompiler — feature R03-G11-03 T-R03G1103-009, 016 and 020 (agent C) (FR-R03G1103-001 … 009, 012;
// SC-R03G1103-001 … 003, 005, 007; spec clarifications 2 … 4 and the clarify session; research D2 … D6, D10; contract
// specs/r03-g11-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Sinewave Sculptor
// curriculum: the exact level of a recipe, the constructive seeded generator of a band shape from a hidden target with
// its twin exclusion and aimed voids, the uniqueness repair, the acceptance checks through the shared
// `CurriculumAcceptance.accept`, the geometry key over the 192 exact images of a level, the ideas a level uses and the
// deterministic compilation of a manifest (or one band of it) through the shared `CurriculumBandAssembly`. Modelled on
// Standing Wave Garden's compiler (R03-G10-03); the idea gate and the twin search are the shared `CurriculumIdeas`
// steps, and the repair loop, the domain-index vector, the acceptance from a witness, the least fingerprint, the
// catalog driver, the start draw and the competitor pick are the shared VisualCoreSimulation steps, never a copy.
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order, at most 64 drafts; a draft
// that breaks a rule below is redrawn. (1) The harmonic count H = `int(harmonics)`. (2) The frequencies: harmonic 0 at
// 1, the others the first H − 1 entries of `partialShuffle` of 2 … 6 (or −6 … −2, 2 … 6 when the shape allows negative
// frequencies). (3) Per harmonic in order the target amplitude `int(3 … 6)` (harmonic 0) or `int(1 … 4)` (`int(1 … 3)`
// with four or more harmonics), then the target phase `int(0 … 23)`. (4) The dial count `int(dials)` (above 2 · H:
// redraw) and the adjustable dials, the first dial-count entries of `partialShuffle` of the 2 · H dials in harmonic
// order (amplitude before phase). (5) Per harmonic in order: an adjustable amplitude gets the contiguous list of
// `int(amplitudeList)` amplitudes from lo = `int(max(m, a − size + 1) … min(a, 9 − size))` (m = 0 when the shape allows
// silence, else 1; an empty range redraws), an adjustable phase the run of `int(phaseList)` phases from p − `int(0 …
// size − 1)` on the ring of 24, sorted; a fixed dial lists its target alone. (6) Reach above 16 or more than 4,096
// settings redraws; the twin rule: ``SinewaveSculptorCompiler/twin(_:target:)`` (through `CurriculumIdeas.firstTwin`
// over every setting in odometer order, the key the least rotation of the 24 samples) not nil redraws. (7) The windows:
// `int(windows)` of them at the target samples (o + d) mod 24, o = `int(0 … 23)` and d the sorted first entries of
// `partialShuffle(0 … 23)`, each the sample widened by `int(halfWidth)` on both axes and clamped to −512 … 512. (8) The
// aimed voids (research D3): `int(voids)` times, among the settings other than the target that the windows alone accept
// and that no earlier void refutes (odometer order; none: the void is skipped without a draw), the first from offset
// `int(0 … n − 1)` (cyclically) with a sample whose point meets no target edge; around its first such sample a box of
// half-width `int(0 … 3)`, clamped to −512 … 512 and narrowed by one per side while it meets a target edge; a box
// already drawn is skipped. Voids are stored sorted by (xLo, xHi, yLo, yHi). (9) The "ss-key" level at budget 60 must
// validate and the judgement must solve its target (else redraw). (10) The start: the move count want = `int(moves)`,
// then `CurriculumDraw.start` on the target's domain-index vector with half widths ⌊n / 2⌋ (phase) and n − 1
// (amplitude), indices modulo the list size, moves want … want and 64 tries, `distance` =
// `SinewaveSculptorLoop.dialSteps` to the target and `solves` = the judgement; none: nil (`noCandidate`). Slack is the
// shape's; idea and note nil.
//
// Repair (research D4): `CurriculumRepair.repaired` with at most 16 rounds; the probe builds the "ss-key" level at
// budget 60 ("invalidLevel"), solves it ("invalidLevel" when the solver throws), settles unless it is solved with more
// than one solving setting, refuses "uncertified" without a certificate, settles when the target has no domain-index
// vector, else reports the certificate's solutions. The competitor (`CurriculumDraw.competitor`, odometer order) is
// separated by ``SinewaveSculptorCompiler/repair(_:competitor:)``: a point void at its first sample that meets no
// target edge. A band whose shape allows no void, a recipe already holding 8 voids, an identical-outcome twin, no such
// sample, or 16 rounds without uniqueness: "ambiguous".
//
// Acceptance (contract; clarify Q2): the target is a board of the level that the judgement solves ("targetFails",
// before any solve); then `SinewaveSculptorSolver.solve` from the level's start with the 4,000,000 work budget (a
// thrown `SculptorSolverError` is "invalidLevel"); then `CurriculumAcceptance.accept` with every check ("trivial",
// "unsolvable", "undecided", "uncertified", "ambiguous", "targetFails", "outOfBand", "overBudget" above 60,
// "noContrast", "unverified"), its replay `SinewaveSculptorReplay.verify` on the level rebuilt with budget moves +
// slack. The candidate step adds "noCandidate" (a generate nil), "invalidLevel" (a refused level), "ambiguous" and
// "uncertified" from the repair, then "untaught" (an idea introduced after the band, `CurriculumIdeas.isTaught`) and
// "duplicate" (the fingerprint or the geometry key already in the filler's seen set).
//
// Geometry key (research D6): `CanonicalJSON.leastFingerprint` over the key texts {harmonics sorted by frequency,
// windows in order, voids sorted by (xLo, xHi, yLo, yHi)} of the 192 exact images of the level: the renumbering by s =
// 0 … 23 (every phase and allowed phase + f · s), then optionally the reflection ((f, p) → (−f, −p), boxes (x, y) → (x,
// −y)), then k = 0 … 3 quarter turns (every phase and allowed phase + 6k, boxes (x, y) → (−y, x) k times), phases on
// the ring of 24 and allowed lists re-sorted. The pinned table is even and antisymmetric over half a turn, so every
// image is exact (spec clarification 1): sample j of the image is the original sample j + s, reflected, then turned.
// Start values, windows and voids are part of the key; id, budget, version and `certifiedImpossible` are not.
//
// Ideas (spec "Ideas"): `amplitudeDial` an adjustable amplitude; `phaseDial` an adjustable phase; `void` at least one
// void; `twoDials` 2 or more adjustable dials; `counterRotation` a negative frequency; `silence` an allowed amplitude
// list holding 0; `threeDials` 3 or more adjustable dials; `windowChain` 5 or more windows; `fourHarmonics` 4 or more
// harmonics; never `practice`. Introduced (band indices 0 … 4 = spec bands 1 … 5): band 0 `amplitudeDial`, `phaseDial`;
// band 1 `void`, `twoDials`; band 2 `counterRotation`, `silence`; band 3 `threeDials`, `windowChain`; band 4
// `fourHarmonics`, `practice`.
//
// Compilation (clarifications 3, 4; research D5, D10): per band `CurriculumBandAssembly.assemble` with the 2 authored
// recipes first in written order (checked at budget 60 with moves 1 … 60 and their own slack, never repaired and never
// against the band shape, then the idea and duplicate checks; refused with `recipe(index:reason:)`), then the 18
// generated levels of the shared filler (seeds from the manifest seed by the global level index, then by the attempt;
// sorted by (moves, fingerprint of the "ss-key" level at budget 60)); ids ss-001 … ss-100 from the global index
// (`CurriculumText.levelID`); final budget moves + slack; world index / 10 + 1 and tier equal to the world; variety
// from `LevelVarietyPlanner.planCurriculum` over all levels of the manifest, so `compileBand` depends only on the
// manifest and the band index; `compile` joins the bands through `CurriculumBandAssembly.joinBands`, which refuses a
// geometry key repeated across bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Sinewave Sculptor level compiler (see the file header for the rules). Pure and deterministic.
public enum SinewaveSculptorCompiler {
    typealias Level = SinewaveSculptorLevel
    typealias Loop = SinewaveSculptorLoop

    /// The solver work budget per solve: 4,000,000 visited search nodes (`SinewaveSculptorSolver.defaultBudget`;
    /// every level of the band table holds at most 4,096 settings).
    public static let workBudget: Int = 4_000_000

    /// The most repair rounds per candidate: 16.
    static let maxRepairs: Int = 16
    /// The most voids of a level, aimed and repair voids together: 8 (`SinewaveSculptorLevel.maxVoids`).
    static let maxVoids: Int = 8
    /// The id of the solve and key levels: "ss-key".
    static let keyID: String = "ss-key"
    /// The id prefix of catalog levels.
    static let idPrefix: String = "ss"
    /// The budget levels are solved with before their final budget is known (60, also the largest budget).
    static let solveBudget: Int = 60
    /// The drafts per candidate.
    static let drawTries: Int = 64
    /// The draws for a start whose dial steps equal the drawn move count.
    static let startTries: Int = 64
    /// The most settings a draft of the generator enumerates: 4,096 (the judgement digest's bound and the band
    /// table's).
    static let enumerationLimit: Int = 4_096
    /// The samples of a loop: 24.
    static let sampleCount: Int = SinewaveSculptorLevel.sampleCount
    /// The quarter turn on the ring of phases: 6.
    static let quarterTurn: Int = 6
    /// The widest half-width of an aimed void: 3.
    static let maxVoidHalfWidth: Int = 3
    /// The target amplitudes of harmonic 0: 3 … 6.
    static let firstAmplitudes: ClosedRange<Int> = 3...6
    /// The target amplitudes of the other harmonics: 1 … 4.
    static let otherAmplitudes: ClosedRange<Int> = 1...4
    /// The target amplitudes of the other harmonics with four or more harmonics: 1 … 3.
    static let crowdedAmplitudes: ClosedRange<Int> = 1...3
    /// The harmonic counts a shape may ask for: 2 … 6.
    static let harmonicBounds: ClosedRange<Int> = 2...6
    /// The adjustable dial counts a shape may ask for: 1 … 12.
    static let dialBounds: ClosedRange<Int> = 1...12
    /// The amplitude list sizes a shape may ask for: 2 … 9.
    static let amplitudeListBounds: ClosedRange<Int> = 2...9
    /// The phase list sizes a shape may ask for: 2 … 8.
    static let phaseListBounds: ClosedRange<Int> = 2...8
    /// The window half-widths a shape may ask for: 0 … 64.
    static let halfWidthBounds: ClosedRange<Int> = 0...64
    /// The move ranges a shape may ask for: 1 … 32.
    static let moveBounds: ClosedRange<Int> = 1...32

    // MARK: Level of a recipe

    /// The exact level of `recipe` with `id` and `budget`: its harmonics (frequencies, start amplitudes and phases,
    /// allowed lists), windows and voids as given. The target is not read (``accept(_:target:moves:slack:)`` checks
    /// it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation,
    /// O(harmonics · (harmonics + |allowed|) + windows + voids).
    /// - Throws: the first ``SinewaveSculptorError`` of the level initializer.
    public static func level(from recipe: SculptorRecipe, id: String,
                             budget: Int) throws(SinewaveSculptorError) -> SinewaveSculptorLevel {
        try SinewaveSculptorLevel(id: id, harmonics: recipe.harmonics, windows: recipe.windows, voids: recipe.voids,
                                  budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2 and D3; see the file header), drawing only from `random` in a fixed
    /// order; nil when no candidate fits: a shape outside the level ranges (before any draw), 64 drafts that each break
    /// a rule, or no start at the drawn move count after 64 start draws.
    ///
    /// The target has no identical-outcome twin, every window holds a target sample (met in order), every void meets
    /// no target edge and refutes a setting the windows alone accept, and the judgement solves the target. The start
    /// differs from the target, does not solve and lies the drawn move count (within the shape's moves) of dial steps
    /// from it. Deterministic: the same shape and generator state give the same recipe and leave the same state.
    /// Cost: at most 64 drafts, each at most three level validations and O(settings · 24 · (24 + windows · 24 +
    /// voids)) integer steps over at most 4,096 settings, then at most 64 start draws, each one dial-step count and
    /// one judgement.
    public static func generate(_ shape: SculptorBandShape, random: inout SeededRandom) -> SculptorRecipe? {
        guard fits(shape) else { return nil }
        for _ in 0..<drawTries {
            guard let draft = drawDraft(shape, random: &random) else { continue }
            let want: Int = random.int(shape.moves)
            guard let start = drawStart(draft.level, target: draft.target, moves: want...want,
                                        random: &random) else { return nil }
            var harmonics: [Level.Harmonic] = []
            for index in 0..<draft.level.harmonics.count {
                let harmonic: Level.Harmonic = draft.level.harmonics[index]
                harmonics.append(Level.Harmonic(frequency: harmonic.frequency, amplitude: start.amplitudes[index],
                                                allowedAmplitudes: harmonic.allowedAmplitudes,
                                                phase: start.phases[index], allowedPhases: harmonic.allowedPhases))
            }
            return SculptorRecipe(harmonics: harmonics, windows: draft.level.windows, voids: draft.level.voids,
                                  target: draft.target, slack: shape.slack, idea: nil, note: nil)
        }
        return nil
    }

    /// A loop and its hidden target, before the start is drawn.
    struct Draft {
        /// The "ss-key" level at budget 60 with every dial at its target value.
        let level: SinewaveSculptorLevel
        /// The hidden target setting.
        let target: LoopSetting
    }

    /// One setting of a level with its 24 samples.
    struct SampledSetting {
        /// The setting.
        let setting: LoopSetting
        /// Its samples (``SinewaveSculptorLoop/samples(_:_:)``).
        let points: [LoopPoint]
    }

    /// One draft (steps 1 … 9 of the file header): the draft, or nil when it breaks a rule (redraw).
    static func drawDraft(_ shape: SculptorBandShape, random: inout SeededRandom) -> Draft? {
        // (1) Harmonic count; (2) frequencies.
        let count: Int = random.int(shape.harmonics)
        var pool: [Int] = []
        if shape.negative { pool.append(contentsOf: Array(-6 ... -2)) }
        pool.append(contentsOf: Array(2...6))
        let frequencies: [Int] = [1] + random.partialShuffle(pool, count: count - 1)
        guard frequencies.count == count else { return nil }
        // (3) Target amplitudes and phases.
        var amplitudes: [Int] = []
        var phases: [Int] = []
        for index in 0..<count {
            let range: ClosedRange<Int> = index == 0 ? firstAmplitudes : (count >= 4 ? crowdedAmplitudes
                                                                                      : otherAmplitudes)
            amplitudes.append(random.int(range))
            phases.append(random.int(Level.phaseRange))
        }
        // (4) The adjustable dials.
        let dialCount: Int = random.int(shape.dials)
        guard dialCount <= 2 * count else { return nil }
        var dials: [LoopDial] = []
        for index in 0..<count {
            dials.append(.amplitude(harmonic: index))
            dials.append(.phase(harmonic: index))
        }
        let chosen: Set<LoopDial> = Set(random.partialShuffle(dials, count: dialCount))
        // (5) Allowed lists.
        var harmonics: [Level.Harmonic] = []
        for index in 0..<count {
            var amplitudeList: [Int] = [amplitudes[index]]
            if chosen.contains(.amplitude(harmonic: index)) {
                let size: Int = random.int(shape.amplitudeList)
                let lowest: Int = shape.silence ? 0 : 1
                let lower: Int = max(lowest, amplitudes[index] - size + 1)
                let upper: Int = min(amplitudes[index], Level.amplitudeRange.upperBound + 1 - size)
                guard lower <= upper else { return nil }
                let first: Int = random.int(lower...upper)
                amplitudeList = Array(first..<(first + size))
            }
            var phaseList: [Int] = [phases[index]]
            if chosen.contains(.phase(harmonic: index)) {
                let size: Int = random.int(shape.phaseList)
                let offset: Int = random.int(0...(size - 1))
                var run: [Int] = []
                for step in 0..<size {
                    run.append(RingTurns.wrapped(phases[index] - offset + step, count: sampleCount))
                }
                phaseList = run.sorted()
            }
            harmonics.append(Level.Harmonic(frequency: frequencies[index], amplitude: amplitudes[index],
                                            allowedAmplitudes: amplitudeList, phase: phases[index],
                                            allowedPhases: phaseList))
        }
        // (6) Reach, space and the twin rule.
        guard Level.reach(harmonics) <= Level.maxReach,
              Level.settingCount(harmonics) <= enumerationLimit else { return nil }
        let plane: Level.Box = Level.Box(xLo: Level.coordinateRange.lowerBound, xHi: Level.coordinateRange.upperBound,
                                         yLo: Level.coordinateRange.lowerBound, yHi: Level.coordinateRange.upperBound)
        guard let base = try? Level(id: keyID, harmonics: harmonics, windows: [plane],
                                    budget: solveBudget) else { return nil }
        let target: LoopSetting = LoopSetting(amplitudes: amplitudes, phases: phases)
        let table: [LoopSetting] = settings(base)
        guard CurriculumIdeas.firstTwin(table, target: target, key: { (setting: LoopSetting) -> [LoopPoint] in
            outcomeKey(base, setting)
        }) == nil else { return nil }
        // (7) Windows.
        let points: [LoopPoint] = Loop.samples(base, target)
        let windowCount: Int = random.int(shape.windows)
        let origin: Int = random.int(0...(sampleCount - 1))
        let offsets: [Int] = random.partialShuffle(Array(0..<sampleCount), count: windowCount).sorted()
        var windows: [Level.Box] = []
        for offset in offsets {
            let point: LoopPoint = points[(origin + offset) % sampleCount]
            windows.append(square(around: point, halfWidth: random.int(shape.halfWidth)))
        }
        guard let open = try? Level(id: keyID, harmonics: harmonics, windows: windows,
                                    budget: solveBudget) else { return nil }
        // (8) Aimed voids.
        var admitted: [SampledSetting] = []
        for setting in table where setting != target && Loop.physicalJudge(open, setting) == .solved {
            admitted.append(SampledSetting(setting: setting, points: Loop.samples(open, setting)))
        }
        let voids: [Level.Box] = drawVoids(shape, admitted: admitted, target: points, random: &random)
        // (9) The level and its target.
        guard let level = try? Level(id: keyID, harmonics: harmonics, windows: windows, voids: voids,
                                     budget: solveBudget),
              Loop.judge(level, target) == .solved else { return nil }
        return Draft(level: level, target: target)
    }

    /// Step 8 of the file header: the aimed voids, sorted by (xLo, xHi, yLo, yHi). `admitted` holds the settings
    /// other than the target that the windows alone accept, in odometer order, with their samples; `target` the
    /// target's samples.
    static func drawVoids(_ shape: SculptorBandShape, admitted: [SampledSetting], target: [LoopPoint],
                          random: inout SeededRandom) -> [Level.Box] {
        var voids: [Level.Box] = []
        let count: Int = random.int(shape.voids)
        for _ in 0..<count {
            var open: [SampledSetting] = []
            for entry in admitted {
                var refuted: Bool = false
                for void in voids where meetsEdges(void, entry.points) {
                    refuted = true
                    break
                }
                if !refuted { open.append(entry) }
            }
            guard !open.isEmpty else { continue }
            let offset: Int = random.int(0...(open.count - 1))
            var aim: LoopPoint? = nil
            for step in 0..<open.count {
                let entry: SampledSetting = open[(offset + step) % open.count]
                if let point = firstClearSample(entry.points, target: target) {
                    aim = point
                    break
                }
            }
            guard let point = aim else { continue }
            var half: Int = random.int(0...maxVoidHalfWidth)
            var box: Level.Box = square(around: point, halfWidth: half)
            while half > 0 && meetsEdges(box, target) {
                half -= 1
                box = square(around: point, halfWidth: half)
            }
            guard !meetsEdges(box, target), !voids.contains(box) else { continue }
            voids.append(box)
        }
        return voids.sorted(by: boxOrder)
    }

    /// Up to 64 start draws (step 10 of the file header): `CurriculumDraw.start` on the target's domain-index vector
    /// with half widths ⌊|allowed| / 2⌋ (phase) and |allowed| − 1 (amplitude), the first draw that differs from the
    /// target, does not solve and lies within `moves` dial steps of it, as a setting; nil otherwise.
    static func drawStart(_ level: SinewaveSculptorLevel, target: LoopSetting, moves: ClosedRange<Int>,
                          random: inout SeededRandom) -> LoopSetting? {
        guard let goal = domainVector(level, target) else { return nil }
        var sizes: [Int] = []
        var halfWidths: [Int] = []
        for dial in Loop.variables(level) {
            let size: Int = Loop.domain(level, dial).count
            sizes.append(size)
            switch dial {
            case .phase: halfWidths.append(size / 2)
            case .amplitude: halfWidths.append(size - 1)
            }
        }
        let distance: ([Int]) -> Int? = { (values: [Int]) -> Int? in
            guard let setting = Loop.setting(level, values: values) else { return nil }
            return Loop.dialSteps(level, from: setting, to: target)
        }
        let solves: ([Int]) -> Bool = { (values: [Int]) -> Bool in
            guard let setting = Loop.setting(level, values: values) else { return false }
            return Loop.judge(level, setting) == .solved
        }
        guard let drawn = CurriculumDraw.start(target: goal, sizes: sizes, halfWidths: halfWidths, moves: moves,
                                               tries: startTries, random: &random, distance: distance,
                                               solves: solves) else { return nil }
        return Loop.setting(level, values: drawn)
    }

    // MARK: Twin exclusion

    /// The outcome key of `setting` in `level`: the lexicographically least of the 24 rotations of its samples
    /// (``SinewaveSculptorLoop/samples(_:_:)``), points compared by (x, y). Two settings with the same key draw the
    /// same loop renumbered, so no window (met in order from any start) or void (every edge) can tell them apart.
    ///
    /// Range: any level and setting (a short setting reads the start values). Deterministic. Cost: one sampling,
    /// O(24 · harmonics), and at most 24 · 24 point comparisons.
    public static func outcomeKey(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> [LoopPoint] {
        let points: [LoopPoint] = Loop.samples(level, setting)
        var best: Int = 0
        for shift in 1..<points.count {
            let a: LoopPoint = points[shift]
            let b: LoopPoint = points[best]
            // Only a rotation that starts at a least point can be the least; ties compare the whole rotation.
            if a.x < b.x || (a.x == b.x && a.y < b.y) {
                best = shift
            } else if a == b && rotationPrecedes(points, shift, best) {
                best = shift
            }
        }
        return Array(points[best...]) + Array(points[..<best])
    }

    /// The first setting of `level` (odometer order over the domains of ``SinewaveSculptorLoop/variables(_:)``, the
    /// last variable fastest) other than `target` with the target's ``outcomeKey(_:_:)``: an identical-outcome twin
    /// that no window or void can separate (research D2; spec counterexamples 1 and 2); nil when there is none.
    /// Through the shared `CurriculumIdeas.firstTwin`.
    ///
    /// Range: any checked level and setting. Deterministic. Cost: one outcome key per setting, at most
    /// `level.settingCount` (≤ 1,000,000; ≤ 4,096 by the band table), each O(24 · harmonics + 24²).
    public static func twin(_ level: SinewaveSculptorLevel, target: LoopSetting) -> LoopSetting? {
        CurriculumIdeas.firstTwin(settings(level), target: target, key: { (setting: LoopSetting) -> [LoopPoint] in
            outcomeKey(level, setting)
        })
    }

    /// Every setting of `level` in odometer order over the domains of ``SinewaveSculptorLoop/variables(_:)``, the
    /// last variable fastest, fixed dials at their start; `level.settingCount` settings.
    static func settings(_ level: SinewaveSculptorLevel) -> [LoopSetting] {
        var sizes: [Int] = []
        for dial in Loop.variables(level) { sizes.append(Loop.domain(level, dial).count) }
        var total: Int = 1
        for size in sizes { total *= size }
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var result: [LoopSetting] = []
        result.reserveCapacity(total)
        for _ in 0..<total {
            if let setting = Loop.setting(level, values: values) { result.append(setting) }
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

    /// Whether `box` meets any of the 24 closed edges of `target`'s loop in `level` (edge j joins sample j and sample
    /// j + 1, edge 23 sample 23 and sample 0; `GridBox2.meetsSegment`, the judgement's own void contact).
    static func meetsTarget(_ box: SinewaveSculptorLevel.Box, _ level: SinewaveSculptorLevel,
                            _ target: LoopSetting) -> Bool {
        meetsEdges(box, Loop.samples(level, target))
    }

    /// Whether `box` meets any closed edge of the loop through `points` (cyclically); a box or point the shared test
    /// cannot judge counts as meeting (fail closed, as the judgement).
    static func meetsEdges(_ box: SinewaveSculptorLevel.Box, _ points: [LoopPoint]) -> Bool {
        guard let grid = box.gridBox else { return true }
        for edge in 0..<points.count {
            let from: LoopPoint = points[edge]
            let to: LoopPoint = points[(edge + 1) % points.count]
            guard let meets = grid.meetsSegment(from: (x: from.x, y: from.y), to: (x: to.x, y: to.y)) else {
                return true
            }
            if meets { return true }
        }
        return false
    }

    /// The first of `points` whose point box meets no closed edge of the loop through `target`; nil when there is
    /// none.
    static func firstClearSample(_ points: [LoopPoint], target: [LoopPoint]) -> LoopPoint? {
        for point in points where !meetsEdges(square(around: point, halfWidth: 0), target) { return point }
        return nil
    }

    // MARK: Repair

    /// `recipe` with one point void added that separates its target from `competitor` (research D4): at the first
    /// sample of `competitor` whose point meets no target edge, the voids re-sorted by (xLo, xHi, yLo, yHi). The void
    /// touches the competitor's loop (at one of its samples) and never the target's. Nil when the recipe already
    /// holds 8 voids, its level is refused, `competitor` or the target is not a board of it, `competitor` equals the
    /// target, the two share the ``outcomeKey(_:_:)`` (an identical-outcome twin), or every competitor sample meets a
    /// target edge.
    ///
    /// Range: any recipe and setting. Deterministic (no random source). Cost: one level validation, two samplings and
    /// at most 24 · 24 segment tests.
    public static func repair(_ recipe: SculptorRecipe, competitor: LoopSetting) -> SculptorRecipe? {
        guard recipe.voids.count < maxVoids,
              let level = try? Self.level(from: recipe, id: keyID, budget: solveBudget) else { return nil }
        let puzzle: SinewaveSculptorPuzzle = SinewaveSculptorPuzzle(level: level)
        guard competitor != recipe.target, puzzle.isBoard(competitor), puzzle.isBoard(recipe.target),
              outcomeKey(level, competitor) != outcomeKey(level, recipe.target) else { return nil }
        let target: [LoopPoint] = Loop.samples(level, recipe.target)
        guard let point = firstClearSample(Loop.samples(level, competitor), target: target) else { return nil }
        var voids: [Level.Box] = recipe.voids
        voids.append(square(around: point, halfWidth: 0))
        return replacing(recipe, voids: voids.sorted(by: boxOrder))
    }

    /// `recipe` after the repair rounds of the candidate step (research D4; see the file header) through the shared
    /// `CurriculumRepair.repaired` with ``maxRepairs`` rounds: the recipe as it stands when its level is unique, not
    /// solved (acceptance reports why) or its target has no domain-index vector; "invalidLevel" for a refused level
    /// or solve; "uncertified" for a solve with more than one solving setting and no certificate; "ambiguous" when no
    /// competitor, no separator or no round is left, and at the first ambiguous probe when `shape` allows no void.
    ///
    /// Deterministic. Cost: at most ``maxRepairs`` + 1 level validations and solves within ``workBudget``.
    static func repaired(_ recipe: SculptorRecipe,
                         band shape: SculptorBandShape) -> Result<SculptorRecipe, CurriculumRejection> {
        let allowsVoids: Bool = shape.voids.upperBound > 0
        return CurriculumRepair.repaired(
            recipe, maxRounds: maxRepairs,
            probe: { (current: SculptorRecipe) -> Result<CurriculumProbe, CurriculumRejection> in
                Self.probe(current)
            },
            repair: { (current: SculptorRecipe, competitor: [Int]) -> SculptorRecipe? in
                guard allowsVoids else { return nil }
                return Self.repair(current, vector: competitor)
            })
    }

    /// One repair round's probe (research D4): the level build and solve ("invalidLevel"), `settled` unless solved
    /// with more than one solving setting, "uncertified" without a certificate, `settled` when the target has no
    /// domain-index vector, else the target's vector and the certificate's solutions.
    static func probe(_ recipe: SculptorRecipe) -> Result<CurriculumProbe, CurriculumRejection> {
        let level: SinewaveSculptorLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let result: SculptorSolverResult
        do {
            result = try SinewaveSculptorSolver.solve(level, start: nil, budget: workBudget)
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
    static func repair(_ recipe: SculptorRecipe, vector: [Int]) -> SculptorRecipe? {
        guard let level = try? Self.level(from: recipe, id: keyID, budget: solveBudget),
              let rival = Loop.setting(level, values: vector) else { return nil }
        return repair(recipe, competitor: rival)
    }

    /// The domain-index vector of `setting` over ``SinewaveSculptorLoop/variables(_:)`` through the shared
    /// `CurriculumDraw.indices`; nil when a value is not in its variable's domain or `setting` does not hold one
    /// amplitude and one phase per harmonic.
    static func domainVector(_ level: SinewaveSculptorLevel, _ setting: LoopSetting) -> [Int]? {
        guard setting.amplitudes.count == level.harmonics.count,
              setting.phases.count == level.harmonics.count else { return nil }
        var values: [Int] = []
        var domains: [[Int]] = []
        for dial in Loop.variables(level) {
            values.append(SinewaveSculptorSolver.value(of: dial, in: setting))
            domains.append(Loop.domain(level, dial))
        }
        return CurriculumDraw.indices(values: values, domains: domains)
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "invalidLevel", "trivial", "unsolvable", "undecided", "uncertified",
    /// "ambiguous", "outOfBand", "overBudget", "noContrast" or "unverified"). The idea and duplicate checks need the
    /// band and the compilation's history and are made by the candidate step.
    ///
    /// Range: any checked level; `target` any setting (not a board of the level, or not solved, is "targetFails",
    /// before any solve); `moves` any range; `slack` any integer (a replay budget outside 1 … 60 does not replay:
    /// "unverified"). Deterministic. Cost: one judgement, one solve from the level's start within ``workBudget``
    /// (with its contrast judgements), at most one level validation and one replay.
    public static func accept(_ level: SinewaveSculptorLevel, target: LoopSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<SculptorWitness, CurriculumRejection> {
        accept(level, target: target, moves: moves, slack: slack, budget: workBudget)
    }

    /// ``accept(_:target:moves:slack:)`` with the solver work budget `budget` (a budget the solver refuses gives
    /// "invalidLevel").
    static func accept(_ level: SinewaveSculptorLevel, target: LoopSetting, moves: ClosedRange<Int>, slack: Int,
                       budget: Int) -> Result<SculptorWitness, CurriculumRejection> {
        guard SinewaveSculptorPuzzle(level: level).isBoard(target), Loop.judge(level, target) == .solved else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: SculptorSolverResult
        do {
            result = try SinewaveSculptorSolver.solve(level, start: nil, budget: budget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: SculptorWitness?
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
            summary: { (found: SculptorWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: solveBudget,
            replays: { (found: SculptorWitness) -> Bool in
                guard let finalLevel = rebudgeted(level, budget: found.moveCount + slack) else { return false }
                return SinewaveSculptorReplay.verify(finalLevel, witness: found)
            })
    }

    // MARK: Geometry key

    /// The geometry key of `level` (research D6; see the file header): the smallest (as strings) of the
    /// `CanonicalJSON` fingerprints of the key texts of its 192 ``images(_:)`` (harmonics sorted by frequency,
    /// windows in order, voids sorted by (xLo, xHi, yLo, yHi)). Levels that differ only in id, budget, version or
    /// flag, that list the same voids in another order, or that are a quarter turn, a reflection or a renumbering of
    /// each other share it; a moved window, void, allowed list or start value changes it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: 192 images, encodings and hashes of at most 6 harmonics, 8
    /// windows and 8 voids each.
    public static func geometryKey(_ level: SinewaveSculptorLevel) -> String {
        var texts: [KeyLevel] = []
        for image in images(level) { texts.append(keyLevel(image)) }
        return CanonicalJSON.leastFingerprint(texts) ?? CanonicalJSON.fingerprint(keyLevel(level))
    }

    /// The 192 exact images of `level` (research D6; see the file header), the level itself first: for k = 0 … 3
    /// quarter turns, without then with the reflection, and s = 0 … 23 renumberings (s fastest), the level whose
    /// harmonic i has frequency ±f (negated by the reflection) and phase and allowed phases mapped p → ±(p + f · s) +
    /// 6k on the ring of 24 (lists re-sorted), amplitudes as they are, and whose windows and voids are reflected
    /// (x, y) → (x, −y) and turned (x, y) → (−y, x) k times, in their order. Sample j of a setting of the image (its
    /// phases mapped the same way) is sample j + s of the original setting, reflected, then turned, so every
    /// judgement but a touching edge's index is the same. Id, budget and flag are kept.
    ///
    /// Range: any checked level (every image passes the level rules: frequencies stay distinct and nonzero, boxes stay
    /// within −512 … 512). Deterministic. Cost: 192 level validations, O(harmonics · |allowed| + boxes) each.
    public static func images(_ level: SinewaveSculptorLevel) -> [SinewaveSculptorLevel] {
        var result: [SinewaveSculptorLevel] = []
        for turns in 0..<4 {
            for reflected in [false, true] {
                for shift in 0..<sampleCount {
                    if let mapped = Self.image(level, turns: turns, reflected: reflected, shift: shift) {
                        result.append(mapped)
                    }
                }
            }
        }
        return result
    }

    /// One image of ``images(_:)``: renumbered by `shift`, reflected when `reflected`, then turned `turns` quarter
    /// turns; nil when the level rules refuse it (never for a checked level).
    static func image(_ level: SinewaveSculptorLevel, turns: Int, reflected: Bool,
                      shift: Int) -> SinewaveSculptorLevel? {
        var harmonics: [Level.Harmonic] = []
        for harmonic in level.harmonics {
            let frequency: Int = harmonic.frequency
            var allowed: [Int] = []
            for phase in harmonic.allowedPhases {
                allowed.append(mappedPhase(phase, frequency: frequency, turns: turns, reflected: reflected,
                                           shift: shift))
            }
            harmonics.append(Level.Harmonic(
                frequency: reflected ? -frequency : frequency, amplitude: harmonic.amplitude,
                allowedAmplitudes: harmonic.allowedAmplitudes,
                phase: mappedPhase(harmonic.phase, frequency: frequency, turns: turns, reflected: reflected,
                                   shift: shift),
                allowedPhases: allowed.sorted()))
        }
        var windows: [Level.Box] = []
        for box in level.windows { windows.append(mappedBox(box, turns: turns, reflected: reflected)) }
        var voids: [Level.Box] = []
        for box in level.voids { voids.append(mappedBox(box, turns: turns, reflected: reflected)) }
        return try? Level(version: level.version, id: level.id, harmonics: harmonics, windows: windows, voids: voids,
                          budget: level.budget, certifiedImpossible: level.certifiedImpossible)
    }

    /// The phase `phase` of a harmonic of frequency `frequency` in the image of ``image(_:turns:reflected:shift:)``:
    /// ±(phase + frequency · shift) + 6 · turns on the ring of 24 (negated when `reflected`).
    static func mappedPhase(_ phase: Int, frequency: Int, turns: Int, reflected: Bool, shift: Int) -> Int {
        let renumbered: Int = phase + frequency * shift
        let mirrored: Int = reflected ? -renumbered : renumbered
        return RingTurns.wrapped(mirrored + quarterTurn * turns, count: sampleCount)
    }

    /// `box` reflected (x, y) → (x, −y) when `reflected`, then turned (x, y) → (−y, x) `turns` times.
    static func mappedBox(_ box: SinewaveSculptorLevel.Box, turns: Int,
                          reflected: Bool) -> SinewaveSculptorLevel.Box {
        var result: Level.Box = reflected ? Level.Box(xLo: box.xLo, xHi: box.xHi, yLo: -box.yHi, yHi: -box.yLo) : box
        for _ in 0..<turns {
            result = Level.Box(xLo: -result.yHi, xHi: -result.yLo, yLo: result.xLo, yHi: result.xHi)
        }
        return result
    }

    /// The key text of the geometry key: harmonics sorted by frequency, windows in order, voids sorted.
    struct KeyLevel: Encodable {
        let harmonics: [SinewaveSculptorLevel.Harmonic]
        let windows: [SinewaveSculptorLevel.Box]
        let voids: [SinewaveSculptorLevel.Box]
    }

    /// The key text of `level`.
    static func keyLevel(_ level: SinewaveSculptorLevel) -> KeyLevel {
        let harmonics: [Level.Harmonic] = level.harmonics.sorted { (a: Level.Harmonic, b: Level.Harmonic) -> Bool in
            a.frequency < b.frequency
        }
        return KeyLevel(harmonics: harmonics, windows: level.windows, voids: level.voids.sorted(by: boxOrder))
    }

    // MARK: Ideas

    /// The ideas a level uses (spec "Ideas"; see the file header): `amplitudeDial`, `phaseDial`, `void`, `twoDials`,
    /// `counterRotation`, `silence`, `threeDials`, `windowChain` and `fourHarmonics` by their rules; never
    /// `practice`.
    ///
    /// Range: any checked level. Deterministic. Cost: O(harmonics · |allowed amplitudes|).
    public static func ideas(_ level: SinewaveSculptorLevel) -> Set<SculptorIdea> {
        var result: Set<SculptorIdea> = []
        var dials: Int = 0
        for harmonic in level.harmonics {
            if harmonic.isAmplitudeAdjustable {
                dials += 1
                result.insert(.amplitudeDial)
            }
            if harmonic.isPhaseAdjustable {
                dials += 1
                result.insert(.phaseDial)
            }
            if harmonic.frequency < 0 { result.insert(.counterRotation) }
            if harmonic.allowedAmplitudes.contains(0) { result.insert(.silence) }
        }
        if !level.voids.isEmpty { result.insert(.void) }
        if dials >= 2 { result.insert(.twoDials) }
        if dials >= 3 { result.insert(.threeDials) }
        if level.windows.count >= 5 { result.insert(.windowChain) }
        if level.harmonics.count >= 4 { result.insert(.fourHarmonics) }
        return result
    }

    /// The band (0 … 4) whose authored levels introduce `idea` (spec "Ideas"): band 0 `amplitudeDial`, `phaseDial`;
    /// band 1 `void`, `twoDials`; band 2 `counterRotation`, `silence`; band 3 `threeDials`, `windowChain`; band 4
    /// `fourHarmonics`, `practice`. Deterministic. Cost: O(1).
    static func introduction(of idea: SculptorIdea) -> Int {
        switch idea {
        case .amplitudeDial, .phaseDial: 0
        case .void, .twoDials: 1
        case .counterRotation, .silence: 2
        case .threeDials, .windowChain: 3
        case .fourHarmonics, .practice: 4
        }
    }

    /// Whether every idea of `ideas` is introduced in band `band` or earlier (the shared `CurriculumIdeas.isTaught`
    /// with ``introduction(of:)``).
    static func isTaught(_ ideas: Set<SculptorIdea>, band: Int) -> Bool {
        CurriculumIdeas.isTaught(ideas, band: band, introduction: { (idea: SculptorIdea) -> Int in
            introduction(of: idea)
        })
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: SculptorRecipe
        let witness: SculptorWitness
    }

    /// Compiles `manifest` into its curriculum: ``compileBand(_:band:)`` for every band joined in order through the
    /// shared `CurriculumBandAssembly.joinBands`, the summed rejection counts, and a geometry key repeated across the
    /// catalog refused.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``SculptorCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: SculptorCurriculumManifest)
        throws(SculptorCurriculumError) -> SinewaveSculptorCurriculum {
        let joined: (entries: [SculptorCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: SculptorCurriculumError.self,
                band: { (band: Int) throws(SculptorCurriculumError)
                    -> (entries: [SculptorCurriculumEntry], rejections: [String: Int]) in
                    try Self.compileDetailed(manifest, band: band)
                },
                key: { (entry: SculptorCurriculumEntry) -> String in Self.geometryKey(entry.level) },
                position: { (entry: SculptorCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return SinewaveSculptorCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                          rejections: joined.rejections)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (moves,
    /// fingerprint), with global indices, ids, final budgets, world, tier and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation (at most 64 drafts and 64 start draws), up to
    /// ``maxRepairs`` + 2 level builds and solves, one acceptance and one geometry key, plus the authored checks, the
    /// final builds and one variety plan of the manifest.
    /// - Throws: ``SculptorCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest, or the
    ///   shared filler's shape refusal; ``SculptorCurriculumError/manifest(_:)`` ("authored") when the band has fewer
    ///   than 2 authored recipes; ``SculptorCurriculumError/recipe(index:reason:)`` for an authored recipe the level
    ///   refuses (its refused field's reason code), that fails acceptance (the rejection key), that uses an idea
    ///   introduced after its band ("untaught") or that repeats a key or fingerprint of the band ("duplicate");
    ///   ``SculptorCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted
    ///   attempt, with that level's rejection counts.
    public static func compileBand(_ manifest: SculptorCurriculumManifest,
                                   band: Int) throws(SculptorCurriculumError) -> [SculptorCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: SculptorCurriculumManifest, band: Int
    ) throws(SculptorCurriculumError) -> (entries: [SculptorCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index first; the shape is read only after this check.
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: SculptorBandShape = manifest.shapes[band]
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: SculptorCurriculumManifest.perBand,
            authored: SculptorCurriculumManifest.authoredPerBand, authoredCount: manifest.authored.count,
            attempts: shape.attempts, seed: manifest.seed, as: SculptorCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(SculptorCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, band: band, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                                   CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        let entries: [SculptorCurriculumEntry] = try finalEntries(manifest, band: band, ordered: assembled.values)
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks one authored recipe at budget 60 with moves 1 … 60 and its own slack (never repaired; a recipe with more
    /// than one solving setting fails as "ambiguous"), then its ideas against `band`, and records its key and
    /// fingerprint in `seen` (a known one: "duplicate"). The band shape is never consulted.
    @discardableResult
    static func checkAuthored(_ recipe: SculptorRecipe, index: Int, band: Int,
                              seen: inout Set<String>) throws(SculptorCurriculumError) -> Accepted {
        let level: SinewaveSculptorLevel
        do throws(SinewaveSculptorError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: SculptorWitness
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
    /// duplicate check; the candidate (order = moves, fingerprint and key of the "ss-key" level at budget 60) or the
    /// rejection key.
    static func candidate(_ shape: SculptorBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let fixed: SculptorRecipe
        switch repaired(recipe, band: shape) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        let level: SinewaveSculptorLevel
        do {
            level = try Self.level(from: fixed, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: SculptorWitness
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

    /// The entries of `band` in final order: global indices, ids ss-001 …, final budgets moves + slack, world, tier,
    /// witness fields and variety.
    private static func finalEntries(
        _ manifest: SculptorCurriculumManifest, band: Int, ordered: [Accepted]
    ) throws(SculptorCurriculumError) -> [SculptorCurriculumEntry] {
        let perBand: Int = SculptorCurriculumManifest.perBand
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed,
                                                                           bands: manifest.shapes.count,
                                                                           perBand: perBand)
        var entries: [SculptorCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: SculptorRecipe = ordered[position].recipe
            let witness: SculptorWitness = ordered[position].witness
            let level: SinewaveSculptorLevel
            do throws(SinewaveSculptorError) {
                level = try Self.level(from: recipe, id: CurriculumText.levelID(prefix: idPrefix, index: index),
                                       budget: witness.moveCount + recipe.slack)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            // The stored work is the solver's visited count on the final level; the search does not read the
            // budget, so it equals the accepted witness's work.
            let result: SculptorSolverResult
            do throws(SculptorSolverError) {
                result = try SinewaveSculptorSolver.solve(level, start: nil, budget: workBudget)
            } catch {
                throw .recipe(index: index, reason: "unverified")
            }
            guard case .solved(let final) = result else { throw .recipe(index: index, reason: "unverified") }
            let world: Int = index / 10 + 1
            entries.append(SculptorCurriculumEntry(
                index: index, band: band, world: world, tier: world,
                authored: position < SculptorCurriculumManifest.authoredPerBand, level: level,
                target: witness.target, moves: witness.moves, moveCount: witness.moveCount,
                changedVariables: witness.changedVariables, solutionCount: witness.solutionCount, work: final.work,
                contrast: witness.contrast, idea: recipe.idea, note: recipe.note,
                palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// The variety specification of the curriculum (research D10): scope "r03-g11", palettes molten, aurora, lagoon,
    /// orchid and starlight; loopGlow 0.8 … 1.2 (loop glow), curveThickness 0.85 … 1.15 (curve thickness),
    /// windowHalo 0.9 … 1.1 (window halo).
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(scope: "r03-g11", palettes: ["molten", "aurora", "lagoon", "orchid", "starlight"],
                                   ranges: [VarietyRange(name: "loopGlow", lower: 0.8, upper: 1.2),
                                            VarietyRange(name: "curveThickness", lower: 0.85, upper: 1.15),
                                            VarietyRange(name: "windowHalo", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()

    // MARK: Helpers

    /// Whether `shape` can give a checked level at all: harmonics within 2 … 6; dials within 1 … 12; amplitude lists
    /// within 2 … 9; phase lists within 2 … 8; windows within 1 … 8; voids within 0 … 8; half widths within 0 … 64;
    /// moves within 1 … 32.
    static func fits(_ shape: SculptorBandShape) -> Bool {
        guard CurriculumText.isWithin(shape.harmonics, harmonicBounds),
              CurriculumText.isWithin(shape.dials, dialBounds),
              CurriculumText.isWithin(shape.amplitudeList, amplitudeListBounds),
              CurriculumText.isWithin(shape.phaseList, phaseListBounds),
              CurriculumText.isWithin(shape.windows, Level.windowRange),
              CurriculumText.isWithin(shape.voids, 0...maxVoids),
              CurriculumText.isWithin(shape.halfWidth, halfWidthBounds) else { return false }
        return CurriculumText.isWithin(shape.moves, moveBounds)
    }

    /// The box of half-width `halfWidth` around `point` on both axes, clamped to −512 … 512.
    static func square(around point: LoopPoint, halfWidth: Int) -> SinewaveSculptorLevel.Box {
        let low: Int = Level.coordinateRange.lowerBound
        let high: Int = Level.coordinateRange.upperBound
        return Level.Box(xLo: max(low, point.x - halfWidth), xHi: min(high, point.x + halfWidth),
                         yLo: max(low, point.y - halfWidth), yHi: min(high, point.y + halfWidth))
    }

    /// The order of voids: xLo, then xHi, then yLo, then yHi.
    static func boxOrder(_ a: SinewaveSculptorLevel.Box, _ b: SinewaveSculptorLevel.Box) -> Bool {
        if a.xLo != b.xLo { return a.xLo < b.xLo }
        if a.xHi != b.xHi { return a.xHi < b.xHi }
        if a.yLo != b.yLo { return a.yLo < b.yLo }
        return a.yHi < b.yHi
    }

    /// Whether the rotation of `points` starting at `shift` precedes the one starting at `best`, points compared by
    /// (x, y).
    private static func rotationPrecedes(_ points: [LoopPoint], _ shift: Int, _ best: Int) -> Bool {
        let count: Int = points.count
        for step in 0..<count {
            let a: LoopPoint = points[(shift + step) % count]
            let b: LoopPoint = points[(best + step) % count]
            if a.x != b.x { return a.x < b.x }
            if a.y != b.y { return a.y < b.y }
        }
        return false
    }

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: SinewaveSculptorLevel, budget: Int) -> SinewaveSculptorLevel? {
        try? SinewaveSculptorLevel(id: level.id, harmonics: level.harmonics, windows: level.windows,
                                   voids: level.voids, budget: budget, certifiedImpossible: level.certifiedImpossible)
    }

    /// `recipe` with `voids` in place of its own.
    private static func replacing(_ recipe: SculptorRecipe, voids: [SinewaveSculptorLevel.Box]) -> SculptorRecipe {
        SculptorRecipe(harmonics: recipe.harmonics, windows: recipe.windows, voids: voids, target: recipe.target,
                       slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }
}
