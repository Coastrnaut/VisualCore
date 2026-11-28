// ErosionPainterLevel — feature 521 (R02-G23-01) T-R02G2301-002 (FR-R02G2301-001, 002, 005, 010, 014, 015;
// clarifications Q1, Q4, Q5; research R13, R15). An immutable, checked Erosion Painter level: the grid of whole-number
// heights between the bedrock floor and the ceiling, the edge outlets, the protected ridges with their guards, the
// flood basin, the target canyon with its drains, heights and tolerances, the editable cells and reserve, the clouds
// and fixed rain, the erosion rate and capacity, the epochs and the action budget. A level is refused when a value is
// out of range, a cell is off the board or listed twice, features overlap where they must not, nothing can be edited
// or rained on, no rain is possible, or its starting arrangement already wins. Its fingerprint is the SHA-256 hex of
// its canonical JSON (schema 1, sorted keys, fingerprint excluded; cell lists in ascending (row, column) except
// outlets and canyon, which keep their numbered order; heights row by row); decode re-checks every rule. Modelled on
// `MyceliumArchitectLevel` (feature 511).
// Feature 522 (R02-G23-02) T-R02G2302-002 (FR-R02G2302-009; clarification Q1) adds optional rain sites: nil (the
// default, omitted from the stored form and the fingerprint, so such a level is exactly feature 521's) or 2 … 12
// distinct cells on the board, neither an outlet nor a fixed rain cell, stored in ascending (row, column); with rain
// sites, clouds may be placed only on them. Refusals "rain site count", "rain site" (off the board) and "rain site
// taken" come after the range and overlap checks and before "nothing playable".

import Foundation
import VisualCoreMath

/// A checked Erosion Painter level.
public struct ErosionPainterLevel: Sendable, Equatable {
    /// The stored-form schema.
    public static let schema = 1
    /// The difficulty range.
    public static let difficulties = 1...5
    /// The grid width and height range.
    public static let sides = 4...16
    /// The bedrock floor range.
    public static let floors = 0...59
    /// The highest ceiling; a ceiling lies in floor + 1 … 60.
    public static let ceilingLimit = 60
    /// The outlet count range.
    public static let outletCounts = 1...3
    /// The canyon cell count range.
    public static let canyonCounts = 1...32
    /// The drainage tolerance range t_d.
    public static let drainageTolerances = 0...2
    /// The depth tolerance range t_h.
    public static let depthTolerances = 0...4
    /// The material reserve range.
    public static let reserves = 0...64
    /// The placed cloud limit range.
    public static let cloudLimits = 0...6
    /// The fixed rain cell count range.
    public static let fixedRainCounts = 0...8
    /// The rain amount range a.
    public static let rainAmounts = 1...8
    /// The erosion rate range k.
    public static let erosionRates = 1...4
    /// The highest capacity factor; q lies in k … 8.
    public static let capacityLimit = 8
    /// The epoch count range E.
    public static let epochRange = 1...32
    /// The action budget range.
    public static let budgets = 1...24
    /// The rain site count range (feature 522).
    public static let rainSiteCounts = 2...12

    /// The level's slug.
    public let id: String
    /// The level's seed.
    public let seed: UInt64
    /// The difficulty, 1 … 5.
    public let difficulty: Int
    /// The grid width W, 4 … 16.
    public let width: Int
    /// The grid height H, 4 … 16.
    public let height: Int
    /// The starting heights, [row][column], each in floor … ceiling.
    public let heights: [[Int]]
    /// The bedrock floor, 0 … 59.
    public let floor: Int
    /// The ceiling of the player's raises, floor + 1 … 60.
    public let ceiling: Int
    /// The outlets, 1 … 3 edge cells, in their numbered order.
    public let outlets: [ErosionPainterCell]
    /// The protected ridges, in ascending (row, column).
    public let ridges: [ErosionPainterRidge]
    /// The flood basin cells, in ascending (row, column).
    public let basin: [ErosionPainterCell]
    /// The target canyon, 1 … 32 cells, in their numbered order.
    public let canyon: [ErosionPainterCanyonCell]
    /// The drainage tolerance t_d, 0 … 2.
    public let drainageTolerance: Int
    /// The depth tolerance t_h, 0 … 4.
    public let depthTolerance: Int
    /// The editable cells, in ascending (row, column).
    public let editable: [ErosionPainterCell]
    /// The material reserve, 0 … 64.
    public let reserve: Int
    /// The placed cloud limit, 0 … 6.
    public let maxClouds: Int
    /// The fixed rain cells, 0 … 8, in ascending (row, column).
    public let fixedRain: [ErosionPainterCell]
    /// The rain amount a of each cloud per epoch, 1 … 8.
    public let rainAmount: Int
    /// The erosion rate k, 1 … 4.
    public let erosionRate: Int
    /// The capacity factor q, k … 8.
    public let capacity: Int
    /// The epochs E of a run, 1 … 32.
    public let epochs: Int
    /// The action budget, 1 … 24.
    public let budget: Int
    /// Whether a tutorial precedes play.
    public let tutorial: Bool
    /// The rain sites, 2 … 12 cells in ascending (row, column), the only cells that take a placed cloud; or nil:
    /// clouds anywhere (feature 521's behaviour; omitted from the stored form and the fingerprint). Feature 522.
    public let rainSites: [ErosionPainterCell]?
    /// The SHA-256 hex of the canonical JSON content.
    public let fingerprint: String

    /// A level of the given values, checked.
    ///
    /// - Throws: `.level(name)` naming the first value outside its range or rule.
    public init(id: String, seed: UInt64, difficulty: Int, width: Int, height: Int, heights: [[Int]], floor: Int,
                ceiling: Int, outlets: [ErosionPainterCell], ridges: [ErosionPainterRidge],
                basin: [ErosionPainterCell], canyon: [ErosionPainterCanyonCell], drainageTolerance: Int,
                depthTolerance: Int, editable: [ErosionPainterCell], reserve: Int, maxClouds: Int,
                fixedRain: [ErosionPainterCell], rainAmount: Int, erosionRate: Int, capacity: Int, epochs: Int,
                budget: Int, tutorial: Bool, rainSites: [ErosionPainterCell]? = nil) throws(ErosionPainterError) {
        try self.init(id: id, seed: seed, difficulty: difficulty, width: width, height: height, heights: heights,
                      floor: floor, ceiling: ceiling, outlets: outlets, ridges: ridges, basin: basin, canyon: canyon,
                      drainageTolerance: drainageTolerance, depthTolerance: depthTolerance, editable: editable,
                      reserve: reserve, maxClouds: maxClouds, fixedRain: fixedRain, rainAmount: rainAmount,
                      erosionRate: erosionRate, capacity: capacity, epochs: epochs, budget: budget,
                      tutorial: tutorial, refusingAWin: true, rainSites: rainSites)
    }

    /// A level of the given values, checked; the "already won" rule only when `refusingAWin` (a probe that only reads
    /// reports passes false).
    init(id: String, seed: UInt64, difficulty: Int, width: Int, height: Int, heights: [[Int]], floor: Int,
         ceiling: Int, outlets: [ErosionPainterCell], ridges: [ErosionPainterRidge], basin: [ErosionPainterCell],
         canyon: [ErosionPainterCanyonCell], drainageTolerance: Int, depthTolerance: Int,
         editable: [ErosionPainterCell], reserve: Int, maxClouds: Int, fixedRain: [ErosionPainterCell],
         rainAmount: Int, erosionRate: Int, capacity: Int, epochs: Int, budget: Int, tutorial: Bool,
         refusingAWin: Bool, rainSites: [ErosionPainterCell]? = nil) throws(ErosionPainterError) {
        guard Self.isSlug(id) else { throw .level("id") }
        guard Self.difficulties.contains(difficulty) else { throw .level("difficulty") }
        guard Self.sides.contains(width) else { throw .level("width") }
        guard Self.sides.contains(height) else { throw .level("height") }
        guard Self.floors.contains(floor) else { throw .level("floor") }
        guard ceiling > floor, ceiling <= Self.ceilingLimit else { throw .level("ceiling") }
        guard heights.count == height else { throw .level("heights") }
        for line in heights {
            guard line.count == width else { throw .level("heights") }
            for value in line where value < floor || value > ceiling { throw .level("heights") }
        }
        func onBoard(_ c: ErosionPainterCell) -> Bool {
            (0..<width).contains(c.column) && (0..<height).contains(c.row)
        }
        func valid(_ cells: [ErosionPainterCell]) -> Bool {
            cells.allSatisfy(onBoard) && Set(cells).count == cells.count
        }
        guard Self.outletCounts.contains(outlets.count) else { throw .level("outlet count") }
        guard valid(outlets) else { throw .level("outlet") }
        for c in outlets where !(c.column == 0 || c.row == 0 || c.column == width - 1 || c.row == height - 1) {
            throw .level("outlet edge")
        }
        let outletSet = Set(outlets)
        let ridgeCells = ridges.map { $0.cell }
        guard valid(ridgeCells) else { throw .level("ridge") }
        for r in ridges where r.guardHeight < floor || r.guardHeight > ceiling { throw .level("ridge guard") }
        let ridgeSet = Set(ridgeCells)
        guard ridgeSet.isDisjoint(with: outletSet) else { throw .level("ridge on outlet") }
        guard valid(basin) else { throw .level("basin") }
        guard Set(basin).isDisjoint(with: outletSet) else { throw .level("basin on outlet") }
        guard Set(basin).isDisjoint(with: ridgeSet) else { throw .level("basin on ridge") }
        guard Self.canyonCounts.contains(canyon.count) else { throw .level("canyon count") }
        let canyonCells = canyon.map { $0.cell }
        guard valid(canyonCells) else { throw .level("canyon") }
        guard Set(canyonCells).isDisjoint(with: outletSet) else { throw .level("canyon on outlet") }
        guard Set(canyonCells).isDisjoint(with: ridgeSet) else { throw .level("canyon on ridge") }
        for c in canyon where c.targetHeight < floor || c.targetHeight > ceiling { throw .level("canyon height") }
        for c in canyon where !onBoard(c.cell.moved(c.drain)) { throw .level("canyon drain") }
        guard Self.drainageTolerances.contains(drainageTolerance) else { throw .level("drainage tolerance") }
        guard Self.depthTolerances.contains(depthTolerance) else { throw .level("depth tolerance") }
        guard valid(editable) else { throw .level("editable") }
        guard Set(editable).isDisjoint(with: outletSet) else { throw .level("editable on outlet") }
        guard Set(editable).isDisjoint(with: ridgeSet) else { throw .level("editable on ridge") }
        guard Self.reserves.contains(reserve) else { throw .level("reserve") }
        guard Self.cloudLimits.contains(maxClouds) else { throw .level("max clouds") }
        guard Self.fixedRainCounts.contains(fixedRain.count) else { throw .level("fixed rain count") }
        guard valid(fixedRain) else { throw .level("fixed rain") }
        guard Set(fixedRain).isDisjoint(with: outletSet) else { throw .level("fixed rain on outlet") }
        guard Self.rainAmounts.contains(rainAmount) else { throw .level("rain amount") }
        guard Self.erosionRates.contains(erosionRate) else { throw .level("erosion rate") }
        guard capacity >= erosionRate, capacity <= Self.capacityLimit else { throw .level("capacity") }
        guard Self.epochRange.contains(epochs) else { throw .level("epochs") }
        guard Self.budgets.contains(budget) else { throw .level("budget") }
        if let rainSites {
            guard Self.rainSiteCounts.contains(rainSites.count), Set(rainSites).count == rainSites.count else {
                throw .level("rain site count")
            }
            guard rainSites.allSatisfy(onBoard) else { throw .level("rain site") }
            let fixedSet = Set(fixedRain)
            guard rainSites.allSatisfy({ !outletSet.contains($0) && !fixedSet.contains($0) }) else {
                throw .level("rain site taken")
            }
        }
        guard !editable.isEmpty || maxClouds > 0 else { throw .level("nothing playable") }
        guard !fixedRain.isEmpty || maxClouds > 0 else { throw .level("no rain") }
        let sortedRidges = ridges.sorted { $0.cell < $1.cell }
        let content = Content(schema: Self.schema, id: id, seed: seed, difficulty: difficulty, width: width,
                              height: height, heights: heights, floor: floor, ceiling: ceiling, outlets: outlets,
                              ridges: sortedRidges, basin: basin.sorted(), canyon: canyon,
                              drainageTolerance: drainageTolerance, depthTolerance: depthTolerance,
                              editable: editable.sorted(), reserve: reserve, maxClouds: maxClouds,
                              fixedRain: fixedRain.sorted(), rainAmount: rainAmount, erosionRate: erosionRate,
                              capacity: capacity, epochs: epochs, budget: budget, tutorial: tutorial,
                              rainSites: rainSites?.sorted())
        guard let data = try? Self.encoder.encode(content) else { throw .malformed("encode") }
        self.id = id
        self.seed = seed
        self.difficulty = difficulty
        self.width = width
        self.height = height
        self.heights = heights
        self.floor = floor
        self.ceiling = ceiling
        self.outlets = outlets
        self.ridges = sortedRidges
        self.basin = basin.sorted()
        self.canyon = canyon
        self.drainageTolerance = drainageTolerance
        self.depthTolerance = depthTolerance
        self.editable = editable.sorted()
        self.reserve = reserve
        self.maxClouds = maxClouds
        self.fixedRain = fixedRain.sorted()
        self.rainAmount = rainAmount
        self.erosionRate = erosionRate
        self.capacity = capacity
        self.epochs = epochs
        self.budget = budget
        self.tutorial = tutorial
        self.rainSites = rainSites?.sorted()
        self.fingerprint = StableHash.sha256Hex(Array(data))
        if refusingAWin {
            guard !ErosionPainterErosion.report(self, arrangement: start).wins else { throw .level("already won") }
        }
    }

    /// The starting arrangement: no edits, no clouds.
    public var start: ErosionPainterArrangement { ErosionPainterArrangement(edits: [], clouds: []) }

    /// The erosion report of the starting arrangement.
    public var startReport: ErosionPainterReport { ErosionPainterErosion.report(self, arrangement: start) }

    /// The material total of the level, Σ heights + reserve: every ledger total of every arrangement and epoch.
    public var materialTotal: Int {
        var total = reserve
        for line in heights {
            for value in line { total += value }
        }
        return total
    }

    /// Whether `cell` is on the board.
    public func contains(_ cell: ErosionPainterCell) -> Bool {
        (0..<width).contains(cell.column) && (0..<height).contains(cell.row)
    }

    /// Whether `cell` may take a placed cloud as far as rain sites go: every cell without rain sites, else only a rain
    /// site (feature 522).
    public func isRainSite(_ cell: ErosionPainterCell) -> Bool {
        guard let rainSites else { return true }
        return rainSites.contains(cell)
    }

    /// The heights with `arrangement`'s edits applied, [row][column] (edits off the board are ignored).
    public func heights(with arrangement: ErosionPainterArrangement) -> [[Int]] {
        var result = heights
        for edit in arrangement.edits where contains(edit.cell) {
            result[edit.cell.row][edit.cell.column] += edit.delta
        }
        return result
    }

    /// The reserve left after `arrangement`'s edits: reserve − Σ delta (a raise takes one unit, a lower returns one).
    public func reserveLeft(with arrangement: ErosionPainterArrangement) -> Int {
        var left = reserve
        for edit in arrangement.edits { left -= edit.delta }
        return left
    }

    // MARK: Words (FR-R02G2301-014)

    /// A whole number in words with grouped digits, "15 424".
    public static func grouped(_ value: Int) -> String {
        let digits = String(abs(value))
        var out = ""
        for (i, ch) in digits.enumerated() {
            if i > 0 && (digits.count - i) % 3 == 0 { out.append(" ") }
            out.append(ch)
        }
        return value < 0 ? "−" + out : out
    }

    /// A cell in words: its height with the arrangement applied, where its water goes and its flow in the first epoch,
    /// and what it is: "(4, 2): height 12, drains east, flow 12, canyon target 10".
    public func cellDescription(_ cell: ErosionPainterCell, arrangement: ErosionPainterArrangement,
                                report: ErosionPainterReport) -> String {
        guard contains(cell) else { return "\(cell.words): off the board" }
        var parts = ["height \(Self.grouped(report.startHeights[cell.row][cell.column]))"]
        if let first = report.epochs.first {
            parts.append(first.drains[cell.row][cell.column].words)
            parts.append("flow \(Self.grouped(first.flow[cell.row][cell.column]))")
        }
        for ridge in ridges where ridge.cell == cell { parts.append("ridge, guard \(Self.grouped(ridge.guardHeight))") }
        if basin.contains(cell) { parts.append("flood basin") }
        for target in canyon where target.cell == cell {
            parts.append("canyon target \(Self.grouped(target.targetHeight))")
        }
        if fixedRain.contains(cell) { parts.append("fixed rain") }
        if arrangement.clouds.contains(cell) { parts.append("rain cloud") }
        return "\(cell.words): " + parts.joined(separator: ", ")
    }

    /// A failure in words: "ridge (1, 1) worn to 7, below its guard 8, on epoch 5".
    public func failureDescription(_ failure: ErosionPainterFailure) -> String {
        switch failure {
        case let .flood(epoch, cell, flow):
            "flood basin \(cell.words) floods with flow \(Self.grouped(flow)) on epoch \(epoch)"
        case let .ridge(epoch, cell, height, guardHeight):
            "ridge \(cell.words) worn to \(Self.grouped(height)), below its guard \(Self.grouped(guardHeight)), "
                + "on epoch \(epoch)"
        case let .drainage(cell, drain, target, mismatches, tolerance):
            "canyon \(cell.words) \(drain.words) instead of draining \(target.words); "
                + (mismatches == 1 ? "1 canyon cell" : "\(mismatches) canyon cells")
                + " off the target drainage, tolerance \(tolerance)"
        case let .depth(cell, height, target, tolerance):
            "canyon \(cell.words) depth \(Self.grouped(height)) of target \(Self.grouped(target)), "
                + "tolerance \(tolerance)"
        }
    }

    /// The ledger in words: "ledger 412: ground 380, reserve 20, exported 12".
    public func ledgerDescription(_ ledger: ErosionPainterLedger) -> String {
        "ledger \(Self.grouped(ledger.total)): ground \(Self.grouped(ledger.ground)), reserve "
            + "\(Self.grouped(ledger.reserve)), exported \(Self.grouped(ledger.exported))"
    }

    /// The progress in words: "canyon 5 of 6 cells on target; ridges held; basin dry; 4 actions left". A canyon cell
    /// is on target when it drains toward its target and its height is within the depth tolerance on the final
    /// heights; a worn ridge or a flooding basin is named in place of "ridges held" or "basin dry".
    public func progressDescription(report: ErosionPainterReport, actionsLeft: Int) -> String {
        var onTarget = 0
        for target in canyon {
            let row = target.cell.row
            let column = target.cell.column
            if report.finalDrains[row][column] == .toward(target.drain)
                && abs(report.finalHeights[row][column] - target.targetHeight) <= depthTolerance {
                onTarget += 1
            }
        }
        var parts = ["canyon \(onTarget) of \(canyon.count) cells on target"]
        if let failure = report.failure, case .ridge = failure {
            parts.append(failureDescription(failure))
        } else {
            parts.append("ridges held")
        }
        parts.append(report.basinWater > 0 ? "basin floods, flow \(Self.grouped(report.basinWater))" : "basin dry")
        parts.append(actionsLeft == 1 ? "1 action left" : "\(actionsLeft) actions left")
        return parts.joined(separator: "; ")
    }

    // MARK: Stored form (FR-R02G2301-010)

    /// The stored form: JSON with sorted keys holding the schema, every field and the fingerprint.
    public func encoded() -> Data {
        do {
            return try Self.encoder.encode(Stored(content: Content(level: self), fingerprint: fingerprint))
        } catch {
            preconditionFailure("an Erosion Painter level of checked values always encodes: \(error)")
        }
    }

    /// Decodes a stored level, re-checking every rule and the fingerprint, in this order: broken JSON, a newer schema,
    /// a schema below 1 or a missing field, a value the initialiser refuses, a fingerprint that does not match.
    ///
    /// - Throws: `.malformed("unreadable")`, `.newerSchema(s)`, `.malformed("schema <s>")`, `.level(reason)` or
    ///   `.malformed("fingerprint")`.
    public static func decode(_ data: Data) throws(ErosionPainterError) -> ErosionPainterLevel {
        struct Probe: Decodable { let schema: Int }
        let probe: Probe
        do { probe = try JSONDecoder().decode(Probe.self, from: data) } catch { throw .malformed("unreadable") }
        guard probe.schema <= schema else { throw .newerSchema(probe.schema) }
        guard probe.schema >= 1 else { throw .malformed("schema \(probe.schema)") }
        let stored: Stored
        do { stored = try JSONDecoder().decode(Stored.self, from: data) } catch { throw .malformed("unreadable") }
        let level: ErosionPainterLevel
        do {
            level = try stored.content.level()
        } catch {
            if case .level = error { throw error }
            throw .malformed(error.reasonCode)
        }
        guard level.fingerprint == stored.fingerprint else { throw .malformed("fingerprint") }
        return level
    }

    /// JSON with sorted keys.
    static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    /// Whether `id` is a lowercase slug of 1 … 64 characters: a … z, 0 … 9 and single inner hyphens.
    static func isSlug(_ id: String) -> Bool {
        let scalars = Array(id.unicodeScalars)
        guard !scalars.isEmpty, scalars.count <= 64, scalars.first != "-", scalars.last != "-" else { return false }
        var previousHyphen = false
        for s in scalars {
            let hyphen = s == "-"
            guard hyphen || ("a"..."z").contains(s) || ("0"..."9").contains(s) else { return false }
            if hyphen && previousHyphen { return false }
            previousHyphen = hyphen
        }
        return true
    }

    /// The fingerprinted content: every stored field but the fingerprint, the schema included.
    struct Content: Codable, Equatable {
        let schema: Int
        let id: String
        let seed: UInt64
        let difficulty: Int
        let width: Int
        let height: Int
        let heights: [[Int]]
        let floor: Int
        let ceiling: Int
        let outlets: [ErosionPainterCell]
        let ridges: [ErosionPainterRidge]
        let basin: [ErosionPainterCell]
        let canyon: [ErosionPainterCanyonCell]
        let drainageTolerance: Int
        let depthTolerance: Int
        let editable: [ErosionPainterCell]
        let reserve: Int
        let maxClouds: Int
        let fixedRain: [ErosionPainterCell]
        let rainAmount: Int
        let erosionRate: Int
        let capacity: Int
        let epochs: Int
        let budget: Int
        let tutorial: Bool
        /// The rain sites when declared; nil (omitted from the JSON and the fingerprint text) otherwise.
        let rainSites: [ErosionPainterCell]?

        init(schema: Int, id: String, seed: UInt64, difficulty: Int, width: Int, height: Int, heights: [[Int]],
             floor: Int, ceiling: Int, outlets: [ErosionPainterCell], ridges: [ErosionPainterRidge],
             basin: [ErosionPainterCell], canyon: [ErosionPainterCanyonCell], drainageTolerance: Int,
             depthTolerance: Int, editable: [ErosionPainterCell], reserve: Int, maxClouds: Int,
             fixedRain: [ErosionPainterCell], rainAmount: Int, erosionRate: Int, capacity: Int, epochs: Int,
             budget: Int, tutorial: Bool, rainSites: [ErosionPainterCell]? = nil) {
            self.schema = schema
            self.id = id
            self.seed = seed
            self.difficulty = difficulty
            self.width = width
            self.height = height
            self.heights = heights
            self.floor = floor
            self.ceiling = ceiling
            self.outlets = outlets
            self.ridges = ridges
            self.basin = basin
            self.canyon = canyon
            self.drainageTolerance = drainageTolerance
            self.depthTolerance = depthTolerance
            self.editable = editable
            self.reserve = reserve
            self.maxClouds = maxClouds
            self.fixedRain = fixedRain
            self.rainAmount = rainAmount
            self.erosionRate = erosionRate
            self.capacity = capacity
            self.epochs = epochs
            self.budget = budget
            self.tutorial = tutorial
            self.rainSites = rainSites
        }

        init(level: ErosionPainterLevel) {
            self.init(schema: ErosionPainterLevel.schema, id: level.id, seed: level.seed,
                      difficulty: level.difficulty, width: level.width, height: level.height, heights: level.heights,
                      floor: level.floor, ceiling: level.ceiling, outlets: level.outlets, ridges: level.ridges,
                      basin: level.basin, canyon: level.canyon, drainageTolerance: level.drainageTolerance,
                      depthTolerance: level.depthTolerance, editable: level.editable, reserve: level.reserve,
                      maxClouds: level.maxClouds, fixedRain: level.fixedRain, rainAmount: level.rainAmount,
                      erosionRate: level.erosionRate, capacity: level.capacity, epochs: level.epochs,
                      budget: level.budget, tutorial: level.tutorial, rainSites: level.rainSites)
        }

        /// The level of this content, re-checked.
        func level() throws(ErosionPainterError) -> ErosionPainterLevel {
            try ErosionPainterLevel(id: id, seed: seed, difficulty: difficulty, width: width, height: height,
                                    heights: heights, floor: floor, ceiling: ceiling, outlets: outlets,
                                    ridges: ridges, basin: basin, canyon: canyon,
                                    drainageTolerance: drainageTolerance, depthTolerance: depthTolerance,
                                    editable: editable, reserve: reserve, maxClouds: maxClouds,
                                    fixedRain: fixedRain, rainAmount: rainAmount, erosionRate: erosionRate,
                                    capacity: capacity, epochs: epochs, budget: budget, tutorial: tutorial,
                                    rainSites: rainSites)
        }
    }

    /// The stored form: the content flattened with its fingerprint.
    struct Stored: Codable {
        let content: Content
        let fingerprint: String

        init(content: Content, fingerprint: String) {
            self.content = content
            self.fingerprint = fingerprint
        }

        private enum Keys: String, CodingKey { case fingerprint }

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: Keys.self)
            fingerprint = try c.decode(String.self, forKey: .fingerprint)
            content = try Content(from: decoder)
        }

        func encode(to encoder: any Encoder) throws {
            try content.encode(to: encoder)
            var c = encoder.container(keyedBy: Keys.self)
            try c.encode(fingerprint, forKey: .fingerprint)
        }
    }
}

extension ErosionPainterLevel: Codable {
    /// Decodes a level through ``decode(_:)``'s rules.
    public init(from decoder: any Decoder) throws {
        let stored = try Stored(from: decoder)
        guard stored.content.schema <= Self.schema else {
            let code = ErosionPainterError.newerSchema(stored.content.schema).reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
        guard stored.content.schema >= 1 else {
            let code = ErosionPainterError.malformed("schema").reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
        do {
            self = try stored.content.level()
        } catch {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: error.reasonCode))
        }
        guard fingerprint == stored.fingerprint else {
            let code = ErosionPainterError.malformed("fingerprint").reasonCode
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: code))
        }
    }

    /// Encodes the stored form.
    public func encode(to encoder: any Encoder) throws {
        try Stored(content: Content(level: self), fingerprint: fingerprint).encode(to: encoder)
    }
}
