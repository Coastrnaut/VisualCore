// ErosionPainterGolden — feature 528 (R02-G23-08) T-R02G2308-003 (FR-R02G2308-003, 004; SC-R02G2308-003;
// clarification Q3; research R4–R7, R11; data-model.md "Frames" and "Description"; contracts/api.md). The code-only
// visual baseline of Erosion Painter: a fixed golden set of 17 frames — certified levels 1, 21, 41, 61 and 81 at tiers
// 0, 1 and 2 (the feature-523 frame-check levels), each after all of the certified plan's arrangement actions (the
// stored witness `docs/games/erosion-painter/levels/NNN.witness.json` without its final run, which the host tests check
// against the plan) but not the run, so the predicted run is the winning one and the level is still open, with the
// epochs run shown, at presentation time 0, the authored view orbit, no preview and no inspected cell; then the hero
// frame: the level the scenario manifest's hero scenario opens (seed `manifestSeed`) after its entries (the certified
// plan and the hero epoch shown, ``ErosionPainterExperienceCore/heroEpoch(_:)``), tier 0; then the failed frame:
// level 1 at tier 0 after an immediate `run`, with the epochs run shown, so the broken marks and the broken colour are
// pinned too (research R7).
//
// For each frame the description holds what the frame must show at the frame-check size 1,152 × 768 with the authored
// camera: the projected pixel positions of the CPU reference points
// (``ErosionPainterSceneGeometry/referencePoints(_:)``, feature 523): the grid centre, the highest top, every outlet
// notch (outlet order), every ridge (ridge order), the first basin cell (null without a basin), every cloud (drawing
// order), the largest streak's midpoint (null when no cell streams), the ledger margin and the first actions bar (null
// without a budget); the counts of editable and edited cells, canyon cells on target and in all, ridges held and in
// all, basin cells, outlets, fixed and placed clouds, the streaming cells and the wet pools (pits with flow) at the
// shown epoch, lit and total actions bars, filled and total pips and broken elements (the elements drawn with the
// broken mark of a failed play: a flood failure's ring, a ridge failure's crest and guard line, a drainage failure's
// canyon outline and chevron, a depth failure's ghost frame; 0 on an open level); the shown epoch, the epochs run, the
// shown ledger's ground, reserve and exported material and the actions left; every colour of
// `ErosionPainterPalette.all` (26 today) as 8-bit sRGB; and every case of `ErosionPainterMaterial` (29 today,
// codes 0 … 28) with its name. The palette and the material table are taken whole, so a colour or material a later feature adds
// is pinned with the rest. Positions are rounded to 1/8 pixel (a point behind the eye, which does not project, is
// null). The whole is serialized as JSON with sorted keys and hashed with SHA-256 (`StableHash`, so the hash needs no
// CryptoKit). Nothing is drawn here: the description is computed from the same snapshot and scene geometry the renderer
// draws (feature 523), so it is a baseline made by code, never a stored picture. The tiers share every position and
// count (only the subdivisions, dashes, rain streaks, particles, glow shells and bevels differ between tiers, and none
// of them is described), so the three tiers of a level differ only in their identity.
//
// The pinned file (`golden-frames.json`) holds every description and its digest. `compare` accepts a recomputed frame
// when its digest equals the pinned one, or else when every position lies within one 1/8-pixel quantum of the pinned
// one and every count, value, colour and material entry is equal; otherwise it names the frame and the first
// differing value. A pinned digest must equal the digest of its pinned description, so a hand-edited entry cannot
// pass. `writeIfRequested` rewrites the file only when `EROSION_PAINTER_WRITE_GOLDEN=1` is set. Debug and automation
// builds only, like the scenarios; the Release symbol check forbids this type. Modelled on `MyceliumArchitectGolden`
// (feature 518).
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreMath

/// The code-only golden frames of Erosion Painter (see the file header).
public enum ErosionPainterGolden {
    /// One golden frame: a certified level, a tier, a presentation time, the actions applied to the level's fresh play
    /// and the shown epoch.
    public struct Frame: Sendable, Equatable {
        /// The frame's name in the pinned file, for example `level-21-tier-1`, `hero` or `failed`.
        public let name: String
        /// The certified level number, 1 … 100.
        public let level: Int
        /// The tier, 0 … 2 (`ErosionPainterTier.of`).
        public let tier: Int
        /// The presentation time in seconds.
        public let time: Double
        /// The kernel actions applied to the level's fresh play (the certified plan's arrangement actions; the run
        /// alone for the failed frame).
        public let actions: [ErosionPainterAction]
        /// The shown epoch; nil shows the epochs run.
        public let shownEpoch: Int?

        /// A frame of the given values.
        public init(name: String, level: Int, tier: Int, time: Double, actions: [ErosionPainterAction],
                    shownEpoch: Int?) {
            self.name = name
            self.level = level
            self.tier = tier
            self.time = time
            self.actions = actions
            self.shownEpoch = shownEpoch
        }
    }

    /// The frame-check width in pixels.
    public static let width: Int = 1_152
    /// The frame-check height in pixels.
    public static let height: Int = 768
    /// The schema of the pinned file.
    public static let schema: Int = 1
    /// Positions are stored in units of 1/`quantum` pixel.
    public static let quantum: Int = 8
    /// The levels of the golden set drawn at every tier, one per band (the feature-523 frame-check levels).
    public static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The presentation time of every frame: 0 (positions follow the shown epoch, never the time).
    public static let time: Double = 0.0
    /// The environment switch that lets ``writeIfRequested(to:environment:)`` rewrite the pinned file.
    public static let writeSwitch: String = "EROSION_PAINTER_WRITE_GOLDEN"
    /// The level of the failed frame (an immediate run).
    public static let failedLevel: Int = 1

    /// The names of the described palette colours (`ErosionPainterPalette.all`), in the order the comparison checks
    /// them.
    public static var colourNames: [String] {
        var names: [String] = []
        for entry in ErosionPainterPalette.all { names.append(entry.name) }
        return names
    }

    /// The actions a level frame of `level` applies: the certified plan's arrangement actions (the witness's actions
    /// without the run; none for a level that cannot be generated).
    static func openActions(_ level: Int) -> [ErosionPainterAction] {
        ErosionPainterExperienceCore.certifiedActions(level)
    }

    /// The 17 golden frames in their fixed order: each of ``levels`` at tiers 0, 1, 2 with the epochs run shown, then
    /// the hero frame (the level the hero scenario opens, seed ``ErosionPainterExperienceCore/manifestSeed``, after its
    /// entries: the certified plan and the hero epoch shown; the epochs run when the level has no hero epoch; tier 0),
    /// then the failed frame (``failedLevel`` after an immediate run, the epochs run shown, tier 0).
    public static var frames: [Frame] {
        var list: [Frame] = []
        for level in levels {
            let actions: [ErosionPainterAction] = openActions(level)
            for tier in 0..<3 {
                list.append(Frame(name: name(level: level, tier: tier), level: level, tier: tier, time: time,
                                  actions: actions, shownEpoch: nil))
            }
        }
        typealias Core = ErosionPainterExperienceCore
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        list.append(Frame(name: "hero", level: heroLevel, tier: 0, time: time, actions: openActions(heroLevel),
                          shownEpoch: Core.heroEpoch(heroLevel)))
        list.append(Frame(name: "failed", level: failedLevel, tier: 0, time: time, actions: [.run], shownEpoch: nil))
        return list
    }

    /// `level-NN-tier-T`.
    static func name(level: Int, tier: Int) -> String {
        let digits: String = String(level)
        return "level-" + String(repeating: "0", count: max(0, 2 - digits.count)) + digits + "-tier-\(tier)"
    }

    /// The snapshot `frame` shows: the certified level's fresh play (begun, past its tutorial) with the frame's
    /// actions applied and its shown epoch (the epochs run when nil; clamped by the snapshot), at the frame's time;
    /// the raise tool, the authored orbit, no preview and no inspected cell (the snapshot's defaults).
    ///
    /// - Throws: the kernel's refusal of the level or of an action.
    public static func snapshot(_ frame: Frame) throws -> ErosionPainterSceneSnapshot {
        let level: ErosionPainterLevel = try ErosionPainterExperienceCore.level(number: frame.level)
        var play: ErosionPainterPlay = try ErosionPainterExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        let epoch: Int = frame.shownEpoch ?? play.report.epochs.count
        return ErosionPainterSceneSnapshot(play: play, shownEpoch: epoch, levelNumber: frame.level, time: frame.time)
    }

    /// The counts of a description (clarification Q3).
    struct Counts: Codable, Equatable {
        /// Editable cells of the level.
        let editable: Int
        /// Edited cells of the arrangement (each edit's delta is never 0).
        let edited: Int
        /// Canyon cells on target at the shown epoch.
        let canyonOnTarget: Int
        /// Canyon cells in all.
        let canyon: Int
        /// Ridges held at the shown epoch.
        let ridgesHeld: Int
        /// Ridges in all.
        let ridges: Int
        /// Basin cells.
        let basin: Int
        /// Outlets.
        let outlets: Int
        /// Clouds drawn over fixed rain sites.
        let fixedClouds: Int
        /// Clouds drawn over placed rain sites.
        let placedClouds: Int
        /// Cells that stream at the shown epoch (each draws one streak).
        let streaks: Int
        /// Pits with flow above 0 at the shown epoch (each draws a pool disc).
        let wetPools: Int
        /// Lit actions bars (the actions left).
        let actionsBarsLit: Int
        /// Actions bars in all (the budget).
        let actionsBars: Int
        /// Filled pips of the row (canyon cells on target, ridges held, the dry basin).
        let pipsFilled: Int
        /// Pips of the row (one per canyon cell and ridge, plus the drop).
        let pips: Int
        /// Elements drawn with the broken mark (0 unless the play failed).
        let broken: Int

        /// The count names in the order the comparison checks them, with their values.
        var named: [(name: String, value: Int)] {
            [("editable", editable), ("edited", edited), ("canyonOnTarget", canyonOnTarget), ("canyon", canyon),
             ("ridgesHeld", ridgesHeld), ("ridges", ridges), ("basin", basin), ("outlets", outlets),
             ("fixedClouds", fixedClouds), ("placedClouds", placedClouds), ("streaks", streaks),
             ("wetPools", wetPools), ("actionsBarsLit", actionsBarsLit), ("actionsBars", actionsBars),
             ("pipsFilled", pipsFilled), ("pips", pips), ("broken", broken)]
        }
    }

    /// The values of a description (clarification Q3).
    struct Values: Codable, Equatable {
        /// The shown epoch.
        let shownEpoch: Int
        /// The epochs run.
        let epochsRun: Int
        /// The shown ledger's ground.
        let ground: Int
        /// The shown ledger's reserve.
        let reserve: Int
        /// The shown ledger's exported material.
        let exported: Int
        /// The actions left.
        let actionsLeft: Int

        /// The value names in the order the comparison checks them, with their values.
        var named: [(name: String, value: Int)] {
            [("shownEpoch", shownEpoch), ("epochsRun", epochsRun), ("ground", ground), ("reserve", reserve),
             ("exported", exported), ("actionsLeft", actionsLeft)]
        }
    }

    /// One material of the table: its code and Swift case name.
    struct MaterialEntry: Codable, Equatable {
        /// The material code.
        let code: Int
        /// The Swift case name.
        let name: String
    }

    /// The description of one frame (see the file header). A position is `[x, y]` in 1/``quantum`` pixel from the
    /// top left (y down), or null; a colour is `[r, g, b]` in 8 bits.
    struct Description: Codable, Equatable {
        /// The frame's name.
        let name: String
        /// The level number.
        let level: Int
        /// The tier.
        let tier: Int
        /// The frame width in pixels.
        let width: Int
        /// The frame height in pixels.
        let height: Int
        /// Positions are in 1/`quantum` pixel.
        let quantum: Int
        /// The element counts.
        let counts: Counts
        /// The shown epoch, epochs run, ledger and actions left.
        let values: Values
        /// The palette colours by name.
        let palette: [String: [Int]]
        /// The material table, code order.
        let materials: [MaterialEntry]
        /// The grid centre.
        let gridCentre: [Int]?
        /// The top centre of the highest shown cell.
        let highestTop: [Int]?
        /// Every outlet notch's centre, outlet order.
        let outlets: [[Int]?]
        /// A point on every ridge crest, ridge order.
        let ridges: [[Int]?]
        /// The first basin cell on its hatching; null without a basin.
        let firstBasin: [Int]?
        /// Every cloud's centre, drawing order.
        let clouds: [[Int]?]
        /// The largest streak's source-half midpoint; null when no cell streams.
        let largestStreak: [Int]?
        /// The ledger plate's left margin.
        let ledgerMargin: [Int]?
        /// The first actions bar; null without a budget.
        let firstActionsBar: [Int]?

        /// Encodes every field; a missing position is written as null rather than left out.
        func encode(to encoder: Encoder) throws {
            var c: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(name, forKey: .name)
            try c.encode(level, forKey: .level)
            try c.encode(tier, forKey: .tier)
            try c.encode(width, forKey: .width)
            try c.encode(height, forKey: .height)
            try c.encode(quantum, forKey: .quantum)
            try c.encode(counts, forKey: .counts)
            try c.encode(values, forKey: .values)
            try c.encode(palette, forKey: .palette)
            try c.encode(materials, forKey: .materials)
            try c.encode(gridCentre, forKey: .gridCentre)
            try c.encode(highestTop, forKey: .highestTop)
            try c.encode(outlets, forKey: .outlets)
            try c.encode(ridges, forKey: .ridges)
            try c.encode(firstBasin, forKey: .firstBasin)
            try c.encode(clouds, forKey: .clouds)
            try c.encode(largestStreak, forKey: .largestStreak)
            try c.encode(ledgerMargin, forKey: .ledgerMargin)
            try c.encode(firstActionsBar, forKey: .firstActionsBar)
        }
    }

    /// `c` in 8 bits per channel, `[r, g, b]`, each clamped to 0 … 1 and rounded.
    static func colour(_ c: Vec4) -> [Int] {
        [byte(c.x), byte(c.y), byte(c.z)]
    }

    /// One channel 0 … 1 as a byte.
    static func byte(_ v: Double) -> Int {
        Int((min(max(v, 0), 1) * 255).rounded())
    }

    /// The palette colour named `name` (one of ``colourNames``); black for an unknown name.
    static func paletteColour(_ name: String) -> Vec4 {
        for entry in ErosionPainterPalette.all where entry.name == name { return entry.colour }
        return Vec4(0, 0, 0, 1)
    }

    /// The material table as described: every case of `ErosionPainterMaterial` in code order with its name.
    static var materialTable: [MaterialEntry] {
        var table: [MaterialEntry] = []
        for material in ErosionPainterMaterial.allCases {
            table.append(MaterialEntry(code: material.rawValue, name: String(describing: material)))
        }
        return table
    }

    /// The pixel position of `point` at ``width`` × ``height`` with `camera` (the projected view point scaled to
    /// pixels, as the frame checks place it), in 1/``quantum`` pixel; nil when it does not project (behind the eye or
    /// not finite).
    static func position(_ point: SIMD3<Double>, camera: ErosionPainterCamera) -> [Int]? {
        guard let p = ErosionPainterSceneGeometry.project(point, camera: camera) else { return nil }
        let x: Double = (p.x * Double(width) * Double(quantum)).rounded()
        let y: Double = (p.y * Double(height) * Double(quantum)).rounded()
        guard abs(x) < 1e12, abs(y) < 1e12 else { return nil }
        return [Int(x), Int(y)]
    }

    /// The camera of every frame: the authored camera (view orbit at rest) at the frame-check aspect, ``width`` /
    /// ``height``.
    static var camera: ErosionPainterCamera {
        ErosionPainterSceneGeometry.camera(aspect: Double(width) / Double(height))
    }

    /// The elements of `snapshot` drawn with the broken mark (only on a marked failure): a flood failure's ring (1),
    /// a ridge failure's crest and guard line (2 per ridge on the worn cell), a drainage failure's canyon outline and
    /// chevron (2 per canyon cell on the mismatching cell), a depth failure's ghost frame (1 per canyon cell on the
    /// failing cell); 0 on a play that has not failed.
    static func brokenCount(_ snapshot: ErosionPainterSceneSnapshot) -> Int {
        typealias G = ErosionPainterSceneGeometry
        let level: ErosionPainterLevel = snapshot.level
        var count: Int = 0
        if G.floodCell(snapshot) != nil { count += 1 }
        if let cell = G.ridgeCell(snapshot) {
            for ridge in level.ridges where ridge.cell == cell { count += 2 }
        }
        if let cell = G.drainageCell(snapshot) {
            for target in level.canyon where target.cell == cell { count += 2 }
        }
        if let cell = G.depthCell(snapshot) {
            for target in level.canyon where target.cell == cell { count += 1 }
        }
        return count
    }

    /// The counts of `snapshot` (clarification Q3).
    static func counts(_ snapshot: ErosionPainterSceneSnapshot) -> Counts {
        typealias G = ErosionPainterSceneGeometry
        let level: ErosionPainterLevel = snapshot.level
        var onTarget: Int = 0
        for index in level.canyon.indices where snapshot.isOnTarget(index) { onTarget += 1 }
        var held: Int = 0
        for index in level.ridges.indices where snapshot.isHeld(index) { held += 1 }
        var fixed: Int = 0
        var placed: Int = 0
        for entry in G.rainCells(snapshot) {
            if entry.fixed { fixed += 1 } else { placed += 1 }
        }
        var streaks: Int = 0
        var pools: Int = 0
        for row in 0..<level.height {
            for column in 0..<level.width {
                let cell: ErosionPainterCell = ErosionPainterCell(column: column, row: row)
                if G.outgoing(cell, snapshot) != nil { streaks += 1 }
                if G.drain(cell, snapshot) == .pit && G.flow(cell, snapshot) > 0 { pools += 1 }
            }
        }
        let row: (pips: [(slot: Int, filled: Bool, kind: Double)], slots: Int) = G.pips(snapshot)
        var filled: Int = 0
        for pip in row.pips where pip.filled { filled += 1 }
        return Counts(editable: level.editable.count, edited: snapshot.arrangement.edits.count,
                      canyonOnTarget: onTarget, canyon: level.canyon.count, ridgesHeld: held,
                      ridges: level.ridges.count, basin: level.basin.count, outlets: level.outlets.count,
                      fixedClouds: fixed, placedClouds: placed, streaks: streaks, wetPools: pools,
                      actionsBarsLit: G.litActions(snapshot), actionsBars: max(snapshot.budget, 0),
                      pipsFilled: filled, pips: row.pips.count, broken: brokenCount(snapshot))
    }

    /// The values of `snapshot` (clarification Q3).
    static func values(_ snapshot: ErosionPainterSceneSnapshot) -> Values {
        let ledger: ErosionPainterLedger = snapshot.shownLedger
        return Values(shownEpoch: snapshot.shownEpoch, epochsRun: snapshot.epochsRun, ground: ledger.ground,
                      reserve: ledger.reserve, exported: ledger.exported, actionsLeft: snapshot.actionsLeft)
    }

    /// The structured description of `frame`.
    static func describe(_ frame: Frame) throws -> Description {
        let snapshot: ErosionPainterSceneSnapshot = try snapshot(frame)
        let camera: ErosionPainterCamera = camera
        var gridCentre: [Int]?
        var highestTop: [Int]?
        var outlets: [[Int]?] = []
        var ridges: [[Int]?] = []
        var firstBasin: [Int]?
        var basinSeen: Bool = false
        var clouds: [[Int]?] = []
        var largestStreak: [Int]?
        var ledgerMargin: [Int]?
        var firstActionsBar: [Int]?
        for point in ErosionPainterSceneGeometry.referencePoints(snapshot) {
            let p: [Int]? = position(point.centre, camera: camera)
            switch point.kind {
            case .gridCentre: gridCentre = p
            case .highestTop: highestTop = p
            case .outlet: outlets.append(p)
            case .ridge: ridges.append(p)
            case .basin:
                if !basinSeen { firstBasin = p }
                basinSeen = true
            case .cloud: clouds.append(p)
            case .streak: largestStreak = p
            case .ledgerMargin: ledgerMargin = p
            case .actionsBar: firstActionsBar = p
            }
        }
        var palette: [String: [Int]] = [:]
        for entry in ErosionPainterPalette.all { palette[entry.name] = colour(entry.colour) }
        return Description(name: frame.name, level: frame.level, tier: frame.tier, width: width, height: height,
                           quantum: quantum, counts: counts(snapshot), values: values(snapshot), palette: palette,
                           materials: materialTable, gridCentre: gridCentre, highestTop: highestTop,
                           outlets: outlets, ridges: ridges, firstBasin: firstBasin, clouds: clouds,
                           largestStreak: largestStreak, ledgerMargin: ledgerMargin, firstActionsBar: firstActionsBar)
    }

    /// JSON with sorted keys.
    static var encoder: JSONEncoder {
        let e: JSONEncoder = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        return e
    }

    /// The SHA-256 hex of a description as the pinned file encodes it.
    static func hash(_ description: Description) throws -> String {
        StableHash.sha256Hex(Array(try encoder.encode(description)))
    }

    /// The description of `frame` as JSON with sorted keys.
    ///
    /// - Throws: the kernel's refusal of the level or of an action; an encoding failure.
    public static func description(_ frame: Frame) throws -> Data {
        try encoder.encode(describe(frame))
    }

    /// The SHA-256 hex of ``description(_:)``.
    ///
    /// - Throws: as ``description(_:)``.
    public static func digest(_ frame: Frame) throws -> String {
        StableHash.sha256Hex(Array(try description(frame)))
    }

    /// One pinned frame: its description and digest.
    struct Entry: Codable, Equatable {
        /// The pinned description.
        let description: Description
        /// The SHA-256 hex of the pinned description.
        let digest: String
    }

    /// The pinned file.
    struct Manifest: Codable, Equatable {
        /// The schema, 1.
        let schema: Int
        /// The entries by frame name.
        let frames: [String: Entry]
    }

    /// The pinned file's content for the current code: `{"schema": 1, "frames": {name: {"description", "digest"}}}`,
    /// JSON with sorted keys, one entry per golden frame.
    ///
    /// - Throws: as ``description(_:)``.
    public static func manifest() throws -> Data {
        var entries: [String: Entry] = [:]
        for frame in frames {
            let described: Description = try describe(frame)
            entries[frame.name] = Entry(description: described, digest: try hash(described))
        }
        return try encoder.encode(Manifest(schema: schema, frames: entries))
    }

    /// Writes ``manifest()`` to `file` (atomically) only when `environment[writeSwitch]` is `"1"`
    /// (`EROSION_PAINTER_WRITE_GOLDEN=1`); otherwise touches nothing.
    ///
    /// - Returns: whether the file was written.
    /// - Throws: as ``manifest()``; a write failure.
    @discardableResult
    public static func writeIfRequested(
        to file: URL, environment: [String: String] = ProcessInfo.processInfo.environment) throws -> Bool {
        guard environment[writeSwitch] == "1" else { return false }
        try manifest().write(to: file, options: [.atomic])
        return true
    }

    /// Compares `frame`'s recomputed description with its entry in the pinned file `pinned`. The pinned digest must be
    /// the digest of the pinned description. Returns nil when the recomputed digest equals it, or when every position
    /// lies within one quantum of the pinned one and every count, value, colour and material entry is equal;
    /// otherwise the first difference in words, naming the frame.
    ///
    /// - Throws: as ``description(_:)``.
    public static func compare(_ frame: Frame, pinned: Data) throws -> String? {
        guard let manifest = try? JSONDecoder().decode(Manifest.self, from: pinned) else {
            return "golden-frames.json is unreadable"
        }
        guard manifest.schema == schema else {
            return "golden-frames.json has schema \(manifest.schema), not \(schema)"
        }
        guard let entry = manifest.frames[frame.name] else { return "golden-frames.json has no frame \(frame.name)" }
        guard try hash(entry.description) == entry.digest else {
            return "golden-frames.json entry \(frame.name): the digest does not match its description"
        }
        let current: Description = try describe(frame)
        if try hash(current) == entry.digest { return nil }
        return difference(current, entry.description)
    }

    /// The first difference between `a` (recomputed) and `b` (pinned) beyond one quantum of position, or nil.
    static func difference(_ a: Description, _ b: Description) -> String? {
        let frame: String = a.name
        if a.name != b.name || a.level != b.level || a.tier != b.tier {
            return "\(frame): identity differs (\(b.name) level \(b.level) tier \(b.tier) pinned)"
        }
        if a.width != b.width || a.height != b.height || a.quantum != b.quantum { return "\(frame): size differs" }
        let pinnedCounts: [(name: String, value: Int)] = b.counts.named
        for (index, count) in a.counts.named.enumerated() where count.value != pinnedCounts[index].value {
            return "\(frame): count \(count.name) \(count.value), pinned \(pinnedCounts[index].value)"
        }
        let pinnedValues: [(name: String, value: Int)] = b.values.named
        for (index, value) in a.values.named.enumerated() where value.value != pinnedValues[index].value {
            return "\(frame): value \(value.name) \(value.value), pinned \(pinnedValues[index].value)"
        }
        for name in colourNames where a.palette[name] != b.palette[name] {
            return "\(frame): colour \(name) differs"
        }
        if a.palette.count != b.palette.count || Set(a.palette.keys) != Set(b.palette.keys) {
            return "\(frame): colour set differs"
        }
        if a.materials.count != b.materials.count {
            return "\(frame): \(a.materials.count) materials, pinned \(b.materials.count)"
        }
        for index in a.materials.indices where a.materials[index] != b.materials[index] {
            let m: MaterialEntry = a.materials[index]
            let p: MaterialEntry = b.materials[index]
            return "\(frame): material \(index) is \(m.code) \(m.name), pinned \(p.code) \(p.name)"
        }
        let singles: [(word: String, a: [Int]?, b: [Int]?)] = [
            ("grid centre", a.gridCentre, b.gridCentre), ("highest top", a.highestTop, b.highestTop),
        ]
        for single in singles where !near(single.a, single.b) {
            return "\(frame): \(single.word) at \(text(single.a)) eighths, pinned \(text(single.b))"
        }
        let lists: [(word: String, a: [[Int]?], b: [[Int]?])] = [
            ("outlet", a.outlets, b.outlets), ("ridge", a.ridges, b.ridges),
        ]
        for list in lists {
            if let message = listDifference(frame, list.word, list.a, list.b) { return message }
        }
        if !near(a.firstBasin, b.firstBasin) {
            return "\(frame): first basin cell at \(text(a.firstBasin)) eighths, pinned \(text(b.firstBasin))"
        }
        if let message = listDifference(frame, "cloud", a.clouds, b.clouds) { return message }
        let tail: [(word: String, a: [Int]?, b: [Int]?)] = [
            ("largest streak", a.largestStreak, b.largestStreak), ("ledger margin", a.ledgerMargin, b.ledgerMargin),
            ("first actions bar", a.firstActionsBar, b.firstActionsBar),
        ]
        for single in tail where !near(single.a, single.b) {
            return "\(frame): \(single.word) at \(text(single.a)) eighths, pinned \(text(single.b))"
        }
        return nil
    }

    /// The first difference between the recomputed positions `a` and the pinned positions `b` of one kind (`word`,
    /// e.g. `outlet`), or nil: a different number of points, or the first point beyond one quantum.
    static func listDifference(_ frame: String, _ word: String, _ a: [[Int]?], _ b: [[Int]?]) -> String? {
        if a.count != b.count { return "\(frame): \(a.count) \(word) points, pinned \(b.count)" }
        for index in a.indices where !near(a[index], b[index]) {
            return "\(frame): \(word) \(index) at \(text(a[index])) eighths, pinned \(text(b[index]))"
        }
        return nil
    }

    /// Whether two positions lie within one quantum on each axis (both nil also counts).
    static func near(_ p: [Int]?, _ q: [Int]?) -> Bool {
        guard let p, let q else { return p == nil && q == nil }
        guard p.count == 2, q.count == 2 else { return false }
        return abs(p[0] - q[0]) <= 1 && abs(p[1] - q[1]) <= 1
    }

    /// A position in words for messages.
    static func text(_ p: [Int]?) -> String {
        guard let p, p.count == 2 else { return "none" }
        return "(\(p[0]), \(p[1]))"
    }
}
#endif
