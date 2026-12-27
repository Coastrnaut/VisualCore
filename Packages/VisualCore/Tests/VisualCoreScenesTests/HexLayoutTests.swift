// HexLayoutTests — feature R03-G24-04 T-R03G2404-005 (contracts/lift.md L5). The world layout of the axial hexagonal
// lattice: the centre cell stands at plus zero, neighbours are one unit apart, the fractional place equals the cell's
// point, an origin moves every point, and the six directions are the unit steps of the ring. Plain loops, exact values
// where the arithmetic is exact, 1e-12 where √3 is rounded.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

@Suite struct HexLayoutTests {
    /// The 91 cells of radius 0 … 5.
    static let ball: [HexCell] = {
        var cells: [HexCell] = []
        for radius in 0...5 { cells += HexCell.ring(radius) }
        return cells
    }()

    @Test func originIsPlusZero() {
        let point: Vec3 = HexLayout.point(HexCell.origin, origin: Vec3.zero)
        #expect(point == Vec3.zero)
        #expect(point.x.sign == .plus)
        #expect(point.y.sign == .plus)
        #expect(point.z.sign == .plus)
        #expect(HexLayout.point(q: 0, r: 0, origin: Vec3.zero).z.sign == .plus)
        #expect(HexLayout.rowStep == 3.0.squareRoot() / 2)
    }

    @Test func neighboursAreOneApart() {
        #expect(Self.ball.count == 91)
        for cell in Self.ball {
            let centre: Vec3 = HexLayout.point(cell, origin: Vec3.zero)
            for other in cell.neighbours() {
                let step: Vec3 = HexLayout.point(other, origin: Vec3.zero) - centre
                #expect(abs(step.length - 1) <= 1e-12)
            }
            // The plane is y = 0, east is +x and a higher row lies farther north, at lower z.
            #expect(centre.y == 0)
            #expect(centre.x == Double(cell.q) + Double(cell.r) / 2)
            #expect(centre.z == -(Double(cell.r) * HexLayout.rowStep))
        }
    }

    @Test func placeEqualsCell() {
        let origin: Vec3 = Vec3(-0.25, 0.125, 0.5 * HexLayout.rowStep)
        for cell in Self.ball {
            let byPlace: Vec3 = HexLayout.point(q: Double(cell.q), r: Double(cell.r), origin: origin)
            #expect(byPlace == HexLayout.point(cell, origin: origin))
        }
        // Between two cells: 7 ÷ 8 of the way from 2.-1 to 2.0.
        let between: Vec3 = HexLayout.point(q: 2, r: -0.125, origin: Vec3.zero)
        #expect(between == Vec3(1.9375, 0, 0.125 * HexLayout.rowStep))
    }

    @Test func originMovesEveryPoint() {
        let origin: Vec3 = Vec3(-1.75, 0.375, 2.5)
        for cell in Self.ball {
            let still: Vec3 = HexLayout.point(cell, origin: Vec3.zero)
            let moved: Vec3 = HexLayout.point(cell, origin: origin)
            #expect(moved.x == still.x + origin.x)
            #expect(moved.y == origin.y)
            #expect(moved.z == still.z + origin.z)
        }
    }

    @Test func directionsMatchTheRing() {
        for index in 0..<6 {
            let direction: Vec3 = HexLayout.direction(index)
            let angle: Double = Double(index) * Double.pi / 3
            #expect(abs(direction.x - cos(angle)) <= 1e-12)
            #expect(direction.y == 0)
            #expect(abs(direction.z + sin(angle)) <= 1e-12)
            #expect(abs(direction.length - 1) <= 1e-12)
            #expect(direction == HexLayout.point(HexCell.directions[index], origin: Vec3.zero))
            #expect(HexLayout.direction(index - 6) == direction)
            #expect(HexLayout.direction(index + 12) == direction)
        }
    }
}
