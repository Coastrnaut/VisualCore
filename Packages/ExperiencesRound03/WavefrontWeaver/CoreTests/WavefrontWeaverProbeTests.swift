// WavefrontWeaverProbeTests — feature R03-G18-03 (tasks T-R03G1803-008, 023, 024, 025; research D16, §Tuning),
// modelled on Photon Orchard's probe. Runs the compiler's own candidate step (generate, repair, start, build, accept,
// the idea check; the seen set is empty, so `duplicate` is never reached) on each standard band shape, attempt k of
// band b from `SeededRandom(seed: derive(0x1803 ^ b, index: k))` (the spec's grounding seeds). By default (CI and
// every `host-core*` run) a band stops at 20 accepted or 1,000 attempts (model 28, 73, 78, 165 and 545 attempts);
// with `VC_PROBE_FULL=1` it runs exactly 1,000 attempts (the grounding of research §Tuning, model accepted 537, 372,
// 333, 127 and 45). As each band finishes it prints one line, band index first:
//
//   PROBE band <b> <name> attempts=… accepted=… rejected=[<reason>:<n> …] moves=[<n>:<count> …] movesRange=…
//   median=… repairs=[<n>:<count> …] repairsMax=… workMedian=… workMax=… certificateMax=… drafts=… twinChecked=…
//   nodesChecked=… firstMoveChecked=… noFirstMove=… wovenChecked=… walkChecked=… keys=… keyImages=…
//   keySeconds=… seconds=… model=[…]
//
// with the model's figure in `model=` (the 1,000-attempt row under `VC_PROBE_FULL=1`, else the until-20 attempts).
// `seconds` is the time spent in the candidate step alone, `keySeconds` the time of re-computing the geometry key of
// every accepted candidate (`keys` of them, `keyImages` lattice-symmetry images in all).
//
// Every oracle runs on the candidate loop's own drafts (R03-G17-03 T-044): before each attempt the probe copies the
// generator (a value type) and runs the same stages one by one on the copy (`generate`, `repaired`, `started`, the
// "ww-key" level, `accept`, `ideas`), asserting that the stages and `candidate` give the same reason or the same
// accepted value and leave equal generators. On the way, each draft (a third copy through `draft`, which draws what
// `generate` draws: the twin test draws nothing) is checked: the pair rule (`twin`) against
// `WeaveCompilerFixtures.relabelTwinAny`; `firstMove` against `WavefrontWeaverField.moves(probeLevel, hidden).first`
// (a draft without a first move asserts `firstMove` and `probeStart` nil and is counted in `noFirstMove`); `nodes`
// against `WavefrontWeaverField.readout(probeLevel, …).nodes` for the hidden placement and, when the probe is
// ambiguous, for the competitor; `goal` non-nil for every draft whose probe level builds (T-R03G1803-040); after the
// repair the hidden placement still weaves the probe level; and for each accepted level the witness target is the
// hidden placement, its move count is at most the drawn walk length, and per source the witness turns equal the ring
// distance of its phases, its steps are at least the taxicab distance of its cells, and `detour` is among its ideas
// exactly when some source's steps exceed it (T-R03G1803-013's rule). It
// asserts only that every band accepts at least one candidate and that every oracle agrees; the figures are read from
// the log (no wall-clock assertion).
//
// With `VC_WRITE_CURRICULUM` set ("1" names the module resource, any other value is an output path) `writeCurriculum`
// compiles the standard manifest once through `compile(_:onBand:)`, printing `PROBE compile band <b> seconds=<s>
// attempts=… rejections=[…]` after each band; then the digest (`PROBE curriculum-digest <value>`), `PROBE
// curriculum-model-digest equal|differ` against the model's 83abe769…, every digest line as `PROBE curriculum-line
// <index> <line>` (0-based), the slot-2 attempts, ww-003's line start and ww-082's line end beside the model's, the
// entry count, the rejection totals and the byte count, and writes the canonical bytes; this is the only way the
// stored resource is made (T-R03G1803-025). Without the switch that test does nothing.

import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import WavefrontWeaverCore

@Suite struct WavefrontWeaverProbeTests {
    /// The acceptances wanted per band before the default probe stops.
    static let wanted: Int = 20

    /// The attempts per band: the default probe's limit and the full grounding's exact count.
    static let attemptLimit: Int = 1_000

    /// True under `VC_PROBE_FULL=1`: every band runs exactly ``attemptLimit`` attempts.
    static let isFull: Bool = ProcessInfo.processInfo.environment["VC_PROBE_FULL"] == "1"

    /// The model's catalog digest (research D13; a recorded expectation, never pinned).
    static let modelDigest: String = "83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842"

    /// The model's attempts per band until 20 accepted (research D16).
    static let modelUntilWanted: [Int] = [28, 73, 78, 165, 545]

    /// The model's 1,000-attempt grounding row per band (research "Band table and probe numbers"), reasons sorted.
    static let modelFull: [String] = [
        "accepted=537 rejected=[ambiguous:271 outOfBand:192] moves=[1:296 2:241]"
            + " repairs=[0:281 1:146 2:92 3:18] workMax=231 certificateMax=192",
        "accepted=372 rejected=[ambiguous:428 frozen:5 invalidLevel:18 outOfBand:120 walk:57] moves=[2:178 3:142 4:52]"
            + " repairs=[0:165 1:123 2:70 3:14] workMax=273 certificateMax=192",
        "accepted=333 rejected=[ambiguous:387 frozen:1 invalidLevel:20 outOfBand:213 twin:35 walk:11]"
            + " moves=[3:177 4:117 5:39] repairs=[0:159 1:132 2:38 3:4] workMax=178 certificateMax=76",
        "accepted=127 rejected=[ambiguous:270 invalidLevel:21 outOfBand:543 twin:38 walk:1] moves=[5:83 6:30 7:14]"
            + " repairs=[0:35 1:48 2:29 3:12 4:1 5:2] workMax=1067 certificateMax=280",
        "accepted=45 rejected=[ambiguous:623 invalidLevel:1 outOfBand:283 twin:48] moves=[7:29 8:10 9:5 10:1]"
            + " repairs=[0:12 1:19 2:13 3:1] workMax=2962 certificateMax=180",
    ]

    /// The model's accepted attempt of each band's slot 2 (research "Full model compilation").
    static let modelSlotTwoAttempts: [Int] = [0, 1, 3, 4, 3]

    /// The model's start of ww-003's digest line (the first generated level).
    static let modelLineThreeStart: String = "be0cf6f8f0058b3449ce"

    /// The model's end of ww-082's digest line.
    static let modelLineEightyTwoEnd: String = " 8 1,1,1p10;3,3,0p0;0,3,0p2"

    /// The output path of the write switch, or nil ("1" names the module resource).
    static let writePath: String? = {
        guard let value = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !value.isEmpty else {
            return nil
        }
        if value != "1" { return value }
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let resource: URL = tests.deletingLastPathComponent().appendingPathComponent("Core")
            .appendingPathComponent("Resources")
            .appendingPathComponent(WavefrontWeaverCurriculum.resourceName + ".json")
        return resource.path
    }()

    // MARK: Figures

    /// The counters of one band's probe run.
    struct Tally {
        /// Candidate attempts made.
        var attempts: Int = 0
        /// Rejections by reason.
        var rejections: [String: Int] = [:]
        /// Move counts of the accepted candidates.
        var moves: [Int] = []
        /// Repair rounds of the accepted candidates.
        var repairs: [Int] = []
        /// Solver work of the accepted candidates.
        var works: [Int] = []
        /// The largest certificate (entries) of an accepted witness.
        var certificateMax: Int = 0
        /// Attempts whose draft succeeded (blocked drafts excluded).
        var drafts: Int = 0
        /// Drafts whose pair rule was compared with the relabeling oracle.
        var twinChecked: Int = 0
        /// Node lists compared with the field's readout (hidden placements and competitors).
        var nodesChecked: Int = 0
        /// Drafts whose first move was compared with the field's first listed move.
        var firstMoveChecked: Int = 0
        /// Drafts without a first move (`firstMove` and `probeStart` nil asserted).
        var noFirstMove: Int = 0
        /// Repaired recipes whose hidden placement was checked to weave the probe level.
        var wovenChecked: Int = 0
        /// Accepted levels checked against the drawn walk length and the per-source distance rule.
        var walkChecked: Int = 0
        /// Geometry keys re-computed (one per accepted candidate).
        var keys: Int = 0
        /// Lattice-symmetry images of those keys.
        var keyImages: Int = 0
        /// Time spent re-computing the keys.
        var keyTime: Duration = .zero
        /// Time spent in the candidate step.
        var candidateTime: Duration = .zero
    }

    /// The outcome of the stages run one by one.
    enum Staged {
        /// Refused with this reason.
        case rejected(String)
        /// Accepted with these values.
        case accepted(Staging)
    }

    /// The values of a candidate the stages accepted.
    struct Staging {
        /// The repaired recipe with its walked start.
        let recipe: WeaveRecipe
        /// The acceptance witness.
        let witness: WeaveWitness
        /// The repair rounds.
        let repairs: Int
        /// The drawn walk length.
        let walk: Int
        /// The "ww-key" level at budget 60.
        let level: WavefrontWeaverLevel
        /// The ideas of the level and witness.
        let ideas: Set<WeaveIdea>
    }

    /// The median of `values` (0 for none).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        guard !sorted.isEmpty else { return 0 }
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// Seconds of `duration` as a `Double`.
    static func value(_ duration: Duration) -> Double {
        Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
    }

    /// `duration` in seconds with `digits` decimals.
    static func text(_ duration: Duration, digits: Int = 2) -> String {
        String(format: "%.\(digits)f", value(duration))
    }

    /// `[<key>:<count> …]` of `counts`, keys in ascending order.
    static func histogram(_ counts: [String: Int]) -> String {
        var parts: [String] = []
        for key in counts.keys.sorted() { parts.append("\(key):\(counts[key] ?? 0)") }
        return "[" + parts.joined(separator: " ") + "]"
    }

    /// `[<value>:<count> …]` of `values`, values in ascending order.
    static func histogram(_ values: [Int]) -> String {
        var counts: [Int: Int] = [:]
        for item in values { counts[item, default: 0] += 1 }
        var parts: [String] = []
        for key in counts.keys.sorted() { parts.append("\(key):\(counts[key] ?? 0)") }
        return "[" + parts.joined(separator: " ") + "]"
    }

    // MARK: Oracles

    /// The pair rule of `draft` (``WavefrontWeaverCompiler/twin(_:)``) against the exhaustive relabeling oracle.
    static func checkTwin(_ draft: WeaveRecipe, band: Int, attempt: Int, tally: inout Tally) {
        let pair: Bool = WavefrontWeaverCompiler.twin(draft) != nil
        let relabeled: Bool = WeaveCompilerFixtures.relabelTwinAny(draft) != nil
        #expect(pair == relabeled, "band \(band) attempt \(attempt): twin \(pair), relabeling \(relabeled)")
        tally.twinChecked += 1
    }

    /// `nodes` of `state` against the field's readout of `level` at `state`.
    static func checkNodes(_ recipe: WeaveRecipe, level: WavefrontWeaverLevel, state: WeaveState, band: Int,
                           attempt: Int, tally: inout Tally) {
        let mine: [GridPoint] = WavefrontWeaverCompiler.nodes(level.latticeSize, wavelength: recipe.wavelength,
                                                              state: state)
        let field: [GridPoint] = WavefrontWeaverField.readout(level, state).nodes
        #expect(mine == field, "band \(band) attempt \(attempt): nodes differ at \(state.line)")
        tally.nodesChecked += 1
    }

    /// The first move, the probe start and the node helper of a twin-free draft against the field, on its probe level,
    /// and its goal (non-nil once the probe level builds); the competitor's nodes too when the probe is ambiguous.
    static func checkProbe(_ draft: WeaveRecipe, band: Int, attempt: Int, tally: inout Tally) {
        guard let first = WavefrontWeaverCompiler.firstMove(draft) else {
            #expect(WavefrontWeaverCompiler.probeStart(draft) == nil,
                    "band \(band) attempt \(attempt): a probe start without a first move")
            tally.noFirstMove += 1
            return
        }
        guard case .success(let level) = WavefrontWeaverCompiler.probeLevel(draft) else { return }
        #expect(WavefrontWeaverCompiler.goal(draft) != nil,
                "band \(band) attempt \(attempt): a probe level without a goal")
        let listed: WeaveMove? = WavefrontWeaverField.moves(level, draft.target).first
        #expect(listed == first, "band \(band) attempt \(attempt): first move differs from the field's")
        tally.firstMoveChecked += 1
        checkNodes(draft, level: level, state: draft.target, band: band, attempt: attempt, tally: &tally)
        guard case .success(.ambiguous(let goal, let solutions)) = WavefrontWeaverCompiler.probe(draft) else { return }
        guard let rival = CurriculumDraw.competitor(goal: goal, solutions: solutions),
              let state = WavefrontWeaverField.state(level, values: rival) else {
            Issue.record("band \(band) attempt \(attempt): an ambiguous probe without a readable competitor")
            return
        }
        checkNodes(draft, level: level, state: state, band: band, attempt: attempt, tally: &tally)
    }

    /// The hidden placement of a repaired recipe still weaves its probe level.
    static func checkWoven(_ recipe: WeaveRecipe, band: Int, attempt: Int, tally: inout Tally) {
        guard case .success(let level) = WavefrontWeaverCompiler.probeLevel(recipe) else {
            Issue.record("band \(band) attempt \(attempt): a repaired recipe without a probe level")
            return
        }
        #expect(WavefrontWeaverField.physicalJudge(level, recipe.target) == .woven,
                "band \(band) attempt \(attempt): the hidden placement does not weave after the repair")
        tally.wovenChecked += 1
    }

    /// An accepted level against its walk and the per-source distance rule (T-R03G1803-013): the witness target is the
    /// hidden placement, moves ≤ the drawn walk length, per source turns = the ring distance of its phases and steps ≥
    /// the taxicab distance of its cells, and `detour` among the ideas exactly when some source's steps exceed it.
    static func checkAccepted(_ staging: Staging, band: Int, attempt: Int, tally: inout Tally) {
        let witness: WeaveWitness = staging.witness
        let start: WeaveState = staging.level.startState
        let hidden: WeaveState = witness.target
        #expect(hidden == staging.recipe.target, "band \(band) attempt \(attempt): witness target is not hidden")
        #expect(witness.moveCount <= staging.walk,
                "band \(band) attempt \(attempt): \(witness.moveCount) moves after a walk of \(staging.walk)")
        var detour: Bool = false
        for source in 0..<hidden.positions.count {
            var steps: Int = 0
            var turns: Int = 0
            for move in witness.moves {
                switch move {
                case .move(let mover, _):
                    if mover == source { steps += 1 }
                case .turn(let turn):
                    if turn.control == source { turns += 1 }
                }
            }
            let ring: Int = RingTurns.distance(from: start.phases[source], to: hidden.phases[source],
                                               count: WavefrontWeaverLevel.steps)
            #expect(turns == ring, "band \(band) attempt \(attempt) source \(source): \(turns) turns, ring \(ring)")
            let taxicab: Int = start.positions[source].manhattanDistance(to: hidden.positions[source]) ?? Int.max
            #expect(steps >= taxicab,
                    "band \(band) attempt \(attempt) source \(source): \(steps) steps, taxicab \(taxicab)")
            if steps > taxicab { detour = true }
        }
        #expect(staging.ideas.contains(.detour) == detour, "band \(band) attempt \(attempt): detour idea mismatch")
        tally.walkChecked += 1
    }

    // MARK: Stages

    /// The candidate step's stages one by one on `random` (a copy of the attempt's generator), with every oracle on
    /// the way; the same reason or the same accepted values as `candidate` (empty seen set) for an equal generator.
    static func staged(_ shape: WeaveBandShape, band: Int, attempt: Int, random: inout SeededRandom,
                       tally: inout Tally) -> Staged {
        var drafting: SeededRandom = random
        let drafted: Result<WeaveRecipe, CurriculumRejection> = WavefrontWeaverCompiler.draft(shape, random: &drafting)
        let generated: Result<WeaveRecipe, CurriculumRejection> =
            WavefrontWeaverCompiler.generate(shape, random: &random)
        #expect(drafting == random, "band \(band) attempt \(attempt): the twin test drew")
        let draft: WeaveRecipe
        switch drafted {
        case .failure(let rejection):
            let expected: Result<WeaveRecipe, CurriculumRejection> = .failure(rejection)
            #expect(generated == expected, "band \(band) attempt \(attempt): generate differs from draft")
            return .rejected(rejection.reason)
        case .success(let found):
            draft = found
        }
        tally.drafts += 1
        checkTwin(draft, band: band, attempt: attempt, tally: &tally)
        if WavefrontWeaverCompiler.twin(draft) != nil {
            let expected: Result<WeaveRecipe, CurriculumRejection> = .failure(CurriculumRejection(reason: "twin"))
            #expect(generated == expected, "band \(band) attempt \(attempt): a twin not refused by generate")
            return .rejected("twin")
        }
        let expected: Result<WeaveRecipe, CurriculumRejection> = .success(draft)
        #expect(generated == expected, "band \(band) attempt \(attempt): generate differs from the twin-free draft")
        checkProbe(draft, band: band, attempt: attempt, tally: &tally)
        let fixed: WavefrontWeaverCompiler.Repaired
        switch WavefrontWeaverCompiler.repaired(draft, mostTargets: shape.mostTargets,
                                                mostForbidden: shape.mostForbidden) {
        case .failure(let rejection): return .rejected(rejection.reason)
        case .success(let found): fixed = found
        }
        checkWoven(fixed.recipe, band: band, attempt: attempt, tally: &tally)
        var walking: SeededRandom = random
        let walk: Int = walking.int(shape.walk)
        let recipe: WeaveRecipe
        switch WavefrontWeaverCompiler.started(fixed.recipe, walk: shape.walk, random: &random) {
        case .failure(let rejection): return .rejected(rejection.reason)
        case .success(let found): recipe = found
        }
        let level: WavefrontWeaverLevel
        do {
            level = try WavefrontWeaverCompiler.level(from: recipe, id: WeaveCurriculumManifest.keyID,
                                                      budget: WeaveCurriculumManifest.keyBudget)
        } catch {
            return .rejected("invalidLevel")
        }
        let witness: WeaveWitness
        switch WavefrontWeaverCompiler.accept(level, target: recipe.target, moves: shape.moves, slack: recipe.slack) {
        case .failure(let rejection): return .rejected(rejection.reason)
        case .success(let found): witness = found
        }
        let ideas: Set<WeaveIdea> = WavefrontWeaverCompiler.ideas(level, witness: witness)
        guard WavefrontWeaverCompiler.isTaught(ideas, band: band) else { return .rejected("untaught") }
        return .accepted(Staging(recipe: recipe, witness: witness, repairs: fixed.rounds, walk: walk, level: level,
                                 ideas: ideas))
    }

    /// One attempt: the timed candidate step, the stages on an equal generator, their agreement, and the figures.
    static func attempt(_ shape: WeaveBandShape, band: Int, attempt: Int, tally: inout Tally) {
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(0x1803 ^ UInt64(band),
                                                                            index: UInt64(attempt)))
        var stageRandom: SeededRandom = random
        let start: ContinuousClock.Instant = ContinuousClock.now
        let result: Result<CurriculumCandidate<WavefrontWeaverCompiler.Accepted>, CurriculumRejection> =
            WavefrontWeaverCompiler.candidate(shape, band: band, random: &random, seen: [])
        tally.candidateTime += ContinuousClock.now - start
        let stages: Staged = Self.staged(shape, band: band, attempt: attempt, random: &stageRandom, tally: &tally)
        #expect(random == stageRandom, "band \(band) attempt \(attempt): the stages drew differently")
        switch (result, stages) {
        case (.failure(let rejection), .rejected(let reason)):
            #expect(rejection.reason == reason, "band \(band) attempt \(attempt): \(rejection.reason) vs \(reason)")
            tally.rejections[rejection.reason, default: 0] += 1
        case (.success(let found), .accepted(let staging)):
            let accepted: WavefrontWeaverCompiler.Accepted = found.value
            #expect(accepted.recipe == staging.recipe, "band \(band) attempt \(attempt): recipes differ")
            #expect(accepted.witness == staging.witness, "band \(band) attempt \(attempt): witnesses differ")
            #expect(accepted.repairs == staging.repairs, "band \(band) attempt \(attempt): repairs differ")
            #expect(found.order == staging.witness.moveCount, "band \(band) attempt \(attempt): order")
            #expect(found.fingerprint == staging.level.fingerprint, "band \(band) attempt \(attempt): fingerprint")
            checkAccepted(staging, band: band, attempt: attempt, tally: &tally)
            let witness: WeaveWitness = accepted.witness
            tally.moves.append(witness.moveCount)
            tally.repairs.append(accepted.repairs)
            tally.works.append(witness.work)
            tally.certificateMax = max(tally.certificateMax, witness.certificate?.entries.count ?? 0)
            let keyStart: ContinuousClock.Instant = ContinuousClock.now
            let key: String = WavefrontWeaverCompiler.geometryKey(accepted.recipe)
            tally.keyTime += ContinuousClock.now - keyStart
            #expect(key == found.key, "band \(band) attempt \(attempt): the re-computed key differs")
            tally.keys += 1
            tally.keyImages += LatticeSymmetry.symmetries(of: staging.level.latticeSize).count
        case (.failure(let rejection), .accepted):
            Issue.record("band \(band) attempt \(attempt): candidate refused \(rejection.reason), the stages accepted")
            tally.rejections[rejection.reason, default: 0] += 1
        case (.success, .rejected(let reason)):
            Issue.record("band \(band) attempt \(attempt): candidate accepted, the stages refused \(reason)")
        }
    }

    // MARK: Tests

    @Test(arguments: 0..<5)
    func probe(band: Int) {
        let shape: WeaveBandShape = WeaveCurriculumManifest.standard.shapes[band]
        var tally: Tally = Tally()
        while tally.attempts < Self.attemptLimit && (Self.isFull || tally.moves.count < Self.wanted) {
            Self.attempt(shape, band: band, attempt: tally.attempts, tally: &tally)
            tally.attempts += 1
        }
        let model: String = Self.isFull ? Self.modelFull[band] : "attempts=\(Self.modelUntilWanted[band])"
        print("PROBE band \(band) \(shape.name) attempts=\(tally.attempts) accepted=\(tally.moves.count)"
              + " rejected=\(Self.histogram(tally.rejections)) moves=\(Self.histogram(tally.moves))"
              + " movesRange=\(tally.moves.min() ?? 0)-\(tally.moves.max() ?? 0) median=\(Self.median(tally.moves))"
              + " repairs=\(Self.histogram(tally.repairs)) repairsMax=\(tally.repairs.max() ?? 0)"
              + " workMedian=\(Self.median(tally.works)) workMax=\(tally.works.max() ?? 0)"
              + " certificateMax=\(tally.certificateMax) drafts=\(tally.drafts) twinChecked=\(tally.twinChecked)"
              + " nodesChecked=\(tally.nodesChecked) firstMoveChecked=\(tally.firstMoveChecked)"
              + " noFirstMove=\(tally.noFirstMove) wovenChecked=\(tally.wovenChecked)"
              + " walkChecked=\(tally.walkChecked) keys=\(tally.keys) keyImages=\(tally.keyImages)"
              + " keySeconds=\(Self.text(tally.keyTime, digits: 4)) seconds=\(Self.text(tally.candidateTime))"
              + " model=[\(model)]")
        #expect(!tally.moves.isEmpty, "band \(band): no candidate accepted in \(tally.attempts) attempts")
        #expect(tally.twinChecked == tally.drafts, "band \(band): a draft escaped the pair-rule oracle")
        #expect(tally.walkChecked == tally.moves.count, "band \(band): an accepted level escaped the walk check")
    }

    @Test func writeCurriculum() throws {
        guard let path = Self.writePath else { return }
        let manifest: WeaveCurriculumManifest = WeaveCurriculumManifest.standard
        let generated: Int = WeaveCurriculumManifest.perBand - WeaveCurriculumManifest.authoredPerBand
        let start: ContinuousClock.Instant = ContinuousClock.now
        var bandStart: ContinuousClock.Instant = start
        let fresh: WavefrontWeaverCurriculum = try WavefrontWeaverCompiler.compile(
            manifest,
            onBand: { (band: Int, rejections: [String: Int]) -> Void in
                let now: ContinuousClock.Instant = ContinuousClock.now
                var rejected: Int = 0
                for count in rejections.values { rejected += count }
                print("PROBE compile band \(band) seconds=\(Self.text(now - bandStart))"
                      + " attempts=\(generated + rejected) rejections=\(Self.histogram(rejections))")
                bandStart = now
            })
        print("PROBE compile seconds=\(Self.text(ContinuousClock.now - start)) entries=\(fresh.entries.count)")
        let digest: String = fresh.digest
        print("PROBE curriculum-digest \(digest)")
        print("PROBE curriculum-model-digest \(digest == Self.modelDigest ? "equal" : "differ")"
              + " model=\(Self.modelDigest)")
        var lines: [String] = []
        for index in 0..<fresh.entries.count {
            let line: String = WavefrontWeaverCurriculum.digestLine(fresh.entries[index])
            lines.append(line)
            print("PROBE curriculum-line \(index) \(line)")
        }
        var slotTwo: [String] = []
        for band in 0..<WeaveCurriculumManifest.bandCount {
            var found: String = "none"
            for entry in fresh.entries where entry.band == band && !entry.authored && entry.slot == 2 {
                found = String(entry.attempt)
            }
            slotTwo.append(found)
        }
        var model: [String] = []
        for attempts in Self.modelSlotTwoAttempts { model.append(String(attempts)) }
        print("PROBE curriculum-slot2-attempts [\(slotTwo.joined(separator: " "))]"
              + " \(slotTwo == model ? "equal" : "differ") model=[\(model.joined(separator: " "))]")
        if lines.count > 81 {
            let third: String = String(lines[2].prefix(Self.modelLineThreeStart.count))
            print("PROBE curriculum-model ww-003-start \(third == Self.modelLineThreeStart ? "equal" : "differ")"
                  + " swift=\(third) model=\(Self.modelLineThreeStart)")
            let ending: String = String(lines[81].suffix(Self.modelLineEightyTwoEnd.count))
            print("PROBE curriculum-model ww-082-end \(ending == Self.modelLineEightyTwoEnd ? "equal" : "differ")"
                  + " swift=\"\(ending)\" model=\"\(Self.modelLineEightyTwoEnd)\"")
        }
        print("PROBE curriculum-entries \(fresh.entries.count)")
        print("PROBE curriculum-rejections \(Self.histogram(fresh.rejections))")
        let data: Data = fresh.encoded()
        print("PROBE curriculum-bytes \(data.count)")
        try data.write(to: URL(fileURLWithPath: path))
        #expect(fresh.entries.count == WeaveCurriculumManifest.bandCount * WeaveCurriculumManifest.perBand)
    }
}
