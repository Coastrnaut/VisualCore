// ErosionPainterRegressionGoldenTests — feature 528 (R02-G23-08) T-R02G2308-004 (FR-R02G2308-003, 004;
// SC-R02G2308-003; clarification Q3; research R4–R7). The code-only visual baseline of Erosion Painter: the fixed
// golden set of 17 frames (levels 1, 21, 41, 61, 81 at tiers 0, 1, 2, each at time 0 after all of the stored witness's
// arrangement actions — `docs/games/erosion-painter/levels/NNN.witness.json` without its final run — but not the run,
// with the epochs run shown; then the hero frame: the level the hero scenario opens, seed `manifestSeed`, after the
// same actions with the hero epoch shown, tier 0; then the failed frame: level 1 after an immediate run, tier 0) in its
// fixed order with unique names; every level frame and the hero frame is still open, predicts no failure, has its
// actions bars partly spent, every pip filled and the run then wins it; the failed frame shows a failed play with its
// broken marks; every frame's positions, counts and values match the snapshot and the drawing order, its palette
// (26 colours) is the Core's and its material table (29 entries, codes 0 … 28) the material enum's; the tiers of a
// level share every position and count; deterministic descriptions and digests; every frame's recomputed description
// against the pinned file ErosionPainter/golden-frames.json, which holds exactly the 17 frame names under schema 1 and
// equals `manifest()` for the current code; every pinned digest against the digest of its pinned description; and the
// failures the comparison must name, built from the pinned manifest in memory (the pinned file is never written by
// them): the grid centre, the highest top, an outlet, a ridge, the first basin cell, a cloud, the largest streak, the
// ledger margin or the first actions bar moved by two 1/8-pixel quanta fails naming the frame and the point while one
// quantum passes, a removed point of a list is named as a different number of points, a changed palette colour, a
// changed, added or removed material entry, a changed count or value (naming it), a changed identity or size, a
// missing frame, a renamed or unknown frame, an unknown extra entry in the file (checked by name equality, as
// `compare` looks up one frame at a time), a schema other than 1, an unreadable file and a hand-edited description
// that kept its old digest. A position may be null in the schema (a point behind the eye, a level without a basin, a
// frame where no cell streams); the helpers that pick a position to move skip nulls. `writeIfRequested` is exercised on
// a temporary file only: it writes nothing without the switch and exactly the manifest with it.
//
// The pinned file is written only when EROSION_PAINTER_WRITE_GOLDEN=1 is set. Regenerate it after a reviewed visual
// change:
//     EROSION_PAINTER_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 \
//         --filter ErosionPainterRegressionGoldenTests/everyFrameMatchesThePinnedFile
// Test data uses explicit types and plain loops, no nested closure literals (CI type-check rule), and no `try` inside
// `#expect`. Synthetic data only; no wall-clock asserts. Modelled on MyceliumArchitectRegressionGoldenTests
// (feature 518).
import Foundation
import Testing
import VisualCoreMath
@testable import ErosionPainterCore

/// File-private helpers of the golden tests, kept in one namespace so no name collides with other files of the target.
private enum GoldenSupport {
    /// The pinned golden file, found from this file (…/ErosionPainter/CoreTests/ → ../golden-frames.json).
    static let file: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("golden-frames.json", isDirectory: false)

    /// The repository's witness directory, found from this file (five levels up: CoreTests, ErosionPainter, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/erosion-painter/levels", isDirectory: true)

    /// Whether this run may rewrite the pinned file.
    static var writing: Bool {
        ProcessInfo.processInfo.environment[ErosionPainterGolden.writeSwitch] == "1"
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

    /// The 26 described palette colours in declaration order.
    static let colourNames: [String] = [
        "skyLow", "skyHigh", "sunset", "bedrock", "vermilion", "vermilionDeep", "violetShadow", "sediment", "water",
        "pool", "rain", "cloud", "cloudShade", "ridge", "basin", "canyon", "outlet", "gaugePlate", "ground", "reserve",
        "exported", "tick", "actionsLit", "actionsUnlit", "broken", "glow",
    ]

    /// The 29 material names in code order.
    static let materialNames: [String] = [
        "backdrop", "bedrock", "top", "wall", "skirt", "sediment", "basin", "canyonOutline", "canyonGhost", "chevron",
        "ridgeCrest", "guardLine", "water", "fall", "pool", "rain", "outlet", "cloud", "anchor", "weather",
        "gaugePlate", "ground", "reserve", "exported", "tick", "pipFilled", "pipHollow", "actionsLit", "actionsUnlit",
    ]

    /// The count keys of a description, in the comparison's order.
    static let countKeys: [String] = [
        "editable", "edited", "canyonOnTarget", "canyon", "ridgesHeld", "ridges", "basin", "outlets", "fixedClouds",
        "placedClouds", "streaks", "wetPools", "actionsBarsLit", "actionsBars", "pipsFilled", "pips", "broken",
    ]

    /// The value keys of a description, in the comparison's order.
    static let valueKeys: [String] = ["shownEpoch", "epochsRun", "ground", "reserve", "exported", "actionsLeft"]

    /// The single position keys of a description with the words the comparison names them by, in its order.
    static let singles: [(key: String, word: String)] = [
        ("gridCentre", "grid centre"), ("highestTop", "highest top"), ("firstBasin", "first basin cell"),
        ("largestStreak", "largest streak"), ("ledgerMargin", "ledger margin"),
        ("firstActionsBar", "first actions bar"),
    ]

    /// The list position keys of a description with the words the comparison names one of their points by.
    static let lists: [(key: String, word: String)] = [("outlets", "outlet"), ("ridges", "ridge"), ("clouds", "cloud")]

    /// The stored witness of level `number`.
    static func witness(_ number: Int) throws -> ErosionPainterWitness {
        let name: String = String(format: "%03d", number) + ".witness.json"
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(name))
        return try ErosionPainterWitness.decode(data)
    }

    /// The stored witness's arrangement actions of level `number`: its actions, which end with the run, without the
    /// run.
    static func witnessChanges(_ number: Int) throws -> [ErosionPainterAction] {
        let stored: ErosionPainterWitness = try witness(number)
        #expect(stored.actions.last == .run, "witness \(number) does not end with the run")
        var changes: [ErosionPainterAction] = []
        for action in stored.actions where action != .run { changes.append(action) }
        return changes
    }

    /// The pinned file's bytes when it exists, else the current manifest.
    static func pinnedOrCurrent() throws -> Data {
        if FileManager.default.fileExists(atPath: file.path) { return try Data(contentsOf: file) }
        return try ErosionPainterGolden.manifest()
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
        let decoded: ErosionPainterGolden.Description = try JSONDecoder().decode(
            ErosionPainterGolden.Description.self, from: data)
        return try ErosionPainterGolden.hash(decoded)
    }

    /// The problem with the set of frame names in the manifest `data` (a missing or an unknown extra entry), or nil
    /// when it is exactly the golden set.
    static func nameProblem(_ data: Data) throws -> String? {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        var expected: Set<String> = []
        for frame in ErosionPainterGolden.frames { expected.insert(frame.name) }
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

    /// `point` (a JSON position `[x, y]`) moved by `dx`, `dy` quanta.
    static func movedPoint(_ point: Any?, dx: Int, dy: Int) throws -> [Int] {
        let position: [Int] = try #require(point as? [Int])
        try #require(position.count == 2)
        return [position[0] + dx, position[1] + dy]
    }

    /// The manifest `data` with position `index` of the list `key` (`outlets`, `ridges`, `clouds`) of `frame`'s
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
        for golden in ErosionPainterGolden.frames {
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
        for golden in ErosionPainterGolden.frames {
            let entry: [String: Any] = try #require(frames[golden.name] as? [String: Any])
            let description: [String: Any] = try #require(entry["description"] as? [String: Any])
            if description[key] is [Int] { return golden.name }
        }
        Issue.record("no golden frame has a placed \(key)")
        throw CancellationError()
    }

    /// The golden frame named `name`.
    static func frame(_ name: String) throws -> ErosionPainterGolden.Frame {
        for frame in ErosionPainterGolden.frames where frame.name == name { return frame }
        Issue.record("no golden frame \(name)")
        throw CancellationError()
    }

    /// The play `frame` shows: the level's fresh play with the frame's actions applied.
    static func play(_ frame: ErosionPainterGolden.Frame) throws -> ErosionPainterPlay {
        let level: ErosionPainterLevel = try ErosionPainterExperienceCore.level(number: frame.level)
        var play: ErosionPainterPlay = try ErosionPainterExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        return play
    }

    /// The number of elements of `kind` in `snapshot`'s drawing order.
    static func elements(_ kind: ErosionPainterElement.Kind, _ snapshot: ErosionPainterSceneSnapshot) -> Int {
        var count: Int = 0
        for element in ErosionPainterSceneGeometry.paintOrder(snapshot) where element.kind == kind { count += 1 }
        return count
    }

    /// The streak halves of `snapshot`'s drawing order drawn with their own source cell (one per streaming cell).
    static func sourceStreaks(_ snapshot: ErosionPainterSceneSnapshot) -> Int {
        let width: Int = snapshot.level.width
        var count: Int = 0
        for element in ErosionPainterSceneGeometry.paintOrder(snapshot) where element.kind == .streak {
            guard let cell = element.cell else { continue }
            if element.item == cell.row * width + cell.column { count += 1 }
        }
        return count
    }
}

/// The code-only golden frames of Erosion Painter against the pinned file (see the file header).
@Suite struct ErosionPainterRegressionGoldenTests {
    /// The 17 frames, their order, unique names, levels, tiers, time, actions and shown epochs; each level frame
    /// applies all of its stored witness's arrangement actions (never the run) with the epochs run shown; the hero
    /// frame applies the hero level's actions and shows the hero epoch; the failed frame applies the run alone.
    @Test func theGoldenSetIsFixed() throws {
        typealias Core = ErosionPainterExperienceCore
        let frames: [ErosionPainterGolden.Frame] = ErosionPainterGolden.frames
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
        #expect(ErosionPainterGolden.levels == levels)
        #expect(ErosionPainterGolden.width == 1_152)
        #expect(ErosionPainterGolden.height == 768)
        #expect(ErosionPainterGolden.schema == 1)
        #expect(ErosionPainterGolden.quantum == 8)
        #expect(ErosionPainterGolden.time == 0)
        #expect(ErosionPainterGolden.writeSwitch == "EROSION_PAINTER_WRITE_GOLDEN")
        #expect(ErosionPainterGolden.colourNames == GoldenSupport.colourNames)
        try #require(frames.count == 17)
        var index: Int = 0
        for level in levels {
            let changes: [ErosionPainterAction] = try GoldenSupport.witnessChanges(level)
            #expect(!changes.isEmpty, "level \(level) witness has no arrangement action")
            #expect(Core.certifiedActions(level) == changes, "level \(level) certified plan is not the witness's")
            for tier in 0..<3 {
                let frame: ErosionPainterGolden.Frame = frames[index]
                #expect(frame.level == level)
                #expect(frame.tier == tier)
                #expect(frame.time == 0)
                #expect(frame.shownEpoch == nil, "\(frame.name) does not show the epochs run")
                #expect(frame.name == ErosionPainterGolden.name(level: level, tier: tier))
                #expect(frame.actions == changes, "\(frame.name) actions")
                #expect(!frame.actions.contains(.run), "\(frame.name) applies the run")
                index += 1
            }
        }
        let hero: ErosionPainterGolden.Frame = frames[15]
        #expect(hero.name == "hero")
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        #expect(hero.level == heroLevel)
        #expect(hero.tier == 0)
        #expect(hero.time == 0)
        let heroChanges: [ErosionPainterAction] = try GoldenSupport.witnessChanges(heroLevel)
        #expect(hero.actions == heroChanges)
        #expect(!hero.actions.contains(.run), "hero applies the run")
        let heroEpoch: Int = try #require(Core.heroEpoch(heroLevel))
        #expect(hero.shownEpoch == heroEpoch, "hero epoch \(String(describing: hero.shownEpoch))")
        // The hero scenario is the certified actions, then one shown epoch.
        #expect(Core.heroEntries.count == hero.actions.count + 1)
        let failed: ErosionPainterGolden.Frame = frames[16]
        #expect(failed.name == "failed")
        #expect(failed.level == 1 && failed.tier == 0 && failed.time == 0)
        #expect(failed.actions == [.run])
        #expect(failed.shownEpoch == nil)
    }

    /// No action is applied for a level that cannot be generated.
    @Test func aLevelOutsideTheCatalogAppliesNoAction() {
        let outside: [Int] = [0, 101]
        for number in outside {
            #expect(ErosionPainterGolden.openActions(number).isEmpty, "level \(number) applies an action")
        }
    }

    /// Every level frame and the hero frame is still open: stage `playing`, no predicted failure, no preview, no
    /// inspected cell, the authored orbit, the actions bars partly spent, its epoch shown, and the run then wins it;
    /// the failed frame shows a failed play with every action left and at least one broken mark.
    @Test func everyFrameIsOpenAndTheRunWinsItButTheFailedOne() throws {
        for frame in ErosionPainterGolden.frames {
            let play: ErosionPainterPlay = try GoldenSupport.play(frame)
            let snapshot: ErosionPainterSceneSnapshot = try ErosionPainterGolden.snapshot(frame)
            #expect(snapshot.preview == nil, "\(frame.name) previews a change")
            #expect(snapshot.inspected == nil, "\(frame.name) inspects a cell")
            #expect(snapshot.orbit == .authored, "\(frame.name) orbit")
            #expect(snapshot.tool == .raise, "\(frame.name) tool")
            #expect(snapshot.time == 0)
            #expect(snapshot.levelNumber == frame.level)
            let epoch: Int = frame.shownEpoch ?? play.report.epochs.count
            #expect(snapshot.shownEpoch == epoch, "\(frame.name) shown epoch \(snapshot.shownEpoch)")
            #expect(snapshot.epochsRun == play.report.epochs.count, "\(frame.name) epochs run")
            if frame.name == "failed" {
                #expect(play.stage == .failed, "failed frame stage \(play.stage)")
                #expect(snapshot.failure != nil, "failed frame has no failure")
                #expect(snapshot.actionsLeft == snapshot.budget, "failed frame actions left")
                #expect(ErosionPainterGolden.brokenCount(snapshot) > 0, "failed frame draws nothing broken")
                continue
            }
            #expect(play.stage == .playing, "\(frame.name) stage \(play.stage)")
            #expect(snapshot.stage == .playing, "\(frame.name) snapshot stage \(snapshot.stage)")
            #expect(snapshot.failure == nil, "\(frame.name) predicts a failure")
            #expect(!snapshot.isWon, "\(frame.name) is won")
            #expect(snapshot.actionsLeft == snapshot.budget - frame.actions.count, "\(frame.name) actions left")
            #expect(snapshot.actionsLeft < snapshot.budget, "\(frame.name) no spent actions bar")
            var finished: ErosionPainterPlay = play
            try finished.apply(.run, expecting: finished.fingerprint)
            #expect(finished.stage == .won, "\(frame.name) the run does not win (\(finished.stage))")
        }
    }

    /// Every frame's description has the frame's identity and size, every reference point the geometry gives at the
    /// place it gives it, one position per outlet, ridge and drawn cloud, a first basin cell exactly when the level has
    /// a basin, a largest streak exactly when a cell streams, a first actions bar exactly when the budget is positive,
    /// counts and values that match the snapshot and the drawing order, the Core's palette and the material enum's
    /// table.
    @Test func everyFrameDescribesItsSnapshot() throws {
        typealias G = ErosionPainterSceneGeometry
        for frame in ErosionPainterGolden.frames {
            let snapshot: ErosionPainterSceneSnapshot = try ErosionPainterGolden.snapshot(frame)
            let description: ErosionPainterGolden.Description = try ErosionPainterGolden.describe(frame)
            let level: ErosionPainterLevel = snapshot.level
            let camera: ErosionPainterCamera = G.camera(aspect: 1_152.0 / 768.0)
            #expect(description.name == frame.name)
            #expect(description.level == frame.level)
            #expect(description.tier == frame.tier)
            #expect(description.width == 1_152 && description.height == 768 && description.quantum == 8)
            #expect(description.gridCentre != nil, "\(frame.name) grid centre behind the eye")
            #expect(description.highestTop != nil, "\(frame.name) highest top behind the eye")
            #expect(description.ledgerMargin != nil, "\(frame.name) ledger margin behind the eye")
            #expect(description.gridCentre == ErosionPainterGolden.position(G.gridCentre, camera: camera),
                    "\(frame.name) grid centre")
            #expect(description.ledgerMargin == ErosionPainterGolden.position(G.ledgerMargin, camera: camera),
                    "\(frame.name) ledger margin")
            #expect(description.outlets.count == level.outlets.count, "\(frame.name) outlet points")
            for (index, point) in description.outlets.enumerated() {
                let expected: [Int]? = ErosionPainterGolden.position(G.outletCentre(index, snapshot), camera: camera)
                #expect(point != nil && point == expected, "\(frame.name) outlet \(index)")
            }
            #expect(description.ridges.count == level.ridges.count, "\(frame.name) ridge points")
            for point in description.ridges { #expect(point != nil, "\(frame.name) ridge behind the eye") }
            #expect((description.firstBasin == nil) == level.basin.isEmpty, "\(frame.name) first basin cell")
            let counts: ErosionPainterGolden.Counts = description.counts
            #expect(description.clouds.count == counts.fixedClouds + counts.placedClouds, "\(frame.name) clouds")
            #expect(description.clouds.count == GoldenSupport.elements(.cloud, snapshot), "\(frame.name) drawn clouds")
            for point in description.clouds { #expect(point != nil, "\(frame.name) cloud behind the eye") }
            #expect((description.largestStreak == nil) == (counts.streaks == 0), "\(frame.name) largest streak")
            #expect((description.firstActionsBar == nil) == (snapshot.budget <= 0), "\(frame.name) first actions bar")
            if let bar = description.firstActionsBar {
                let expected: [Int]? = ErosionPainterGolden.position(G.actionsBar(0, snapshot), camera: camera)
                #expect(bar == expected, "\(frame.name) first actions bar position")
            }
            // The ledger margin (y −1.12) lies above the first actions bar's centre (y −1.34) on the screen.
            if let margin = description.ledgerMargin, let bar = description.firstActionsBar {
                #expect(margin[1] < bar[1], "\(frame.name) ledger margin against the bar")
            }
            #expect(counts.editable == level.editable.count, "\(frame.name) editable")
            #expect(counts.edited == snapshot.arrangement.edits.count, "\(frame.name) edited")
            var onTarget: Int = 0
            for index in level.canyon.indices where snapshot.isOnTarget(index) { onTarget += 1 }
            #expect(counts.canyonOnTarget == onTarget, "\(frame.name) canyon on target")
            #expect(counts.canyon == level.canyon.count, "\(frame.name) canyon")
            var held: Int = 0
            for index in level.ridges.indices where snapshot.isHeld(index) { held += 1 }
            #expect(counts.ridgesHeld == held, "\(frame.name) ridges held")
            #expect(counts.ridges == level.ridges.count, "\(frame.name) ridges")
            #expect(counts.basin == level.basin.count, "\(frame.name) basin")
            #expect(counts.outlets == level.outlets.count, "\(frame.name) outlets")
            #expect(counts.fixedClouds == Set(level.fixedRain).count, "\(frame.name) fixed clouds")
            #expect(counts.placedClouds == snapshot.arrangement.clouds.count, "\(frame.name) placed clouds")
            #expect(counts.streaks == GoldenSupport.sourceStreaks(snapshot), "\(frame.name) streaks")
            #expect(counts.actionsBarsLit == G.litActions(snapshot), "\(frame.name) lit actions bars")
            #expect(counts.actionsBarsLit == snapshot.actionsLeft, "\(frame.name) lit actions against actions left")
            #expect(counts.actionsBars == max(snapshot.budget, 0), "\(frame.name) actions bars")
            #expect(counts.actionsBars == GoldenSupport.elements(.actionsBar, snapshot), "\(frame.name) drawn bars")
            #expect(counts.pips == level.canyon.count + level.ridges.count + 1, "\(frame.name) pips")
            #expect(counts.pips == GoldenSupport.elements(.pip, snapshot), "\(frame.name) drawn pips")
            let pools: Int = GoldenSupport.elements(.pool, snapshot)
            if frame.name == "failed" {
                #expect(counts.broken > 0, "failed frame draws nothing broken")
                #expect(counts.wetPools <= pools, "failed frame wet pools")
            } else {
                #expect(counts.broken == 0, "\(frame.name) an open level draws nothing broken")
                #expect(counts.wetPools == pools, "\(frame.name) wet pools")
                #expect(counts.canyonOnTarget == counts.canyon, "\(frame.name) a canyon cell is off target")
                #expect(counts.ridgesHeld == counts.ridges, "\(frame.name) a ridge is worn")
                #expect(counts.pipsFilled == counts.pips, "\(frame.name) a pip stays hollow")
                #expect(counts.streaks > 0, "\(frame.name) no cell streams")
            }
            let values: ErosionPainterGolden.Values = description.values
            #expect(values.shownEpoch == snapshot.shownEpoch, "\(frame.name) shown epoch")
            #expect(values.epochsRun == snapshot.epochsRun, "\(frame.name) epochs run")
            #expect(values.ground == snapshot.shownLedger.ground, "\(frame.name) ground")
            #expect(values.reserve == snapshot.shownLedger.reserve, "\(frame.name) reserve")
            #expect(values.exported == snapshot.shownLedger.exported, "\(frame.name) exported")
            #expect(values.actionsLeft == snapshot.actionsLeft, "\(frame.name) actions left")
            #expect(description.palette.count == 26)
            for name in ErosionPainterGolden.colourNames {
                let expected: [Int] = ErosionPainterGolden.colour(ErosionPainterGolden.paletteColour(name))
                #expect(description.palette[name] == expected, "\(frame.name) colour \(name)")
            }
            #expect(description.materials.count == 29, "\(frame.name) materials")
            for (index, entry) in description.materials.enumerated() {
                #expect(entry.code == index, "\(frame.name) material \(index) code")
                if index < GoldenSupport.materialNames.count {
                    #expect(entry.name == GoldenSupport.materialNames[index], "\(frame.name) material \(index) name")
                }
            }
        }
        // The palette's hex values are the 8-bit colours described.
        for entry in ErosionPainterPalette.all {
            let described: [Int] = ErosionPainterGolden.colour(entry.colour)
            let hex: String = String(format: "#%02X%02X%02X", described[0], described[1], described[2])
            #expect(hex == entry.hex, "colour \(entry.name) \(hex)")
        }
    }

    /// The tiers of one level share every position, count, value, colour and material; only their identity differs.
    @Test func tiersShareEveryPositionAndCount() throws {
        for level in ErosionPainterGolden.levels {
            var described: [ErosionPainterGolden.Description] = []
            for tier in 0..<3 {
                let name: String = ErosionPainterGolden.name(level: level, tier: tier)
                described.append(try ErosionPainterGolden.describe(try GoldenSupport.frame(name)))
            }
            try #require(described.count == 3)
            for tier in 1..<3 {
                let a: ErosionPainterGolden.Description = described[0]
                let b: ErosionPainterGolden.Description = described[tier]
                #expect(a.gridCentre == b.gridCentre && a.highestTop == b.highestTop && a.outlets == b.outlets
                        && a.ridges == b.ridges && a.firstBasin == b.firstBasin && a.clouds == b.clouds,
                        "level \(level) tier \(tier) board positions")
                #expect(a.largestStreak == b.largestStreak && a.ledgerMargin == b.ledgerMargin
                        && a.firstActionsBar == b.firstActionsBar, "level \(level) tier \(tier) panel positions")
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
        for frame in ErosionPainterGolden.frames {
            let first: Data = try ErosionPainterGolden.description(frame)
            let second: Data = try ErosionPainterGolden.description(frame)
            #expect(first == second, "\(frame.name) description differs between runs")
            let digest: String = try ErosionPainterGolden.digest(frame)
            #expect(digest.count == 64)
            #expect(digest == StableHash.sha256Hex(Array(first)))
        }
        let manifest: Data = try ErosionPainterGolden.manifest()
        let again: Data = try ErosionPainterGolden.manifest()
        #expect(manifest == again)
    }

    /// Every frame matches the pinned file, which has schema 1, exactly the 17 frame names and equals `manifest()` for
    /// the current code; the file is written only with EROSION_PAINTER_WRITE_GOLDEN=1 (the regeneration hook).
    @Test func everyFrameMatchesThePinnedFile() throws {
        let file: URL = GoldenSupport.file
        let before: Data? = FileManager.default.fileExists(atPath: file.path) ? try Data(contentsOf: file) : nil
        if GoldenSupport.writing {
            let written: Bool = try ErosionPainterGolden.writeIfRequested(to: file)
            #expect(written)
            let manifest: Data = try ErosionPainterGolden.manifest()
            let onDisk: Data = try Data(contentsOf: file)
            #expect(onDisk == manifest, "the written file is not ErosionPainterGolden.manifest()")
        }
        guard FileManager.default.fileExists(atPath: file.path) else {
            Issue.record("""
                \(file.path) is missing; review the visuals and run with EROSION_PAINTER_WRITE_GOLDEN=1 \
                swift test --package-path Packages/ExperiencesRound02 --filter ErosionPainterRegressionGoldenTests
                """)
            return
        }
        let pinned: Data = try Data(contentsOf: file)
        let decoded: ErosionPainterGolden.Manifest = try JSONDecoder().decode(
            ErosionPainterGolden.Manifest.self, from: pinned)
        #expect(decoded.schema == 1)
        #expect(decoded.frames.keys.sorted() == GoldenSupport.expectedNames.sorted())
        let nameProblem: String? = try GoldenSupport.nameProblem(pinned)
        #expect(nameProblem == nil, "\(nameProblem ?? "")")
        let current: ErosionPainterGolden.Manifest = try JSONDecoder().decode(
            ErosionPainterGolden.Manifest.self, from: try ErosionPainterGolden.manifest())
        #expect(current == decoded, "golden-frames.json is not manifest() for the current code")
        for frame in ErosionPainterGolden.frames {
            let result: String? = try ErosionPainterGolden.compare(frame, pinned: pinned)
            #expect(result == nil, "\(result ?? "")")
            let entry: ErosionPainterGolden.Entry = try #require(decoded.frames[frame.name])
            let recomputed: Data = try ErosionPainterGolden.description(frame)
            let pinnedDescription: Data = try ErosionPainterGolden.encoder.encode(entry.description)
            #expect(recomputed == pinnedDescription, "\(frame.name) description")
            let digest: String = try ErosionPainterGolden.digest(frame)
            #expect(entry.digest == digest, "\(frame.name) digest")
        }
        if !GoldenSupport.writing {
            // Without the switch the comparison never rewrites the file.
            let after: Data = try Data(contentsOf: file)
            #expect(after == before, "golden-frames.json changed without EROSION_PAINTER_WRITE_GOLDEN=1")
        }
    }

    /// `writeIfRequested` writes nothing without the switch (absent, empty or not "1") and writes exactly the manifest
    /// with it; exercised on a temporary file, never the pinned one.
    @Test func theFileIsWrittenOnlyWithTheSwitch() throws {
        let directory: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("erosion-painter-golden-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let target: URL = directory.appendingPathComponent("golden-frames.json", isDirectory: false)
        let refusals: [[String: String]] = [
            [:], ["EROSION_PAINTER_WRITE_GOLDEN": "0"], ["EROSION_PAINTER_WRITE_GOLDEN": ""],
            ["EROSION_PAINTER_WRITE_GOLDEN": "true"], ["MYCELIUM_ARCHITECT_WRITE_GOLDEN": "1"],
        ]
        for environment in refusals {
            let written: Bool = try ErosionPainterGolden.writeIfRequested(to: target, environment: environment)
            #expect(!written, "written with \(environment)")
            #expect(!FileManager.default.fileExists(atPath: target.path), "file created with \(environment)")
        }
        let existing: Data = Data("an existing file".utf8)
        try existing.write(to: target)
        let refused: Bool = try ErosionPainterGolden.writeIfRequested(to: target, environment: [:])
        #expect(!refused)
        let untouched: Data = try Data(contentsOf: target)
        #expect(untouched == existing, "an existing file was touched without the switch")
        let written: Bool = try ErosionPainterGolden.writeIfRequested(
            to: target, environment: ["EROSION_PAINTER_WRITE_GOLDEN": "1"])
        #expect(written)
        let rewritten: Data = try Data(contentsOf: target)
        let manifest: Data = try ErosionPainterGolden.manifest()
        #expect(rewritten == manifest)
    }

    /// Each pinned digest is the digest of its pinned description.
    @Test func everyPinnedDigestIsTheDigestOfItsDescription() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let root: [String: Any] = try GoldenSupport.tree(data)
        let pinnedFrames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for frame in ErosionPainterGolden.frames {
            let entry: [String: Any] = try #require(pinnedFrames[frame.name] as? [String: Any])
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
        let first: ErosionPainterGolden.Frame = try GoldenSupport.frame("level-01-tier-0")

        let garbage: Data = Data("not a manifest".utf8)
        let unreadable: String? = try ErosionPainterGolden.compare(first, pinned: garbage)
        #expect(unreadable == "golden-frames.json is unreadable")

        let empty: String? = try ErosionPainterGolden.compare(first, pinned: Data())
        #expect(empty == "golden-frames.json is unreadable")

        let schemas: [Int] = [0, 2]
        for value in schemas {
            var root: [String: Any] = try GoldenSupport.tree(data)
            root["schema"] = value
            let schema: String? = try ErosionPainterGolden.compare(first, pinned: try GoldenSupport.bytes(root))
            #expect(schema == "golden-frames.json has schema \(value), not 1", "\(schema ?? "nil")")
        }

        var incomplete: [String: Any] = try GoldenSupport.tree(data)
        var frames: [String: Any] = try #require(incomplete["frames"] as? [String: Any])
        frames.removeValue(forKey: "level-41-tier-1")
        incomplete["frames"] = frames
        let shortened: Data = try GoldenSupport.bytes(incomplete)
        let missing: String? = try ErosionPainterGolden.compare(try GoldenSupport.frame("level-41-tier-1"),
                                                                pinned: shortened)
        #expect(missing == "golden-frames.json has no frame level-41-tier-1")
        let other: String? = try ErosionPainterGolden.compare(first, pinned: shortened)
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
        let renamed: String? = try ErosionPainterGolden.compare(try GoldenSupport.frame("failed"), pinned: renamedData)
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
        let identityResult: String? = try ErosionPainterGolden.compare(
            try GoldenSupport.frame("level-81-tier-0"), pinned: identity)
        #expect(identityResult?.hasPrefix("level-81-tier-0: identity differs") == true, "\(identityResult ?? "nil")")
        let identityKeys: [String] = ["level", "tier"]
        for key in identityKeys {
            let shiftedIdentity: String? = try ErosionPainterGolden.compare(
                try GoldenSupport.frame("level-21-tier-0"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-0", key: key, by: 1))
            #expect(shiftedIdentity?.hasPrefix("level-21-tier-0: identity differs") == true,
                    "\(key): \(shiftedIdentity ?? "nil")")
        }

        // A changed frame size is named.
        let sizeKeys: [String] = ["width", "height", "quantum"]
        for key in sizeKeys {
            let size: String? = try ErosionPainterGolden.compare(
                try GoldenSupport.frame("level-21-tier-2"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-2", key: key, by: 1))
            #expect(size == "level-21-tier-2: size differs", "\(key): \(size ?? "nil")")
        }

        // An unknown frame (not in the golden set) is named.
        let unknown: ErosionPainterGolden.Frame = ErosionPainterGolden.Frame(
            name: "level-02-tier-0", level: 2, tier: 0, time: 0, actions: [], shownEpoch: nil)
        let unknownResult: String? = try ErosionPainterGolden.compare(unknown, pinned: data)
        #expect(unknownResult == "golden-frames.json has no frame level-02-tier-0")
    }

    /// Every single reference point and a point of every list moved by two quanta fails naming the frame and the
    /// point; one quantum passes; a removed point of a list is named as a different number of points.
    @Test func positionChangesBeyondOneQuantumAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        for single in GoldenSupport.singles {
            let name: String = try GoldenSupport.firstPlacedSingle(data, key: single.key)
            let frame: ErosionPainterGolden.Frame = try GoldenSupport.frame(name)
            let far: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dx: -2))
            #expect(far?.hasPrefix("\(name): \(single.word) at ") == true, "\(single.key): \(far ?? "nil")")
            let farY: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dy: 2))
            #expect(farY?.hasPrefix("\(name): \(single.word) at ") == true, "\(single.key): \(farY ?? "nil")")
            let near: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dx: 1, dy: -1))
            #expect(near == nil, "\(single.key): \(near ?? "")")
        }

        for list in GoldenSupport.lists {
            let placed: (frame: String, index: Int) = try #require(
                try GoldenSupport.firstPlacedInList(data, key: list.key), "no frame has a \(list.word) position")
            let name: String = placed.frame
            let index: Int = placed.index
            let frame: ErosionPainterGolden.Frame = try GoldenSupport.frame(name)
            let far: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dx: 2))
            #expect(far?.hasPrefix("\(name): \(list.word) \(index) at ") == true, "\(list.key): \(far ?? "nil")")
            let farY: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dy: -2))
            #expect(farY?.hasPrefix("\(name): \(list.word) \(index) at ") == true, "\(list.key): \(farY ?? "nil")")
            let near: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dx: 1,
                                                             dy: 1))
            #expect(near == nil, "\(list.key): \(near ?? "")")
            let fewer: Data = try GoldenSupport.edited(data, frame: name) { description in
                var points: [Any] = try #require(description[list.key] as? [Any])
                points.removeLast()
                description[list.key] = points
            }
            let fewerResult: String? = try ErosionPainterGolden.compare(frame, pinned: fewer)
            #expect(fewerResult?.hasPrefix("\(name): ") == true, "\(list.key): \(fewerResult ?? "nil")")
            #expect(fewerResult?.contains("\(list.word) points, pinned") == true,
                    "\(list.key): \(fewerResult ?? "nil")")
        }
    }

    /// A changed colour, count or value (naming it) or material entry fails naming the frame.
    @Test func colourCountValueAndMaterialChangesAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let name: String = "level-41-tier-2"
        let frame: ErosionPainterGolden.Frame = try GoldenSupport.frame(name)

        for colourName in ErosionPainterGolden.colourNames {
            let palette: Data = try GoldenSupport.edited(data, frame: name) { description in
                var colours: [String: Any] = try #require(description["palette"] as? [String: Any])
                var colour: [Int] = try #require(colours[colourName] as? [Int])
                try #require(colour.count == 3)
                colour[1] = colour[1] == 255 ? 254 : colour[1] + 1
                colours[colourName] = colour
                description["palette"] = colours
            }
            let paletteResult: String? = try ErosionPainterGolden.compare(frame, pinned: palette)
            #expect(paletteResult == "\(name): colour \(colourName) differs", "\(paletteResult ?? "nil")")
        }

        for key in GoldenSupport.countKeys {
            let counts: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "counts", field: key, by: 1))
            #expect(counts?.hasPrefix("\(name): count \(key) ") == true, "\(key): \(counts ?? "nil")")
        }
        for key in GoldenSupport.valueKeys {
            let values: String? = try ErosionPainterGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "values", field: key, by: 1))
            #expect(values?.hasPrefix("\(name): value \(key) ") == true, "\(key): \(values ?? "nil")")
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
        let shiftedResult: String? = try ErosionPainterGolden.compare(frame, pinned: shiftedCode)
        #expect(shiftedResult?.hasPrefix("\(name): material 20 is ") == true, "\(shiftedResult ?? "nil")")
        let renamed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            var item: [String: Any] = try #require(list[28] as? [String: Any])
            item["name"] = "changed"
            list[28] = item
            description["materials"] = list
        }
        let renamedResult: String? = try ErosionPainterGolden.compare(frame, pinned: renamed)
        #expect(renamedResult?.hasPrefix("\(name): material 28 is ") == true, "\(renamedResult ?? "nil")")
        let added: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            let extra: [String: Any] = ["code": 29, "name": "extra"]
            list.append(extra)
            description["materials"] = list
        }
        let addedResult: String? = try ErosionPainterGolden.compare(frame, pinned: added)
        #expect(addedResult == "\(name): 29 materials, pinned 30", "\(addedResult ?? "nil")")
        let removed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            list.removeLast()
            description["materials"] = list
        }
        let removedResult: String? = try ErosionPainterGolden.compare(frame, pinned: removed)
        #expect(removedResult == "\(name): 29 materials, pinned 28", "\(removedResult ?? "nil")")
    }

    /// A hand-edited description that kept its old digest is refused, naming the frame.
    @Test func aHandEditedDescriptionWithItsOldDigestIsRefused() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let edited: Data = try GoldenSupport.edited(data, frame: "hero", redigest: false) { description in
            var counts: [String: Any] = try #require(description["counts"] as? [String: Any])
            counts["actionsBars"] = 99
            description["counts"] = counts
        }
        let message: String? = try ErosionPainterGolden.compare(try GoldenSupport.frame("hero"), pinned: edited)
        #expect(message == "golden-frames.json entry hero: the digest does not match its description",
                "\(message ?? "nil")")

        let moved: Data = try GoldenSupport.edited(data, frame: "failed", redigest: false) { description in
            if let point = description["gridCentre"] as? [Int], point.count == 2 {
                description["gridCentre"] = [point[0] + 1, point[1]]
            } else {
                description["gridCentre"] = [0, 0]
            }
        }
        let movedMessage: String? = try ErosionPainterGolden.compare(try GoldenSupport.frame("failed"), pinned: moved)
        #expect(movedMessage == "golden-frames.json entry failed: the digest does not match its description",
                "\(movedMessage ?? "nil")")
    }
}
