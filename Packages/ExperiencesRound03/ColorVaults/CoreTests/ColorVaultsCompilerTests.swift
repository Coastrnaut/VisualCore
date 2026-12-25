// ColorVaultsCompilerTests — feature R03-G16-03 T-R03G1603-004, 011, 016 and 020 (agent A) (spec clarifications 2 … 5,
// the clarify session Q1 … Q5 of 2026-12-25, §Ideas, §Counterexamples; research D2 … D5; contracts/curriculum.md
// §Tests). The compiler's exact level of a recipe; what every chamber shows against the field and a plain evaluation;
// generation from every standard band shape with every rule restated and checked independently (the draw order replayed
// by a plain generator written here) and its determinism; `twin`, `dark` and `crowded`; the twin test and the screen
// against the solver's count on 40 seeded drafts per band, before and after the repair; the aimed repair and its nil
// paths; the three spec counterexamples with the spec's numbers; hue rotation, hue reflection and chamber relabelling
// against the solver and the geometry key; authored 6 and its four copies; every acceptance verdict a real level
// reaches; the ideas of one level per idea and their introduction, with two `untaught` refusals; the authored checks;
// the compilation of a small five-band manifest (the catalog equals its bands, ids, budgets, worlds, slots, brute-force
// uniqueness, `compileSlot` per generated slot of its first band) with its rejection report, authored refusals and the
// cross-band duplicate.
//
// The expectations are restated from the rules, not from the compiler: hues by plain ((x % 12) + 12) % 12 and the arc
// test of `VaultFixtures`, uniqueness by brute force over every setting with the plain judgement
// `VaultFixtures.plainJudge`. The numbers are the spec's (§Counterexamples, the authored table) or the lead's exact
// model (`.autonomy/private/lead-scripts/g1603`, `cx.py`, `authored.json`, rerun by agent A on 2026-12-25 with three
// extra checks: the clash level of band index 0, the 6-target level of band index 3 and the hue-reflected copy of
// authored 3); each model number is marked `// MODEL:` with its source. The small manifest's five shapes have 1
// turnable gate each and differ in (chambers, pinned gates) from each other and from every authored recipe of another
// band, so no geometry key repeats across its bands; its authored recipes are the 10 standard ones (the authored check
// never consults the shape). Seeds derive from one fixed constant (0x5EED1603 through `SeedDerivation`); no clock, no
// system random source. Loops, not nested closure literals, build the expectations. Search work is printed only where
// the spec gives no number.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import ColorVaultsCore

@Suite struct ColorVaultsCompilerTests {
    typealias Compiler = ColorVaultsCompiler
    typealias Level = ColorVaultsLevel
    typealias Field = ColorVaultsField
    typealias Manifest = VaultCurriculumManifest
    typealias F = VaultFixtures
    typealias S = VaultSolverFixtures

    /// The seed every draw of this suite derives from.
    static let seed: UInt64 = SeedDerivation.derive(0x5EED1603, label: "cv-compiler-tests")

    /// The 18 rejection keys of the candidate step, in the order they can arise.
    static let reasons: [String] = ["twin", "dark", "crowded", "targetFails", "invalidLevel", "ambiguous",
                                    "noCandidate", "trivial", "unsolvable", "undecided", "uncertified", "outOfBand",
                                    "overBudget", "noContrast", "unverified", "turnsMismatch", "untaught",
                                    "duplicate"]

    // MARK: Building blocks

    /// A recipe from flat parts.
    static func recipe(parents: [Int], source: Int, starts: [Int], widths: [Int], pinned: [Int] = [], target: [Int],
                       targets: [Int], start: [Int], slack: Int = 4, idea: VaultIdea? = .hue,
                       note: String? = "A test recipe.") -> VaultRecipe {
        VaultRecipe(parents: parents, source: source, filterStarts: starts, filterWidths: widths, pinned: pinned,
                    target: VaultSetting(shifts: target), targets: targets, start: VaultSetting(shifts: start),
                    slack: slack, idea: idea, note: note)
    }

    /// `recipe` with other parts.
    static func retagged(_ recipe: VaultRecipe, parents: [Int]? = nil, source: Int? = nil, starts: [Int]? = nil,
                         widths: [Int]? = nil, pinned: [Int]? = nil, target: VaultSetting? = nil,
                         targets: [Int]? = nil, start: VaultSetting? = nil, slack: Int? = nil, idea: VaultIdea?,
                         note: String?) -> VaultRecipe {
        VaultRecipe(parents: parents ?? recipe.parents, source: source ?? recipe.source,
                    filterStarts: starts ?? recipe.filterStarts, filterWidths: widths ?? recipe.filterWidths,
                    pinned: pinned ?? recipe.pinned, target: target ?? recipe.target,
                    targets: targets ?? recipe.targets, start: start ?? recipe.start, slack: slack ?? recipe.slack,
                    idea: idea, note: note)
    }

    /// The rejection key of a result, or "accepted".
    static func outcome<Value>(_ result: Result<Value, CurriculumRejection>) -> String {
        switch result {
        case .success: "accepted"
        case .failure(let rejection): rejection.reason
        }
    }

    /// The solve of `level` from its start with the default budget; nil when no witness.
    static func solved(_ level: Level) throws -> VaultWitness? {
        S.witness(try ColorVaultsSolver.solve(level))
    }

    /// The "cv-key" level of `recipe` at budget 60.
    static func keyLevel(_ recipe: VaultRecipe) throws -> Level {
        try Compiler.level(from: recipe, id: "cv-key", budget: 60)
    }

    /// A band shape for the generation tests: 1 turnable gate, moves 1 … 6, slack 4, ideas `hue`, 10 attempts.
    static func shape(_ name: String, chambers: ClosedRange<Int>, widths: ClosedRange<Int>, targets: Int,
                      mostTargets: Int, dark: Bool) -> VaultBandShape {
        VaultBandShape(name: name, chambers: chambers, turnable: 1, widths: widths, targets: targets,
                       mostTargets: mostTargets, dark: dark, moves: 1...6, slack: 4, ideas: [.hue], attempts: 10)
    }

    /// A repaired, started draft of `shape` from the seed `index` (generate, the repair offset, the repair loop, the
    /// drawn move count and the start, as the candidate step draws them); nil when a step fails.
    static func startedDraft(_ shape: VaultBandShape, index: Int) -> VaultRecipe? {
        var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed, index: UInt64(index)))
        guard case .success(let draft) = Compiler.generate(shape, random: &random) else { return nil }
        let offset: Int = random.int(0...(draft.parents.count - 2))
        guard case .success(let fixed) = Compiler.repaired(draft, mostTargets: shape.mostTargets, dark: shape.dark,
                                                           offset: offset) else { return nil }
        let drawn: Int = random.int(shape.moves)
        return Compiler.started(fixed.recipe, moves: drawn...drawn, random: &random)
    }

    // MARK: Plain evaluation (own arithmetic)

    /// What every chamber shows by plain arithmetic: the hue where lit and 12 where dark; a missing entry of `shifts`
    /// reads the recipe's start.
    static func plainShown(_ recipe: VaultRecipe, _ shifts: [Int]) -> [Int] {
        var hues: [Int] = [F.plainWrap(recipe.source)]
        var lit: [Bool] = [true]
        for chamber in 1..<recipe.parents.count {
            let shift: Int = chamber < shifts.count ? shifts[chamber] : recipe.start.shifts[chamber]
            let parent: Int = recipe.parents[chamber]
            let hue: Int = F.plainWrap(hues[parent] + shift)
            hues.append(hue)
            lit.append(lit[parent] && !F.plainOnArc(hue, start: recipe.filterStarts[chamber],
                                                    width: recipe.filterWidths[chamber]))
        }
        var result: [Int] = []
        for chamber in 0..<hues.count { result.append(lit[chamber] ? hues[chamber] : 12) }
        return result
    }

    /// The turnable gates of `recipe`, ascending.
    static func plainGates(_ recipe: VaultRecipe) -> [Int] {
        var result: [Int] = []
        for chamber in 1..<recipe.parents.count where !recipe.pinned.contains(chamber) { result.append(chamber) }
        return result
    }

    /// Every turnable setting of `recipe` as full shift lists (the first turnable gate slowest), pinned gates at their
    /// target.
    static func plainSettings(_ recipe: VaultRecipe) -> [[Int]] {
        let gates: [Int] = Self.plainGates(recipe)
        var values: [Int] = Array(repeating: 0, count: gates.count)
        var result: [[Int]] = []
        while true {
            var shifts: [Int] = recipe.target.shifts
            for slot in 0..<gates.count { shifts[gates[slot]] = values[slot] }
            result.append(shifts)
            var slot: Int = values.count - 1
            while slot >= 0 && values[slot] == 11 {
                values[slot] = 0
                slot -= 1
            }
            if slot < 0 { return result }
            values[slot] += 1
        }
    }

    /// The first turnable setting other than the target that shows the same in every inner chamber, by plain loops.
    static func plainTwin(_ recipe: VaultRecipe) -> [Int]? {
        let wanted: [Int] = Array(Self.plainShown(recipe, recipe.target.shifts).dropFirst())
        for shifts in Self.plainSettings(recipe) where shifts != recipe.target.shifts {
            if Array(Self.plainShown(recipe, shifts).dropFirst()) == wanted { return shifts }
        }
        return nil
    }

    /// Every setting of `level` the plain judgement solves (pinned gates at their level value), in odometer order.
    static func bruteSolutions(_ level: Level) -> [VaultSetting] {
        var result: [VaultSetting] = []
        for setting in F.allSettings(level) where F.plainJudge(level, setting) == "solved" { result.append(setting) }
        return result
    }

    /// The walls of `parents` by plain loops: parent–child pairs and pairs of inner chambers with one parent.
    static func plainWalls(_ parents: [Int]) -> [[Int]] {
        var result: [[Int]] = []
        for lower in 0..<parents.count {
            for higher in (lower + 1)..<max(parents.count, lower + 1) {
                let siblings: Bool = lower > 0 && parents[lower] == parents[higher]
                if parents[higher] == lower || siblings { result.append([lower, higher]) }
            }
        }
        return result
    }

    /// The generation of the contract restated draw by draw with plain arithmetic: the draft (start = target) or the
    /// rejection.
    static func plainDraft(_ shape: VaultBandShape,
                           random: inout SeededRandom) -> (draft: VaultRecipe?, reason: String?) {
        let count: Int = random.int(shape.chambers)
        var parents: [Int] = [-1]
        var depth: [Int] = [0]
        var held: [Int] = Array(repeating: 0, count: count)
        for chamber in 1..<count {
            var open: [Int] = []
            for earlier in 0..<chamber where depth[earlier] <= 2 && held[earlier] < 3 { open.append(earlier) }
            let parent: Int = open[random.int(0...(open.count - 1))]
            parents.append(parent)
            depth.append(depth[parent] + 1)
            held[parent] += 1
        }
        var gates: [Int] = []
        for gate in 1..<count { gates.append(gate) }
        for index in 0..<shape.turnable {
            let other: Int = random.int(index...(count - 2))
            let kept: Int = gates[index]
            gates[index] = gates[other]
            gates[other] = kept
        }
        var pinned: [Int] = []
        for index in shape.turnable..<gates.count { pinned.append(gates[index]) }
        pinned.sort()
        let source: Int = random.int(0...11)
        var starts: [Int] = [0]
        var widths: [Int] = [0]
        for _ in 1..<count {
            let width: Int = random.int(shape.widths)
            widths.append(width)
            starts.append(width > 0 ? random.int(0...11) : 0)
        }
        var shifts: [Int] = [0]
        var hues: [Int] = [source]
        var lit: [Bool] = [true]
        for chamber in 1..<count {
            let parent: Int = parents[chamber]
            var taken: [Int] = []
            if lit[parent] {
                taken.append(hues[parent])
                for sibling in 1..<chamber where parents[sibling] == parent && lit[sibling] {
                    taken.append(hues[sibling])
                }
            }
            var allowed: [Int] = []
            for shift in 0...11 {
                let hue: Int = F.plainWrap(hues[parent] + shift)
                let dark: Bool = !lit[parent] || F.plainOnArc(hue, start: starts[chamber], width: widths[chamber])
                if dark || !taken.contains(hue) { allowed.append(shift) }
            }
            let shift: Int = allowed[random.int(0...(allowed.count - 1))]
            let hue: Int = F.plainWrap(hues[parent] + shift)
            shifts.append(shift)
            hues.append(hue)
            lit.append(lit[parent] && !F.plainOnArc(hue, start: starts[chamber], width: widths[chamber]))
        }
        var targets: [Int] = Array(repeating: -1, count: count)
        let bare: VaultRecipe = Self.recipe(parents: parents, source: source, starts: starts, widths: widths,
                                            pinned: pinned, target: shifts, targets: targets, start: shifts,
                                            slack: shape.slack, idea: nil, note: nil)
        if Self.plainTwin(bare) != nil { return (draft: nil, reason: "twin") }
        var litChambers: [Int] = []
        for chamber in 1..<count where lit[chamber] { litChambers.append(chamber) }
        if litChambers.isEmpty { return (draft: nil, reason: "dark") }
        let first: Int = litChambers[random.int(0...(litChambers.count - 1))]
        var pool: [Int] = []
        for chamber in 1..<count where chamber != first && (lit[chamber] || shape.dark) { pool.append(chamber) }
        if pool.count < shape.targets - 1 { return (draft: nil, reason: "crowded") }
        var chosen: [Int] = [first]
        for _ in 0..<max(0, shape.targets - 1) { chosen.append(pool.remove(at: random.int(0...(pool.count - 1)))) }
        for chamber in chosen { targets[chamber] = lit[chamber] ? hues[chamber] : 12 }
        return (draft: Self.retagged(bare, targets: targets, idea: nil, note: nil), reason: nil)
    }

    // MARK: Images

    /// `recipe` with every hue turned by `step`: the source, every filter start of a non-zero width and every hue
    /// target; shifts unchanged.
    static func rotated(_ recipe: VaultRecipe, by step: Int) -> VaultRecipe {
        var starts: [Int] = []
        var targets: [Int] = []
        for chamber in 0..<recipe.parents.count {
            let width: Int = recipe.filterWidths[chamber]
            starts.append(width > 0 ? F.plainWrap(recipe.filterStarts[chamber] + step) : recipe.filterStarts[chamber])
            let target: Int = recipe.targets[chamber]
            targets.append(target >= 0 && target <= 11 ? F.plainWrap(target + step) : target)
        }
        return Self.retagged(recipe, source: F.plainWrap(recipe.source + step), starts: starts, targets: targets,
                             idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with every hue and shift negated: source −s, filter start a of width w → −a − w + 1, hue target −t,
    /// target and start shifts −δ.
    static func reflected(_ recipe: VaultRecipe) -> VaultRecipe {
        var starts: [Int] = []
        var targets: [Int] = []
        var target: [Int] = []
        var start: [Int] = []
        for chamber in 0..<recipe.parents.count {
            let width: Int = recipe.filterWidths[chamber]
            let arc: Int = recipe.filterStarts[chamber]
            starts.append(width > 0 ? F.plainWrap(-arc - width + 1) : arc)
            let value: Int = recipe.targets[chamber]
            targets.append(value >= 0 && value <= 11 ? F.plainWrap(-value) : value)
            target.append(F.plainWrap(-recipe.target.shifts[chamber]))
            start.append(F.plainWrap(-recipe.start.shifts[chamber]))
        }
        return Self.retagged(recipe, source: F.plainWrap(-recipe.source), starts: starts,
                             target: VaultSetting(shifts: target), targets: targets,
                             start: VaultSetting(shifts: start), idea: recipe.idea, note: recipe.note)
    }

    /// `recipe` with its chambers relabelled: new chamber i is old chamber `order[i]` (every parent stays earlier).
    static func relabelled(_ recipe: VaultRecipe, order: [Int]) -> VaultRecipe {
        var inverse: [Int] = Array(repeating: 0, count: order.count)
        for index in 0..<order.count { inverse[order[index]] = index }
        var parents: [Int] = [-1]
        var starts: [Int] = []
        var widths: [Int] = []
        var targets: [Int] = []
        var target: [Int] = []
        var start: [Int] = []
        for index in 0..<order.count {
            let old: Int = order[index]
            if index > 0 { parents.append(inverse[recipe.parents[old]]) }
            starts.append(recipe.filterStarts[old])
            widths.append(recipe.filterWidths[old])
            targets.append(recipe.targets[old])
            target.append(recipe.target.shifts[old])
            start.append(recipe.start.shifts[old])
        }
        var pinned: [Int] = []
        for gate in recipe.pinned { pinned.append(inverse[gate]) }
        return Self.retagged(recipe, parents: parents, starts: starts, widths: widths, pinned: pinned.sorted(),
                             target: VaultSetting(shifts: target), targets: targets,
                             start: VaultSetting(shifts: start), idea: recipe.idea, note: recipe.note)
    }

    /// A preorder of `recipe`'s chambers visiting the inner chambers of each chamber in descending index order.
    static func reversePreorder(_ recipe: VaultRecipe) -> [Int] {
        var result: [Int] = []
        var stack: [Int] = [0]
        while let chamber = stack.popLast() {
            result.append(chamber)
            for child in 1..<recipe.parents.count where recipe.parents[child] == chamber { stack.append(child) }
        }
        return result
    }

    // MARK: Fixed recipes

    /// Counterexample 1 as a recipe (spec): the cx-still vault (source 0, gate 1 behind the arc (0, 6), a dark target
    /// on chamber 1, start shift 10) with the hidden target shift 3, slack 3.
    static let cxStillRecipe: VaultRecipe = recipe(
        parents: [-1, 0], source: 0, starts: [0, 0], widths: [0, 6], target: [0, 3], targets: [-1, 12],
        start: [0, 10], slack: 3, idea: .shade, note: "A twin no target can rescue.")

    /// Counterexample 1's width-2 variant (spec): the arc (0, 2), the hidden target shift 1.
    static let cxStillNarrow: VaultRecipe = recipe(
        parents: [-1, 0], source: 0, starts: [0, 0], widths: [0, 2], target: [0, 1], targets: [-1, 12],
        start: [0, 10], slack: 3, idea: .shade, note: "Two dark settings.")

    /// Counterexample 2 as a recipe: r03-g16-deep with its only solution [2, 11, 2] as target, slack 3 (spec).
    static func deepRecipe() throws -> VaultRecipe {
        let level: Level = try F.deep()
        return VaultRecipe(parents: level.parents, source: level.source, filterStarts: level.filterStarts,
                           filterWidths: level.filterWidths, pinned: level.pinned,
                           target: VaultSetting(shifts: [0, 2, 11, 2]), targets: level.targets,
                           start: level.startSetting, slack: 3, idea: .nest, note: "A deep chain.")
    }

    /// Two turnable sibling chambers, a hue target on chamber 1 only: no twin, 10 solving settings, the first other
    /// than the target [0, 3, 1]. // MODEL: extra check of agent A, 2026-12-25 (count 10, screen (3, 1)).
    static let openSibling: VaultRecipe = recipe(
        parents: [-1, 0, 0], source: 0, starts: [0, 0, 0], widths: [0, 0, 0], target: [0, 3, 5], targets: [-1, 3, -1],
        start: [0, 1, 5], idea: .pair, note: "An open sibling.")

    /// A turnable gate behind a pinned dark parent (chamber 1 at hue 3 on the arc (0, 6)): every shift of gate 2 shows
    /// dark, so its twin is gate 2 at 0.
    static let behindDark: VaultRecipe = recipe(
        parents: [-1, 0, 1], source: 0, starts: [0, 0, 0], widths: [0, 6, 0], pinned: [1], target: [0, 3, 5],
        targets: [-1, -1, 7], start: [0, 3, 2], idea: .nest, note: "Behind a dark parent.")

    /// A clashing contrast in a band-index-0 vault: source 3, hue target 2 on chamber 1 (shift 11), start 8; the turn
    /// g1 +1 lights hue 3 beside the source. // MODEL: extra check of agent A, 2026-12-25 (count 1, moves 3, contrast
    /// g1 +1 unmatched:1::0-1, work 13, certificate 12, ideas hue and clash).
    static let clashFirst: VaultRecipe = recipe(
        parents: [-1, 0], source: 3, starts: [0, 0], widths: [0, 0], target: [0, 11], targets: [-1, 2], start: [0, 8],
        idea: .clash, note: "A clash too early.")

    /// A 6-target vault of 2 turnable gates (gates 3 and 5) drawn with band index 3's shape on the model.
    /// // MODEL: extra check of agent A, 2026-12-25 (count 1, moves 8, ideas hue, nest, pinned, pair, shade, crowd).
    static let crowdEarly: VaultRecipe = recipe(
        parents: [-1, 0, 0, 2, 3, 0, 5, 1, 7], source: 8, starts: [0, 2, 2, 10, 7, 0, 7, 11, 5],
        widths: [0, 5, 5, 1, 4, 0, 5, 2, 5], pinned: [1, 2, 4, 6, 7, 8], target: [0, 1, 5, 6, 3, 8, 3, 11, 10],
        targets: [-1, 9, 1, 7, -1, 4, 12, -1, 12], start: [0, 1, 5, 1, 3, 11, 3, 11, 10], slack: 3, idea: .crowd,
        note: "A crowd too early.")

    // MARK: Small manifest

    /// The small manifest's five shapes: 1 turnable gate each; (chambers, pinned, targets … most, dark) (2, 0, 1 … 1,
    /// no), (3, 1, 1 … 2, no), (4, 2, 2 … 3, yes), (6, 4, 2 … 3, yes), (7, 5, 1 … 2, no), so no key class repeats
    /// across bands and none equals an authored recipe's of another band; widths 0 … 2, moves 1 … 4, slack 4,
    /// attempts 300, cumulative ideas.
    static var smallShapes: [VaultBandShape] {
        let chambers: [Int] = [2, 3, 4, 6, 7]
        let targets: [Int] = [1, 1, 2, 2, 1]
        let most: [Int] = [1, 2, 3, 3, 2]
        let dark: [Bool] = [false, false, true, true, false]
        let added: [[VaultIdea]] = [[.hue, .wrap], [.nest, .pinned], [.pair, .shade], [.clash, .leak], [.trio, .crowd]]
        var ideas: Set<VaultIdea> = []
        var result: [VaultBandShape] = []
        for band in 0..<5 {
            for idea in added[band] { ideas.insert(idea) }
            result.append(VaultBandShape(name: "small-\(band + 1)", chambers: chambers[band]...chambers[band],
                                         turnable: 1, widths: 0...2, targets: targets[band],
                                         mostTargets: most[band], dark: dark[band], moves: 1...4, slack: 4,
                                         ideas: ideas, attempts: 300))
        }
        return result
    }

    /// The small manifest with `authored` (default: the 10 standard authored recipes).
    static func smallManifest(authored: [VaultRecipe]? = nil) throws -> Manifest {
        try Manifest(id: "cv-small-test", seed: seed, shapes: smallShapes,
                     authored: authored ?? Manifest.standardAuthored)
    }

    // MARK: Level of a recipe (T-R03G1603-004)

    @Test func levelOfARecipeIsExact() throws {
        var recipes: [VaultRecipe] = Manifest.standardAuthored
        for band in 0..<5 {
            let shape: VaultBandShape = Manifest.standard.shapes[band]
            var found: VaultRecipe? = nil
            for draw in 0..<200 where found == nil { found = Self.startedDraft(shape, index: band * 1_000 + draw) }
            recipes.append(try #require(found, "a started draft of band index \(band)"))
        }
        #expect(recipes.count == 15)
        for index in 0..<recipes.count {
            let recipe: VaultRecipe = recipes[index]
            let level: Level = try Compiler.level(from: recipe, id: "cv-test", budget: 59)
            #expect(level.id == "cv-test" && level.budget == 59 && level.version == 1 && !level.certifiedImpossible)
            #expect(level.parents == recipe.parents && level.source == recipe.source, "recipe \(index)")
            #expect(level.shifts == recipe.start.shifts && level.pinned == recipe.pinned)
            #expect(level.filterStarts == recipe.filterStarts && level.filterWidths == recipe.filterWidths)
            #expect(level.targets == recipe.targets)
            #expect(level.startSetting != recipe.target, "start, not target")
            let other: VaultRecipe = Self.retagged(recipe, target: recipe.start, idea: nil, note: nil)
            #expect(try Compiler.level(from: other, id: "cv-test", budget: 59) == level, "the target is not read")
        }
    }

    @Test func levelRefusalsPassThrough() {
        let first: VaultRecipe = Manifest.standardAuthored[0]
        do {
            _ = try Compiler.level(from: first, id: "cv-test", budget: 61)
            Issue.record("budget 61 was accepted")
        } catch {
            #expect(error.code == .budget && error.reasonCode == "r3-g16.budget")
        }
        let solvedStart: VaultRecipe = Self.retagged(first, start: first.target, idea: nil, note: nil)
        do {
            _ = try Compiler.level(from: solvedStart, id: "cv-test", budget: 7)
            Issue.record("a start that solves was accepted")
        } catch {
            #expect(error.code == .startSolved && error.reasonCode == "r3-g16.startSolved")
        }
    }

    // MARK: Shown (T-R03G1603-004)

    /// What the field shows: the hue's raw value where lit, 12 where dark.
    static func fieldShown(_ level: Level, _ setting: VaultSetting) -> [Int] {
        let hues: [HueStep] = Field.hues(level, setting)
        let light: [Bool] = Field.lit(level, setting)
        var result: [Int] = []
        for chamber in 0..<hues.count { result.append(light[chamber] ? hues[chamber].rawValue : 12) }
        return result
    }

    /// The recipe of a committed level with its start as hidden target.
    static func recipe(of level: Level) -> VaultRecipe {
        VaultRecipe(parents: level.parents, source: level.source, filterStarts: level.filterStarts,
                    filterWidths: level.filterWidths, pinned: level.pinned, target: level.startSetting,
                    targets: level.targets, start: level.startSetting, slack: 4, idea: nil, note: nil)
    }

    @Test func shownEqualsTheField() throws {
        var generator: F.LCG = F.LCG(seed: 1)
        var fixtures: [Level] = try F.fixtures()
        fixtures.append(try S.cxStill())
        fixtures.append(try S.cxFlag())
        for level in fixtures {
            let recipe: VaultRecipe = Self.recipe(of: level)
            var other: VaultSetting = level.startSetting
            for gate in level.turnableGates { other.shifts[gate] = generator.next(below: 12) }
            for setting in [level.startSetting, other] {
                let shown: [Int] = Compiler.shown(recipe, setting)
                #expect(shown == Self.fieldShown(level, setting), "\(level.id)")
                #expect(shown == Self.plainShown(recipe, setting.shifts), "\(level.id)")
            }
        }
        var checked: Int = 0
        for band in 0..<5 {
            let shape: VaultBandShape = Manifest.standard.shapes[band]
            var levels: Int = 0
            for draw in 0..<200 where levels < 8 {
                guard let recipe = Self.startedDraft(shape, index: 10_000 + band * 1_000 + draw) else { continue }
                let level: Level = try Compiler.level(from: recipe, id: "cv-test", budget: 60)
                levels += 1
                var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                    index: UInt64(20_000 + draw)))
                var other: VaultSetting = recipe.target
                for gate in level.turnableGates { other.shifts[gate] = random.int(0...11) }
                for setting in [recipe.start, recipe.target, other] {
                    let shown: [Int] = Compiler.shown(recipe, setting)
                    #expect(shown == Self.fieldShown(level, setting))
                    #expect(shown == Self.plainShown(recipe, setting.shifts))
                }
            }
            #expect(levels == 8, "band index \(band)")
            checked += levels
        }
        #expect(checked == 40)
        // A short setting reads the start for the missing entries; a malformed recipe gives [] and never traps.
        let nest: VaultRecipe = Manifest.standardAuthored[2]
        let short: [Int] = Compiler.shown(nest, VaultSetting(shifts: [0, 7]))
        var padded: [Int] = [0, 7]
        for chamber in 2..<nest.parents.count { padded.append(nest.start.shifts[chamber]) }
        #expect(short == Compiler.shown(nest, VaultSetting(shifts: padded)))
        #expect(Compiler.shown(nest, VaultSetting(shifts: [])) == Compiler.shown(nest, nest.start))
        let broken: VaultRecipe = Self.retagged(nest, starts: [0, 0], idea: nil, note: nil)
        #expect(Compiler.shown(broken, nest.target).isEmpty)
        let backwards: VaultRecipe = Self.retagged(nest, parents: [-1, 2, 0, 1, 3], idea: nil, note: nil)
        #expect(Compiler.shown(backwards, nest.target).isEmpty)
        #expect(Compiler.twin(broken) == nil && Compiler.screen(broken) == nil)
    }

    // MARK: Generation (T-R03G1603-004)

    @Test(arguments: 0..<5) func generationStaysInsideEveryStandardShape(band: Int) throws {
        let shape: VaultBandShape = Manifest.standard.shapes[band]
        var accepted: Int = 0
        var reasons: [String: Int] = [:]
        for draw in 0..<300 where accepted < 20 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(30_000 + band * 1_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            let result: Result<VaultRecipe, CurriculumRejection> = Compiler.generate(shape, random: &random)
            var again: SeededRandom = SeededRandom(seed: drawSeed)
            let repeated: Result<VaultRecipe, CurriculumRejection> = Compiler.generate(shape, random: &again)
            #expect(repeated == result && again == random, "deterministic")
            var plain: SeededRandom = SeededRandom(seed: drawSeed)
            let restated: (draft: VaultRecipe?, reason: String?) = Self.plainDraft(shape, random: &plain)
            #expect(plain == random, "the same draws in the same order, band index \(band) draw \(draw)")
            switch result {
            case .failure(let rejection):
                reasons[rejection.reason, default: 0] += 1
                #expect(rejection.reason == restated.reason, "band index \(band) draw \(draw)")
                #expect(["twin", "dark", "crowded"].contains(rejection.reason))
            case .success(let draft):
                accepted += 1
                #expect(restated.draft == draft, "the draft restated")
                try Self.confirmDraft(draft, shape: shape)
            }
        }
        #expect(accepted == 20, "band index \(band): 20 drafts")
        print("PROBE compiler-generate band index \(band) drafts \(accepted) rejections \(reasons)")
    }

    /// Every rule of a draft, restated.
    static func confirmDraft(_ draft: VaultRecipe, shape: VaultBandShape) throws {
        let count: Int = draft.parents.count
        #expect(shape.chambers.contains(count) && draft.parents[0] == -1)
        var depth: [Int] = [0]
        var held: [Int] = Array(repeating: 0, count: count)
        for chamber in 1..<count {
            let parent: Int = draft.parents[chamber]
            #expect(parent >= 0 && parent < chamber)
            depth.append(depth[parent] + 1)
            held[parent] += 1
            #expect(depth[chamber] <= 3 && held[parent] <= 3, "depth at most 3, at most 3 inner chambers")
        }
        #expect(Self.plainGates(draft).count == shape.turnable)
        #expect(draft.pinned == draft.pinned.sorted() && Set(draft.pinned).count == count - 1 - shape.turnable)
        #expect(draft.filterStarts[0] == 0 && draft.filterWidths[0] == 0)
        for chamber in 1..<count {
            let width: Int = draft.filterWidths[chamber]
            #expect(shape.widths.contains(width) && (0...11).contains(draft.filterStarts[chamber]))
            if width == 0 { #expect(draft.filterStarts[chamber] == 0, "start 0 for width 0") }
        }
        #expect(draft.target.shifts.count == count && draft.target.shifts[0] == 0)
        for shift in draft.target.shifts { #expect((0...11).contains(shift)) }
        #expect(draft.start == draft.target && draft.slack == shape.slack && draft.idea == nil && draft.note == nil)
        // Targets: the drawn count, each what its chamber shows at the target, dark only where allowed, a hue first.
        let shown: [Int] = Self.plainShown(draft, draft.target.shifts)
        var placed: Int = 0
        var hueTargets: Int = 0
        #expect(draft.targets[0] == -1)
        for chamber in 1..<count where draft.targets[chamber] != -1 {
            placed += 1
            #expect(draft.targets[chamber] == shown[chamber], "chamber \(chamber) holds at the target")
            if shown[chamber] == 12 { #expect(shape.dark, "dark targets only where allowed") } else { hueTargets += 1 }
        }
        #expect(placed == shape.targets && hueTargets >= 1)
        // The hidden target never clashes, solves and has no twin.
        for wall in Self.plainWalls(draft.parents) where shown[wall[0]] != 12 && shown[wall[1]] != 12 {
            #expect(shown[wall[0]] != shown[wall[1]], "wall \(wall) clashes")
        }
        #expect(Compiler.targetRejection(draft) == nil, "the target solves")
        #expect(Self.plainTwin(draft) == nil && Compiler.twin(draft) == nil)
    }

    @Test func twinDarkAndCrowdedDrafts() throws {
        // Twin: three chambers with filters up to 6 wide; a turnable gate behind a dark parent or dark on a wide arc.
        let twinShape: VaultBandShape = Self.shape("twins", chambers: 3...3, widths: 0...6, targets: 1, mostTargets: 1,
                                                   dark: false)
        // Dark: one gate of width 1, dark exactly at one shift (about 1 draw in 11 or 12), never a twin.
        let darkShape: VaultBandShape = Self.shape("dark", chambers: 2...2, widths: 1...1, targets: 1, mostTargets: 1,
                                                   dark: false)
        // Crowded: one clear chamber cannot hold 2 targets.
        let crowdedShape: VaultBandShape = Self.shape("crowded", chambers: 2...2, widths: 0...0, targets: 2,
                                                      mostTargets: 2, dark: true)
        let shapes: [VaultBandShape] = [twinShape, darkShape, crowdedShape]
        let draws: [Int] = [40, 120, 20]
        let wanted: [String] = ["twin", "dark", "crowded"]
        for index in 0..<3 {
            var found: Int = 0
            for draw in 0..<draws[index] {
                let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(50_000 + index * 1_000 + draw))
                var random: SeededRandom = SeededRandom(seed: drawSeed)
                var plain: SeededRandom = SeededRandom(seed: drawSeed)
                let restated: (draft: VaultRecipe?, reason: String?) = Self.plainDraft(shapes[index], random: &plain)
                let result: Result<VaultRecipe, CurriculumRejection> = Compiler.generate(shapes[index], random: &random)
                #expect(plain == random)
                switch result {
                case .failure(let rejection):
                    #expect(rejection.reason == restated.reason)
                    if rejection.reason == wanted[index] { found += 1 }
                case .success(let draft):
                    #expect(restated.draft == draft)
                }
            }
            #expect(found >= 1, "\(wanted[index])")
            if index == 1 { #expect(found <= draws[index] / 2) }
            if index == 2 { #expect(found == draws[index], "every crowded draw") }
            print("PROBE compiler-\(wanted[index]) \(found) of \(draws[index])")
        }
        // Fixed drafts: a gate behind a dark parent and a gate dark on its own wide arc have twins.
        #expect(Compiler.twin(Self.behindDark) == VaultSetting(shifts: [0, 3, 0]))
        #expect(Self.plainTwin(Self.behindDark) == [0, 3, 0])
        let invalid: VaultBandShape = VaultBandShape(name: "too-many", chambers: 2...2, turnable: 2, widths: 0...0,
                                                     targets: 1, mostTargets: 1, dark: false, moves: 1...6, slack: 4,
                                                     ideas: [.hue], attempts: 10)
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        #expect(Self.outcome(Compiler.generate(invalid, random: &random)) == "invalidLevel")
    }

    // MARK: Twin test and screen (T-R03G1603-004)

    @Test(arguments: 0..<5) func twinAndScreenAgreeWithTheSolver(band: Int) throws {
        let shape: VaultBandShape = Manifest.standard.shapes[band]
        var checked: Int = 0
        var before: Int = 0
        var ambiguousBefore: Int = 0
        for draw in 0..<800 where checked < 40 {
            let drawSeed: UInt64 = SeedDerivation.derive(Self.seed, index: UInt64(70_000 + band * 1_000 + draw))
            var random: SeededRandom = SeededRandom(seed: drawSeed)
            guard case .success(let draft) = Compiler.generate(shape, random: &random) else { continue }
            #expect(Compiler.twin(draft) == nil)
            // Before the repair: a start around the draft's target.
            var side: SeededRandom = random
            if let raw = Compiler.started(draft, moves: 1...24, random: &side) {
                let level: Level = try Self.keyLevel(raw)
                let witness: VaultWitness = try #require(try Self.solved(level))
                let rival: VaultSetting? = Compiler.screen(raw)
                #expect((rival == nil) == (witness.solutionCount == 1), "draw \(draw): \(witness.solutionCount)")
                if let rival {
                    #expect(rival != raw.target && Field.physicalJudge(level, rival) == .solved)
                    ambiguousBefore += 1
                }
                if level.settingCount <= 144 {
                    let all: [VaultSetting] = Self.bruteSolutions(level)
                    #expect(all.count == witness.solutionCount)
                    var first: VaultSetting? = nil
                    for setting in all where first == nil && setting != raw.target { first = setting }
                    #expect(first == rival, "the first other solution in entry order")
                }
                before += 1
            }
            // After the repair, as the candidate step draws it.
            let offset: Int = random.int(0...(draft.parents.count - 2))
            guard case .success(let fixed) = Compiler.repaired(draft, mostTargets: shape.mostTargets, dark: shape.dark,
                                                               offset: offset) else { continue }
            let drawn: Int = random.int(shape.moves)
            guard let recipe = Compiler.started(fixed.recipe, moves: drawn...drawn, random: &random) else { continue }
            let level: Level = try Self.keyLevel(recipe)
            let witness: VaultWitness = try #require(try Self.solved(level))
            #expect(witness.solutionCount == 1 && witness.target == recipe.target, "draw \(draw)")
            #expect(Compiler.screen(recipe) == nil && Compiler.twin(recipe) == nil)
            #expect(witness.moveCount == drawn)
            checked += 1
        }
        #expect(checked == 40)
        print("PROBE compiler-screen band index \(band) repaired \(checked) unrepaired \(before) "
              + "ambiguous \(ambiguousBefore)")
    }

    @Test func twinAndScreenOnFixedRecipes() throws {
        for recipe in Manifest.standardAuthored {
            #expect(Compiler.twin(recipe) == nil && Compiler.screen(recipe) == nil, "authored are twin-free and unique")
        }
        #expect(Compiler.screen(Self.openSibling) == VaultSetting(shifts: [0, 3, 1]))
        #expect(Compiler.twin(Self.openSibling) == nil)
        let level: Level = try Self.keyLevel(Self.openSibling)
        // MODEL: extra check of agent A (10 solving settings).
        #expect(try #require(try Self.solved(level)).solutionCount == 10)
        #expect(Self.bruteSolutions(level).count == 10)
    }

    // MARK: Repair (T-R03G1603-011, 012)

    @Test(arguments: [false, true]) func theAimedRepairSeparatesTheCompetitor(dark: Bool) throws {
        let shape: VaultBandShape = Manifest.standard.shapes[3]
        var repairs: Int = 0
        var settledLoops: Int = 0
        for draw in 0..<200 where repairs < 20 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                index: UInt64(90_000 + draw)))
            guard case .success(let draft) = Compiler.generate(shape, random: &random) else { continue }
            let offset: Int = draw * 7
            if case .success(let fixed) = Compiler.repaired(draft, mostTargets: shape.mostTargets, dark: dark,
                                                             offset: offset) {
                #expect(Compiler.screen(fixed.recipe) == nil && (0...8).contains(fixed.rounds))
                settledLoops += 1
            }
            guard let rival = Compiler.screen(draft),
                  let fixed = Compiler.repair(draft, competitor: rival, mostTargets: shape.mostTargets, dark: dark,
                                              offset: offset) else { continue }
            repairs += 1
            try Self.confirmRepair(draft, fixed: fixed, rival: rival, dark: dark, offset: offset)
        }
        #expect(repairs >= 1 && settledLoops >= 1)
        print("PROBE compiler-repair dark \(dark) repairs \(repairs) settled \(settledLoops)")
    }

    /// One repair restated: exactly one target added at the first allowed separating chamber from the offset
    /// (wrapping), what it shows at the target; everything else kept; the target still solves, the rival no longer.
    static func confirmRepair(_ draft: VaultRecipe, fixed: VaultRecipe, rival: VaultSetting, dark: Bool,
                              offset: Int) throws {
        #expect(Compiler.targetRejection(fixed) == nil, "the target still solves")
        #expect(fixed.target == draft.target && fixed.start == draft.start && fixed.slack == draft.slack)
        #expect(fixed.parents == draft.parents && fixed.pinned == draft.pinned && fixed.source == draft.source)
        let rivalLevel: Level = try Compiler.build(fixed, setting: rival, id: "cv-key", budget: 60)
        #expect(Field.physicalJudge(rivalLevel, rival) != .solved, "the competitor no longer solves")
        let wanted: [Int] = Self.plainShown(draft, draft.target.shifts)
        let other: [Int] = Self.plainShown(draft, rival.shifts)
        let inner: Int = draft.parents.count - 1
        var expected: Int? = nil
        for step in 0..<inner where expected == nil {
            let chamber: Int = 1 + (offset + step) % inner
            if draft.targets[chamber] != -1 || (wanted[chamber] == 12 && !dark) { continue }
            if other[chamber] != wanted[chamber] { expected = chamber }
        }
        let chamber: Int = try #require(expected)
        var targets: [Int] = draft.targets
        targets[chamber] = wanted[chamber]
        #expect(fixed.targets == targets, "exactly one target, what the chamber shows at the target")
        if !dark { #expect(fixed.targets[chamber] != 12, "never dark where forbidden") }
    }

    @Test func theRepairsNilPaths() throws {
        let rival: VaultSetting = VaultSetting(shifts: [0, 3, 1])
        // The most targets reached.
        #expect(Compiler.repair(Self.openSibling, competitor: rival, mostTargets: 1, dark: true, offset: 0) == nil)
        for offset in 0..<3 {
            let fixed: VaultRecipe = try #require(Compiler.repair(Self.openSibling, competitor: rival, mostTargets: 2,
                                                                  dark: false, offset: offset))
            #expect(fixed.targets == [-1, 3, 5], "chamber 2 shows hue 5 at the target, hue 1 under the rival")
            #expect(Compiler.screen(fixed) == nil)
            try Self.confirmRepair(Self.openSibling, fixed: fixed, rival: rival, dark: false, offset: offset)
        }
        // A competitor that is not a setting of the recipe.
        let notSettings: [VaultSetting] = [VaultSetting(shifts: [0, 3]), VaultSetting(shifts: [0, 3, 12]),
                                           VaultSetting(shifts: [1, 3, 1])]
        for other in notSettings {
            #expect(Compiler.repair(Self.openSibling, competitor: other, mostTargets: 5, dark: true, offset: 0) == nil)
        }
        // No chamber separates: cx-still's only chamber already carries the target.
        for offset in 0..<3 {
            #expect(Compiler.repair(Self.cxStillRecipe, competitor: VaultSetting(shifts: [0, 0]), mostTargets: 5,
                                    dark: true, offset: offset) == nil)
        }
        // Dark only with `dark`: chamber 2 is dark at the target (hue 3 on the arc (0, 6)) and lit under the rival.
        let shaded: VaultRecipe = Self.recipe(parents: [-1, 0, 0], source: 0, starts: [0, 0, 0], widths: [0, 0, 6],
                                              target: [0, 5, 3], targets: [-1, 5, -1], start: [0, 1, 3])
        let lit: VaultSetting = VaultSetting(shifts: [0, 5, 7])
        #expect(Compiler.repair(shaded, competitor: lit, mostTargets: 4, dark: false, offset: 0) == nil)
        let darkened: VaultRecipe = try #require(Compiler.repair(shaded, competitor: lit, mostTargets: 4, dark: true,
                                                                 offset: 0))
        #expect(darkened.targets == [-1, 5, 12])
        try Self.confirmRepair(shaded, fixed: darkened, rival: lit, dark: true, offset: 0)
    }

    // MARK: Counterexamples (T-R03G1603-011)

    @Test func cx1ATwinNoTargetCanRescue() throws {
        let level: Level = try S.cxStill()
        let witness: VaultWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 6 && witness.moveCount == 2, "six dark settings")
        #expect(witness.target == VaultSetting(shifts: [0, 0]) && witness.moves == S.turns(1, 1, 2))
        #expect(witness.work == 13 && witness.certificate?.entries.count == 12)
        #expect(S.contrastText(witness.contrast) == "g1-1 -> unmatched::1:")
        var solving: [VaultSetting] = []
        for shift in 0...5 { solving.append(VaultSetting(shifts: [0, shift])) }
        #expect(Self.bruteSolutions(level) == solving)
        let recipe: VaultRecipe = Self.cxStillRecipe
        #expect(Compiler.twin(recipe) == VaultSetting(shifts: [0, 0]))
        #expect(Compiler.screen(recipe) == VaultSetting(shifts: [0, 0]))
        for offset in 0..<3 {
            #expect(Compiler.repair(recipe, competitor: VaultSetting(shifts: [0, 0]), mostTargets: 5, dark: true,
                                    offset: offset) == nil)
        }
        #expect(throws: CurriculumRejection(reason: "ambiguous")) {
            _ = try Compiler.repaired(recipe, mostTargets: 5, dark: true, offset: 0).get()
        }
        let keyed: Level = try Self.keyLevel(recipe)
        #expect(Self.outcome(Compiler.accept(keyed, target: recipe.target, moves: 1...24, slack: 3)) == "ambiguous")
        var seen: Set<String> = []
        #expect(throws: VaultCurriculumError.recipe(index: 0, reason: "twin")) {
            _ = try Compiler.checkAuthored(recipe, index: 0, band: 4, seen: &seen)
        }
        #expect(seen.isEmpty)
        // The width-2 variant: shifts 0 and 1 solve; twin 0; the same refusals.
        let narrow: VaultRecipe = Self.cxStillNarrow
        let narrowLevel: Level = try Self.keyLevel(narrow)
        let narrowWitness: VaultWitness = try #require(try Self.solved(narrowLevel))
        #expect(narrowWitness.solutionCount == 2)
        #expect(Self.bruteSolutions(narrowLevel) == [VaultSetting(shifts: [0, 0]), VaultSetting(shifts: [0, 1])])
        #expect(Compiler.twin(narrow) == VaultSetting(shifts: [0, 0]))
        #expect(Compiler.screen(narrow) == VaultSetting(shifts: [0, 0]))
        #expect(Self.outcome(Compiler.accept(narrowLevel, target: narrow.target, moves: 1...24, slack: 3)) ==
                "ambiguous")
    }

    @Test func cx2AWitnessOutOfReachOfItsBudget() throws {
        let level: Level = try F.deep()
        let witness: VaultWitness = try #require(try Self.solved(level))
        let target: VaultSetting = VaultSetting(shifts: [0, 2, 11, 2])
        #expect(witness.solutionCount == 1 && witness.target == target && witness.moveCount == 9)
        #expect(witness.moves == S.turns(1, 1, 3) + S.turns(3, 1, 6))
        #expect(witness.work == 25 && witness.certificate?.entries.count == 23)
        #expect(S.contrastText(witness.contrast) == "g1+1 -> unmatched:2,3::")
        #expect(Self.bruteSolutions(level) == [target])
        #expect(level.budget == 8 && !ColorVaultsReplay.verify(level, witness: witness), "9 turns, budget 8")
        let recipe: VaultRecipe = try Self.deepRecipe()
        let keyed: Level = try Self.keyLevel(recipe)
        #expect(Self.outcome(Compiler.accept(keyed, target: target, moves: 5...9, slack: -1)) == "unverified")
        let accepted: VaultWitness = try Compiler.accept(keyed, target: target, moves: 5...9, slack: 3).get()
        let final: Level = try #require(Compiler.rebudgeted(keyed, budget: accepted.moveCount + 3))
        #expect(final.budget == 12 && ColorVaultsReplay.verify(final, witness: accepted))
        #expect(Self.outcome(Compiler.accept(keyed, target: target, moves: 2...5, slack: 4)) == "outOfBand")
    }

    @Test func cx3AFlaggedVaultThatSolves() throws {
        let level: Level = try S.cxFlag()
        let witness: VaultWitness = try #require(try Self.solved(level))
        #expect(witness.solutionCount == 1 && witness.target == F.cxShadeSolution && witness.moveCount == 5)
        #expect(witness.moves == S.turns(1, -1, 5) && witness.contradictsFlag)
        #expect(witness.work == 13 && witness.certificate?.entries.count == 12)
        #expect(S.contrastText(witness.contrast) == "g1+1 -> unmatched:3::")
        #expect(Self.outcome(Compiler.accept(level, target: F.cxShadeSolution, moves: 1...24, slack: 3)) ==
                "unverified")
        let plain: Level = try Level(id: level.id, parents: level.parents, source: level.source, shifts: level.shifts,
                                     filterStarts: level.filterStarts, filterWidths: level.filterWidths,
                                     pinned: level.pinned, targets: level.targets, budget: level.budget)
        let accepted: VaultWitness = try Compiler.accept(plain, target: F.cxShadeSolution, moves: 1...24,
                                                         slack: 3).get()
        #expect(accepted.moveCount == 5 && !accepted.contradictsFlag)
    }

    // MARK: Images and the geometry key (T-R03G1603-011, 012)

    @Test func everyKeyImageKeepsTheSolutions() throws {
        let recipes: [VaultRecipe] = Manifest.standardAuthored
        #expect(recipes.count == 10)
        for index in 0..<recipes.count {
            let source: VaultRecipe = recipes[index]
            let expected: VaultWitness = try #require(try Self.solved(try Self.keyLevel(source)))
            let key: String = Compiler.geometryKey(source)
            var images: [VaultRecipe] = [Self.rotated(source, by: 5), Self.reflected(source)]
            images.append(Self.relabelled(source, order: Self.reversePreorder(source)))
            images.append(Self.relabelled(Self.reflected(Self.rotated(source, by: 7)),
                                          order: Self.reversePreorder(source)))
            for image in images {
                let found: VaultWitness = try #require(try Self.solved(try Self.keyLevel(image)))
                #expect(found.solutionCount == expected.solutionCount && found.moveCount == expected.moveCount,
                        "authored \(index + 1)")
                #expect(Compiler.geometryKey(image) == key, "authored \(index + 1)")
            }
        }
    }

    @Test func authoredSixAndItsFourCopies() throws {
        let base: VaultRecipe = Manifest.standardAuthored[5]
        let copies: [VaultRecipe] = [Self.rotated(base, by: 3), Self.reflected(base),
                                     Self.relabelled(base, order: [0, 3, 1, 2]),
                                     Self.relabelled(Self.reflected(Self.rotated(base, by: 3)), order: [0, 3, 1, 2])]
        // MODEL: cx.py dup.rotated, dup.reflected, dup.reordered, dup.all_three (sources, filter starts, targets).
        #expect(copies[0].source == 8 && copies[0].filterStarts == [0, 1, 2, 3] && copies[0].targets == [-1, 0, -1, 12])
        #expect(copies[1].source == 7 && copies[1].filterStarts == [0, 0, 11, 0])
        #expect(copies[1].target.shifts == [0, 8, 4, 5] && copies[1].start.shifts == [0, 10, 4, 11])
        #expect(copies[2].pinned == [3] && copies[2].targets == [-1, 12, 9, -1])
        #expect(copies[3].source == 4 && copies[3].filterStarts == [0, 9, 9, 8] && copies[3].targets == [-1, 12, 0, -1])
        let key: String = Compiler.geometryKey(base)
        var fingerprints: Set<String> = [try Self.keyLevel(base).fingerprint]
        for recipe in [base] + copies {
            let witness: VaultWitness = try #require(try Self.solved(try Self.keyLevel(recipe)))
            #expect(witness.solutionCount == 1 && witness.moveCount == 8, "spec: 1 solution, 8 moves each")
            #expect(Compiler.geometryKey(recipe) == key)
            fingerprints.insert(try Self.keyLevel(recipe).fingerprint)
        }
        #expect(fingerprints.count == 5, "five fingerprints, one key")
    }

    @Test func geometryKeyTreesAndChanges() throws {
        let first: VaultRecipe = Manifest.standardAuthored[0]
        // Authored 1: source 3, gate 1 shift 3, filter (11, 3), a hue target 6: as drawn [0, 3, 8, 3, 3], reflected
        // [0, 9, −8 − 3 + 1 = 2, 3, 9].
        let root: [Int] = [0, 0, 0, 0, -1]
        let drawn: Compiler.KeyNode = Compiler.KeyNode(gate: root, inner: [Compiler.KeyNode(gate: [0, 3, 8, 3, 3],
                                                                                              inner: [])])
        let mirror: Compiler.KeyNode = Compiler.KeyNode(gate: root, inner: [Compiler.KeyNode(gate: [0, 9, 2, 3, 9],
                                                                                               inner: [])])
        #expect(Compiler.keyTree(first, reflected: false) == drawn)
        #expect(Compiler.keyTree(first, reflected: true) == mirror)
        let least: String = min(CanonicalJSON.fingerprint(drawn), CanonicalJSON.fingerprint(mirror))
        #expect(Compiler.geometryKey(first) == least && least.count == 64)
        // Authored 3 (nest): children sorted, so sibling order is not keyed.
        let nest: VaultRecipe = Manifest.standardAuthored[2]
        let key: String = Compiler.geometryKey(nest)
        let tree: Compiler.KeyNode = Compiler.keyTree(nest, reflected: false)
        #expect(tree.inner.count == 1 && tree.inner[0].inner.count == 2)
        let siblings: [Compiler.KeyNode] = tree.inner[0].inner
        #expect(CanonicalJSON.fingerprint(siblings[0]) < CanonicalJSON.fingerprint(siblings[1]))
        // Equal: start, slack, idea, note and the filter start of a clear gate. // MODEL: agent A key check.
        var same: [VaultRecipe] = []
        same.append(Self.retagged(nest, start: VaultSetting(shifts: [0, 1, 6, 7, 2]), slack: 9, idea: .trio,
                                  note: "Another note."))
        same.append(Self.retagged(nest, starts: [0, 7, 0, 0, 3], idea: nil, note: nil))
        for recipe in same { #expect(Compiler.geometryKey(recipe) == key) }
        // Different: a target shift, a pin, a width, an arc, a chamber target, the tree. // MODEL: agent A key check.
        var changed: [VaultRecipe] = []
        changed.append(Self.retagged(nest, target: VaultSetting(shifts: [0, 4, 7, 7, 2]), idea: nil, note: nil))
        changed.append(Self.retagged(nest, pinned: [3, 4], idea: nil, note: nil))
        changed.append(Self.retagged(nest, widths: [0, 0, 3, 0, 2], idea: nil, note: nil))
        changed.append(Self.retagged(nest, starts: [0, 0, 1, 0, 3], idea: nil, note: nil))
        changed.append(Self.retagged(nest, targets: [-1, 9, -1, 5, -1], idea: nil, note: nil))
        changed.append(Self.retagged(nest, parents: [-1, 0, 1, 1, 2], idea: nil, note: nil))
        for recipe in changed { #expect(Compiler.geometryKey(recipe) != key) }
    }

    // MARK: Acceptance (T-R03G1603-004)

    @Test func everyAcceptanceVerdictFromARealLevel() throws {
        let source: VaultRecipe = Manifest.standardAuthored[0]
        let level: Level = try Self.keyLevel(source)
        let target: VaultSetting = source.target
        let witness: VaultWitness = try Compiler.accept(level, target: target, moves: 1...24, slack: 4).get()
        #expect(witness.target == target && witness.moveCount == 3 && witness.isUnique, "spec: authored 1, 3 moves")
        #expect(witness.contrast != nil && witness.certificate != nil)
        let final: Level = try #require(Compiler.rebudgeted(level, budget: witness.moveCount + 4))
        #expect(final.budget == 7 && ColorVaultsReplay.verify(final, witness: witness))
        #expect(Self.outcome(Compiler.accept(level, target: source.start, moves: 1...24, slack: 4)) == "targetFails")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 4...24, slack: 4)) == "outOfBand")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...24, slack: 58)) == "overBudget")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...24, slack: -4)) == "unverified")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...24, slack: 4, budget: 0)) ==
                "invalidLevel")
        #expect(Self.outcome(Compiler.accept(level, target: target, moves: 1...24, slack: 4, budget: 1)) ==
                "undecided")
        let open: Level = try Self.keyLevel(Self.openSibling)
        #expect(Self.outcome(Compiler.accept(open, target: Self.openSibling.target, moves: 1...24, slack: 4)) ==
                "ambiguous")
        // "trivial" and "unsolvable" need a level whose start solves or whose target does not: the level refuses the
        // first and the pre-solve "targetFails" check catches the second, so no real candidate reaches them.
        // "turnsMismatch" cannot fire either: a level with one solution has a witness as long as the ring distance n′
        // its start was drawn at; `ColorVaultsCurriculumTests` checks moves = distance on every generated entry.
        #expect(Compiler.targetRejection(Self.retagged(source, target: source.start, idea: nil, note: nil)) ==
                CurriculumRejection(reason: "targetFails"))
        #expect(Compiler.targetRejection(source) == nil)
    }

    // MARK: Ideas (T-R03G1603-016)

    /// The ideas of authored 1 … 10. // MODEL: authored.json "ideas".
    static let authoredIdeas: [Set<VaultIdea>] = [
        [.hue], [.hue, .wrap], [.hue, .nest, .pinned], [.hue, .pinned], [.hue, .wrap, .nest, .pinned, .pair],
        [.hue, .pinned, .pair, .shade], [.hue, .wrap, .nest, .pinned, .pair, .clash],
        [.hue, .wrap, .nest, .pinned, .pair, .shade, .leak], [.hue, .wrap, .nest, .pinned, .pair, .shade, .trio],
        [.hue, .wrap, .nest, .pinned, .pair, .shade, .trio, .crowd],
    ]

    @Test func ideasPerLevelAndTheirIntroduction() throws {
        let authored: [VaultRecipe] = Manifest.standardAuthored
        for index in 0..<authored.count {
            let recipe: VaultRecipe = authored[index]
            let level: Level = try Self.keyLevel(recipe)
            let witness: VaultWitness = try #require(try Self.solved(level))
            let ideas: Set<VaultIdea> = Compiler.ideas(level, witness: witness)
            #expect(ideas == Self.authoredIdeas[index], "authored \(index + 1)")
            let idea: VaultIdea = try #require(recipe.idea)
            #expect(ideas.contains(idea), "authored \(index + 1) uses \(idea)")
            #expect(Compiler.isTaught(ideas, band: index / 2), "authored \(index + 1) within its band")
            // Restated from the level and the witness.
            var targets: Int = 0
            for value in level.targets where value != -1 { targets += 1 }
            let gates: Int = F.plainTurnable(level).count
            #expect(ideas.contains(.pinned) == !level.pinned.isEmpty && ideas.contains(.pair) == (gates >= 2))
            #expect(ideas.contains(.trio) == (gates >= 3) && ideas.contains(.crowd) == (targets >= 6))
            #expect(ideas.contains(.shade) == level.targets.contains(12))
        }
        // Authored 2 wraps: start 11, g1 +1 first. Authored 4: a target on the turnable gate's own chamber is no nest.
        #expect(authored[1].start.shifts == [0, 11])
        #expect(!Self.authoredIdeas[3].contains(.nest) && authored[3].targets == [-1, 10, 8])
        // Authored 7 clashes chambers 1 and 2, authored 8 leaks into chamber 5 (spec table).
        let clashLevel: Level = try Self.keyLevel(authored[6])
        let clashWitness: VaultWitness = try #require(try Self.solved(clashLevel))
        #expect(S.contrastText(clashWitness.contrast) == "g1+1 -> unmatched:1,4::1-2")
        let leakLevel: Level = try Self.keyLevel(authored[7])
        let leakWitness: VaultWitness = try #require(try Self.solved(leakLevel))
        #expect(S.contrastText(leakWitness.contrast) == "g1+1 -> unmatched:4:5:")
        let bands: [VaultIdea: Int] = [.hue: 0, .wrap: 0, .nest: 1, .pinned: 1, .pair: 2, .shade: 2, .clash: 3,
                                       .leak: 3, .trio: 4, .crowd: 4]
        for idea in VaultIdea.allCases { #expect(Compiler.introduction(of: idea) == bands[idea], "\(idea)") }
        #expect(!Compiler.isTaught([.hue, .clash], band: 2) && Compiler.isTaught([.hue, .clash], band: 3))
        #expect(!Compiler.isTaught([.crowd], band: 3) && Compiler.isTaught([.crowd], band: 4))
    }

    @Test func aClashAndACrowdBeforeTheirBandAreUntaught() throws {
        // A band-index-0 vault whose contrast clashes. // MODEL: agent A extra check.
        let clashLevel: Level = try Self.keyLevel(Self.clashFirst)
        let clashWitness: VaultWitness = try #require(try Self.solved(clashLevel))
        #expect(clashWitness.solutionCount == 1 && clashWitness.moveCount == 3)
        #expect(clashWitness.moves == S.turns(1, 1, 3))
        #expect(S.contrastText(clashWitness.contrast) == "g1+1 -> unmatched:1::0-1")
        #expect(Compiler.ideas(clashLevel, witness: clashWitness) == [.hue, .clash])
        var seen: Set<String> = []
        #expect(throws: VaultCurriculumError.recipe(index: 0, reason: "untaught")) {
            _ = try Compiler.checkAuthored(Self.clashFirst, index: 0, band: 0, seen: &seen)
        }
        #expect(seen.isEmpty)
        try Compiler.checkAuthored(Self.clashFirst, index: 6, band: 3, seen: &seen)
        // A band-index-3 vault with 6 targets. // MODEL: agent A extra check.
        let crowdLevel: Level = try Self.keyLevel(Self.crowdEarly)
        let crowdWitness: VaultWitness = try #require(try Self.solved(crowdLevel))
        #expect(crowdWitness.solutionCount == 1 && crowdWitness.moveCount == 8)
        #expect(Compiler.ideas(crowdLevel, witness: crowdWitness) == [.hue, .nest, .pinned, .pair, .shade, .crowd])
        var other: Set<String> = []
        #expect(throws: VaultCurriculumError.recipe(index: 6, reason: "untaught")) {
            _ = try Compiler.checkAuthored(Self.crowdEarly, index: 6, band: 3, seen: &other)
        }
        try Compiler.checkAuthored(Self.crowdEarly, index: 8, band: 4, seen: &other)
        #expect(other.count == 2)
    }

    @Test func authoredChecks() throws {
        let authored: [VaultRecipe] = Manifest.standardAuthored
        let turns: [Int] = [3, 4, 5, 5, 9, 8, 11, 8, 12, 14]
        for index in 0..<authored.count {
            var seen: Set<String> = []
            let checked: ColorVaultsCompiler.Accepted = try Compiler.checkAuthored(
                authored[index], index: index, band: index / 2, seen: &seen)
            #expect(checked.witness.moveCount == turns[index] && checked.witness.target == authored[index].target)
            #expect(checked.repairs == 0 && checked.slot == index % 2 && checked.attempt == 0)
            #expect(seen.count == 2)
        }
        var other: Set<String> = []
        #expect(throws: VaultCurriculumError.recipe(index: 2, reason: "untaught")) {
            _ = try Compiler.checkAuthored(authored[2], index: 2, band: 0, seen: &other)
        }
        #expect(other.isEmpty)
        try Compiler.checkAuthored(authored[0], index: 0, band: 0, seen: &other)
        #expect(throws: VaultCurriculumError.recipe(index: 1, reason: "duplicate")) {
            _ = try Compiler.checkAuthored(authored[0], index: 1, band: 0, seen: &other)
        }
        let longBudget: VaultRecipe = Self.retagged(authored[0], slack: 58, idea: .hue, note: "Too long.")
        #expect(throws: VaultCurriculumError.recipe(index: 1, reason: "overBudget")) {
            _ = try Compiler.checkAuthored(longBudget, index: 1, band: 0, seen: &other)
        }
        let solvedStart: VaultRecipe = Self.retagged(authored[0], start: authored[0].target, idea: .hue,
                                                     note: "Already solved.")
        #expect(throws: VaultCurriculumError.recipe(index: 1, reason: "r3-g16.startSolved")) {
            _ = try Compiler.checkAuthored(solvedStart, index: 1, band: 0, seen: &other)
        }
        let wrongTarget: VaultRecipe = Self.retagged(authored[0], target: VaultSetting(shifts: [0, 4]), idea: .hue,
                                                     note: "Wrong target.")
        #expect(throws: VaultCurriculumError.recipe(index: 1, reason: "targetFails")) {
            _ = try Compiler.checkAuthored(wrongTarget, index: 1, band: 0, seen: &other)
        }
        #expect(throws: VaultCurriculumError.recipe(index: 5, reason: "ambiguous")) {
            _ = try Compiler.checkAuthored(Self.openSibling, index: 5, band: 2, seen: &other)
        }
        #expect(throws: VaultCurriculumError.recipe(index: 9, reason: "twin")) {
            _ = try Compiler.checkAuthored(Self.behindDark, index: 9, band: 4, seen: &other)
        }
    }

    // MARK: Compilation (T-R03G1603-004, 020)

    @Test func smallManifestCompilesBandByBand() throws {
        let manifest: Manifest = try Self.smallManifest()
        var entries: [VaultCurriculumEntry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<5 {
            let part: (entries: [VaultCurriculumEntry], rejections: [String: Int]) =
                try Compiler.compileDetailed(manifest, band: band)
            #expect(part.entries.count == 20, "band \(band)")
            if band == 0 { #expect(try Compiler.compileBand(manifest, band: band) == part.entries) }
            // The report: every key a named reason; the rejections are exactly the attempts before acceptance.
            var attempts: Int = 0
            for entry in part.entries where !entry.authored { attempts += entry.attempt }
            var counted: Int = 0
            for (reason, count) in part.rejections {
                #expect(Self.reasons.contains(reason), "reason \(reason)")
                #expect(count >= 1)
                counted += count
            }
            #expect(counted == attempts, "band \(band): rejections sum to the rejected attempts")
            entries.append(contentsOf: part.entries)
            for (reason, count) in part.rejections { rejections[reason, default: 0] += count }
        }
        let catalog: ColorVaultsCurriculum = try Compiler.compile(manifest)
        #expect(catalog.entries == entries && catalog.rejections == rejections)
        #expect(catalog.id == manifest.id && catalog.seed == manifest.seed)
        var keys: Set<String> = []
        for index in 0..<entries.count {
            try Self.confirmEntry(entries[index], index: index, manifest: manifest, previous: index > 0 ?
                                  entries[index - 1] : nil)
            keys.insert(Compiler.geometryKey(Compiler.recipe(of: entries[index])))
        }
        #expect(keys.count == 100)
        var slots: [Set<Int>] = Array(repeating: [], count: 5)
        for entry in entries where !entry.authored {
            #expect(slots[entry.band].insert(entry.slot).inserted, "slots distinct in band \(entry.band)")
        }
        // compileSlot: every generated slot of the first band equals its stored entry once placed at its index.
        let first: [VaultCurriculumEntry] = Array(entries[0..<20])
        for slot in 2..<20 {
            var seen: Set<String> = []
            for entry in first where entry.authored || entry.slot < slot {
                for text in Compiler.seenKeys(of: entry) { seen.insert(text) }
            }
            let found: VaultCurriculumEntry = try Compiler.compileSlot(manifest, band: 0, slot: slot, seen: seen)
            var match: VaultCurriculumEntry? = nil
            for entry in first where !entry.authored && entry.slot == slot { match = entry }
            let stored: VaultCurriculumEntry = try #require(match, "slot \(slot) is stored")
            #expect(found.index == slot && found.slot == slot && found.attempt == stored.attempt)
            #expect(found.target == stored.target && found.turns == stored.turns && found.work == stored.work)
            #expect(found.repairs == stored.repairs && found.contrast == stored.contrast)
            #expect(found.level.budget == stored.level.budget)
            #expect(try Compiler.placed(found, manifest: manifest, index: stored.index) == stored, "slot \(slot)")
        }
        print("PROBE compiler-small-manifest rejections \(rejections)")
    }

    /// One compiled entry of the small manifest, restated.
    static func confirmEntry(_ entry: VaultCurriculumEntry, index: Int, manifest: Manifest,
                             previous: VaultCurriculumEntry?) throws {
        let varieties: [LevelVariety] = LevelVarietyPlanner.planCurriculum(Compiler.varietySpec, seed: manifest.seed,
                                                                           bands: 5, perBand: 20)
        #expect(entry.index == index && entry.band == index / 20)
        #expect(entry.level.id == CurriculumText.levelID(prefix: "cv", index: index))
        #expect(entry.level.id == "cv-" + String(format: "%03d", index + 1))
        #expect(entry.world == index / 10 + 1 && entry.tier == entry.world)
        #expect(entry.authored == (index % 20 < 2))
        #expect(entry.moveCount == entry.turns.count && entry.solutionCount == 1)
        #expect(Compiler.varietySpec.palettes.contains(entry.palette))
        #expect(entry.palette == varieties[index].paletteID && entry.variety == varieties[index].values)
        #expect(Self.bruteSolutions(entry.level) == [entry.target], "brute force, \(entry.level.id)")
        var targets: Int = 0
        for value in entry.level.targets where value != -1 { targets += 1 }
        if entry.authored {
            let authored: VaultRecipe = Manifest.standardAuthored[entry.band * 2 + index % 20]
            #expect(entry.idea == authored.idea && entry.note == authored.note)
            #expect(entry.level.startSetting == authored.start && entry.target == authored.target)
            #expect(entry.level.budget == entry.moveCount + authored.slack)
            #expect(entry.slot == index % 20 && entry.attempt == 0 && entry.repairs == 0)
        } else {
            let shape: VaultBandShape = manifest.shapes[entry.band]
            #expect(entry.idea == nil && entry.note == nil)
            #expect(entry.level.budget == entry.moveCount + 4 && shape.moves.contains(entry.moveCount))
            #expect(entry.slot >= 2 && entry.slot < 20 && entry.attempt >= 0 && entry.attempt < 300)
            #expect((0...8).contains(entry.repairs) && targets <= shape.mostTargets)
            #expect(targets == shape.targets + entry.repairs, "one target per repair round")
            #expect(shape.chambers.contains(entry.level.chamberCount) && entry.level.turnableGates.count == 1)
            if let previous, !previous.authored { #expect(previous.moveCount <= entry.moveCount, "generated order") }
        }
        let witness: VaultWitness = VaultWitness(
            target: entry.target, moves: entry.turns, changedEntries: 0, solutionCount: entry.solutionCount,
            work: entry.work, contrast: entry.contrast, certificate: nil, contradictsFlag: false)
        #expect(ColorVaultsReplay.verify(entry.level, witness: witness), "\(entry.level.id)")
        #expect(Compiler.isTaught(Compiler.ideas(entry.level, witness: witness), band: entry.band))
        let recipe: VaultRecipe = Compiler.recipe(of: entry)
        #expect(Compiler.screen(recipe) == nil && Compiler.twin(recipe) == nil, "\(entry.level.id)")
    }

    @Test func authoredFailureAndTheCrossBandDuplicate() throws {
        var failing: [VaultRecipe] = Manifest.standardAuthored
        failing[2] = Self.retagged(Self.openSibling, idea: .nest, note: "An open sibling.")
        let first: Manifest = try Self.smallManifest(authored: failing)
        #expect(throws: VaultCurriculumError.recipe(index: 2, reason: "ambiguous")) {
            _ = try Compiler.compileBand(first, band: 1)
        }
        #expect(throws: VaultCurriculumError.shape(band: 5, reason: "band")) {
            _ = try Compiler.compileBand(first, band: 5)
        }
        #expect(throws: VaultCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 1, seen: [])
        }
        #expect(throws: VaultCurriculumError.shape(band: 0, reason: "position")) {
            _ = try Compiler.compileSlot(first, band: 0, slot: 20, seen: [])
        }
        // A hue-reflected copy of band index 1's first authored recipe opens band index 4: the same vault twice.
        let source: VaultRecipe = Manifest.standardAuthored[2]
        let copy: VaultRecipe = Self.retagged(Self.reflected(source), idea: .trio, note: "Its hue reflection.")
        // MODEL: extra check of agent A (the reflected copy of authored 3).
        #expect(copy.source == 7 && copy.filterStarts == [0, 0, 11, 0, 8] && copy.targets == [-1, 3, -1, 8, -1])
        #expect(copy.target.shifts == [0, 8, 6, 5, 10] && copy.start.shifts == [0, 3, 6, 5, 10])
        let copyLevel: Level = try Self.keyLevel(copy)
        let sourceLevel: Level = try Self.keyLevel(source)
        #expect(copyLevel.fingerprint != sourceLevel.fingerprint)
        #expect(Compiler.geometryKey(copy) == Compiler.geometryKey(source), "the reflection is the same vault")
        let copyWitness: VaultWitness = try #require(try Self.solved(copyLevel))
        #expect(copyWitness.solutionCount == 1 && copyWitness.moveCount == 5)
        var authored: [VaultRecipe] = Manifest.standardAuthored
        authored[8] = copy
        let manifest: Manifest = try Self.smallManifest(authored: authored)
        #expect(throws: VaultCurriculumError.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])) {
            _ = try Compiler.compile(manifest)
        }
    }

    @Test func theCandidateStepReportsOnlyNamedReasons() throws {
        let shape: VaultBandShape = Self.smallShapes[2]
        var counts: [String: Int] = [:]
        var accepted: Int = 0
        for draw in 0..<60 {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                index: UInt64(130_000 + draw)))
            switch Compiler.candidate(shape, band: 2, random: &random, seen: []) {
            case .success(let found):
                accepted += 1
                #expect(found.order == found.value.witness.moveCount && found.value.witness.isUnique)
                #expect(found.key == Compiler.geometryKey(found.value.recipe))
                #expect(found.value.repairs >= 0 && found.value.repairs <= Compiler.maxRepairs)
                var again: SeededRandom = SeededRandom(seed: SeedDerivation.derive(Self.seed,
                                                                                   index: UInt64(130_000 + draw)))
                let seen: Set<String> = [found.key]
                #expect(throws: CurriculumRejection(reason: "duplicate")) {
                    _ = try Compiler.candidate(shape, band: 2, random: &again, seen: seen).get()
                }
            case .failure(let rejection):
                #expect(Self.reasons.contains(rejection.reason), "reason \(rejection.reason)")
                counts[rejection.reason, default: 0] += 1
            }
        }
        var total: Int = accepted
        for (_, count) in counts { total += count }
        #expect(total == 60 && accepted >= 1)
        print("PROBE compiler-candidate accepted \(accepted) rejections \(counts)")
    }
}
