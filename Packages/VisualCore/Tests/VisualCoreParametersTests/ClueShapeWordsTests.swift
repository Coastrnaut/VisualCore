// ClueShapeWordsTests — feature R03-G08-07 lift N1 (contracts/guide.md §N1, task T-R03G0807-003):
// `ClueShape.spokenName` gives the fixed word of each of the eight shapes in raw-value order, non-empty and distinct
// across `ClueShape.allCases`; `SurfaceClueMark(shape:pattern:)` equals `SurfaceClueMark(shape:pattern:name:)` with
// "<shape word>, <pattern word>" for all 32 shape and pattern pairs.
import Foundation
import Testing
@testable import VisualCoreParameters

@Suite struct ClueShapeWordsTests {
    /// The expected words, indexed by raw value.
    static let words = ["circle", "square", "triangle", "diamond", "hexagon", "plus", "ring", "star"]

    @Test func spokenNameOfEveryShapeInRawOrder() {
        #expect(Self.words.count == ClueShape.allCases.count)
        for (index, word) in Self.words.enumerated() {
            let shape = ClueShape(rawValue: index)
            #expect(shape != nil)
            #expect(shape?.spokenName == word)
        }
    }

    @Test func spokenNamesAreNonEmptyAndDistinct() {
        for shape in ClueShape.allCases {
            #expect(!shape.spokenName.isEmpty)
        }
        #expect(Set(ClueShape.allCases.map(\.spokenName)).count == ClueShape.allCases.count)
    }

    @Test func composedInitMatchesExplicitNameForAllPairs() {
        var pairs = 0
        for shape in ClueShape.allCases {
            for pattern in CluePattern.allCases {
                let word = Self.words[shape.rawValue] + ", " + pattern.spokenName
                let mark = SurfaceClueMark(shape: shape, pattern: pattern)
                #expect(mark == SurfaceClueMark(shape: shape, pattern: pattern, name: word))
                #expect(mark.name == word)
                pairs += 1
            }
        }
        #expect(pairs == 32)
    }
}
