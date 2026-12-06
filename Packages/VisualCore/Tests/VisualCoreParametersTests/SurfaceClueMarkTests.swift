// SurfaceClueMarkTests — feature R03-G07-07 lift L1 (contracts/guide.md §VisualCoreParameters): `SurfaceClueMark`
// stores its three fields unchanged and equality is field equality (a different name, shape or pattern alone makes
// two marks unequal); `CluePattern.spokenName` gives the fixed word of each of the four patterns, distinct across
// `CluePattern.allCases`.
import Foundation
import Testing
@testable import VisualCoreParameters

@Suite struct SurfaceClueMarkTests {
    /// A reference mark.
    static let mark = SurfaceClueMark(shape: .triangle, pattern: .stripes, name: "triangles")

    @Test func initStoresTheThreeFields() {
        let mark = Self.mark
        #expect(mark.shape == .triangle)
        #expect(mark.pattern == .stripes)
        #expect(mark.name == "triangles")
    }

    @Test func equalityIsFieldEquality() {
        #expect(Self.mark == SurfaceClueMark(shape: .triangle, pattern: .stripes, name: "triangles"))
        #expect(Self.mark != SurfaceClueMark(shape: .triangle, pattern: .stripes, name: "circles"))
        #expect(Self.mark != SurfaceClueMark(shape: .circle, pattern: .stripes, name: "triangles"))
        #expect(Self.mark != SurfaceClueMark(shape: .triangle, pattern: .dots, name: "triangles"))
    }

    @Test func spokenNameOfEveryPattern() {
        let expected: [CluePattern: String] = [
            .solid: "solid", .stripes: "stripes", .dots: "dots", .crosshatch: "crosshatch"
        ]
        #expect(expected.count == CluePattern.allCases.count)
        for pattern in CluePattern.allCases {
            #expect(pattern.spokenName == expected[pattern])
        }
        #expect(Set(CluePattern.allCases.map(\.spokenName)).count == CluePattern.allCases.count)
    }
}
