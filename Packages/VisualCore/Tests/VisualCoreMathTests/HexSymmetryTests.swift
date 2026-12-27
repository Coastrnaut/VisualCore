// HexSymmetryTests — feature R03-G24-03 T-R03G2403-006 (agent A) (FR-R03G2403-007; contract
// specs/r03-g24-03-procedural-level-compiler-and-autho/contracts/hex-symmetry.md §Tests). The twelve symmetries of the
// axial hexagonal lattice, checked by brute force on the 37 cells of radius 0 … 3: distinct, distance and neighbours
// kept, equal to the literal definition, undone by `inverse`, consistent with `HexCell.directions` and with half-plane
// forms, turns wrapped, and the whole image text pinned by its SHA-256 (the independent model's value).
// R03-G24-04 T-R03G2404-004 (contracts/lift.md L2) adds the image of a facet index against `formImage`, its wrapping,
// and the sorted, shifted images of a cell list.
import Testing
import VisualCoreMath

@Suite struct HexSymmetryTests {
    /// The 37 cells of radius 0 … 3 in row-major order (r, then q, ascending).
    static let ball: [HexCell] = {
        var cells: [HexCell] = []
        for r in -3...3 {
            for q in -3...3 {
                let cell: HexCell = HexCell(q: q, r: r)
                if cell.distance <= 3 { cells.append(cell) }
            }
        }
        return cells
    }()

    /// Snowflake Foundry's six facet normals (a, b) of a·q + b·r ≤ d, in bound order.
    static let normals: [HexCell] = [
        HexCell(q: 1, r: 0), HexCell(q: 1, r: 1), HexCell(q: 0, r: 1),
        HexCell(q: -1, r: 0), HexCell(q: -1, r: -1), HexCell(q: 0, r: -1)
    ]

    /// The images of the six directions under `symmetry`: they fix the linear map.
    static func directionImages(_ symmetry: HexSymmetry) -> [HexCell] {
        var images: [HexCell] = []
        for direction in HexCell.directions { images.append(symmetry.apply(direction)) }
        return images
    }

    @Test func allHasTwelveDistinctSymmetriesIdentityFirst() {
        #expect(HexSymmetry.all.count == 12)
        #expect(HexSymmetry.all.first == HexSymmetry(turns: 0, mirrored: false))
        #expect(Self.directionImages(HexSymmetry.all[0]) == HexCell.directions)
        for index in 0..<HexSymmetry.all.count {
            #expect(HexSymmetry.all[index].turns == index % 6)
            #expect(HexSymmetry.all[index].mirrored == (index >= 6))
        }
        var maps: Set<[HexCell]> = []
        for symmetry in HexSymmetry.all { maps.insert(Self.directionImages(symmetry)) }
        #expect(maps.count == 12)
        #expect(Set(HexSymmetry.all).count == 12)
    }

    @Test func imagesKeepDistanceAndNeighbours() {
        #expect(Self.ball.count == 37)
        let members: Set<HexCell> = Set(Self.ball)
        for symmetry in HexSymmetry.all {
            var images: Set<HexCell> = []
            for cell in Self.ball {
                let image: HexCell = symmetry.apply(cell)
                images.insert(image)
                #expect(image.distance == cell.distance)
                for neighbour in cell.neighbours() where members.contains(neighbour) {
                    #expect(image.neighbours().contains(symmetry.apply(neighbour)))
                }
            }
            #expect(images == members)
        }
    }

    @Test func imagesEqualTheLiteralDefinition() {
        for symmetry in HexSymmetry.all {
            for cell in Self.ball {
                var q: Int = symmetry.mirrored ? cell.r : cell.q
                var r: Int = symmetry.mirrored ? cell.q : cell.r
                for _ in 0..<symmetry.turns {
                    let turned: HexCell = HexCell(q: q, r: r).rotated()
                    #expect(turned == HexCell(q: -r, r: q + r))
                    q = turned.q
                    r = turned.r
                }
                #expect(symmetry.apply(cell) == HexCell(q: q, r: r))
            }
        }
    }

    @Test func inverseUndoes() {
        for symmetry in HexSymmetry.all {
            let inverse: HexSymmetry = symmetry.inverse
            #expect(HexSymmetry.all.contains(inverse))
            #expect(inverse.inverse == symmetry)
            for cell in Self.ball {
                #expect(inverse.apply(symmetry.apply(cell)) == cell)
                #expect(symmetry.apply(inverse.apply(cell)) == cell)
            }
        }
    }

    @Test func directionIndexEqualsTheLookedUpImage() {
        for symmetry in HexSymmetry.all {
            for index in 0..<6 {
                let image: HexCell = symmetry.apply(HexCell.directions[index])
                #expect(HexCell.directions[symmetry.directionIndex(index)] == image)
            }
            #expect(symmetry.directionIndex(-1) == symmetry.directionIndex(5))
            #expect(symmetry.directionIndex(6) == symmetry.directionIndex(0))
        }
    }

    @Test func formImageKeepsEveryForm() {
        var forms: [HexCell] = Self.normals
        forms.append(HexCell(q: 2, r: -3))
        for symmetry in HexSymmetry.all {
            for form in forms {
                let image: (a: Int, b: Int) = symmetry.formImage(a: form.q, b: form.r)
                for cell in Self.ball {
                    let moved: HexCell = symmetry.apply(cell)
                    let before: Int = form.q * cell.q + form.r * cell.r
                    let after: Int = image.a * moved.q + image.b * moved.r
                    #expect(before == after)
                }
            }
            for index in 0..<6 {
                let image: (a: Int, b: Int) = symmetry.formImage(a: Self.normals[index].q, b: Self.normals[index].r)
                let shifted: Int = symmetry.mirrored ? 2 - index + symmetry.turns : index + symmetry.turns
                let place: Int = ((shifted % 6) + 6) % 6
                #expect(HexCell(q: image.a, r: image.b) == Self.normals[place])
            }
        }
    }

    @Test func initWrapsTurns() {
        for mirrored in [false, true] {
            #expect(HexSymmetry(turns: -1, mirrored: mirrored).turns == 5)
            #expect(HexSymmetry(turns: 6, mirrored: mirrored).turns == 0)
            #expect(HexSymmetry(turns: 13, mirrored: mirrored).turns == 1)
            #expect(HexSymmetry(turns: 13, mirrored: mirrored).mirrored == mirrored)
        }
    }

    @Test func imageDigestIsPinned() {
        var text: String = ""
        for symmetry in HexSymmetry.all {
            var cells: [String] = []
            for cell in Self.ball { cells.append(symmetry.apply(cell).text) }
            var indices: [String] = []
            for index in 0..<6 { indices.append(String(symmetry.directionIndex(index))) }
            var forms: [String] = []
            for normal in Self.normals {
                let image: (a: Int, b: Int) = symmetry.formImage(a: normal.q, b: normal.r)
                forms.append(String(image.a) + "," + String(image.b))
            }
            text += symmetry.mirrored ? "m" : "t"
            text += String(symmetry.turns)
            text += " cells " + cells.joined(separator: " ")
            text += " dirs " + indices.joined(separator: ",")
            text += " forms " + forms.joined(separator: " ") + "\n"
        }
        let digest: String = StableHash.sha256Hex(Array(text.utf8))
        #expect(digest == "4b2d03095bc66259ec01284d068880fd5954d90504944b7f1b5464e72d1be94f")
    }

    // MARK: Facet indices and cell images (R03-G24-04 lift L2)

    @Test func facetIndexMatchesFormImage() {
        var pairs: Int = 0
        for symmetry in HexSymmetry.all {
            var images: Set<Int> = []
            for index in 0..<6 {
                let normal: HexCell = Self.normals[index]
                let form: (a: Int, b: Int) = symmetry.formImage(a: normal.q, b: normal.r)
                let place: Int = symmetry.facetIndex(index)
                #expect(place >= 0 && place < 6)
                guard place >= 0, place < 6 else { continue }
                #expect(Self.normals[place] == HexCell(q: form.a, r: form.b))
                images.insert(place)
                pairs += 1
            }
            #expect(images.count == 6)
        }
        #expect(pairs == 72)
    }

    @Test func facetIndexWraps() {
        for symmetry in HexSymmetry.all {
            for index in 0..<6 {
                let place: Int = symmetry.facetIndex(index)
                #expect(symmetry.facetIndex(index - 6) == place)
                #expect(symmetry.facetIndex(index + 6) == place)
                #expect(symmetry.facetIndex(index + 600) == place)
            }
        }
        let identity: HexSymmetry = HexSymmetry(turns: 0, mirrored: false)
        #expect(identity.facetIndex(-1) == 5)
        #expect(identity.facetIndex(Int.max) == Int.max % 6)
        #expect(HexSymmetry(turns: 0, mirrored: true).facetIndex(3) == 5)
    }

    @Test func imagesAreSortedAndShifted() {
        // One sixth-turn: 1.0 → 0.1 and 0.1 → -1.1, so the row-major order swaps the two.
        let turn: HexSymmetry = HexSymmetry(turns: 1, mirrored: false)
        let cells: [HexCell] = [HexCell(q: 1, r: 0), HexCell(q: 0, r: 1)]
        let turned: [HexCell] = [HexCell(q: -1, r: 1), HexCell(q: 0, r: 1)]
        #expect(turn.images(of: cells) == turned)
        let moved: [HexCell] = [HexCell(q: 1, r: 0), HexCell(q: 2, r: 0)]
        #expect(turn.images(of: cells, shift: HexCell(q: 2, r: -1)) == moved)
        #expect(turn.images(of: []).isEmpty)
        // The shift follows the symmetry, a repeated cell stays repeated, and the order of the input does not matter.
        let shift: HexCell = HexCell(q: -3, r: 5)
        let input: [HexCell] = Array(Self.ball.reversed()) + [HexCell.origin]
        for symmetry in HexSymmetry.all {
            var expected: [HexCell] = []
            for cell in input {
                let image: HexCell = symmetry.apply(cell)
                expected.append(HexCell(q: image.q + shift.q, r: image.r + shift.r))
            }
            expected.sort()
            #expect(symmetry.images(of: input, shift: shift) == expected)
            #expect(symmetry.images(of: Self.ball) == Self.ball)
        }
    }
}
