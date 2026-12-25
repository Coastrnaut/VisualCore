// GridSymmetryTests — feature R03-G12-03 T-R03G1203-004 (contract
// specs/r03-g12-03-procedural-level-compiler-and-autho/contracts/grid-symmetry-walk.md, section
// "VisualCoreMath/GridSymmetry.swift"). The eight square symmetries on a ``CellGrid``: 8 listed on 3 × 3 and 4 on
// 3 × 4 in case order; every listed symmetry is a bijection on the cells that maps the adjacent pairs onto themselves
// (every size 1 … 6 × 1 … 6); the images of cells 0 and 1 on 3 × 3 by hand; the group laws (quarter turn four times,
// each mirror twice, quarter after three-quarter); nil for unlisted symmetries and for cells −1 and `count`; the 1 × 1
// grid and the corners and edges of 6 × 6. Explicit types and plain loops (CI type-check rule); short and fast.
import Testing
import VisualCoreMath

@Suite struct GridSymmetryTests {
    /// The grid of a size the initializer must accept; records a failure and returns nil otherwise.
    private static func grid(_ rows: Int, _ columns: Int) -> CellGrid? {
        let grid: CellGrid? = CellGrid(rows: rows, columns: columns)
        #expect(grid != nil, "\(rows) × \(columns) refused")
        return grid
    }

    /// The pair {a, b} in the stored order first < second.
    private static func ordered(_ a: Int, _ b: Int) -> CellPair {
        CellPair(first: min(a, b), second: max(a, b))
    }

    @Test func listedSymmetriesInCaseOrder() {
        guard let square: CellGrid = Self.grid(3, 3), let wide: CellGrid = Self.grid(3, 4),
              let tall: CellGrid = Self.grid(4, 3) else { return }
        #expect(square.symmetries.count == 8)
        #expect(square.symmetries == GridSymmetry.allCases)
        let rectangular: [GridSymmetry] = [.identity, .halfTurn, .mirrorRows, .mirrorColumns]
        #expect(wide.symmetries.count == 4)
        #expect(wide.symmetries == rectangular)
        #expect(tall.symmetries == rectangular)
        let names: [String] = [
            "identity", "quarterTurn", "halfTurn", "threeQuarterTurn",
            "mirrorRows", "mirrorColumns", "transpose", "antiTranspose",
        ]
        #expect(GridSymmetry.allCases.count == names.count)
        for (index, symmetry) in GridSymmetry.allCases.enumerated() {
            #expect(symmetry.rawValue == names[index])
            #expect(GridSymmetry(rawValue: names[index]) == symmetry)
        }
    }

    @Test func listedSymmetriesAreBijectionsKeepingPairs() {
        for rows in 1...6 {
            for columns in 1...6 {
                guard let grid: CellGrid = Self.grid(rows, columns) else { continue }
                let pairs: [CellPair] = grid.pairs
                let pairSet: Set<CellPair> = Set(pairs)
                for symmetry in grid.symmetries {
                    var seen: Set<Int> = []
                    for cell in 0..<grid.count {
                        guard let image: Int = grid.image(of: cell, under: symmetry) else {
                            Issue.record("\(rows) × \(columns) \(symmetry) cell \(cell): nil")
                            continue
                        }
                        #expect(grid.contains(image), "\(rows) × \(columns) \(symmetry) cell \(cell) → \(image)")
                        seen.insert(image)
                    }
                    #expect(seen.count == grid.count, "\(rows) × \(columns) \(symmetry) not a bijection")
                    var mapped: Set<CellPair> = []
                    for pair in pairs {
                        guard let a: Int = grid.image(of: pair.first, under: symmetry),
                              let b: Int = grid.image(of: pair.second, under: symmetry) else { continue }
                        mapped.insert(Self.ordered(a, b))
                    }
                    #expect(mapped == pairSet, "\(rows) × \(columns) \(symmetry) does not keep the pairs")
                }
            }
        }
    }

    @Test func imagesOnThreeByThreeByHand() {
        guard let grid: CellGrid = Self.grid(3, 3) else { return }
        // Case order: identity, quarterTurn, halfTurn, threeQuarterTurn, mirrorRows, mirrorColumns, transpose,
        // antiTranspose. Cell 1 is (0, 1), cell 0 is (0, 0).
        let imagesOfOne: [Int] = [1, 5, 7, 3, 7, 1, 3, 5]
        let imagesOfZero: [Int] = [0, 2, 8, 6, 6, 2, 0, 8]
        for (index, symmetry) in GridSymmetry.allCases.enumerated() {
            #expect(grid.image(of: 1, under: symmetry) == imagesOfOne[index], "cell 1 \(symmetry)")
            #expect(grid.image(of: 0, under: symmetry) == imagesOfZero[index], "cell 0 \(symmetry)")
        }
        // The centre is fixed by every symmetry.
        for symmetry in GridSymmetry.allCases {
            #expect(grid.image(of: 4, under: symmetry) == 4, "centre \(symmetry)")
        }
    }

    /// `symmetry` applied `times` times to `cell`, or nil when any step is nil.
    private static func apply(_ symmetry: GridSymmetry, times: Int, to cell: Int, on grid: CellGrid) -> Int? {
        var current: Int = cell
        for _ in 0..<times {
            guard let next: Int = grid.image(of: current, under: symmetry) else { return nil }
            current = next
        }
        return current
    }

    @Test func groupLaws() {
        for size in 1...6 {
            guard let grid: CellGrid = Self.grid(size, size) else { continue }
            for cell in 0..<grid.count {
                #expect(Self.apply(.quarterTurn, times: 4, to: cell, on: grid) == cell, "\(size) quarter⁴ \(cell)")
                #expect(Self.apply(.quarterTurn, times: 2, to: cell, on: grid)
                    == grid.image(of: cell, under: .halfTurn), "\(size) quarter² \(cell)")
                #expect(Self.apply(.quarterTurn, times: 3, to: cell, on: grid)
                    == grid.image(of: cell, under: .threeQuarterTurn), "\(size) quarter³ \(cell)")
                let mirrors: [GridSymmetry] = [.halfTurn, .mirrorRows, .mirrorColumns, .transpose, .antiTranspose]
                for mirror in mirrors {
                    #expect(Self.apply(mirror, times: 2, to: cell, on: grid) == cell, "\(size) \(mirror)² \(cell)")
                }
                guard let three: Int = grid.image(of: cell, under: .threeQuarterTurn) else {
                    Issue.record("\(size) threeQuarterTurn \(cell): nil")
                    continue
                }
                #expect(grid.image(of: three, under: .quarterTurn) == cell, "\(size) quarter∘three \(cell)")
            }
        }
        guard let wide: CellGrid = Self.grid(3, 4) else { return }
        let rectangular: [GridSymmetry] = [.halfTurn, .mirrorRows, .mirrorColumns]
        for cell in 0..<wide.count {
            for mirror in rectangular {
                #expect(Self.apply(mirror, times: 2, to: cell, on: wide) == cell, "3 × 4 \(mirror)² \(cell)")
            }
        }
    }

    @Test func nilForUnlistedSymmetriesAndOutsideCells() {
        guard let wide: CellGrid = Self.grid(3, 4), let square: CellGrid = Self.grid(3, 3) else { return }
        let swapping: [GridSymmetry] = [.quarterTurn, .threeQuarterTurn, .transpose, .antiTranspose]
        for cell in 0..<wide.count {
            for symmetry in swapping {
                #expect(wide.image(of: cell, under: symmetry) == nil, "3 × 4 \(symmetry) \(cell)")
            }
        }
        #expect(wide.image(of: 0, under: .quarterTurn) == nil)
        #expect(wide.image(of: 0, under: .transpose) == nil)
        let outside: [Int] = [-1, Int.min, Int.max]
        for symmetry in GridSymmetry.allCases {
            for cell in outside {
                #expect(square.image(of: cell, under: symmetry) == nil, "3 × 3 \(symmetry) \(cell)")
                #expect(wide.image(of: cell, under: symmetry) == nil, "3 × 4 \(symmetry) \(cell)")
            }
            #expect(square.image(of: square.count, under: symmetry) == nil, "3 × 3 \(symmetry) count")
            #expect(wide.image(of: wide.count, under: symmetry) == nil, "3 × 4 \(symmetry) count")
        }
    }

    @Test func singleCellGrid() {
        guard let grid: CellGrid = Self.grid(1, 1) else { return }
        #expect(grid.symmetries == GridSymmetry.allCases)
        for symmetry in GridSymmetry.allCases {
            #expect(grid.image(of: 0, under: symmetry) == 0, "1 × 1 \(symmetry)")
            #expect(grid.image(of: 1, under: symmetry) == nil, "1 × 1 \(symmetry) count")
        }
    }

    @Test func sixBySixCornersAndEdges() {
        guard let grid: CellGrid = Self.grid(6, 6) else { return }
        // Corners NW 0, NE 5, SW 30, SE 35; images in case order.
        let corners: [Int] = [0, 5, 30, 35]
        let cornerImages: [[Int]] = [
            [0, 5, 35, 30, 30, 5, 0, 35],
            [5, 35, 30, 0, 35, 0, 30, 5],
            [30, 0, 5, 35, 0, 35, 5, 30],
            [35, 30, 0, 5, 5, 30, 35, 0],
        ]
        for (cornerIndex, corner) in corners.enumerated() {
            for (index, symmetry) in GridSymmetry.allCases.enumerated() {
                #expect(grid.image(of: corner, under: symmetry) == cornerImages[cornerIndex][index],
                        "corner \(corner) \(symmetry)")
            }
        }
        // The north edge (row 0) lands on an edge as a whole: in case order north, east, south, west, south, north,
        // west, east.
        let north: [Int] = grid.rowCells(0)
        let edges: [[Int]] = [grid.rowCells(0), grid.columnCells(5), grid.rowCells(5), grid.columnCells(0)]
        let edgeOf: [Int] = [0, 1, 2, 3, 2, 0, 3, 1]
        for (index, symmetry) in GridSymmetry.allCases.enumerated() {
            var images: Set<Int> = []
            for cell in north {
                if let image: Int = grid.image(of: cell, under: symmetry) { images.insert(image) }
            }
            #expect(images == Set(edges[edgeOf[index]]), "north edge \(symmetry)")
        }
        // Each cell of the north edge, west to east, under a clockwise quarter turn runs down the east edge.
        for column in 0..<6 {
            #expect(grid.image(of: column, under: .quarterTurn) == column * 6 + 5, "quarter turn column \(column)")
            #expect(grid.image(of: column, under: .transpose) == column * 6, "transpose column \(column)")
        }
    }
}
