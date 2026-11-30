// StarlightSurveyorsGolden — feature 548 (R02-G25-08) T-R02G2508-003 (FR-R02G2508-003, 004, 006; SC-R02G2508-003;
// clarifications Q3, Q5; research R7–R9, R13, R14; data-model.md "Frames" and "Description"; contracts/api.md). The
// code-only visual baseline of Starlight Surveyors: a fixed golden set of 17 frames — certified levels 1, 21, 41, 61
// and 81 at tiers 0, 1 and 2, each after the witness plan's actions less its last one (the final lock) and less the
// commit (`certifiedActions(n)` without its last element), so the play is still in stage `playing`, every earlier
// checkpoint is locked and drawn as ghost markers and the last checkpoint's pairs pass in the preview, at presentation
// time 0, crystal fraction 0, the authored view orbit, no preview of steps, no grabbed ring and no inspection; then the
// hero frame: the level the scenario manifest's hero scenario opens (`levelNumber(forSeed: manifestSeed)`, level 1)
// after its entries (the witness plan and the commit, won), tier 0, crystal fraction 1; then the failed frame: level 1
// at tier 0 after an immediate `commit` (failing `unfinished`), crystal fraction 0, so the broken mark (the first
// checkpoint's hollow pip) and the broken colour are pinned too (research R7).
//
// For each frame the description holds what the frame must show at the frame-check size 1,152 × 768 with the authored
// camera: identity (name, level, tier, width, height, quantum); the projected pixel positions of the CPU reference
// points (``StarlightSurveyorsSceneGeometry/referencePoints(_:)``, clarification Q5) by kind in order — designated
// stars (drawn pairs inside the viewport, pair order), bright and plain stars (level order, those the sky places), lens
// points (four per lens), bezel points (4), plate corners (4), pips (checkpoint order), the first actions bar (null
// without a budget) and the gauge margin — rounded to 1/8 pixel and stored in eighths (null for a point `project` does
// not map); the counts: every one of the 28 kinds of ``StarlightSurveyorsElement/Kind`` in
// ``StarlightSurveyorsSceneGeometry/paintOrder(_:)`` (zero kept; laid out at tier 0 for every tier, research R9), the
// drawn and ghost pairs, held lenses, locked checkpoints, checkpoints and the pieces of the instrument and sprite
// meshes that carry the broken mark (0 on an open or won frame); the values: stage, crystal fraction (an integer in
// millionths, rounded), pose {x, y, z, zoom}, failure (the failure's case name in stage `failed` or `result`, else
// null; research R8), actions left and budget; every colour of `StarlightSurveyorsPalette.all` (26 today) as 8-bit
// sRGB; and every case of `StarlightSurveyorsMaterial` (32 today, codes 0 … 31) with its name. The palette and the
// material table are taken whole, so a colour or material a later feature adds is pinned with the rest. The tier-only
// parts (ring and tube segments and sides, sparkle and stardust drawn per tier, glow shells, star detail) are not
// described, so the three tiers of a level differ only in their identity. The whole is serialized as JSON with sorted
// keys and hashed with SHA-256 (`StableHash`). Nothing is drawn here: the description is computed from the same
// snapshot and scene geometry the renderer draws (feature 543), so it is a baseline made by code, never a stored
// picture.
//
// The pinned file (`golden-frames.json`) holds every description and its digest. `compare` accepts a recomputed frame
// when its digest equals the pinned one, or else when every position lies within one 1/8-pixel quantum of the pinned
// one and every count, value, colour and material entry is equal; otherwise it names the frame and the first
// differing value. A pinned digest must equal the digest of its pinned description, so a hand-edited entry cannot
// pass. `writeIfRequested` rewrites the file only when `STARLIGHT_SURVEYORS_WRITE_GOLDEN=1` is set. Debug and
// automation builds only, like the scenarios; the Release symbol check forbids this type (research R13). Modelled on
// `CrystalQuarryGolden` (feature 538). No clock and no random source: the time is a fixed input.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import VisualCoreMath

/// The code-only golden frames of Starlight Surveyors (see the file header).
public enum StarlightSurveyorsGolden {
    /// One golden frame: a certified level, a tier, a presentation time, the actions applied to the level's fresh play,
    /// whether the commit follows them and the crystal fraction drawn.
    public struct Frame: Sendable, Equatable {
        /// The frame's name in the pinned file, for example `level-21-tier-1`, `hero` or `failed`.
        public let name: String
        /// The certified level number, 1 … 100.
        public let level: Int
        /// The tier, 0 … 2 (`StarlightSurveyorsTier.all`).
        public let tier: Int
        /// The presentation time in seconds.
        public let time: Double
        /// The actions applied to the level's fresh play (each through `apply(_:expecting:)`); the commit is never
        /// among them.
        public let actions: [StarlightSurveyorsAction]
        /// Whether the commit follows the actions (the hero and the failed frame).
        public let commits: Bool
        /// The crystal fraction of the snapshot, 0 … 1 (1 only for the won hero frame).
        public let crystalFraction: Double

        /// A frame of the given values.
        public init(name: String, level: Int, tier: Int, time: Double, actions: [StarlightSurveyorsAction],
                    commits: Bool, crystalFraction: Double) {
            self.name = name
            self.level = level
            self.tier = tier
            self.time = time
            self.actions = actions
            self.commits = commits
            self.crystalFraction = crystalFraction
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
    /// The levels of the golden set drawn at every tier, one per band.
    public static let levels: [Int] = [1, 21, 41, 61, 81]
    /// The presentation time of every frame: 0 (positions never depend on the time).
    public static let time: Double = 0.0
    /// The level of the failed frame (an immediate commit, failing `unfinished`).
    public static let failedLevel: Int = 1
    /// The environment switch that lets ``writeIfRequested(to:environment:)`` rewrite the pinned file.
    public static let writeSwitch: String = "STARLIGHT_SURVEYORS_WRITE_GOLDEN"

    /// The names of the described palette colours (`StarlightSurveyorsPalette.all`, 26 today), in order.
    public static var colourNames: [String] {
        var names: [String] = []
        for entry in StarlightSurveyorsPalette.all { names.append(entry.name) }
        return names
    }

    /// The level the hero scenario opens: `levelNumber(forSeed: manifestSeed)` (level 1).
    public static var heroLevel: Int {
        StarlightSurveyorsExperienceCore.levelNumber(forSeed: StarlightSurveyorsExperienceCore.manifestSeed)
    }

    /// The actions a level frame of `level` applies: the witness plan's actions without its last element (the final
    /// lock); empty for a level that cannot be generated.
    static func openActions(_ level: Int) -> [StarlightSurveyorsAction] {
        Array(StarlightSurveyorsExperienceCore.certifiedActions(level).dropLast())
    }

    /// The 17 golden frames in their fixed order: each of ``levels`` at tiers 0, 1, 2 after its open actions (no
    /// commit, crystal fraction 0), then the hero frame (``heroLevel`` after the whole witness plan and the commit,
    /// won, tier 0, crystal fraction 1), then the failed frame (``failedLevel`` after an immediate commit, tier 0,
    /// crystal fraction 0).
    public static var frames: [Frame] {
        var list: [Frame] = []
        for level in levels {
            let actions: [StarlightSurveyorsAction] = openActions(level)
            for tier in 0..<3 {
                list.append(Frame(name: name(level: level, tier: tier), level: level, tier: tier, time: time,
                                  actions: actions, commits: false, crystalFraction: 0))
            }
        }
        let hero: Int = heroLevel
        list.append(Frame(name: "hero", level: hero, tier: 0, time: time,
                          actions: StarlightSurveyorsExperienceCore.certifiedActions(hero), commits: true,
                          crystalFraction: 1))
        list.append(Frame(name: "failed", level: failedLevel, tier: 0, time: time, actions: [], commits: true,
                          crystalFraction: 0))
        return list
    }

    /// `level-NN-tier-T`.
    static func name(level: Int, tier: Int) -> String {
        let digits: String = String(level)
        return "level-" + String(repeating: "0", count: max(0, 2 - digits.count)) + digits + "-tier-\(tier)"
    }

    /// The snapshot `frame` shows: the certified level's fresh play (begun, past its tutorial) with the frame's
    /// actions applied and, when the frame commits, the commit, at the frame's crystal fraction and time; no preview
    /// of steps, no grabbed ring, no inspection and the authored orbit (the snapshot initialiser's defaults).
    ///
    /// - Throws: the kernel's refusal of the level (a number outside the catalog) or of an action.
    public static func snapshot(_ frame: Frame) throws -> StarlightSurveyorsSceneSnapshot {
        let level: StarlightSurveyorsLevel = try StarlightSurveyorsExperienceCore.level(number: frame.level)
        var play: StarlightSurveyorsPlay = try StarlightSurveyorsExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        if frame.commits { try play.apply(.commit, expecting: play.fingerprint) }
        return StarlightSurveyorsSceneSnapshot(play: play, crystalFraction: frame.crystalFraction,
                                               levelNumber: frame.level, time: frame.time)
    }

    // MARK: Description

    /// The positions of a description (clarification Q5): `[x, y]` in 1/``quantum`` pixel from the top left (y
    /// down), or null for a point that does not project.
    struct Positions: Codable, Equatable {
        /// Every drawn designated star inside the viewport, pair order.
        let designatedStars: [[Int]?]
        /// Every bright star the sky places, level order.
        let brightStars: [[Int]?]
        /// Every plain star the sky places, level order.
        let plainStars: [[Int]?]
        /// Four compass points per lens, lens order.
        let lensPoints: [[Int]?]
        /// The bezel's four compass points.
        let bezelPoints: [[Int]?]
        /// The plate's four inset corners.
        let plateCorners: [[Int]?]
        /// Every checkpoint pip, checkpoint order.
        let pips: [[Int]?]
        /// The first actions bar; null without a budget.
        let actionsBar: [Int]?
        /// The gauge plate's left margin.
        let gaugeMargin: [Int]?

        /// Encodes every field; a missing position is written as null rather than left out.
        func encode(to encoder: Encoder) throws {
            var c: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(designatedStars, forKey: .designatedStars)
            try c.encode(brightStars, forKey: .brightStars)
            try c.encode(plainStars, forKey: .plainStars)
            try c.encode(lensPoints, forKey: .lensPoints)
            try c.encode(bezelPoints, forKey: .bezelPoints)
            try c.encode(plateCorners, forKey: .plateCorners)
            try c.encode(pips, forKey: .pips)
            try c.encode(actionsBar, forKey: .actionsBar)
            try c.encode(gaugeMargin, forKey: .gaugeMargin)
        }

        /// The position lists in the order the comparison checks them, with their words.
        var lists: [(word: String, points: [[Int]?])] {
            [("designated star", designatedStars), ("bright star", brightStars), ("plain star", plainStars),
             ("lens point", lensPoints), ("bezel point", bezelPoints), ("plate corner", plateCorners),
             ("pip", pips)]
        }
    }

    /// The counts of a description (clarification Q3).
    struct Counts: Codable, Equatable {
        /// The elements of `paintOrder(_:)` by kind name (every one of the 28 kinds, zero kept).
        let elements: [String: Int]
        /// Drawn pairs (the preview's while playing, every locked checkpoint's after a commit).
        let drawnPairs: Int
        /// Ghost pairs (the locked checkpoints' while playing).
        let ghostPairs: Int
        /// Lenses the kernel says are held.
        let heldLenses: Int
        /// Locked checkpoints.
        let lockedCheckpoints: Int
        /// Checkpoints of the level.
        let checkpoints: Int
        /// Pieces of the instrument and sprite meshes with the broken mark (0 on an open or won frame).
        let broken: Int

        /// The count names in the order the comparison checks them, with their values (an absent element kind
        /// reads −1).
        var named: [(name: String, value: Int)] {
            var list: [(name: String, value: Int)] = []
            for kind in StarlightSurveyorsElement.Kind.allCases {
                let key: String = String(describing: kind)
                list.append(("elements." + key, elements[key] ?? -1))
            }
            list.append(("drawnPairs", drawnPairs))
            list.append(("ghostPairs", ghostPairs))
            list.append(("heldLenses", heldLenses))
            list.append(("lockedCheckpoints", lockedCheckpoints))
            list.append(("checkpoints", checkpoints))
            list.append(("broken", broken))
            return list
        }
    }

    /// The pose of a description: the three gimbal angles in steps and the zoom in quarters.
    struct PoseValue: Codable, Equatable {
        /// The inner gimbal's angle, 0 … 71.
        let x: Int
        /// The middle gimbal's angle, −17 … 17.
        let y: Int
        /// The outer gimbal's angle, 0 … 71.
        let z: Int
        /// The zoom in quarters.
        let zoom: Int
    }

    /// The values of a description (clarification Q3).
    struct Values: Codable, Equatable {
        /// The stage's raw value (`playing`, `won`, `failed`, …).
        let stage: String
        /// The crystal fraction in millionths, rounded.
        let crystalFraction: Int
        /// The pose.
        let pose: PoseValue
        /// The failure's case name in stage `failed` or `result`, else null (research R8).
        let failure: String?
        /// The actions left.
        let actionsLeft: Int
        /// The action budget.
        let budget: Int

        /// Encodes every field; no failure is written as null rather than left out.
        func encode(to encoder: Encoder) throws {
            var c: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(stage, forKey: .stage)
            try c.encode(crystalFraction, forKey: .crystalFraction)
            try c.encode(pose, forKey: .pose)
            try c.encode(failure, forKey: .failure)
            try c.encode(actionsLeft, forKey: .actionsLeft)
            try c.encode(budget, forKey: .budget)
        }

        /// The value names in the order the comparison checks them, with their values in words.
        var named: [(name: String, value: String)] {
            var list: [(name: String, value: String)] = []
            list.append(("stage", stage))
            list.append(("crystalFraction", String(crystalFraction)))
            list.append(("pose.x", String(pose.x)))
            list.append(("pose.y", String(pose.y)))
            list.append(("pose.z", String(pose.z)))
            list.append(("pose.zoom", String(pose.zoom)))
            list.append(("failure", failure ?? "null"))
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

    /// The description of one frame (see the file header).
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
        /// The reference-point positions.
        let positions: Positions
        /// The counts.
        let counts: Counts
        /// The stage, crystal fraction, pose, failure, actions left and budget.
        let values: Values
        /// The palette colours by name, `[r, g, b]` in 8 bits.
        let palette: [String: [Int]]
        /// The material table, code order.
        let materials: [MaterialEntry]
    }

    /// `c` in 8 bits per channel, `[r, g, b]`, each clamped to 0 … 1 and rounded.
    static func colour(_ c: Vec4) -> [Int] {
        [byte(c.x), byte(c.y), byte(c.z)]
    }

    /// One channel 0 … 1 as a byte.
    static func byte(_ v: Double) -> Int {
        Int((min(max(v, 0), 1) * 255).rounded())
    }

    /// The material table as described: every case of `StarlightSurveyorsMaterial` in code order with its name.
    static var materialTable: [MaterialEntry] {
        var table: [MaterialEntry] = []
        for material in StarlightSurveyorsMaterial.allCases {
            table.append(MaterialEntry(code: material.rawValue, name: String(describing: material)))
        }
        return table
    }

    /// The camera of every frame: the authored camera (view orbit at rest) at the frame-check aspect, ``width`` /
    /// ``height``.
    static var camera: StarlightSurveyorsViewCamera {
        StarlightSurveyorsSceneGeometry.camera(aspect: Double(width) / Double(height))
    }

    /// The pixel position of `point` at ``width`` × ``height`` with `camera`, in 1/``quantum`` pixel; nil when it
    /// does not project (behind the eye or not finite).
    static func position(_ point: SIMD3<Double>, camera: StarlightSurveyorsViewCamera) -> [Int]? {
        guard let p = StarlightSurveyorsSceneGeometry.project(point, camera: camera) else { return nil }
        let x: Double = (p.x * Double(width) * Double(quantum)).rounded()
        let y: Double = (p.y * Double(height) * Double(quantum)).rounded()
        guard abs(x) < 1e12, abs(y) < 1e12 else { return nil }
        return [Int(x), Int(y)]
    }

    /// The positions of `snapshot`'s reference points by kind, in order.
    static func positions(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Positions {
        let camera: StarlightSurveyorsViewCamera = camera
        var designated: [[Int]?] = []
        var bright: [[Int]?] = []
        var plain: [[Int]?] = []
        var lens: [[Int]?] = []
        var bezel: [[Int]?] = []
        var corners: [[Int]?] = []
        var pips: [[Int]?] = []
        var actionsBar: [Int]?
        var gaugeMargin: [Int]?
        for point in StarlightSurveyorsSceneGeometry.referencePoints(snapshot) {
            let p: [Int]? = position(point.centre, camera: camera)
            switch point.kind {
            case .designatedStar: designated.append(p)
            case .brightStar: bright.append(p)
            case .plainStar: plain.append(p)
            case .lensPoint: lens.append(p)
            case .bezelPoint: bezel.append(p)
            case .plateCorner: corners.append(p)
            case .pip: pips.append(p)
            case .actionsBar: actionsBar = p
            case .gaugeMargin: gaugeMargin = p
            }
        }
        return Positions(designatedStars: designated, brightStars: bright, plainStars: plain, lensPoints: lens,
                         bezelPoints: bezel, plateCorners: corners, pips: pips, actionsBar: actionsBar,
                         gaugeMargin: gaugeMargin)
    }

    /// The pieces of the instrument and sprite meshes of `snapshot` (laid out at tier 0) that carry the broken mark:
    /// the failure's lens, gap line, glare cross, designated star, edge or tray marker, or the `unfinished` pip; 0 on
    /// an open or won frame.
    static func brokenCount(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Int {
        let layout: StarlightSurveyorsSceneGeometry.Layout = StarlightSurveyorsSceneGeometry.Layout(snapshot)
        var count: Int = 0
        for piece in StarlightSurveyorsSceneGeometry.instrumentPieces(layout) where piece.broken { count += 1 }
        for piece in StarlightSurveyorsSceneGeometry.spritePieces(layout) where piece.broken { count += 1 }
        return count
    }

    /// The counts of `snapshot` (clarification Q3).
    static func counts(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Counts {
        var byKind: [Int] = Array(repeating: 0, count: StarlightSurveyorsElement.Kind.allCases.count)
        for element in StarlightSurveyorsSceneGeometry.paintOrder(snapshot) { byKind[element.kind.rawValue] += 1 }
        var elements: [String: Int] = [:]
        for kind in StarlightSurveyorsElement.Kind.allCases {
            elements[String(describing: kind)] = byKind[kind.rawValue]
        }
        var held: Int = 0
        for index in snapshot.level.lenses.indices where snapshot.isHeld(lens: index) { held += 1 }
        return Counts(elements: elements, drawnPairs: snapshot.drawnPairs.count,
                      ghostPairs: snapshot.ghostPairs.count, heldLenses: held,
                      lockedCheckpoints: snapshot.locks.count, checkpoints: snapshot.level.checkpoints.count,
                      broken: brokenCount(snapshot))
    }

    /// The case name of `failure`.
    static func caseName(_ failure: StarlightSurveyorsFailure) -> String {
        switch failure {
        case .depth: "depth"
        case .edge: "edge"
        case .aperture: "aperture"
        case .glare: "glare"
        case .unfinished: "unfinished"
        }
    }

    /// `v` in millionths, rounded.
    static func millionths(_ v: Double) -> Int {
        Int((v * 1_000_000).rounded())
    }

    /// The values of `snapshot` (clarification Q3; research R8).
    static func values(_ snapshot: StarlightSurveyorsSceneSnapshot) -> Values {
        var failure: String?
        if snapshot.stage == .failed || snapshot.stage == .result, let named = snapshot.failure {
            failure = caseName(named)
        }
        let pose: PoseValue = PoseValue(x: snapshot.pose.x, y: snapshot.pose.y, z: snapshot.pose.z,
                                        zoom: snapshot.pose.zoom)
        return Values(stage: snapshot.stage.rawValue, crystalFraction: millionths(snapshot.crystalFraction),
                      pose: pose, failure: failure, actionsLeft: snapshot.actionsLeft, budget: snapshot.budget)
    }

    /// The structured description of `frame`.
    static func describe(_ frame: Frame) throws -> Description {
        let snapshot: StarlightSurveyorsSceneSnapshot = try snapshot(frame)
        var palette: [String: [Int]] = [:]
        for entry in StarlightSurveyorsPalette.all { palette[entry.name] = colour(entry.colour) }
        return Description(name: frame.name, level: frame.level, tier: frame.tier, width: width, height: height,
                           quantum: quantum, positions: positions(snapshot), counts: counts(snapshot),
                           values: values(snapshot), palette: palette, materials: materialTable)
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

    // MARK: Manifest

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
    /// (`STARLIGHT_SURVEYORS_WRITE_GOLDEN=1`); otherwise touches nothing.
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
        if a.counts.elements.count != b.counts.elements.count { return "\(frame): element kinds differ" }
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
        let pinnedLists: [(word: String, points: [[Int]?])] = b.positions.lists
        for (index, list) in a.positions.lists.enumerated() {
            if let message = listDifference(frame, list.word, list.points, pinnedLists[index].points) {
                return message
            }
        }
        let singles: [(word: String, a: [Int]?, b: [Int]?)] = [
            ("actions bar", a.positions.actionsBar, b.positions.actionsBar),
            ("gauge margin", a.positions.gaugeMargin, b.positions.gaugeMargin),
        ]
        for single in singles where !near(single.a, single.b) {
            return "\(frame): \(single.word) at \(text(single.a)) eighths, pinned \(text(single.b))"
        }
        return nil
    }

    /// The first difference between the recomputed positions `a` and the pinned positions `b` of one kind (`word`,
    /// e.g. `pip`), or nil: a different number of points, or the first point beyond one quantum.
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
