// CoverageLayersTests.swift — feature R03-G05-05 T-R03G0505-036 (CLAUDE.md rule 13). Host tests of the lit stills'
// shared layer arithmetic and glow-band statistic (CoverageLayers.swift):
//   - depth counts the covering layers per cell; an empty list gives no cells;
//   - union sets every cell any layer sets;
//   - exclusive keeps the cells only this layer covers and erodes them, and equals the games' former `only(_:)`
//     (kept here as the reference) on pseudo-random layers;
//   - background is the complement of the 1-cell dilation, as the games built it;
//   - glowBand on hand masks: band = dilate(source, r) minus parts, gain = mean (glowing − plain) over it, far = mean
//     glowing beyond dilate(parts, R), `farAllowed` restricting the far cells, zero counts giving zero means; and it
//     equals the games' former `glowStatistics` loop (kept here as the reference) on pseudo-random masks.
// Explicit types, plain loops; every test runs in milliseconds.
import Foundation
import Testing
@testable import VisualCoreScenes

/// A mask of `size` × `size` with exactly the listed (x, y) cells set.
private func layerMask(_ size: Int, _ set: [(Int, Int)]) -> ProjectedCoverage {
    var cells: [Bool] = [Bool](repeating: false, count: size * size)
    for (x, y) in set { cells[y * size + x] = true }
    return ProjectedCoverage(size: size, cells: cells)
}

/// A deterministic pseudo-random mask (a linear congruential sequence; about `percent` % of the cells set).
private func randomMask(_ size: Int, seed: UInt64, percent: UInt64) -> ProjectedCoverage {
    var state: UInt64 = seed
    var cells: [Bool] = [Bool](repeating: false, count: size * size)
    for p in 0..<(size * size) {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        cells[p] = (state >> 33) % 100 < percent
    }
    return ProjectedCoverage(size: size, cells: cells)
}

/// A deterministic pseudo-random luminance per cell in 0 … 1.
private func randomLuminance(_ count: Int, seed: UInt64) -> [Double] {
    var state: UInt64 = seed
    var values: [Double] = []
    values.reserveCapacity(count)
    for _ in 0..<count {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        values.append(Double((state >> 40) % 1_000) / 999)
    }
    return values
}

@Suite struct CoverageLayersTests {
    @Test func depthCountsCoveringLayers() {
        let a: ProjectedCoverage = layerMask(3, [(0, 0), (1, 1)])
        let b: ProjectedCoverage = layerMask(3, [(1, 1), (2, 2)])
        let c: ProjectedCoverage = layerMask(3, [(1, 1)])
        let depth: [Int] = ProjectedCoverage.depth([a, b, c])
        var expected: [Int] = [Int](repeating: 0, count: 9)
        expected[0] = 1
        expected[4] = 3
        expected[8] = 1
        #expect(depth == expected)
        #expect(ProjectedCoverage.depth([]).isEmpty)
    }

    @Test func unionSetsEveryCoveredCell() {
        let a: ProjectedCoverage = layerMask(4, [(0, 0), (3, 1)])
        let b: ProjectedCoverage = layerMask(4, [(3, 1), (2, 3)])
        let union: ProjectedCoverage = ProjectedCoverage.union([a, b], size: 4)
        #expect(union == layerMask(4, [(0, 0), (3, 1), (2, 3)]))
        #expect(ProjectedCoverage.union([], size: 4).count == 0)
    }

    @Test func exclusiveKeepsOnlyCellsAndErodes() {
        var full: [(Int, Int)] = []
        for y in 0..<5 {
            for x in 0..<5 { full.append((x, y)) }
        }
        let big: ProjectedCoverage = layerMask(7, full.map { ($0.0 + 1, $0.1 + 1) })
        let cover: ProjectedCoverage = layerMask(7, [(3, 3)])
        let depth: [Int] = ProjectedCoverage.depth([big, cover])
        let unEroded: ProjectedCoverage = big.exclusive(depth: depth, erode: 0)
        #expect(unEroded.count == 24, "the shared cell is not exclusive")
        #expect(!unEroded[x: 3, y: 3])
        let eroded: ProjectedCoverage = big.exclusive(depth: depth)
        // The 5 × 5 block eroded by 1 is its 3 × 3 core; the hole at its centre clears the core's neighbourhood.
        #expect(eroded.count == 0)
        let alone: ProjectedCoverage = big.exclusive(depth: ProjectedCoverage.depth([big]))
        #expect(alone.count == 9, "the 5 × 5 block alone erodes to its 3 × 3 core")
    }

    @Test func exclusiveEqualsTheGamesOnly() {
        let size: Int = 33
        var layers: [ProjectedCoverage] = []
        for (seed, percent) in [(UInt64(1), UInt64(40)), (2, 30), (3, 55)] {
            layers.append(randomMask(size, seed: seed, percent: percent))
        }
        let depth: [Int] = ProjectedCoverage.depth(layers)
        // The reference: the games' former depth loop and `only(_:)`.
        let count: Int = size * size
        var reference: [Int] = [Int](repeating: 0, count: count)
        for layer in layers {
            for p in 0..<count where layer.cells[p] { reference[p] += 1 }
        }
        #expect(depth == reference)
        for layer in layers {
            var cells: [Bool] = [Bool](repeating: false, count: count)
            for p in 0..<count { cells[p] = layer.cells[p] && reference[p] == 1 }
            let only: ProjectedCoverage = ProjectedCoverage(size: size, cells: cells).eroded(radius: 1)
            #expect(layer.exclusive(depth: depth, erode: 1) == only)
        }
    }

    @Test func backgroundIsTheComplementOfTheDilation() {
        let parts: ProjectedCoverage = layerMask(5, [(2, 2)])
        let background: ProjectedCoverage = parts.background()
        #expect(background.count == 25 - 9)
        #expect(!background[x: 1, y: 1] && background[x: 0, y: 0] && background[x: 4, y: 2])
        let random: ProjectedCoverage = randomMask(21, seed: 9, percent: 10)
        let near: ProjectedCoverage = random.dilated(radius: 1)
        var reference: [Bool] = [Bool](repeating: false, count: 21 * 21)
        for p in 0..<(21 * 21) { reference[p] = !near.cells[p] }
        #expect(random.background(margin: 1).cells == reference)
        #expect(random.background(margin: 0).cells == random.cells.map { !$0 })
    }

    @Test func glowBandOnHandMasks() {
        // 9 × 9: a single source cell at (4, 4) that is also the only part; band radius 1, far radius 2.
        let size: Int = 9
        let source: ProjectedCoverage = layerMask(size, [(4, 4)])
        var glowing: [Double] = [Double](repeating: 0.01, count: size * size)
        let plain: [Double] = [Double](repeating: 0.01, count: size * size)
        for y in 3...5 {
            for x in 3...5 where !(x == 4 && y == 4) { glowing[y * size + x] = 0.11 }
        }
        let stats: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: source, parts: source, bandRadius: 1, farRadius: 2, glowing: { glowing[$0] }, plain: { plain[$0] })
        #expect(stats.band == 8)
        #expect(abs(stats.gain - 0.1) < 1e-12)
        #expect(stats.farCount == 81 - 25)
        #expect(abs(stats.far - 0.01) < 1e-12)

        var allowed: [Bool] = [Bool](repeating: false, count: size * size)
        allowed[0] = true
        allowed[80] = true
        let restricted: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: source, parts: source, bandRadius: 1, farRadius: 2,
            farAllowed: ProjectedCoverage(size: size, cells: allowed), glowing: { glowing[$0] }, plain: { plain[$0] })
        #expect(restricted.farCount == 2)
        #expect(restricted.band == stats.band && restricted.gain == stats.gain)

        let empty: ProjectedCoverage = layerMask(size, [])
        let full: ProjectedCoverage = ProjectedCoverage(size: size, cells: [Bool](repeating: true, count: size * size))
        let none: GlowBandStatistic = ProjectedCoverage.glowBand(
            source: empty, parts: full, bandRadius: 1, farRadius: 2, glowing: { glowing[$0] }, plain: { plain[$0] })
        #expect(none == GlowBandStatistic(gain: 0, band: 0, far: 0, farCount: 0))
    }

    @Test func glowBandEqualsTheGamesLoop() {
        let size: Int = 41
        let count: Int = size * size
        let source: ProjectedCoverage = randomMask(size, seed: 11, percent: 3)
        let others: ProjectedCoverage = randomMask(size, seed: 12, percent: 4)
        let parts: ProjectedCoverage = ProjectedCoverage.union([source, others], size: size)
        let allowedMask: ProjectedCoverage = randomMask(size, seed: 13, percent: 80)
        let glowing: [Double] = randomLuminance(count, seed: 21)
        let plain: [Double] = randomLuminance(count, seed: 22)
        for allowed in [nil, allowedMask] as [ProjectedCoverage?] {
            let stats: GlowBandStatistic = ProjectedCoverage.glowBand(
                source: source, parts: parts, bandRadius: 4, farRadius: 16, farAllowed: allowed,
                glowing: { glowing[$0] }, plain: { plain[$0] })
            // The reference: the games' former `glowStatistics` loop.
            let near: [Bool] = source.dilated(radius: 4).cells
            let reach: [Bool] = parts.dilated(radius: 16).cells
            var withSum: Double = 0
            var withoutSum: Double = 0
            var band: Int = 0
            var farSum: Double = 0
            var farCount: Int = 0
            for p in 0..<count {
                if near[p] && !parts.cells[p] {
                    withSum += glowing[p]
                    withoutSum += plain[p]
                    band += 1
                }
                if !reach[p] && (allowed?.cells[p] ?? true) {
                    farSum += glowing[p]
                    farCount += 1
                }
            }
            let gain: Double = band > 0 ? (withSum - withoutSum) / Double(band) : 0
            let far: Double = farCount > 0 ? farSum / Double(farCount) : 0
            #expect(stats == GlowBandStatistic(gain: gain, band: band, far: far, farCount: farCount))
            #expect(band > 0)
        }
    }
}
