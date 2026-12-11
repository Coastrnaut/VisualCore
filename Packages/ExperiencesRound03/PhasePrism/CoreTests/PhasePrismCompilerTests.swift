// PhasePrismCompilerTests — feature R03-G08-03 T-R03G0803-009 (agent B) (FR-R03G0803-003 … 007, 012;
// SC-R03G0803-001 … 003; clarifications 2 … 4 and the second clarify session; research D2, D3, D4; spec
// §Counterexamples 1 … 3; contracts/curriculum.md). The compiler's pieces on fixed and seeded inputs, never the full
// catalog (the curriculum tests compile that, one band per case):
// - construction: 6 fixed recipes (band 1 one chamber turned up and turned back; band 2 a fixed chamber and a trap;
//   band 3 a harmonic dial and odd arms; band 4 two packets sharing a chamber; band 5 six lanes) give exactly their
//   lanes, layers, chambers with start phases, packets with start harmonics, beads and traps; refusals pass through;
// - generation: per standard band shape, 20 recipes of seeded draws stay inside the shape and obey every
//   twin-exclusion rule (no stacked adjustable chambers, no dark dial, every harmonic dial heard by a fixed odd-arm
//   chamber, no adjustable chamber below the deepest bead or trap), with beads full and traps dark at a target that is
//   a board the judgement solves and a start whose dial steps lie in the shape's moves; the same seed gives the same
//   recipe and state; each rule is also refused on a fixed crystal;
// - repair (research D3): a stacked pair whose competitor (1, 3) differs first on a full facet gains a bead, the same
//   crystal at target (2, 2) gains a trap, and both become unique; spec counterexample 1 gives nil and `ambiguous`;
//   spec counterexample 2 (a dark dial) has 4 times the solutions of the crystal without it;
// - acceptance: the fixed recipes are accepted with their exact turns, changed variables and contrast; targetFails,
//   trivial, ambiguous, outOfBand (a band-4 start one turn from the target), overBudget; every accepted certificate
//   re-checks to 1 and an in-test brute force with the public judgement (at most 4,096 settings) finds exactly the
//   witness target; seeded candidates give only known rejection keys, `duplicate` for a seen key and `untaught` for a
//   band-2 crystal compiled as band 1;
// - geometry key (spec counterexample 3): equal across id and budget, a reordering of chambers, packets and traps and
//   the lane mirror (whose solution count agrees and whose fingerprint differs), different when a bead moves; ideas:
//   the contract's idea-use rules on one level per idea and the introduction bands.
// Every fixed crystal's solution set, turns, contrast and ideas were derived with an independent model of the
// R03-G08-01/02 light rule (couplers at seen phase (h · arm + dial) mod 4, beads full, traps dark, the solver's turn
// order) before they were written here. Explicit types, plain loops, no nested closure literals.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismCompilerTests {
    typealias Compiler = PhasePrismCompiler
    typealias Level = PhasePrismLevel

    /// The fixed seed of the seeded draws.
    static let seed: UInt64 = 0x5230_3347_3038_0300
    /// Recipes checked per band shape.
    static let recipesPerShape: Int = 20
    /// The most seeded draws per band shape.
    static let drawLimit: Int = 400
    /// Seeded candidate attempts in the rejection tests.
    static let candidateAttempts: Int = 40
    /// The largest setting count the brute force enumerates.
    static let bruteCap: Int = 4_096
    /// Every rejection key of the compiler.
    static let keys: Set<String> = ["noCandidate", "invalidLevel", "targetFails", "trivial", "unsolvable", "undecided",
                                    "uncertified", "ambiguous", "outOfBand", "overBudget", "noContrast", "unverified",
                                    "duplicate", "untaught"]

    // MARK: Builders

    /// A chamber on `lane` in `layer` with `arm`, start `phase` and the adjustable flag.
    static func chamber(_ lane: Int, _ layer: Int, arm: Int, phase: Int, adjustable: Bool = true) -> PrismChamber {
        PrismChamber(lane: lane, layer: layer, arm: arm, phase: phase, adjustable: adjustable)
    }

    /// Facets from [layer, lane] rows.
    static func facets(_ rows: [[Int]]) -> [PrismFacet] {
        var result: [PrismFacet] = []
        for row in rows { result.append(PrismFacet(layer: row[0], lane: row[1])) }
        return result
    }

    /// A packet from `source` at start `harmonic` over `allowed` with beads from [layer, lane] rows.
    static func packet(_ source: Int, harmonic: Int, allowed: [Int], beads: [[Int]]) -> PrismPacket {
        PrismPacket(source: source, harmonic: harmonic, allowed: allowed, beads: facets(beads))
    }

    /// A recipe of the given values; idea and note nil.
    static func recipe(lanes: Int, layers: Int, chambers: [PrismChamber], packets: [PrismPacket],
                       traps: [[Int]] = [], phases: [Int], harmonics: [Int], slack: Int = 3) -> PrismRecipe {
        PrismRecipe(lanes: lanes, layers: layers, chambers: chambers, packets: packets, traps: facets(traps),
                    target: PrismSetting(phases: phases, harmonics: harmonics), slack: slack, idea: nil, note: nil)
    }

    /// `recipe` with other chambers and packets (the target kept).
    static func with(_ recipe: PrismRecipe, chambers: [PrismChamber], packets: [PrismPacket]) -> PrismRecipe {
        PrismRecipe(lanes: recipe.lanes, layers: recipe.layers, chambers: chambers, packets: packets,
                    traps: recipe.traps, target: recipe.target, slack: recipe.slack, idea: recipe.idea,
                    note: recipe.note)
    }

    /// `recipe` with another target.
    static func with(_ recipe: PrismRecipe, phases: [Int], harmonics: [Int]) -> PrismRecipe {
        PrismRecipe(lanes: recipe.lanes, layers: recipe.layers, chambers: recipe.chambers, packets: recipe.packets,
                    traps: recipe.traps, target: PrismSetting(phases: phases, harmonics: harmonics),
                    slack: recipe.slack, idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with another slack.
    static func with(_ recipe: PrismRecipe, slack: Int) -> PrismRecipe {
        PrismRecipe(lanes: recipe.lanes, layers: recipe.layers, chambers: recipe.chambers, packets: recipe.packets,
                    traps: recipe.traps, target: recipe.target, slack: slack, idea: recipe.idea, note: recipe.note)
    }

    /// Turns from [kind (0 chamber, 1 harmonic), index, direction] rows.
    static func moves(_ rows: [[Int]]) -> [PrismMove] {
        var result: [PrismMove] = []
        for row in rows {
            let variable: PrismVariable = row[0] == 0 ? .chamber(row[1]) : .harmonic(packet: row[1])
            result.append(PrismMove(variable: variable, direction: row[2]))
        }
        return result
    }

    // MARK: Fixed recipes (every value from the independent model)

    /// Band 1: 2 lanes, 2 layers, one adjustable chamber (arm 0) from `start` to the target 2; one packet from lane 0
    /// with a bead on lane 1 of layer 1. Only phase 2 solves (4 settings).
    static func one(start: Int = 1) -> PrismRecipe {
        recipe(lanes: 2, layers: 2, chambers: [chamber(0, 1, arm: 0, phase: start)],
               packets: [packet(0, harmonic: 1, allowed: [1], beads: [[1, 1]])], phases: [2], harmonics: [1],
               slack: 4)
    }

    /// Band 2: 3 lanes, 3 layers; adjustable chambers on lane 1 in layers 1 and 3 and a fixed chamber on lane 0 in
    /// layer 2 (all arm 0); one packet from lane 1 with beads (2, 1) and (3, 1); a trap at (1, 2). Target phases
    /// (0, 0, 0) from (1, 0, 2); unique of 16.
    static func trapFixed() -> PrismRecipe {
        recipe(lanes: 3, layers: 3,
               chambers: [chamber(1, 1, arm: 0, phase: 1), chamber(0, 2, arm: 0, phase: 0, adjustable: false),
                          chamber(1, 3, arm: 0, phase: 2)],
               packets: [packet(1, harmonic: 1, allowed: [1], beads: [[2, 1], [3, 1]])], traps: [[1, 2]],
               phases: [0, 0, 0], harmonics: [1])
    }

    /// Band 3: 3 lanes, 4 layers; adjustable chambers on lane 1 in layers 1 (arm 1) and 2 (arm 0), a fixed chamber
    /// on lane 1 in layer 4 (arm 3, phase 2); a packet from lane 2 with harmonic dial 1, 2 and beads (3, 2), (4, 2);
    /// a trap at (1, 1). Target phases (2, 0, 2) and harmonic 2 from (0, 1, 2) and 1; unique of 32.
    static func harmonic() -> PrismRecipe {
        recipe(lanes: 3, layers: 4,
               chambers: [chamber(1, 1, arm: 1, phase: 0), chamber(1, 2, arm: 0, phase: 1),
                          chamber(1, 4, arm: 3, phase: 2, adjustable: false)],
               packets: [packet(2, harmonic: 1, allowed: [1, 2], beads: [[3, 2], [4, 2]])], traps: [[1, 1]],
               phases: [2, 0, 2], harmonics: [2])
    }

    /// Band 4: 4 lanes, 5 layers; adjustable chambers (lane 0, layer 1, arm 3), (1, 3, 0), (0, 5, 2) and a fixed
    /// chamber (0, 2, arm 2, phase 3); packet A from lane 0 at harmonic 1, beads (3, 1), (4, 1); packet B from lane 1
    /// at harmonic 2, beads (1, 1), (5, 1); traps (4, 2), (4, 3). Target phases (2, 3, 0, 1); unique of 64. The
    /// chamber of layer 1 receives both packets.
    static func twoPackets(start: [Int] = [0, 3, 1, 3]) -> PrismRecipe {
        recipe(lanes: 4, layers: 5,
               chambers: [chamber(0, 1, arm: 3, phase: start[0]),
                          chamber(0, 2, arm: 2, phase: start[1], adjustable: false),
                          chamber(1, 3, arm: 0, phase: start[2]), chamber(0, 5, arm: 2, phase: start[3])],
               packets: [packet(0, harmonic: 1, allowed: [1], beads: [[3, 1], [4, 1]]),
                         packet(1, harmonic: 2, allowed: [2], beads: [[1, 1], [5, 1]])],
               traps: [[4, 2], [4, 3]], phases: [2, 3, 0, 1], harmonics: [1, 2], slack: 2)
    }

    /// Band 5: 6 lanes, 6 layers; adjustable chambers (1, 1, arm 0), (2, 2, 2), (1, 3, 1), (2, 5, 1) and a fixed
    /// chamber (1, 4, arm 2, phase 3); packet A from lane 3 (harmonic 1, beads (5, 1), (6, 1)), packet B from lane 1
    /// with harmonic dial 1, 3 (beads (1, 1), (6, 2)); traps (2, 5), (3, 3), (6, 4). Target phases (0, 0, 0, 3, 3)
    /// and harmonics (1, 1) from (2, 1, 0, 3, 2) and (1, 3); unique of 512.
    static func wide() -> PrismRecipe {
        recipe(lanes: 6, layers: 6,
               chambers: [chamber(1, 1, arm: 0, phase: 2), chamber(2, 2, arm: 2, phase: 1),
                          chamber(1, 3, arm: 1, phase: 0), chamber(1, 4, arm: 2, phase: 3, adjustable: false),
                          chamber(2, 5, arm: 1, phase: 2)],
               packets: [packet(3, harmonic: 1, allowed: [1], beads: [[5, 1], [6, 1]]),
                         packet(1, harmonic: 3, allowed: [1, 3], beads: [[1, 1], [6, 2]])],
               traps: [[2, 5], [3, 3], [6, 4]], phases: [0, 0, 0, 3, 3], harmonics: [1, 1], slack: 2)
    }

    /// Two adjustable chambers (arm 0) stacked on lanes 0, 1 in layers 1 and 2 with a bead at (2, 0) and the target
    /// `phases`: the 4 settings with phase sum 0 (mod 4) solve.
    static func stackedPair(phases: [Int]) -> PrismRecipe {
        recipe(lanes: 2, layers: 2, chambers: [chamber(0, 1, arm: 0, phase: 1), chamber(0, 2, arm: 0, phase: 1)],
               packets: [packet(0, harmonic: 1, allowed: [1], beads: [[2, 0]])], phases: phases, harmonics: [1])
    }

    /// Spec counterexample 1: adjustable chambers in layers 1 (arm 2) and 2 (arm 0) on lanes 0, 1, a packet from lane
    /// 0 with harmonics 1, 3 and a bead at (2, 0); target phases (1, 1), harmonic 1. 8 settings solve.
    static func stacked() -> PrismRecipe {
        recipe(lanes: 2, layers: 2, chambers: [chamber(0, 1, arm: 2, phase: 0), chamber(0, 2, arm: 0, phase: 0)],
               packets: [packet(0, harmonic: 1, allowed: [1, 3], beads: [[2, 0]])], phases: [1, 1], harmonics: [1])
    }

    /// 4 lanes, 1 layer: an adjustable chamber on lanes 0, 1 (target 2) with a bead at (1, 1) and, when `dark`, a
    /// second adjustable chamber on lanes 2, 3 that receives no light (spec counterexample 2).
    static func darkDial(_ dark: Bool) -> PrismRecipe {
        var chambers: [PrismChamber] = [chamber(0, 1, arm: 0, phase: 1)]
        var phases: [Int] = [2]
        if dark {
            chambers.append(chamber(2, 1, arm: 0, phase: 0))
            phases.append(0)
        }
        return recipe(lanes: 4, layers: 1, chambers: chambers,
                      packets: [packet(0, harmonic: 1, allowed: [1], beads: [[1, 1]])], phases: phases,
                      harmonics: [1])
    }

    /// A fixed recipe with its witness turns, changed variables, contrast and ideas.
    struct Fixture {
        let name: String
        let recipe: PrismRecipe
        let moves: [PrismMove]
        let changed: Int
        let contrast: PrismContrast
        let ideas: Set<PrismIdea>
    }

    /// The contrast of turn row `row` with a beadDim judgement.
    static func dim(_ row: [Int], packet: Int, layer: Int, lane: Int, numerator: Int,
                    denominator: Int) -> PrismContrast {
        PrismContrast(move: moves([row])[0], reason: .beadDim(packet: packet, layer: layer, lane: lane,
                                                              numerator: numerator, denominator: denominator))
    }

    static func fixtures() -> [Fixture] {
        var result: [Fixture] = []
        let firstDim: PrismContrast = dim([0, 0, 1], packet: 0, layer: 1, lane: 1, numerator: 2, denominator: 4)
        result.append(Fixture(name: "one", recipe: one(), moves: moves([[0, 0, 1]]), changed: 1, contrast: firstDim,
                              ideas: [.beads]))
        result.append(Fixture(name: "turnBack", recipe: one(start: 3), moves: moves([[0, 0, -1]]), changed: 1,
                              contrast: firstDim, ideas: [.beads, .turnBack]))
        result.append(Fixture(name: "trapFixed", recipe: trapFixed(),
                              moves: moves([[0, 0, -1], [0, 2, 1], [0, 2, 1]]), changed: 2,
                              contrast: dim([0, 0, 1], packet: 0, layer: 2, lane: 1, numerator: 8, denominator: 16),
                              ideas: [.beads, .turnBack, .trap, .fixedChamber]))
        result.append(Fixture(name: "harmonic", recipe: harmonic(),
                              moves: moves([[1, 0, 1], [0, 0, 1], [0, 0, 1], [0, 1, -1]]), changed: 3,
                              contrast: dim([1, 0, 1], packet: 0, layer: 3, lane: 2, numerator: 32, denominator: 64),
                              ideas: [.beads, .turnBack, .trap, .fixedChamber, .harmonicDial, .arm]))
        result.append(Fixture(name: "twoPackets", recipe: twoPackets(),
                              moves: moves([[0, 0, 1], [0, 0, 1], [0, 2, -1], [0, 3, 1], [0, 3, 1]]), changed: 3,
                              contrast: dim([0, 0, 1], packet: 0, layer: 3, lane: 1, numerator: 32, denominator: 64),
                              ideas: [.beads, .turnBack, .trap, .fixedChamber, .arm, .twoPackets, .sharedChamber]))
        result.append(Fixture(name: "wide", recipe: wide(),
                              moves: moves([[1, 1, 1], [0, 0, 1], [0, 0, 1], [0, 1, -1], [0, 4, 1]]), changed: 4,
                              contrast: dim([1, 1, 1], packet: 1, layer: 6, lane: 2, numerator: 0,
                                            denominator: 4_096),
                              ideas: [.beads, .turnBack, .trap, .fixedChamber, .harmonicDial, .arm, .twoPackets,
                                      .sharedChamber, .wideCrystal]))
        return result
    }

    // MARK: Helpers

    /// The level of `recipe` with id "pp-test" and `budget`, or nil (recorded as an issue).
    static func build(_ recipe: PrismRecipe, budget: Int = 60) -> Level? {
        do {
            return try Compiler.level(from: recipe, id: "pp-test", budget: budget)
        } catch {
            Issue.record("recipe refused: \(error)")
            return nil
        }
    }

    /// "accepted" or the rejection key of `recipe` at budget 60 with `moves` and its slack (or `target`).
    static func outcome(_ recipe: PrismRecipe, target: PrismSetting? = nil,
                        moves: ClosedRange<Int> = 1...60) -> String {
        guard let level = build(recipe) else { return "refused" }
        switch Compiler.accept(level, target: target ?? recipe.target, moves: moves, slack: recipe.slack) {
        case .success: return "accepted"
        case .failure(let rejection): return rejection.reason
        }
    }

    /// The solution count the solver reports for `recipe` (0 when it is not solved or trivial).
    static func solutionCount(_ recipe: PrismRecipe) -> Int {
        guard let level = build(recipe) else { return 0 }
        do {
            switch try PhasePrismSolver.solve(level, start: nil, budget: Compiler.workBudget) {
            case .solved(let witness), .trivial(let witness): return witness.solutionCount
            case .unsolvable, .undecided: return 0
            }
        } catch {
            Issue.record("solve refused: \(error)")
            return 0
        }
    }

    /// The solver's witness of `recipe` (nil when it is not solved).
    static func solvedWitness(_ recipe: PrismRecipe) -> PrismWitness? {
        guard let level = build(recipe) else { return nil }
        do {
            if case .solved(let witness) = try PhasePrismSolver.solve(level, start: nil, budget: Compiler.workBudget) {
                return witness
            }
        } catch {
            Issue.record("solve refused: \(error)")
        }
        return nil
    }

    /// Every setting of `level` (odometer order over the variables' domains, the last variable fastest) that the
    /// public judgement solves, as domain-index vectors; nil above ``bruteCap`` settings.
    static func bruteSolutions(_ level: Level) -> [[Int]]? {
        let variables: [PrismVariable] = PhasePrismCrystal.variables(level)
        var sizes: [Int] = []
        var total: Int = 1
        for variable in variables {
            let size: Int = PhasePrismCrystal.domain(level, variable).count
            sizes.append(size)
            total *= size
            if total > bruteCap { return nil }
        }
        var values: [Int] = Array(repeating: 0, count: variables.count)
        var result: [[Int]] = []
        for _ in 0..<total {
            if let setting = PhasePrismCrystal.setting(level, values: values),
               PhasePrismCrystal.judge(level, setting) == .solved {
                result.append(values)
            }
            var position: Int = variables.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < sizes[position] { break }
                values[position] = 0
                position -= 1
            }
        }
        return result
    }

    /// An accepted witness: unique, its turn count the dial steps, it replays, its contrast fails the judgement with
    /// the reported reason, its certificate re-checks to 1 and the brute force (when small enough) finds exactly its
    /// target.
    static func confirmAccepted(_ level: Level, witness: PrismWitness) {
        #expect(witness.solutionCount == 1)
        #expect(PhasePrismCrystal.dialSteps(level, from: level.startSetting, to: witness.target) == witness.moveCount)
        #expect(PhasePrismReplay.verify(level, witness: witness))
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        if let contrast = witness.contrast {
            if let moved = puzzle.apply(contrast.move, to: witness.target) {
                #expect(PhasePrismCrystal.physicalJudge(level, moved) == contrast.reason)
            } else {
                Issue.record("contrast move refused")
            }
        } else {
            Issue.record("accepted without a contrast")
        }
        if let certificate = witness.certificate {
            do {
                #expect(try PhasePrismReplay.verifyCertificate(level, certificate) == 1)
            } catch {
                Issue.record("certificate refused: \(error)")
            }
        } else {
            Issue.record("accepted without a certificate")
        }
        if let solutions = bruteSolutions(level) {
            #expect(solutions.count == 1)
            if solutions.count == 1 {
                #expect(PhasePrismCrystal.setting(level, values: solutions[0]) == witness.target)
            }
        }
    }

    /// Whether `chamber` receives light from packet `packet` of `level` at `setting` (an independent restatement:
    /// layer 1 from the source lane, deeper from a nonzero numerator above one of its lanes).
    static func lit(_ level: Level, _ setting: PrismSetting, chamber: PrismChamber, packet: Int) -> Bool {
        if chamber.layer == 1 {
            let source: Int = level.packets[packet].source
            return source == chamber.lane || source == chamber.lane + 1
        }
        let readout: OpticsReadout = PhasePrismCrystal.readout(level, setting, packet: packet)
        return readout.numerator(layer: chamber.layer - 1, lane: chamber.lane) > 0
            || readout.numerator(layer: chamber.layer - 1, lane: chamber.lane + 1) > 0
    }

    // MARK: Construction

    @Test func recipesBuildExactLevels() throws {
        for fixture in Self.fixtures() {
            let recipe: PrismRecipe = fixture.recipe
            let level: Level = try Compiler.level(from: recipe, id: "pp-test", budget: 17)
            #expect(level.id == "pp-test", "\(fixture.name)")
            #expect(level.budget == 17, "\(fixture.name)")
            #expect(level.lanes == recipe.lanes && level.layers == recipe.layers, "\(fixture.name)")
            #expect(level.chambers == recipe.chambers, "\(fixture.name)")
            #expect(level.packets == recipe.packets, "\(fixture.name)")
            #expect(level.traps == recipe.traps, "\(fixture.name)")
            #expect(!level.certifiedImpossible, "\(fixture.name)")
            var phases: [Int] = []
            for chamber in recipe.chambers { phases.append(chamber.phase) }
            var harmonics: [Int] = []
            for packet in recipe.packets { harmonics.append(packet.harmonic) }
            #expect(level.startSetting == PrismSetting(phases: phases, harmonics: harmonics), "\(fixture.name)")
        }
    }

    @Test func levelRefusalsPassThrough() {
        let narrow: PrismRecipe = PrismRecipe(lanes: 1, layers: 2, chambers: Self.one().chambers,
                                              packets: Self.one().packets, traps: [], target: Self.one().target,
                                              slack: 4, idea: nil, note: nil)
        do {
            _ = try Compiler.level(from: narrow, id: "pp-test", budget: 60)
            Issue.record("one lane accepted")
        } catch {
            #expect(error.reasonCode == "r3-g08.lanes")
        }
        do {
            _ = try Compiler.level(from: Self.one(), id: "PP", budget: 60)
            Issue.record("bad id accepted")
        } catch {
            #expect(error.reasonCode == "r3-g08.id")
        }
        do {
            _ = try Compiler.level(from: Self.one(), id: "pp-test", budget: 61)
            Issue.record("budget 61 accepted")
        } catch {
            #expect(error.reasonCode == "r3-g08.budget")
        }
    }

    // MARK: Generation

    /// Checks one generated recipe against `shape` and every rule of research D2.
    static func confirmGenerated(_ recipe: PrismRecipe, shape: PrismBandShape, band: Int) {
        guard let level = build(recipe) else { return }
        let target: PrismSetting = recipe.target
        #expect(shape.lanes.contains(level.lanes) && shape.layers.contains(level.layers), "band \(band)")
        #expect(shape.packets.contains(level.packets.count), "band \(band)")
        var dials: Int = 0
        for packet in level.packets {
            if packet.isAdjustable {
                dials += 1
                #expect(shape.dialSize.contains(packet.allowed.count), "band \(band)")
            } else {
                #expect(packet.allowed.count == 1, "band \(band)")
            }
            #expect(shape.beads.contains(packet.beads.count), "band \(band)")
        }
        #expect(shape.dials.contains(dials), "band \(band)")
        var adjustable: Int = 0
        for chamber in level.chambers {
            if chamber.adjustable { adjustable += 1 }
            #expect(chamber.arm >= 0 && chamber.arm <= shape.maxArm, "band \(band)")
        }
        #expect(shape.adjustable.contains(adjustable), "band \(band)")
        #expect(shape.fixed.contains(level.chambers.count - adjustable), "band \(band)")
        #expect(shape.traps.contains(level.traps.count), "band \(band)")
        #expect(recipe.slack == shape.slack && recipe.idea == nil && recipe.note == nil, "band \(band)")
        // Target and start.
        let puzzle: PhasePrismPuzzle = PhasePrismPuzzle(level: level)
        #expect(puzzle.isBoard(target), "band \(band)")
        #expect(PhasePrismCrystal.judge(level, target) == .solved, "band \(band)")
        #expect(PhasePrismCrystal.judge(level, level.startSetting) != .solved, "band \(band)")
        if let steps = PhasePrismCrystal.dialSteps(level, from: level.startSetting, to: target) {
            #expect(shape.moves.contains(steps), "band \(band) steps \(steps)")
        } else {
            Issue.record("band \(band): no dial steps to the target")
        }
        // Beads full for their packet, traps dark for every packet.
        for index in 0..<level.packets.count {
            let readout: OpticsReadout = PhasePrismCrystal.readout(level, target, packet: index)
            for bead in level.packets[index].beads {
                #expect(readout.numerator(layer: bead.layer, lane: bead.lane) == readout.denominator(layer: bead.layer))
            }
            for trap in level.traps { #expect(readout.numerator(layer: trap.layer, lane: trap.lane) == 0) }
        }
        // Twin exclusion, restated independently of the compiler's helpers.
        var deepest: Int = 0
        for packet in level.packets { for bead in packet.beads { deepest = max(deepest, bead.layer) } }
        for trap in level.traps { deepest = max(deepest, trap.layer) }
        for first in level.chambers where first.adjustable {
            #expect(first.layer <= deepest, "band \(band): an adjustable chamber below every judged facet")
            var heard: Bool = false
            for packet in 0..<level.packets.count where lit(level, target, chamber: first, packet: packet) {
                heard = true
            }
            #expect(heard, "band \(band): a dark dial")
            for second in level.chambers where second.adjustable {
                #expect(!(second.lane == first.lane && second.layer == first.layer + 1), "band \(band): stacked")
            }
        }
        for packet in 0..<level.packets.count where level.packets[packet].isAdjustable {
            var heard: Bool = false
            for chamber in level.chambers where !chamber.adjustable && chamber.arm % 2 == 1 {
                if lit(level, target, chamber: chamber, packet: packet) { heard = true }
            }
            #expect(heard, "band \(band): a harmonic dial no fixed odd arm hears")
        }
        #expect(Compiler.twinRule(level, target: target) == nil, "band \(band)")
    }

    /// The first ``recipesPerShape`` recipes of seeded draws for band `band` of the standard manifest.
    static func confirmShape(band: Int) {
        let shape: PrismBandShape = PrismCurriculumManifest.standard.shapes[band]
        var found: Int = 0
        var draw: Int = 0
        while found < recipesPerShape && draw < drawLimit {
            let drawSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(band * drawLimit + draw))
            draw += 1
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            guard let recipe = Compiler.generate(shape, random: &random) else { continue }
            found += 1
            confirmGenerated(recipe, shape: shape, band: band)
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            let repeated: PrismRecipe? = Compiler.generate(shape, random: &again)
            #expect(repeated == recipe, "band \(band): the same seed gives another recipe")
            #expect(again == random, "band \(band): the same seed leaves another state")
        }
        #expect(found == recipesPerShape, "band \(band): \(found) recipes in \(draw) draws")
    }

    @Test func generationBand1() { Self.confirmShape(band: 0) }

    @Test func generationBand2() { Self.confirmShape(band: 1) }

    @Test func generationBand3() { Self.confirmShape(band: 2) }

    @Test func generationBand4() { Self.confirmShape(band: 3) }

    @Test func generationBand5() { Self.confirmShape(band: 4) }

    @Test func generationRefusesAShapeOutsideTheLevelRanges() {
        let base: PrismBandShape = PrismCurriculumManifest.standard.shapes[0]
        let shape: PrismBandShape = PrismBandShape(
            name: base.name, lanes: 1...3, layers: base.layers, packets: base.packets, dials: base.dials,
            dialSize: base.dialSize, adjustable: base.adjustable, fixed: base.fixed, maxArm: base.maxArm,
            beads: base.beads, traps: base.traps, moves: base.moves, slack: base.slack, attempts: base.attempts)
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let before: SeededRandom = random
        #expect(Compiler.generate(shape, random: &random) == nil)
        #expect(random == before)
    }

    /// The first twin-exclusion rule `recipe` breaks at its target (nil when none; "refused" for a refused level).
    static func rule(_ recipe: PrismRecipe) -> String? {
        guard let level = build(recipe) else { return "refused" }
        return Compiler.twinRule(level, target: recipe.target)
    }

    @Test func twinExclusionRulesOnFixedCrystals() {
        // Stacked (spec counterexample 1).
        #expect(Self.rule(Self.stacked()) == "stacked")
        // A dark dial (spec counterexample 2) and the crystal without it.
        #expect(Self.rule(Self.darkDial(true)) == "dark")
        #expect(Self.rule(Self.darkDial(false)) == nil)
        // A harmonic dial behind an even fixed arm, then behind an odd one.
        for arm in [2, 1] {
            let fixedChamber: PrismChamber = Self.chamber(0, 2, arm: arm, phase: 0, adjustable: false)
            let recipe: PrismRecipe = Self.recipe(
                lanes: 2, layers: 2, chambers: [Self.chamber(0, 1, arm: 0, phase: 1), fixedChamber],
                packets: [Self.packet(0, harmonic: 1, allowed: [1, 2], beads: [[2, 1]])], phases: [0, 0],
                harmonics: [1])
            let expected: String? = arm == 2 ? "harmonic" : nil
            #expect(Self.rule(recipe) == expected, "arm \(arm)")
        }
        // An adjustable chamber below the only bead.
        let deep: PrismRecipe = Self.recipe(lanes: 2, layers: 2, chambers: [Self.chamber(0, 2, arm: 0, phase: 1)],
                                            packets: [Self.packet(0, harmonic: 1, allowed: [1], beads: [[1, 0]])],
                                            phases: [0], harmonics: [1])
        #expect(Self.rule(deep) == "unjudged")
        // A crystal that keeps every rule.
        #expect(Self.rule(Self.trapFixed()) == nil)
    }

    // MARK: Repair

    @Test func repairAddsABead() throws {
        let recipe: PrismRecipe = Self.stackedPair(phases: [0, 0])
        #expect(Self.solutionCount(recipe) == 4)
        let witness: PrismWitness = try #require(Self.solvedWitness(recipe))
        let level: Level = try Compiler.level(from: recipe, id: "pp-test", budget: 60)
        let certificate: ProductRefutation = try #require(witness.certificate)
        #expect(certificate.solutions == [[0, 0], [1, 3], [2, 2], [3, 1]])
        let goal: [Int] = try #require(Compiler.domainVector(level, recipe.target))
        let rival: PrismSetting = try #require(Compiler.competitor(level, goal: goal, solutions: certificate.solutions))
        #expect(rival == PrismSetting(phases: [1, 3], harmonics: [1]))
        let fixed: PrismRecipe = try #require(Compiler.repair(recipe, competitor: rival))
        #expect(fixed.packets[0].beads == Self.facets([[1, 0], [2, 0]]))
        #expect(fixed.traps.isEmpty)
        #expect(fixed.target == recipe.target && fixed.chambers == recipe.chambers && fixed.slack == recipe.slack)
        #expect(Self.solutionCount(fixed) == 1)
        switch Compiler.repaired(recipe) {
        case .success(let found): #expect(found == fixed)
        case .failure(let rejection): Issue.record("repair rejected: \(rejection.reason)")
        }
    }

    @Test func repairAddsATrap() throws {
        let recipe: PrismRecipe = Self.stackedPair(phases: [2, 2])
        #expect(Self.solutionCount(recipe) == 4)
        let rival: PrismSetting = PrismSetting(phases: [0, 0], harmonics: [1])
        let fixed: PrismRecipe = try #require(Compiler.repair(recipe, competitor: rival))
        #expect(fixed.traps == Self.facets([[1, 0]]))
        #expect(fixed.packets == recipe.packets)
        #expect(Self.solutionCount(fixed) == 1)
        switch Compiler.repaired(recipe) {
        case .success(let found): #expect(found == fixed)
        case .failure(let rejection): Issue.record("repair rejected: \(rejection.reason)")
        }
        #expect(Self.outcome(fixed) == "accepted")
    }

    @Test func repairFindsNoFacetForStackedChambers() {
        let recipe: PrismRecipe = Self.stacked()
        #expect(Self.solutionCount(recipe) == 8)
        // (1, 1) and (3, 3) light every facet alike, and so do harmonics 1 and 3 behind arms 2 and 0.
        #expect(Compiler.repair(recipe, competitor: PrismSetting(phases: [3, 3], harmonics: [1])) == nil)
        #expect(Compiler.repair(recipe, competitor: PrismSetting(phases: [1, 1], harmonics: [3])) == nil)
        // The first competitor in odometer order, (0, 2) at harmonic 1, differs only on split facets.
        #expect(Compiler.repair(recipe, competitor: PrismSetting(phases: [0, 2], harmonics: [1])) == nil)
        #expect(Compiler.repair(recipe, competitor: recipe.target) == nil)
        switch Compiler.repaired(recipe) {
        case .success: Issue.record("stacked chambers repaired")
        case .failure(let rejection): #expect(rejection.reason == "ambiguous")
        }
        #expect(Self.outcome(recipe) == "ambiguous")
    }

    @Test func darkDialMultipliesSolutions() {
        let plain: Int = Self.solutionCount(Self.darkDial(false))
        let dark: Int = Self.solutionCount(Self.darkDial(true))
        #expect(plain == 1)
        #expect(dark == 4 * plain)
        switch Compiler.repaired(Self.darkDial(true)) {
        case .success: Issue.record("a dark dial repaired")
        case .failure(let rejection): #expect(rejection.reason == "ambiguous")
        }
    }

    // MARK: Acceptance

    @Test func fixturesAreAcceptedExactly() throws {
        for fixture in Self.fixtures() {
            let level: Level = try Compiler.level(from: fixture.recipe, id: "pp-test", budget: 60)
            switch Compiler.accept(level, target: fixture.recipe.target, moves: 1...60, slack: fixture.recipe.slack) {
            case .success(let witness):
                #expect(witness.target == fixture.recipe.target, "\(fixture.name)")
                #expect(witness.moves == fixture.moves, "\(fixture.name)")
                #expect(witness.changedVariables == fixture.changed, "\(fixture.name)")
                #expect(witness.contrast == fixture.contrast, "\(fixture.name)")
                Self.confirmAccepted(level, witness: witness)
            case .failure(let rejection):
                Issue.record("\(fixture.name) rejected: \(rejection.reason)")
            }
        }
    }

    @Test func acceptanceRejectsWithEachReason() {
        // targetFails: a target the judgement fails, and one that is not a board.
        #expect(Self.outcome(Self.one(), target: PrismSetting(phases: [1], harmonics: [1])) == "targetFails")
        #expect(Self.outcome(Self.one(), target: PrismSetting(phases: [2, 0], harmonics: [1])) == "targetFails")
        // trivial: the start already solves.
        #expect(Self.outcome(Self.one(start: 2)) == "trivial")
        // ambiguous: spec counterexample 1 without repair.
        #expect(Self.outcome(Self.stacked()) == "ambiguous")
        // outOfBand: a band-4 start one turn from the target.
        let band4: PrismBandShape = PrismCurriculumManifest.standard.shapes[3]
        let near: PrismRecipe = Self.with(Self.twoPackets(start: [3, 3, 0, 1]), slack: band4.slack)
        #expect(Self.outcome(near, moves: band4.moves) == "outOfBand")
        #expect(Self.outcome(near) == "accepted")
        // overBudget: one turn and slack 60.
        #expect(Self.outcome(Self.with(Self.one(), slack: 60)) == "overBudget")
        #expect(Self.outcome(Self.with(Self.one(), slack: 59)) == "accepted")
    }

    @Test func seededCandidatesGiveKnownKeysDuplicatesAndUntaught() {
        let shapes: [PrismBandShape] = PrismCurriculumManifest.standard.shapes
        var accepted: CurriculumCandidate<Compiler.Accepted>? = nil
        var acceptedSeed: UInt64 = 0
        for attempt in 0..<Self.candidateAttempts {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(10_000 + attempt))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            switch Compiler.candidate(shapes[0], band: 0, random: &random, seen: []) {
            case .success(let found):
                if accepted == nil {
                    accepted = found
                    acceptedSeed = drawSeed
                }
                #expect(found.order == found.value.witness.moveCount)
                #expect(shapes[0].moves.contains(found.order))
                if let level = Self.build(found.value.recipe) {
                    Self.confirmAccepted(level, witness: found.value.witness)
                    #expect(found.key == Compiler.geometryKey(level))
                }
            case .failure(let rejection):
                #expect(Self.keys.contains(rejection.reason), "unknown key \(rejection.reason)")
            }
        }
        guard let first = accepted else {
            Issue.record("no band-1 candidate accepted in \(Self.candidateAttempts) attempts")
            return
        }
        for known in [first.key, first.fingerprint] {
            var random: SeededRandom = SeededRandom(seed: acceptedSeed)
            switch Compiler.candidate(shapes[0], band: 0, random: &random, seen: [known]) {
            case .success: Issue.record("a seen key accepted")
            case .failure(let rejection): #expect(rejection.reason == "duplicate")
            }
        }
        // Band-2 crystals always hold a trap, an idea band 1 has not introduced.
        var untaught: Int = 0
        for attempt in 0..<Self.candidateAttempts {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(20_000 + attempt))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            switch Compiler.candidate(shapes[1], band: 0, random: &random, seen: []) {
            case .success: Issue.record("a trap accepted in band 1")
            case .failure(let rejection):
                #expect(Self.keys.contains(rejection.reason), "unknown key \(rejection.reason)")
                if rejection.reason == "untaught" { untaught += 1 }
            }
        }
        #expect(untaught >= 1)
    }

    // MARK: Geometry key

    @Test func geometryKeyIgnoresIdBudgetAndOrder() throws {
        let recipe: PrismRecipe = Self.twoPackets()
        let level: Level = try Compiler.level(from: recipe, id: "pp-a", budget: 60)
        let other: Level = try Compiler.level(from: recipe, id: "pp-b", budget: 9)
        #expect(Compiler.geometryKey(level) == Compiler.geometryKey(other))
        #expect(Compiler.geometryKey(level).count == 64)
        let reordered: Level = try PhasePrismLevel(
            id: "pp-c", lanes: level.lanes, layers: level.layers, chambers: Array(level.chambers.reversed()),
            packets: Array(level.packets.reversed()), traps: Array(level.traps.reversed()), budget: 60)
        #expect(reordered.fingerprint != level.fingerprint)
        #expect(Compiler.geometryKey(reordered) == Compiler.geometryKey(level))
    }

    /// The lane mirror of `recipe`: lane l → lanes − 1 − l, a chamber on l → lanes − 2 − l.
    static func mirrored(_ recipe: PrismRecipe) -> PrismRecipe {
        let lanes: Int = recipe.lanes
        var chambers: [PrismChamber] = []
        for chamber in recipe.chambers {
            chambers.append(PrismChamber(lane: lanes - 2 - chamber.lane, layer: chamber.layer, arm: chamber.arm,
                                         phase: chamber.phase, adjustable: chamber.adjustable))
        }
        var packets: [PrismPacket] = []
        for packet in recipe.packets {
            var beads: [PrismFacet] = []
            for bead in packet.beads { beads.append(PrismFacet(layer: bead.layer, lane: lanes - 1 - bead.lane)) }
            packets.append(PrismPacket(source: lanes - 1 - packet.source, harmonic: packet.harmonic,
                                       allowed: packet.allowed, beads: beads))
        }
        var traps: [PrismFacet] = []
        for trap in recipe.traps { traps.append(PrismFacet(layer: trap.layer, lane: lanes - 1 - trap.lane)) }
        traps.sort(by: Compiler.facetOrder)
        return PrismRecipe(lanes: lanes, layers: recipe.layers, chambers: chambers, packets: packets, traps: traps,
                           target: recipe.target, slack: recipe.slack, idea: nil, note: nil)
    }

    @Test func geometryKeyCoversTheLaneMirror() throws {
        for fixture in Self.fixtures() {
            let mirror: PrismRecipe = Self.mirrored(fixture.recipe)
            let level: Level = try Compiler.level(from: fixture.recipe, id: "pp-test", budget: 60)
            let twin: Level = try Compiler.level(from: mirror, id: "pp-test", budget: 60)
            #expect(Compiler.geometryKey(twin) == Compiler.geometryKey(level), "\(fixture.name)")
            #expect(Self.solutionCount(mirror) == Self.solutionCount(fixture.recipe), "\(fixture.name)")
            #expect(twin.fingerprint != level.fingerprint, "\(fixture.name)")
        }
        // Spec counterexample 3 on the band-4 crystal: a new fingerprint, the same puzzle.
        let mirror: PrismRecipe = Self.mirrored(Self.twoPackets())
        #expect(Self.outcome(mirror) == "accepted")
    }

    @Test func geometryKeyChangesWhenABeadMoves() throws {
        let recipe: PrismRecipe = Self.trapFixed()
        let level: Level = try Compiler.level(from: recipe, id: "pp-test", budget: 60)
        let moved: PrismRecipe = Self.with(recipe, chambers: recipe.chambers,
                                           packets: [Self.packet(1, harmonic: 1, allowed: [1],
                                                                 beads: [[2, 1], [3, 0]])])
        let other: Level = try Compiler.level(from: moved, id: "pp-test", budget: 60)
        #expect(Compiler.geometryKey(other) != Compiler.geometryKey(level))
        var turned: [PrismChamber] = recipe.chambers
        turned[0] = Self.chamber(1, 1, arm: 0, phase: 3)
        let started: Level = try Compiler.level(from: Self.with(recipe, chambers: turned, packets: recipe.packets),
                                                id: "pp-test", budget: 60)
        #expect(Compiler.geometryKey(started) != Compiler.geometryKey(level))
    }

    // MARK: Ideas

    @Test func ideasFollowTheUseRules() throws {
        for fixture in Self.fixtures() {
            let level: Level = try Compiler.level(from: fixture.recipe, id: "pp-test", budget: 60)
            switch Compiler.accept(level, target: fixture.recipe.target, moves: 1...60, slack: fixture.recipe.slack) {
            case .success(let witness):
                let ideas: Set<PrismIdea> = Compiler.ideas(level, witness: witness)
                #expect(ideas == fixture.ideas, "\(fixture.name)")
                #expect(!ideas.contains(.practice), "\(fixture.name)")
            case .failure(let rejection):
                Issue.record("\(fixture.name) rejected: \(rejection.reason)")
            }
        }
        // Wide by layers alone and by three packets alone.
        let deep: PrismRecipe = Self.recipe(lanes: 2, layers: 7, chambers: [Self.chamber(0, 1, arm: 0, phase: 1)],
                                            packets: [Self.packet(0, harmonic: 1, allowed: [1], beads: [[7, 1]])],
                                            phases: [2], harmonics: [1])
        let deepLevel: Level = try Compiler.level(from: deep, id: "pp-test", budget: 60)
        let none: PrismWitness = PrismWitness(target: deep.target, moves: [], changedVariables: 0, solutionCount: 1,
                                              work: 0, contrast: nil, certificate: nil, contradictsFlag: false)
        #expect(Compiler.ideas(deepLevel, witness: none) == [.beads, .wideCrystal])
        let three: PrismRecipe = Self.recipe(
            lanes: 3, layers: 1, chambers: [Self.chamber(0, 1, arm: 0, phase: 0)],
            packets: [Self.packet(0, harmonic: 1, allowed: [1], beads: [[1, 0]]),
                      Self.packet(1, harmonic: 1, allowed: [1], beads: [[1, 1]]),
                      Self.packet(2, harmonic: 1, allowed: [1], beads: [[1, 2]])],
            phases: [0], harmonics: [1, 1, 1])
        let threeLevel: Level = try Compiler.level(from: three, id: "pp-test", budget: 60)
        let still: PrismWitness = PrismWitness(target: three.target, moves: [], changedVariables: 0, solutionCount: 1,
                                               work: 0, contrast: nil, certificate: nil, contradictsFlag: false)
        // Packets from lanes 0 and 1 both enter the chamber on lanes 0, 1.
        #expect(Compiler.ideas(threeLevel, witness: still) == [.beads, .twoPackets, .sharedChamber, .wideCrystal])
    }

    @Test func ideasAreIntroducedBandByBand() {
        let bands: [[PrismIdea]] = [[.beads, .turnBack], [.trap, .fixedChamber], [.harmonicDial, .arm],
                                    [.twoPackets, .sharedChamber], [.wideCrystal, .practice]]
        var covered: Set<PrismIdea> = []
        for band in 0..<bands.count {
            for idea in bands[band] {
                #expect(Compiler.introduction(of: idea) == band, "\(idea)")
                #expect(Compiler.isTaught([idea], band: band))
                if band > 0 { #expect(!Compiler.isTaught([idea], band: band - 1)) }
                covered.insert(idea)
            }
        }
        #expect(covered == Set(PrismIdea.allCases))
    }
}
