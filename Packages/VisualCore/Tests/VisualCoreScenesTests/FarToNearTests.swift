// FarToNearTests — R03-G17-05 lift T-R03G1705-008 (branch A; contracts/translucent.md §Tests):
// `SphereFraming.farToNear(_:eye:)` orders a known lattice from two eyes, breaks ties by rising index, handles no
// centre and one centre, puts a non-finite centre first and repeats itself. Plain loops, explicit types, no random
// source.
import Testing
import VisualCoreMath
import VisualCoreScenes

/// The far-to-near draw order of translucent parts.
@Suite struct FarToNearTests {
    /// A 3 × 2 lattice in the plane z = 0: indices 0, 1, 2 at y 0 and 3, 4, 5 at y 1, x rising.
    static func lattice() -> [Vec3] {
        var centres: [Vec3] = []
        for y in 0..<2 {
            for x in 0..<3 {
                centres.append(Vec3(Double(x), Double(y), 0))
            }
        }
        return centres
    }

    /// Two eyes give two orders, worked out by hand from the squared distances.
    @Test func latticeFromTwoEyes() {
        // From (10, 0, 0): 100, 81, 64, 101, 82, 65.
        #expect(SphereFraming.farToNear(Self.lattice(), eye: Vec3(10, 0, 0)) == [3, 0, 4, 1, 5, 2])
        // From (−1, 3, 0): 10, 13, 18, 5, 8, 13; the two 13s keep their index order.
        #expect(SphereFraming.farToNear(Self.lattice(), eye: Vec3(-1, 3, 0)) == [2, 1, 5, 0, 4, 3])
    }

    /// Over a 5 × 5 × 5 lattice the result is a permutation whose distances never rise and whose ties rise by index.
    @Test func everyNeighbourPairIsOrdered() {
        var centres: [Vec3] = []
        for x in 0..<5 {
            for y in 0..<5 {
                for z in 0..<5 {
                    centres.append(Vec3(Double(x), Double(y), Double(z)))
                }
            }
        }
        let eyes: [Vec3] = [Vec3(2, 2, 2), Vec3(9, -3, 4), Vec3(-6, 5, 0.5)]
        for eye in eyes {
            let order: [Int] = SphereFraming.farToNear(centres, eye: eye)
            #expect(order.sorted() == Array(0..<centres.count))
            var wrong: Int = 0
            for k in 1..<order.count {
                let before: Vec3 = centres[order[k - 1]] - eye
                let after: Vec3 = centres[order[k]] - eye
                let a: Double = before.dot(before)
                let b: Double = after.dot(after)
                if a < b || (a == b && order[k - 1] > order[k]) { wrong += 1 }
            }
            #expect(wrong == 0)
        }
    }

    /// Equal distances keep the index order: four corners seen from their middle, and four equal centres.
    @Test func tiesRiseByIndex() {
        let corners: [Vec3] = [Vec3(1, 1, 0), Vec3(-1, 1, 0), Vec3(-1, -1, 0), Vec3(1, -1, 0)]
        #expect(SphereFraming.farToNear(corners, eye: Vec3.zero) == [0, 1, 2, 3])
        let same: [Vec3] = [Vec3](repeating: Vec3(0.5, 0.25, -2), count: 4)
        #expect(SphereFraming.farToNear(same, eye: Vec3(3, 1, 1)) == [0, 1, 2, 3])
    }

    /// No centre gives no index; one centre gives index 0.
    @Test func emptyAndSingle() {
        #expect(SphereFraming.farToNear([], eye: Vec3(1, 2, 3)) == [])
        #expect(SphereFraming.farToNear([Vec3(4, 5, 6)], eye: Vec3(1, 2, 3)) == [0])
    }

    /// Non-finite centres come first by index, before a finite centre whose squared distance overflows; a non-finite
    /// eye leaves the index order.
    @Test func nonFiniteCentresComeFirst() {
        let centres: [Vec3] = [
            Vec3(1, 0, 0), Vec3(0, Double.nan, 0), Vec3(1e200, 0, 0), Vec3(5, 0, 0), Vec3(0, 0, -Double.infinity)
        ]
        #expect(SphereFraming.farToNear(centres, eye: Vec3.zero) == [1, 4, 2, 3, 0])
        #expect(SphereFraming.farToNear(Self.lattice(), eye: Vec3(Double.nan, 0, 0)) == [0, 1, 2, 3, 4, 5])
    }

    /// Repeated calls give the same order.
    @Test func repeatedCallsAgree() {
        let eye: Vec3 = Vec3(-1, 3, 0)
        let first: [Int] = SphereFraming.farToNear(Self.lattice(), eye: eye)
        for _ in 0..<20 {
            #expect(SphereFraming.farToNear(Self.lattice(), eye: eye) == first)
        }
    }
}
