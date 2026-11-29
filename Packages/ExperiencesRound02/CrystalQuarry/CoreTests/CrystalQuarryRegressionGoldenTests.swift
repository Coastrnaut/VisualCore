// CrystalQuarryRegressionGoldenTests — feature 538 (R02-G24-08) T-R02G2408-004 (FR-R02G2408-003, 004;
// SC-R02G2408-003; clarification Q3; research R4–R7). The code-only visual baseline of Crystal Quarry: the fixed golden
// set of 17 frames (levels 1, 21, 41, 61, 81 at tiers 0, 1, 2, each at time 0 and lift fraction 0 after all of the
// stored witness's planning actions — `docs/games/crystal-quarry/levels/NNN.witness.json` without its final `commit`
// — but not the commit; then the hero frame: the level the hero scenario opens, seed `manifestSeed`, after the same
// actions and the commit, won, tier 0, lift fraction 1; then the failed frame: level 1 after an immediate commit of
// the start plan, failing `buried`, tier 0, lift fraction 1) in its fixed order with unique names; every level frame is
// still open (stage `playing`), predicts no failure, has its actions bars partly spent, every pip filled and the
// commit then wins it; the hero frame is won and the failed frame shows a failed play with its broken mark; every
// frame's positions, counts and values match the snapshot, the geometry and the drawing order, its palette
// (27 colours) is the Core's and its material table (30 entries, codes 0 … 29) the material enum's; the tiers of a
// level share every position and count; deterministic descriptions and digests; every frame's recomputed description
// against the pinned file CrystalQuarry/golden-frames.json, which holds exactly the 17 frame names under schema 1 and
// equals `manifest()` for the current code (a missing file is a named failure); every pinned digest against the digest
// of its pinned description; and the failures the comparison must name, built from the pinned manifest (or, before the
// file exists, the current manifest) in memory, the pinned file never written by them: the largest chunk, a gem, a
// critical ring, the selected plane, the first fracture, a lifted piece, the gauge margin or the first actions bar
// moved by two 1/8-pixel quanta fails naming the frame and the point while one quantum passes, a removed point of a
// list is named as a different number of points, a changed palette colour, a changed, added or removed material
// entry, a changed count or value (naming it), a changed identity or size, a missing frame, a renamed or unknown frame,
// an unknown extra entry in the file (checked by name equality, as `compare` looks up one frame at a time), a schema
// other than 1, an unreadable file and a hand-edited description that kept its old digest. A position may be null in
// the schema (a point behind the eye, a frame without a fracture); the helpers that pick a position to move skip nulls.
// `writeIfRequested` is exercised on a temporary file only: it writes nothing without the switch and exactly the
// manifest with it.
//
// The pinned file is written only when CRYSTAL_QUARRY_WRITE_GOLDEN=1 is set (once R02-G24-05 … 07 are recorded,
// research R12). Regenerate it after a reviewed visual change:
//     CRYSTAL_QUARRY_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 \
//         --filter CrystalQuarryRegressionGoldenTests/everyFrameMatchesThePinnedFile
// Test data uses explicit types and plain loops, no nested closure literals (CI type-check rule), and no `try` inside
// `#expect`. Synthetic data only; no wall-clock asserts. Modelled on ErosionPainterRegressionGoldenTests
// (feature 528).
import Foundation
import Testing
import VisualCoreMath
@testable import CrystalQuarryCore

/// File-private helpers of the golden tests, kept in one namespace so no name collides with other files of the target.
private enum GoldenSupport {
    /// The pinned golden file, found from this file (…/CrystalQuarry/CoreTests/ → ../golden-frames.json).
    static let file: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("golden-frames.json", isDirectory: false)

    /// The repository's witness directory, found from this file (five levels up: CoreTests, CrystalQuarry, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/crystal-quarry/levels", isDirectory: true)

    /// Whether this run may rewrite the pinned file.
    static var writing: Bool {
        ProcessInfo.processInfo.environment[CrystalQuarryGolden.writeSwitch] == "1"
    }

    /// The 17 frame names in their fixed order.
    static let expectedNames: [String] = [
        "level-01-tier-0", "level-01-tier-1", "level-01-tier-2",
        "level-21-tier-0", "level-21-tier-1", "level-21-tier-2",
        "level-41-tier-0", "level-41-tier-1", "level-41-tier-2",
        "level-61-tier-0", "level-61-tier-1", "level-61-tier-2",
        "level-81-tier-0", "level-81-tier-1", "level-81-tier-2",
        "hero",
        "failed",
    ]

    /// The 27 described palette colours in declaration order.
    static let colourNames: [String] = [
        "quarryLow", "quarryHigh", "floor", "floorEdge", "slate", "slateDeep", "obsidianSheen", "bedrock", "chunkEdge",
        "fracture", "seam", "emerald", "emeraldDeep", "moltenRose", "plainGem", "planeLine", "selectedPlane",
        "liftOutline", "gaugePlate", "energySpent", "energyLeft", "tick", "pip", "actionsLit", "actionsUnlit",
        "broken", "glow",
    ]

    /// The 30 material names in code order.
    static let materialNames: [String] = [
        "backdrop", "floor", "floorEdge", "slate", "bevel", "bedrock", "chunkEdge", "fracture", "fractureGhost",
        "groove", "seam", "seamCore", "target", "targetFacet", "criticalDisc", "criticalRing", "plainGem", "planeLine",
        "selectedPlane", "liftOutline", "sparkle", "dust", "gaugePlate", "energySpent", "energyLeft", "tick",
        "pipFilled", "pipHollow", "actionsLit", "actionsUnlit",
    ]

    /// The count keys of a description, in the comparison's order.
    static let countKeys: [String] = [
        "pieces", "lifted", "supported", "chunkEdges", "fractureEdges", "grooves", "targetGems", "criticalGems",
        "plainGems", "targetsExposed", "targets", "seamsExposed", "seams", "planes", "gaugeTicks", "pipsFilled", "pips",
        "actionsBarsLit", "actionsBars", "broken",
    ]

    /// The integer value keys of a description (the stage, lift fraction and selected plane are edited apart).
    static let integerValueKeys: [String] = ["fitScale", "energySpent", "energyLeft", "energy", "actionsLeft", "budget"]

    /// The single position keys of a description with the words the comparison names them by, in its order.
    static let singles: [(key: String, word: String)] = [
        ("largestChunk", "largest chunk"), ("selectedPlane", "selected plane"), ("firstFracture", "first fracture"),
        ("gaugeMargin", "gauge margin"), ("firstActionsBar", "first actions bar"),
    ]

    /// The list position keys of a description with the words the comparison names one of their points by.
    static let lists: [(key: String, word: String)] = [
        ("gems", "gem"), ("criticalRings", "critical ring"), ("lifted", "lifted piece"),
    ]

    /// The stored witness of level `number`.
    static func witness(_ number: Int) throws -> CrystalQuarryWitness {
        let name: String = String(format: "%03d", number) + ".witness.json"
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(name))
        return try CrystalQuarryWitness.decode(data)
    }

    /// The stored witness's planning actions of level `number`: its actions, which end with the commit, without the
    /// commit.
    static func witnessPlan(_ number: Int) throws -> [CrystalQuarryAction] {
        let stored: CrystalQuarryWitness = try witness(number)
        #expect(stored.actions.last == .commit, "witness \(number) does not end with the commit")
        var plan: [CrystalQuarryAction] = []
        for action in stored.actions where action != .commit { plan.append(action) }
        return plan
    }

    /// The actions of `actions` that spend one action of the budget (splits and lifts).
    static func spending(_ actions: [CrystalQuarryAction]) -> Int {
        var count: Int = 0
        for action in actions {
            switch action {
            case .split, .lift: count += 1
            default: break
            }
        }
        return count
    }

    /// The pinned file's bytes when it exists, else the current manifest.
    static func pinnedOrCurrent() throws -> Data {
        if FileManager.default.fileExists(atPath: file.path) { return try Data(contentsOf: file) }
        return try CrystalQuarryGolden.manifest()
    }

    /// The manifest as a mutable JSON tree.
    static func tree(_ data: Data) throws -> [String: Any] {
        let object: Any = try JSONSerialization.jsonObject(with: data)
        return try #require(object as? [String: Any])
    }

    /// The JSON bytes of a tree, keys sorted.
    static func bytes(_ tree: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: tree, options: [.sortedKeys])
    }

    /// The digest of `description` as the Core encodes it.
    static func digest(of description: [String: Any]) throws -> String {
        let data: Data = try JSONSerialization.data(withJSONObject: description)
        let decoded: CrystalQuarryGolden.Description = try JSONDecoder().decode(
            CrystalQuarryGolden.Description.self, from: data)
        return try CrystalQuarryGolden.hash(decoded)
    }

    /// The problem with the set of frame names in the manifest `data` (a missing or an unknown extra entry), or nil
    /// when it is exactly the golden set.
    static func nameProblem(_ data: Data) throws -> String? {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        var expected: Set<String> = []
        for frame in CrystalQuarryGolden.frames { expected.insert(frame.name) }
        var pinned: Set<String> = []
        for key in frames.keys { pinned.insert(key) }
        for name in pinned.subtracting(expected).sorted() { return "golden-frames.json has unknown frame \(name)" }
        for name in expected.subtracting(pinned).sorted() { return "golden-frames.json has no frame \(name)" }
        return nil
    }

    /// The manifest `data` with the entry of `frame` replaced by `edit` applied to its description and, when `redigest`
    /// is true, the digest of the edited description, so the entry stays self-consistent and `compare` takes the
    /// tolerance path; when false the old digest is kept (a hand edit).
    static func edited(_ data: Data, frame: String, redigest: Bool = true,
                       _ edit: (inout [String: Any]) throws -> Void) throws -> Data {
        var root: [String: Any] = try tree(data)
        var frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        var entry: [String: Any] = try #require(frames[frame] as? [String: Any])
        var description: [String: Any] = try #require(entry["description"] as? [String: Any])
        try edit(&description)
        entry["description"] = description
        if redigest { entry["digest"] = try digest(of: description) }
        frames[frame] = entry
        root["frames"] = frames
        return try bytes(root)
    }

    /// The manifest `data` with the integer field `key` of `frame`'s description shifted by `delta`.
    static func shifted(_ data: Data, frame: String, key: String, by delta: Int) throws -> Data {
        try edited(data, frame: frame) { description in
            let value: Int = try #require(description[key] as? Int)
            description[key] = value + delta
        }
    }

    /// The manifest `data` with the integer `field` of the nested object `group` (`counts`, `values`) of `frame`'s
    /// description shifted by `delta`.
    static func shiftedNested(_ data: Data, frame: String, group: String, field: String, by delta: Int) throws -> Data {
        try edited(data, frame: frame) { description in
            var object: [String: Any] = try #require(description[group] as? [String: Any])
            let value: Int = try #require(object[field] as? Int)
            object[field] = value + delta
            description[group] = object
        }
    }

    /// The manifest `data` with the value `field` of `frame`'s description replaced by `value`.
    static func replacedValue(_ data: Data, frame: String, field: String, with value: Any) throws -> Data {
        try edited(data, frame: frame) { description in
            var values: [String: Any] = try #require(description["values"] as? [String: Any])
            values[field] = value
            description["values"] = values
        }
    }

    /// The manifest `data` with the field `field` of the selected plane in `frame`'s values replaced by `value`.
    static func replacedPlane(_ data: Data, frame: String, field: String, with value: Any) throws -> Data {
        try edited(data, frame: frame) { description in
            var values: [String: Any] = try #require(description["values"] as? [String: Any])
            var plane: [String: Any] = try #require(values["selectedPlane"] as? [String: Any])
            plane[field] = value
            values["selectedPlane"] = plane
            description["values"] = values
        }
    }

    /// The selected plane object of `frame`'s pinned values in `data`.
    static func pinnedPlane(_ data: Data, frame: String) throws -> [String: Any] {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        let entry: [String: Any] = try #require(frames[frame] as? [String: Any])
        let description: [String: Any] = try #require(entry["description"] as? [String: Any])
        let values: [String: Any] = try #require(description["values"] as? [String: Any])
        return try #require(values["selectedPlane"] as? [String: Any])
    }

    /// `point` (a JSON position `[x, y]`) moved by `dx`, `dy` quanta.
    static func movedPoint(_ point: Any?, dx: Int, dy: Int) throws -> [Int] {
        let position: [Int] = try #require(point as? [Int])
        try #require(position.count == 2)
        return [position[0] + dx, position[1] + dy]
    }

    /// The manifest `data` with position `index` of the list `key` (`gems`, `criticalRings`, `lifted`) of `frame`'s
    /// description moved by `dx`, `dy` quanta.
    static func movedInList(_ data: Data, frame: String, key: String, index: Int, dx: Int = 0,
                            dy: Int = 0) throws -> Data {
        try edited(data, frame: frame) { description in
            var points: [Any] = try #require(description[key] as? [Any])
            points[index] = try movedPoint(points[index], dx: dx, dy: dy)
            description[key] = points
        }
    }

    /// The manifest `data` with the single position `key` of `frame` moved by `dx`, `dy` quanta.
    static func movedSingle(_ data: Data, frame: String, key: String, dx: Int = 0, dy: Int = 0) throws -> Data {
        try edited(data, frame: frame) { description in
            description[key] = try movedPoint(description[key], dx: dx, dy: dy)
        }
    }

    /// The first golden frame (in the fixed order) whose pinned description has a projecting position in the list
    /// `key`, and its 0-based index; nil when no frame has one.
    static func firstPlacedInList(_ data: Data, key: String) throws -> (frame: String, index: Int)? {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for golden in CrystalQuarryGolden.frames {
            let entry: [String: Any] = try #require(frames[golden.name] as? [String: Any])
            let description: [String: Any] = try #require(entry["description"] as? [String: Any])
            let points: [Any] = try #require(description[key] as? [Any])
            for (index, item) in points.enumerated() where item is [Int] { return (golden.name, index) }
        }
        return nil
    }

    /// The first golden frame (in the fixed order) whose pinned description has the single position `key` (not null).
    static func firstPlacedSingle(_ data: Data, key: String) throws -> String {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for golden in CrystalQuarryGolden.frames {
            let entry: [String: Any] = try #require(frames[golden.name] as? [String: Any])
            let description: [String: Any] = try #require(entry["description"] as? [String: Any])
            if description[key] is [Int] { return golden.name }
        }
        Issue.record("no golden frame has a placed \(key)")
        throw CancellationError()
    }

    /// The golden frame named `name`.
    static func frame(_ name: String) throws -> CrystalQuarryGolden.Frame {
        for frame in CrystalQuarryGolden.frames where frame.name == name { return frame }
        Issue.record("no golden frame \(name)")
        throw CancellationError()
    }

    /// The play `frame` shows: the level's fresh play with the frame's planning actions applied and, when the frame
    /// commits, the commit.
    static func play(_ frame: CrystalQuarryGolden.Frame) throws -> CrystalQuarryPlay {
        let level: CrystalQuarryLevel = try CrystalQuarryExperienceCore.level(number: frame.level)
        var play: CrystalQuarryPlay = try CrystalQuarryExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        if frame.commits { try play.apply(.commit, expecting: play.fingerprint) }
        return play
    }
}

/// The code-only golden frames of Crystal Quarry against the pinned file (see the file header).
@Suite struct CrystalQuarryRegressionGoldenTests {
    /// The 17 frames, their order, unique names, levels, tiers, time, actions, commits and lift fractions; each level
    /// frame applies all of its stored witness's planning actions (never the commit) at lift fraction 0; the hero frame
    /// applies the hero level's planning actions and the commit at lift fraction 1; the failed frame applies the commit
    /// alone at lift fraction 1.
    @Test func theGoldenSetIsFixed() throws {
        typealias Core = CrystalQuarryExperienceCore
        let frames: [CrystalQuarryGolden.Frame] = CrystalQuarryGolden.frames
        #expect(frames.count == 17)
        var actualNames: [String] = []
        var names: Set<String> = []
        for frame in frames {
            actualNames.append(frame.name)
            names.insert(frame.name)
        }
        #expect(names.count == 17)
        #expect(actualNames == GoldenSupport.expectedNames)
        let levels: [Int] = [1, 21, 41, 61, 81]
        #expect(CrystalQuarryGolden.levels == levels)
        #expect(CrystalQuarryGolden.width == 1_152)
        #expect(CrystalQuarryGolden.height == 768)
        #expect(CrystalQuarryGolden.schema == 1)
        #expect(CrystalQuarryGolden.quantum == 8)
        #expect(CrystalQuarryGolden.time == 0)
        #expect(CrystalQuarryGolden.failedLevel == 1)
        #expect(CrystalQuarryGolden.writeSwitch == "CRYSTAL_QUARRY_WRITE_GOLDEN")
        #expect(CrystalQuarryGolden.colourNames == GoldenSupport.colourNames)
        try #require(frames.count == 17)
        var index: Int = 0
        for level in levels {
            let plan: [CrystalQuarryAction] = try GoldenSupport.witnessPlan(level)
            #expect(!plan.isEmpty, "level \(level) witness has no planning action")
            #expect(Core.certifiedActions(level) == plan, "level \(level) certified plan is not the witness's")
            for tier in 0..<3 {
                let frame: CrystalQuarryGolden.Frame = frames[index]
                #expect(frame.level == level)
                #expect(frame.tier == tier)
                #expect(frame.time == 0)
                #expect(!frame.commits, "\(frame.name) commits")
                #expect(frame.liftFraction == 0, "\(frame.name) lift fraction")
                #expect(frame.name == CrystalQuarryGolden.name(level: level, tier: tier))
                #expect(frame.actions == plan, "\(frame.name) actions")
                #expect(!frame.actions.contains(.commit), "\(frame.name) applies the commit")
                index += 1
            }
        }
        let hero: CrystalQuarryGolden.Frame = frames[15]
        #expect(hero.name == "hero")
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        #expect(heroLevel == 1)
        #expect(CrystalQuarryGolden.heroLevel == heroLevel)
        #expect(hero.level == heroLevel)
        #expect(hero.tier == 0)
        #expect(hero.time == 0)
        #expect(hero.commits, "hero does not commit")
        #expect(hero.liftFraction == 1, "hero lift fraction")
        let heroPlan: [CrystalQuarryAction] = try GoldenSupport.witnessPlan(heroLevel)
        #expect(hero.actions == heroPlan)
        #expect(!hero.actions.contains(.commit), "hero lists the commit among its actions")
        // The hero scenario is the certified actions, then the commit.
        #expect(Core.heroEntries.count == hero.actions.count + 1)
        let failed: CrystalQuarryGolden.Frame = frames[16]
        #expect(failed.name == "failed")
        #expect(failed.level == 1 && failed.tier == 0 && failed.time == 0)
        #expect(failed.actions.isEmpty, "failed applies a planning action")
        #expect(failed.commits, "failed does not commit")
        #expect(failed.liftFraction == 1, "failed lift fraction")
        #expect(Core.commitFailsEntries.count == 1)
    }

    /// No action is applied for a level that cannot be generated.
    @Test func aLevelOutsideTheCatalogAppliesNoAction() {
        let outside: [Int] = [0, 101]
        for number in outside {
            #expect(CrystalQuarryGolden.openActions(number).isEmpty, "level \(number) applies an action")
        }
    }

    /// Every level frame is still open: stage `playing`, no predicted failure, no preview, no inspected cell, the
    /// authored orbit, lift fraction 0 with the ghost lift, the actions bars partly spent, and the commit then wins
    /// it; the hero frame is won at lift fraction 1 with the full lift; the failed frame shows a failed play (`buried`)
    /// with every action left and its broken mark.
    @Test func everyFrameIsOpenAndTheCommitWinsItButTheHeroAndTheFailedOne() throws {
        typealias G = CrystalQuarrySceneGeometry
        for frame in CrystalQuarryGolden.frames {
            let play: CrystalQuarryPlay = try GoldenSupport.play(frame)
            let snapshot: CrystalQuarrySceneSnapshot = try CrystalQuarryGolden.snapshot(frame)
            #expect(snapshot.preview == nil, "\(frame.name) previews a change")
            #expect(snapshot.inspected == nil, "\(frame.name) inspects a cell")
            #expect(snapshot.orbit == .authored, "\(frame.name) orbit")
            #expect(snapshot.time == 0)
            #expect(snapshot.levelNumber == frame.level)
            #expect(snapshot.stage == play.stage, "\(frame.name) snapshot stage \(snapshot.stage)")
            #expect(snapshot.liftFraction == frame.liftFraction, "\(frame.name) lift fraction")
            if frame.name == "failed" {
                #expect(play.stage == .failed, "failed frame stage \(play.stage)")
                var buried: Bool = false
                if case .buried = snapshot.failure { buried = true }
                #expect(buried, "failed frame failure \(String(describing: snapshot.failure))")
                #expect(snapshot.actionsLeft == snapshot.budget, "failed frame actions left")
                #expect(CrystalQuarryGolden.brokenCount(snapshot) == 1, "failed frame broken marks")
                #expect(G.lift(snapshot) == G.fullLift, "failed frame lift")
                continue
            }
            let spent: Int = GoldenSupport.spending(frame.actions)
            #expect(snapshot.actionsLeft == snapshot.budget - spent, "\(frame.name) actions left")
            #expect(snapshot.actionsLeft < snapshot.budget, "\(frame.name) no spent actions bar")
            #expect(snapshot.failure == nil, "\(frame.name) predicts a failure")
            #expect(CrystalQuarryGolden.brokenCount(snapshot) == 0, "\(frame.name) draws a broken mark")
            if frame.name == "hero" {
                #expect(play.stage == .won, "hero stage \(play.stage)")
                #expect(snapshot.isWon, "hero is not won")
                #expect(G.lift(snapshot) == G.fullLift, "hero lift")
                continue
            }
            #expect(play.stage == .playing, "\(frame.name) stage \(play.stage)")
            #expect(!snapshot.isWon, "\(frame.name) is won")
            #expect(!snapshot.isCommitted, "\(frame.name) is committed")
            #expect(G.lift(snapshot) == G.ghostLift, "\(frame.name) ghost lift")
            var finished: CrystalQuarryPlay = play
            try finished.apply(.commit, expecting: finished.fingerprint)
            #expect(finished.stage == .won, "\(frame.name) the commit does not win (\(finished.stage))")
        }
    }

    /// Every frame's description has the frame's identity and size, every reference point the geometry gives at the
    /// place it gives it, one position per gem, critical gem and lifted piece, a first fracture exactly when the
    /// snapshot has a fracture edge, a first actions bar exactly when the budget is positive, counts and values that
    /// match the snapshot, the geometry and the drawing order, the Core's palette and the material enum's table.
    @Test func everyFrameDescribesItsSnapshot() throws {
        typealias G = CrystalQuarrySceneGeometry
        let camera: CrystalQuarryCamera = G.camera(aspect: 1_152.0 / 768.0)
        for frame in CrystalQuarryGolden.frames {
            let snapshot: CrystalQuarrySceneSnapshot = try CrystalQuarryGolden.snapshot(frame)
            let description: CrystalQuarryGolden.Description = try CrystalQuarryGolden.describe(frame)
            let level: CrystalQuarryLevel = snapshot.level
            #expect(description.name == frame.name)
            #expect(description.level == frame.level)
            #expect(description.tier == frame.tier)
            #expect(description.width == 1_152 && description.height == 768 && description.quantum == 8)
            #expect(description.largestChunk != nil, "\(frame.name) largest chunk behind the eye")
            #expect(description.selectedPlane != nil, "\(frame.name) selected plane behind the eye")
            #expect(description.gaugeMargin != nil, "\(frame.name) gauge margin behind the eye")
            #expect(description.gaugeMargin == CrystalQuarryGolden.position(G.gaugeMargin, camera: camera),
                    "\(frame.name) gauge margin")
            var criticals: Int = 0
            for node in level.nodes where node.kind == .critical { criticals += 1 }
            #expect(description.gems.count == level.nodes.count, "\(frame.name) gem points")
            #expect(description.criticalRings.count == criticals, "\(frame.name) critical ring points")
            #expect(description.lifted.count == snapshot.report.lifted.count, "\(frame.name) lifted points")
            for point in description.gems { #expect(point != nil, "\(frame.name) gem behind the eye") }
            for point in description.lifted { #expect(point != nil, "\(frame.name) lifted piece behind the eye") }
            #expect((description.firstFracture == nil) == snapshot.fractureEdges.isEmpty,
                    "\(frame.name) first fracture")
            #expect((description.firstActionsBar == nil) == (snapshot.budget <= 0), "\(frame.name) first actions bar")
            if let bar = description.firstActionsBar {
                let expected: [Int]? = CrystalQuarryGolden.position(G.actionsBar(0, snapshot), camera: camera)
                #expect(bar == expected, "\(frame.name) first actions bar position")
            }
            // Every reference point lands where the description puts it.
            var gem: Int = 0
            var ring: Int = 0
            var lifted: Int = 0
            for point in G.referencePoints(snapshot) {
                let expected: [Int]? = CrystalQuarryGolden.position(point.centre, camera: camera)
                switch point.kind {
                case .largestChunk: #expect(description.largestChunk == expected, "\(frame.name) largest chunk")
                case .gem:
                    #expect(gem < description.gems.count && description.gems[gem] == expected, "\(frame.name) gem")
                    gem += 1
                case .criticalRing:
                    #expect(ring < description.criticalRings.count && description.criticalRings[ring] == expected,
                            "\(frame.name) critical ring")
                    ring += 1
                case .selectedPlane: #expect(description.selectedPlane == expected, "\(frame.name) selected plane")
                case .fracture: #expect(description.firstFracture == expected, "\(frame.name) first fracture")
                case .lifted:
                    #expect(lifted < description.lifted.count && description.lifted[lifted] == expected,
                            "\(frame.name) lifted piece")
                    lifted += 1
                case .gaugeMargin: #expect(description.gaugeMargin == expected, "\(frame.name) gauge margin point")
                case .actionsBar: #expect(description.firstActionsBar == expected, "\(frame.name) actions bar point")
                }
            }
            // The gauge margin (z −0.08) lies above the first actions bar's centre (z −0.3) on the screen.
            if let margin = description.gaugeMargin, let bar = description.firstActionsBar {
                #expect(margin[1] < bar[1], "\(frame.name) gauge margin against the bar")
            }
            let counts: CrystalQuarryGolden.Counts = description.counts
            #expect(counts.pieces == snapshot.report.pieceNames.count, "\(frame.name) pieces")
            #expect(counts.lifted == snapshot.report.lifted.count, "\(frame.name) lifted")
            #expect(counts.supported == snapshot.report.supported.count, "\(frame.name) supported")
            #expect(counts.chunkEdges == snapshot.chunkEdges.count, "\(frame.name) chunk edges")
            #expect(counts.fractureEdges == snapshot.fractureEdges.count, "\(frame.name) fracture edges")
            let grooves: Int = snapshot.isCommitted ? snapshot.fractureEdges.count : 0
            #expect(counts.grooves == grooves, "\(frame.name) grooves")
            #expect(counts.grooves == CrystalQuarryGolden.elements(.groove, snapshot), "\(frame.name) drawn grooves")
            #expect(counts.fractureEdges == CrystalQuarryGolden.elements(.fracture, snapshot),
                    "\(frame.name) drawn fractures")
            #expect(counts.targetGems + counts.criticalGems + counts.plainGems == level.nodes.count,
                    "\(frame.name) gems by kind")
            #expect(counts.criticalGems == criticals, "\(frame.name) critical gems")
            #expect(counts.targets == counts.targetGems, "\(frame.name) targets")
            var exposedTargets: Int = 0
            for index in snapshot.report.exposedNodes where level.nodes.indices.contains(index)
                && level.nodes[index].kind == .target {
                exposedTargets += 1
            }
            #expect(counts.targetsExposed == exposedTargets, "\(frame.name) targets exposed")
            #expect(counts.seamsExposed == snapshot.report.exposedSeams.count, "\(frame.name) seams exposed")
            #expect(counts.seams == level.seams.count, "\(frame.name) seams")
            #expect(counts.planes == level.planes.count, "\(frame.name) planes")
            #expect(counts.planes == CrystalQuarryGolden.elements(.plane, snapshot), "\(frame.name) drawn planes")
            #expect(counts.gaugeTicks == G.gaugeTicks(snapshot).count, "\(frame.name) gauge ticks")
            let everyTen: Int = max(level.energy, 1) / 10 + 1
            #expect(counts.gaugeTicks == everyTen || counts.gaugeTicks == everyTen + 1,
                    "\(frame.name) \(counts.gaugeTicks) gauge ticks for energy \(level.energy)")
            #expect(counts.actionsBarsLit == G.litActions(snapshot), "\(frame.name) lit actions bars")
            #expect(counts.actionsBarsLit == snapshot.actionsLeft, "\(frame.name) lit actions against actions left")
            #expect(counts.actionsBars == max(snapshot.budget, 0), "\(frame.name) actions bars")
            #expect(counts.actionsBars == CrystalQuarryGolden.elements(.actionsBar, snapshot),
                    "\(frame.name) drawn bars")
            #expect(counts.pips == CrystalQuarryGolden.elements(.pip, snapshot), "\(frame.name) drawn pips")
            #expect(counts.pipsFilled <= counts.pips, "\(frame.name) filled pips")
            if frame.name == "failed" {
                #expect(counts.broken == 1, "failed frame broken marks \(counts.broken)")
                #expect(counts.targetsExposed < counts.targets, "failed frame exposes every target")
            } else {
                #expect(counts.broken == 0, "\(frame.name) an open or won level draws something broken")
                #expect(counts.targetsExposed == counts.targets, "\(frame.name) a target stays buried")
                #expect(counts.pipsFilled == counts.pips, "\(frame.name) a pip stays hollow")
                #expect(counts.lifted > 0, "\(frame.name) lifts nothing")
            }
            let values: CrystalQuarryGolden.Values = description.values
            #expect(values.stage == snapshot.stage.rawValue, "\(frame.name) stage")
            #expect(values.liftFraction == frame.liftFraction, "\(frame.name) lift fraction")
            #expect(values.selectedPlane.direction == snapshot.selected.direction.words, "\(frame.name) direction")
            #expect(values.selectedPlane.offset == snapshot.selected.offset, "\(frame.name) plane offset")
            let planeIndex: Int = level.planes.firstIndex(of: snapshot.selected) ?? -1
            #expect(values.selectedPlane.index == planeIndex && planeIndex >= 0, "\(frame.name) plane index")
            #expect(values.fitScale == Int((snapshot.fitScale * 1_000_000).rounded()), "\(frame.name) fit scale")
            #expect(values.energySpent == snapshot.report.energySpent, "\(frame.name) energy spent")
            #expect(values.energyLeft == snapshot.report.energyLeft, "\(frame.name) energy left")
            #expect(values.energy == level.energy, "\(frame.name) energy")
            #expect(values.actionsLeft == snapshot.actionsLeft, "\(frame.name) actions left")
            #expect(values.budget == snapshot.budget, "\(frame.name) budget")
            #expect(description.palette.count == 27)
            for name in CrystalQuarryGolden.colourNames {
                let expected: [Int] = CrystalQuarryGolden.colour(CrystalQuarryGolden.paletteColour(name))
                #expect(description.palette[name] == expected, "\(frame.name) colour \(name)")
            }
            #expect(description.materials.count == 30, "\(frame.name) materials")
            for (index, entry) in description.materials.enumerated() {
                #expect(entry.code == index, "\(frame.name) material \(index) code")
                if index < GoldenSupport.materialNames.count {
                    #expect(entry.name == GoldenSupport.materialNames[index], "\(frame.name) material \(index) name")
                }
            }
        }
        // The palette's hex values are the 8-bit colours described.
        for entry in CrystalQuarryPalette.all {
            let described: [Int] = CrystalQuarryGolden.colour(entry.colour)
            let hex: String = String(format: "#%02X%02X%02X", described[0], described[1], described[2])
            #expect(hex == entry.hex, "colour \(entry.name) \(hex)")
        }
    }

    /// The tiers of one level share every position, count, value, colour and material; only their identity differs.
    @Test func tiersShareEveryPositionAndCount() throws {
        for level in CrystalQuarryGolden.levels {
            var described: [CrystalQuarryGolden.Description] = []
            for tier in 0..<3 {
                let name: String = CrystalQuarryGolden.name(level: level, tier: tier)
                described.append(try CrystalQuarryGolden.describe(try GoldenSupport.frame(name)))
            }
            try #require(described.count == 3)
            for tier in 1..<3 {
                let a: CrystalQuarryGolden.Description = described[0]
                let b: CrystalQuarryGolden.Description = described[tier]
                #expect(a.largestChunk == b.largestChunk && a.gems == b.gems && a.criticalRings == b.criticalRings
                        && a.selectedPlane == b.selectedPlane && a.firstFracture == b.firstFracture
                        && a.lifted == b.lifted, "level \(level) tier \(tier) slab positions")
                #expect(a.gaugeMargin == b.gaugeMargin && a.firstActionsBar == b.firstActionsBar,
                        "level \(level) tier \(tier) panel positions")
                #expect(a.counts == b.counts, "level \(level) tier \(tier) counts")
                #expect(a.values == b.values, "level \(level) tier \(tier) values")
                #expect(a.palette == b.palette && a.materials == b.materials,
                        "level \(level) tier \(tier) colours or materials")
                #expect(b.tier == tier && b.name != a.name, "level \(level) tier \(tier) identity")
            }
        }
    }

    /// Descriptions, digests and the manifest are the same on every run.
    @Test func descriptionsAreDeterministic() throws {
        for frame in CrystalQuarryGolden.frames {
            let first: Data = try CrystalQuarryGolden.description(frame)
            let second: Data = try CrystalQuarryGolden.description(frame)
            #expect(first == second, "\(frame.name) description differs between runs")
            let digest: String = try CrystalQuarryGolden.digest(frame)
            #expect(digest.count == 64)
            #expect(digest == StableHash.sha256Hex(Array(first)))
        }
        let manifest: Data = try CrystalQuarryGolden.manifest()
        let again: Data = try CrystalQuarryGolden.manifest()
        #expect(manifest == again)
    }

    /// Every frame matches the pinned file, which has schema 1, exactly the 17 frame names and equals `manifest()` for
    /// the current code; a missing file is a named failure; the file is written only with
    /// CRYSTAL_QUARRY_WRITE_GOLDEN=1 (the regeneration hook).
    @Test func everyFrameMatchesThePinnedFile() throws {
        let file: URL = GoldenSupport.file
        let before: Data? = FileManager.default.fileExists(atPath: file.path) ? try Data(contentsOf: file) : nil
        if GoldenSupport.writing {
            let written: Bool = try CrystalQuarryGolden.writeIfRequested(to: file)
            #expect(written)
            let manifest: Data = try CrystalQuarryGolden.manifest()
            let onDisk: Data = try Data(contentsOf: file)
            #expect(onDisk == manifest, "the written file is not CrystalQuarryGolden.manifest()")
        }
        guard FileManager.default.fileExists(atPath: file.path) else {
            Issue.record("""
                \(file.path) is missing; review the visuals and run with CRYSTAL_QUARRY_WRITE_GOLDEN=1 \
                swift test --package-path Packages/ExperiencesRound02 --filter CrystalQuarryRegressionGoldenTests
                """)
            return
        }
        let pinned: Data = try Data(contentsOf: file)
        guard let decoded = try? JSONDecoder().decode(CrystalQuarryGolden.Manifest.self, from: pinned) else {
            Issue.record("\(file.path) is unreadable")
            return
        }
        #expect(decoded.schema == 1)
        #expect(decoded.frames.keys.sorted() == GoldenSupport.expectedNames.sorted())
        let nameProblem: String? = try GoldenSupport.nameProblem(pinned)
        #expect(nameProblem == nil, "\(nameProblem ?? "")")
        let current: CrystalQuarryGolden.Manifest = try JSONDecoder().decode(
            CrystalQuarryGolden.Manifest.self, from: try CrystalQuarryGolden.manifest())
        #expect(current == decoded, "golden-frames.json is not manifest() for the current code")
        for frame in CrystalQuarryGolden.frames {
            let result: String? = try CrystalQuarryGolden.compare(frame, pinned: pinned)
            #expect(result == nil, "\(result ?? "")")
            let entry: CrystalQuarryGolden.Entry = try #require(decoded.frames[frame.name],
                                                                "golden-frames.json has no frame \(frame.name)")
            let recomputed: Data = try CrystalQuarryGolden.description(frame)
            let pinnedDescription: Data = try CrystalQuarryGolden.encoder.encode(entry.description)
            #expect(recomputed == pinnedDescription, "\(frame.name) description")
            let digest: String = try CrystalQuarryGolden.digest(frame)
            #expect(entry.digest == digest, "\(frame.name) digest")
        }
        if !GoldenSupport.writing {
            // Without the switch the comparison never rewrites the file.
            let after: Data = try Data(contentsOf: file)
            #expect(after == before, "golden-frames.json changed without CRYSTAL_QUARRY_WRITE_GOLDEN=1")
        }
    }

    /// `writeIfRequested` writes nothing without the switch (absent, empty or not "1") and writes exactly the manifest
    /// with it; exercised on a temporary file, never the pinned one.
    @Test func theFileIsWrittenOnlyWithTheSwitch() throws {
        let directory: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("crystal-quarry-golden-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let target: URL = directory.appendingPathComponent("golden-frames.json", isDirectory: false)
        let refusals: [[String: String]] = [
            [:], ["CRYSTAL_QUARRY_WRITE_GOLDEN": "0"], ["CRYSTAL_QUARRY_WRITE_GOLDEN": ""],
            ["CRYSTAL_QUARRY_WRITE_GOLDEN": "true"], ["EROSION_PAINTER_WRITE_GOLDEN": "1"],
        ]
        for environment in refusals {
            let written: Bool = try CrystalQuarryGolden.writeIfRequested(to: target, environment: environment)
            #expect(!written, "written with \(environment)")
            #expect(!FileManager.default.fileExists(atPath: target.path), "file created with \(environment)")
        }
        let existing: Data = Data("an existing file".utf8)
        try existing.write(to: target)
        let refused: Bool = try CrystalQuarryGolden.writeIfRequested(to: target, environment: [:])
        #expect(!refused)
        let untouched: Data = try Data(contentsOf: target)
        #expect(untouched == existing, "an existing file was touched without the switch")
        let written: Bool = try CrystalQuarryGolden.writeIfRequested(
            to: target, environment: ["CRYSTAL_QUARRY_WRITE_GOLDEN": "1"])
        #expect(written)
        let rewritten: Data = try Data(contentsOf: target)
        let manifest: Data = try CrystalQuarryGolden.manifest()
        #expect(rewritten == manifest)
    }

    /// Each pinned digest is the digest of its pinned description.
    @Test func everyPinnedDigestIsTheDigestOfItsDescription() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let root: [String: Any] = try GoldenSupport.tree(data)
        let pinnedFrames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for frame in CrystalQuarryGolden.frames {
            let entry: [String: Any] = try #require(pinnedFrames[frame.name] as? [String: Any],
                                                    "golden-frames.json has no frame \(frame.name)")
            let description: [String: Any] = try #require(entry["description"] as? [String: Any])
            let pinnedDigest: String = try #require(entry["digest"] as? String)
            let recomputed: String = try GoldenSupport.digest(of: description)
            #expect(pinnedDigest == recomputed, "\(frame.name) digest")
            #expect(pinnedDigest.count == 64)
            #expect(description["name"] as? String == frame.name)
        }
    }

    /// An unreadable file, schema ≠ 1, a missing, renamed, unknown or extra frame and an identity or size change are
    /// named.
    @Test func aMissingUnreadableRenamedOrIncompleteManifestIsNamed() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let first: CrystalQuarryGolden.Frame = try GoldenSupport.frame("level-01-tier-0")

        let garbage: Data = Data("not a manifest".utf8)
        let unreadable: String? = try CrystalQuarryGolden.compare(first, pinned: garbage)
        #expect(unreadable == "golden-frames.json is unreadable")

        let empty: String? = try CrystalQuarryGolden.compare(first, pinned: Data())
        #expect(empty == "golden-frames.json is unreadable")

        let schemas: [Int] = [0, 2]
        for value in schemas {
            var root: [String: Any] = try GoldenSupport.tree(data)
            root["schema"] = value
            let schema: String? = try CrystalQuarryGolden.compare(first, pinned: try GoldenSupport.bytes(root))
            #expect(schema == "golden-frames.json has schema \(value), not 1", "\(schema ?? "nil")")
        }

        var incomplete: [String: Any] = try GoldenSupport.tree(data)
        var frames: [String: Any] = try #require(incomplete["frames"] as? [String: Any])
        frames.removeValue(forKey: "level-41-tier-1")
        incomplete["frames"] = frames
        let shortened: Data = try GoldenSupport.bytes(incomplete)
        let missing: String? = try CrystalQuarryGolden.compare(try GoldenSupport.frame("level-41-tier-1"),
                                                               pinned: shortened)
        #expect(missing == "golden-frames.json has no frame level-41-tier-1")
        let other: String? = try CrystalQuarryGolden.compare(first, pinned: shortened)
        #expect(other == nil, "\(other ?? "")")
        let shortenedProblem: String? = try GoldenSupport.nameProblem(shortened)
        #expect(shortenedProblem == "golden-frames.json has no frame level-41-tier-1")

        // A renamed entry: the frame's own name is gone from the file and an unknown name appears.
        var renamedRoot: [String: Any] = try GoldenSupport.tree(data)
        var renamedFrames: [String: Any] = try #require(renamedRoot["frames"] as? [String: Any])
        let entry: Any = try #require(renamedFrames["failed"])
        renamedFrames.removeValue(forKey: "failed")
        renamedFrames["failed-9"] = entry
        renamedRoot["frames"] = renamedFrames
        let renamedData: Data = try GoldenSupport.bytes(renamedRoot)
        let renamed: String? = try CrystalQuarryGolden.compare(try GoldenSupport.frame("failed"), pinned: renamedData)
        #expect(renamed == "golden-frames.json has no frame failed")
        let renamedProblem: String? = try GoldenSupport.nameProblem(renamedData)
        #expect(renamedProblem == "golden-frames.json has unknown frame failed-9")

        // An unknown extra entry beside the full set is reported by the name check.
        var extraRoot: [String: Any] = try GoldenSupport.tree(data)
        var extraFrames: [String: Any] = try #require(extraRoot["frames"] as? [String: Any])
        extraFrames["level-99-tier-0"] = try #require(extraFrames["hero"] as? [String: Any])
        extraRoot["frames"] = extraFrames
        let extraData: Data = try GoldenSupport.bytes(extraRoot)
        let extraProblem: String? = try GoldenSupport.nameProblem(extraData)
        #expect(extraProblem == "golden-frames.json has unknown frame level-99-tier-0")

        // A description whose name, level or tier differs from its frame (re-digested) is an identity difference.
        let identity: Data = try GoldenSupport.edited(data, frame: "level-81-tier-0") { description in
            description["name"] = "level-81-tier-1"
        }
        let identityResult: String? = try CrystalQuarryGolden.compare(
            try GoldenSupport.frame("level-81-tier-0"), pinned: identity)
        #expect(identityResult?.hasPrefix("level-81-tier-0: identity differs") == true, "\(identityResult ?? "nil")")
        let identityKeys: [String] = ["level", "tier"]
        for key in identityKeys {
            let shiftedIdentity: String? = try CrystalQuarryGolden.compare(
                try GoldenSupport.frame("level-21-tier-0"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-0", key: key, by: 1))
            #expect(shiftedIdentity?.hasPrefix("level-21-tier-0: identity differs") == true,
                    "\(key): \(shiftedIdentity ?? "nil")")
        }

        // A changed frame size is named.
        let sizeKeys: [String] = ["width", "height", "quantum"]
        for key in sizeKeys {
            let size: String? = try CrystalQuarryGolden.compare(
                try GoldenSupport.frame("level-21-tier-2"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-2", key: key, by: 1))
            #expect(size == "level-21-tier-2: size differs", "\(key): \(size ?? "nil")")
        }

        // An unknown frame (not in the golden set) is named.
        let unknown: CrystalQuarryGolden.Frame = CrystalQuarryGolden.Frame(
            name: "level-02-tier-0", level: 2, tier: 0, time: 0, actions: [], commits: false, liftFraction: 0)
        let unknownResult: String? = try CrystalQuarryGolden.compare(unknown, pinned: data)
        #expect(unknownResult == "golden-frames.json has no frame level-02-tier-0")
    }

    /// Every single reference point and a point of every list moved by two quanta fails naming the frame and the
    /// point; one quantum passes; a removed point of a list is named as a different number of points.
    @Test func positionChangesBeyondOneQuantumAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        for single in GoldenSupport.singles {
            let name: String = try GoldenSupport.firstPlacedSingle(data, key: single.key)
            let frame: CrystalQuarryGolden.Frame = try GoldenSupport.frame(name)
            let far: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dx: -2))
            #expect(far?.hasPrefix("\(name): \(single.word) at ") == true, "\(single.key): \(far ?? "nil")")
            let farY: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dy: 2))
            #expect(farY?.hasPrefix("\(name): \(single.word) at ") == true, "\(single.key): \(farY ?? "nil")")
            let near: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dx: 1, dy: -1))
            #expect(near == nil, "\(single.key): \(near ?? "")")
        }

        for list in GoldenSupport.lists {
            let placed: (frame: String, index: Int) = try #require(
                try GoldenSupport.firstPlacedInList(data, key: list.key), "no frame has a \(list.word) position")
            let name: String = placed.frame
            let index: Int = placed.index
            let frame: CrystalQuarryGolden.Frame = try GoldenSupport.frame(name)
            let far: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dx: 2))
            #expect(far?.hasPrefix("\(name): \(list.word) \(index) at ") == true, "\(list.key): \(far ?? "nil")")
            let farY: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dy: -2))
            #expect(farY?.hasPrefix("\(name): \(list.word) \(index) at ") == true, "\(list.key): \(farY ?? "nil")")
            let near: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dx: 1,
                                                             dy: 1))
            #expect(near == nil, "\(list.key): \(near ?? "")")
            let fewer: Data = try GoldenSupport.edited(data, frame: name) { description in
                var points: [Any] = try #require(description[list.key] as? [Any])
                points.removeLast()
                description[list.key] = points
            }
            let fewerResult: String? = try CrystalQuarryGolden.compare(frame, pinned: fewer)
            #expect(fewerResult?.hasPrefix("\(name): ") == true, "\(list.key): \(fewerResult ?? "nil")")
            #expect(fewerResult?.contains("\(list.word) points, pinned") == true,
                    "\(list.key): \(fewerResult ?? "nil")")
        }
    }

    /// A changed colour, count or value (naming it) or material entry fails naming the frame.
    @Test func colourCountValueAndMaterialChangesAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let name: String = "level-41-tier-2"
        let frame: CrystalQuarryGolden.Frame = try GoldenSupport.frame(name)

        for colourName in CrystalQuarryGolden.colourNames {
            let palette: Data = try GoldenSupport.edited(data, frame: name) { description in
                var colours: [String: Any] = try #require(description["palette"] as? [String: Any])
                var colour: [Int] = try #require(colours[colourName] as? [Int])
                try #require(colour.count == 3)
                colour[1] = colour[1] == 255 ? 254 : colour[1] + 1
                colours[colourName] = colour
                description["palette"] = colours
            }
            let paletteResult: String? = try CrystalQuarryGolden.compare(frame, pinned: palette)
            #expect(paletteResult == "\(name): colour \(colourName) differs", "\(paletteResult ?? "nil")")
        }

        for key in GoldenSupport.countKeys {
            let counts: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "counts", field: key, by: 1))
            #expect(counts?.hasPrefix("\(name): count \(key) ") == true, "\(key): \(counts ?? "nil")")
        }
        for key in GoldenSupport.integerValueKeys {
            let values: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "values", field: key, by: 1))
            #expect(values?.hasPrefix("\(name): value \(key) ") == true, "\(key): \(values ?? "nil")")
        }

        // The stage, the lift fraction and every field of the selected plane are named too.
        let stage: String? = try CrystalQuarryGolden.compare(
            frame, pinned: try GoldenSupport.replacedValue(data, frame: name, field: "stage", with: "result"))
        #expect(stage?.hasPrefix("\(name): value stage ") == true, "\(stage ?? "nil")")
        let lift: String? = try CrystalQuarryGolden.compare(
            frame, pinned: try GoldenSupport.replacedValue(data, frame: name, field: "liftFraction", with: 0.5))
        #expect(lift?.hasPrefix("\(name): value liftFraction ") == true, "\(lift ?? "nil")")
        let plane: [String: Any] = try GoldenSupport.pinnedPlane(data, frame: name)
        let direction: String = try #require(plane["direction"] as? String)
        let otherDirection: String = direction == "vertical" ? "horizontal" : "vertical"
        let directionResult: String? = try CrystalQuarryGolden.compare(
            frame, pinned: try GoldenSupport.replacedPlane(data, frame: name, field: "direction", with: otherDirection))
        #expect(directionResult?.hasPrefix("\(name): value selectedPlane.direction ") == true,
                "\(directionResult ?? "nil")")
        let planeKeys: [String] = ["offset", "index"]
        for key in planeKeys {
            let value: Int = try #require(plane[key] as? Int)
            let result: String? = try CrystalQuarryGolden.compare(
                frame, pinned: try GoldenSupport.replacedPlane(data, frame: name, field: key, with: value + 1))
            #expect(result?.hasPrefix("\(name): value selectedPlane.\(key) ") == true, "\(key): \(result ?? "nil")")
        }

        // A material entry with another code or name, an added entry and a removed entry are named.
        let shiftedCode: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            var item: [String: Any] = try #require(list[20] as? [String: Any])
            let code: Int = try #require(item["code"] as? Int)
            item["code"] = code + 1
            list[20] = item
            description["materials"] = list
        }
        let shiftedResult: String? = try CrystalQuarryGolden.compare(frame, pinned: shiftedCode)
        #expect(shiftedResult?.hasPrefix("\(name): material 20 is ") == true, "\(shiftedResult ?? "nil")")
        let renamed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            var item: [String: Any] = try #require(list[29] as? [String: Any])
            item["name"] = "changed"
            list[29] = item
            description["materials"] = list
        }
        let renamedResult: String? = try CrystalQuarryGolden.compare(frame, pinned: renamed)
        #expect(renamedResult?.hasPrefix("\(name): material 29 is ") == true, "\(renamedResult ?? "nil")")
        let added: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            let extra: [String: Any] = ["code": 30, "name": "extra"]
            list.append(extra)
            description["materials"] = list
        }
        let addedResult: String? = try CrystalQuarryGolden.compare(frame, pinned: added)
        #expect(addedResult == "\(name): 30 materials, pinned 31", "\(addedResult ?? "nil")")
        let removed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            list.removeLast()
            description["materials"] = list
        }
        let removedResult: String? = try CrystalQuarryGolden.compare(frame, pinned: removed)
        #expect(removedResult == "\(name): 30 materials, pinned 29", "\(removedResult ?? "nil")")
    }

    /// A hand-edited description that kept its old digest is refused, naming the frame.
    @Test func aHandEditedDescriptionWithItsOldDigestIsRefused() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let edited: Data = try GoldenSupport.edited(data, frame: "hero", redigest: false) { description in
            var counts: [String: Any] = try #require(description["counts"] as? [String: Any])
            counts["actionsBars"] = 99
            description["counts"] = counts
        }
        let message: String? = try CrystalQuarryGolden.compare(try GoldenSupport.frame("hero"), pinned: edited)
        #expect(message == "golden-frames.json entry hero: the digest does not match its description",
                "\(message ?? "nil")")

        let moved: Data = try GoldenSupport.edited(data, frame: "failed", redigest: false) { description in
            if let point = description["gaugeMargin"] as? [Int], point.count == 2 {
                description["gaugeMargin"] = [point[0] + 1, point[1]]
            } else {
                description["gaugeMargin"] = [0, 0]
            }
        }
        let movedMessage: String? = try CrystalQuarryGolden.compare(try GoldenSupport.frame("failed"), pinned: moved)
        #expect(movedMessage == "golden-frames.json entry failed: the digest does not match its description",
                "\(movedMessage ?? "nil")")
    }
}
