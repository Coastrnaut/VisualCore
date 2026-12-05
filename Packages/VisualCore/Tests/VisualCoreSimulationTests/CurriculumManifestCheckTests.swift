// CurriculumManifestCheckTests — feature R03-G06-03 T-R03G0603-023 and T-024 (convergence; Principle XIII reuse).
// The shared manifest check keeps the six curriculum games' order (band count, authored count, first bad shape,
// first bad recipe) and returns quietly when everything passes; the digest overload equals the hand-built line list.
// Test data uses explicit types and plain loops (CI type-check rule); typed errors are caught with a plain catch.
import Testing
import VisualCoreSimulation

/// The cases every curriculum game's error enum has, satisfying the protocol as enum cases.
private enum ManifestTestError: CurriculumManifestFailure, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
}

/// The first problem of a check over `shapes` and `recipes` (a negative value is a problem named "neg.<value>"),
/// with 3 bands and 2 authored recipes per band; nil when the check passes.
private func firstProblem(_ shapes: [Int], _ recipes: [Int]) -> ManifestTestError? {
    do throws(ManifestTestError) {
        try CurriculumManifestCheck.validate(
            shapes: shapes, authored: recipes, bandCount: 3, authoredPerBand: 2, as: ManifestTestError.self,
            shapeProblem: { (value: Int) -> String? in value < 0 ? "neg.\(value)" : nil },
            recipeProblem: { (value: Int) -> String? in value < 0 ? "neg.\(value)" : nil })
        return nil
    } catch {
        return error
    }
}

@Suite struct CurriculumManifestCheckTests {
    @Test func validManifestPasses() {
        #expect(firstProblem([1, 2, 3], [1, 2, 3, 4, 5, 6]) == nil)
    }

    @Test func countsComeFirstInOrder() {
        #expect(firstProblem([1, 2], [1, 2, 3, 4, 5, 6]) == .manifest("shapes"))
        #expect(firstProblem([1, 2], [1]) == .manifest("shapes"))
        #expect(firstProblem([-1, 2, 3], [1]) == .manifest("authored"))
        #expect(firstProblem([1, 2, 3], [1, 2, 3, 4, 5, 6, 7]) == .manifest("authored"))
    }

    @Test func firstBadShapeBeforeAnyRecipe() {
        #expect(firstProblem([1, -2, -3], [-1, 2, 3, 4, 5, 6]) == .shape(band: 1, reason: "neg.-2"))
    }

    @Test func firstBadRecipeByIndex() {
        #expect(firstProblem([1, 2, 3], [1, 2, 3, -4, -5, 6]) == .recipe(index: 3, reason: "neg.-4"))
    }

    @Test func digestOverloadEqualsTheLineList() {
        let values: [Int] = [7, 0, 42]
        var lines: [String] = []
        for value in values { lines.append("v " + String(value)) }
        let expected: String = CurriculumText.catalogDigest(id: "cat", lines: lines)
        let digest: String = CurriculumText.catalogDigest(id: "cat", entries: values) { (value: Int) -> String in
            "v " + String(value)
        }
        #expect(digest == expected)
        let empty: String = CurriculumText.catalogDigest(id: "cat", entries: [Int]()) { (value: Int) -> String in
            String(value)
        }
        #expect(empty == CurriculumText.catalogDigest(id: "cat", lines: []))
    }
}
