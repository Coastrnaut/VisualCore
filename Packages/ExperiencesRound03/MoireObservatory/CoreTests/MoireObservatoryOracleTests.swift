// MoireObservatoryOracleTests — feature R03-G22-03 T-R03G2203-026, 027, 031 (agent F) (User Stories 3 and 5;
// FR-R03G2203-006, FR-R03G2203-010; SC-R03G2203-002, SC-R03G2203-007; research D6; contracts/compiler.md §Tests;
// data-model.md §Decoder and §Tampers). Two parts over the stored catalog.
//
// Oracles. `PlainBits` is a plain evaluation of the rule "layer (p, r, o) lights (x, y) exactly when a·x + b·y + o ≡ 0
// (mod p)" as bit masks, with the normal ring written out here: the count over every setting of the free layers and the
// breadth-first distance over single-dial edits. It calls no game code; it only reads the fields of a level and a
// setting. Its own tests compare it with `IndependentSky` on the ten fixed levels of R03-G22-01. Then one case per
// `OracleRange` (band-order positions, catalog position 20 · band + slot) checks every stored level of the range:
// - `PlainBits` counts 1, finds the stored target, and measures a distance equal to the move count;
// - `IndependentSky.judgement` equals `PlainBits` on the anchored settings (each free layer at every rotation with the
//   one offset that lights the first target, at most 512), on the start and on the target;
// - on levels of at most 1,024 settings `IndependentSky` repeats the whole count and the distance;
// - `PuzzleValidator.certify` with depth = moves, branching 64 and 100,000 nodes is `valid`, with one solved state and
//   shortest = moves. Levels are certified one at a time (a search holds up to about 130 MB).
// Seconds and the explored maximum are printed (`PROBE oracle-seconds`, `PROBE oracle-explored-max`), never asserted.
//
// Tampers. The 30 altered copies of data-model.md §Tampers, one parameterised case each, built on the typed tree of the
// stored file (`TreeDocument`, whose re-encoding equals the stored bytes). Every copy but the two of S13 carries a
// digest recomputed from its own tree. Most refusals share the error `resource`, so the error alone does not show which
// check refused: `CheckOrder.failures(_:)` walks the documented order S1 … S13 on the tree with committed rules only,
// and its first failure must be the check the tamper is made for.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

// MARK: - The plain bit oracle

/// A set of sky points: bit 12 · y + x in three 64-bit words (a sky has at most 144 points).
struct PlainMask: Equatable {
    /// Bits 0 … 63.
    var low: UInt64 = 0
    /// Bits 64 … 127.
    var middle: UInt64 = 0
    /// Bits 128 … 191.
    var high: UInt64 = 0

    /// Adds point (x, y).
    mutating func insert(_ x: Int, _ y: Int) {
        let bit: Int = 12 * y + x
        let one: UInt64 = 1 << UInt64(bit % 64)
        if bit < 64 {
            low |= one
        } else if bit < 128 {
            middle |= one
        } else {
            high |= one
        }
    }

    /// Whether point (x, y) is in the set.
    func contains(_ x: Int, _ y: Int) -> Bool {
        let bit: Int = 12 * y + x
        let word: UInt64 = bit < 64 ? low : (bit < 128 ? middle : high)
        return (word >> UInt64(bit % 64)) & 1 == 1
    }

    /// The points of both sets.
    func common(_ other: PlainMask) -> PlainMask {
        PlainMask(low: low & other.low, middle: middle & other.middle, high: high & other.high)
    }

    /// The points of this set that are not in `other`.
    func without(_ other: PlainMask) -> PlainMask {
        PlainMask(low: low & ~other.low, middle: middle & ~other.middle, high: high & ~other.high)
    }

    /// The number of points.
    var count: Int { low.nonzeroBitCount + middle.nonzeroBitCount + high.nonzeroBitCount }
    /// Whether the set has no point.
    var isEmpty: Bool { low | middle | high == 0 }
}

/// The plain rule of a level as bit masks (see the file header). Integers only; deterministic.
struct PlainBits {
    /// The normal ring, rotation 0 … 7, written out.
    static let ringA: [Int] = [1, 2, 1, 1, 0, -1, -1, -2]
    /// The second factors of the ring.
    static let ringB: [Int] = [0, 1, 1, 2, 1, 2, 1, 1]

    /// The sides of the sky.
    let width: Int
    let height: Int
    /// The period of each layer.
    let periods: [Int]
    /// The free layers, ascending.
    let free: [Int]
    /// The stored dials.
    let rotations: [Int]
    let offsets: [Int]
    /// Per layer the lit points of dial rotation · period + offset.
    let lit: [[PlainMask]]
    /// The targets and forbidden points in stored order, and as sets.
    let targetPoints: [(x: Int, y: Int)]
    let forbiddenPoints: [(x: Int, y: Int)]
    let targets: PlainMask
    let forbidden: PlainMask
    /// The stray allowance.
    let allowance: Int

    /// The non-negative remainder of `value` by `period`.
    static func remainder(_ value: Int, _ period: Int) -> Int {
        let part: Int = value % period
        return part < 0 ? part + period : part
    }

    /// Reads the fields of `level` and lists every dial's lit points: at most 4 · 48 masks of 144 points.
    init(_ level: MoireObservatoryLevel) {
        width = level.width
        height = level.height
        periods = level.periods
        rotations = level.rotations
        offsets = level.offsets
        allowance = level.allowance
        var freeLayers: [Int] = []
        for layer in 0..<level.periods.count where !level.locked.contains(layer) { freeLayers.append(layer) }
        free = freeLayers
        var tables: [[PlainMask]] = []
        for period in level.periods {
            var table: [PlainMask] = []
            for rotation in 0..<8 {
                for offset in 0..<period {
                    var mask: PlainMask = PlainMask()
                    for y in 0..<level.height {
                        for x in 0..<level.width {
                            let sum: Int = Self.ringA[rotation] * x + Self.ringB[rotation] * y + offset
                            if Self.remainder(sum, period) == 0 { mask.insert(x, y) }
                        }
                    }
                    table.append(mask)
                }
            }
            tables.append(table)
        }
        lit = tables
        var wanted: PlainMask = PlainMask()
        var wantedPoints: [(x: Int, y: Int)] = []
        for index in 0..<level.targetX.count {
            wanted.insert(level.targetX[index], level.targetY[index])
            wantedPoints.append((x: level.targetX[index], y: level.targetY[index]))
        }
        var veiled: PlainMask = PlainMask()
        var veiledPoints: [(x: Int, y: Int)] = []
        for index in 0..<level.forbiddenX.count {
            veiled.insert(level.forbiddenX[index], level.forbiddenY[index])
            veiledPoints.append((x: level.forbiddenX[index], y: level.forbiddenY[index]))
        }
        targets = wanted
        targetPoints = wantedPoints
        forbidden = veiled
        forbiddenPoints = veiledPoints
    }

    /// Every point of the sky.
    var sky: PlainMask {
        var mask: PlainMask = PlainMask()
        for y in 0..<height {
            for x in 0..<width { mask.insert(x, y) }
        }
        return mask
    }

    /// The number of settings of the free layers: the product of 8 · period.
    var settingCount: Int {
        var product: Int = 1
        for layer in free { product *= 8 * periods[layer] }
        return product
    }

    /// The points every layer lights under `rotations` and `offsets` (each in its range).
    func stars(rotations: [Int], offsets: [Int]) -> PlainMask {
        var shown: PlainMask = sky
        for layer in 0..<periods.count {
            shown = shown.common(lit[layer][rotations[layer] * periods[layer] + offsets[layer]])
        }
        return shown
    }

    /// Whether `shown` holds every target, no forbidden point and at most the allowance of other points.
    func reveals(_ shown: PlainMask) -> Bool {
        if !targets.without(shown).isEmpty { return false }
        if !forbidden.common(shown).isEmpty { return false }
        return shown.without(targets).count <= allowance
    }

    /// The verdict in words: "missing:x.y" (first target not lit), else "forbidden:x.y" (first one lit), else
    /// "strays:k" above the allowance, else "solved:k".
    func judgement(_ setting: MoireSetting) -> String {
        let shown: PlainMask = stars(rotations: setting.rotations, offsets: setting.offsets)
        for point in targetPoints where !shown.contains(point.x, point.y) { return "missing:\(point.x).\(point.y)" }
        for point in forbiddenPoints where shown.contains(point.x, point.y) {
            return "forbidden:\(point.x).\(point.y)"
        }
        let strays: Int = shown.without(targets).count
        return strays > allowance ? "strays:\(strays)" : "solved:\(strays)"
    }

    /// The setting of one dial (rotation · period + offset) per free layer; locked layers as stored.
    func setting(dials: [Int]) -> MoireSetting {
        var turned: [Int] = rotations
        var shifted: [Int] = offsets
        for position in 0..<free.count {
            let layer: Int = free[position]
            turned[layer] = dials[position] / periods[layer]
            shifted[layer] = dials[position] % periods[layer]
        }
        return MoireSetting(rotations: turned, offsets: shifted)
    }

    /// Judges every setting of the free layers, none skipped: how many were judged, how many reveal, and the first
    /// eight that do.
    func countAll() -> (judged: Int, revealing: Int, found: [MoireSetting]) {
        var base: PlainMask = sky
        for layer in 0..<periods.count where !free.contains(layer) {
            base = base.common(lit[layer][rotations[layer] * periods[layer] + offsets[layer]])
        }
        var judged: Int = 0
        var revealing: Int = 0
        var found: [MoireSetting] = []
        var dials: [Int] = Array(repeating: 0, count: free.count)
        visit(0, base, &dials, &judged, &revealing, &found)
        return (judged: judged, revealing: revealing, found: found)
    }

    /// Every dial of free layer `position`, below the points `above` that the earlier layers light.
    private func visit(_ position: Int, _ above: PlainMask, _ dials: inout [Int], _ judged: inout Int,
                       _ revealing: inout Int, _ found: inout [MoireSetting]) {
        if position == free.count {
            judged += 1
            if reveals(above) {
                revealing += 1
                if found.count < 8 { found.append(setting(dials: dials)) }
            }
            return
        }
        let table: [PlainMask] = lit[free[position]]
        for dial in 0..<table.count {
            dials[position] = dial
            visit(position + 1, above.common(table[dial]), &dials, &judged, &revealing, &found)
        }
    }

    /// The fewest single-dial edits from the stored dials to every setting of the free layers, by breadth-first search
    /// over the numbers Σ dial · stride (the first free layer has stride 1); −1 where unreached.
    func distances() -> [Int] {
        var strides: [Int] = []
        var stride: Int = 1
        for layer in free {
            strides.append(stride)
            stride *= 8 * periods[layer]
        }
        var distance: [Int] = Array(repeating: -1, count: stride)
        var queue: [Int] = [number(rotations: rotations, offsets: offsets)]
        queue.reserveCapacity(stride)
        distance[queue[0]] = 0
        var head: Int = 0
        while head < queue.count {
            let current: Int = queue[head]
            head += 1
            let next: Int = distance[current] + 1
            for position in 0..<free.count {
                let period: Int = periods[free[position]]
                let step: Int = strides[position]
                let dial: Int = current / step % (8 * period)
                let rest: Int = current - dial * step
                let offset: Int = dial % period
                let firstOffset: Int = dial - offset
                for rotation in 0..<8 {
                    let other: Int = rest + (rotation * period + offset) * step
                    if distance[other] < 0 {
                        distance[other] = next
                        queue.append(other)
                    }
                }
                for shift in 0..<period {
                    let other: Int = rest + (firstOffset + shift) * step
                    if distance[other] < 0 {
                        distance[other] = next
                        queue.append(other)
                    }
                }
            }
        }
        return distance
    }

    /// The number of a setting in ``distances()``.
    func number(rotations: [Int], offsets: [Int]) -> Int {
        var result: Int = 0
        var stride: Int = 1
        for layer in free {
            result += (rotations[layer] * periods[layer] + offsets[layer]) * stride
            stride *= 8 * periods[layer]
        }
        return result
    }

    /// The anchored settings: every combination of the free layers' eight rotations, each with the one offset that
    /// lights the first target; locked layers as stored. 8 to the power of the free layers.
    func anchored() -> [MoireSetting] {
        let point: (x: Int, y: Int) = targetPoints[0]
        var result: [MoireSetting] = [MoireSetting(rotations: rotations, offsets: offsets)]
        for layer in free {
            var next: [MoireSetting] = []
            for setting in result {
                for rotation in 0..<8 {
                    let sum: Int = Self.ringA[rotation] * point.x + Self.ringB[rotation] * point.y
                    var turned: [Int] = setting.rotations
                    var shifted: [Int] = setting.offsets
                    turned[layer] = rotation
                    shifted[layer] = Self.remainder(-sum, periods[layer])
                    next.append(MoireSetting(rotations: turned, offsets: shifted))
                }
            }
            result = next
        }
        return result
    }
}

// MARK: - The oracle ranges

/// A band and a range of its band-order positions 0 … 19 that one oracle case checks.
struct OracleRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The positions within the band, inside 0 … 19.
    let slots: ClosedRange<Int>

    var testDescription: String { "band \(band) slots \(slots.lowerBound)…\(slots.upperBound)" }
}

@Suite struct MoireObservatoryOracleTests {
    typealias Curriculum = MoireObservatoryCurriculum
    typealias Entry = MoireObservatoryCurriculumEntry
    typealias Level = MoireObservatoryLevel
    typealias Failure = MoireObservatoryCurriculumError

    /// The oracle cases. The planned 12 took up to 13.2 s serial in a scratch run (`certify` costs about 0.05 ms of CPU
    /// per explored state), so bands 4 and 5 are split to about 6 s of CPU a case; `oracle-measure` decides any further
    /// split. The table is only split, never merged.
    static let ranges: [OracleRange] = [
        // BEGIN ORACLE TABLE
        OracleRange(band: 0, slots: 0...19),
        OracleRange(band: 1, slots: 0...19),
        OracleRange(band: 2, slots: 0...19),
        OracleRange(band: 3, slots: 0...2),
        OracleRange(band: 3, slots: 3...4),
        OracleRange(band: 3, slots: 5...7),
        OracleRange(band: 3, slots: 8...9),
        OracleRange(band: 3, slots: 10...12),
        OracleRange(band: 3, slots: 13...14),
        OracleRange(band: 3, slots: 15...17),
        OracleRange(band: 3, slots: 18...19),
        OracleRange(band: 4, slots: 0...2),
        OracleRange(band: 4, slots: 3...4),
        OracleRange(band: 4, slots: 5...5),
        OracleRange(band: 4, slots: 6...6),
        OracleRange(band: 4, slots: 7...8),
        OracleRange(band: 4, slots: 9...9),
        OracleRange(band: 4, slots: 10...11),
        OracleRange(band: 4, slots: 12...12),
        OracleRange(band: 4, slots: 13...14),
        OracleRange(band: 4, slots: 15...17),
        OracleRange(band: 4, slots: 18...19),
        // END ORACLE TABLE
    ]

    /// The most settings of a level that `IndependentSky` counts whole.
    static let smallSettings: Int = 1_024
    /// The model's largest explored count of each band (research D6); printed, never asserted.
    static let modelExplored: [Int] = [145, 2_344, 1_024, 49_360, 76_800]

    /// The stored entries (decoded once per process by `MoireObservatoryCurriculumTests`).
    static func storedEntries() throws -> [Entry] {
        try MoireObservatoryCurriculumTests.stored.get().entries
    }

    // MARK: PlainBits against the fixed levels (T-R03G2203-026)

    /// On the nine fixed levels of at most 1,024 settings: every judgement, the revealing count and every distance
    /// equal `IndependentSky`'s. On `r03-g22-wide` (491,520 settings): 200 drawn settings.
    @Test func plainBitsEqualsTheReferenceOnTheFixedLevels() throws {
        var whole: Int = 0
        for level in try MoireObservatoryFixtures.all() {
            let bits: PlainBits = PlainBits(level)
            if bits.settingCount > Self.smallSettings {
                var random: LCG = LCG(seed: 1)
                for _ in 0..<200 {
                    var dials: [Int] = []
                    for layer in bits.free { dials.append(random.next(8 * bits.periods[layer])) }
                    let setting: MoireSetting = bits.setting(dials: dials)
                    #expect(bits.judgement(setting) == IndependentSky.judgement(level, setting), "\(level.id)")
                }
                continue
            }
            whole += 1
            let settings: [MoireSetting] = IndependentSky.allSettings(level)
            let reference: [MoireSetting: Int] = IndependentSky.reachable(level)
            let distances: [Int] = bits.distances()
            var solved: [MoireSetting] = []
            for setting in settings {
                let text: String = IndependentSky.judgement(level, setting)
                #expect(bits.judgement(setting) == text, "\(level.id) \(setting.line)")
                if text.hasPrefix("solved:") { solved.append(setting) }
                let number: Int = bits.number(rotations: setting.rotations, offsets: setting.offsets)
                #expect(distances[number] == reference[setting], "\(level.id) \(setting.line): distance")
            }
            let counted: (judged: Int, revealing: Int, found: [MoireSetting]) = bits.countAll()
            #expect(counted.judged == settings.count, "\(level.id): settings")
            #expect(distances.count == settings.count, "\(level.id): distances")
            #expect(counted.revealing == solved.count, "\(level.id): revealing settings")
            #expect(counted.found == Array(solved.prefix(8)), "\(level.id): the revealing settings")
        }
        #expect(whole == 9)
    }

    /// The counts written in the fixtures' own comments: 1, 0, 0, 0, 2, 3, 2, 1, (wide), 2.
    @Test func plainBitsCountsTheFixedLevels() throws {
        let expected: [String: Int] = [
            "r03-g22-fx-small": 1, "r03-g22-cx-parity": 0, "r03-g22-cx-forbidden": 0, "r03-g22-cx-strays": 0,
            "r03-g22-pair": 2, "r03-g22-trio": 3, "r03-g22-quad": 2, "r03-g22-locked": 1, "r03-g22-tight": 2,
        ]
        for level in try MoireObservatoryFixtures.all() {
            guard let count = expected[level.id] else { continue }
            #expect(PlainBits(level).countAll().revealing == count, "\(level.id)")
        }
    }

    // MARK: The range cases (T-R03G2203-027)

    /// The table covers the 100 levels once each, and exactly 40 levels have at most 1,024 settings.
    @Test func rangesCoverTheCatalogOnce() throws {
        let entries: [Entry] = try Self.storedEntries()
        try #require(entries.count == 100)
        var times: [Int] = Array(repeating: 0, count: 100)
        for range in Self.ranges {
            try #require(range.band >= 0 && range.band < 5 && range.slots.upperBound < 20)
            for slot in range.slots { times[20 * range.band + slot] += 1 }
        }
        #expect(times == Array(repeating: 1, count: 100))
        var small: Int = 0
        for entry in entries where PlainBits(entry.level).settingCount <= Self.smallSettings { small += 1 }
        #expect(small == 40)
    }

    /// `certify` of the stored edits: depth = moves, branching 64, 100,000 nodes, the promise `.goal`.
    static func certificate(_ entry: Entry) throws -> PuzzleCertificate {
        let rules: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: entry.level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: entry.moveCount, maxBranching: 64,
                                                        nodeBudget: 100_000)
        let level: PuzzleLevel<MoireObservatoryPuzzle> = try PuzzleLevel<MoireObservatoryPuzzle>(
            rulesID: rules.rulesID, start: rules.start, solution: entry.moves, uniqueness: .goal, budget: budget)
        return PuzzleValidator.certify(level, rules: rules)
    }

    /// `PlainBits` against `IndependentSky` on the anchored settings, the start and the target. Exactly one anchored
    /// setting reveals: a revealing setting lights the first target in every layer, so it is anchored.
    static func checkAnchored(_ entry: Entry, _ bits: PlainBits) {
        let id: String = entry.level.id
        let anchored: [MoireSetting] = bits.anchored()
        var expected: Int = 1
        for _ in bits.free { expected *= 8 }
        #expect(anchored.count == expected, "\(id): anchored settings")
        var revealing: [MoireSetting] = []
        for setting in anchored {
            let text: String = bits.judgement(setting)
            #expect(IndependentSky.judgement(entry.level, setting) == text, "\(id) \(setting.line)")
            if text.hasPrefix("solved:") { revealing.append(setting) }
        }
        #expect(revealing == [entry.target], "\(id): the revealing anchored settings")
        for setting in [entry.level.startSetting, entry.target] {
            #expect(IndependentSky.judgement(entry.level, setting) == bits.judgement(setting), "\(id) \(setting.line)")
        }
        #expect(!bits.judgement(entry.level.startSetting).hasPrefix("solved:"), "\(id): the start reveals")
    }

    /// The whole count and the distance by `IndependentSky`, for a level of at most 1,024 settings.
    static func checkWhole(_ entry: Entry) {
        let id: String = entry.level.id
        var revealing: [MoireSetting] = []
        for setting in IndependentSky.allSettings(entry.level)
        where IndependentSky.judgement(entry.level, setting).hasPrefix("solved:") {
            revealing.append(setting)
        }
        #expect(revealing == [entry.target], "\(id): IndependentSky's revealing settings")
        #expect(IndependentSky.reachable(entry.level)[entry.target] == entry.moveCount, "\(id): IndependentSky depth")
    }

    @Test(arguments: MoireObservatoryOracleTests.ranges)
    func plainOraclesAndCertifyAgree(range: OracleRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = try Self.storedEntries()
        try #require(entries.count == 100)
        var exploredMax: Int = 0
        for slot in range.slots {
            let entry: Entry = entries[20 * range.band + slot]
            let id: String = entry.level.id
            let bits: PlainBits = PlainBits(entry.level)
            let counted: (judged: Int, revealing: Int, found: [MoireSetting]) = bits.countAll()
            #expect(counted.judged == bits.settingCount, "\(id): every setting is judged")
            #expect(counted.revealing == 1, "\(id): plain count")
            #expect(counted.found == [entry.target], "\(id): plain target")
            let number: Int = bits.number(rotations: entry.target.rotations, offsets: entry.target.offsets)
            #expect(bits.distances()[number] == entry.moveCount, "\(id): plain depth")
            Self.checkAnchored(entry, bits)
            if bits.settingCount <= Self.smallSettings { Self.checkWhole(entry) }
            let certified: PuzzleCertificate = try Self.certificate(entry)
            #expect(certified.verdict == .valid, "\(id): verdict \(certified.verdict)")
            #expect(certified.solvedStates == 1, "\(id): solved states")
            #expect(certified.shortest == entry.moveCount, "\(id): shortest")
            exploredMax = max(exploredMax, certified.explored)
        }
        let elapsed: String = MoireObservatoryCurriculumTests.seconds(clock.now - started)
        print("PROBE oracle-explored-max \(exploredMax) model \(Self.modelExplored[range.band]) (band maximum) "
              + range.testDescription)
        print("PROBE oracle-seconds \(range.testDescription) proof - oracle \(elapsed)")
    }
}

// MARK: - The stored file as a tree

/// The contrast of a stored entry (contracts/catalog-resource.md §Form).
struct TreeContrast: Codable, Equatable {
    var move: MoireDialEdit
    var reason: String
}

/// One stored entry with exactly the keys of contracts/catalog-resource.md; `idea` and `note` are absent when nil.
struct TreeEntry: Codable, Equatable {
    var attempt: Int
    var authored: Bool
    var band: Int
    var contrast: TreeContrast
    var idea: String?
    var index: Int
    var level: StoredJSONValue
    var moveCount: Int
    var moves: [MoireDialEdit]
    var note: String?
    var palette: String
    var repairs: Int
    var slot: Int
    var solutionCount: Int
    var target: String
    var tier: Int
    var variety: [String: Double]
    var work: Int
    var world: Int
}

/// The stored document with exactly the top-level keys of contracts/catalog-resource.md.
struct TreeDocument: Codable, Equatable {
    var digest: String
    var entries: [TreeEntry]
    var id: String
    var rejections: [String: Int]
    var schema: Int
    var seed: String

    /// The digest of the tree alone: per entry the SHA-256 of the level object's canonical bytes, the move count and
    /// the target line, under the document's own id.
    func ownDigest() throws -> String {
        var text: String = id + "\n"
        for entry in entries {
            let fingerprint: String = StableHash.sha256Hex(Array(try CanonicalJSON.data(entry.level)))
            text += fingerprint + " " + String(entry.moveCount) + " " + entry.target + "\n"
        }
        return StableHash.sha256Hex(Array(text.utf8))
    }

    /// Field `key` of entry `index`'s level object, or nil.
    func levelField(_ index: Int, _ key: String) -> StoredJSONValue? {
        guard case .object(let fields) = entries[index].level else { return nil }
        return fields[key]
    }

    /// Sets field `key` of entry `index`'s level object.
    mutating func setLevel(_ index: Int, _ key: String, _ value: StoredJSONValue) {
        guard case .object(var fields) = entries[index].level else { return }
        fields[key] = value
        entries[index].level = .object(fields)
    }
}

// MARK: - The documented check order

/// The decoder's checks in the order of data-model.md §Decoder, on a tree, with the committed rules of R03-G22-01 and
/// R03-G22-02 only (never the decoder under test; S12 alone reads the compiler's key, which has its own tests).
enum CheckOrder {
    /// The id of catalog position `index`, written out: "mo-001" … "mo-100".
    static func id(_ index: Int) -> String {
        let digits: String = String(index + 1)
        return "mo-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    /// The level of a tree value through the canonical bytes, or nil when it is refused.
    static func level(_ value: StoredJSONValue) -> MoireObservatoryLevel? {
        guard let data = try? CanonicalJSON.data(value) else { return nil }
        return try? MoireObservatoryLevel.decode(data)
    }

    /// Every failing check, in the documented order. S1 … S7 stop the walk, since the later checks need them.
    static func failures(_ document: TreeDocument) -> [String] {
        if document.schema != 1 { return ["S1"] }
        if document.id != "moire-observatory" { return ["S2"] }
        if document.entries.count != 100 { return ["S3"] }
        for index in 0..<100 where document.entries[index].band != index / 20 { return ["S4"] }
        for index in 0..<100 {
            let entry: TreeEntry = document.entries[index]
            if entry.index != index || document.levelField(index, "id") != .string(id(index)) { return ["S5"] }
        }
        var levels: [MoireObservatoryLevel] = []
        for entry in document.entries {
            guard let decoded = level(entry.level) else { return ["S6"] }
            levels.append(decoded)
        }
        for decoded in levels where decoded.certifiedImpossible { return ["S7"] }
        var failed: Set<String> = []
        for index in 0..<100 {
            for check in entryFailures(document.entries[index], levels[index], position: index % 20) {
                failed.insert(check)
            }
        }
        if repeats(levels) { failed.insert("S12") }
        if (try? document.ownDigest()) != document.digest { failed.insert("S13") }
        var result: [String] = []
        for check in ["S8", "S9", "S10", "S11", "idea", "contrast", "verify", "authored", "S12", "S13"]
        where failed.contains(check) {
            result.append(check)
        }
        return result
    }

    /// The failing checks of one entry: S8 … S11, idea, contrast, verify and authored.
    static func entryFailures(_ entry: TreeEntry, _ level: MoireObservatoryLevel, position: Int) -> [String] {
        var failed: [String] = []
        let puzzle: MoireObservatoryPuzzle = MoireObservatoryPuzzle(level: level)
        let target: MoireSetting = IndependentSky.setting(entry.target)
        let isBoard: Bool = target.line == entry.target && puzzle.isBoard(target)
        let reveals: Bool = isBoard && IndependentSky.judgement(level, target).hasPrefix("solved:")
        if !reveals { failed.append("S8") }
        let end: MoireSetting? = PuzzleReplay.replayed(puzzle, moves: entry.moves, from: level.startSetting)
        if end != target { failed.append("S9") }
        if entry.moveCount != entry.moves.count { failed.append("S10") }
        if level.budget < entry.moveCount { failed.append("S11") }
        if let idea = entry.idea, MoireObservatoryIdea(rawValue: idea) == nil { failed.append("idea") }
        if reveals, firstContrast(level, target) != entry.contrast { failed.append("contrast") }
        if reveals {
            var changed: Int = 0
            for layer in 0..<level.periods.count {
                if target.rotations[layer] != level.rotations[layer] { changed += 1 }
                if target.offsets[layer] != level.offsets[layer] { changed += 1 }
            }
            let witness: MoireWitness = MoireWitness(target: target, moves: entry.moves, changedEntries: changed,
                                                     solutionCount: 1, work: 1, contrast: nil, certificate: nil,
                                                     contradictsFlag: false)
            if !MoireObservatoryReplay.verify(level, witness: witness) { failed.append("verify") }
        }
        let opens: Bool = position < 2
        if entry.authored != opens || (entry.idea != nil) != opens || (entry.note != nil) != opens {
            failed.append("authored")
        }
        return failed
    }

    /// The edits from `target` that do not reveal, in the order of the moves, with `IndependentSky`'s words.
    static func breakingEdits(_ level: MoireObservatoryLevel, _ target: MoireSetting) -> [TreeContrast] {
        var result: [TreeContrast] = []
        for edit in MoireObservatoryPuzzle(level: level).moves(in: target) {
            guard let next = MoireObservatoryPuzzle(level: level).apply(edit, to: target) else { continue }
            let text: String = IndependentSky.judgement(level, next)
            if !text.hasPrefix("solved:") { result.append(TreeContrast(move: edit, reason: text)) }
        }
        return result
    }

    /// The first of ``breakingEdits(_:_:)``.
    static func firstContrast(_ level: MoireObservatoryLevel, _ target: MoireSetting) -> TreeContrast? {
        breakingEdits(level, target).first
    }

    /// Whether two levels share a geometry key or a fingerprint under the id "mo-key" and budget 40.
    static func repeats(_ levels: [MoireObservatoryLevel]) -> Bool {
        var seen: Set<String> = []
        for level in levels {
            guard let plain = MoireObservatoryCompiler.rebuilt(level, id: "mo-key", budget: 40) else { return true }
            if !seen.insert(MoireObservatoryCompiler.geometryKey(level)).inserted { return true }
            if !seen.insert(plain.fingerprint).inserted { return true }
        }
        return false
    }
}

// MARK: - The 30 tampers

/// The altered copies of data-model.md §Tampers, in its order; the raw value is the case's name in the log.
enum MoireTamper: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case halfFile = "the file cut in half"
    case schemaZero = "schema 0"
    case schemaTwo = "schema 2"
    case otherID = "another catalog id"
    case emptyID = "an empty catalog id"
    case oneEntryLess = "99 entries"
    case oneEntryMore = "101 entries"
    case unevenBands = "21 entries in band 0 and 19 in band 1"
    case exchangedBands = "mo-020 and mo-021 with exchanged bands"
    case exchangedIDs = "mo-003 and mo-004 with exchanged ids"
    case shortID = "mo-001 with the id mo-1"
    case budgetAbove = "mo-001 with budget 41"
    case rotationAbove = "mo-001 with rotation 8"
    case solvedStart = "mo-021 starting at its target"
    case flagged = "mo-050 flagged impossible"
    case targetOffBoard = "mo-001 with target rotation 9"
    case targetHidden = "mo-001 with a board target that does not reveal"
    case lockedEdit = "mo-041 with an edit on its locked layer"
    case missedTarget = "mo-021 with a witness that misses the target"
    case moveCountAbove = "mo-021 with moveCount + 1"
    case budgetBelow = "mo-021 with budget 1"
    case unknownIdea = "mo-001 with an unknown idea"
    case otherContrast = "mo-003 with its second breaking edit as contrast"
    case paddedWitness = "mo-003 with a dial moved away and back"
    case authoredFlag = "mo-003 marked authored"
    case missingNote = "mo-001 without its note"
    case copiedLevel = "mo-003 copied into mo-004"
    case mirroredLevel = "a mirrored mo-061 in place of mo-063"
    case digestDigit = "one digit of the digest"
    case staleDigest = "mo-001 with budget + 1 and the old digest"

    var testDescription: String { rawValue }

    /// The check the tamper is made for, as ``CheckOrder/failures(_:)`` names it ("document": not a document).
    var check: String {
        switch self {
        case .halfFile: return "document"
        case .schemaZero, .schemaTwo: return "S1"
        case .otherID, .emptyID: return "S2"
        case .oneEntryLess, .oneEntryMore: return "S3"
        case .unevenBands, .exchangedBands: return "S4"
        case .exchangedIDs, .shortID: return "S5"
        case .budgetAbove, .rotationAbove, .solvedStart: return "S6"
        case .flagged: return "S7"
        case .targetOffBoard, .targetHidden: return "S8"
        case .lockedEdit, .missedTarget: return "S9"
        case .moveCountAbove: return "S10"
        case .budgetBelow: return "S11"
        case .unknownIdea: return "idea"
        case .otherContrast: return "contrast"
        case .paddedWitness: return "verify"
        case .authoredFlag, .missingNote: return "authored"
        case .copiedLevel, .mirroredLevel: return "S12"
        case .digestDigit, .staleDigest: return "S13"
        }
    }

    /// The stated error.
    var expected: MoireObservatoryCurriculumError {
        switch self {
        case .schemaZero: return .schema(0)
        case .schemaTwo: return .schema(2)
        case .digestDigit, .staleDigest: return .digest
        default: return .resource
        }
    }
}

extension MoireObservatoryOracleTests {
    /// The stored bytes and their tree.
    static func storedTree() throws -> (bytes: Data, tree: TreeDocument) {
        let bytes: Data = try Curriculum.resourceBytes()
        return (bytes: bytes, tree: try JSONDecoder().decode(TreeDocument.self, from: bytes))
    }

    /// The refusal of `data`, or nil when it decodes.
    static func refusal(_ data: Data) -> Failure? {
        let result: Result<Curriculum, Failure> = Result { () throws(Failure) in try Curriculum.decode(data) }
        guard case .failure(let error) = result else { return nil }
        return error
    }

    /// The tree list of `values`.
    static func list(_ values: [Int]) -> StoredJSONValue {
        var items: [StoredJSONValue] = []
        for value in values { items.append(.int(value)) }
        return .array(items)
    }

    /// `level` with its sky mirrored left to right (x becomes width − 1 − x), id `id`. A layer (a, b, o) becomes
    /// (−a, b, a · (width − 1) + o), written with the ring member equal to that normal or to its negative.
    static func mirrored(_ level: Level, id: String) throws -> Level {
        var rotations: [Int] = []
        var offsets: [Int] = []
        for layer in 0..<level.periods.count {
            let a: Int = PlainBits.ringA[level.rotations[layer]]
            let b: Int = PlainBits.ringB[level.rotations[layer]]
            let shifted: Int = a * (level.width - 1) + level.offsets[layer]
            for rotation in 0..<8 {
                let ringA: Int = PlainBits.ringA[rotation]
                let ringB: Int = PlainBits.ringB[rotation]
                if ringA == -a && ringB == b {
                    rotations.append(rotation)
                    offsets.append(PlainBits.remainder(shifted, level.periods[layer]))
                } else if ringA == a && ringB == -b {
                    rotations.append(rotation)
                    offsets.append(PlainBits.remainder(-shifted, level.periods[layer]))
                }
            }
        }
        let targets: (xs: [Int], ys: [Int]) = mirroredPoints(level.targets, width: level.width)
        let veils: (xs: [Int], ys: [Int]) = mirroredPoints(level.forbidden, width: level.width)
        return try Level(id: id, width: level.width, height: level.height, periods: level.periods,
                         rotations: rotations, offsets: offsets, locked: level.locked, targetX: targets.xs,
                         targetY: targets.ys, forbiddenX: veils.xs, forbiddenY: veils.ys,
                         allowance: level.allowance, budget: level.budget)
    }

    /// The mirrored `points`, row-major.
    static func mirroredPoints(_ points: [MoirePoint], width: Int) -> (xs: [Int], ys: [Int]) {
        var moved: [MoirePoint] = []
        for point in points { moved.append(MoirePoint(x: width - 1 - point.x, y: point.y)) }
        moved.sort()
        var xs: [Int] = []
        var ys: [Int] = []
        for point in moved {
            xs.append(point.x)
            ys.append(point.y)
        }
        return (xs: xs, ys: ys)
    }

    /// The level of entry `index` of a tree.
    static func level(_ tree: TreeDocument, _ index: Int) throws -> Level {
        try #require(CheckOrder.level(tree.entries[index].level), "entry \(index) has no level")
    }

    /// Changes `tree` as `tamper` says (every tamper but the cut file). The digest is left to ``bytes(of:stored:)``.
    static func change(_ tree: inout TreeDocument, _ tamper: MoireTamper) throws {
        switch tamper {
        case .halfFile: break
        case .schemaZero: tree.schema = 0
        case .schemaTwo: tree.schema = 2
        case .otherID: tree.id = "moire-observatories"
        case .emptyID: tree.id = ""
        case .oneEntryLess: tree.entries.removeLast()
        case .oneEntryMore: tree.entries.append(tree.entries[99])
        case .unevenBands: tree.entries[20].band = 0
        case .exchangedBands:
            tree.entries[19].band = 1
            tree.entries[20].band = 0
        case .exchangedIDs:
            tree.setLevel(2, "id", .string("mo-004"))
            tree.setLevel(3, "id", .string("mo-003"))
        case .shortID: tree.setLevel(0, "id", .string("mo-1"))
        case .budgetAbove: tree.setLevel(0, "budget", .int(41))
        case .rotationAbove:
            var rotations: [Int] = try level(tree, 0).rotations
            rotations[0] = 8
            tree.setLevel(0, "rotations", list(rotations))
        case .solvedStart:
            let target: MoireSetting = IndependentSky.setting(tree.entries[20].target)
            tree.setLevel(20, "rotations", list(target.rotations))
            tree.setLevel(20, "offsets", list(target.offsets))
        case .flagged: tree.setLevel(49, "certifiedImpossible", .bool(true))
        case .digestDigit:
            let first: String = tree.digest.hasPrefix("0") ? "1" : "0"
            tree.digest = first + String(tree.digest.dropFirst())
        case .staleDigest: tree.setLevel(0, "budget", .int(try level(tree, 0).budget + 1))
        default: try changeEntry(&tree, tamper)
        }
    }

    /// The tampers of S8 … S12: a target, a witness, a count, a budget, a teaching field or a copied level.
    static func changeEntry(_ tree: inout TreeDocument, _ tamper: MoireTamper) throws {
        switch tamper {
        case .targetOffBoard:
            let target: MoireSetting = IndependentSky.setting(tree.entries[0].target)
            var rotations: [Int] = target.rotations
            rotations[0] = 9
            tree.entries[0].target = MoireSetting(rotations: rotations, offsets: target.offsets).line
        case .targetHidden:
            let target: MoireSetting = IndependentSky.setting(tree.entries[0].target)
            var offsets: [Int] = target.offsets
            offsets[0] = (offsets[0] + 1) % (try level(tree, 0).periods[0])
            tree.entries[0].target = MoireSetting(rotations: target.rotations, offsets: offsets).line
        case .lockedEdit:
            let stored: Level = try level(tree, 40)
            let locked: Int = try #require(stored.locked.first, "mo-041 has no locked layer")
            let value: Int = (stored.rotations[locked] + 1) % 8
            tree.entries[40].moves[0] = MoireDialEdit(layer: locked, dial: .rotation, value: value)
        case .missedTarget:
            // A third value of the first edited dial: the edit stays legal and the end differs from the target.
            let edit: MoireDialEdit = tree.entries[20].moves[0]
            let stored: Level = try level(tree, 20)
            let isTurn: Bool = edit.dial == .rotation
            let start: Int = isTurn ? stored.rotations[edit.layer] : stored.offsets[edit.layer]
            var value: Int = 0
            while value == start || value == edit.value { value += 1 }
            tree.entries[20].moves[0] = MoireDialEdit(layer: edit.layer, dial: edit.dial, value: value)
        case .moveCountAbove: tree.entries[20].moveCount += 1
        case .budgetBelow: tree.setLevel(20, "budget", .int(1))
        case .unknownIdea: tree.entries[0].idea = "glow"
        case .otherContrast:
            let target: MoireSetting = IndependentSky.setting(tree.entries[2].target)
            let edits: [TreeContrast] = CheckOrder.breakingEdits(try level(tree, 2), target)
            try #require(edits.count > 1)
            tree.entries[2].contrast = edits[1]
        case .paddedWitness:
            // One dial away from its target value and back: the witness still ends at the target, two edits longer.
            let target: MoireSetting = IndependentSky.setting(tree.entries[2].target)
            let back: Int = target.rotations[1]
            tree.entries[2].moves.append(MoireDialEdit(layer: 1, dial: .rotation, value: (back + 1) % 8))
            tree.entries[2].moves.append(MoireDialEdit(layer: 1, dial: .rotation, value: back))
            tree.entries[2].moveCount += 2
            try #require(tree.entries[2].moveCount <= (try level(tree, 2).budget), "the padding fits the budget")
        case .authoredFlag: tree.entries[2].authored = true
        case .missingNote: tree.entries[0].note = nil
        case .copiedLevel:
            tree.entries[3].level = tree.entries[2].level
            tree.setLevel(3, "id", .string("mo-004"))
            tree.entries[3].target = tree.entries[2].target
            tree.entries[3].moves = tree.entries[2].moves
            tree.entries[3].moveCount = tree.entries[2].moveCount
            tree.entries[3].contrast = tree.entries[2].contrast
        case .mirroredLevel: try placeMirror(&tree)
        default: Issue.record("\(tamper.rawValue) has no change")
        }
    }

    /// Puts the mirrored mo-061 in the place of mo-063, with the target, witness, move count and contrast of a solve
    /// of the mirrored level, so that only the repeated geometry key can refuse it.
    static func placeMirror(_ tree: inout TreeDocument) throws {
        let source: Level = try level(tree, 60)
        let copy: Level = try mirrored(source, id: "mo-063")
        #expect(PlainBits(copy).countAll().revealing == 1)
        #expect(MoireObservatoryCompiler.geometryKey(copy) == MoireObservatoryCompiler.geometryKey(source))
        let plainSource: Level = try #require(MoireObservatoryCompiler.rebuilt(source, id: "mo-key", budget: 40))
        let plainCopy: Level = try #require(MoireObservatoryCompiler.rebuilt(copy, id: "mo-key", budget: 40))
        #expect(plainSource.fingerprint != plainCopy.fingerprint)
        guard case .solved(let witness) = try MoireObservatorySolver.solve(copy) else {
            Issue.record("the mirrored mo-061 does not solve")
            return
        }
        let contrast: MoireContrast = try #require(witness.contrast)
        tree.entries[62].level = try JSONDecoder().decode(StoredJSONValue.self, from: copy.canonicalData())
        tree.entries[62].target = witness.target.line
        tree.entries[62].moves = witness.moves
        tree.entries[62].moveCount = witness.moveCount
        tree.entries[62].contrast = TreeContrast(move: contrast.move, reason: contrast.reason.canonicalText)
    }

    // MARK: Tests (T-R03G2203-031)

    /// The tree of the stored file re-encodes byte for byte, carries its own digest, fails no check and decodes, so a
    /// tamper differs from the stored file only by its change and its recomputed digest. The table holds 30 tampers
    /// that cover every check.
    @Test func storedTreeReencodesAndPassesEveryCheck() throws {
        let stored: (bytes: Data, tree: TreeDocument) = try Self.storedTree()
        #expect(try CanonicalJSON.data(stored.tree) == stored.bytes)
        #expect(try stored.tree.ownDigest() == stored.tree.digest)
        #expect(CheckOrder.failures(stored.tree) == [])
        #expect(Self.refusal(stored.bytes) == nil)
        #expect(MoireTamper.allCases.count == 30)
        var checks: Set<String> = []
        for tamper in MoireTamper.allCases { checks.insert(tamper.check) }
        var expected: Set<String> = ["document", "idea", "contrast", "verify", "authored"]
        for step in 1...13 { expected.insert("S\(step)") }
        #expect(checks == expected)
    }

    /// One tamper: the documented order first fails at its check, and the decoder throws its stated error.
    @Test(arguments: MoireTamper.allCases)
    func tamperIsRefused(tamper: MoireTamper) throws {
        let stored: (bytes: Data, tree: TreeDocument) = try Self.storedTree()
        let data: Data
        if tamper == .halfFile {
            data = Data(stored.bytes.prefix(stored.bytes.count / 2))
            #expect((try? JSONDecoder().decode(TreeDocument.self, from: data)) == nil)
        } else {
            var tree: TreeDocument = stored.tree
            try Self.change(&tree, tamper)
            if tamper.check != "S13" { tree.digest = try tree.ownDigest() }
            data = try CanonicalJSON.data(tree)
            #expect(tree != stored.tree, "the tamper changes nothing")
            let failures: [String] = CheckOrder.failures(tree)
            #expect(failures.first == tamper.check, "reached \(failures)")
            print("PROBE tamper \(tamper.check) checks \(failures.joined(separator: ",")): \(tamper.rawValue)")
        }
        let found: Failure? = Self.refusal(data)
        #expect(found == tamper.expected, "refused with \(String(describing: found))")
        #expect(found?.reasonCode == "r3-g22.curriculum")
    }

    /// Two faults at once give the earlier refusal, and three stored fields that no tamper of the table covers are
    /// refused: an index out of place, a contrast with another reason, and an idea and note on a generated level.
    @Test func earlierRefusalsWinAndFurtherFieldsAreChecked() throws {
        let stored: (bytes: Data, tree: TreeDocument) = try Self.storedTree()
        let zeros: String = String(repeating: "0", count: 64)
        var tree: TreeDocument = stored.tree
        tree.schema = 2
        tree.digest = zeros
        #expect(Self.refusal(try CanonicalJSON.data(tree)) == .schema(2))
        tree = stored.tree
        tree.id = "moire-observatories"
        tree.digest = zeros
        #expect(Self.refusal(try CanonicalJSON.data(tree)) == .resource)
        tree = stored.tree
        tree.entries[4].index = 5
        #expect(Self.refusal(try CanonicalJSON.data(tree)) == .resource)
        tree = stored.tree
        tree.entries[2].contrast.reason = "strays:9"
        #expect(Self.refusal(try CanonicalJSON.data(tree)) == .resource)
        tree = stored.tree
        tree.entries[2].idea = "turn"
        tree.entries[2].note = "A note."
        #expect(Self.refusal(try CanonicalJSON.data(tree)) == .resource)
    }
}
