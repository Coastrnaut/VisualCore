// MyceliumArchitectGolden — feature 518 (R02-G22-08) T-R02G2208-003 (FR-R02G2208-003, 004; SC-R02G2208-003;
// clarification Q3; research R4–R7, R11; data-model.md "Frames" and "Description"; contracts/api.md). The code-only
// visual baseline of Mycelium Architect: a fixed golden set of 17 frames — certified levels 1, 21, 41, 61 and 81 at
// tiers 0, 1 and 2 (the feature-513 frame-check levels), each after all of the certified plan's arrangement actions
// (the stored witness `docs/games/mycelium-architect/levels/NNN.witness.json` without its final run, which the host
// tests check against the plan) but not the run, so the predicted run is the winning one and the level is still open,
// with the full growth shown (the pulses run), at presentation time 0, the authored view orbit, no preview and no
// inspected cell; then the hero frame: the level the scenario manifest's hero scenario opens (seed `manifestSeed`)
// after its entries (the certified plan and the hero pulse shown, ``MyceliumArchitectExperienceCore/heroPulse(_:)``),
// tier 0; then the failed frame: level 1 at tier 0 after an immediate `run`, with the full growth shown, so the broken
// marks and the broken colour are pinned too (research R7).
//
// For each frame the description holds what the frame must show at the frame-check size 1,152 × 768 with the authored
// camera: the projected pixel positions of the root's centre, every terminal's centre (terminal order), the first
// placement site (null without sites), the weight gauge plate's left end (x −0.95, y −1.12: the plate's left edge on
// its centre line, computed from the geometry's plate constants, as the geometry has no helper for it), the first
// actions bar (null without a budget) and the first terminal pip of the gauge row (null without terminals); the counts
// of sites, rocks, toxins, fixed and placed nutrients, blockers, seeds, grown cells at the shown pulse, blooms shown,
// open terminals, lit and total actions bars, lit and total terminal pips and broken elements (the drawn broken marks
// of a failed play: a toxic failure's ring, a starved failure's site and budget end tick, an unreached failure's ring,
// an overweight failure's fill past the limit; 0 on an open level); the shown pulse, the pulses run, the branch weight,
// the weight limit and the actions left; every colour of `MyceliumArchitectPalette.all` (24 today) as 8-bit sRGB; and
// every case of `MyceliumArchitectMaterial` (24 today, codes 0 … 23) with its name. The palette and the material table
// are taken whole, so a colour or material a later feature adds is pinned with the rest. Positions are rounded to 1/8
// pixel (a point behind the eye, which does not project, is null). The whole is serialized as JSON with sorted keys and
// hashed with SHA-256 (`StableHash`, so the hash needs no CryptoKit). Nothing is drawn here: the description is
// computed from the same snapshot and scene geometry the renderer draws (feature 513), so it is a baseline made by
// code, never a stored picture. The tiers share every position and count (only the tube sides, the cap segments, the
// fuzz, the spores and the glow differ between tiers, and none of them is described), so the three tiers of a level
// differ only in their identity.
//
// The pinned file (`golden-frames.json`) holds every description and its digest. `compare` accepts a recomputed frame
// when its digest equals the pinned one, or else when every position lies within one 1/8-pixel quantum of the pinned
// one and every count, value, colour and material entry is equal; otherwise it names the frame and the first
// differing value. A pinned digest must equal the digest of its pinned description, so a hand-edited entry cannot
// pass. `writeIfRequested` rewrites the file only when `MYCELIUM_ARCHITECT_WRITE_GOLDEN=1` is set. Debug and
// automation builds only, like the scenarios; the Release symbol check forbids this type. Modelled on
// `BinaryGardensGolden` (feature 508).
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreMath

/// The code-only golden frames of Mycelium Architect (see the file header).
public enum MyceliumArchitectGolden {
    /// One golden frame: a certified level, a tier, a presentation time, the actions applied to the level's fresh play
    /// and the shown pulse.
    public struct Frame: Sendable, Equatable {
        /// The frame's name in the pinned file, for example `level-21-tier-1`, `hero` or `failed`.
        public let name: String
        /// The certified level number, 1 … 100.
        public let level: Int
        /// The tier, 0 … 2 (`MyceliumArchitectTier.of`).
        public let tier: Int
        /// The presentation time in seconds.
        public let time: Double
        /// The kernel actions applied to the level's fresh play (the certified plan's arrangement actions; the run
        /// alone for the failed frame).
        public let actions: [MyceliumArchitectAction]
        /// The shown pulse; nil shows the full growth (the pulses run).
        public let shownPulse: Int?

        /// A frame of the given values.
        public init(name: String, level: Int, tier: Int, time: Double, actions: [MyceliumArchitectAction],
                    shownPulse: Int?) {
            self.name = name
            self.level = level
            self.tier = tier
            self.time = time
            self.actions = actions
            self.shownPulse = shownPulse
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
    /// The levels of the golden set drawn at every tier, one per band (the feature-513 frame-check levels).
    public static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The presentation time of every frame: 0 (positions follow the shown pulse, never the time).
    public static let time: Double = 0.0
    /// The environment switch that lets ``writeIfRequested(to:environment:)`` rewrite the pinned file.
    public static let writeSwitch: String = "MYCELIUM_ARCHITECT_WRITE_GOLDEN"
    /// The level of the failed frame (an immediate run).
    public static let failedLevel: Int = 1

    /// The names of the described palette colours (`MyceliumArchitectPalette.all`), in the order the comparison checks
    /// them.
    public static var colourNames: [String] {
        var names: [String] = []
        for entry in MyceliumArchitectPalette.all { names.append(entry.name) }
        return names
    }

    /// The actions a level frame of `level` applies: the certified plan's arrangement actions (the witness's actions
    /// without the run; none for a level that cannot be generated).
    static func openActions(_ level: Int) -> [MyceliumArchitectAction] {
        MyceliumArchitectExperienceCore.certifiedActions(level)
    }

    /// The 17 golden frames in their fixed order: each of ``levels`` at tiers 0, 1, 2 with the full growth shown, then
    /// the hero frame (the level the hero scenario opens, seed ``MyceliumArchitectExperienceCore/manifestSeed``, after
    /// its entries: the certified plan and the hero pulse shown; the full growth when the level has no hero pulse;
    /// tier 0), then the failed frame (``failedLevel`` after an immediate run, the full growth shown, tier 0).
    public static var frames: [Frame] {
        var list: [Frame] = []
        for level in levels {
            let actions: [MyceliumArchitectAction] = openActions(level)
            for tier in 0..<3 {
                list.append(Frame(name: name(level: level, tier: tier), level: level, tier: tier, time: time,
                                  actions: actions, shownPulse: nil))
            }
        }
        typealias Core = MyceliumArchitectExperienceCore
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        list.append(Frame(name: "hero", level: heroLevel, tier: 0, time: time, actions: openActions(heroLevel),
                          shownPulse: Core.heroPulse(heroLevel)))
        list.append(Frame(name: "failed", level: failedLevel, tier: 0, time: time, actions: [.run], shownPulse: nil))
        return list
    }

    /// `level-NN-tier-T`.
    static func name(level: Int, tier: Int) -> String {
        let digits: String = String(level)
        return "level-" + String(repeating: "0", count: max(0, 2 - digits.count)) + digits + "-tier-\(tier)"
    }

    /// The snapshot `frame` shows: the certified level's fresh play (begun, past its tutorial) with the frame's
    /// actions applied and its shown pulse (the pulses run when nil; clamped by the snapshot), at the frame's time;
    /// the authored orbit, the nutrient tool, no preview and no inspected cell (the snapshot's defaults).
    ///
    /// - Throws: the kernel's refusal of the level or of an action.
    public static func snapshot(_ frame: Frame) throws -> MyceliumArchitectSceneSnapshot {
        let level: MyceliumArchitectLevel = try MyceliumArchitectExperienceCore.level(number: frame.level)
        var play: MyceliumArchitectPlay = try MyceliumArchitectExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        let pulse: Int = frame.shownPulse ?? play.report.pulsesRun
        return MyceliumArchitectSceneSnapshot(play: play, shownPulse: pulse, levelNumber: frame.level,
                                              time: frame.time)
    }

    /// The counts of a description (clarification Q3).
    struct Counts: Codable, Equatable {
        /// Placement sites of the level (0 without sites).
        let sites: Int
        /// Rocks.
        let rocks: Int
        /// Toxins.
        let toxins: Int
        /// Fixed nutrients.
        let fixedNutrients: Int
        /// Placed nutrients.
        let placedNutrients: Int
        /// Placed blockers.
        let blockers: Int
        /// Seeded directions, starting seeds included.
        let seeds: Int
        /// Grown cells drawn at the shown pulse, the root included.
        let grownCells: Int
        /// Blooms drawn at the shown pulse.
        let blooms: Int
        /// Terminals reached at the shown pulse (open caps).
        let openTerminals: Int
        /// Lit actions bars (the actions left).
        let actionsBarsLit: Int
        /// Actions bars in all (the budget).
        let actionsBars: Int
        /// Lit terminal pips of the gauge row (reached terminals).
        let terminalPipsLit: Int
        /// Terminal pips of the gauge row (one per terminal).
        let terminalPips: Int
        /// Elements drawn with the broken mark (0 unless the play failed).
        let broken: Int

        /// The count names in the order the comparison checks them, with their values.
        var named: [(name: String, value: Int)] {
            [("sites", sites), ("rocks", rocks), ("toxins", toxins), ("fixedNutrients", fixedNutrients),
             ("placedNutrients", placedNutrients), ("blockers", blockers), ("seeds", seeds),
             ("grownCells", grownCells), ("blooms", blooms), ("openTerminals", openTerminals),
             ("actionsBarsLit", actionsBarsLit), ("actionsBars", actionsBars), ("terminalPipsLit", terminalPipsLit),
             ("terminalPips", terminalPips), ("broken", broken)]
        }
    }

    /// The values of a description (clarification Q3).
    struct Values: Codable, Equatable {
        /// The shown pulse.
        let shownPulse: Int
        /// The pulses run.
        let pulsesRun: Int
        /// The network's branch weight.
        let weight: Int
        /// The branch-weight limit.
        let weightLimit: Int
        /// The actions left.
        let actionsLeft: Int

        /// The value names in the order the comparison checks them, with their values.
        var named: [(name: String, value: Int)] {
            [("shownPulse", shownPulse), ("pulsesRun", pulsesRun), ("weight", weight), ("weightLimit", weightLimit),
             ("actionsLeft", actionsLeft)]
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
        /// The shown pulse, pulses run, weight, weight limit and actions left.
        let values: Values
        /// The palette colours by name.
        let palette: [String: [Int]]
        /// The material table, code order.
        let materials: [MaterialEntry]
        /// The root's centre.
        let root: [Int]?
        /// Every terminal's centre, terminal order.
        let terminals: [[Int]?]
        /// The first placement site; null without sites.
        let firstSite: [Int]?
        /// The weight gauge plate's left end.
        let gaugeLeft: [Int]?
        /// The first actions bar; null without a budget.
        let firstActionsBar: [Int]?
        /// The first terminal pip of the gauge row; null without terminals.
        let firstTerminalPip: [Int]?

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
            try c.encode(root, forKey: .root)
            try c.encode(terminals, forKey: .terminals)
            try c.encode(firstSite, forKey: .firstSite)
            try c.encode(gaugeLeft, forKey: .gaugeLeft)
            try c.encode(firstActionsBar, forKey: .firstActionsBar)
            try c.encode(firstTerminalPip, forKey: .firstTerminalPip)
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
        for entry in MyceliumArchitectPalette.all where entry.name == name { return entry.colour }
        return Vec4(0, 0, 0, 1)
    }

    /// The material table as described: every case of `MyceliumArchitectMaterial` in code order with its name.
    static var materialTable: [MaterialEntry] {
        var table: [MaterialEntry] = []
        for material in MyceliumArchitectMaterial.allCases {
            table.append(MaterialEntry(code: material.rawValue, name: String(describing: material)))
        }
        return table
    }

    /// The weight gauge plate's left end: the plate's left edge (x −0.95) on its centre line (y −1.12), from the
    /// geometry's plate constants (the geometry has no helper for this point).
    static var gaugeLeftPoint: SIMD3<Double> {
        SIMD3(MyceliumArchitectSceneGeometry.plateLeft, MyceliumArchitectSceneGeometry.gaugeY, 0)
    }

    /// The pixel position of `point` at ``width`` × ``height`` with `camera` (the projected view point scaled to
    /// pixels, as the frame checks place it), in 1/``quantum`` pixel; nil when it does not project (behind the eye or
    /// not finite).
    static func position(_ point: SIMD3<Double>, camera: MyceliumArchitectCamera) -> [Int]? {
        guard let p = MyceliumArchitectSceneGeometry.project(point, camera: camera) else { return nil }
        let x: Double = (p.x * Double(width) * Double(quantum)).rounded()
        let y: Double = (p.y * Double(height) * Double(quantum)).rounded()
        guard abs(x) < 1e12, abs(y) < 1e12 else { return nil }
        return [Int(x), Int(y)]
    }

    /// The camera of every frame: the authored camera (view orbit at rest) at the frame-check aspect, ``width`` /
    /// ``height``.
    static var camera: MyceliumArchitectCamera {
        MyceliumArchitectSceneGeometry.camera(aspect: Double(width) / Double(height))
    }

    /// The elements of `snapshot` drawn with the broken mark: a toxic failure's ring (1), a starved failure's broken
    /// site and budget end tick (2), an unreached failure's ring (1), an overweight failure's fill past the limit tick
    /// (1, when the fill passes it); 0 on a play that has not failed.
    static func brokenCount(_ snapshot: MyceliumArchitectSceneSnapshot) -> Int {
        typealias G = MyceliumArchitectSceneGeometry
        var count: Int = 0
        if G.toxicCell(snapshot) != nil { count += 1 }
        if G.starvedCell(snapshot) != nil { count += 2 }
        if G.unreachedTerminal(snapshot) != nil { count += 1 }
        if G.isOverweight(snapshot) {
            let budget: Int = max(snapshot.nutrientBudget, 1)
            if G.weightX(snapshot.totalWeight, budget: budget) > G.weightX(snapshot.weightLimit, budget: budget) {
                count += 1
            }
        }
        return count
    }

    /// The counts of `snapshot` (clarification Q3).
    static func counts(_ snapshot: MyceliumArchitectSceneSnapshot) -> Counts {
        typealias G = MyceliumArchitectSceneGeometry
        let level: MyceliumArchitectLevel = snapshot.level
        var grown: Int = 0
        for index in snapshot.grown.indices where snapshot.isShown(index) { grown += 1 }
        var reached: Int = 0
        for index in level.terminals.indices where snapshot.isReached(index) { reached += 1 }
        return Counts(sites: (level.sites ?? []).count, rocks: level.rocks.count, toxins: level.toxins.count,
                      fixedNutrients: level.fixedNutrients.count,
                      placedNutrients: snapshot.arrangement.nutrients.count,
                      blockers: snapshot.arrangement.blockers.count, seeds: snapshot.arrangement.seeds.count,
                      grownCells: grown, blooms: G.shownBlooms(snapshot).count, openTerminals: reached,
                      actionsBarsLit: G.litActions(snapshot), actionsBars: max(snapshot.budget, 0),
                      terminalPipsLit: reached, terminalPips: level.terminals.count,
                      broken: brokenCount(snapshot))
    }

    /// The values of `snapshot` (clarification Q3).
    static func values(_ snapshot: MyceliumArchitectSceneSnapshot) -> Values {
        Values(shownPulse: snapshot.shownPulse, pulsesRun: snapshot.pulsesRun, weight: snapshot.totalWeight,
               weightLimit: snapshot.weightLimit, actionsLeft: snapshot.actionsLeft)
    }

    /// The structured description of `frame`.
    static func describe(_ frame: Frame) throws -> Description {
        typealias G = MyceliumArchitectSceneGeometry
        let snapshot: MyceliumArchitectSceneSnapshot = try snapshot(frame)
        let camera: MyceliumArchitectCamera = camera
        let level: MyceliumArchitectLevel = snapshot.level
        var terminals: [[Int]?] = []
        for cell in level.terminals { terminals.append(position(G.centre(cell, snapshot), camera: camera)) }
        var palette: [String: [Int]] = [:]
        for entry in MyceliumArchitectPalette.all { palette[entry.name] = colour(entry.colour) }
        let sites: [MyceliumArchitectCell] = level.sites ?? []
        let site: [Int]? = sites.isEmpty ? nil : position(G.centre(sites[0], snapshot), camera: camera)
        let bar: [Int]? = snapshot.budget > 0 ? position(G.actionsBar(0, snapshot), camera: camera) : nil
        let pip: [Int]? = level.terminals.isEmpty
            ? nil : position(G.rowPip(0, count: level.terminals.count), camera: camera)
        return Description(name: frame.name, level: frame.level, tier: frame.tier, width: width, height: height,
                           quantum: quantum, counts: counts(snapshot), values: values(snapshot), palette: palette,
                           materials: materialTable, root: position(G.centre(level.root, snapshot), camera: camera),
                           terminals: terminals, firstSite: site, gaugeLeft: position(gaugeLeftPoint, camera: camera),
                           firstActionsBar: bar, firstTerminalPip: pip)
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
    /// (`MYCELIUM_ARCHITECT_WRITE_GOLDEN=1`); otherwise touches nothing.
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
        if !near(a.root, b.root) {
            return "\(frame): root at \(text(a.root)) eighths, pinned \(text(b.root))"
        }
        if a.terminals.count != b.terminals.count {
            return "\(frame): \(a.terminals.count) terminal points, pinned \(b.terminals.count)"
        }
        for index in a.terminals.indices where !near(a.terminals[index], b.terminals[index]) {
            return "\(frame): terminal \(index) at \(text(a.terminals[index])) eighths, pinned "
                + text(b.terminals[index])
        }
        if !near(a.firstSite, b.firstSite) {
            return "\(frame): first site at \(text(a.firstSite)) eighths, pinned \(text(b.firstSite))"
        }
        if !near(a.gaugeLeft, b.gaugeLeft) {
            return "\(frame): gauge left end at \(text(a.gaugeLeft)) eighths, pinned \(text(b.gaugeLeft))"
        }
        if !near(a.firstActionsBar, b.firstActionsBar) {
            return "\(frame): first actions bar at \(text(a.firstActionsBar)) eighths, pinned "
                + text(b.firstActionsBar)
        }
        if !near(a.firstTerminalPip, b.firstTerminalPip) {
            return "\(frame): first terminal pip at \(text(a.firstTerminalPip)) eighths, pinned "
                + text(b.firstTerminalPip)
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
