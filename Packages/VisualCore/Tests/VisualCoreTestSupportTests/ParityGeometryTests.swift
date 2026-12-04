// ParityGeometryTests — feature R03-G04-09 T-R03G0409-006 (agent D) (research D9, lift L7): `ParityGrid.normal` and
// `ParityGrid.toViewer` equal the games' copies bit for bit (the copies' formula written out here) at columns and
// rows 0, 31 and 63 and over the whole grid, end at the expected axes and have unit length. No clock, no random
// source.
import Foundation
import Testing
import VisualCoreTestSupport

/// The games' `normal(_:)`, as written in each `*LookParityTests.swift`.
private func copiedNormal(_ x: Int) -> SIMD3<Double> {
    let a: Double = Double.pi / 2 * Double(x) / 63
    return SIMD3<Double>(sin(a), 0, cos(a))
}

/// The games' `toViewer(_:)`, as written in each `*LookParityTests.swift`.
private func copiedToViewer(_ y: Int) -> SIMD3<Double> {
    let b: Double = Double.pi / 2 * Double(y) / 63
    return SIMD3<Double>(0, sin(b), cos(b))
}

@Suite struct ParityGeometryTests {
    @Test func sideIsTheGamesGrid() {
        #expect(ParityGrid.side == 64)
    }

    @Test func valuesEqualTheCopiesBitForBit() {
        for index in [0, 31, 63] {
            #expect(ParityGrid.normal(index) == copiedNormal(index), "normal(\(index))")
            #expect(ParityGrid.toViewer(index) == copiedToViewer(index), "toViewer(\(index))")
        }
        var differing: Int = 0
        for index in 0..<ParityGrid.side {
            if ParityGrid.normal(index) != copiedNormal(index) { differing += 1 }
            if ParityGrid.toViewer(index) != copiedToViewer(index) { differing += 1 }
        }
        #expect(differing == 0, "\(differing) values differ from the copies")
    }

    @Test func endsLieOnTheAxes() {
        #expect(ParityGrid.normal(0) == SIMD3<Double>(0, 0, 1))
        #expect(ParityGrid.toViewer(0) == SIMD3<Double>(0, 0, 1))
        let n: SIMD3<Double> = ParityGrid.normal(63)
        let v: SIMD3<Double> = ParityGrid.toViewer(63)
        #expect(abs(n.x - 1) <= 1e-15 && n.y == 0 && abs(n.z) <= 1e-15, "normal(63) = \(n)")
        #expect(v.x == 0 && abs(v.y - 1) <= 1e-15 && abs(v.z) <= 1e-15, "toViewer(63) = \(v)")
        let mid: SIMD3<Double> = ParityGrid.normal(31)
        #expect(mid.x > 0 && mid.x < mid.z, "normal(31) leans less than 45 degrees: \(mid)")
    }

    @Test func everyDirectionHasUnitLength() {
        for index in 0..<ParityGrid.side {
            let n: SIMD3<Double> = ParityGrid.normal(index)
            let v: SIMD3<Double> = ParityGrid.toViewer(index)
            let nl: Double = (n * n).sum().squareRoot()
            let vl: Double = (v * v).sum().squareRoot()
            #expect(abs(nl - 1) <= 1e-15, "normal(\(index)) length \(nl)")
            #expect(abs(vl - 1) <= 1e-15, "toViewer(\(index)) length \(vl)")
        }
    }
}
