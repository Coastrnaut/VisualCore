// LatticeSymmetryTests — feature R03-G17-03 T-R03G1703-002 (contract
// specs/r03-g17-03-procedural-level-compiler-and-autho/contracts/curriculum.md, sections "LatticeSymmetry.swift" and
// "Tests"; spec clarify Q1). The oracle of the box-lattice symmetries on the 14 sizes of clarify Q1: the count 8, 16
// or 48; `identity` first, fixing every cell and axis; the (permutation, mask) order with element 8 pinned on 3 × 3 × 3
// and 2 × 3 × 2; a bijection on the cells equal to the formula; nil outside the box and for an element of another
// box's list (102 on 4 × 3 × 1); adjacency kept; opposite kept; the six axis images distinct; closure of every ordered
// pair; the distinct cell maps (8 of 16 on the square one-layer boxes, 4 of 8 on 4 × 3 × 1 and 5 × 4 × 1). Every
// expectation is computed by plain loops here or written literally, never by LatticeSymmetry. No random source.
// Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct LatticeSymmetryTests {
    /// One box of the oracle with its literal element count and its literal number of distinct cell maps.
    struct Box: Sendable, CustomStringConvertible {
        /// The box size.
        let size: GridPoint
        /// The expected number of elements of `symmetries(of: size)`.
        let count: Int
        /// The expected number of distinct cell maps among those elements.
        let cellMaps: Int

        /// The size as "sx × sy × sz".
        var description: String { "\(size.x) × \(size.y) × \(size.z)" }
    }

    /// The 14 sizes of spec clarify Q1, with counts written literally.
    static let boxes: [Box] = [
        Box(size: GridPoint(x: 4, y: 3, z: 1), count: 8, cellMaps: 4),
        Box(size: GridPoint(x: 5, y: 4, z: 1), count: 8, cellMaps: 4),
        Box(size: GridPoint(x: 4, y: 3, z: 2), count: 8, cellMaps: 8),
        Box(size: GridPoint(x: 5, y: 4, z: 3), count: 8, cellMaps: 8),
        Box(size: GridPoint(x: 3, y: 3, z: 1), count: 16, cellMaps: 8),
        Box(size: GridPoint(x: 4, y: 4, z: 1), count: 16, cellMaps: 8),
        Box(size: GridPoint(x: 5, y: 5, z: 1), count: 16, cellMaps: 8),
        Box(size: GridPoint(x: 3, y: 3, z: 2), count: 16, cellMaps: 16),
        Box(size: GridPoint(x: 4, y: 4, z: 2), count: 16, cellMaps: 16),
        Box(size: GridPoint(x: 4, y: 4, z: 3), count: 16, cellMaps: 16),
        Box(size: GridPoint(x: 2, y: 3, z: 2), count: 16, cellMaps: 16),
        Box(size: GridPoint(x: 1, y: 5, z: 1), count: 16, cellMaps: 2),
        Box(size: GridPoint(x: 3, y: 3, z: 3), count: 48, cellMaps: 48),
        Box(size: GridPoint(x: 1, y: 1, z: 1), count: 48, cellMaps: 1),
    ]

    /// The six permutations in lexicographic order, written literally.
    static let permutations: [[Int]] = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]

    /// The point as a triple [x, y, z].
    static func triple(_ point: GridPoint) -> [Int] {
        [point.x, point.y, point.z]
    }

    /// The point of a triple.
    static func point(_ values: [Int]) -> GridPoint {
        GridPoint(x: values[0], y: values[1], z: values[2])
    }

    /// The reversal flags of mask m = 4 · rx + 2 · ry + rz.
    static func flags(_ mask: Int) -> [Bool] {
        [mask / 4 % 2 == 1, mask / 2 % 2 == 1, mask % 2 == 1]
    }

    /// Whether `permutation` keeps the box of `size`: size[π(j)] == size[j] for every j.
    static func keeps(_ permutation: [Int], _ size: GridPoint) -> Bool {
        let sides: [Int] = triple(size)
        for axis in 0..<3 where sides[permutation[axis]] != sides[axis] {
            return false
        }
        return true
    }

    /// The expected (permutation, reversals) list of a box, by the rule of clarify Q1.
    static func expectedOrder(_ size: GridPoint) -> [([Int], [Bool])] {
        var result: [([Int], [Bool])] = []
        for permutation in permutations where keeps(permutation, size) {
            for mask in 0..<8 {
                result.append((permutation, flags(mask)))
            }
        }
        return result
    }

    /// Every cell of the box, x outermost, z innermost.
    static func cells(_ size: GridPoint) -> [GridPoint] {
        var result: [GridPoint] = []
        for x in 0..<max(size.x, 0) {
            for y in 0..<max(size.y, 0) {
                for z in 0..<max(size.z, 0) {
                    result.append(GridPoint(x: x, y: y, z: z))
                }
            }
        }
        return result
    }

    /// The linear index of a cell inside the box.
    static func index(_ point: GridPoint, _ size: GridPoint) -> Int {
        (point.x * size.y + point.y) * size.z + point.z
    }

    /// The expected cell image by the formula p′[j] = size[j] − 1 − p[π(j)] when reversed, else p[π(j)].
    static func expectedImage(_ point: GridPoint, _ symmetry: LatticeSymmetry, _ size: GridPoint) -> GridPoint {
        let sides: [Int] = triple(size)
        let values: [Int] = triple(point)
        var mapped: [Int] = [0, 0, 0]
        for axis in 0..<3 {
            let value: Int = values[symmetry.permutation[axis]]
            mapped[axis] = symmetry.reversals[axis] ? sides[axis] - 1 - value : value
        }
        return self.point(mapped)
    }

    /// The expected axis image from the unit vector: u′[j] = ±u[π(j)], minus when reversed.
    static func expectedAxis(_ axis: LatticeAxis, _ symmetry: LatticeSymmetry) -> [Int] {
        let unit: [Int] = triple(axis.unit)
        var mapped: [Int] = [0, 0, 0]
        for index in 0..<3 {
            let value: Int = unit[symmetry.permutation[index]]
            mapped[index] = symmetry.reversals[index] ? -value : value
        }
        return mapped
    }

    /// A map's signature: the linear index of every cell's image (−1 for nil), then the six axis raw values.
    static func signature(_ symmetry: LatticeSymmetry, _ size: GridPoint) -> [Int] {
        var result: [Int] = []
        for cell in cells(size) {
            if let image: GridPoint = symmetry.image(of: cell, in: size) {
                result.append(index(image, size))
            } else {
                result.append(-1)
            }
        }
        for axis in LatticeAxis.allCases {
            result.append(symmetry.image(of: axis).rawValue)
        }
        return result
    }

    @Test func identityIsTheUnitPermutationWithoutReversal() {
        #expect(LatticeSymmetry.identity.permutation == [0, 1, 2])
        #expect(LatticeSymmetry.identity.reversals == [false, false, false])
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func countIsEightSixteenOrFortyEight(box: Box) {
        let list: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: box.size)
        var kept: Int = 0
        for permutation in Self.permutations where Self.keeps(permutation, box.size) {
            kept += 1
        }
        #expect(list.count == box.count, "\(box)")
        #expect(list.count == 8 * kept, "\(box)")
        #expect(Set(list).count == list.count, "\(box): repeated element")
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func identityFirstFixesEveryCellAndAxis(box: Box) {
        let list: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: box.size)
        guard let first: LatticeSymmetry = list.first else {
            Issue.record("\(box): empty list")
            return
        }
        #expect(first == LatticeSymmetry.identity, "\(box)")
        for cell in Self.cells(box.size) {
            #expect(first.image(of: cell, in: box.size) == cell, "\(box) cell \(Self.triple(cell))")
        }
        for axis in LatticeAxis.allCases {
            #expect(first.image(of: axis) == axis, "\(box) axis \(axis.name)")
        }
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func orderIsPermutationThenMask(box: Box) {
        let list: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: box.size)
        let expected: [([Int], [Bool])] = Self.expectedOrder(box.size)
        #expect(list.count == expected.count, "\(box)")
        for position in 0..<min(list.count, expected.count) {
            #expect(list[position].permutation == expected[position].0, "\(box) element \(position)")
            #expect(list[position].reversals == expected[position].1, "\(box) element \(position)")
        }
    }

    @Test func elementEightPinnedOnTwoBoxes() {
        let cube: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: GridPoint(x: 3, y: 3, z: 3))
        let slab: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: GridPoint(x: 2, y: 3, z: 2))
        guard cube.count == 48, slab.count == 16 else {
            Issue.record("counts \(cube.count), \(slab.count)")
            return
        }
        #expect(cube[8].permutation == [0, 2, 1])
        #expect(cube[8].reversals == [false, false, false])
        #expect(slab[8].permutation == [2, 1, 0])
        #expect(slab[8].reversals == [false, false, false])
        #expect(slab[9].reversals == [false, false, true])
        #expect(slab[12].reversals == [true, false, false])
        #expect(slab[15].reversals == [true, true, true])
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func bijectionOnCellsEqualToFormula(box: Box) {
        let cells: [GridPoint] = Self.cells(box.size)
        for symmetry in LatticeSymmetry.symmetries(of: box.size) {
            var seen: Set<GridPoint> = []
            for cell in cells {
                guard let image: GridPoint = symmetry.image(of: cell, in: box.size) else {
                    Issue.record("\(box) \(symmetry.permutation) cell \(Self.triple(cell)): nil")
                    continue
                }
                #expect(image.isInside(size: box.size), "\(box) cell \(Self.triple(cell))")
                #expect(image == Self.expectedImage(cell, symmetry, box.size), "\(box) cell \(Self.triple(cell))")
                seen.insert(image)
            }
            #expect(seen.count == cells.count, "\(box) \(symmetry.permutation) \(symmetry.reversals) not a bijection")
        }
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func nilOutsideTheBoxAndForAnotherBoxsElement(box: Box) {
        let size: GridPoint = box.size
        let outside: [GridPoint] = [
            GridPoint(x: -1, y: 0, z: 0), GridPoint(x: 0, y: -1, z: 0), GridPoint(x: 0, y: 0, z: -1),
            GridPoint(x: size.x, y: 0, z: 0), GridPoint(x: 0, y: size.y, z: 0), GridPoint(x: 0, y: 0, z: size.z),
            GridPoint(x: size.x, y: size.y, z: size.z), GridPoint(x: Int.min, y: Int.max, z: 0),
        ]
        for symmetry in LatticeSymmetry.symmetries(of: size) {
            for point in outside {
                #expect(symmetry.image(of: point, in: size) == nil, "\(box) point \(Self.triple(point))")
            }
        }
        let origin: GridPoint = GridPoint(x: 0, y: 0, z: 0)
        for symmetry in LatticeSymmetry.symmetries(of: GridPoint(x: 1, y: 1, z: 1)) {
            if Self.keeps(symmetry.permutation, size) {
                #expect(symmetry.image(of: origin, in: size) != nil, "\(box) \(symmetry.permutation)")
            } else {
                #expect(symmetry.image(of: origin, in: size) == nil, "\(box) \(symmetry.permutation)")
            }
        }
    }

    @Test func swapOfUnequalSidesIsNilOnFourByThreeByOne() {
        let size: GridPoint = GridPoint(x: 4, y: 3, z: 1)
        var found: Int = 0
        for symmetry in LatticeSymmetry.symmetries(of: GridPoint(x: 4, y: 4, z: 1)) where
            symmetry.permutation == [1, 0, 2] {
            found += 1
            for cell in Self.cells(size) {
                #expect(symmetry.image(of: cell, in: size) == nil, "cell \(Self.triple(cell))")
            }
        }
        #expect(found == 8)
        for symmetry in LatticeSymmetry.symmetries(of: size) {
            #expect(symmetry.permutation != [1, 0, 2])
        }
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func adjacencyKept(box: Box) {
        let size: GridPoint = box.size
        for symmetry in LatticeSymmetry.symmetries(of: size) {
            for cell in Self.cells(size) {
                for axis in LatticeAxis.allCases {
                    guard let next: GridPoint = cell.stepped(along: axis), next.isInside(size: size) else { continue }
                    let mappedCell: GridPoint? = symmetry.image(of: cell, in: size)
                    let mappedNext: GridPoint? = symmetry.image(of: next, in: size)
                    let stepped: GridPoint? = mappedCell?.stepped(along: symmetry.image(of: axis))
                    #expect(mappedNext != nil, "\(box) cell \(Self.triple(next))")
                    #expect(stepped == mappedNext, "\(box) cell \(Self.triple(cell)) along \(axis.name)")
                }
            }
        }
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func axisImagesFollowTheFormulaAndKeepOpposites(box: Box) {
        for symmetry in LatticeSymmetry.symmetries(of: box.size) {
            for axis in LatticeAxis.allCases {
                let image: LatticeAxis = symmetry.image(of: axis)
                #expect(Self.triple(image.unit) == Self.expectedAxis(axis, symmetry), "\(box) axis \(axis.name)")
                #expect(symmetry.image(of: axis.opposite) == image.opposite, "\(box) axis \(axis.name)")
            }
        }
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func sixAxisImagesPairwiseDistinct(box: Box) {
        var axisMaps: Set<[Int]> = []
        let list: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: box.size)
        for symmetry in list {
            var images: Set<LatticeAxis> = []
            var raw: [Int] = []
            for axis in LatticeAxis.allCases {
                let image: LatticeAxis = symmetry.image(of: axis)
                images.insert(image)
                raw.append(image.rawValue)
            }
            #expect(images.count == 6, "\(box) \(symmetry.permutation) \(symmetry.reversals)")
            axisMaps.insert(raw)
        }
        #expect(axisMaps.count == list.count, "\(box): two elements share an axis map")
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func closedUnderComposition(box: Box) {
        let size: GridPoint = box.size
        let list: [LatticeSymmetry] = LatticeSymmetry.symmetries(of: size)
        let cells: [GridPoint] = Self.cells(size)
        var signatures: Set<[Int]> = []
        for symmetry in list {
            signatures.insert(Self.signature(symmetry, size))
        }
        for first in list {
            for second in list {
                var composite: [Int] = []
                for cell in cells {
                    if let middle: GridPoint = first.image(of: cell, in: size),
                       let last: GridPoint = second.image(of: middle, in: size) {
                        composite.append(Self.index(last, size))
                    } else {
                        composite.append(-1)
                    }
                }
                for axis in LatticeAxis.allCases {
                    composite.append(second.image(of: first.image(of: axis)).rawValue)
                }
                #expect(signatures.contains(composite),
                        "\(box) \(first.permutation) \(first.reversals) then \(second.permutation) \(second.reversals)")
            }
        }
    }

    @Test(arguments: LatticeSymmetryTests.boxes)
    func distinctCellMaps(box: Box) {
        let size: GridPoint = box.size
        let cells: [GridPoint] = Self.cells(size)
        var maps: Set<[Int]> = []
        var expectedMaps: Set<[Int]> = []
        for symmetry in LatticeSymmetry.symmetries(of: size) {
            var map: [Int] = []
            var expected: [Int] = []
            for cell in cells {
                if let image: GridPoint = symmetry.image(of: cell, in: size) {
                    map.append(Self.index(image, size))
                } else {
                    map.append(-1)
                }
                expected.append(Self.index(Self.expectedImage(cell, symmetry, size), size))
            }
            maps.insert(map)
            expectedMaps.insert(expected)
        }
        #expect(maps.count == box.cellMaps, "\(box)")
        #expect(expectedMaps.count == box.cellMaps, "\(box): literal disagrees with the formula")
    }
}
