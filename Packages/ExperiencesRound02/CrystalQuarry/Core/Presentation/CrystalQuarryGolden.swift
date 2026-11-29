// CrystalQuarryGolden — feature 538 (R02-G24-08) T-R02G2408-003 (FR-R02G2408-003, 004; SC-R02G2408-003;
// clarification Q3; research R4–R7, R11, R12; data-model.md "Frames" and "Description"; contracts/api.md). The
// code-only visual baseline of Crystal Quarry: a fixed golden set of 17 frames — certified levels 1, 21, 41, 61 and 81
// at tiers 0, 1 and 2 (the feature-533 render-test levels), each after all of the certified plan's planning actions
// (the stored witness `docs/games/crystal-quarry/levels/NNN.witness.json` without its final `commit`, which the host
// tests check against the plan) but not the commit, so the play is still in stage `playing`, the predicted (winning)
// report is drawn as ghosts, the lifted pieces are raised by the ghost lift 0.05 with dashed outlines, at presentation
// time 0, lift fraction 0, the authored view orbit, no preview and no inspected cell; then the hero frame: the level
// the scenario manifest's hero scenario opens (`levelNumber(forSeed: manifestSeed)`, level 1) after its entries (the
// certified plan and the commit, won), tier 0, lift fraction 1; then the failed frame: level 1 at tier 0 after an
// immediate `commit` of the start plan (failing `buried`), lift fraction 1, so the broken mark and the broken colour
// are pinned too (research R7).
//
// For each frame the description holds what the frame must show at the frame-check size 1,152 × 768 with the authored
// camera: the projected pixel positions of the CPU reference points
// (``CrystalQuarrySceneGeometry/referencePoints(_:)``, feature 533): the largest chunk's cell, every gem (node order),
// every critical ring (critical node order), the selected plane's midpoint, the first fracture's midpoint (null
// without a fracture), every lifted piece (lift order), the gauge margin and the first actions bar (null without a
// budget); the counts of pieces, lifted and supported pieces, chunk edges, fracture edges, grooves (after a commit
// only), gems by kind, targets exposed and in all, seams exposed and in all, planes, gauge ticks (the drawn ones,
// ``CrystalQuarrySceneGeometry/gaugeTicks(_:)``), filled and total pips, lit and total actions bars and broken
// elements (the layout's broken fracture edges, plus one each for a broken seam, a broken node, a broken lifted
// outline, a broken remaining outline and a collapse cross; 0 on an open or won level); the stage, the lift fraction,
// the selected plane (direction, offset and index in the level's planes), the fit scale (an integer in millionths),
// the energy spent, left and in all, the actions left and the budget; every colour of `CrystalQuarryPalette.all`
// (27 today) as 8-bit sRGB; and every case of `CrystalQuarryMaterial` (30 today, codes 0 … 29) with its name. The
// palette and the material table are taken whole, so a colour or material a later feature adds is pinned with the
// rest. Positions are rounded to 1/8 pixel (a point behind the eye, which does not project, is null). The whole is
// serialized as JSON with sorted keys and hashed with SHA-256 (`StableHash`, so the hash needs no CryptoKit). Nothing
// is drawn here: the description is computed from the same snapshot and scene geometry the renderer draws (feature
// 533), so it is a baseline made by code, never a stored picture. The tiers share every position and count (only the
// bevel segments, sparkle points, dust motes and glow shells differ between tiers, and none of them is described), so
// the three tiers of a level differ only in their identity.
//
// The pinned file (`golden-frames.json`) holds every description and its digest. `compare` accepts a recomputed frame
// when its digest equals the pinned one, or else when every position lies within one 1/8-pixel quantum of the pinned
// one and every count, value, colour and material entry is equal; otherwise it names the frame and the first
// differing value. A pinned digest must equal the digest of its pinned description, so a hand-edited entry cannot
// pass. `writeIfRequested` rewrites the file only when `CRYSTAL_QUARRY_WRITE_GOLDEN=1` is set. Debug and automation
// builds only, like the scenarios; the Release symbol check forbids this type. Modelled on `ErosionPainterGolden`
// (feature 528).
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreMath

/// The code-only golden frames of Crystal Quarry (see the file header).
public enum CrystalQuarryGolden {
    /// One golden frame: a certified level, a tier, a presentation time, the planning actions applied to the level's
    /// fresh play, whether the commit follows them and the lift fraction drawn.
    public struct Frame: Sendable, Equatable {
        /// The frame's name in the pinned file, for example `level-21-tier-1`, `hero` or `failed`.
        public let name: String
        /// The certified level number, 1 … 100.
        public let level: Int
        /// The tier, 0 … 2 (`CrystalQuarryTier.of`).
        public let tier: Int
        /// The presentation time in seconds.
        public let time: Double
        /// The planning actions applied to the level's fresh play (the certified plan's actions; none for the failed
        /// frame); the commit is never among them.
        public let actions: [CrystalQuarryAction]
        /// Whether the commit follows the actions (the hero and the failed frame).
        public let commits: Bool
        /// The lift fraction f of the snapshot, 0 … 1 (0 while playing; 1 for a committed frame, settled).
        public let liftFraction: Double

        /// A frame of the given values.
        public init(name: String, level: Int, tier: Int, time: Double, actions: [CrystalQuarryAction], commits: Bool,
                    liftFraction: Double) {
            self.name = name
            self.level = level
            self.tier = tier
            self.time = time
            self.actions = actions
            self.commits = commits
            self.liftFraction = liftFraction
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
    /// The levels of the golden set drawn at every tier, one per band (the feature-533 render-test levels).
    public static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The presentation time of every frame: 0 (positions never depend on the time).
    public static let time: Double = 0.0
    /// The level of the failed frame (an immediate commit of the start plan).
    public static let failedLevel: Int = 1
    /// The environment switch that lets ``writeIfRequested(to:environment:)`` rewrite the pinned file.
    public static let writeSwitch: String = "CRYSTAL_QUARRY_WRITE_GOLDEN"

    /// The names of the described palette colours (`CrystalQuarryPalette.all`), in the order the comparison checks
    /// them.
    public static var colourNames: [String] {
        var names: [String] = []
        for entry in CrystalQuarryPalette.all { names.append(entry.name) }
        return names
    }

    /// The level the hero scenario opens: `levelNumber(forSeed: manifestSeed)` (level 1).
    public static var heroLevel: Int {
        CrystalQuarryExperienceCore.levelNumber(forSeed: CrystalQuarryExperienceCore.manifestSeed)
    }

    /// The planning actions a frame of `level` applies: the certified plan's actions without the commit (none for a
    /// level that cannot be generated).
    static func openActions(_ level: Int) -> [CrystalQuarryAction] {
        CrystalQuarryExperienceCore.certifiedActions(level)
    }

    /// The 17 golden frames in their fixed order: each of ``levels`` at tiers 0, 1, 2 after its planning actions (no
    /// commit, lift fraction 0), then the hero frame (``heroLevel`` after its planning actions and the commit, won,
    /// tier 0, lift fraction 1), then the failed frame (``failedLevel`` after an immediate commit, tier 0, lift
    /// fraction 1).
    public static var frames: [Frame] {
        var list: [Frame] = []
        for level in levels {
            let actions: [CrystalQuarryAction] = openActions(level)
            for tier in 0..<3 {
                list.append(Frame(name: name(level: level, tier: tier), level: level, tier: tier, time: time,
                                  actions: actions, commits: false, liftFraction: 0))
            }
        }
        let hero: Int = heroLevel
        list.append(Frame(name: "hero", level: hero, tier: 0, time: time, actions: openActions(hero), commits: true,
                          liftFraction: 1))
        list.append(Frame(name: "failed", level: failedLevel, tier: 0, time: time, actions: [], commits: true,
                          liftFraction: 1))
        return list
    }

    /// `level-NN-tier-T`.
    static func name(level: Int, tier: Int) -> String {
        let digits: String = String(level)
        return "level-" + String(repeating: "0", count: max(0, 2 - digits.count)) + digits + "-tier-\(tier)"
    }

    /// The snapshot `frame` shows: the certified level's fresh play (begun, past its tutorial) with the frame's
    /// planning actions applied and, when the frame commits, the commit, at the frame's lift fraction and time; no
    /// preview, no inspected cell and the authored orbit (the snapshot initialiser's defaults).
    ///
    /// - Throws: the kernel's refusal of the level or of an action.
    public static func snapshot(_ frame: Frame) throws -> CrystalQuarrySceneSnapshot {
        let level: CrystalQuarryLevel = try CrystalQuarryExperienceCore.level(number: frame.level)
        var play: CrystalQuarryPlay = try CrystalQuarryExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        if frame.commits { try play.apply(.commit, expecting: play.fingerprint) }
        return CrystalQuarrySceneSnapshot(play: play, liftFraction: frame.liftFraction, levelNumber: frame.level,
                                          time: frame.time)
    }

    /// The counts of a description (clarification Q3).
    struct Counts: Codable, Equatable {
        /// Pieces of the report (its piece names).
        let pieces: Int
        /// Lifted pieces.
        let lifted: Int
        /// Supported pieces.
        let supported: Int
        /// Chunk-edge lines (unit edges between two chunks).
        let chunkEdges: Int
        /// Fracture lines (unit edges between two pieces of one chunk).
        let fractureEdges: Int
        /// Groove floors (one per fracture edge after a commit; 0 while planning).
        let grooves: Int
        /// Target gems of the level.
        let targetGems: Int
        /// Critical gems of the level.
        let criticalGems: Int
        /// Plain gems of the level.
        let plainGems: Int
        /// Target nodes in the report's exposed nodes.
        let targetsExposed: Int
        /// Target nodes in all.
        let targets: Int
        /// Seams in the report's exposed seams.
        let seamsExposed: Int
        /// Seams in all.
        let seams: Int
        /// Cleavage planes of the level.
        let planes: Int
        /// Ticks of the energy gauge (``CrystalQuarrySceneGeometry/gaugeTicks(_:)``).
        let gaugeTicks: Int
        /// Filled pips of the row (targets exposed, remaining pieces supported).
        let pipsFilled: Int
        /// Pips of the row (one per target and per remaining non-bedrock piece).
        let pips: Int
        /// Lit actions bars (the actions left).
        let actionsBarsLit: Int
        /// Actions bars in all (the budget).
        let actionsBars: Int
        /// Elements drawn with the broken mark (0 unless the play failed).
        let broken: Int

        /// The count names in the order the comparison checks them, with their values.
        var named: [(name: String, value: Int)] {
            var list: [(name: String, value: Int)] = []
            list.append(("pieces", pieces))
            list.append(("lifted", lifted))
            list.append(("supported", supported))
            list.append(("chunkEdges", chunkEdges))
            list.append(("fractureEdges", fractureEdges))
            list.append(("grooves", grooves))
            list.append(("targetGems", targetGems))
            list.append(("criticalGems", criticalGems))
            list.append(("plainGems", plainGems))
            list.append(("targetsExposed", targetsExposed))
            list.append(("targets", targets))
            list.append(("seamsExposed", seamsExposed))
            list.append(("seams", seams))
            list.append(("planes", planes))
            list.append(("gaugeTicks", gaugeTicks))
            list.append(("pipsFilled", pipsFilled))
            list.append(("pips", pips))
            list.append(("actionsBarsLit", actionsBarsLit))
            list.append(("actionsBars", actionsBars))
            list.append(("broken", broken))
            return list
        }
    }

    /// The selected plane of a description: its direction's words, its offset and its index in the level's planes
    /// (−1 when the selection is not one of them).
    struct PlaneValue: Codable, Equatable {
        /// The cleavage direction in words (`horizontal`, `vertical`, `rising`, `falling`).
        let direction: String
        /// The offset k.
        let offset: Int
        /// The index in the level's ascending planes.
        let index: Int
    }

    /// The values of a description (clarification Q3).
    struct Values: Codable, Equatable {
        /// The stage's raw value (`playing`, `won`, `failed`, …).
        let stage: String
        /// The lift fraction f.
        let liftFraction: Double
        /// The selected plane.
        let selectedPlane: PlaneValue
        /// The fit scale s in millionths, rounded.
        let fitScale: Int
        /// The report's energy spent.
        let energySpent: Int
        /// The report's energy left.
        let energyLeft: Int
        /// The level's energy.
        let energy: Int
        /// The actions left.
        let actionsLeft: Int
        /// The action budget.
        let budget: Int

        /// The value names in the order the comparison checks them, with their values in words.
        var named: [(name: String, value: String)] {
            var list: [(name: String, value: String)] = []
            list.append(("stage", stage))
            list.append(("liftFraction", String(liftFraction)))
            list.append(("selectedPlane.direction", selectedPlane.direction))
            list.append(("selectedPlane.offset", String(selectedPlane.offset)))
            list.append(("selectedPlane.index", String(selectedPlane.index)))
            list.append(("fitScale", String(fitScale)))
            list.append(("energySpent", String(energySpent)))
            list.append(("energyLeft", String(energyLeft)))
            list.append(("energy", String(energy)))
            list.append(("actionsLeft", String(actionsLeft)))
            list.append(("budget", String(budget)))
            return list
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
        /// The stage, lift fraction, selected plane, fit scale, energy and actions.
        let values: Values
        /// The palette colours by name.
        let palette: [String: [Int]]
        /// The material table, code order.
        let materials: [MaterialEntry]
        /// The largest chunk's reference cell.
        let largestChunk: [Int]?
        /// Every gem's centre, node order.
        let gems: [[Int]?]
        /// Every critical gem's ring point, critical node order.
        let criticalRings: [[Int]?]
        /// The selected plane line's midpoint.
        let selectedPlane: [Int]?
        /// The first fracture line's midpoint; null without a fracture.
        let firstFracture: [Int]?
        /// Every lifted piece's front-face centre at its drawn height, lift order.
        let lifted: [[Int]?]
        /// The gauge plate's left margin.
        let gaugeMargin: [Int]?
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
            try c.encode(largestChunk, forKey: .largestChunk)
            try c.encode(gems, forKey: .gems)
            try c.encode(criticalRings, forKey: .criticalRings)
            try c.encode(selectedPlane, forKey: .selectedPlane)
            try c.encode(firstFracture, forKey: .firstFracture)
            try c.encode(lifted, forKey: .lifted)
            try c.encode(gaugeMargin, forKey: .gaugeMargin)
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
        for entry in CrystalQuarryPalette.all where entry.name == name { return entry.colour }
        return Vec4(0, 0, 0, 1)
    }

    /// The material table as described: every case of `CrystalQuarryMaterial` in code order with its name.
    static var materialTable: [MaterialEntry] {
        var table: [MaterialEntry] = []
        for material in CrystalQuarryMaterial.allCases {
            table.append(MaterialEntry(code: material.rawValue, name: String(describing: material)))
        }
        return table
    }

    /// The pixel position of `point` at ``width`` × ``height`` with `camera` (the projected view point scaled to
    /// pixels, as the frame checks place it), in 1/``quantum`` pixel; nil when it does not project (behind the eye or
    /// not finite).
    static func position(_ point: SIMD3<Double>, camera: CrystalQuarryCamera) -> [Int]? {
        guard let p = CrystalQuarrySceneGeometry.project(point, camera: camera) else { return nil }
        let x: Double = (p.x * Double(width) * Double(quantum)).rounded()
        let y: Double = (p.y * Double(height) * Double(quantum)).rounded()
        guard abs(x) < 1e12, abs(y) < 1e12 else { return nil }
        return [Int(x), Int(y)]
    }

    /// The camera of every frame: the authored camera (view orbit at rest) at the frame-check aspect, ``width`` /
    /// ``height``.
    static var camera: CrystalQuarryCamera {
        CrystalQuarrySceneGeometry.camera(aspect: Double(width) / Double(height))
    }

    /// The elements of `snapshot` drawn with the broken mark (only on a failed play, as the layout marks them): every
    /// broken fracture edge, plus one each for a broken seam, a broken node, a broken lifted outline, a broken
    /// remaining outline and a collapse cross; 0 on an open or won level.
    static func brokenCount(_ snapshot: CrystalQuarrySceneSnapshot) -> Int {
        let layout: CrystalQuarrySceneGeometry.Layout = CrystalQuarrySceneGeometry.Layout(snapshot)
        var count: Int = layout.brokenEdges.count
        if layout.brokenSeam != nil { count += 1 }
        if layout.brokenNode != nil { count += 1 }
        if layout.brokenLifted != nil { count += 1 }
        if !layout.failureOutline.isEmpty { count += 1 }
        if layout.failureCross != nil { count += 1 }
        return count
    }

    /// The number of elements of `kind` in `snapshot`'s drawing order.
    static func elements(_ kind: CrystalQuarryElement.Kind, _ snapshot: CrystalQuarrySceneSnapshot) -> Int {
        var count: Int = 0
        for element in CrystalQuarrySceneGeometry.paintOrder(snapshot) where element.kind == kind { count += 1 }
        return count
    }

    /// The counts of `snapshot` (clarification Q3).
    static func counts(_ snapshot: CrystalQuarrySceneSnapshot) -> Counts {
        typealias G = CrystalQuarrySceneGeometry
        let level: CrystalQuarryLevel = snapshot.level
        var targetGems: Int = 0
        var criticalGems: Int = 0
        var plainGems: Int = 0
        var targetsExposed: Int = 0
        for (index, node) in level.nodes.enumerated() {
            switch node.kind {
            case .target:
                targetGems += 1
                if snapshot.isExposed(node: index) { targetsExposed += 1 }
            case .critical: criticalGems += 1
            case .plain: plainGems += 1
            }
        }
        var seamsExposed: Int = 0
        for index in level.seams.indices where snapshot.isExposed(seam: index) { seamsExposed += 1 }
        let row: (pips: [(slot: Int, filled: Bool)], slots: Int) = G.pips(snapshot)
        var filled: Int = 0
        for pip in row.pips where pip.filled { filled += 1 }
        return Counts(pieces: snapshot.report.pieceNames.count, lifted: snapshot.report.lifted.count,
                      supported: snapshot.report.supported.count, chunkEdges: snapshot.chunkEdges.count,
                      fractureEdges: snapshot.fractureEdges.count, grooves: elements(.groove, snapshot),
                      targetGems: targetGems, criticalGems: criticalGems, plainGems: plainGems,
                      targetsExposed: targetsExposed, targets: targetGems, seamsExposed: seamsExposed,
                      seams: level.seams.count, planes: level.planes.count, gaugeTicks: G.gaugeTicks(snapshot).count,
                      pipsFilled: filled, pips: row.pips.count, actionsBarsLit: G.litActions(snapshot),
                      actionsBars: max(snapshot.budget, 0), broken: brokenCount(snapshot))
    }

    /// The fit scale `s` in millionths, rounded.
    static func millionths(_ s: Double) -> Int {
        Int((s * 1_000_000).rounded())
    }

    /// The values of `snapshot` (clarification Q3).
    static func values(_ snapshot: CrystalQuarrySceneSnapshot) -> Values {
        let selected: CrystalQuarryPlane = snapshot.selected
        let index: Int = snapshot.level.planes.firstIndex(of: selected) ?? -1
        let plane: PlaneValue = PlaneValue(direction: selected.direction.words, offset: selected.offset, index: index)
        return Values(stage: snapshot.stage.rawValue, liftFraction: snapshot.liftFraction, selectedPlane: plane,
                      fitScale: millionths(snapshot.fitScale), energySpent: snapshot.report.energySpent,
                      energyLeft: snapshot.report.energyLeft, energy: snapshot.level.energy,
                      actionsLeft: snapshot.actionsLeft, budget: snapshot.budget)
    }

    /// The structured description of `frame`.
    static func describe(_ frame: Frame) throws -> Description {
        let snapshot: CrystalQuarrySceneSnapshot = try snapshot(frame)
        let camera: CrystalQuarryCamera = camera
        var largestChunk: [Int]?
        var gems: [[Int]?] = []
        var criticalRings: [[Int]?] = []
        var selectedPlane: [Int]?
        var firstFracture: [Int]?
        var lifted: [[Int]?] = []
        var gaugeMargin: [Int]?
        var firstActionsBar: [Int]?
        for point in CrystalQuarrySceneGeometry.referencePoints(snapshot) {
            let p: [Int]? = position(point.centre, camera: camera)
            switch point.kind {
            case .largestChunk: largestChunk = p
            case .gem: gems.append(p)
            case .criticalRing: criticalRings.append(p)
            case .selectedPlane: selectedPlane = p
            case .fracture: firstFracture = p
            case .lifted: lifted.append(p)
            case .gaugeMargin: gaugeMargin = p
            case .actionsBar: firstActionsBar = p
            }
        }
        var palette: [String: [Int]] = [:]
        for entry in CrystalQuarryPalette.all { palette[entry.name] = colour(entry.colour) }
        return Description(name: frame.name, level: frame.level, tier: frame.tier, width: width, height: height,
                           quantum: quantum, counts: counts(snapshot), values: values(snapshot), palette: palette,
                           materials: materialTable, largestChunk: largestChunk, gems: gems,
                           criticalRings: criticalRings, selectedPlane: selectedPlane, firstFracture: firstFracture,
                           lifted: lifted, gaugeMargin: gaugeMargin, firstActionsBar: firstActionsBar)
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
    /// (`CRYSTAL_QUARRY_WRITE_GOLDEN=1`); otherwise touches nothing.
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
        let pinnedValues: [(name: String, value: String)] = b.values.named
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
        if !near(a.largestChunk, b.largestChunk) {
            return "\(frame): largest chunk at \(text(a.largestChunk)) eighths, pinned \(text(b.largestChunk))"
        }
        if let message = listDifference(frame, "gem", a.gems, b.gems) { return message }
        if let message = listDifference(frame, "critical ring", a.criticalRings, b.criticalRings) { return message }
        let middle: [(word: String, a: [Int]?, b: [Int]?)] = [
            ("selected plane", a.selectedPlane, b.selectedPlane), ("first fracture", a.firstFracture, b.firstFracture),
        ]
        for single in middle where !near(single.a, single.b) {
            return "\(frame): \(single.word) at \(text(single.a)) eighths, pinned \(text(single.b))"
        }
        if let message = listDifference(frame, "lifted piece", a.lifted, b.lifted) { return message }
        let tail: [(word: String, a: [Int]?, b: [Int]?)] = [
            ("gauge margin", a.gaugeMargin, b.gaugeMargin), ("first actions bar", a.firstActionsBar, b.firstActionsBar),
        ]
        for single in tail where !near(single.a, single.b) {
            return "\(frame): \(single.word) at \(text(single.a)) eighths, pinned \(text(single.b))"
        }
        return nil
    }

    /// The first difference between the recomputed positions `a` and the pinned positions `b` of one kind (`word`,
    /// e.g. `gem`), or nil: a different number of points, or the first point beyond one quantum.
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
