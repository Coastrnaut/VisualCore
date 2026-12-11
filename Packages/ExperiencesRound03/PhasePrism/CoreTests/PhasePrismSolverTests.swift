// PhasePrismSolverTests — feature R03-G08-02 T-R03G0802-003 (agent C) (FR-R03G0802-001 … 008, 011;
// SC-R03G0802-001 … 003, 008; clarifications 1 … 8, clarify session 2; spec §Counterexamples 1 … 3, acceptance
// scenario 1, §Edge cases; research P1 … P5, P10 … P12; contracts/phase-prism-solver.md). The solver against an
// in-test brute force over every domain index vector of `PhasePrismCrystal.variables` (odometer order, the last
// variable fastest), each vector turned into a setting by `PhasePrismCrystal.setting(_:values:)` and judged with
// `physicalJudge == .solved` only; cost Σ `RingTurns.distance` per domain index from the start (equal to
// `PhasePrismCrystal.dialSteps`, checked on every setting), ties by the changed variables, then by the first vector
// met (the lexicographically least). Every R03-G08-01 fixture with at most 4,096 settings, the counterexample levels of
// `PrismCounterexampleFixture` (with the half-bead board as a start) and the 24 small levels of `PrismSolverFixtures`
// give the same result kind, target, turn count, changed variables and solution count; the turns follow
// clarification 4 (variables order, `RingTurns.plan` per variable, +1 on a tie) and are accepted one by one by
// `PhasePrismPuzzle.apply` from the start, ending at the target. `isBoard` accepts every start and every brute-forced
// setting and refuses wrong shapes, a moved fixed chamber, phases 4 and −1 and harmonics outside their list; the
// pruning search equals plain enumeration (the internal `checkAtFullDepth` variant, whose work is 1 + Π₁ + Π₂ + …);
// budgets 1 … 16 below the need give `undecided(work: budget)`; a solved start gives `trivial` with 0 turns; refusals
// carry "r3-g08.solver", the budget checked first; `contradictsFlag` is true exactly on a `certifiedImpossible` level.
//
// The small levels (budget 20; 2 … 4 lanes, 1 … 4 layers, 1 … 3 packets, fixed chambers, traps; 48 … 192 settings
// each) were chosen on 2026-12-06 from a seeded pool by an independent exact model of the R03-G08-01 rules (Gaussian
// integer amplitudes, the cone rule of `firstViolation` and the shared search's node count), one or two per class:
// a root dead end (a fixed packet failing before any dial is set), unsolvable after pruning, a solved start (one and
// nine solutions), a phase at half the ring (+1 on the tie), a harmonic list of four at half its length, a harmonic
// turning backward across the wrap, a changed-variable tie, a vector tie, every setting solving (no contrast), three
// packets, fixed chambers, unique and several solutions. The model's notes (start judgement, solution count, target,
// turns, changed variables, pruned and plain work) are written per level and pinned in ``PrismSolverFixtures/notes``.
// Explicit types, plain loops, fixed values; no random source.
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

/// The small levels of the solver tests (budget 20) and the model's notes on them.
enum PrismSolverFixtures {
    typealias Level = PhasePrismLevel
    typealias E = PhasePrismError
    typealias F = PhasePrismLevelTests

    /// One pinned note of the independent model: result kind, solution count, turn count and pruned work.
    struct SmallNote {
        let id: String
        let kind: String
        let solutions: Int
        let turns: Int
        let work: Int
    }

    /// The model's notes on the small levels, in ``ids`` order.
    static let notes: [SmallNote] = [
        SmallNote(id: "pp-s01-root-dead", kind: "unsolvable", solutions: 0, turns: 0, work: 1),
        SmallNote(id: "pp-s02-root-dead", kind: "unsolvable", solutions: 0, turns: 0, work: 1),
        SmallNote(id: "pp-s03-none", kind: "unsolvable", solutions: 0, turns: 0, work: 49),
        SmallNote(id: "pp-s04-none", kind: "unsolvable", solutions: 0, turns: 0, work: 53),
        SmallNote(id: "pp-s05-trivial", kind: "trivial", solutions: 1, turns: 0, work: 85),
        SmallNote(id: "pp-s06-trivial", kind: "trivial", solutions: 9, turns: 0, work: 85),
        SmallNote(id: "pp-s07-phase-half", kind: "solved", solutions: 1, turns: 5, work: 256),
        SmallNote(id: "pp-s08-phase-half", kind: "solved", solutions: 4, turns: 4, work: 85),
        SmallNote(id: "pp-s09-harm-half", kind: "solved", solutions: 6, turns: 2, work: 93),
        SmallNote(id: "pp-s10-harm-half", kind: "solved", solutions: 8, turns: 2, work: 171),
        SmallNote(id: "pp-s11-harm-back", kind: "solved", solutions: 2, turns: 3, work: 85),
        SmallNote(id: "pp-s12-harm-back", kind: "solved", solutions: 12, turns: 2, work: 82),
        SmallNote(id: "pp-s13-changed-tie", kind: "solved", solutions: 5, turns: 3, work: 193),
        SmallNote(id: "pp-s14-changed-tie", kind: "solved", solutions: 12, turns: 3, work: 256),
        SmallNote(id: "pp-s15-vector-tie", kind: "solved", solutions: 8, turns: 3, work: 193),
        SmallNote(id: "pp-s16-vector-tie", kind: "solved", solutions: 32, turns: 2, work: 58),
        SmallNote(id: "pp-s17-no-contrast", kind: "trivial", solutions: 128, turns: 0, work: 171),
        SmallNote(id: "pp-s18-unique", kind: "solved", solutions: 1, turns: 3, work: 28),
        SmallNote(id: "pp-s19-three", kind: "solved", solutions: 1, turns: 2, work: 193),
        SmallNote(id: "pp-s20-three", kind: "solved", solutions: 2, turns: 1, work: 197),
        SmallNote(id: "pp-s21-fixed", kind: "solved", solutions: 1, turns: 4, work: 76),
        SmallNote(id: "pp-s22-fixed", kind: "solved", solutions: 4, turns: 3, work: 53),
        SmallNote(id: "pp-s23-unique", kind: "solved", solutions: 1, turns: 3, work: 27),
        SmallNote(id: "pp-s24-multi", kind: "solved", solutions: 5, turns: 1, work: 85),
    ]

    /// Every small level, in ``ids`` order.
    static func smallLevels() throws(E) -> [Level] {
        var levels: [Level] = []
        for id in ids { levels.append(try small(id)) }
        return levels
    }

    /// A level with budget 20.
    static func make(_ id: String, lanes: Int, layers: Int, chambers: [PrismChamber], packets: [PrismPacket],
                     traps: [PrismFacet]) throws(E) -> Level {
        try Level(id: id, lanes: lanes, layers: layers, chambers: chambers, packets: packets, traps: traps,
                  budget: 20)
    }

    /// The ids of the small levels, in test order.
    static let ids: [String] = [
        "pp-s01-root-dead", "pp-s02-root-dead", "pp-s03-none", "pp-s04-none", "pp-s05-trivial", "pp-s06-trivial",
        "pp-s07-phase-half", "pp-s08-phase-half", "pp-s09-harm-half", "pp-s10-harm-half", "pp-s11-harm-back",
        "pp-s12-harm-back", "pp-s13-changed-tie", "pp-s14-changed-tie", "pp-s15-vector-tie", "pp-s16-vector-tie",
        "pp-s17-no-contrast", "pp-s18-unique", "pp-s19-three", "pp-s20-three", "pp-s21-fixed", "pp-s22-fixed",
        "pp-s23-unique", "pp-s24-multi",
    ]

    /// The small level `id` (see the file header); every note is from the independent model of the file header.
    static func small(_ id: String) throws(E) -> Level {
        switch id {
        case "pp-s01-root-dead":
            // Start p=2,2 h=3,2,4 (beadDim:1,3,0,0/64). 144 settings, none solving; work 1, plain 193; the root is the
            // one dead end.
            return try make(id, lanes: 3, layers: 3,
                            chambers: [F.chamber(0, 1, 0, 2), F.chamber(0, 3, 1, 2)],
                            packets: [F.packet(2, 3, [1, 2, 3], [[2, 2]]), F.packet(0, 2, [2, 3, 4], [[3, 0]]),
                                      F.packet(2, 4, [4], [[1, 1], [2, 2]])],
                            traps: [])
        case "pp-s02-root-dead":
            // Start p=2,2,0,1 h=3,2,1 (beadDim:0,3,1,0/64). 144 settings, none solving; work 1, plain 193; the root is
            // the one dead end.
            return try make(id, lanes: 4, layers: 3,
                            chambers: [F.chamber(0, 1, 3, 2, fixed: true), F.chamber(0, 2, 3, 2, fixed: true),
                                       F.chamber(0, 3, 0, 0), F.chamber(2, 3, 2, 1)],
                            packets: [F.packet(3, 3, [2, 3, 4], [[1, 3], [3, 1]]), F.packet(2, 2, [2], [[1, 3]]),
                                      F.packet(0, 1, [1, 3, 4], [[1, 3], [3, 3]])],
                            traps: F.facets([[2, 0]]))
        case "pp-s03-none":
            // Start p=1,2 h=2,3,3 (beadDim:0,1,0,0/4). 144 settings, none solving; work 49, plain 193.
            return try make(id, lanes: 3, layers: 2,
                            chambers: [F.chamber(1, 1, 2, 1), F.chamber(1, 2, 1, 2)],
                            packets: [F.packet(1, 2, [1, 2, 4], [[1, 0]]), F.packet(1, 3, [2, 3, 4], [[2, 1]]),
                                      F.packet(1, 3, [3], [[1, 2]])],
                            traps: [])
        case "pp-s04-none":
            // Start p=2,0 h=1,3,4 (beadDim:0,4,2,0/256). 144 settings, none solving; work 53, plain 197.
            return try make(id, lanes: 3, layers: 4,
                            chambers: [F.chamber(0, 3, 3, 2, fixed: true), F.chamber(0, 4, 3, 0)],
                            packets: [F.packet(1, 1, [1, 2, 3, 4], [[4, 2]]), F.packet(2, 3, [2, 3, 4], [[3, 2]]),
                                      F.packet(0, 4, [1, 2, 4], [[2, 1]])],
                            traps: [])
        case "pp-s05-trivial":
            // Start p=2 h=2,4,2 (solved). 64 settings, 1 solving; target p=2 h=2,4,2, 0 turn(s) (none), 0 changed;
            // work 85, plain 85.
            return try make(id, lanes: 2, layers: 2,
                            chambers: [F.chamber(0, 1, 3, 2)],
                            packets: [F.packet(1, 2, [1, 2, 3, 4], [[1, 1]]), F.packet(1, 4, [4], [[1, 0]]),
                                      F.packet(0, 2, [1, 2, 3, 4], [[2, 0]])],
                            traps: [])
        case "pp-s06-trivial":
            // Start p=1,3 h=1,3 (solved). 144 settings, 9 solving; target p=1,3 h=1,3, 0 turn(s) (none), 0 changed;
            // work 85, plain 193.
            return try make(id, lanes: 4, layers: 1,
                            chambers: [F.chamber(0, 1, 3, 1), F.chamber(2, 1, 1, 3)],
                            packets: [F.packet(0, 1, [1, 2, 3], [[1, 0]]), F.packet(3, 3, [1, 2, 3], [[1, 2]])],
                            traps: [])
        case "pp-s07-phase-half":
            // Start p=1,1,3,0 h=1,3 (beadDim:0,2,1,8/16). 192 settings, 1 solving; target p=0,1,1,3 h=3,3, 5 turn(s)
            // h(0, +1) c(0, -1) c(2, +1) c(2, +1) c(3, -1), 4 changed; work 256, plain 256.
            return try make(id, lanes: 2, layers: 4,
                            chambers: [F.chamber(0, 1, 3, 1), F.chamber(0, 2, 2, 1, fixed: true),
                                       F.chamber(0, 3, 3, 3), F.chamber(0, 4, 3, 0)],
                            packets: [F.packet(1, 1, [1, 3, 4], [[2, 1]]), F.packet(1, 3, [3], [[3, 0]])],
                            traps: F.facets([[4, 1]]))
        case "pp-s08-phase-half":
            // Start p=1,0 h=3,3,2 (beadDim:0,2,2,0/16). 144 settings, 4 solving; target p=2,2 h=2,3,2, 4 turn(s) h(0,
            // -1) c(0, +1) c(1, +1) c(1, +1), 3 changed; work 85, plain 193.
            return try make(id, lanes: 3, layers: 2,
                            chambers: [F.chamber(0, 1, 2, 1), F.chamber(1, 2, 0, 0)],
                            packets: [F.packet(0, 3, [1, 2, 3], [[2, 2]]), F.packet(1, 3, [1, 3, 4], [[1, 1]]),
                                      F.packet(2, 2, [2], [[1, 2], [2, 1]])],
                            traps: [])
        case "pp-s09-harm-half":
            // Start p=2,3 h=3,1,3 (beadDim:0,1,0,0/4). 192 settings, 6 solving; target p=2,2 h=4,1,3, 2 turn(s) h(0,
            // +1) c(1, -1), 2 changed; work 93, plain 261.
            return try make(id, lanes: 2, layers: 2,
                            chambers: [F.chamber(0, 1, 2, 2), F.chamber(0, 2, 2, 3)],
                            packets: [F.packet(1, 3, [3, 4], [[1, 0]]), F.packet(1, 1, [1, 2, 3], [[1, 1]]),
                                      F.packet(1, 3, [2, 3], [[2, 1]])],
                            traps: [])
        case "pp-s10-harm-half":
            // Start p=2,3,2,1 h=3 (beadDim:0,3,1,0/64). 128 settings, 8 solving; target p=3,3,2,1 h=1, 2 turn(s) h(0,
            // +1) c(0, +1), 2 changed; work 171, plain 171.
            return try make(id, lanes: 4, layers: 4,
                            chambers: [F.chamber(1, 1, 3, 2), F.chamber(0, 2, 3, 3), F.chamber(0, 3, 0, 2),
                                       F.chamber(0, 4, 2, 1, fixed: true)],
                            packets: [F.packet(2, 3, [1, 3], [[3, 1]])],
                            traps: [])
        case "pp-s11-harm-back":
            // Start p=2,3 h=2,1 (trapLit:0,1,2/4). 144 settings, 2 solving; target p=3,2 h=1,1, 3 turn(s) h(0, -1)
            // c(0, +1) c(1, -1), 3 changed; work 85, plain 193.
            return try make(id, lanes: 2, layers: 3,
                            chambers: [F.chamber(0, 1, 1, 2), F.chamber(0, 2, 2, 3)],
                            packets: [F.packet(1, 2, [1, 2, 3], [[1, 1]]), F.packet(1, 1, [1, 3, 4], [[3, 1]])],
                            traps: F.facets([[1, 0]]))
        case "pp-s12-harm-back":
            // Start p=0,3 h=2,3,1 (beadDim:0,2,0,8/16). 144 settings, 12 solving; target p=0,3 h=1,2,1, 2 turn(s) h(0,
            // -1) h(1, -1), 2 changed; work 82, plain 196.
            return try make(id, lanes: 2, layers: 2,
                            chambers: [F.chamber(0, 1, 2, 0, fixed: true), F.chamber(0, 2, 1, 3)],
                            packets: [F.packet(1, 2, [1, 2, 3], [[2, 0]]), F.packet(0, 3, [1, 2, 3, 4], [[1, 0]]),
                                      F.packet(0, 1, [1, 3, 4], [[1, 1]])],
                            traps: [])
        case "pp-s13-changed-tie":
            // Start p=1,0 h=3,4 (beadDim:0,1,1,2/4). 144 settings, 5 solving; target p=0,2 h=3,4, 3 turn(s) c(0, -1)
            // c(1, +1) c(1, +1), 2 changed; work 193, plain 193.
            return try make(id, lanes: 2, layers: 3,
                            chambers: [F.chamber(0, 1, 2, 1), F.chamber(0, 3, 2, 0)],
                            packets: [F.packet(0, 3, [1, 2, 3], [[1, 1]]), F.packet(0, 4, [1, 2, 4], [[2, 0]])],
                            traps: F.facets([[3, 0]]))
        case "pp-s14-changed-tie":
            // Start p=3,3,1,2 h=4,4 (beadDim:0,2,2,8/16). 192 settings, 12 solving; target p=3,1,0,2 h=4,4, 3 turn(s)
            // c(1, +1) c(1, +1) c(2, -1), 2 changed; work 256, plain 256.
            return try make(id, lanes: 4, layers: 3,
                            chambers: [F.chamber(0, 1, 2, 3, fixed: true), F.chamber(0, 2, 3, 3),
                                       F.chamber(2, 2, 0, 1), F.chamber(0, 3, 3, 2)],
                            packets: [F.packet(2, 4, [4], [[2, 2]]), F.packet(1, 4, [1, 3, 4], [[2, 1]])],
                            traps: F.facets([[3, 3]]))
        case "pp-s15-vector-tie":
            // Start p=1,1 h=4,4 (beadDim:1,2,1,0/16). 144 settings, 8 solving; target p=1,3 h=2,4, 3 turn(s) h(0, +1)
            // c(1, +1) c(1, +1), 2 changed; work 193, plain 193.
            return try make(id, lanes: 2, layers: 2,
                            chambers: [F.chamber(0, 1, 2, 1), F.chamber(0, 2, 3, 1)],
                            packets: [F.packet(0, 4, [2, 3, 4], [[2, 1]]), F.packet(1, 4, [1, 3, 4], [[2, 1]])],
                            traps: [])
        case "pp-s16-vector-tie":
            // Start p=2,2 h=1,2,1 (beadDim:1,2,0,0/16). 144 settings, 32 solving; target p=2,2 h=1,1,2, 2 turn(s) h(1,
            // -1) h(2, +1), 2 changed; work 58, plain 193.
            return try make(id, lanes: 2, layers: 3,
                            chambers: [F.chamber(0, 1, 2, 2, fixed: true), F.chamber(0, 3, 0, 2)],
                            packets: [F.packet(1, 1, [1, 2, 3], [[2, 1]]), F.packet(0, 2, [1, 2, 3], [[2, 0]]),
                                      F.packet(0, 1, [1, 2, 3, 4], [[1, 1]])],
                            traps: [])
        case "pp-s17-no-contrast":
            // Start p=3,0 h=4,4 (solved). 128 settings, 128 solving; target p=3,0 h=4,4, 0 turn(s) (none), 0 changed;
            // work 171, plain 171.
            return try make(id, lanes: 2, layers: 3,
                            chambers: [F.chamber(0, 2, 2, 3), F.chamber(0, 3, 0, 0)],
                            packets: [F.packet(0, 4, [3, 4], [[1, 0]]), F.packet(1, 4, [1, 2, 3, 4], [[1, 1]])],
                            traps: [])
        case "pp-s18-unique":
            // Start p=1,1,2 h=2,1,3 (beadDim:0,3,1,0/64). 48 settings, 1 solving; target p=3,1,2 h=2,2,3, 3 turn(s)
            // h(1, +1) c(0, +1) c(0, +1), 2 changed; work 28, plain 64.
            return try make(id, lanes: 2, layers: 3,
                            chambers: [F.chamber(0, 1, 3, 1), F.chamber(0, 2, 3, 1),
                                       F.chamber(0, 3, 1, 2, fixed: true)],
                            packets: [F.packet(1, 2, [2], [[3, 1]]), F.packet(0, 1, [1, 2, 4], [[3, 0]]),
                                      F.packet(0, 3, [3], [[1, 0]])],
                            traps: [])
        case "pp-s19-three":
            // Start p=0,0 h=1,3,1 (trapLit:0,0,64/64). 144 settings, 1 solving; target p=0,0 h=4,4,1, 2 turn(s) h(0,
            // -1) h(1, +1), 2 changed; work 193, plain 193.
            return try make(id, lanes: 2, layers: 3,
                            chambers: [F.chamber(0, 1, 0, 0), F.chamber(0, 3, 2, 0)],
                            packets: [F.packet(0, 1, [1, 3, 4], [[2, 0]]), F.packet(0, 3, [1, 3, 4], [[2, 0]]),
                                      F.packet(1, 1, [1], [[3, 0]])],
                            traps: F.facets([[3, 1]]))
        case "pp-s20-three":
            // Start p=0 h=1,2,4 (beadDim:0,2,1,8/16). 144 settings, 2 solving; target p=0 h=4,2,4, 1 turn(s) h(0, -1),
            // 1 changed; work 197, plain 197.
            return try make(id, lanes: 2, layers: 4,
                            chambers: [F.chamber(0, 1, 1, 0)],
                            packets: [F.packet(1, 1, [1, 2, 3, 4], [[2, 1], [4, 1]]),
                                      F.packet(0, 2, [1, 2, 3], [[1, 1]]), F.packet(1, 4, [2, 3, 4], [[2, 1]])],
                            traps: F.facets([[3, 0]]))
        case "pp-s21-fixed":
            // Start p=2,2,0,2 h=3,3 (beadDim:0,1,0,0/4). 192 settings, 1 solving; target p=0,2,3,1 h=3,3, 4 turn(s)
            // c(0, +1) c(0, +1) c(2, -1) c(3, -1), 3 changed; work 76, plain 256.
            return try make(id, lanes: 3, layers: 4,
                            chambers: [F.chamber(0, 1, 2, 2), F.chamber(0, 2, 0, 2, fixed: true),
                                       F.chamber(1, 3, 3, 0), F.chamber(0, 4, 3, 2)],
                            packets: [F.packet(1, 3, [3], [[1, 0], [3, 1]]), F.packet(1, 3, [2, 3, 4], [[4, 0]])],
                            traps: F.facets([[3, 0]]))
        case "pp-s22-fixed":
            // Start p=2,0,3 h=1,2 (beadDim:0,1,1,2/4). 144 settings, 4 solving; target p=1,0,3 h=3,1, 3 turn(s) h(0,
            // +1) h(1, -1) c(0, -1), 3 changed; work 53, plain 193.
            return try make(id, lanes: 2, layers: 3,
                            chambers: [F.chamber(0, 1, 1, 2), F.chamber(0, 2, 2, 0, fixed: true),
                                       F.chamber(0, 3, 2, 3)],
                            packets: [F.packet(1, 1, [1, 3, 4], [[1, 1]]),
                                      F.packet(0, 2, [1, 2, 4], [[1, 1], [2, 0]])],
                            traps: [])
        case "pp-s23-unique":
            // Start p=2,1,2 h=2,4,4 (beadDim:0,3,0,32/64). 128 settings, 1 solving; target p=0,0,2 h=2,4,4, 3 turn(s)
            // c(0, +1) c(0, +1) c(1, -1), 2 changed; work 27, plain 171.
            return try make(id, lanes: 2, layers: 4,
                            chambers: [F.chamber(0, 2, 3, 2), F.chamber(0, 3, 3, 1), F.chamber(0, 4, 0, 2)],
                            packets: [F.packet(0, 2, [2], [[1, 0], [3, 0]]), F.packet(1, 4, [4], [[2, 1], [4, 0]]),
                                      F.packet(0, 4, [1, 4], [[2, 0]])],
                            traps: [])
        case "pp-s24-multi":
            // Start p=3,2 h=4,3 (beadDim:0,1,0,2/4). 144 settings, 5 solving; target p=2,2 h=4,3, 1 turn(s) c(0, -1),
            // 1 changed; work 85, plain 193.
            return try make(id, lanes: 2, layers: 2,
                            chambers: [F.chamber(0, 1, 2, 3), F.chamber(0, 2, 2, 2)],
                            packets: [F.packet(1, 4, [2, 3, 4], [[1, 0]]),
                                      F.packet(1, 3, [1, 3, 4], [[1, 1], [2, 1]])],
                            traps: [])
        default:
            preconditionFailure("unknown small level \(id)")
        }
    }
}

@Suite struct PhasePrismSolverTests {
    typealias Level = PhasePrismLevel
    typealias Solver = PhasePrismSolver
    typealias Crystal = PhasePrismCrystal
    typealias Puzzle = PhasePrismPuzzle
    typealias F = PhasePrismLevelTests
    typealias Small = PrismSolverFixtures
    typealias Counter = PrismCounterexampleFixture

    /// The most settings a brute-forced level may have: 4,096.
    static let settingLimit: Int = 4_096

    /// The most settings a level may have for the every-board-as-start test: 64.
    static let startLimit: Int = 64

    // MARK: Variables and settings

    /// The domain size of each variable, in `variables` order (the certificate's domain sizes).
    static func domainSizes(_ level: Level) -> [Int] {
        var result: [Int] = []
        for variable in Crystal.variables(level) { result.append(Crystal.domain(level, variable).count) }
        return result
    }

    /// The number of domain index vectors, or nil above ``settingLimit``.
    static func settingCount(_ level: Level) -> Int? {
        var total: Int = 1
        for size in domainSizes(level) {
            total *= size
            if total > settingLimit { return nil }
        }
        return total
    }

    /// The domain index vector number `index` in odometer order (the last variable fastest).
    static func values(_ level: Level, index: Int) -> [Int] {
        let sizes: [Int] = domainSizes(level)
        var result: [Int] = Array(repeating: 0, count: sizes.count)
        var rest: Int = index
        var position: Int = sizes.count - 1
        while position >= 0 {
            result[position] = rest % sizes[position]
            rest /= sizes[position]
            position -= 1
        }
        return result
    }

    /// The setting of a full domain index vector (`PhasePrismCrystal.setting`; fixed dials at their start).
    static func setting(_ level: Level, values: [Int]) -> PrismSetting {
        guard let result = Crystal.setting(level, values: values) else {
            preconditionFailure("\(level.id): \(values) is not a full domain index vector")
        }
        return result
    }

    /// Every setting of `level` in odometer order.
    static func settings(_ level: Level) -> [PrismSetting] {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        var result: [PrismSetting] = []
        for index in 0..<total { result.append(setting(level, values: values(level, index: index))) }
        return result
    }

    /// The domain index of each variable's value in `board` (a board of the level).
    static func indices(_ level: Level, _ board: PrismSetting) -> [Int] {
        var result: [Int] = []
        for variable in Crystal.variables(level) {
            let options: [Int] = Crystal.domain(level, variable)
            let value: Int
            switch variable {
            case let .harmonic(packet): value = board.harmonics[packet]
            case let .chamber(chamber): value = board.phases[chamber]
            }
            guard let position = options.firstIndex(of: value) else {
                preconditionFailure("\(level.id): \(board.canonicalLine) is not a board")
            }
            result.append(position)
        }
        return result
    }

    /// A phase turn of chamber `chamber` by `direction`.
    static func c(_ chamber: Int, _ direction: Int) -> PrismMove {
        PrismMove(variable: .chamber(chamber), direction: direction)
    }

    /// A harmonic turn of packet `packet` by `direction`.
    static func h(_ packet: Int, _ direction: Int) -> PrismMove {
        PrismMove(variable: .harmonic(packet: packet), direction: direction)
    }

    /// The setting of `phases` and `harmonics`.
    static func board(_ phases: [Int], _ harmonics: [Int]) -> PrismSetting {
        PrismSetting(phases: phases, harmonics: harmonics)
    }

    // MARK: Brute force

    /// What the brute force found from one start.
    struct Brute {
        /// The cheapest solving setting, nil when none solves.
        let target: PrismSetting?
        /// Its domain index vector (empty when there is none).
        let vector: [Int]
        /// Its turn count from the start (0 when there is none).
        let turns: Int
        /// Its variables whose index differs from the start.
        let changed: Int
        /// Every solving domain index vector, in odometer order.
        let solutions: [[Int]]
    }

    /// The turn count and changed variables from start indices `from` to the vector `to`: Σ `RingTurns.distance` per
    /// domain index.
    static func cost(_ sizes: [Int], from: [Int], to: [Int]) -> (turns: Int, changed: Int) {
        var turns: Int = 0
        var changed: Int = 0
        for index in 0..<sizes.count {
            let distance: Int = RingTurns.distance(from: from[index], to: to[index], count: sizes[index])
            turns += distance
            if from[index] != to[index] { changed += 1 }
        }
        return (turns, changed)
    }

    /// Every setting of `level` judged with `physicalJudge == .solved` only; the best is the least (turns, changed
    /// variables), the first met (the least vector) on a tie. Also checks Σ costs against `dialSteps` per setting.
    static func brute(_ level: Level, start: PrismSetting) -> Brute {
        guard let total = settingCount(level) else { preconditionFailure("\(level.id): too many settings") }
        let sizes: [Int] = domainSizes(level)
        let origin: [Int] = indices(level, start)
        var target: PrismSetting? = nil
        var vector: [Int] = []
        var bestTurns: Int = 0
        var bestChanged: Int = 0
        var solutions: [[Int]] = []
        for index in 0..<total {
            let candidate: [Int] = values(level, index: index)
            let board: PrismSetting = setting(level, values: candidate)
            let c: (turns: Int, changed: Int) = cost(sizes, from: origin, to: candidate)
            #expect(Crystal.dialSteps(level, from: start, to: board) == c.turns, "\(level.id) \(candidate)")
            guard Crystal.physicalJudge(level, board) == .solved else { continue }
            solutions.append(candidate)
            let better: Bool = c.turns < bestTurns || (c.turns == bestTurns && c.changed < bestChanged)
            if target == nil || better {
                target = board
                vector = candidate
                bestTurns = c.turns
                bestChanged = c.changed
            }
        }
        return Brute(target: target, vector: vector, turns: bestTurns, changed: bestChanged, solutions: solutions)
    }

    /// The turns of clarification 4 from `start` to `target`: variable by variable in `variables` order,
    /// `RingTurns.plan` on the domain indices, its delta repeated its count (+1 on a tie).
    static func expectedMoves(_ level: Level, from start: PrismSetting, to target: PrismSetting) -> [PrismMove] {
        let variables: [PrismVariable] = Crystal.variables(level)
        let sizes: [Int] = domainSizes(level)
        let from: [Int] = indices(level, start)
        let to: [Int] = indices(level, target)
        var result: [PrismMove] = []
        for index in 0..<variables.count {
            let plan: (delta: Int, count: Int) = RingTurns.plan(from: from[index], to: to[index], count: sizes[index])
            for _ in 0..<plan.count { result.append(PrismMove(variable: variables[index], direction: plan.delta)) }
        }
        return result
    }

    /// The first puzzle move from `target` (`moves(in:)` order) that the puzzle accepts and whose setting does not
    /// solve physically, with that judgement; nil when every accepted move still solves.
    static func expectedContrast(_ level: Level, target: PrismSetting) -> PrismContrast? {
        let puzzle: Puzzle = Puzzle(level: level)
        for move in puzzle.moves(in: target) {
            guard let next = puzzle.apply(move, to: target) else { continue }
            let judgement: PrismJudgement = Crystal.physicalJudge(level, next)
            if judgement != .solved { return PrismContrast(move: move, reason: judgement) }
        }
        return nil
    }

    /// The moves applied one by one through the puzzle from `start`; nil when one is refused.
    static func replay(_ level: Level, from start: PrismSetting, _ moves: [PrismMove]) -> PrismSetting? {
        let puzzle: Puzzle = Puzzle(level: level)
        var state: PrismSetting = start
        for move in moves {
            guard let next = puzzle.apply(move, to: state) else { return nil }
            state = next
        }
        return state
    }

    // MARK: Result access

    /// The result kind: "solved", "trivial", "unsolvable" or "undecided".
    static func kind(_ result: PrismSolverResult) -> String {
        switch result {
        case .solved: return "solved"
        case .trivial: return "trivial"
        case .unsolvable: return "unsolvable"
        case .undecided: return "undecided"
        }
    }

    /// The witness of a solved or trivial result.
    static func witness(_ result: PrismSolverResult) -> PrismWitness? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness
        case .unsolvable, .undecided: return nil
        }
    }

    /// The certificate of a decided result (nil for undecided or past the limit).
    static func certificate(_ result: PrismSolverResult) -> ProductRefutation? {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.certificate
        case .unsolvable(_, let certificate): return certificate
        case .undecided: return nil
        }
    }

    /// The work of any result.
    static func work(_ result: PrismSolverResult) -> Int {
        switch result {
        case .solved(let witness), .trivial(let witness): return witness.work
        case .unsolvable(let work, _), .undecided(let work): return work
        }
    }

    /// The parts both search modes must agree on (not the work, not the dead ends).
    struct Summary: Equatable {
        let kind: String
        let target: PrismSetting?
        let moves: [PrismMove]
        let changed: Int
        let solutions: Int
        let contrast: PrismContrast?
        let contradictsFlag: Bool
        let listed: [[Int]]?
        let sizes: [Int]?
    }

    /// The summary of `result`.
    static func summary(_ result: PrismSolverResult) -> Summary {
        let proof: ProductRefutation? = certificate(result)
        guard let w = witness(result) else {
            return Summary(kind: kind(result), target: nil, moves: [], changed: -1, solutions: 0, contrast: nil,
                           contradictsFlag: false, listed: proof?.solutions, sizes: proof?.domainSizes)
        }
        return Summary(kind: kind(result), target: w.target, moves: w.moves, changed: w.changedVariables,
                       solutions: w.solutionCount, contrast: w.contrast, contradictsFlag: w.contradictsFlag,
                       listed: proof?.solutions, sizes: proof?.domainSizes)
    }

    /// The solver refusal of a request, or nil when it is accepted.
    static func refusal(_ level: Level, start: PrismSetting?, budget: Int) -> PrismSolverError? {
        do {
            _ = try Solver.solve(level, start: start, budget: budget)
            return nil
        } catch {
            return error
        }
    }

    /// The nodes of plain enumeration: the root plus, per depth d, the product of the first d domain sizes.
    static func plainNodes(_ level: Level) -> Int {
        var nodes: Int = 1
        var layer: Int = 1
        for size in domainSizes(level) {
            layer *= size
            nodes += layer
        }
        return nodes
    }

    /// The certificate count of `certificate` by the shared checker with the crystal's public judgements.
    static func checkedCount(_ level: Level, _ certificate: ProductRefutation) throws -> Int {
        let variables: Int = Crystal.variables(level).count
        return try RefutationChecker.verify(certificate, violates: { prefix, constraint in
            Crystal.violates(level, prefix: prefix, constraint: constraint)
        }, solves: { values in
            values.count == variables && Crystal.firstViolation(level, prefix: values) == nil
        })
    }

    // MARK: Levels

    /// The R03-G08-01 fixtures with at most 4,096 settings and the counterexample levels of
    /// `PrismCounterexampleFixture` (fx-small, counterexample 1 unflagged and with B over 1 … 4, counterexample 3).
    static func fixtureLevels() throws -> [Level] {
        var result: [Level] = []
        for level in try F.fixtures() where settingCount(level) != nil { result.append(level) }
        result.append(try Counter.small())
        result.append(try Counter.oneHarmonic())
        result.append(try Counter.oneHarmonic(allowedB: [1, 2, 3, 4]))
        result.append(try Counter.recombine())
        return result
    }

    /// The fixtures, the counterexample levels and the small levels.
    static func allLevels() throws -> [Level] {
        try fixtureLevels() + Small.smallLevels()
    }

    // MARK: Constants and coverage

    @Test func constants() {
        #expect(Solver.defaultBudget == 4_000_000)
        #expect(Solver.maxBudget == 100_000_000)
        #expect(Solver.certificateLimit == 65_536)
    }

    @Test func levelCountsCoverTheTask() throws {
        var fixtureIDs: [String] = []
        for level in try Self.fixtureLevels() { fixtureIDs.append(level.id) }
        let expected: [String] = [
            "r03-g08-fx-small", "r03-g08-cx-one-harmonic", "r03-g08-cx-half-bead", "r03-g08-cx-recombine",
            "r03-g08-cx-tuned", "pp-four", "pp-still", "r03-g08-fx-small", "r03-g08-cx-one-harmonic",
            "r03-g08-cx-one-harmonic", "r03-g08-cx-recombine",
        ]
        #expect(fixtureIDs == expected)
        let small: [Level] = try Small.smallLevels()
        #expect(small.count == 24)
        #expect(Small.notes.count == Small.ids.count)
        var seen: Set<String> = []
        var lanes: Set<Int> = []
        var layers: Set<Int> = []
        var packetCounts: Set<Int> = []
        var fixed: Int = 0
        var trapped: Int = 0
        var unsolvable: Int = 0
        var unique: Int = 0
        var several: Int = 0
        var trivial: Int = 0
        for index in 0..<small.count {
            let level: Level = small[index]
            #expect(level.id == Small.ids[index])
            #expect(Small.notes[index].id == level.id)
            #expect(Self.settingCount(level) != nil, "\(level.id)")
            #expect(!seen.contains(level.id), "\(level.id)")
            seen.insert(level.id)
            lanes.insert(level.lanes)
            layers.insert(level.layers)
            packetCounts.insert(level.packets.count)
            var hasFixed: Bool = false
            for chamber in level.chambers where !chamber.adjustable { hasFixed = true }
            if hasFixed { fixed += 1 }
            if !level.traps.isEmpty { trapped += 1 }
            let brute: Brute = Self.brute(level, start: level.startSetting)
            if brute.solutions.isEmpty { unsolvable += 1 }
            if brute.solutions.count == 1 { unique += 1 }
            if brute.solutions.count >= 2 { several += 1 }
            if brute.target != nil && brute.turns == 0 { trivial += 1 }
        }
        #expect(lanes == [2, 3, 4])
        #expect(layers == [1, 2, 3, 4])
        #expect(packetCounts == [1, 2, 3])
        #expect(fixed == 10)
        #expect(trapped == 8)
        #expect(unsolvable == 4)
        #expect(unique == 6)
        #expect(several == 14)
        #expect(trivial == 3)
    }

    // MARK: The board rule

    /// Settings that are not boards of `level`: wrong chamber and packet counts, a moved fixed chamber, an adjustable
    /// phase of 4 or −1 and every harmonic of 0 … 5 outside a packet's allowed list.
    static func nonBoards(_ level: Level) -> [PrismSetting] {
        let start: PrismSetting = level.startSetting
        var probes: [PrismSetting] = []
        probes.append(Self.board(Array(start.phases.dropLast()), start.harmonics))     // one phase too few
        probes.append(Self.board(start.phases + [0], start.harmonics))                 // one phase too many
        probes.append(Self.board(start.phases, Array(start.harmonics.dropLast())))     // one harmonic too few
        probes.append(Self.board(start.phases, start.harmonics + [1]))                 // one harmonic too many
        probes.append(Self.board([], []))
        for index in 0..<level.chambers.count {
            let chamber: PrismChamber = level.chambers[index]
            if chamber.adjustable {
                for phase in [4, -1] {
                    var outside: PrismSetting = start
                    outside.phases[index] = phase
                    probes.append(outside)
                }
            } else {
                var moved: PrismSetting = start
                moved.phases[index] = (chamber.phase + 1) % 4
                probes.append(moved)
            }
        }
        for index in 0..<level.packets.count {
            for harmonic in 0...5 where !level.packets[index].allowed.contains(harmonic) {
                var outside: PrismSetting = start
                outside.harmonics[index] = harmonic
                probes.append(outside)
            }
        }
        return probes
    }

    @Test func boardRuleAcceptsStartsAndEverySettingAndRefusesTheRest() throws {
        for level in try Self.allLevels() {
            let puzzle: Puzzle = Puzzle(level: level)
            #expect(puzzle.isBoard(level.startSetting), "\(level.id)")
            for candidate in Self.settings(level) {
                #expect(puzzle.isBoard(candidate), "\(level.id) \(candidate.canonicalLine)")
            }
            for probe in Self.nonBoards(level) {
                #expect(!puzzle.isBoard(probe), "\(level.id) \(probe.canonicalLine)")
            }
        }
    }

    @Test func boardRuleHandProbes() throws {
        // r03-g08-fx-small: three adjustable chambers; A fixed at harmonic 1, B over 1, 2, 3.
        let small: Level = try F.fxSmall()
        let puzzle: Puzzle = Puzzle(level: small)
        #expect(puzzle.isBoard(Self.board([0, 1, 3], [1, 1])))
        #expect(puzzle.isBoard(Self.board([3, 3, 3], [1, 3])))
        #expect(!puzzle.isBoard(Self.board([4, 1, 3], [1, 1])))         // phase 4
        #expect(!puzzle.isBoard(Self.board([0, -1, 3], [1, 1])))        // phase −1
        #expect(!puzzle.isBoard(Self.board([0, 1, 3], [2, 1])))         // A's one harmonic moved
        #expect(!puzzle.isBoard(Self.board([0, 1, 3], [1, 4])))         // B outside 1, 2, 3
        #expect(!puzzle.isBoard(Self.board([0, 1], [1, 1])))            // two phases for three chambers
        #expect(!puzzle.isBoard(Self.board([0, 1, 3], [1])))            // one harmonic for two packets
        #expect(!puzzle.isBoard(Self.board([0, 1, 3], [1, 1, 1])))      // three harmonics
        // pp-four: chamber 1 (lane 2, layer 1) and chamber 3 (lane 0, layer 3) are fixed at phases 0 and 2.
        let four: Level = try F.four()
        let fourPuzzle: Puzzle = Puzzle(level: four)
        #expect(fourPuzzle.isBoard(Self.board([2, 0, 1, 2, 3, 0], [2, 1])))
        #expect(fourPuzzle.isBoard(Self.board([0, 0, 3, 2, 1, 2], [4, 1])))
        #expect(!fourPuzzle.isBoard(Self.board([2, 1, 1, 2, 3, 0], [2, 1])))   // fixed chamber 1 moved
        #expect(!fourPuzzle.isBoard(Self.board([2, 0, 1, 3, 3, 0], [2, 1])))   // fixed chamber 3 moved
        #expect(!fourPuzzle.isBoard(Self.board([2, 0, 1, 2, 3, 0], [3, 1])))   // 3 not in 1, 2, 4
    }

    // MARK: Witness against the brute force

    @Test func everyLevelMatchesBruteForce() throws {
        for level in try Self.allLevels() {
            let start: PrismSetting = level.startSetting
            let brute: Brute = Self.brute(level, start: start)
            let result: PrismSolverResult = try Solver.solve(level)
            #expect(Self.work(result) >= 1 && Self.work(result) <= Solver.defaultBudget, "\(level.id)")
            guard let target = brute.target else {
                #expect(Self.kind(result) == "unsolvable", "\(level.id)")
                #expect(Self.certificate(result) != nil, "\(level.id)")
                continue
            }
            #expect(Self.kind(result) == (brute.turns == 0 ? "trivial" : "solved"), "\(level.id)")
            guard let w = Self.witness(result) else {
                Issue.record("\(level.id): no witness")
                continue
            }
            #expect(w.target == target, "\(level.id)")
            #expect(w.moveCount == brute.turns, "\(level.id)")
            #expect(w.moves.count == w.moveCount, "\(level.id)")
            #expect(Crystal.dialSteps(level, from: start, to: w.target) == w.moveCount, "\(level.id)")
            #expect(w.changedVariables == brute.changed, "\(level.id)")
            #expect(w.solutionCount == brute.solutions.count, "\(level.id)")
            #expect(w.isUnique == (brute.solutions.count == 1), "\(level.id)")
            #expect(w.work == Self.work(result), "\(level.id)")
            #expect(w.contradictsFlag == level.certifiedImpossible, "\(level.id)")
            #expect(w.moves == Self.expectedMoves(level, from: start, to: target), "\(level.id)")
            #expect(w.contrast == Self.expectedContrast(level, target: target), "\(level.id)")
            // Every turn is accepted one by one by the puzzle contract and the last setting is the target.
            #expect(Self.replay(level, from: start, w.moves) == target, "\(level.id)")
        }
    }

    @Test func smallLevelsMatchTheModelNotes() throws {
        for note in Small.notes {
            let level: Level = try Small.small(note.id)
            let result: PrismSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == note.kind, "\(note.id)")
            #expect(Self.work(result) == note.work, "\(note.id)")
            #expect(Self.brute(level, start: level.startSetting).solutions.count == note.solutions, "\(note.id)")
            if let w = Self.witness(result) {
                #expect(w.solutionCount == note.solutions, "\(note.id)")
                #expect(w.moveCount == note.turns, "\(note.id)")
            } else {
                #expect(note.solutions == 0, "\(note.id)")
            }
        }
    }

    @Test func certificatesListTheBruteForceSolutions() throws {
        for level in try Self.allLevels() {
            let result: PrismSolverResult = try Solver.solve(level)
            guard let certificate = Self.certificate(result) else {
                Issue.record("\(level.id): no certificate")
                continue
            }
            #expect(certificate.domainSizes == Self.domainSizes(level), "\(level.id)")
            #expect(certificate.entries.count <= Solver.certificateLimit, "\(level.id)")
            #expect(certificate.solutions == Self.brute(level, start: level.startSetting).solutions, "\(level.id)")
        }
    }

    @Test func costsSumToDialSteps() throws {
        // Σ over the variables of `RingTurns.distance` on the domain indices equals `dialSteps` for every witness, in
        // both directions (the brute force checks it on every setting as well).
        for level in try Self.allLevels() {
            guard let w = Self.witness(try Solver.solve(level)) else { continue }
            let sizes: [Int] = Self.domainSizes(level)
            let from: [Int] = Self.indices(level, level.startSetting)
            let to: [Int] = Self.indices(level, w.target)
            let forward: (turns: Int, changed: Int) = Self.cost(sizes, from: from, to: to)
            let backward: (turns: Int, changed: Int) = Self.cost(sizes, from: to, to: from)
            #expect(Crystal.dialSteps(level, from: level.startSetting, to: w.target) == forward.turns, "\(level.id)")
            #expect(Crystal.dialSteps(level, from: w.target, to: level.startSetting) == backward.turns, "\(level.id)")
            #expect(forward.turns == w.moveCount, "\(level.id)")
            #expect(forward.changed == w.changedVariables, "\(level.id)")
        }
    }

    @Test func everyBoardAsStartMatchesBruteForce() throws {
        // A solve from any board of a small level: a solving board is trivial with 0 turns; otherwise the witness is
        // the brute force's from that board. The search does not depend on the start, so the solution count does not
        // either.
        for level in try Self.allLevels() {
            guard let count = Self.settingCount(level), count <= Self.startLimit else { continue }
            for start in Self.settings(level) {
                let brute: Brute = Self.brute(level, start: start)
                let result: PrismSolverResult = try Solver.solve(level, start: start)
                let label: String = "\(level.id) \(start.canonicalLine)"
                guard let target = brute.target else {
                    #expect(Self.kind(result) == "unsolvable", "\(label)")
                    continue
                }
                #expect(Self.kind(result) == (brute.turns == 0 ? "trivial" : "solved"), "\(label)")
                let w: PrismWitness? = Self.witness(result)
                #expect(w?.target == target, "\(label)")
                #expect(w?.moveCount == brute.turns, "\(label)")
                #expect(w?.changedVariables == brute.changed, "\(label)")
                #expect(w?.solutionCount == brute.solutions.count, "\(label)")
                #expect(w?.moves == Self.expectedMoves(level, from: start, to: target), "\(label)")
                #expect(Self.replay(level, from: start, w?.moves ?? []) == target, "\(label)")
            }
        }
    }

    @Test func solvesAreDeterministic() throws {
        for level in try Self.allLevels() {
            let first: PrismSolverResult = try Solver.solve(level)
            let second: PrismSolverResult = try Solver.solve(level)
            #expect(first == second, "\(level.id)")
        }
    }

    // MARK: Named outcomes (acceptance scenario 1, counterexamples 1 … 3)

    @Test func acceptanceScenarioOneGivesThreeTurns() throws {
        // r03-g08-fx-small: start phases (3, 2, 3), B (packet 1) at harmonic 2 of 1, 2, 3. Variables: harmonic(B),
        // c0, c1, c2. B index 1 → 0 is −1; c0 3 → 0 wraps +1; c1 2 → 1 is −1; c2 stays. Target (0, 1, 3), B at 1.
        let level: Level = try Counter.small()
        #expect(Crystal.variables(level) == [.harmonic(packet: 1), .chamber(0), .chamber(1), .chamber(2)])
        let result: PrismSolverResult = try Solver.solve(level)
        #expect(Self.kind(result) == "solved")
        let w: PrismWitness? = Self.witness(result)
        #expect(w?.target == Self.board([0, 1, 3], [1, 1]))
        #expect(w?.moves == [Self.h(1, -1), Self.c(0, 1), Self.c(1, -1)])
        #expect(w?.moveCount == 3)
        #expect(w?.changedVariables == 3)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.contradictsFlag == false)
        #expect(w?.certificate?.solutions == [[0, 0, 1, 3]])
        // The first turn from the target that the crystal rejects: harmonic(B, +1) dims B's bead to 16/64.
        let dim: PrismJudgement = .beadDim(packet: 1, layer: 3, lane: 0, numerator: 16, denominator: 64)
        #expect(w?.contrast == PrismContrast(move: Self.h(1, 1), reason: dim))
        // No turn is wasted: the plain enumeration visits 1 + 3 + 12 + 48 + 192 = 256 nodes, as the pruned search
        // does here (both packets' cones hold every chamber up to the trap's layer).
        #expect(w?.work == 256)
        #expect(Self.replay(level, from: level.startSetting, w?.moves ?? []) == Self.board([0, 1, 3], [1, 1]))
    }

    @Test func oneHarmonicIsUnsolvableWithACertificate() throws {
        // Counterexample 1 (r03-g08-cx-one-harmonic, certifiedImpossible): the root judges nothing (the one chamber
        // lies in both cones); phases 0, 1, 2 fail packet 0 and phase 3 fails packet 1. Work 1 + 4 = 5, count 0.
        let level: Level = try F.cxOneHarmonic()
        #expect(level.certifiedImpossible)
        let expected: ProductRefutation = ProductRefutation(
            domainSizes: [4],
            entries: [.deadEnd(prefix: [0], constraint: 0), .deadEnd(prefix: [1], constraint: 0),
                      .deadEnd(prefix: [2], constraint: 0), .deadEnd(prefix: [3], constraint: 1)])
        let result: PrismSolverResult = try Solver.solve(level)
        #expect(result == .unsolvable(work: 5, certificate: expected))
        #expect(Self.certificate(result) != nil)
        #expect(try Self.checkedCount(level, expected) == 0)
        // The unflagged crystal gives the same verdict: the search judges physically.
        let unflagged: PrismSolverResult = try Solver.solve(try Counter.oneHarmonic())
        #expect(unflagged == .unsolvable(work: 5, certificate: expected))
    }

    @Test func oneHarmonicWithAdjustableBIsUniqueThreeTurnsAway() throws {
        // Counterexample 1's variant (B, packet 1, over 1 … 4, start 1): only phase 3 with B at 3 solves. B index
        // 0 → 2 on a list of four is a tie, so +1 twice; c0 0 → 3 is −1 once.
        for level in [try Counter.oneHarmonic(allowedB: [1, 2, 3, 4]), try F.cxTuned()] {
            #expect(Crystal.variables(level) == [.harmonic(packet: 1), .chamber(0)], "\(level.id)")
            let result: PrismSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "solved", "\(level.id)")
            let w: PrismWitness? = Self.witness(result)
            #expect(w?.target == Self.board([3], [1, 3]), "\(level.id)")
            #expect(w?.moves == [Self.h(1, 1), Self.h(1, 1), Self.c(0, -1)], "\(level.id)")
            #expect(w?.moveCount == 3, "\(level.id)")
            #expect(w?.changedVariables == 2, "\(level.id)")
            #expect(w?.solutionCount == 1, "\(level.id)")
            #expect(w?.isUnique == true, "\(level.id)")
            #expect(w?.certificate?.solutions == [[2, 3]], "\(level.id)")
            #expect(w?.work == 21, "\(level.id)")
        }
    }

    @Test func recombinedPacketIsNotTrivial() throws {
        // Counterexample 3 (r03-g08-cx-recombine): the start (1, 1) delivers the packet whole but lights the trap at
        // 2/4, so it is not trivial; the unique witness is (2, 0): c0 1 → 2 is +1, c1 1 → 0 is −1. Work 1 + 4 + 16.
        for level in [try Counter.recombine(), try F.cxRecombine()] {
            let trap: PrismJudgement = .trapLit(trap: 0, packet: 0, numerator: 2, denominator: 4)
            #expect(Crystal.physicalJudge(level, level.startSetting) == trap, "\(level.id)")
            let result: PrismSolverResult = try Solver.solve(level)
            #expect(Self.kind(result) == "solved", "\(level.id)")
            #expect(Self.kind(result) != "trivial", "\(level.id)")
            let w: PrismWitness? = Self.witness(result)
            #expect(w?.target == Self.board([2, 0], [1]), "\(level.id)")
            #expect(w?.moves == [Self.c(0, 1), Self.c(1, -1)], "\(level.id)")
            #expect(w?.moveCount == 2, "\(level.id)")
            #expect(w?.solutionCount == 1, "\(level.id)")
            #expect(w?.isUnique == true, "\(level.id)")
            #expect(w?.certificate?.solutions == [[2, 0]], "\(level.id)")
            #expect(w?.work == 21, "\(level.id)")
        }
    }

    @Test func halfLitBeadStartIsNotTrivial() throws {
        // Counterexample 2: from fx-small's board after phase(c0, +1) (phases 0, 2, 3; B at 2) packet A reaches its
        // bead at 32/64. The solve from that board, and the level r03-g08-cx-half-bead that starts there, both give
        // the acceptance target, 2 turns away: harmonic(B, −1), phase(c1, −1).
        let small: Level = try Counter.small()
        let halfBoard: PrismSetting = Self.board([0, 2, 3], [1, 2])
        let half: PrismJudgement = .beadDim(packet: 0, layer: 3, lane: 2, numerator: 32, denominator: 64)
        #expect(Crystal.physicalJudge(small, halfBoard) == half)
        let fromBoard: PrismSolverResult = try Solver.solve(small, start: halfBoard)
        let stepped: Level = try Counter.small(phases: [0, 2, 3], harmonic: 2)
        let halfLevel: Level = try F.cxHalfBead()
        let results: [PrismSolverResult] = [fromBoard, try Solver.solve(stepped), try Solver.solve(halfLevel)]
        for result in results {
            #expect(Self.kind(result) == "solved")
            let w: PrismWitness? = Self.witness(result)
            #expect(w?.target == Self.board([0, 1, 3], [1, 1]))
            #expect(w?.moves == [Self.h(1, -1), Self.c(1, -1)])
            #expect(w?.moveCount == 2)
            #expect(w?.changedVariables == 2)
            #expect(w?.solutionCount == 1)
        }
        #expect(Self.replay(small, from: halfBoard, [Self.h(1, -1), Self.c(1, -1)]) == Self.board([0, 1, 3], [1, 1]))
    }

    // MARK: Pruning against plain enumeration (SC-R03G0802-002)

    @Test func pruningEqualsPlainEnumeration() throws {
        for level in try Self.allLevels() {
            let pruned: PrismSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                             checkAtFullDepth: false)
            let plain: PrismSolverResult = try Solver.solve(level, start: nil, budget: Solver.defaultBudget,
                                                            checkAtFullDepth: true)
            #expect(Self.summary(pruned) == Self.summary(plain), "\(level.id)")
            #expect(pruned == (try Solver.solve(level)), "\(level.id)")
            #expect(Self.work(plain) == Self.plainNodes(level), "\(level.id)")
            #expect(Self.work(pruned) <= Self.work(plain), "\(level.id)")
        }
        // The pruning cuts work on 15 of the 24 small levels.
        var cut: Int = 0
        for level in try Small.smallLevels() {
            let pruned: PrismSolverResult = try Solver.solve(level)
            if Self.work(pruned) < Self.plainNodes(level) { cut += 1 }
        }
        #expect(cut == 15)
    }

    @Test func fixedPacketFailingAtTheRootIsOneDeadEnd() throws {
        // pp-s01-root-dead: packet 2 has one harmonic and no adjustable chamber in its cone up to its deepest bead, and
        // it fails, so the root is a dead end covering all 144 settings: work 1, one entry. Plain enumeration visits
        // 1 + 3 + 9 + 36 + 144 = 193 nodes and refutes every full setting.
        let level: Level = try Small.small("pp-s01-root-dead")
        #expect(Crystal.firstViolation(level, prefix: []) != nil)
        guard let constraint = Crystal.firstViolation(level, prefix: []) else { return }
        let expected: ProductRefutation = ProductRefutation(domainSizes: Self.domainSizes(level),
                                                            entries: [.deadEnd(prefix: [], constraint: constraint)])
        let result: PrismSolverResult = try Solver.solve(level)
        #expect(result == .unsolvable(work: 1, certificate: expected))
        #expect(try Self.checkedCount(level, expected) == 0)
        let plain: PrismSolverResult = try Solver.solve(level, start: nil, budget: 1_000, checkAtFullDepth: true)
        #expect(Self.kind(plain) == "unsolvable")
        #expect(Self.work(plain) == 193)
        #expect(Self.certificate(plain)?.entries.count == 144)
    }

    // MARK: Budget and trivial starts (SC-R03G0802-003)

    @Test func budgetIsHonoured() throws {
        // r03-g08-cx-recombine needs 21 nodes (1 + 4 + 16): below that the search stops before the node that would
        // exceed the budget, with work equal to the budget, and never gives a verdict.
        let recombine: Level = try F.cxRecombine()
        let ample: PrismSolverResult = try Solver.solve(recombine)
        #expect(Self.kind(ample) == "solved")
        #expect(Self.work(ample) == 21)
        for budget in 1...16 {
            #expect(try Solver.solve(recombine, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        for budget in 17..<21 {
            #expect(try Solver.solve(recombine, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(try Solver.solve(recombine, budget: 21) == ample)
        #expect(try Solver.solve(recombine, budget: Solver.maxBudget) == ample)
        // r03-g08-cx-one-harmonic needs 5: an unsolvable verdict needs the whole search too.
        let one: Level = try F.cxOneHarmonic()
        for budget in 1..<5 {
            #expect(try Solver.solve(one, budget: budget) == .undecided(work: budget), "budget \(budget)")
        }
        #expect(Self.kind(try Solver.solve(one, budget: 5)) == "unsolvable")
        // r03-g08-fx-small needs 256.
        let small: Level = try F.fxSmall()
        #expect(try Solver.solve(small, budget: 255) == .undecided(work: 255))
        #expect(try Solver.solve(small, budget: 256) == (try Solver.solve(small)))
    }

    @Test func solvedStartIsTrivial() throws {
        // r03-g08-fx-small from its only solving setting: trivial, 0 turns, unique, the same certificate.
        let small: Level = try F.fxSmall()
        let solution: PrismSetting = Self.board([0, 1, 3], [1, 1])
        let result: PrismSolverResult = try Solver.solve(small, start: solution)
        #expect(Self.kind(result) == "trivial")
        let w: PrismWitness? = Self.witness(result)
        #expect(w?.target == solution)
        #expect(w?.moves.isEmpty == true)
        #expect(w?.moveCount == 0)
        #expect(w?.changedVariables == 0)
        #expect(w?.solutionCount == 1)
        #expect(w?.isUnique == true)
        #expect(w?.certificate?.solutions == [[0, 0, 1, 3]])
        // pp-still: no variable, solved at its only setting: trivial at the root (work 1), no contrast.
        let still: Level = try F.still()
        let stillResult: PrismSolverResult = try Solver.solve(still)
        #expect(Self.kind(stillResult) == "trivial")
        #expect(Self.witness(stillResult)?.moveCount == 0)
        #expect(Self.witness(stillResult)?.work == 1)
        #expect(Self.witness(stillResult)?.contrast == nil)
        // pp-s17-no-contrast: every setting solves, so the start is trivial and no single turn breaks it.
        let everywhere: Level = try Small.small("pp-s17-no-contrast")
        let openResult: PrismSolverResult = try Solver.solve(everywhere)
        #expect(Self.kind(openResult) == "trivial")
        #expect(Self.witness(openResult)?.solutionCount == 128)
        #expect(Self.witness(openResult)?.isUnique == false)
        #expect(Self.witness(openResult)?.contrast == nil)
    }

    // MARK: Refusals (FR-R03G0802-011)

    @Test func refusalsCarryTheReasonCode() throws {
        let small: Level = try F.fxSmall()
        let four: Level = try F.four()
        var levels: [Level] = [small, small, small]
        var starts: [PrismSetting?] = [nil, nil, nil]
        var budgets: [Int] = [0, -1, Solver.maxBudget + 1]
        var errors: [PrismSolverError] = [.budget(0), .budget(-1), .budget(100_000_001)]
        let smallStarts: [PrismSetting] = [
            Self.board([3, 2], [1, 2]),             // two phases for three chambers
            Self.board([3, 2, 3, 0], [1, 2]),       // four phases
            Self.board([3, 2, 3], [1]),             // one harmonic for two packets
            Self.board([], []),                     // nothing
            Self.board([4, 2, 3], [1, 2]),          // phase 4
            Self.board([3, -1, 3], [1, 2]),         // phase −1
            Self.board([3, 2, 3], [2, 2]),          // A's one harmonic moved
            Self.board([3, 2, 3], [1, 4]),          // B outside 1, 2, 3
        ]
        for start in smallStarts {
            levels.append(small)
            starts.append(start)
            budgets.append(100)
            errors.append(.start("board"))
        }
        levels.append(four)
        starts.append(Self.board([2, 1, 1, 2, 3, 0], [2, 1]))      // fixed chamber 1 moved
        budgets.append(100)
        errors.append(.start("board"))
        for index in 0..<errors.count {
            let error: PrismSolverError? = Self.refusal(levels[index], start: starts[index], budget: budgets[index])
            #expect(error == errors[index], "refusal \(index)")
            #expect(error?.reasonCode == "r3-g08.solver", "refusal \(index)")
        }
        // The budget is checked before the start.
        #expect(Self.refusal(small, start: Self.board([3, 2], [1, 2]), budget: 0) == .budget(0))
        #expect(Self.refusal(small, start: Self.board([4, 2, 3], [1, 2]), budget: Solver.maxBudget + 1)
                == .budget(100_000_001))
        // The extreme budgets and board starts are accepted.
        #expect(Self.refusal(small, start: nil, budget: Solver.maxBudget) == nil)
        #expect(Self.refusal(small, start: nil, budget: 1) == nil)
        #expect(Self.refusal(small, start: Self.board([0, 0, 0], [1, 3]), budget: 1) == nil)
        #expect(Self.refusal(four, start: four.startSetting, budget: 100) == nil)
    }

    // MARK: The impossibility flag (research P12)

    @Test func contradictsFlagMarksAWitnessOnACertifiedImpossibleLevel() throws {
        // fx-small's crystal flagged certifiedImpossible (pp-base): the physical search still finds the witness, and
        // the witness says it contradicts the flag, from the start (solved) and from the solution (trivial).
        let flagged: Level = try F.base(certifiedImpossible: true)
        #expect(flagged.certifiedImpossible)
        let solved: PrismSolverResult = try Solver.solve(flagged)
        #expect(Self.kind(solved) == "solved")
        #expect(Self.witness(solved)?.contradictsFlag == true)
        #expect(Self.witness(solved)?.target == Self.board([0, 1, 3], [1, 1]))
        let trivial: PrismSolverResult = try Solver.solve(flagged, start: Self.board([0, 1, 3], [1, 1]))
        #expect(Self.kind(trivial) == "trivial")
        #expect(Self.witness(trivial)?.contradictsFlag == true)
        // The same crystal unflagged, and every unflagged level with a witness, gives false.
        let plain: Level = try F.base()
        #expect(Self.witness(try Solver.solve(plain))?.contradictsFlag == false)
        for level in try Self.allLevels() where !level.certifiedImpossible {
            if let w = Self.witness(try Solver.solve(level)) {
                #expect(w.contradictsFlag == false, "\(level.id)")
            }
        }
        // A flagged level with no solving setting is unsolvable: the flag is honest and nothing contradicts it.
        #expect(Self.kind(try Solver.solve(try F.cxOneHarmonic())) == "unsolvable")
    }
}
