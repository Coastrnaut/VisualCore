// AuroraGeodeCurriculumTests — feature R03-G23-03 T-R03G2303-006, 014, 020, 026, 028 (agent C) (User Stories 1, 2, 4,
// 5; FR-R03G2303-001, 002, 003, 009, 010, 011, 012; SC-R03G2303-001, 004 … 007, 009; spec §Band shapes, §Ideas,
// §Authored levels, §Stored catalog refusals; data-model.md; contracts/catalog-resource.md).
//
// Manifest (006): the standard manifest equals the band table and the ten recipes field by field; 18 invalid manifests,
// one per check in the order of data-model.md, each the standard one but for one value; further values just outside a
// bound, and the bounds themselves accepted; of two bad values the first is named.
//
// Catalog (014): the bundled resource (decoded once per process in ``AuroraGeodeCurriculumTests/stored``) holds 100
// entries, 20 per band, in order, each within its band shape, with the model's attempts and rejection sums, and the
// palette and variety that the shared planner gives for the variety names of the spec, written here a second time.
//
// Digest and load (020): the digest pin follows the RECORD rule through ``checkDigestPin(_:)``, which prints and never
// records an issue while the pin reads "RECORD" (`AuroraGeodeCurriculumPinSetTests` fails then); the digest is rebuilt
// here from its line format; the resource is the canonical encoding of what it decodes to; a band compiled twice gives
// equal bytes; the seed + 1 gives another level.
//
// Teaching (026): the authored entries carry the literals of spec §Authored levels; the ideas are computed a second
// time from the spec's use conditions with the plain reference and compared with the compiler's.
//
// Refusals (028): 35 tampered copies of the stored tree, one case each, refused at their named step; every copy that
// still holds entries, but for the two of S17, carries the digest recomputed from its own tree.
//
// Literals are the independent Python model's (predictions; the Swift values are the evidence). No time is asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodeCurriculumTests {
    typealias Curriculum = AuroraGeodeCurriculum
    typealias Manifest = AuroraGeodeCurriculumManifest
    typealias Entry = AuroraGeodeCurriculumEntry
    typealias Shape = AuroraGeodeBandShape
    typealias Recipe = AuroraGeodeRecipe
    typealias Idea = AuroraGeodeIdea
    typealias Failure = AuroraGeodeCurriculumError
    typealias Compiler = AuroraGeodeCompiler
    typealias Level = AuroraGeodeLevel
    typealias Setting = AuroraGeodeSetting

    // MARK: Pins and shared values

    /// The catalog digest pin: "RECORD" until two agreeing exit-0 host runs; the lead replaces this one line
    /// (T-R03G2303-043).
    static let pinnedCatalogDigest: String = "264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455"
    /// The independent model's catalog digest; the pin-set suite asserts that the pin equals it.
    static let modelCatalogDigest: String = "264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455"
    /// The catalog id.
    static let catalogID: String = "aurora-geode"
    /// The standard manifest seed.
    static let standardSeed: UInt64 = 0x0000_c05b_e896_f1c7

    /// The stored catalog, decoded once per process (shared with the oracle and recompile suites), or its load error.
    static let stored: Result<AuroraGeodeCurriculum, AuroraGeodeCurriculumError> = Result {
        () throws(AuroraGeodeCurriculumError) in
        try AuroraGeodeCurriculum.load()
    }

    /// The stored catalog with its 100 entries, or the load error.
    static func catalog() throws -> Curriculum {
        let catalog: Curriculum = try stored.get()
        try #require(catalog.entries.count == 100, "the catalog has \(catalog.entries.count) entries")
        return catalog
    }

    // MARK: Helpers

    /// The error `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(Failure) -> Void) -> Failure? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// The fingerprint of `level` rebuilt with id "ag-key" and budget 40, through the level's own initializer.
    static func keyFingerprint(_ level: Level) throws -> String {
        try Level(id: "ag-key", width: level.width, height: level.height, cuts: level.cuts, sourceX: level.sourceX,
                  sourceY: level.sourceY, aims: level.aims, locked: level.locked, targets: level.targets, budget: 40,
                  certifiedImpossible: level.certifiedImpossible).fingerprint
    }

    /// The level id of catalog index `index`: "ag-001" … "ag-100".
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        return "ag-" + String(repeating: "0", count: 3 - number.count) + number
    }

    /// The median of a non-empty list.
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// Edits as the spec writes them: "s0 turn 4, s0 step 2".
    static func editsText(_ edits: [AuroraGeodeEdit]) -> String {
        var parts: [String] = []
        for edit in edits { parts.append("s\(edit.source) \(edit.kind.rawValue) \(edit.direction)") }
        return parts.joined(separator: ", ")
    }

    /// Integers joined by ",", or "-" for none.
    static func listText(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.isEmpty ? "-" : parts.joined(separator: ",")
    }

    /// The names of `ideas`, sorted.
    static func names(_ ideas: Set<Idea>) -> [String] {
        var result: [String] = []
        for idea in ideas { result.append(idea.rawValue) }
        return result.sorted()
    }

    /// The ten ideas in the order of introduction, two per band.
    static let ideaOrder: [Idea] = [.turn, .spill, .twin, .anchor, .bevel, .prism, .trio, .overlap, .wide, .trek]

    // MARK: Standard manifest (T-R03G2303-006)

    /// The band table of spec §Band shapes.
    static func specShapes() -> [Shape] {
        var shapes: [Shape] = []
        shapes.append(Shape(name: "first-light", sides: 4...7, mostCut: 0, sources: 1...1, prelocked: 0...0,
                            mostLocked: 0, walk: 1...3, moves: 1...2, slack: 3, attempts: 4_000,
                            ideas: Set(ideaOrder.prefix(2))))
        shapes.append(Shape(name: "two-lights", sides: 4...6, mostCut: 0, sources: 2...2, prelocked: 0...0,
                            mostLocked: 1, walk: 2...4, moves: 2...3, slack: 3, attempts: 4_000,
                            ideas: Set(ideaOrder.prefix(4))))
        shapes.append(Shape(name: "bevels", sides: 5...7, mostCut: 2, sources: 2...2, prelocked: 0...0,
                            mostLocked: 1, walk: 3...5, moves: 3...4, slack: 3, attempts: 6_000,
                            ideas: Set(ideaOrder.prefix(6))))
        shapes.append(Shape(name: "triad", sides: 4...6, mostCut: 2, sources: 3...3, prelocked: 1...1,
                            mostLocked: 2, walk: 4...7, moves: 4...5, slack: 2, attempts: 8_000,
                            ideas: Set(ideaOrder.prefix(8))))
        shapes.append(Shape(name: "deep-geode", sides: 5...8, mostCut: 2, sources: 3...3, prelocked: 1...1,
                            mostLocked: 2, walk: 5...9, moves: 5...6, slack: 2, attempts: 10_000,
                            ideas: Set(ideaOrder)))
        return shapes
    }

    /// The ten notes of spec §Authored levels, verbatim.
    static func specNotes() -> [String] {
        var notes: [String] = []
        notes.append("Aim the light west: all three bands must reach the west face.")
        notes.append("A band that meets a corner lights both faces at once.")
        notes.append("Two free lights: either one may paint either half of the aurora.")
        notes.append("A locked light stays put: work the other light around it.")
        notes.append("Cut corners are faces too: each of the three bevels wants one band.")
        notes.append("All four corners cut: the crystal now has eight faces.")
        notes.append("Three lights, one locked: the free two light all that it leaves dark.")
        notes.append("Two lights may paint the same band; it still counts once.")
        notes.append("Eight wide, the widest crystal yet: both free lights must turn and walk.")
        notes.append("One light must cross the crystal: four steps before it settles.")
        return notes
    }

    /// The search index of each recipe (spec §Authored levels).
    static let specSearch: [Int] = [149, 3, 39, 7, 4, 66, 47, 100, 657, 3]

    /// The ten recipes of spec §Authored levels.
    static func specRecipes() -> [Recipe] {
        let notes: [String] = specNotes()
        var recipes: [Recipe] = []
        for index in 0..<10 {
            recipes.append(Recipe(band: index / 2, position: index % 2, idea: ideaOrder[index], note: notes[index],
                                  search: specSearch[index]))
        }
        return recipes
    }

    @Test func standardManifestEqualsTheSpec() throws {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == Self.catalogID)
        #expect(standard.seed == Self.standardSeed)
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(Manifest.keyID == "ag-key")
        #expect(Manifest.keyBudget == 40)
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "AuroraGeodeCurriculum")
        #expect(Curriculum.idPrefix == "ag")
        #expect(Idea.allCases == Self.ideaOrder)
        let shapes: [Shape] = Self.specShapes()
        try #require(standard.shapes.count == shapes.count)
        for band in 0..<shapes.count {
            let found: Shape = standard.shapes[band]
            let wanted: Shape = shapes[band]
            #expect(found.name == wanted.name, "band index \(band)")
            #expect(found.sides == wanted.sides, "band index \(band)")
            #expect(found.mostCut == wanted.mostCut, "band index \(band)")
            #expect(found.sources == wanted.sources, "band index \(band)")
            #expect(found.prelocked == wanted.prelocked, "band index \(band)")
            #expect(found.mostLocked == wanted.mostLocked, "band index \(band)")
            #expect(found.walk == wanted.walk, "band index \(band)")
            #expect(found.moves == wanted.moves, "band index \(band)")
            #expect(found.slack == wanted.slack, "band index \(band)")
            #expect(found.attempts == wanted.attempts, "band index \(band)")
            #expect(found.ideas == wanted.ideas, "band index \(band) ideas \(Self.names(found.ideas))")
        }
        let recipes: [Recipe] = Self.specRecipes()
        try #require(standard.authored.count == recipes.count)
        for index in 0..<recipes.count {
            let found: Recipe = standard.authored[index]
            let wanted: Recipe = recipes[index]
            #expect(found.band == wanted.band, "recipe \(index)")
            #expect(found.position == wanted.position, "recipe \(index)")
            #expect(found.idea == wanted.idea, "recipe \(index)")
            #expect(found.note == wanted.note, "recipe \(index)")
            #expect(found.search == wanted.search, "recipe \(index)")
        }
    }

    // MARK: Manifest refusals (T-R03G2303-006)

    /// `shape` with the given fields replaced; nil keeps the shape's own.
    static func reshaped(_ shape: Shape, name: String? = nil, sides: ClosedRange<Int>? = nil, mostCut: Int? = nil,
                         sources: ClosedRange<Int>? = nil, prelocked: ClosedRange<Int>? = nil,
                         mostLocked: Int? = nil, walk: ClosedRange<Int>? = nil, moves: ClosedRange<Int>? = nil,
                         slack: Int? = nil, attempts: Int? = nil, ideas: Set<Idea>? = nil) -> Shape {
        let newName: String = name ?? shape.name
        let newSides: ClosedRange<Int> = sides ?? shape.sides
        let newCut: Int = mostCut ?? shape.mostCut
        let newSources: ClosedRange<Int> = sources ?? shape.sources
        let newPrelocked: ClosedRange<Int> = prelocked ?? shape.prelocked
        let newLocked: Int = mostLocked ?? shape.mostLocked
        let newWalk: ClosedRange<Int> = walk ?? shape.walk
        let newMoves: ClosedRange<Int> = moves ?? shape.moves
        let newSlack: Int = slack ?? shape.slack
        let newAttempts: Int = attempts ?? shape.attempts
        let newIdeas: Set<Idea> = ideas ?? shape.ideas
        return Shape(name: newName, sides: newSides, mostCut: newCut, sources: newSources, prelocked: newPrelocked,
                     mostLocked: newLocked, walk: newWalk, moves: newMoves, slack: newSlack, attempts: newAttempts,
                     ideas: newIdeas)
    }

    /// `recipe` with the given fields replaced; nil keeps the recipe's own.
    static func rewritten(_ recipe: Recipe, band: Int? = nil, note: String? = nil, search: Int? = nil) -> Recipe {
        Recipe(band: band ?? recipe.band, position: recipe.position, idea: recipe.idea, note: note ?? recipe.note,
               search: search ?? recipe.search)
    }

    /// The refusal of the spec's manifest with the given parts replaced; nil when it is accepted.
    static func manifestRefusal(id: String = "aurora-geode", shapes: [Shape]? = nil,
                                recipes: [Recipe]? = nil) -> Failure? {
        let allShapes: [Shape] = shapes ?? specShapes()
        let allRecipes: [Recipe] = recipes ?? specRecipes()
        return refusal { () throws(Failure) -> Void in
            _ = try Manifest(id: id, seed: standardSeed, shapes: allShapes, authored: allRecipes)
        }
    }

    /// The refusal of the spec's manifest whose band index `band` has `shape`.
    static func shapeRefusal(_ band: Int, _ shape: Shape) -> Failure? {
        var shapes: [Shape] = specShapes()
        shapes[band] = shape
        return manifestRefusal(shapes: shapes)
    }

    /// The refusal of the spec's manifest whose recipe `index` is `recipe`.
    static func recipeRefusal(_ index: Int, _ recipe: Recipe) -> Failure? {
        var recipes: [Recipe] = specRecipes()
        recipes[index] = recipe
        return manifestRefusal(recipes: recipes)
    }

    /// One manifest case: what is wrong, the refusal found and the refusal wanted.
    struct ManifestCase {
        let label: String
        let found: Failure?
        let wanted: Failure
    }

    /// The 18 invalid manifests, one per check, in the order of the checks.
    static func invalidManifests() -> [ManifestCase] {
        let shapes: [Shape] = specShapes()
        let recipes: [Recipe] = specRecipes()
        var cases: [ManifestCase] = []
        func shape(_ label: String, _ band: Int, _ changed: Shape, _ reason: String) {
            cases.append(ManifestCase(label: label, found: shapeRefusal(band, changed),
                                      wanted: .shape(band: band, reason: reason)))
        }
        func recipe(_ label: String, _ index: Int, _ found: Failure?, _ reason: String) {
            cases.append(ManifestCase(label: label, found: found, wanted: .recipe(index: index, reason: reason)))
        }
        cases.append(ManifestCase(label: "an id that is no slug", found: manifestRefusal(id: "Aurora Geode"),
                                  wanted: .manifest("id")))
        cases.append(ManifestCase(label: "four shapes", found: manifestRefusal(shapes: Array(shapes.prefix(4))),
                                  wanted: .manifest("shapes")))
        cases.append(ManifestCase(label: "nine recipes", found: manifestRefusal(recipes: Array(recipes.prefix(9))),
                                  wanted: .manifest("authored")))
        shape("empty name", 0, reshaped(shapes[0], name: ""), "name")
        shape("a side of 3", 1, reshaped(shapes[1], sides: 3...6), "sides")
        shape("a cut of 4 on sides of 5", 2, reshaped(shapes[2], mostCut: 4), "mostCut")
        shape("no source", 0, reshaped(shapes[0], sources: 0...1), "sources")
        shape("three free sources", 3, reshaped(shapes[3], prelocked: 0...0), "prelocked")
        shape("every source locked", 3, reshaped(shapes[3], mostLocked: 3), "mostLocked")
        shape("a walk of 0", 4, reshaped(shapes[4], walk: 0...9), "walk")
        shape("0 moves", 0, reshaped(shapes[0], moves: 0...2), "moves")
        shape("slack 11", 1, reshaped(shapes[1], slack: 11), "slack")
        shape("0 attempts", 2, reshaped(shapes[2], attempts: 0), "attempts")
        shape("no idea", 4, reshaped(shapes[4], ideas: []), "ideas")
        recipe("recipe 0 of band index 1", 0, recipeRefusal(0, rewritten(recipes[0], band: 1)), "band")
        var exchanged: [Recipe] = recipes
        exchanged.swapAt(2, 3)
        recipe("recipes 2 and 3 exchanged", 2, manifestRefusal(recipes: exchanged), "position")
        let longNote: String = String(repeating: "n", count: 81)
        recipe("a note of 81 characters", 5, recipeRefusal(5, rewritten(recipes[5], note: longNote)), "note")
        recipe("search -1", 9, recipeRefusal(9, rewritten(recipes[9], search: -1)), "search")
        return cases
    }

    @Test func invalidManifestsNameTheirBadValue() {
        let cases: [ManifestCase] = Self.invalidManifests()
        #expect(cases.count == 18)
        for item in cases {
            #expect(item.found == item.wanted, "\(item.label): \(String(describing: item.found))")
            #expect(item.found?.reasonCode == "r3-g23.curriculum", "\(item.label)")
        }
        #expect(Self.manifestRefusal() == nil, "the spec's own manifest is refused")
        var codes: Set<String> = []
        let others: [Failure] = [.exhausted(band: 0, level: 2, rejections: [:]), .schema(2), .digest, .resource]
        for error in others { codes.insert(error.reasonCode) }
        #expect(codes == ["r3-g23.curriculum"])
    }

    /// Further values just outside a bound.
    @Test func valuesOutsideABoundAreRefused() {
        let shapes: [Shape] = Self.specShapes()
        let recipes: [Recipe] = Self.specRecipes()
        #expect(Self.manifestRefusal(id: String(repeating: "a", count: 65)) == .manifest("id"))
        #expect(Self.manifestRefusal(id: "") == .manifest("id"))
        #expect(Self.manifestRefusal(shapes: shapes + [shapes[4]]) == .manifest("shapes"))
        #expect(Self.manifestRefusal(recipes: recipes + [recipes[9]]) == .manifest("authored"))
        var cases: [(Int, Shape, String)] = []
        cases.append((0, Self.reshaped(shapes[0], name: String(repeating: "n", count: 33)), "name"))
        cases.append((0, Self.reshaped(shapes[0], sides: 4...11), "sides"))
        cases.append((0, Self.reshaped(shapes[0], mostCut: -1), "mostCut"))
        cases.append((0, Self.reshaped(shapes[0], mostCut: 3), "mostCut"))
        cases.append((3, Self.reshaped(shapes[3], sources: 3...5), "sources"))
        cases.append((0, Self.reshaped(shapes[0], prelocked: 1...1), "prelocked"))
        cases.append((3, Self.reshaped(shapes[3], prelocked: 1...3), "prelocked"))
        cases.append((3, Self.reshaped(shapes[3], mostLocked: 0), "mostLocked"))
        cases.append((0, Self.reshaped(shapes[0], walk: 1...41), "walk"))
        cases.append((0, Self.reshaped(shapes[0], moves: 1...41), "moves"))
        cases.append((0, Self.reshaped(shapes[0], slack: -1), "slack"))
        // 38 moves and slack 3 make a budget of 41.
        cases.append((0, Self.reshaped(shapes[0], moves: 1...38), "slack"))
        cases.append((0, Self.reshaped(shapes[0], attempts: 10_001), "attempts"))
        for (band, shape, reason) in cases {
            let found: Failure? = Self.shapeRefusal(band, shape)
            #expect(found == .shape(band: band, reason: reason), "\(reason): \(String(describing: found))")
        }
        #expect(Self.recipeRefusal(4, Self.rewritten(recipes[4], note: "")) == .recipe(index: 4, reason: "note"))
        #expect(Self.recipeRefusal(6, Self.rewritten(recipes[6], search: 10_000))
            == .recipe(index: 6, reason: "search"))
        #expect(Self.recipeRefusal(9, Self.rewritten(recipes[9], band: 5)) == .recipe(index: 9, reason: "band"))
    }

    /// The bounds themselves are accepted.
    @Test func valuesOnABoundAreAccepted() {
        let shapes: [Shape] = Self.specShapes()
        let recipes: [Recipe] = Self.specRecipes()
        #expect(Self.manifestRefusal(id: String(repeating: "a", count: 64)) == nil)
        var accepted: [Shape] = []
        accepted.append(Self.reshaped(shapes[0], name: String(repeating: "n", count: 32)))
        accepted.append(Self.reshaped(shapes[0], sides: 4...10, mostCut: 2))
        accepted.append(Self.reshaped(shapes[0], walk: 1...40, moves: 1...37))
        accepted.append(Self.reshaped(shapes[0], moves: 1...40, slack: 0))
        accepted.append(Self.reshaped(shapes[0], slack: 10, attempts: 1))
        accepted.append(Self.reshaped(shapes[0], attempts: 10_000))
        accepted.append(Self.reshaped(shapes[0], sources: 4...4, prelocked: 2...3, mostLocked: 3))
        for shape in accepted {
            let found: Failure? = Self.shapeRefusal(0, shape)
            #expect(found == nil, "\(shape): \(String(describing: found))")
        }
        let note: String = String(repeating: "n", count: 80)
        #expect(Self.recipeRefusal(0, Self.rewritten(recipes[0], note: note, search: 9_999)) == nil)
        #expect(Self.recipeRefusal(0, Self.rewritten(recipes[0], note: "n", search: 0)) == nil)
    }

    /// Of two bad values the first in the order of the checks is named.
    @Test func theFirstBadValueIsNamed() {
        let shapes: [Shape] = Self.specShapes()
        let recipes: [Recipe] = Self.specRecipes()
        let four: [Shape] = Array(shapes.prefix(4))
        let nine: [Recipe] = Array(recipes.prefix(9))
        #expect(Self.manifestRefusal(id: "", shapes: four) == .manifest("id"))
        #expect(Self.manifestRefusal(shapes: four, recipes: nine) == .manifest("shapes"))
        var badShapes: [Shape] = shapes
        badShapes[3] = Self.reshaped(shapes[3], name: "")
        #expect(Self.manifestRefusal(shapes: badShapes, recipes: nine) == .manifest("authored"))
        var badRecipes: [Recipe] = recipes
        badRecipes[0] = Self.rewritten(recipes[0], note: "")
        #expect(Self.manifestRefusal(shapes: badShapes, recipes: badRecipes) == .shape(band: 3, reason: "name"))
        badShapes[1] = Self.reshaped(shapes[1], ideas: [])
        #expect(Self.manifestRefusal(shapes: badShapes) == .shape(band: 1, reason: "ideas"))
        // Every field bad: walking the fields in order, mending each in turn, names the next one.
        var shape: Shape = Self.reshaped(shapes[2], name: "", sides: 3...7, mostCut: 9, sources: 0...2,
                                         prelocked: 2...2, mostLocked: 2, walk: 0...5, moves: 0...4, slack: 11,
                                         attempts: 0, ideas: [])
        let good: Shape = shapes[2]
        var named: [String] = []
        for step in 0..<11 {
            if case .shape(band: 2, reason: let reason)? = Self.shapeRefusal(2, shape) { named.append(reason) }
            switch step {
            case 0: shape = Self.reshaped(shape, name: good.name)
            case 1: shape = Self.reshaped(shape, sides: good.sides)
            case 2: shape = Self.reshaped(shape, mostCut: good.mostCut)
            case 3: shape = Self.reshaped(shape, sources: good.sources)
            case 4: shape = Self.reshaped(shape, prelocked: good.prelocked)
            case 5: shape = Self.reshaped(shape, mostLocked: good.mostLocked)
            case 6: shape = Self.reshaped(shape, walk: good.walk)
            case 7: shape = Self.reshaped(shape, moves: good.moves)
            case 8: shape = Self.reshaped(shape, slack: good.slack)
            case 9: shape = Self.reshaped(shape, attempts: good.attempts)
            default: shape = Self.reshaped(shape, ideas: good.ideas)
            }
        }
        #expect(named == ["name", "sides", "mostCut", "sources", "prelocked", "mostLocked", "walk", "moves", "slack",
                          "attempts", "ideas"])
        #expect(Self.shapeRefusal(2, shape) == nil)
        // A recipe wrong in every field, then mended in order; an earlier recipe before a later one.
        badRecipes[0] = Recipe(band: 1, position: 1, idea: .turn, note: "", search: -1)
        badRecipes[7] = Self.rewritten(recipes[7], band: 0)
        #expect(Self.manifestRefusal(recipes: badRecipes) == .recipe(index: 0, reason: "band"))
        badRecipes[0] = Recipe(band: 0, position: 1, idea: .turn, note: "", search: -1)
        #expect(Self.manifestRefusal(recipes: badRecipes) == .recipe(index: 0, reason: "position"))
        badRecipes[0] = Recipe(band: 0, position: 0, idea: .turn, note: "", search: -1)
        #expect(Self.manifestRefusal(recipes: badRecipes) == .recipe(index: 0, reason: "note"))
        badRecipes[0] = Recipe(band: 0, position: 0, idea: .turn, note: "n", search: -1)
        #expect(Self.manifestRefusal(recipes: badRecipes) == .recipe(index: 0, reason: "search"))
        badRecipes[0] = recipes[0]
        #expect(Self.manifestRefusal(recipes: badRecipes) == .recipe(index: 7, reason: "band"))
    }

    // MARK: Catalog (T-R03G2303-014)

    @Test func catalogHoldsOneHundredLevelsInOrder() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == Self.catalogID)
        #expect(catalog.seed == Self.standardSeed)
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            let id: String = Self.levelID(index)
            #expect(entry.index == index, "\(id)")
            #expect(entry.level.id == id)
            #expect(entry.band == index / 20, "\(id)")
            #expect(entry.world == index / 10 + 1, "\(id)")
            #expect(entry.tier == entry.world, "\(id)")
            #expect(entry.authored == (index % 20 < 2), "\(id)")
        }
        for band in 0..<5 {
            var slots: [Int] = []
            for place in 0..<20 { slots.append(catalog.entries[20 * band + place].slot) }
            #expect(Array(slots.prefix(2)) == [0, 1], "band index \(band)")
            #expect(slots.dropFirst(2).sorted() == Array(2...19), "band index \(band) slots \(slots)")
        }
    }

    @Test func levelsFitTheirBandShapes() throws {
        let catalog: Curriculum = try Self.catalog()
        let shapes: [Shape] = Self.specShapes()
        var freeCounts: [Int: Int] = [:]
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            let level: Level = entry.level
            let id: String = level.id
            let shape: Shape = shapes[index / 20]
            #expect(shape.sides.contains(level.width) && shape.sides.contains(level.height), "\(id) size")
            #expect(level.cuts.allSatisfy { (cut: Int) -> Bool in cut >= 0 && cut <= shape.mostCut }, "\(id) cuts")
            #expect(shape.sources.contains(level.sourceCount), "\(id) sources \(level.sourceCount)")
            let locks: Int = level.locked.count
            #expect(locks >= shape.prelocked.lowerBound && locks <= shape.mostLocked, "\(id) locks \(locks)")
            #expect(entry.repairs == locks - shape.prelocked.lowerBound, "\(id) repairs \(entry.repairs)")
            #expect(entry.repairs >= 0 && entry.repairs <= Compiler.maxRepairs, "\(id)")
            #expect(shape.moves.contains(entry.moveCount), "\(id) moves \(entry.moveCount)")
            #expect(entry.moveCount == entry.moves.count, "\(id)")
            #expect(level.budget == entry.moveCount + shape.slack, "\(id) budget \(level.budget)")
            #expect(!level.certifiedImpossible, "\(id) is flagged")
            #expect(entry.attempt >= 0, "\(id)")
            if !entry.authored { #expect(entry.attempt < shape.attempts, "\(id) attempt \(entry.attempt)") }
            let free: Int = level.freeSources.count
            #expect(entry.solutionCount == free, "\(id) solutions \(entry.solutionCount)")
            #expect(entry.work >= 2 && entry.work <= Compiler.workBudget, "\(id) work \(entry.work)")
            freeCounts[free, default: 0] += 1
        }
        #expect(freeCounts == [1: 72, 2: 28])
    }

    @Test func everyWitnessVerifies() throws {
        for entry in try Self.catalog().entries {
            let id: String = entry.level.id
            let witness: AuroraGeodeWitness = Curriculum.witness(entry)
            #expect(witness.target == entry.target && witness.moves == entry.moves, "\(id)")
            #expect(AuroraGeodeReplay.verify(entry.level, witness: witness), "\(id)")
            #expect(AuroraGeodeReference.aurora(entry.level, entry.target) == entry.level.targets, "\(id)")
            #expect(entry.moveCount <= entry.level.budget, "\(id)")
        }
    }

    /// Generated moves never decrease; equal move counts stand in the order of the "ag-key" fingerprint; the medians
    /// over all 20 levels of a band rise from 1 to 5.
    @Test func movesRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<5 {
            var moves: [Int] = []
            for place in 0..<20 { moves.append(catalog.entries[20 * band + place].moveCount) }
            medians.append(Self.median(moves))
            for place in 3..<20 {
                #expect(moves[place - 1] <= moves[place], "band index \(band) place \(place)")
                guard moves[place - 1] == moves[place] else { continue }
                let left: String = try Self.keyFingerprint(catalog.entries[20 * band + place - 1].level)
                let right: String = try Self.keyFingerprint(catalog.entries[20 * band + place].level)
                #expect(left < right, "band index \(band) place \(place) fingerprint order")
            }
        }
        #expect(medians == [1, 2, 3, 4, 5])
    }

    /// Palette and variety equal the shared planner's for the names, palettes and ranges of clarify Q5.
    @Test func paletteAndVarietyEqualThePlanner() throws {
        let catalog: Curriculum = try Self.catalog()
        let ranges: [VarietyRange] = [try VarietyRange(name: "causticGlow", lower: 0.8, upper: 1.2),
                                      try VarietyRange(name: "facetSheen", lower: 0.85, upper: 1.15),
                                      try VarietyRange(name: "shimmerPace", lower: 0.9, upper: 1.1)]
        let palettes: [String] = ["amethyst", "citrine", "quartz", "tourmaline", "obsidian"]
        let spec: VarietySpec = try VarietySpec(scope: "r03-g23", palettes: palettes, ranges: ranges)
        #expect(Compiler.varietySpec == spec)
        let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(spec, seed: Self.standardSeed, bands: 5,
                                                                         perBand: 20)
        try #require(planned.count == 100)
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    /// The model's attempts per band (the generated entries' `attempt` + 1) and the stored rejection sums.
    @Test func attemptsAndRejectionsEqualTheModel() throws {
        let catalog: Curriculum = try Self.catalog()
        var attempts: [Int] = [0, 0, 0, 0, 0]
        for index in 0..<100 where index % 20 >= 2 { attempts[index / 20] += catalog.entries[index].attempt + 1 }
        #expect(attempts == [236, 309, 197, 872, 2_482])
        var expected: [String: Int] = [:]
        expected["ambiguous"] = 2_918
        expected["duplicate"] = 1
        expected["invalidLevel"] = 15
        expected["outOfBand"] = 951
        expected["repeatGoal"] = 5
        expected["shape"] = 112
        expected["untaught"] = 4
        #expect(catalog.rejections == expected)
    }

    // MARK: Digest and load (T-R03G2303-020)

    /// Prints `PROBE curriculum-digest <hex>` and `PROBE curriculum-model-digest equal|differ`; compares with the pin
    /// only once it is set. Never records an issue while the pin reads "RECORD" (unlike the fixture file's `checkPin`).
    static func checkDigestPin(_ actual: String) {
        print("PROBE curriculum-digest \(actual)")
        print("PROBE curriculum-model-digest \(actual == modelCatalogDigest ? "equal" : "differ")")
        if pinnedCatalogDigest != "RECORD" {
            #expect(actual == pinnedCatalogDigest, "the catalog digest differs from its pin")
        }
    }

    @Test func digestIsPinned() throws {
        Self.checkDigestPin(try Self.catalog().digest)
    }

    /// The digest rebuilt from "aurora-geode" and one line "<fingerprint> <moveCount> <target line>" per entry, each
    /// ended by one LF; the first and the last line are the contract's.
    @Test func digestFollowsItsLineFormat() throws {
        let catalog: Curriculum = try Self.catalog()
        var lines: [String] = []
        for entry in catalog.entries {
            lines.append("\(entry.level.fingerprint) \(entry.moveCount) \(entry.target.line)")
        }
        #expect(lines[0] == "a4f88f089cb47c76e312770bc17270de1441bd417526a7b39a0b3e3619752dd1 2 1.2/4")
        #expect(lines[99]
            == "4e4ff147b9b07714d56d733a6107ce0c132c9c894d61a29fdcf5ab510b23b1bf 6 5.2/4,1.2/6,6.3/3")
        let text: String = "aurora-geode\n" + lines.joined(separator: "\n") + "\n"
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
    }

    @Test func encodedEqualsTheResourceBytes() throws {
        let catalog: Curriculum = try Self.catalog()
        let bytes: Data = try Curriculum.resourceBytes()
        let encoded: Data = catalog.encoded()
        #expect(encoded == bytes, "the resource is not the canonical encoding of its catalog")
        #expect(bytes.last == 0x0A)
        #expect(bytes.filter { (byte: UInt8) -> Bool in byte == 0x0A }.count == 1)
        #expect(!bytes.contains(0x0D))
        #expect(try Curriculum.decode(encoded) == catalog)
    }

    /// `load()` once; the seconds are printed for `load-measure`, never asserted.
    @Test func loadTimeIsPrinted() throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let catalog: Curriculum = try Curriculum.load()
        let elapsed: Duration = clock.now - started
        print("PROBE load seconds=\(AuroraGeodeOracleTests.seconds(elapsed)) entries=\(catalog.entries.count)")
        #expect(catalog.entries.count == 100)
    }

    @Test func firstBandCompiledTwiceGivesEqualBytes() throws {
        let standard: Manifest = Manifest.standard
        let first: [Entry] = try Compiler.compileBand(standard, band: 0)
        let second: [Entry] = try Compiler.compileBand(standard, band: 0)
        #expect(first.count == 20)
        let left: Data = Curriculum(id: standard.id, seed: standard.seed, entries: first, rejections: [:]).encoded()
        let right: Data = Curriculum(id: standard.id, seed: standard.seed, entries: second, rejections: [:]).encoded()
        #expect(left == right)
    }

    /// The seed + 1 (contracts/compiler.md §Fixtures): slot 2 of band index 0 with nothing seen is accepted at
    /// attempt 0 with target 2.2/6 (standard seed: attempt 4, another target); recipe 0 is `ambiguous`, so the band
    /// throws.
    @Test func anotherSeedGivesAnotherLevel() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try Manifest(id: standard.id, seed: standard.seed + 1, shapes: standard.shapes,
                                           authored: standard.authored)
        let fresh: Entry = try Compiler.compileSlot(other, band: 0, slot: 2, seen: [], goals: [:])
        #expect(fresh.attempt == 0)
        #expect(fresh.target.line == "2.2/6")
        #expect(fresh.slot == 2 && fresh.band == 0 && fresh.index == 2)
        let usual: Entry = try Compiler.compileSlot(standard, band: 0, slot: 2, seen: [], goals: [:])
        #expect(usual.attempt == 4)
        #expect(usual.target.line == "3.3/2")
        let refused: Failure? = Self.refusal { () throws(Failure) -> Void in
            _ = try Compiler.compileBand(other, band: 0)
        }
        #expect(refused == .recipe(index: 0, reason: "ambiguous"))
    }

    // MARK: Teaching (T-R03G2303-026)

    /// One row of spec §Authored levels with its witness.
    struct AuthoredRow {
        let id: String
        let size: String
        let cuts: String
        let start: String
        let locked: String
        let targets: String
        let moves: Int
        let budget: Int
        let witness: String
    }

    /// The ten rows of spec §Authored levels.
    static func authoredRows() -> [AuthoredRow] {
        var rows: [AuthoredRow] = []
        rows.append(AuthoredRow(id: "ag-001", size: "5x4", cuts: "0,0,0,0", start: "1.1/0", locked: "-",
                                targets: "0,0,0,0,7,0,0,0", moves: 2, budget: 5, witness: "s0 turn 4, s0 step 2"))
        rows.append(AuthoredRow(id: "ag-002", size: "4x4", cuts: "0,0,0,0", start: "1.1/6", locked: "-",
                                targets: "6,0,4,0,0,0,1,0", moves: 1, budget: 4, witness: "s0 turn 0"))
        rows.append(AuthoredRow(id: "ag-021", size: "5x4", cuts: "0,0,0,0", start: "2.3/3,2.2/7", locked: "-",
                                targets: "3,0,5,0,7,0,5,0", moves: 2, budget: 5, witness: "s0 turn 0, s1 turn 4"))
        rows.append(AuthoredRow(id: "ag-022", size: "5x5", cuts: "0,0,0,0", start: "2.4/0,4.3/7", locked: "1",
                                targets: "6,0,1,0,2,0,5,0", moves: 3, budget: 6,
                                witness: "s0 turn 4, s0 step 7, s0 step 7"))
        rows.append(AuthoredRow(id: "ag-041", size: "7x5", cuts: "1,1,1,0", start: "1.2/7,1.4/1", locked: "0",
                                targets: "4,1,3,4,0,1,3,0", moves: 3, budget: 6,
                                witness: "s1 turn 2, s1 step 7, s1 step 7"))
        rows.append(AuthoredRow(id: "ag-042", size: "7x5", cuts: "1,2,1,2", start: "1.2/5,4.4/5", locked: "-",
                                targets: "1,0,6,4,3,6,4,0", moves: 3, budget: 6,
                                witness: "s1 turn 1, s1 step 4, s1 step 5"))
        rows.append(AuthoredRow(id: "ag-061", size: "4x5", cuts: "1,2,1,1", start: "1.1/1,2.1/7,3.4/7", locked: "2",
                                targets: "6,4,1,7,7,6,1,1", moves: 4, budget: 6,
                                witness: "s0 turn 4, s1 turn 3, s1 step 1, s1 step 3"))
        rows.append(AuthoredRow(id: "ag-062", size: "6x6", cuts: "1,2,2,1", start: "2.3/4,5.4/2,4.3/4",
                                locked: "0,2", targets: "2,0,4,1,2,4,0,1", moves: 4, budget: 6,
                                witness: "s1 turn 0, s1 step 3, s1 step 4, s1 step 5"))
        rows.append(AuthoredRow(id: "ag-081", size: "8x5", cuts: "1,1,2,2", start: "3.1/3,7.2/2,7.4/3", locked: "1",
                                targets: "5,2,6,0,0,7,5,7", moves: 5, budget: 7,
                                witness: "s0 turn 5, s0 step 4, s2 turn 7, s2 step 5, s2 step 6"))
        rows.append(AuthoredRow(id: "ag-082", size: "5x6", cuts: "2,2,1,2", start: "1.4/4,3.5/3,4.4/1",
                                locked: "0,2", targets: "1,7,2,3,6,0,0,0", moves: 5, budget: 7,
                                witness: "s1 turn 2, s1 step 5, s1 step 5, s1 step 6, s1 step 7"))
        return rows
    }

    /// The ideas a level uses, from the use conditions of spec §Ideas and the plain reference.
    static func plainIdeas(_ level: Level, target: Setting, moves: [AuroraGeodeEdit]) -> Set<Idea> {
        var used: Set<Idea> = []
        var steps: [Int: Int] = [:]
        for edit in moves {
            switch edit.kind {
            case .turn: used.insert(.turn)
            case .step: steps[edit.source, default: 0] += 1
            }
        }
        for (_, count) in steps where count >= 4 { used.insert(.trek) }
        var owners: [String: Set<Int>] = [:]
        let fans: [[[Int]]] = AuroraGeodeReference.exits(level, target)
        for source in 0..<fans.count {
            for band in 0..<fans[source].count {
                let facets: [Int] = fans[source][band]
                if facets.count >= 2 { used.insert(.spill) }
                for facet in facets { owners["\(facet).\(band)", default: []].insert(source) }
            }
        }
        for (_, sources) in owners where sources.count >= 2 { used.insert(.overlap) }
        let sourceCount: Int = level.aims.count
        if sourceCount - level.locked.count == 2 { used.insert(.twin) }
        if !level.locked.isEmpty { used.insert(.anchor) }
        var cutCorners: Int = 0
        for cut in level.cuts where cut > 0 { cutCorners += 1 }
        if cutCorners >= 1 { used.insert(.bevel) }
        if cutCorners == 4 { used.insert(.prism) }
        if sourceCount == 3 { used.insert(.trio) }
        if max(level.width, level.height) >= 8 { used.insert(.wide) }
        return used
    }

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let rows: [AuthoredRow] = Self.authoredRows()
        let notes: [String] = Self.specNotes()
        for item in 0..<10 {
            let row: AuthoredRow = rows[item]
            let entry: Entry = catalog.entries[20 * (item / 2) + item % 2]
            let level: Level = entry.level
            #expect(level.id == row.id)
            #expect(entry.authored && entry.slot == item % 2, "\(row.id)")
            #expect(entry.idea == Self.ideaOrder[item], "\(row.id)")
            #expect(entry.note == notes[item], "\(row.id)")
            #expect((1...80).contains(entry.note?.count ?? 0), "\(row.id)")
            #expect(entry.attempt == Self.specSearch[item], "\(row.id)")
            #expect("\(level.width)x\(level.height)" == row.size, "\(row.id)")
            #expect(Self.listText(level.cuts) == row.cuts, "\(row.id)")
            #expect(level.startSetting.line == row.start, "\(row.id)")
            #expect(Self.listText(level.locked) == row.locked, "\(row.id)")
            #expect(Self.listText(level.targets) == row.targets, "\(row.id)")
            #expect(entry.moveCount == row.moves, "\(row.id)")
            #expect(level.budget == row.budget, "\(row.id)")
            #expect(Self.editsText(entry.moves) == row.witness, "\(row.id)")
            let used: Set<Idea> = Compiler.ideas(level, witness: Curriculum.witness(entry))
            #expect(used.contains(Self.ideaOrder[item]), "\(row.id) lacks its idea")
            if item % 2 == 0 {
                #expect(!used.contains(Self.ideaOrder[item + 1]), "\(row.id) uses the band's second idea")
            }
        }
        for index in 0..<100 where index % 20 >= 2 {
            let entry: Entry = catalog.entries[index]
            #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
        }
    }

    /// No level uses an idea before the band that introduces it; the compiler's ideas equal the plain ones; the model's
    /// number of levels per idea.
    @Test func ideasAreTaughtBeforeTheyAreUsed() throws {
        let catalog: Curriculum = try Self.catalog()
        var counts: [Idea: Int] = [:]
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            let id: String = entry.level.id
            let used: Set<Idea> = Compiler.ideas(entry.level, witness: Curriculum.witness(entry))
            let plain: Set<Idea> = Self.plainIdeas(entry.level, target: entry.target, moves: entry.moves)
            #expect(used == plain, "\(id) ideas \(Self.names(used)) plain \(Self.names(plain))")
            let taught: Set<Idea> = Set(Self.ideaOrder.prefix(2 * (index / 20) + 2))
            #expect(plain.isSubset(of: taught), "\(id) uses \(Self.names(plain.subtracting(taught))) early")
            for idea in plain { counts[idea, default: 0] += 1 }
        }
        let expected: [Idea: Int] = [.turn: 88, .spill: 89, .twin: 28, .anchor: 72, .bevel: 60, .prism: 25, .trio: 40,
                                     .overlap: 24, .wide: 6, .trek: 10]
        for idea in Self.ideaOrder { #expect(counts[idea] == expected[idea], "\(idea.rawValue)") }
    }
}

// MARK: - Tampered resources (T-R03G2303-028)

/// The 35 tampers of contracts/catalog-resource.md §Tests, one case each, in the order of the steps.
enum AuroraGeodeTamper: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case notJSON
    case missingEntries
    case unknownEditKind
    case uppercaseSeed
    case schemaZero
    case schemaTwo
    case anotherID
    case ninetyNineEntries
    case oneHundredAndOneEntries
    case exchangedBands
    case indexOutOfPlace
    case shortLevelID
    case solvedStart
    case sideEleven
    case absentFacetTarget
    case flaggedLevel
    case lockRemoved
    case unparsableTarget
    case targetSourceCount
    case lockedSourceMoved
    case anotherAurora
    case lastEditDropped
    case lastEditFirst
    case editOnLockedSource
    case moveCountRaised
    case budgetBelowMoves
    case unknownIdea
    case generatedMarkedAuthored
    case noteMissing
    case anotherReason
    case secondBreakingEdit
    case copiedLevel
    case mirroredLevel
    case digestDigit
    case budgetRaisedWithOldDigest

    /// The step 0 … 17 that must refuse the tamper.
    var step: Int {
        switch self {
        case .notJSON, .missingEntries, .unknownEditKind, .uppercaseSeed: return 0
        case .schemaZero, .schemaTwo: return 1
        case .anotherID: return 2
        case .ninetyNineEntries, .oneHundredAndOneEntries: return 3
        case .exchangedBands: return 4
        case .indexOutOfPlace, .shortLevelID: return 5
        case .solvedStart, .sideEleven, .absentFacetTarget: return 6
        case .flaggedLevel: return 7
        case .lockRemoved: return 8
        case .unparsableTarget, .targetSourceCount, .lockedSourceMoved, .anotherAurora: return 9
        case .lastEditDropped, .lastEditFirst, .editOnLockedSource: return 10
        case .moveCountRaised: return 11
        case .budgetBelowMoves: return 12
        case .unknownIdea: return 13
        case .generatedMarkedAuthored, .noteMissing: return 14
        case .anotherReason, .secondBreakingEdit: return 15
        case .copiedLevel, .mirroredLevel: return 16
        case .digestDigit, .budgetRaisedWithOldDigest: return 17
        }
    }

    /// The public error the tamper must give.
    var error: AuroraGeodeCurriculumError {
        switch self {
        case .schemaZero: return .schema(0)
        case .schemaTwo: return .schema(2)
        case .digestDigit, .budgetRaisedWithOldDigest: return .digest
        default: return .resource
        }
    }

    /// Whether the copy carries the digest recomputed from its own tree: every one that holds entries, but for S17.
    var recomputesDigest: Bool {
        switch self {
        case .notJSON, .missingEntries, .digestDigit, .budgetRaisedWithOldDigest: return false
        default: return true
        }
    }

    var testDescription: String { "S\(step) \(rawValue)" }
}

/// The stored document as an editable JSON tree. The variety record, the one field with fractional numbers, is kept as
/// numbers, so an unchanged tree re-encodes byte for byte.
struct AuroraGeodeStoredTree: Codable, Sendable {
    /// A coding key of any name.
    struct Key: CodingKey {
        let stringValue: String
        var intValue: Int? { nil }
        init(_ name: String) { stringValue = name }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { return nil }
    }

    /// One stored entry.
    struct Item: Codable, Sendable {
        var fields: [String: StoredJSONValue]
        var variety: [String: Double]

        init(from decoder: any Decoder) throws {
            let container: KeyedDecodingContainer<Key> = try decoder.container(keyedBy: Key.self)
            fields = [:]
            variety = try container.decode([String: Double].self, forKey: Key("variety"))
            for key in container.allKeys where key.stringValue != "variety" {
                fields[key.stringValue] = try container.decode(StoredJSONValue.self, forKey: key)
            }
        }

        func encode(to encoder: any Encoder) throws {
            var container: KeyedEncodingContainer<Key> = encoder.container(keyedBy: Key.self)
            for (name, value) in fields { try container.encode(value, forKey: Key(name)) }
            try container.encode(variety, forKey: Key("variety"))
        }

        /// The level object's fields.
        var level: [String: StoredJSONValue] {
            get {
                if case .object(let fields)? = fields["level"] { return fields }
                return [:]
            }
            set { fields["level"] = .object(newValue) }
        }
    }

    var fields: [String: StoredJSONValue]
    /// The entries; nil writes no `entries` key at all.
    var entries: [Item]?

    init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<Key> = try decoder.container(keyedBy: Key.self)
        fields = [:]
        entries = try container.decode([Item].self, forKey: Key("entries"))
        for key in container.allKeys where key.stringValue != "entries" {
            fields[key.stringValue] = try container.decode(StoredJSONValue.self, forKey: key)
        }
    }

    func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<Key> = encoder.container(keyedBy: Key.self)
        for (name, value) in fields { try container.encode(value, forKey: Key(name)) }
        if let entries { try container.encode(entries, forKey: Key("entries")) }
    }

    /// The digest of the tree's own content: per entry the hash of the level's canonical bytes (which a level that no
    /// longer decodes has too), the move count and the target text.
    func ownDigest() throws -> String {
        var text: String = ""
        if case .string(let id)? = fields["id"] { text = id + "\n" }
        for item in entries ?? [] {
            let level: Data = try CanonicalJSON.data(StoredJSONValue.object(item.level))
            text += StableHash.sha256Hex(Array(level))
            if case .int(let count)? = item.fields["moveCount"] { text += " \(count)" }
            if case .string(let target)? = item.fields["target"] { text += " " + target }
            text += "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }
}

extension AuroraGeodeCurriculumTests {
    typealias Tree = AuroraGeodeStoredTree

    /// The tree value of a list of integers.
    static func value(_ numbers: [Int]) -> StoredJSONValue {
        var items: [StoredJSONValue] = []
        for number in numbers { items.append(.int(number)) }
        return .array(items)
    }

    /// The tree value of an edit: {"direction", "kind", "source"}.
    static func value(_ edit: AuroraGeodeEdit) -> StoredJSONValue {
        var fields: [String: StoredJSONValue] = [:]
        fields["direction"] = .int(edit.direction)
        fields["kind"] = .string(edit.kind.rawValue)
        fields["source"] = .int(edit.source)
        return .object(fields)
    }

    /// The tree value of a witness.
    static func value(_ edits: [AuroraGeodeEdit]) -> StoredJSONValue {
        var items: [StoredJSONValue] = []
        for edit in edits { items.append(value(edit)) }
        return .array(items)
    }

    /// The tree value of a contrast: {"move", "reason"}.
    static func contrastValue(_ move: AuroraGeodeEdit, reason: String) -> StoredJSONValue {
        var fields: [String: StoredJSONValue] = [:]
        fields["move"] = value(move)
        fields["reason"] = .string(reason)
        return .object(fields)
    }

    /// The edits from the target after which it no longer lights the aurora, in the order of the puzzle's moves, each
    /// with the text of its own judgement.
    static func breakingEdits(_ entry: Entry) -> [(move: AuroraGeodeEdit, reason: String)] {
        let puzzle: AuroraGeodePuzzle = AuroraGeodePuzzle(level: entry.level)
        var result: [(move: AuroraGeodeEdit, reason: String)] = []
        for move in puzzle.moves(in: entry.target) {
            guard let after = puzzle.apply(move, to: entry.target) else { continue }
            let judgement: AuroraGeodeJudgement = AuroraGeodeCrystal.physicalJudge(entry.level, after)
            if judgement != .solved { result.append((move: move, reason: judgement.canonicalText)) }
        }
        return result
    }

    /// `level` mirrored left to right, written out by hand: x becomes width − x, compass direction d becomes 4 − d (mod
    /// 8), the cuts NE and NW and the cuts SW and SE change places, and the band order of every mask reverses.
    static func mirrored(_ level: Level, id: String) throws -> Level {
        var xs: [Int] = []
        for x in level.sourceX { xs.append(level.width - x) }
        var aims: [Int] = []
        for aim in level.aims { aims.append((12 - aim) % 8) }
        let cuts: [Int] = [level.cuts[1], level.cuts[0], level.cuts[3], level.cuts[2]]
        var targets: [Int] = Array(repeating: 0, count: 8)
        for facet in 0..<8 {
            let mask: Int = level.targets[facet]
            let reversed: Int = ((mask & 1) << 2) | (mask & 2) | ((mask >> 2) & 1)
            targets[(12 - facet) % 8] = reversed
        }
        return try Level(id: id, width: level.width, height: level.height, cuts: cuts, sourceX: xs,
                         sourceY: level.sourceY, aims: aims, locked: level.locked, targets: targets,
                         budget: level.budget)
    }

    /// The bytes of `tamper` applied to a copy of the stored tree.
    static func tampered(_ tamper: AuroraGeodeTamper, catalog: Curriculum, stored: Data) throws -> Data {
        if tamper == .notJSON { return Data("not a catalog\n".utf8) }
        var tree: Tree = try JSONDecoder().decode(Tree.self, from: stored)
        var items: [Tree.Item] = try #require(tree.entries)
        try #require(items.count == 100)
        try change(&tree, &items, tamper, catalog: catalog)
        tree.entries = tamper == .missingEntries ? nil : items
        if tamper.recomputesDigest { tree.fields["digest"] = .string(try tree.ownDigest()) }
        return try CanonicalJSON.data(tree)
    }

    /// Applies `tamper` to the document's fields (`tree`) or entries (`items`).
    static func change(_ tree: inout Tree, _ items: inout [Tree.Item], _ tamper: AuroraGeodeTamper,
                       catalog: Curriculum) throws {
        switch tamper {
        case .notJSON, .missingEntries:
            break
        case .unknownEditKind:
            var edit: [String: StoredJSONValue] = ["direction": .int(4), "source": .int(0)]
            edit["kind"] = .string("slide")
            items[0].fields["moves"] = .array([.object(edit), value(catalog.entries[0].moves[1])])
        case .uppercaseSeed:
            tree.fields["seed"] = .string("0000C05BE896F1C7")
        case .schemaZero:
            tree.fields["schema"] = .int(0)
        case .schemaTwo:
            tree.fields["schema"] = .int(2)
        case .anotherID:
            tree.fields["id"] = .string("aurora-geodes")
        case .ninetyNineEntries:
            items.removeLast()
        case .oneHundredAndOneEntries:
            items.append(items[99])
        case .exchangedBands:
            items[19].fields["band"] = .int(1)
            items[20].fields["band"] = .int(0)
        case .indexOutOfPlace:
            items[4].fields["index"] = .int(5)
        case .shortLevelID:
            items[0].level["id"] = .string("ag-1")
        default:
            try changeEntry(&items, tamper, catalog: catalog)
            if tamper == .digestDigit {
                let digit: String = catalog.digest.hasPrefix("0") ? "1" : "0"
                tree.fields["digest"] = .string(digit + String(catalog.digest.dropFirst()))
            }
        }
    }

    /// Applies a tamper of the steps S6 … S17 to one entry (S17's digest digit changes none).
    static func changeEntry(_ items: inout [Tree.Item], _ tamper: AuroraGeodeTamper, catalog: Curriculum) throws {
        let entries: [Entry] = catalog.entries
        switch tamper {
        case .solvedStart:
            let source: AuroraGeodeSource = entries[0].target.sources[0]
            items[0].level["sourceX"] = value([source.x])
            items[0].level["sourceY"] = value([source.y])
            items[0].level["aims"] = value([source.aim])
        case .sideEleven:
            items[0].level["width"] = .int(11)
        case .absentFacetTarget:
            // ag-001 has no cut, so the NE facet (compass index 1) is absent.
            var targets: [Int] = entries[0].level.targets
            targets[1] = 1
            items[0].level["targets"] = value(targets)
        case .flaggedLevel:
            items[49].level["certifiedImpossible"] = .bool(true)
        case .lockRemoved:
            items[60].level["locked"] = value([] as [Int])
        case .unparsableTarget:
            items[0].fields["target"] = .string("west")
        case .targetSourceCount:
            items[0].fields["target"] = .string("1.2/4,2.2/4")
        case .lockedSourceMoved:
            // ag-022 locks s1 at 4.3/7; its target is 4.2/4,4.3/7.
            items[21].fields["target"] = .string("4.2/4,4.3/6")
        case .anotherAurora:
            items[0].fields["target"] = .string("1.2/0")
        case .lastEditDropped:
            let kept: [AuroraGeodeEdit] = Array(entries[21].moves.dropLast())
            items[21].fields["moves"] = value(kept)
            items[21].fields["moveCount"] = .int(kept.count)
        case .lastEditFirst:
            // ag-082 is entry 81; its last edit steps s1 southeast, from the start onto the locked s2 at (4, 4).
            let moves: [AuroraGeodeEdit] = entries[81].moves
            items[81].fields["moves"] = value([moves[moves.count - 1]] + moves.dropLast())
        case .editOnLockedSource:
            var moves: [AuroraGeodeEdit] = entries[21].moves
            moves[0] = AuroraGeodeEdit(source: 1, kind: .turn, direction: 4)
            items[21].fields["moves"] = value(moves)
        case .moveCountRaised:
            items[20].fields["moveCount"] = .int(entries[20].moveCount + 1)
        case .budgetBelowMoves:
            items[20].level["budget"] = .int(1)
        case .unknownIdea:
            items[0].fields["idea"] = .string("glow")
        case .generatedMarkedAuthored:
            items[2].fields["authored"] = .bool(true)
        case .noteMissing:
            items[0].fields["note"] = nil
        case .anotherReason:
            items[0].fields["contrast"] = contrastValue(entries[0].contrast.move, reason: "stray:0.0")
        case .secondBreakingEdit:
            let breaking: [(move: AuroraGeodeEdit, reason: String)] = breakingEdits(entries[0])
            try #require(breaking.count >= 2)
            try #require(breaking[0].move == entries[0].contrast.move)
            items[0].fields["contrast"] = contrastValue(breaking[1].move, reason: breaking[1].reason)
        case .copiedLevel:
            var level: [String: StoredJSONValue] = items[2].level
            level["id"] = .string("ag-004")
            items[3] = items[2]
            items[3].level = level
            items[3].fields["index"] = .int(3)
        case .mirroredLevel:
            try placeMirrored(&items, of: entries[62])
        case .budgetRaisedWithOldDigest:
            items[2].level["budget"] = .int(entries[2].level.budget + 1)
        default:
            break
        }
    }

    /// Puts the mirrored ag-063 in place of ag-064, with target, witness and contrast from a solve of the mirrored
    /// level.
    static func placeMirrored(_ items: inout [Tree.Item], of entry: Entry) throws {
        let level: Level = try mirrored(entry.level, id: "ag-064")
        guard case .solved(let found) = try AuroraGeodeSolver.solve(level), let contrast = found.contrast else {
            Issue.record("the mirrored ag-063 is not solved")
            return
        }
        // contracts/compiler.md §Fixtures, "ag-063 mirrored".
        #expect(found.target.line == "4.2/4,1.3/5,3.4/1")
        #expect(found.moveCount == 4)
        #expect(editsText([contrast.move]) == "s0 turn 0")
        #expect(contrast.reason.canonicalText == "dark:2.0")
        items[63].fields["level"] = StoredJSONValue(trustedJSON: level.canonicalData())
        items[63].fields["target"] = .string(found.target.line)
        items[63].fields["moves"] = value(found.moves)
        items[63].fields["moveCount"] = .int(found.moveCount)
        items[63].fields["contrast"] = contrastValue(contrast.move, reason: contrast.reason.canonicalText)
    }

    /// The untouched tree re-encodes to the stored bytes, carries its own digest and decodes; so each tamper differs
    /// from the resource only by its change and its digest.
    @Test func untouchedTreeDecodes() throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = try Curriculum.resourceBytes()
        let tree: Tree = try JSONDecoder().decode(Tree.self, from: stored)
        let bytes: Data = try CanonicalJSON.data(tree)
        #expect(bytes == stored)
        #expect(try tree.ownDigest() == catalog.digest)
        #expect(tree.fields["digest"] == .string(catalog.digest))
        #expect(Curriculum.refusal(of: bytes) == nil)
        #expect(try Curriculum.decode(bytes) == catalog)
    }

    /// The number of tampers per step, 35 in all.
    @Test func tampersCoverEveryStep() {
        var counts: [Int] = Array(repeating: 0, count: 18)
        for tamper in AuroraGeodeTamper.allCases { counts[tamper.step] += 1 }
        #expect(counts == [4, 2, 1, 2, 1, 2, 3, 1, 1, 4, 3, 1, 1, 1, 2, 2, 2, 2])
        #expect(AuroraGeodeTamper.allCases.count == 35)
    }

    @Test(arguments: AuroraGeodeTamper.allCases)
    func tamperedResourceIsRefusedAtItsStep(tamper: AuroraGeodeTamper) throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = try Curriculum.resourceBytes()
        let data: Data = try Self.tampered(tamper, catalog: catalog, stored: stored)
        #expect(data != stored, "the tamper changes nothing")
        let found: Failure? = Self.refusal { () throws(Failure) -> Void in
            _ = try Curriculum.decode(data)
        }
        #expect(found == tamper.error, "\(String(describing: found))")
        let step: String? = Curriculum.refusal(of: data)
        #expect(step == "S\(tamper.step)", "refused at \(step ?? "no step")")
    }

    /// The target text is read strictly: a text whose setting reads the same but is written otherwise is refused at S9.
    @Test func targetTextIsStrict() throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = try Curriculum.resourceBytes()
        try #require(catalog.entries[0].target.line == "1.2/4")
        for text in ["01.2/4", "+1.2/4", "1.2/4 ", "1.2/4,", "1.2/04", ""] {
            var tree: Tree = try JSONDecoder().decode(Tree.self, from: stored)
            tree.entries?[0].fields["target"] = .string(text)
            tree.fields["digest"] = .string(try tree.ownDigest())
            let step: String? = Curriculum.refusal(of: try CanonicalJSON.data(tree))
            #expect(step == "S9", "\"\(text)\" refused at \(step ?? "no step")")
        }
    }
}
