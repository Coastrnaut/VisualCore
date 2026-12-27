// GeodeLocksmithCompiler — feature R03-G25-03 T-R03G2503-019, 021, 024, 025 (agent A) (FR-R03G2503-001, -002, -004,
// -005, -007, -008, -009, -011, -012; research D2 … D4; contract
// specs/r03-g25-03-procedural-level-compiler-and-autho/contracts/compiler.md). The compiler of the Geode Locksmith
// curriculum: the seeded draft of a geode and a hidden state, the exact counter of opening states on the committed
// kernel (`GeodeLocksmithGeode.keyCells` and `judgement`), the lock repair, the start drawn around the hidden state,
// the acceptance after the R03-G25-02 solver, the ideas, the geometry key over the twelve lattice symmetries
// (`HexSymmetry`) and the deterministic compilation of a manifest, a band or one slot. Every game-free step is the
// shared VisualCore one (`CurriculumRepair`, `CurriculumDraw`, `RingTurns`, `CurriculumAcceptance`, `CurriculumIdeas`,
// `CanonicalJSON`, `CurriculumBandAssembly`, `CurriculumBandFiller`, `LevelVarietyPlanner`), never a copy.
//
// One attempt (normative order; every draw is `SeededRandom.int(_:)` over an inclusive range, also for one value):
// 1 per ring index its crystal count, then that many indices into the ring's unused cells (`HexCell.ring(index + 1)`
// order); 2 per ring its hidden turn 0 … 5; 3 the hidden normal 0 … 5; 4 the hidden offset; 5 the pre-lock count, then
// that many indices into the unlocked rings, ascending; the target is the key at the hidden state (`invalidLevel` when
// empty); without a draw, the repair: while more than one state opens, lock at its hidden turn the free ring where the
// first other opening differs whose lock leaves the fewest openings, the inner one on a tie (`ambiguous` when none is
// left to lock); 6 the start: up to 16 tries of one shift per variable (normal, offset, free rings inside out), skipped
// when hidden, open or at a distance outside the band's moves (`noStart`); without a draw, the "gl-key" level
// (`invalidLevel`), the solve and the shared acceptance, the idea gate (`untaught`) and the seen keys (`duplicate`).
//
// No level exists at the hidden state (the level refuses a start that opens), so the counter, the repair and the start
// work on the draft. A vector is [normal, offset + R, turn of each free ring inside out] over the domains [6, 2R + 1,
// 6 …], the solver's order; its length shrinks when a ring is locked.
//
// Seeds: level derive(S, 20 · band + position), attempt derive(levelSeed, k), authored recipe i derive(derive(S,
// 1000 + i), k). A band is its two authored levels, then its 18 generated ones sorted by (moves, "gl-key" fingerprint).
// Integers only in the rules; no clock, no system random source, no file input; sets serve membership only.

import Foundation
import VisualCoreMath
import VisualCoreSimulation

/// The Geode Locksmith level compiler (see the file header for the rules).
///
/// A namespace without state: every member is pure and deterministic; ranges and costs are given per member.
public enum GeodeLocksmithCompiler {
    typealias Manifest = GeodeLocksmithCurriculumManifest

    /// The solver budget of the acceptance: 20,000 visited nodes (`GeodeLocksmithSolver.defaultBudget`; a checked level
    /// visits at most 10,885). Cost: O(1). Deterministic.
    public static let workBudget: Int = GeodeLocksmithSolver.defaultBudget
    /// The most lock repair rounds per candidate: 3. Cost: O(1). Deterministic.
    public static let maxRepairs: Int = 3

    /// The start draws before an attempt is `noStart`: 16.
    static let startTries: Int = 16
    /// The base index of the authored search seeds: recipe i searches derive(derive(S, 1000 + i), k).
    static let authoredSeedBase: UInt64 = 1_000
    /// The base of the probe seeds: attempt k of band b draws from derive(0x2503 ^ (b + 1), k).
    static let probeSeedBase: UInt64 = 0x2503
    /// The crystal count from which a level uses `crowd`: 12.
    static let crowdCrystals: Int = 12

    // MARK: Compilation

    /// Compiles `manifest` into its catalog: every band of ``compileBand(_:band:)`` in order, the rejection counts of
    /// the generated attempts summed, a geometry key repeated across the catalog refused.
    ///
    /// Range: any checked manifest. Deterministic: a pure function of the manifest. Cost: the sum of the band
    /// compilations (about 10 s in a debug host build for the standard manifest, below 1 s in release).
    /// - Throws: the first band's error; `exhausted` with `["duplicate": 1]` for a key repeated across bands. No
    ///   partial catalog is returned.
    public static func compile(_ manifest: GeodeLocksmithCurriculumManifest)
        throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum {
        try compile(manifest, onBand: { (_: Int, _: [String: Int]) -> Void in })
    }

    /// Compiles band `band` of `manifest`: its two authored levels, then its 18 generated ones sorted by (moves,
    /// "gl-key" fingerprint), exactly as in ``compile(_:)``.
    ///
    /// Range: any checked manifest; `band` any integer (outside the manifest refused). Deterministic. Cost: 2 authored
    /// attempts and at most 18 · attempts generated ones, each at most four counters of 9,072 states and one solve.
    /// - Throws: `shape(band:reason: "band")` for a band outside the manifest; `recipe(index:reason:)` for a refused
    ///   authored level; `exhausted(band:level:rejections:)` for a generated level without an accepted attempt.
    public static func compileBand(_ manifest: GeodeLocksmithCurriculumManifest,
                                   band: Int) throws(GeodeLocksmithCurriculumError) -> [GeodeLocksmithCurriculumEntry] {
        try compileDetailed(manifest, band: band).entries
    }

    /// Compiles the single generated slot `slot` of band `band` given `seen`: the keys and "gl-key" fingerprints of the
    /// band's authored levels and of its generated levels of lower slots.
    ///
    /// The entry stands at the filler index 20 · band + slot (id, world, tier, palette and variety of that index),
    /// because its catalog index depends on the sort of the whole band. Range: slot 2 … 19 of a band of the manifest,
    /// others refused. Deterministic. Cost: at most the shape's attempts, each at most four counters and one solve.
    /// - Throws: `shape(band:reason:)` with "band" or "position"; `exhausted(band:level:rejections:)` when no attempt
    ///   is accepted.
    public static func compileSlot(_ manifest: GeodeLocksmithCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(GeodeLocksmithCurriculumError)
        -> GeodeLocksmithCurriculumEntry {
        guard band >= 0, band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        guard slot >= Manifest.authoredPerBand, slot < Manifest.perBand else {
            throw .shape(band: band, reason: "position")
        }
        let shape: GeodeLocksmithBandShape = manifest.shapes[band]
        let filled: CurriculumSlotFill<Accepted> = try CurriculumBandFiller.fillOne(
            band: band, perBand: Manifest.perBand, position: slot, attempts: shape.attempts, seed: manifest.seed,
            seen: seen, as: GeodeLocksmithCurriculumError.self,
            candidate: { (random: inout SeededRandom, known: Set<String>)
                -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> in
                Self.candidate(shape, band: band, random: &random, seen: known)
            })
        return try entry(manifest, band: band, index: band * Manifest.perBand + slot,
                         accepted: filled.candidate.value.placed(slot: slot, attempt: filled.attempt), idea: nil,
                         note: nil, varieties: varieties(manifest))
    }

    // MARK: Acceptance

    /// The acceptance checks of `level` in order: the R03-G25-02 solver at ``workBudget`` from the level's start, then
    /// the shared `CurriculumAcceptance.accept` (trivial, unsolvable, undecided, uncertified, ambiguous, targetFails,
    /// outOfBand, overBudget, noContrast, unverified) with largest budget 40 and the replay
    /// `GeodeLocksmithReplay.verify` on the level with budget moves + `slack`; the witness when all pass.
    ///
    /// Range: any checked level and target; any move range; any slack (a budget outside 1 … 40 is refused).
    /// Deterministic. Cost: one solve of at most 10,885 nodes and one replay.
    public static func accept(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState, moves: ClosedRange<Int>,
                              slack: Int) -> Result<GeodeLocksmithWitness, CurriculumRejection> {
        let result: GeodeLocksmithSolverResult
        do {
            result = try GeodeLocksmithSolver.solve(level, budget: workBudget)
        } catch {
            // The budget is in range and a checked level's start is a board: never expected.
            return .failure(reject("undecided"))
        }
        let witness: GeodeLocksmithWitness?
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
            summary: { (found: GeodeLocksmithWitness) -> CurriculumSolveSummary in
                CurriculumSolveSummary(kind: .solved, certified: found.certificate != nil, unique: found.isUnique,
                                       targetMatches: found.target == target, moveCount: found.moveCount,
                                       hasContrast: found.contrast != nil)
            },
            moves: moves, slack: slack, largestBudget: Manifest.keyBudget,
            replays: { (found: GeodeLocksmithWitness) -> Bool in
                guard let stored = Self.rebuilt(level, id: level.id, budget: found.moveCount + slack) else {
                    return false
                }
                return GeodeLocksmithReplay.verify(stored, witness: found)
            })
    }

    // MARK: Geometry key and ideas

    /// The geometry key of `level` with opening state `target`: the least `CanonicalJSON` fingerprint over its twelve
    /// images (`HexSymmetry.all`), 64 lowercase hex characters.
    ///
    /// Levels that differ only by a turn or a mirror of the lattice, by the turn the crystals of a ring are stored at,
    /// by the start, or by id, budget or flag share it; another placed crystal, locked ring, target cell or target cut
    /// changes it. The target is an argument because the level does not store it. Range: any checked level and any
    /// state. Deterministic. Cost: 12 images, each one placement, one encoding and one SHA-256.
    public static func geometryKey(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState) -> String {
        var images: [KeyImage] = []
        images.reserveCapacity(HexSymmetry.all.count)
        for symmetry in HexSymmetry.all { images.append(keyImage(level, target: target, symmetry: symmetry)) }
        // Twelve images always exist, so the fallback is never taken.
        return CanonicalJSON.leastFingerprint(images) ?? level.fingerprint
    }

    /// The ideas `level` uses with `witness`: `turn` a ring edit; `shift` an offset edit; `tilt` a normal edit; `lock`
    /// a locked ring; `pair` edits of two different rings; `thin` a target offset below 0; `shell` 3 rings; `crowd` 12
    /// or more crystals; `halfturn` a free ring turned three sixth-turns; `hollow` a free ring without a crystal on the
    /// cut's side at the target.
    ///
    /// Range: any checked level and any witness. Deterministic. Cost: O(moves + crystals · log crystals).
    public static func ideas(_ level: GeodeLocksmithLevel, witness: GeodeLocksmithWitness) -> Set<GeodeLocksmithIdea> {
        var used: Set<GeodeLocksmithIdea> = []
        var turned: Set<Int> = []
        var net: [Int] = Array(repeating: 0, count: level.rings)
        for move in witness.moves {
            switch move {
            case let .turnRing(ring, step):
                used.insert(.turn)
                turned.insert(ring)
                if ring >= 0, ring < net.count { net[ring] += step }
            case .shiftCut: used.insert(.shift)
            case .turnCut: used.insert(.tilt)
            }
        }
        if turned.count >= 2 { used.insert(.pair) }
        if !level.locked.isEmpty { used.insert(.lock) }
        if witness.target.cutOffset < 0 { used.insert(.thin) }
        if level.rings == GeodeLocksmithLevel.maxRings { used.insert(.shell) }
        if level.crystalQ.count >= crowdCrystals { used.insert(.crowd) }
        let count: Int = GeodeLocksmithLevel.turnCount
        for ring in level.freeRings {
            if RingTurns.wrapped(net[ring], count: count) == count / 2 { used.insert(.halfturn) }
            var held: Bool = false
            for cell in GeodeLocksmithGeode.placed(level, witness.target, ring: ring)
            where GeodeLocksmithGeode.onCutSide(witness.target, cell) {
                held = true
                break
            }
            if !held { used.insert(.hollow) }
        }
        return used
    }
}

// MARK: - One attempt

extension GeodeLocksmithCompiler {
    /// One drawn geode with its hidden state and the key that state cuts (steps 1 … 5 of the file header).
    struct GeodeDraft: Sendable, Equatable {
        /// The ring count R, 2 or 3.
        let rings: Int
        /// The crystals at turn 0, row-major.
        let crystals: [HexCell]
        /// The hidden state: the ring turns and the cut the level asks for.
        let hidden: GeodeLocksmithState
        /// The key at the hidden state, row-major, not empty.
        let target: [HexCell]
        /// The rings locked before the counter, sorted.
        let prelocked: [Int]
    }

    /// The locks of a repaired draft.
    struct Repaired: Sendable, Equatable {
        /// The locked rings, sorted: the pre-locked ones and one per round.
        let locked: [Int]
        /// The repair rounds made, 0 … 3.
        let rounds: Int
    }

    /// One accepted level before its band is ordered.
    struct Accepted: Sendable, Equatable {
        /// The "gl-key" level (budget 40, the drawn start); the solver reads neither id nor budget.
        let level: GeodeLocksmithLevel
        /// The slack added to the moves for the stored budget.
        let slack: Int
        /// The acceptance witness.
        let witness: GeodeLocksmithWitness
        /// The repair rounds made, 0 … 3.
        let repairs: Int
        /// The authored position 0 or 1, or the filler position 2 … 19.
        let slot: Int
        /// The accepted attempt, or the authored recipe's search index.
        let attempt: Int

        /// This value at another slot and attempt. Cost: O(1).
        func placed(slot: Int, attempt: Int) -> Accepted {
            Accepted(level: level, slack: slack, witness: witness, repairs: repairs, slot: slot, attempt: attempt)
        }
    }

    /// Draws one draft (steps 1 … 5 of the file header); "invalidLevel" when no crystal lies on the hidden cut's side.
    ///
    /// Range: a shape the manifest accepts. Deterministic: 2R + 3 draws, one per crystal and one per pre-locked ring.
    /// Cost: one key.
    static func draft(_ shape: GeodeLocksmithBandShape,
                      random: inout SeededRandom) -> Result<GeodeDraft, CurriculumRejection> {
        let rings: Int = shape.rings
        var crystals: [HexCell] = []
        for ring in 0..<rings {
            let count: Int = random.int(shape.crystals[ring])
            var left: [HexCell] = HexCell.ring(ring + 1)
            for _ in 0..<count { crystals.append(left.remove(at: random.int(0...(left.count - 1)))) }
        }
        crystals.sort()
        var turns: [Int] = []
        for _ in 0..<rings { turns.append(random.int(0...(GeodeLocksmithLevel.turnCount - 1))) }
        let normal: Int = random.int(0...(GeodeLocksmithLevel.normalCount - 1))
        let offset: Int = random.int(shape.offset)
        let hidden: GeodeLocksmithState = GeodeLocksmithState(turns: turns, cutNormal: normal, cutOffset: offset)
        var prelocked: [Int] = []
        let locks: Int = random.int(shape.prelocked)
        for _ in 0..<locks {
            let open: [Int] = freeRings(rings, locked: prelocked)
            prelocked.append(open[random.int(0...(open.count - 1))])
        }
        let target: [HexCell] = GeodeLocksmithGeode.keyCells(rings: rings, crystals: crystals, state: hidden)
        guard !target.isEmpty else { return .failure(reject("invalidLevel")) }
        return .success(GeodeDraft(rings: rings, crystals: crystals, hidden: hidden, target: target,
                                   prelocked: prelocked.sorted()))
    }

    /// The exact counter: the vector of every state that opens the draft with the rings of `locked` at their hidden
    /// turns, in odometer order (the last variable fastest), judged by the committed kernel.
    ///
    /// Range: `locked` ring indices 0 … R − 1. Deterministic. Cost: 6 · (2R + 1) · 6^free (at most 9,072) judgements.
    static func openings(_ draft: GeodeDraft, locked: [Int]) -> [[Int]] {
        let sizes: [Int] = domainSizes(draft, locked: locked)
        let free: [Int] = freeRings(draft.rings, locked: locked)
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var opening: [[Int]] = []
        while true {
            if opens(draft, free: free, values: values) { opening.append(values) }
            // The next vector: the last variable below its largest value steps, the ones after it return to 0.
            var place: Int = sizes.count - 1
            while place >= 0, values[place] == sizes[place] - 1 {
                values[place] = 0
                place -= 1
            }
            guard place >= 0 else { return opening }
            values[place] += 1
        }
    }

    /// The draft's locks once one state opens, through the shared `CurriculumRepair.repaired` from its pre-locked rings
    /// with ``maxRepairs`` rounds; "ambiguous" when `mostLocked` rings are locked, fewer than two are free or the first
    /// other opening agrees with the hidden turns on every free ring.
    ///
    /// Draws nothing. Deterministic. Cost: one counter per round and one more.
    static func repaired(_ draft: GeodeDraft, mostLocked: Int) -> Result<Repaired, CurriculumRejection> {
        // The shared loop returns the locks alone: the probe keeps its openings for the repair, which counts rounds.
        var opening: [[Int]] = []
        var rounds: Int = 0
        let result: Result<[Int], CurriculumRejection> = CurriculumRepair.repaired(
            draft.prelocked, maxRounds: maxRepairs,
            probe: { (locks: [Int]) -> Result<CurriculumProbe, CurriculumRejection> in
                opening = Self.openings(draft, locked: locks)
                if opening.count == 1 { return .success(.settled) }
                return .success(.ambiguous(goal: Self.hiddenVector(draft, locked: locks), solutions: opening))
            },
            repair: { (locks: [Int], competitor: [Int]) -> [Int]? in
                let free: [Int] = Self.freeRings(draft.rings, locked: locks)
                guard locks.count < mostLocked, free.count >= 2 else { return nil }
                let goal: [Int] = Self.hiddenVector(draft, locked: locks)
                var best: (left: Int, ring: Int)? = nil
                for place in 0..<free.count where competitor[2 + place] != goal[2 + place] {
                    var left: Int = 0
                    for values in opening where values[2 + place] == goal[2 + place] { left += 1 }
                    if let current = best, current.left <= left { continue }
                    best = (left: left, ring: free[place])
                }
                guard let best else { return nil }
                rounds += 1
                return (locks + [best.ring]).sorted()
            })
        switch result {
        case .success(let locked): return .success(Repaired(locked: locked, rounds: rounds))
        case .failure(let rejection): return .failure(rejection)
        }
    }

    /// The start (step 6 of the file header): the first of at most ``startTries`` draws of the shared
    /// `CurriculumDraw.start` around the hidden vector that does not open and lies at an edit distance within the
    /// shape's moves; locked rings keep their hidden turns. Nil when no try gives one ("noStart").
    ///
    /// The offset index wraps in the draw and is measured as a line. Deterministic: 2 + free draws per try. Cost: at
    /// most 16 judgements.
    static func started(_ draft: GeodeDraft, locked: [Int], shape: GeodeLocksmithBandShape,
                        random: inout SeededRandom) -> GeodeLocksmithState? {
        let free: [Int] = freeRings(draft.rings, locked: locked)
        let sizes: [Int] = domainSizes(draft, locked: locked)
        let goal: [Int] = hiddenVector(draft, locked: locked)
        var halfWidths: [Int] = [shape.halfNormal, shape.halfOffset]
        var wraps: [Bool] = [true, false]
        for _ in free {
            halfWidths.append(shape.halfTurn)
            wraps.append(true)
        }
        guard let rows = RingTurns.costRows(from: goal, sizes: sizes, wraps: wraps) else { return nil }
        let drawn: [Int]? = CurriculumDraw.start(
            target: goal, sizes: sizes, halfWidths: halfWidths, moves: shape.moves, tries: startTries, random: &random,
            distance: { (values: [Int]) -> Int? in
                var total: Int = 0
                for place in 0..<values.count { total += rows[place][values[place]] }
                return total
            },
            solves: { (values: [Int]) -> Bool in Self.opens(draft, free: free, values: values) })
        guard let drawn else { return nil }
        return state(draft, free: free, values: drawn)
    }

    /// The level of `draft` with `locked`, `start`, its target, `id` and `budget`.
    ///
    /// Range: any values. Deterministic. Cost: one level validation.
    /// - Throws: the first `GeodeLocksmithError` of the level's own validation.
    static func build(_ draft: GeodeDraft, locked: [Int], start: GeodeLocksmithState, id: String,
                      budget: Int) throws(GeodeLocksmithError) -> GeodeLocksmithLevel {
        var crystalQ: [Int] = []
        var crystalR: [Int] = []
        for cell in draft.crystals {
            crystalQ.append(cell.q)
            crystalR.append(cell.r)
        }
        var targetQ: [Int] = []
        var targetR: [Int] = []
        for cell in draft.target {
            targetQ.append(cell.q)
            targetR.append(cell.r)
        }
        return try GeodeLocksmithLevel(id: id, rings: draft.rings, crystalQ: crystalQ, crystalR: crystalR,
                                       turns: start.turns, cutNormal: start.cutNormal, cutOffset: start.cutOffset,
                                       locked: locked, targetQ: targetQ, targetR: targetR, budget: budget)
    }

    /// The stages after the "gl-key" level: ``accept(_:target:moves:slack:)`` with the shape's moves and slack, an idea
    /// not yet introduced in band `band` ("untaught"), the key or "gl-key" fingerprint in `seen` ("duplicate"); the
    /// witness when every stage passes.
    ///
    /// Range: `level` with id "gl-key" and budget 40. Deterministic. Cost: one acceptance, one key and one fingerprint.
    static func finish(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState, shape: GeodeLocksmithBandShape,
                       band: Int, seen: Set<String>) -> Result<GeodeLocksmithWitness, CurriculumRejection> {
        let witness: GeodeLocksmithWitness
        switch accept(level, target: target, moves: shape.moves, slack: shape.slack) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let taught: Bool = CurriculumIdeas.isTaught(
            ideas(level, witness: witness), band: band,
            introduction: { (idea: GeodeLocksmithIdea) -> Int in Self.introduction(of: idea) })
        guard taught else { return .failure(reject("untaught")) }
        if seen.contains(geometryKey(level, target: target)) || seen.contains(level.fingerprint) {
            return .failure(reject("duplicate"))
        }
        return .success(witness)
    }

    /// One attempt for band `band` in the order of the file header: the accepted candidate (order the move count,
    /// fingerprint the "gl-key" level's, key the geometry key, slot and attempt 0) or the first rejection.
    ///
    /// Deterministic: draws only from `random`. Cost: one draft, at most four counters of 9,072 judgements and one
    /// ``finish(_:target:shape:band:seen:)``.
    static func candidate(_ shape: GeodeLocksmithBandShape, band: Int, random: inout SeededRandom,
                          seen: Set<String>) -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> {
        let drafted: GeodeDraft
        switch draft(shape, random: &random) {
        case .success(let found): drafted = found
        case .failure(let rejection): return .failure(rejection)
        }
        let fixed: Repaired
        switch repaired(drafted, mostLocked: shape.mostLocked) {
        case .success(let found): fixed = found
        case .failure(let rejection): return .failure(rejection)
        }
        guard let start = started(drafted, locked: fixed.locked, shape: shape, random: &random) else {
            return .failure(reject("noStart"))
        }
        let level: GeodeLocksmithLevel
        do {
            level = try build(drafted, locked: fixed.locked, start: start, id: Manifest.keyID,
                              budget: Manifest.keyBudget)
        } catch {
            return .failure(reject("invalidLevel"))
        }
        let witness: GeodeLocksmithWitness
        switch finish(level, target: drafted.hidden, shape: shape, band: band, seen: seen) {
        case .success(let found): witness = found
        case .failure(let rejection): return .failure(rejection)
        }
        let accepted: Accepted = Accepted(level: level, slack: shape.slack, witness: witness, repairs: fixed.rounds,
                                          slot: 0, attempt: 0)
        return .success(CurriculumCandidate(value: accepted, order: witness.moveCount, fingerprint: level.fingerprint,
                                            key: geometryKey(level, target: drafted.hidden)))
    }

    /// The band index 0 … 4 that introduces `idea`: turn and shift 0, tilt and lock 1, pair and thin 2, shell and
    /// crowd 3, halfturn and hollow 4. Cost: O(1). Deterministic.
    static func introduction(of idea: GeodeLocksmithIdea) -> Int {
        switch idea {
        case .turn, .shift: return 0
        case .tilt, .lock: return 1
        case .pair, .thin: return 2
        case .shell, .crowd: return 3
        case .halfturn, .hollow: return 4
        }
    }

    // MARK: Draft vectors

    /// The ring indices 0 … `rings` − 1 not in `locked`, ascending. Cost: O(rings · locked).
    private static func freeRings(_ rings: Int, locked: [Int]) -> [Int] {
        var free: [Int] = []
        for ring in 0..<rings where !locked.contains(ring) { free.append(ring) }
        return free
    }

    /// The domain sizes of the draft's vector: 6, 2R + 1, then 6 per free ring. Cost: O(rings · locked).
    private static func domainSizes(_ draft: GeodeDraft, locked: [Int]) -> [Int] {
        var sizes: [Int] = [GeodeLocksmithLevel.normalCount, 2 * draft.rings + 1]
        for _ in freeRings(draft.rings, locked: locked) { sizes.append(GeodeLocksmithLevel.turnCount) }
        return sizes
    }

    /// The vector of the draft's hidden state with `locked`. Cost: O(rings · locked).
    private static func hiddenVector(_ draft: GeodeDraft, locked: [Int]) -> [Int] {
        var values: [Int] = [draft.hidden.cutNormal, draft.hidden.cutOffset + draft.rings]
        for ring in freeRings(draft.rings, locked: locked) { values.append(draft.hidden.turns[ring]) }
        return values
    }

    /// The state of `values` with the free rings `free`; every other ring keeps its hidden turn. Cost: O(rings).
    private static func state(_ draft: GeodeDraft, free: [Int], values: [Int]) -> GeodeLocksmithState {
        var turns: [Int] = draft.hidden.turns
        for place in 0..<free.count { turns[free[place]] = values[2 + place] }
        return GeodeLocksmithState(turns: turns, cutNormal: values[0], cutOffset: values[1] - draft.rings)
    }

    /// Whether the state of `values` opens the draft: the committed key judged against the target. Cost: one judgement.
    private static func opens(_ draft: GeodeDraft, free: [Int], values: [Int]) -> Bool {
        let key: [HexCell] = GeodeLocksmithGeode.keyCells(rings: draft.rings, crystals: draft.crystals,
                                                          state: state(draft, free: free, values: values))
        return GeodeLocksmithGeode.judgement(key: key, target: draft.target) == .solved
    }

    /// The rejection of `reason`. Cost: O(1).
    private static func reject(_ reason: String) -> CurriculumRejection {
        CurriculumRejection(reason: reason)
    }
}

// MARK: - Keys

extension GeodeLocksmithCompiler {
    /// One lattice image of a level for the geometry key: everything that decides which states open it.
    struct KeyImage: Encodable, Equatable, Sendable {
        /// Per ring index the image's crystals as placed at the target state, [q, r] pairs, row-major.
        let rings: [[[Int]]]
        /// The locked ring indices, ascending.
        let locked: [Int]
        /// The image's target cells, [q, r] pairs, row-major.
        let target: [[Int]]
        /// The image of the target state's normal, 0 … 5.
        let normal: Int
        /// The target state's offset (every symmetry keeps it).
        let offset: Int
    }

    /// The index in `GeodeLocksmithGeode.normals` of the image of normal `index` under `symmetry`
    /// (`HexSymmetry.formImage`): (index + turns) mod 6, or (2 − index + turns) mod 6 when mirrored. An index outside
    /// 0 … 5 is returned unchanged. Deterministic. Cost: O(6).
    static func normalImage(_ index: Int, under symmetry: HexSymmetry) -> Int {
        let normals: [(a: Int, b: Int)] = GeodeLocksmithGeode.normals
        guard index >= 0, index < normals.count else { return index }
        let image: (a: Int, b: Int) = symmetry.formImage(a: normals[index].a, b: normals[index].b)
        for place in 0..<normals.count where normals[place] == image { return place }
        // The six normals are closed under the twelve symmetries: never reached.
        return index
    }

    /// The image of `level` with opening state `target` under `symmetry`: every ring's crystals placed at the target,
    /// the target cells and the target cut mapped; start, id, budget and flag left out.
    ///
    /// Range: any checked level and any state. Deterministic. Cost: O(crystals · log crystals).
    static func keyImage(_ level: GeodeLocksmithLevel, target: GeodeLocksmithState, symmetry: HexSymmetry) -> KeyImage {
        var rings: [[[Int]]] = []
        for ring in 0..<level.rings {
            rings.append(imagePairs(GeodeLocksmithGeode.placed(level, target, ring: ring), under: symmetry))
        }
        return KeyImage(rings: rings, locked: level.locked, target: imagePairs(level.target, under: symmetry),
                        normal: normalImage(target.cutNormal, under: symmetry), offset: target.cutOffset)
    }

    /// The images of `cells` under `symmetry` as [q, r] pairs, row-major. Cost: O(cells · log cells).
    private static func imagePairs(_ cells: [HexCell], under symmetry: HexSymmetry) -> [[Int]] {
        var images: [HexCell] = []
        images.reserveCapacity(cells.count)
        for cell in cells { images.append(symmetry.apply(cell)) }
        images.sort()
        var pairs: [[Int]] = []
        pairs.reserveCapacity(images.count)
        for cell in images { pairs.append([cell.q, cell.r]) }
        return pairs
    }

    /// The two strings an entry adds to the seen set, in this order: its geometry key and the fingerprint of its
    /// "gl-key" form (id "gl-key", budget 40). Deterministic. Cost: one geometry key, one level validation and one
    /// fingerprint.
    static func seenKeys(of entry: GeodeLocksmithCurriculumEntry) -> [String] {
        // Another id and budget never make a checked level invalid, so the fallback is never taken.
        let keyed: GeodeLocksmithLevel = rebuilt(entry.level, id: Manifest.keyID, budget: Manifest.keyBudget)
            ?? entry.level
        return [geometryKey(entry.level, target: entry.target), keyed.fingerprint]
    }
}

// MARK: - Bands and entries

extension GeodeLocksmithCompiler {
    /// ``compile(_:)`` that reports each finished band: `onBand` gets the band index and the rejection counts of its
    /// generated attempts, bands ascending. Deterministic. Cost and errors as ``compile(_:)``.
    static func compile(_ manifest: GeodeLocksmithCurriculumManifest,
                        onBand: (_ band: Int, _ rejections: [String: Int]) -> Void)
        throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculum {
        let joined: (entries: [GeodeLocksmithCurriculumEntry], rejections: [String: Int]) =
            try CurriculumBandAssembly.joinBands(
                bandCount: manifest.shapes.count, as: GeodeLocksmithCurriculumError.self,
                band: { (band: Int) throws(GeodeLocksmithCurriculumError)
                    -> (entries: [GeodeLocksmithCurriculumEntry], rejections: [String: Int]) in
                    let compiled: (entries: [GeodeLocksmithCurriculumEntry], rejections: [String: Int]) =
                        try Self.compileDetailed(manifest, band: band)
                    onBand(band, compiled.rejections)
                    return compiled
                },
                key: { (entry: GeodeLocksmithCurriculumEntry) -> String in
                    Self.geometryKey(entry.level, target: entry.target)
                },
                position: { (entry: GeodeLocksmithCurriculumEntry) -> (band: Int, level: Int) in
                    (band: entry.band, level: entry.index)
                })
        return GeodeLocksmithCurriculum(id: manifest.id, seed: manifest.seed, entries: joined.entries,
                                        rejections: joined.rejections)
    }

    /// ``compileBand(_:band:)`` with the rejection counts of the band's generated attempts. Deterministic. Cost and
    /// errors as ``compileBand(_:band:)``.
    static func compileDetailed(_ manifest: GeodeLocksmithCurriculumManifest, band: Int)
        throws(GeodeLocksmithCurriculumError)
        -> (entries: [GeodeLocksmithCurriculumEntry], rejections: [String: Int]) {
        // The shared assembly refuses the same band index; the shape is read only after this check.
        guard band >= 0, band < manifest.shapes.count else { throw .shape(band: band, reason: "band") }
        let shape: GeodeLocksmithBandShape = manifest.shapes[band]
        // The filler ends a slot at its first accepted attempt and visits slots and attempts in ascending order, so the
        // closure counts both and stamps every accepted value.
        var slot: Int = Manifest.authoredPerBand
        var attempt: Int = 0
        let assembled: CurriculumBandAssembled<Accepted> = try CurriculumBandAssembly.assemble(
            band: band, shapeCount: manifest.shapes.count, perBand: Manifest.perBand,
            authored: Manifest.authoredPerBand, authoredCount: manifest.authored.count, attempts: shape.attempts,
            seed: manifest.seed, as: GeodeLocksmithCurriculumError.self,
            check: { (index: Int, seen: inout Set<String>) throws(GeodeLocksmithCurriculumError) -> Accepted in
                try Self.checkAuthored(manifest.authored[index], index: index, manifest: manifest, seen: &seen)
            },
            candidate: { (random: inout SeededRandom, seen: Set<String>)
                -> Result<CurriculumCandidate<Accepted>, CurriculumRejection> in
                switch Self.candidate(shape, band: band, random: &random, seen: seen) {
                case .success(let found):
                    let stamped: Accepted = found.value.placed(slot: slot, attempt: attempt)
                    slot += 1
                    attempt = 0
                    return .success(CurriculumCandidate(value: stamped, order: found.order,
                                                        fingerprint: found.fingerprint, key: found.key))
                case .failure(let rejection):
                    attempt += 1
                    return .failure(rejection)
                }
            })
        let plan: [LevelVariety] = varieties(manifest)
        var entries: [GeodeLocksmithCurriculumEntry] = []
        entries.reserveCapacity(assembled.values.count)
        for position in 0..<assembled.values.count {
            var recipe: GeodeLocksmithRecipe? = nil
            if position < Manifest.authoredPerBand {
                recipe = manifest.authored[band * Manifest.authoredPerBand + position]
            }
            entries.append(try entry(manifest, band: band, index: band * Manifest.perBand + position,
                                     accepted: assembled.values[position], idea: recipe?.idea, note: recipe?.note,
                                     varieties: plan))
        }
        return (entries: entries, rejections: assembled.rejections)
    }

    /// Checks authored recipe `index` (i = 2 · band + position): one ``candidate(_:band:random:seen:)`` of its band at
    /// the seed derive(derive(S, 1000 + i), search); the recipe's idea must be used and, at position 0, the idea of the
    /// band's position-1 recipe must not. Records key and fingerprint in `seen`; returns the accepted level with slot =
    /// position and attempt = search. A refusal leaves `seen` unchanged.
    ///
    /// Deterministic. Cost: one attempt.
    /// - Throws: `recipe(index:reason:)` with the candidate's rejection reason or "idea"; with "band" for an index
    ///   outside the manifest, or the field name of a recipe the manifest would refuse at `index`.
    @discardableResult
    static func checkAuthored(_ recipe: GeodeLocksmithRecipe, index: Int, manifest: GeodeLocksmithCurriculumManifest,
                              seen: inout Set<String>) throws(GeodeLocksmithCurriculumError) -> Accepted {
        guard index >= 0, index < manifest.authored.count else { throw .recipe(index: index, reason: "band") }
        if let problem = Manifest.recipeProblem(recipe, index: index) { throw .recipe(index: index, reason: problem) }
        let base: UInt64 = SeedDerivation.derive(manifest.seed, index: authoredSeedBase + UInt64(index))
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(base, index: UInt64(recipe.search)))
        let found: CurriculumCandidate<Accepted>
        switch candidate(manifest.shapes[recipe.band], band: recipe.band, random: &random, seen: seen) {
        case .success(let accepted): found = accepted
        case .failure(let rejection): throw .recipe(index: index, reason: rejection.reason)
        }
        let used: Set<GeodeLocksmithIdea> = ideas(found.value.level, witness: found.value.witness)
        guard used.contains(recipe.idea) else { throw .recipe(index: index, reason: "idea") }
        if recipe.position == 0, used.contains(manifest.authored[index + 1].idea) {
            throw .recipe(index: index, reason: "idea")
        }
        seen.insert(found.key)
        seen.insert(found.fingerprint)
        return found.value.placed(slot: recipe.position, attempt: recipe.search)
    }

    /// The variety plan of the catalog: 100 records, 20 levels per band, from the manifest's seed. Cost: O(100).
    /// Deterministic.
    static func varieties(_ manifest: GeodeLocksmithCurriculumManifest) -> [LevelVariety] {
        LevelVarietyPlanner.planCurriculum(varietySpec, seed: manifest.seed, bands: manifest.shapes.count,
                                           perBand: Manifest.perBand)
    }

    /// The entry of `accepted` at catalog index `index` of band `band`: id gl-NNN and budget moves + slack, world and
    /// tier index / 10 + 1, palette and variety of `varieties[index]`; authored exactly when `idea` is given.
    ///
    /// Range: `index` inside `varieties`. Deterministic. Cost: one level validation.
    /// - Throws: `shape(band:reason:)` with "position" (no variety record at the index), "invalidLevel" (no level at
    ///   the stored budget) or "noContrast"; never for an accepted level of the manifest.
    static func entry(_ manifest: GeodeLocksmithCurriculumManifest, band: Int, index: Int, accepted: Accepted,
                      idea: GeodeLocksmithIdea?, note: String?, varieties: [LevelVariety])
        throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculumEntry {
        guard index >= 0, index < varieties.count else { throw .shape(band: band, reason: "position") }
        let witness: GeodeLocksmithWitness = accepted.witness
        let id: String = CurriculumText.levelID(prefix: GeodeLocksmithCurriculum.idPrefix, index: index)
        guard let level = rebuilt(accepted.level, id: id, budget: witness.moveCount + accepted.slack) else {
            throw .shape(band: band, reason: "invalidLevel")
        }
        guard let contrast = witness.contrast else { throw .shape(band: band, reason: "noContrast") }
        let world: Int = index / 10 + 1
        return GeodeLocksmithCurriculumEntry(
            index: index, band: band, world: world, tier: world, slot: accepted.slot, attempt: accepted.attempt,
            authored: idea != nil, level: level, target: witness.target, moves: witness.moves,
            moveCount: witness.moveCount, solutionCount: witness.solutionCount, work: witness.work,
            repairs: accepted.repairs, contrast: contrast, idea: idea, note: note,
            palette: varieties[index].paletteID, variety: varieties[index].values)
    }

    /// `entry` moved to catalog index `index` of its band: id, world, tier, palette and variety of `index`, every other
    /// field kept. Deterministic. Cost: one variety plan and one level validation.
    /// - Throws: `shape(band:reason:)` with "position" for an index outside the entry's band or the plan, or
    ///   "invalidLevel" for a refused level (never for a compiled entry).
    static func placed(_ entry: GeodeLocksmithCurriculumEntry, manifest: GeodeLocksmithCurriculumManifest,
                       index: Int) throws(GeodeLocksmithCurriculumError) -> GeodeLocksmithCurriculumEntry {
        let plan: [LevelVariety] = varieties(manifest)
        guard index >= 0, index < plan.count, index / Manifest.perBand == entry.band else {
            throw .shape(band: entry.band, reason: "position")
        }
        let id: String = CurriculumText.levelID(prefix: GeodeLocksmithCurriculum.idPrefix, index: index)
        guard let level = rebuilt(entry.level, id: id, budget: entry.level.budget) else {
            throw .shape(band: entry.band, reason: "invalidLevel")
        }
        let world: Int = index / 10 + 1
        return GeodeLocksmithCurriculumEntry(
            index: index, band: entry.band, world: world, tier: world, slot: entry.slot, attempt: entry.attempt,
            authored: entry.authored, level: level, target: entry.target, moves: entry.moves,
            moveCount: entry.moveCount, solutionCount: entry.solutionCount, work: entry.work, repairs: entry.repairs,
            contrast: entry.contrast, idea: entry.idea, note: entry.note, palette: plan[index].paletteID,
            variety: plan[index].values)
    }

    /// `level` with another id and budget, every other field and the flag kept; nil when refused (a bad id or budget).
    /// Deterministic. Cost: one level validation.
    static func rebuilt(_ level: GeodeLocksmithLevel, id: String, budget: Int) -> GeodeLocksmithLevel? {
        do {
            return try GeodeLocksmithLevel(
                version: level.version, id: id, rings: level.rings, crystalQ: level.crystalQ,
                crystalR: level.crystalR, turns: level.turns, cutNormal: level.cutNormal, cutOffset: level.cutOffset,
                locked: level.locked, targetQ: level.targetQ, targetR: level.targetR, budget: budget,
                certifiedImpossible: level.certifiedImpossible)
        } catch {
            return nil
        }
    }

    /// The variety specification: scope "r03-g25", palettes amethyst, citrine, agate, quartz and obsidian; facetGlow
    /// 0.8 … 1.2, shellIridescence 0.85 … 1.15, sparkleRate 0.9 … 1.1. Cost: built once. Deterministic.
    static let varietySpec: VarietySpec = {
        do {
            return try VarietySpec(
                scope: "r03-g25", palettes: ["amethyst", "citrine", "agate", "quartz", "obsidian"],
                ranges: [VarietyRange(name: "facetGlow", lower: 0.8, upper: 1.2),
                         VarietyRange(name: "shellIridescence", lower: 0.85, upper: 1.15),
                         VarietyRange(name: "sparkleRate", lower: 0.9, upper: 1.1)])
        } catch {
            preconditionFailure("the fixed variety specification is valid: \(error)")
        }
    }()
}
