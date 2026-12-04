// PrismSymphonyCompiler — feature R03-G03-03 T-R03G0303-008 (agent B) (FR-R03G0303-003 … 009, 011, 012;
// SC-R03G0303-001 … 003, 006, 007; clarifications 2 … 5; research D2, D3, D4, D8; contract
// specs/r03-g03-03-procedural-level-compiler-and-autho/contracts/curriculum.md). The compiler of the Prism Symphony
// curriculum: the exact level of a recipe, the constructive seeded generator of a band shape, the uniqueness repair,
// the acceptance checks, the geometry key, the ideas a level uses and the deterministic compilation of a manifest (or
// one band of it) into levels through the shared `CurriculumBandFiller`.
//
// Generation (research D2), every draw from the given `SeededRandom` in this fixed order: one list length per
// adjustable prism (an entry of the shape's lengths); the shared count (shape range; more than the adjustable prisms
// gives nil); the fixed count within the shape's range raised to 3 − adjustable − shared (so the three voices can each
// own a prism; an empty range gives nil). Prisms 0 ..< adjustable are adjustable, the rest fixed; the shared prisms
// are the first `shared` of a partial Fisher–Yates over the adjustable prisms. Paths: the prisms in Fisher–Yates
// order, each on a voice drawn from the voices still without a prism (any voice once all have one), a shared prism on
// two different voices drawn the same way; a path of more than 12 prisms gives nil; then each path is shuffled
// (voices A, B, C). Junctions: the count from the shape; the last at the path ends; each earlier one drawn
// componentwise in 0 … the next one's positions, and when equal to it, one voice with a non-zero next position
// (drawn) moved strictly below it (none: nil). Hues, junction by junction: for junction 0 every prism of every
// voice's segment gets a transfer 1 … 11 and the source is free (any hue); for a later junction the segment of a
// voice is the part of its path since the previous junction, its free prism the last unshared prism of the segment
// without a transfer, and every other prism of the segment without a transfer gets one 1 … 11 (voices A, B, C, path
// order). A voice with a free prism reaches every hue except its hue without that prism (no transfer 0); a voice
// without one has a fixed hue. The chord is drawn uniformly from the (kind in the shape's order, root 0 … 11,
// assignment of the three intervals to A, B, C in the order 012, 021, 102, 120, 201, 210) that fit the fixed hues
// and the free voices; none fits: nil. The free prism's transfer (or the source) is set so the voice sounds its
// tone. Lists: each adjustable prism's list is its target transfer plus the first length − 1 of a partial
// Fisher–Yates over the other transfers 1 … 11 (ascending), sorted; fixed prisms list their transfer alone.
// Fixed roots: the count from the shape (more than the junctions: nil) on the first ones of a partial Fisher–Yates
// over the junctions, each the drawn chord's root. Listed pairs: the count from the shape, the first ones of a
// partial Fisher–Yates over the candidate pairs (voice a < voice b, then k_a, then k_b ascending; not implied; target
// hues differ; at least one position reached through an adjustable prism); too few candidates: nil. Starts: up to 64
// draws of one index per adjustable prism until the turn distance Σ min(d, n − d) to the target lies in the shape's
// turns (fixed prisms start at 0); else nil. Slack is the shape's; idea and note nil.
//
// Repair (research D3): at most `maxRepairs` rounds, each a solve of the level (id "ps-key", budget 50, work budget
// 1,000,000); while it reports more than one solving setting and a certificate, the certificate's first solution
// whose indices differ from the recipe's target gives one added constraint the target meets and that solution
// breaks: the first listed pair (order as above, not implied, not listed) whose target hues differ and whose hues in
// that solution are equal, when fewer than the shape's most pairs are listed; else, when fewer than the shape's most
// junctions carry a root, the first junction without one gets the first target root (ascending) at which the other
// solution does not sound it; else the recipe is returned as it stands.
//
// Acceptance order (plan §Architecture): the target holds one in-range index per prism and solves (`judge`), else
// "targetFails"; `PrismSymphonySolver.solve` with the 1,000,000 work budget gives "trivial", "unsolvable" or
// "undecided" unless solved; no certificate → "uncertified"; a solving count other than 1 → "ambiguous"; turns outside
// the range → "outOfBand"; turns + slack above 50 → "overBudget"; no contrast → "noContrast";
// `PrismSymphonyReplay.verify` on the level rebuilt with budget min(50, turns + slack) false → "unverified". The
// generator adds "noCandidate" and "invalidLevel", the band filler's candidate step "duplicate" (fingerprint or
// geometry key already seen). Since the target is judged first, "unsolvable" cannot follow; since a unique level's
// every single turn from the target leaves the only solving setting, "noContrast" cannot follow "ambiguous"; both stay
// as fail-closed keys.
//
// Compilation (clarifications 3, 4, 5; research D1, D4, D8): per band the 2 authored recipes first in written order
// (checked at budget 50 with turns 1 … 50 and their own slack; refused with `recipe(index:reason:)`), then the 18
// generated levels of `CurriculumBandFiller.fill` (level seed derive(seed, i) for global index i, attempt k seeded
// with derive(levelSeed, k); sorted by (turns, fingerprint of the "ps-key" level at budget 50)); ids ps-001 … ps-100
// from the global index; final budget min(50, turns + slack); variety from `LevelVarietyPlanner` over all levels of
// the manifest, so `compileBand` depends only on the manifest and the band index and `compile` equals the
// concatenation of its bands. Integers only in the rules; no clock, no system random source, no file input.
import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Prism Symphony level compiler (see the file header for the rules). Pure and deterministic.
public enum PrismSymphonyCompiler {
    /// The solver work budget per solve: 1,000,000 visited search nodes.
    public static let workBudget: Int = 1_000_000
    /// The most repair rounds per candidate (research D3): 3.
    public static let maxRepairs: Int = 3

    /// The id of the solve and geometry-key levels.
    static let keyID: String = "ps-key"
    /// The budget levels are solved with before their final budget is known (also the largest budget).
    static let solveBudget: Int = 50
    /// The draws for a start whose turn distance lies in the shape's turns.
    static let startTries: Int = 64
    /// The six assignments of a chord's three intervals to the voices A, B, C, in draw order.
    static let assignments: [[Int]] = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]

    // MARK: Level of a recipe

    /// The exact level of `recipe`: its prisms (with their starts), voices, junctions and listed pairs, with `id` and
    /// `budget`. The target is not read (``accept(_:target:turns:slack:)`` checks it).
    ///
    /// Range: any recipe; the level's own ranges apply. Deterministic. Cost: one level validation.
    /// - Throws: the first ``PrismSymphonyError`` of the level initializer.
    public static func level(from recipe: PrismRecipe, id: String,
                             budget: Int) throws(PrismSymphonyError) -> PrismSymphonyLevel {
        try PrismSymphonyLevel(id: id, prisms: recipe.prisms, voices: recipe.voices, junctions: recipe.junctions,
                               neighbours: recipe.neighbours, budget: budget)
    }

    // MARK: Generation

    /// A random recipe within `shape` (research D2; see the file header), drawing only from `random` in a fixed order;
    /// nil when no candidate fits (a shape outside the level ranges, no voice layout, no fitting chord, too few pair
    /// candidates or no start in the shape's turns within 64 draws).
    ///
    /// Every junction of a returned recipe sounds its chord at the target by construction; implied pairs are not
    /// steered, so the target may still fail on one (``accept(_:target:turns:slack:)`` reports "targetFails").
    /// Deterministic: the same shape and generator state give the same recipe and leave the same state. Cost:
    /// O(junctions · 432 + prisms · 11 + positions² + 64 · prisms) integer steps.
    public static func generate(_ shape: PrismBandShape, random: inout SeededRandom) -> PrismRecipe? {
        guard fits(shape) else { return nil }
        let adjustable: Int = shape.adjustable
        var lengths: [Int] = []
        for _ in 0..<adjustable {
            lengths.append(shape.listLengths[random.int(0...(shape.listLengths.count - 1))])
        }
        let shared: Int = random.int(shape.shared)
        guard shared <= adjustable else { return nil }
        let fixedLow: Int = max(shape.fixed.lowerBound, PrismSymphonyLevel.voiceCount - adjustable - shared)
        guard fixedLow <= shape.fixed.upperBound else { return nil }
        let fixed: Int = random.int(fixedLow...shape.fixed.upperBound)
        let count: Int = adjustable + fixed
        let sharedPrisms: Set<Int> = Set(partialShuffle(Array(0..<adjustable), count: shared, random: &random))
        guard let paths = drawPaths(count: count, shared: sharedPrisms, random: &random),
              let positions = drawPositions(shape, paths: paths, random: &random),
              let tuning = drawTuning(shape, paths: paths, positions: positions, shared: sharedPrisms,
                                      count: count, random: &random) else { return nil }
        var allowedLists: [[Int]] = []
        var target: [Int] = []
        for prism in 0..<count {
            let transfer: Int = tuning.transfers[prism]
            if prism < adjustable {
                var others: [Int] = []
                for value in PrismSymphonyLevel.transfers where value != transfer { others.append(value) }
                var allowed: [Int] = partialShuffle(others, count: lengths[prism] - 1, random: &random)
                allowed.append(transfer)
                allowed.sort()
                allowedLists.append(allowed)
                target.append(allowed.firstIndex(of: transfer) ?? 0)
            } else {
                allowedLists.append([transfer])
                target.append(0)
            }
        }
        var voices: [SpectralVoice] = []
        for voice in 0..<PrismSymphonyLevel.voiceCount {
            voices.append(SpectralVoice(source: tuning.sources[voice], path: paths[voice]))
        }
        let rootCount: Int = random.int(shape.fixedRoots)
        guard rootCount <= positions.count else { return nil }
        let rooted: Set<Int> = Set(partialShuffle(Array(0..<positions.count), count: rootCount, random: &random))
        var junctions: [ChordJunction] = []
        for index in 0..<positions.count {
            let chord: (kind: ChordKind, root: Int) = tuning.chords[index]
            junctions.append(ChordJunction(at: positions[index], kind: chord.kind,
                                           root: rooted.contains(index) ? chord.root : nil))
        }
        let pairCount: Int = random.int(shape.pairs)
        let candidates: [NeighbourPair] = pairCandidates(paths: paths, voices: voices, transfers: tuning.transfers,
                                                         adjustable: adjustable)
        guard candidates.count >= pairCount else { return nil }
        let pairs: [NeighbourPair] = partialShuffle(candidates, count: pairCount, random: &random)
        guard let starts = drawStarts(shape, lengths: lengths, target: target, random: &random) else { return nil }
        var prisms: [SpectralPrism] = []
        for prism in 0..<count {
            prisms.append(SpectralPrism(allowed: allowedLists[prism], start: prism < adjustable ? starts[prism] : 0))
        }
        return PrismRecipe(prisms: prisms, voices: voices, junctions: junctions, neighbours: pairs,
                           target: PrismSettings(indices: target), slack: shape.slack, idea: nil, note: nil)
    }

    // MARK: Repair

    /// The recipe with at most ``maxRepairs`` added listed pairs or fixed roots that cut extra solving settings
    /// (research D3; see the file header), never past the shape's most pairs (`pairs.upperBound`) or most rooted
    /// junctions (`fixedRoots.upperBound`). Returns `recipe` unchanged when its level is refused, unsolved, undecided,
    /// already unique, without a certificate, with a target out of range, or when no constraint can be added.
    ///
    /// The target still solves after every added constraint (each holds at the target's hues). Deterministic (no
    /// random source). Cost: at most ``maxRepairs`` level validations and solves within ``workBudget``, plus one
    /// pass over the certificate's solutions and O(positions²) pair tests per round.
    public static func repair(_ recipe: PrismRecipe, shape: PrismBandShape) -> PrismRecipe {
        var current: PrismRecipe = recipe
        for _ in 0..<maxRepairs {
            guard let next = repairStep(current, shape: shape) else { return current }
            current = next
        }
        return current
    }

    /// One repair round: the recipe with one added constraint, or nil when nothing is (or can be) added.
    static func repairStep(_ recipe: PrismRecipe, shape: PrismBandShape) -> PrismRecipe? {
        let level: PrismSymphonyLevel
        do {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return nil
        }
        guard inRange(recipe.target, level: level) else { return nil }
        let result: PrismSolverResult
        do {
            result = try PrismSymphonySolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return nil
        }
        let witness: PrismWitness
        switch result {
        case .solved(let found), .trivial(let found): witness = found
        case .unsolvable, .undecided: return nil
        }
        guard witness.solvingSettings > 1, let certificate = witness.certificate,
              let other = firstOtherSolution(level, certificate: certificate, target: recipe.target) else { return nil }
        let targetHues: [[HueStep]] = PrismSymphonyField.hues(level, recipe.target)
        let otherHues: [[HueStep]] = PrismSymphonyField.hues(level, other)
        if recipe.neighbours.count < shape.pairs.upperBound,
           let pair = cuttingPair(level, targetHues: targetHues, otherHues: otherHues) {
            return PrismRecipe(prisms: recipe.prisms, voices: recipe.voices, junctions: recipe.junctions,
                               neighbours: recipe.neighbours + [pair], target: recipe.target, slack: recipe.slack,
                               idea: recipe.idea, note: recipe.note)
        }
        var rootedCount: Int = 0
        for junction in recipe.junctions where junction.root != nil { rootedCount += 1 }
        guard rootedCount < shape.fixedRoots.upperBound else { return nil }
        for index in 0..<recipe.junctions.count where recipe.junctions[index].root == nil {
            let junction: ChordJunction = recipe.junctions[index]
            var targetTones: [HueStep] = []
            var otherTones: [HueStep] = []
            for voice in 0..<PrismSymphonyLevel.voiceCount {
                targetTones.append(targetHues[voice][junction.at[voice]])
                otherTones.append(otherHues[voice][junction.at[voice]])
            }
            let otherRoots: [HueStep] = junction.kind.roots(sounding: otherTones)
            for root in junction.kind.roots(sounding: targetTones) where !otherRoots.contains(root) {
                var junctions: [ChordJunction] = recipe.junctions
                junctions[index] = ChordJunction(at: junction.at, kind: junction.kind, root: root.rawValue)
                return PrismRecipe(prisms: recipe.prisms, voices: recipe.voices, junctions: junctions,
                                   neighbours: recipe.neighbours, target: recipe.target, slack: recipe.slack,
                                   idea: recipe.idea, note: recipe.note)
            }
        }
        return nil
    }

    /// The certificate's first solution (odometer order) whose full indices (fixed prisms 0) differ from `target`.
    private static func firstOtherSolution(_ level: PrismSymphonyLevel, certificate: ProductRefutation,
                                           target: PrismSettings) -> PrismSettings? {
        let variables: [Int] = level.adjustablePrisms
        for solution in certificate.solutions where solution.count == variables.count {
            var indices: [Int] = Array(repeating: 0, count: level.prisms.count)
            for position in 0..<variables.count { indices[variables[position]] = solution[position] }
            if indices != target.indices { return PrismSettings(indices: indices) }
        }
        return nil
    }

    /// The first pair (voice a < voice b, then k_a, then k_b) not implied and not listed whose target hues differ and
    /// whose other hues are equal, or nil.
    private static func cuttingPair(_ level: PrismSymphonyLevel, targetHues: [[HueStep]],
                                    otherHues: [[HueStep]]) -> NeighbourPair? {
        let known: [NeighbourPair] = level.neighbours + level.impliedPairs
        let voiceCount: Int = PrismSymphonyLevel.voiceCount
        for first in 0..<voiceCount {
            for firstK in 0...level.voices[first].path.count {
                for second in (first + 1)..<voiceCount {
                    for secondK in 0...level.voices[second].path.count {
                        let pair: NeighbourPair = NeighbourPair(a: VoicePosition(voice: first, k: firstK),
                                                                b: VoicePosition(voice: second, k: secondK))
                        guard targetHues[first][firstK] != targetHues[second][secondK],
                              otherHues[first][firstK] == otherHues[second][secondK] else { continue }
                        var listed: Bool = false
                        for existing in known where existing.joinsSamePositions(as: pair) { listed = true }
                        if !listed { return pair }
                    }
                }
            }
        }
        return nil
    }

    // MARK: Acceptance

    /// The acceptance checks of a candidate level in order (see the file header): the accepted witness, or the
    /// rejection with its key ("targetFails", "trivial", "unsolvable", "undecided", "uncertified", "ambiguous",
    /// "outOfBand", "overBudget", "noContrast" or "unverified"). The duplicate check needs the compilation's history
    /// and is made by the band filler's candidate step.
    ///
    /// Range: any checked level; `target` any settings (a wrong count or an out-of-range index is "targetFails");
    /// `turns` any range; `slack` any integer. Deterministic. Cost: one judgement, one solve within ``workBudget``
    /// (with its contrast judgements), one level validation and one replay.
    public static func accept(_ level: PrismSymphonyLevel, target: PrismSettings, turns: ClosedRange<Int>,
                              slack: Int) -> Result<PrismWitness, CurriculumRejection> {
        guard inRange(target, level: level), PrismSymphonyField.judge(level, target).isSolved else {
            return .failure(CurriculumRejection(reason: "targetFails"))
        }
        let result: PrismSolverResult
        do {
            result = try PrismSymphonySolver.solve(level, start: nil, budget: workBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "undecided"))
        }
        let witness: PrismWitness
        switch result {
        case .trivial: return .failure(CurriculumRejection(reason: "trivial"))
        case .unsolvable: return .failure(CurriculumRejection(reason: "unsolvable"))
        case .undecided: return .failure(CurriculumRejection(reason: "undecided"))
        case .solved(let found): witness = found
        }
        guard witness.certificate != nil else { return .failure(CurriculumRejection(reason: "uncertified")) }
        guard witness.solvingSettings == 1 else { return .failure(CurriculumRejection(reason: "ambiguous")) }
        guard turns.contains(witness.turnCount) else { return .failure(CurriculumRejection(reason: "outOfBand")) }
        guard witness.turnCount + slack <= solveBudget else {
            return .failure(CurriculumRejection(reason: "overBudget"))
        }
        guard witness.contrast != nil else { return .failure(CurriculumRejection(reason: "noContrast")) }
        guard let finalLevel = rebudgeted(level, budget: min(solveBudget, witness.turnCount + slack)),
              PrismSymphonyReplay.verify(finalLevel, witness: witness) else {
            return .failure(CurriculumRejection(reason: "unverified"))
        }
        return .success(witness)
    }

    /// The geometry key: the fingerprint of `level` rebuilt with id "ps-key" and every prism's start index 0 (same
    /// prisms' lists, voices, junctions, pairs, budget and flag), so levels differing only in id and starts share it.
    ///
    /// Deterministic (64 lowercase hex characters). Cost: one level validation and one encoding.
    public static func geometryKey(_ level: PrismSymphonyLevel) -> String {
        key(level, budget: level.budget)
    }

    /// The ideas a level and its witness use (spec clarification 3, data model): `oneChord` always; `turnBack` when a
    /// witness turn is −1; `twoChords` with 2 or more junctions or a diminished junction; `sharedPrism` with a prism on
    /// 2 or more voices; `neighbours` with a listed pair; `fixedRoot` with a junction carrying a root or a suspended
    /// junction; `newChords` with an augmented or quartal junction; never `practice`.
    ///
    /// Deterministic. Cost: O(prisms + voices · path + junctions + turns).
    public static func ideas(_ level: PrismSymphonyLevel, witness: PrismWitness) -> Set<PrismIdea> {
        var result: Set<PrismIdea> = [.oneChord]
        for move in witness.turns where move.delta == -1 { result.insert(.turnBack) }
        if level.junctions.count >= 2 { result.insert(.twoChords) }
        for junction in level.junctions {
            if junction.kind == .diminished { result.insert(.twoChords) }
            if junction.root != nil || junction.kind == .suspended { result.insert(.fixedRoot) }
            if junction.kind == .augmented || junction.kind == .quartal { result.insert(.newChords) }
        }
        var voicesThrough: [Int] = Array(repeating: 0, count: level.prisms.count)
        for voice in level.voices {
            for prism in voice.path where prism >= 0 && prism < voicesThrough.count { voicesThrough[prism] += 1 }
        }
        for count in voicesThrough where count >= 2 { result.insert(.sharedPrism) }
        if !level.neighbours.isEmpty { result.insert(.neighbours) }
        return result
    }

    // MARK: Compilation

    /// One accepted level before ordering: its recipe (with any repairs) and witness.
    struct Accepted: Sendable {
        let recipe: PrismRecipe
        let witness: PrismWitness
    }

    /// Compiles `manifest` into its curriculum: the concatenation of ``compileBand(_:band:)`` for every band, the
    /// summed rejection counts, and a final check that no geometry key repeats across bands.
    ///
    /// Deterministic: a pure function of the manifest (no clock, no system random source, no file input). Cost: the
    /// sum of the band compilations plus one key per level.
    /// - Throws: the first band's error (see ``compileBand(_:band:)``); a geometry key that repeats across bands gives
    ///   ``PrismCurriculumError/exhausted(band:level:rejections:)`` for the later level with `["duplicate": 1]`.
    public static func compile(_ manifest: PrismCurriculumManifest) throws(PrismCurriculumError) -> PrismCurriculum {
        var entries: [PrismCurriculumEntry] = []
        var totals: [String: Int] = [:]
        for band in 0..<manifest.shapes.count {
            let part: (entries: [PrismCurriculumEntry], rejections: [String: Int]) =
                try compileDetailed(manifest, band: band)
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { totals[reason, default: 0] += count }
        }
        var seen: Set<String> = []
        for entry in entries {
            guard seen.insert(key(entry.level, budget: solveBudget)).inserted else {
                throw .exhausted(band: entry.band, level: entry.index, rejections: ["duplicate": 1])
            }
        }
        return PrismCurriculum(id: manifest.id, seed: manifest.seed, entries: entries, rejections: totals)
    }

    /// Compiles band `band` of `manifest`: its 2 authored recipes, then its generated levels sorted by (turns,
    /// fingerprint), with global indices, ids, final budgets and variety exactly as in ``compile(_:)``.
    ///
    /// Deterministic; depends only on the manifest and `band` (seeds from global level indices). Cost: at most
    /// (perBand − 2) · attempts candidates, each one generation, up to two level builds, up to ``maxRepairs`` repair
    /// solves and one acceptance, plus the authored checks, the final builds and one variety plan of the manifest.
    /// - Throws: ``PrismCurriculumError/shape(band:reason:)`` ("band") for a band outside the manifest;
    ///   ``PrismCurriculumError/manifest(_:)`` ("authored") when the band has fewer than 2 authored recipes;
    ///   ``PrismCurriculumError/recipe(index:reason:)`` for an authored recipe the level refuses (its reason code),
    ///   that fails acceptance (the rejection key) or that repeats a key of the band ("duplicate");
    ///   ``PrismCurriculumError/exhausted(band:level:rejections:)`` for a generated level without an accepted attempt,
    ///   with that level's rejection counts (the shared filler's refusal, same values).
    public static func compileBand(_ manifest: PrismCurriculumManifest,
                                   band: Int) throws(PrismCurriculumError) -> [PrismCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// One band's entries and the rejection counts of its generated levels.
    static func compileDetailed(
        _ manifest: PrismCurriculumManifest, band: Int
    ) throws(PrismCurriculumError) -> (entries: [PrismCurriculumEntry], rejections: [String: Int]) {
        guard band >= 0 && band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let perBand: Int = PrismCurriculumManifest.perBand
        let authoredPerBand: Int = PrismCurriculumManifest.authoredPerBand
        guard manifest.authored.count >= (band + 1) * authoredPerBand else { throw .manifest("authored") }
        let shape: PrismBandShape = manifest.shapes[band]
        var seen: Set<String> = []
        var ordered: [Accepted] = []
        for position in 0..<authoredPerBand {
            let authoredIndex: Int = band * authoredPerBand + position
            let recipe: PrismRecipe = manifest.authored[authoredIndex]
            let witness: PrismWitness = try checkAuthored(recipe, index: authoredIndex, seen: &seen)
            ordered.append(Accepted(recipe: recipe, witness: witness))
        }
        let filled: CurriculumBandFill<Accepted>
        do throws(CurriculumFillError) {
            filled = try CurriculumBandFiller.fill(
                band: band, perBand: perBand, authored: authoredPerBand, attempts: shape.attempts,
                seed: manifest.seed, seen: seen
            ) { (random: inout SeededRandom, known: Set<String>) -> Result<CurriculumCandidate<Accepted>,
                                                                          CurriculumRejection> in
                Self.candidate(shape, random: &random, seen: known)
            }
        } catch {
            switch error {
            case .exhausted(let failedBand, let level, let rejections):
                throw .exhausted(band: failedBand, level: level, rejections: rejections)
            case .shape(let reason):
                throw .shape(band: band, reason: reason)
            }
        }
        for accepted in filled.generated { ordered.append(accepted.value) }
        let entries: [PrismCurriculumEntry] = try finalEntries(manifest, band: band, ordered: ordered)
        return (entries: entries, rejections: filled.rejections)
    }

    /// Checks one authored recipe at budget 50 with turns 1 … 50 and its own slack, and records its key and
    /// fingerprint.
    private static func checkAuthored(_ recipe: PrismRecipe, index: Int,
                                      seen: inout Set<String>) throws(PrismCurriculumError) -> PrismWitness {
        let level: PrismSymphonyLevel
        do throws(PrismSymphonyError) {
            level = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            throw .recipe(index: index, reason: error.reasonCode)
        }
        let witness: PrismWitness
        switch accept(level, target: recipe.target, turns: 1...solveBudget, slack: recipe.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            throw .recipe(index: index, reason: "duplicate")
        }
        seen.insert(key)
        seen.insert(fingerprint)
        return witness
    }

    /// One generation attempt: generate, build, repair, rebuild, accept and the duplicate check; the candidate
    /// (order = turns, fingerprint and key of the "ps-key" level at budget 50) or the rejection key.
    static func candidate(_ shape: PrismBandShape, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        guard let recipe = generate(shape, random: &random) else {
            return .failure(CurriculumRejection(reason: "noCandidate"))
        }
        do {
            _ = try Self.level(from: recipe, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let repaired: PrismRecipe = repair(recipe, shape: shape)
        let level: PrismSymphonyLevel
        do {
            level = try Self.level(from: repaired, id: keyID, budget: solveBudget)
        } catch {
            return .failure(CurriculumRejection(reason: "invalidLevel"))
        }
        let witness: PrismWitness
        switch accept(level, target: repaired.target, turns: shape.turns, slack: repaired.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let key: String = geometryKey(level)
        let fingerprint: String = level.fingerprint
        guard !seen.contains(key), !seen.contains(fingerprint) else {
            return .failure(CurriculumRejection(reason: "duplicate"))
        }
        return .success(CurriculumCandidate(value: Accepted(recipe: repaired, witness: witness),
                                            order: witness.turnCount, fingerprint: fingerprint, key: key))
    }

    /// The entries of `band` in final order: global indices, ids ps-001 …, final budgets, witness fields and variety.
    private static func finalEntries(_ manifest: PrismCurriculumManifest, band: Int,
                                     ordered: [Accepted]) throws(PrismCurriculumError) -> [PrismCurriculumEntry] {
        let perBand: Int = PrismCurriculumManifest.perBand
        let varieties: [LevelVariety] = plannedVariety(manifest)
        var entries: [PrismCurriculumEntry] = []
        for position in 0..<ordered.count {
            let index: Int = band * perBand + position
            let recipe: PrismRecipe = ordered[position].recipe
            let witness: PrismWitness = ordered[position].witness
            let budget: Int = min(solveBudget, witness.turnCount + recipe.slack)
            let level: PrismSymphonyLevel
            do throws(PrismSymphonyError) {
                level = try Self.level(from: recipe, id: levelID(index), budget: budget)
            } catch {
                throw .recipe(index: index, reason: error.reasonCode)
            }
            guard index < varieties.count else { throw .manifest("variety") }
            entries.append(PrismCurriculumEntry(
                index: index, band: band, level: level, target: witness.target, turns: witness.turns,
                turnCount: witness.turnCount, fewestSets: witness.fewestSets,
                solvingSettings: witness.solvingSettings, contrast: witness.contrast, idea: recipe.idea,
                note: recipe.note, palette: varieties[index].paletteID, variety: varieties[index].values))
        }
        return entries
    }

    /// The id of global level `index`: "ps-" and index + 1 with at least 3 digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        let padding: String = String(repeating: "0", count: max(0, 3 - number.count))
        return "ps-" + padding + number
    }

    /// The variety of every level of `manifest` (shapes · perBand levels): seeds derive(seed, i), bands i / perBand.
    static func plannedVariety(_ manifest: PrismCurriculumManifest) -> [LevelVariety] {
        let perBand: Int = PrismCurriculumManifest.perBand
        var seeds: [UInt64] = []
        var bands: [Int] = []
        for index in 0..<(manifest.shapes.count * perBand) {
            seeds.append(SeedDerivation.derive(manifest.seed, index: UInt64(index)))
            bands.append(index / perBand)
        }
        return LevelVarietyPlanner.plan(varietySpec, seeds: seeds, bands: bands)
    }

    /// The variety specification of the curriculum (research D8).
    static var varietySpec: VarietySpec {
        do {
            return try VarietySpec(scope: "r03-g03", palettes: ["prism", "opal", "nebula", "glacier", "sunset"],
                                   ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                                            VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08),
                                            VarietyRange(name: "tubeScale", lower: 0.8, upper: 1.2)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }

    // MARK: Level helpers

    /// Whether `target` holds one in-range index per prism of `level`.
    private static func inRange(_ target: PrismSettings, level: PrismSymphonyLevel) -> Bool {
        guard target.indices.count == level.prisms.count else { return false }
        for prism in 0..<level.prisms.count
        where target.indices[prism] < 0 || target.indices[prism] >= level.prisms[prism].allowed.count {
            return false
        }
        return true
    }

    /// `level` with another budget (nil when the budget is refused).
    private static func rebudgeted(_ level: PrismSymphonyLevel, budget: Int) -> PrismSymphonyLevel? {
        try? PrismSymphonyLevel(id: level.id, prisms: level.prisms, voices: level.voices, junctions: level.junctions,
                                neighbours: level.neighbours, budget: budget,
                                certifiedImpossible: level.certifiedImpossible)
    }

    /// The fingerprint of `level` with id "ps-key", every start 0 and `budget`.
    static func key(_ level: PrismSymphonyLevel, budget: Int) -> String {
        var prisms: [SpectralPrism] = []
        for prism in level.prisms { prisms.append(SpectralPrism(allowed: prism.allowed, start: 0)) }
        do {
            let keyed: PrismSymphonyLevel = try PrismSymphonyLevel(
                id: keyID, prisms: prisms, voices: level.voices, junctions: level.junctions,
                neighbours: level.neighbours, budget: budget, certifiedImpossible: level.certifiedImpossible)
            return keyed.fingerprint
        } catch {
            preconditionFailure("a checked level with starts 0 is always valid: \(error)")
        }
    }

    // MARK: Generation helpers

    /// The hidden target of a draft: every prism's transfer, the three sources and each junction's drawn chord.
    struct Tuning {
        let transfers: [Int]
        let sources: [Int]
        let chords: [(kind: ChordKind, root: Int)]
    }

    /// Whether `shape` can give a checked level at all (counts within the level ranges).
    static func fits(_ shape: PrismBandShape) -> Bool {
        guard PrismSymphonyLevel.prismCounts.contains(shape.adjustable), !shape.listLengths.isEmpty,
              !shape.kinds.isEmpty else { return false }
        for length in shape.listLengths where length < 2 || length > PrismSymphonyLevel.allowedCounts.upperBound {
            return false
        }
        guard shape.fixed.lowerBound >= 0,
              shape.adjustable + shape.fixed.upperBound <= PrismSymphonyLevel.prismCounts.upperBound,
              shape.shared.lowerBound >= 0,
              shape.junctions.lowerBound >= PrismSymphonyLevel.junctionCounts.lowerBound,
              shape.junctions.upperBound <= PrismSymphonyLevel.junctionCounts.upperBound,
              shape.fixedRoots.lowerBound >= 0,
              shape.pairs.lowerBound >= 0,
              shape.pairs.upperBound <= PrismSymphonyLevel.neighbourCounts.upperBound else { return false }
        return true
    }

    /// The first `count` entries of a Fisher–Yates pass from the front of `values` (entry i swapped with a drawn
    /// entry i … n − 1); all of them, shuffled, when `count` ≥ n.
    static func partialShuffle<T>(_ values: [T], count: Int, random: inout SeededRandom) -> [T] {
        var result: [T] = values
        let total: Int = result.count
        let taken: Int = max(0, min(count, total))
        for index in 0..<taken {
            let other: Int = random.int(index...(total - 1))
            result.swapAt(index, other)
        }
        return Array(result.prefix(taken))
    }

    /// The voices' paths: prisms in shuffled order, each on a voice still without a prism while one is left (a
    /// shared prism on two different voices), then each path shuffled; nil for an empty or over-long path.
    private static func drawPaths(count: Int, shared: Set<Int>, random: inout SeededRandom) -> [[Int]]? {
        let voiceCount: Int = PrismSymphonyLevel.voiceCount
        let order: [Int] = partialShuffle(Array(0..<count), count: count, random: &random)
        var paths: [[Int]] = Array(repeating: [], count: voiceCount)
        for prism in order {
            var empty: [Int] = []
            for voice in 0..<voiceCount where paths[voice].isEmpty { empty.append(voice) }
            let first: Int = empty.isEmpty ? random.int(0...(voiceCount - 1))
                                           : empty[random.int(0...(empty.count - 1))]
            paths[first].append(prism)
            guard shared.contains(prism) else { continue }
            var rest: [Int] = []
            for voice in empty where voice != first { rest.append(voice) }
            if rest.isEmpty {
                for voice in 0..<voiceCount where voice != first { rest.append(voice) }
            }
            paths[rest[random.int(0...(rest.count - 1))]].append(prism)
        }
        for path in paths where path.isEmpty || path.count > PrismSymphonyLevel.pathLengths.upperBound {
            return nil
        }
        var shuffled: [[Int]] = []
        for path in paths { shuffled.append(partialShuffle(path, count: path.count, random: &random)) }
        return shuffled
    }

    /// The junction positions: the count from the shape, the last at the path ends, each earlier one componentwise
    /// at most the next and strictly below it on at least one voice; nil when no voice can move below.
    private static func drawPositions(_ shape: PrismBandShape, paths: [[Int]],
                                      random: inout SeededRandom) -> [[Int]]? {
        let junctionCount: Int = random.int(shape.junctions)
        var positions: [[Int]] = Array(repeating: [], count: junctionCount)
        var ends: [Int] = []
        for path in paths { ends.append(path.count) }
        positions[junctionCount - 1] = ends
        var index: Int = junctionCount - 2
        while index >= 0 {
            let next: [Int] = positions[index + 1]
            var at: [Int] = []
            for voice in 0..<next.count { at.append(random.int(0...next[voice])) }
            if at == next {
                var movable: [Int] = []
                for voice in 0..<next.count where next[voice] > 0 { movable.append(voice) }
                guard !movable.isEmpty else { return nil }
                let voice: Int = movable[random.int(0...(movable.count - 1))]
                at[voice] = random.int(0...(next[voice] - 1))
            }
            positions[index] = at
            index -= 1
        }
        return positions
    }

    /// The transfers, sources and chords of the hidden target, junction by junction (see the file header); nil when
    /// a junction has no fitting chord.
    private static func drawTuning(_ shape: PrismBandShape, paths: [[Int]], positions: [[Int]], shared: Set<Int>,
                                   count: Int, random: inout SeededRandom) -> Tuning? {
        let voiceCount: Int = PrismSymphonyLevel.voiceCount
        var transfers: [Int?] = Array(repeating: nil, count: count)
        var sources: [Int] = Array(repeating: 0, count: voiceCount)
        var chords: [(kind: ChordKind, root: Int)] = []
        var previous: [Int] = Array(repeating: 0, count: voiceCount)
        for junction in 0..<positions.count {
            let at: [Int] = positions[junction]
            var free: [Int?] = Array(repeating: nil, count: voiceCount)
            for voice in 0..<voiceCount {
                let segment: [Int] = Array(paths[voice][previous[voice]..<at[voice]])
                var chosen: Int? = nil
                if junction > 0 {
                    for prism in segment where !shared.contains(prism) && transfers[prism] == nil { chosen = prism }
                }
                free[voice] = chosen
                for prism in segment where prism != chosen && transfers[prism] == nil {
                    transfers[prism] = random.int(PrismSymphonyLevel.transfers)
                }
            }
            var base: [Int] = []
            for voice in 0..<voiceCount {
                var hue: Int = junction == 0 ? 0 : sources[voice]
                for prism in paths[voice][0..<at[voice]] where prism != free[voice] {
                    hue = (hue + (transfers[prism] ?? 0)) % HueStep.count
                }
                base.append(hue)
            }
            var options: [(kind: ChordKind, root: Int, assignment: [Int])] = []
            for kind in shape.kinds {
                for root in 0..<HueStep.count {
                    for assignment in assignments where fitsChord(kind, root: root, assignment: assignment,
                                                                  base: base, free: free, atSources: junction == 0) {
                        options.append((kind: kind, root: root, assignment: assignment))
                    }
                }
            }
            guard !options.isEmpty else { return nil }
            let pick: (kind: ChordKind, root: Int, assignment: [Int]) = options[random.int(0...(options.count - 1))]
            let intervals: [Int] = pick.kind.intervals
            for voice in 0..<voiceCount {
                let tone: Int = (pick.root + intervals[pick.assignment[voice]]) % HueStep.count
                let shift: Int = ((tone - base[voice]) % HueStep.count + HueStep.count) % HueStep.count
                if junction == 0 {
                    sources[voice] = shift
                } else if let prism = free[voice] {
                    transfers[prism] = shift
                }
            }
            chords.append((kind: pick.kind, root: pick.root))
            previous = at
        }
        var result: [Int] = []
        for transfer in transfers {
            guard let transfer else { return nil }
            result.append(transfer)
        }
        return Tuning(transfers: result, sources: sources, chords: chords)
    }

    /// Whether the chord `kind` at `root` with `assignment` fits: at the sources every voice is free; later a voice
    /// with a free prism needs a tone other than its base hue and a voice without one exactly its base hue.
    private static func fitsChord(_ kind: ChordKind, root: Int, assignment: [Int], base: [Int], free: [Int?],
                                  atSources: Bool) -> Bool {
        if atSources { return true }
        let intervals: [Int] = kind.intervals
        for voice in 0..<base.count {
            let tone: Int = (root + intervals[assignment[voice]]) % HueStep.count
            if free[voice] == nil {
                if tone != base[voice] { return false }
            } else if tone == base[voice] {
                return false
            }
        }
        return true
    }

    /// The candidate listed pairs at the target: voice a < voice b, then k_a, then k_b ascending; not implied; target
    /// hues differ; at least one position reached through an adjustable prism (index < `adjustable`).
    private static func pairCandidates(paths: [[Int]], voices: [SpectralVoice], transfers: [Int],
                                       adjustable: Int) -> [NeighbourPair] {
        let voiceCount: Int = PrismSymphonyLevel.voiceCount
        var hues: [[Int]] = []
        var reached: [[Bool]] = []
        for voice in 0..<voiceCount {
            var hue: Int = voices[voice].source
            var adjusted: Bool = false
            var row: [Int] = [hue]
            var flags: [Bool] = [false]
            for prism in paths[voice] {
                hue = (hue + transfers[prism]) % HueStep.count
                if prism < adjustable { adjusted = true }
                row.append(hue)
                flags.append(adjusted)
            }
            hues.append(row)
            reached.append(flags)
        }
        let implied: [NeighbourPair] = PrismSymphonyLevel.implied(prismCount: transfers.count, voices: voices)
        var result: [NeighbourPair] = []
        for first in 0..<voiceCount {
            for firstK in 0...paths[first].count {
                for second in (first + 1)..<voiceCount {
                    for secondK in 0...paths[second].count {
                        guard hues[first][firstK] != hues[second][secondK],
                              reached[first][firstK] || reached[second][secondK] else { continue }
                        let pair: NeighbourPair = NeighbourPair(a: VoicePosition(voice: first, k: firstK),
                                                                b: VoicePosition(voice: second, k: secondK))
                        var isImplied: Bool = false
                        for known in implied where known.joinsSamePositions(as: pair) { isImplied = true }
                        if !isImplied { result.append(pair) }
                    }
                }
            }
        }
        return result
    }

    /// Up to 64 draws of one start index per adjustable prism until the turn distance to `target` lies in the
    /// shape's turns; nil otherwise.
    private static func drawStarts(_ shape: PrismBandShape, lengths: [Int], target: [Int],
                                   random: inout SeededRandom) -> [Int]? {
        for _ in 0..<startTries {
            var starts: [Int] = []
            for length in lengths { starts.append(random.int(0...(length - 1))) }
            var distance: Int = 0
            for prism in 0..<lengths.count {
                let length: Int = lengths[prism]
                let forward: Int = ((target[prism] - starts[prism]) % length + length) % length
                distance += min(forward, length - forward)
            }
            if shape.turns.contains(distance) { return starts }
        }
        return nil
    }
}
