// SurfaceClueTests — feature R03-F08 T-R03F08-008 (US5; FR-R03F08-009; spec clarification Q3): the dominant-axis tie
// order x, y, z (exact ties, a diagonal tie, a zero normal, negative components); each of the 4 axis cases (x, y, z
// dominant and a diagonal tie) against hand-computed cells; p = 2 · fract(q / cell) − 1 within −1…1 over a grid;
// coverage equal to ClueReference.coverage at the computed cell for every shape × pattern over a grid; and coverage 0
// with the cell (0, 0) for a cell size ≤ 0 or non-finite and for a non-finite position.
import Foundation
import Testing
@testable import VisualCoreParameters

@Suite struct SurfaceClueTests {
    /// A position whose three components give distinct cells at cell size 0.5.
    static let position = SIMD3<Double>(0.3, -0.7, 1.1)
    /// The normals of the 4 axis cases: x, y and z dominant, and a diagonal tie of x and y (x wins).
    static let normals: [SIMD3<Double>] = [
        SIMD3(1, 0.2, 0.1), SIMD3(0.1, 1, 0.2), SIMD3(0.2, 0.1, 1), SIMD3(-0.7, 0.7, 0.3),
    ]

    static func close(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ tolerance: Double = 1e-12) -> Bool {
        abs(a.x - b.x) <= tolerance && abs(a.y - b.y) <= tolerance
    }

    @Test func dominantAxisTieOrderIsXThenYThenZ() {
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(1, 1, 1)) == .x)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(1, 0, 1)) == .x)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(1, 1, 0)) == .x)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(0, 1, 1)) == .y)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(0.5, 1, 1)) == .y)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(-0.7, 0.7, 0.3)) == .x)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(0, 0.6, -0.6)) == .y)
        #expect(SurfaceClue.dominantAxis(normal: .zero) == .x)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(-2, 1, 1)) == .x)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(0.1, -3, 2)) == .y)
        #expect(SurfaceClue.dominantAxis(normal: SIMD3(0.1, 0.2, -0.3)) == .z)
    }

    @Test func eachAxisCaseProjectsOntoTheStatedAxes() {
        // position (0.3, −0.7, 1.1), cell 0.5.
        // x dominant: q = (z, y) = (1.1, −0.7) → q / cell = (2.2, −1.4) → fract (0.2, 0.6) → p (−0.6, 0.2).
        // y dominant: q = (x, z) = (0.3, 1.1) → (0.6, 2.2) → fract (0.6, 0.2) → p (0.2, −0.6).
        // z dominant: q = (x, y) = (0.3, −0.7) → (0.6, −1.4) → fract (0.6, 0.6) → p (0.2, 0.2).
        let expected: [SIMD2<Double>] = [SIMD2(-0.6, 0.2), SIMD2(0.2, -0.6), SIMD2(0.2, 0.2), SIMD2(-0.6, 0.2)]
        for (normal, want) in zip(Self.normals, expected) {
            let p = SurfaceClue.cell(position: Self.position, normal: normal, cell: 0.5)
            #expect(Self.close(p, want, 1e-9), "normal \(normal): \(p) ≠ \(want)")
            let flipped = SurfaceClue.cell(position: Self.position, normal: -normal, cell: 0.5)
            #expect(Self.close(flipped, p), "the sign of the normal does not change the cell")
        }
        #expect(SurfaceClue.project(position: Self.position, axis: .x) == SIMD2(1.1, -0.7))
        #expect(SurfaceClue.project(position: Self.position, axis: .y) == SIMD2(0.3, 1.1))
        #expect(SurfaceClue.project(position: Self.position, axis: .z) == SIMD2(0.3, -0.7))
    }

    @Test func cellFormulaHoldsAndStaysWithinMinusOneToOne() {
        var checked = 0
        for cell in [0.25, 0.5, 1.3] {
            for normal in Self.normals {
                let axis = SurfaceClue.dominantAxis(normal: normal)
                for i in 0..<24 {
                    for j in 0..<24 {
                        let position = SIMD3(-3 + 0.257 * Double(i), -3 + 0.263 * Double(j),
                                             0.37 + 0.11 * Double(i) - 0.07 * Double(j))
                        let p = SurfaceClue.cell(position: position, normal: normal, cell: cell)
                        let f = SurfaceClue.project(position: position, axis: axis) / cell
                        let want = SIMD2(2 * (f.x - f.x.rounded(.down)) - 1, 2 * (f.y - f.y.rounded(.down)) - 1)
                        #expect(Self.close(p, want), "cell \(cell), normal \(normal), position \(position)")
                        #expect(p.x >= -1 && p.x <= 1 && p.y >= -1 && p.y <= 1, "p \(p) lies in −1…1")
                        checked += 1
                    }
                }
            }
        }
        #expect(checked == 3 * 4 * 24 * 24)
    }

    @Test func coverageEqualsClueReferenceAtTheComputedCell() {
        let antialias = 0.05
        var checked = 0
        for shape in ClueShape.allCases {
            for pattern in CluePattern.allCases {
                for normal in Self.normals {
                    for i in 0..<9 {
                        for j in 0..<9 {
                            let position = SIMD3(-1 + 0.23 * Double(i), -1 + 0.19 * Double(j),
                                                 0.37 + 0.6 * Double(i) / 8 - 0.4 * Double(j) / 8)
                            let p = SurfaceClue.cell(position: position, normal: normal, cell: 0.5)
                            let want = ClueReference.coverage(shape: shape, pattern: pattern, at: p,
                                                              antialias: antialias)
                            let got = SurfaceClue.coverage(position: position, normal: normal, cell: 0.5,
                                                           shape: shape, pattern: pattern, antialias: antialias)
                            #expect(got == want, "\(shape) × \(pattern), normal \(normal), position \(position)")
                            #expect(got >= 0 && got <= 1)
                            checked += 1
                        }
                    }
                }
            }
        }
        #expect(checked == 32 * 4 * 81)
    }

    @Test func invalidCellOrPositionGivesZero() {
        // At the cell centre p = (0, 0) a solid circle has coverage 1, so a 0 here comes from the refusal.
        let centre = SIMD3<Double>(0.25, 0.25, 0.25)
        let normal = SIMD3<Double>(0, 0, 1)
        #expect(SurfaceClue.cell(position: centre, normal: normal, cell: 0.5) == .zero)
        #expect(SurfaceClue.coverage(position: centre, normal: normal, cell: 0.5, shape: .circle, pattern: .solid,
                                     antialias: 0.05) > 0.99)
        for cell in [0, -0.5, -Double.infinity, Double.infinity, Double.nan] {
            #expect(SurfaceClue.cell(position: Self.position, normal: normal, cell: cell) == .zero, "cell \(cell)")
            #expect(SurfaceClue.coverage(position: centre, normal: normal, cell: cell, shape: .circle,
                                         pattern: .solid, antialias: 0.05) == 0, "cell \(cell)")
        }
        let bad = SIMD3<Double>(Double.nan, 0.25, 0.25)
        #expect(SurfaceClue.cell(position: bad, normal: normal, cell: 0.5) == .zero)
        #expect(SurfaceClue.coverage(position: bad, normal: normal, cell: 0.5, shape: .circle, pattern: .solid,
                                     antialias: 0.05) == 0)
        let huge = SIMD3<Double>(Double.greatestFiniteMagnitude, 0.25, 0.25)
        #expect(SurfaceClue.coverage(position: huge, normal: normal, cell: 1e-300, shape: .circle, pattern: .solid,
                                     antialias: 0.05) == 0)
    }
}
