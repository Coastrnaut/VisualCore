// StarlightSurveyorsRegressionGoldenTests — feature 548 (R02-G25-08) T-R02G2508-004 (FR-R02G2508-003, 004, 006;
// SC-R02G2508-003; clarification Q3; research R7–R9, R13, R14). The code-only visual baseline of Starlight Surveyors:
// the fixed golden set of 17 frames (levels 1, 21, 41, 61, 81 at tiers 0, 1, 2, each at time 0 and crystal fraction 0
// after the stored witness's actions less the final lock and the commit —
// `docs/games/starlight-surveyors/levels/NNN.witness.json`, which ends with `lock`, `commit` — so the level is still
// playing with every earlier checkpoint locked; then the hero frame: the level the hero scenario opens, seed
// `manifestSeed`, after the whole witness plan and the commit, won, tier 0, crystal fraction 1; then the failed frame:
// level 1 after an immediate commit, failing `unfinished`, tier 0, crystal fraction 0) in its fixed order with unique
// names; every level frame is playing, describes no failure (null while playing), has one checkpoint left to lock and
// the final lock and the commit then win it; the hero frame is won with crystal fraction 1,000,000 and the failed frame
// describes `unfinished` with broken > 0; every frame's positions, counts and values match the snapshot, the geometry
// and the drawing order, its palette is the Core's (26 colours today) and its material table the material enum's (32
// entries today, codes 0 … 31); the tiers of a level share everything but their identity; deterministic descriptions
// and digests (computed twice, equal); every frame's recomputed description against the pinned file
// StarlightSurveyors/golden-frames.json WHEN it exists (schema 1, exactly the 17 frame names, equal to `manifest()`
// for the current code, any difference a failure with the compare message), else against `manifest()` itself (research
// R14: the lead pins the file once R02-G25-07 is recorded); every pinned digest against the digest of its pinned
// description; and the failures the comparison must name, built from the pinned manifest (or, before the file exists,
// the current manifest) in memory, the pinned file never written by them: a point of every position list and both
// single positions moved by two 1/8-pixel quanta fails naming the frame and the point while one quantum passes, a
// removed point of a list is named as a different number of points, a changed palette colour, a changed, added or
// removed material entry, a changed count (every element kind and every pair and checkpoint count) or value (naming
// it), a changed identity or size, a missing frame, a renamed or unknown frame, an unknown extra entry (checked by name
// equality, as `compare` looks up one frame at a time), a schema other than 1, an unreadable file and a hand-edited
// description that kept its old digest. A position may be null in the schema (a point behind the eye, no budget); the
// helpers that pick a position to move skip nulls. `writeIfRequested` is exercised on a temporary file only: it writes
// nothing without the switch and exactly the manifest with it.
//
// The pinned file is written only when STARLIGHT_SURVEYORS_WRITE_GOLDEN=1 is set (once R02-G25-05 … 07 are recorded,
// research R14). Regenerate it after a reviewed visual change:
//     STARLIGHT_SURVEYORS_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 \
//         --filter StarlightSurveyorsRegressionGoldenTests/everyFrameMatchesThePinnedFile
// Test data uses explicit types and plain loops, no nested closure literals (CI type-check rule), and no `try` inside
// `#expect`. Synthetic data only; no wall-clock asserts. Modelled on CrystalQuarryRegressionGoldenTests (feature 538).
import Foundation
import Testing
import VisualCoreMath
@testable import StarlightSurveyorsCore

/// File-private helpers of the golden tests, kept in one namespace so no name collides with other files of the target.
private enum GoldenSupport {
    /// The pinned golden file, found from this file (…/StarlightSurveyors/CoreTests/ → ../golden-frames.json).
    static let file: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("golden-frames.json", isDirectory: false)

    /// The repository's witness directory, found from this file (five levels up: CoreTests, StarlightSurveyors, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

    /// Whether this run may rewrite the pinned file.
    static var writing: Bool {
        ProcessInfo.processInfo.environment[StarlightSurveyorsGolden.writeSwitch] == "1"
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

    /// The 26 described palette colours in declaration order (clarification Q2's order; "today" counts, research R14).
    static let colourNames: [String] = [
        "inkLow", "inkHigh", "stardust", "gold", "goldDeep", "goldHighlight", "plate", "plateRim", "lensRing",
        "lensHeld", "pearl", "pearlRay", "brightStar", "brightHalo", "plainStar", "constellation", "ghost",
        "gaugePlate", "tick", "pip", "zoomLit", "zoomUnlit", "actionsLit", "actionsUnlit", "broken", "glow",
    ]

    /// The 32 material names in code order.
    static let materialNames: [String] = [
        "backdrop", "stardust", "anchor", "ring", "tooth", "tick", "pivot", "bezel", "plate", "plateRim", "lensRing",
        "lensHeld", "constellation", "constellationWon", "ghost", "plainStar", "brightStar", "brightHalo",
        "glareCross", "rayTube", "designatedStar", "edgeMarker", "trayMarker", "gapLine", "gaugePlate", "zoomLit",
        "zoomUnlit", "pipFilled", "pipHollow", "actionsLit", "actionsUnlit", "sparkle",
    ]

    /// The 28 element kind names of `paintOrder`, in raw-value order.
    static let elementNames: [String] = [
        "backdrop", "ringOuter", "ringMiddle", "ringInner", "tooth", "tick", "pivot", "bezel", "plate", "lens",
        "constellation", "rayTube", "gapLine", "gaugePlate", "zoomDial", "pip", "actionsBar", "stardust", "anchor",
        "ghost", "plainStar", "brightStar", "glareCross", "designatedStar", "edgeMarker", "trayMarker", "sparkle",
        "glow",
    ]

    /// The plain count keys of a description (beside the `elements` object), in the comparison's order.
    static let countKeys: [String] = [
        "drawnPairs", "ghostPairs", "heldLenses", "lockedCheckpoints", "checkpoints", "broken",
    ]

    /// The integer value keys of a description (the stage, the failure and the pose are edited apart).
    static let integerValueKeys: [String] = ["crystalFraction", "actionsLeft", "budget"]

    /// The pose keys of a description's values.
    static let poseKeys: [String] = ["x", "y", "z", "zoom"]

    /// The single position keys of a description's positions with the words the comparison names them by.
    static let singles: [(key: String, word: String)] = [
        ("actionsBar", "actions bar"), ("gaugeMargin", "gauge margin"),
    ]

    /// The list position keys of a description's positions with the words the comparison names one of their points by.
    static let lists: [(key: String, word: String)] = [
        ("designatedStars", "designated star"), ("brightStars", "bright star"), ("plainStars", "plain star"),
        ("lensPoints", "lens point"), ("bezelPoints", "bezel point"), ("plateCorners", "plate corner"),
        ("pips", "pip"),
    ]

    /// The stored witness of level `number`.
    static func witness(_ number: Int) throws -> StarlightSurveyorsWitness {
        let name: String = String(format: "%03d", number) + ".witness.json"
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(name))
        return try StarlightSurveyorsWitness.decode(data)
    }

    /// The stored witness's plan of level `number`: its actions, which end with the commit, without the commit.
    static func witnessPlan(_ number: Int) throws -> [StarlightSurveyorsAction] {
        let stored: StarlightSurveyorsWitness = try witness(number)
        #expect(stored.actions.last == .commit, "witness \(number) does not end with the commit")
        var plan: [StarlightSurveyorsAction] = []
        for action in stored.actions where action != .commit { plan.append(action) }
        return plan
    }

    /// The actions of `actions` that spend one action of the budget (turns and zooms).
    static func spending(_ actions: [StarlightSurveyorsAction]) -> Int {
        var count: Int = 0
        for action in actions {
            switch action {
            case .turn, .zoom: count += 1
            default: break
            }
        }
        return count
    }

    /// The locks of `actions`.
    static func locking(_ actions: [StarlightSurveyorsAction]) -> Int {
        var count: Int = 0
        for action in actions where action == .lock { count += 1 }
        return count
    }

    /// The pinned file's bytes when it exists, else the current manifest.
    static func pinnedOrCurrent() throws -> Data {
        if FileManager.default.fileExists(atPath: file.path) { return try Data(contentsOf: file) }
        return try StarlightSurveyorsGolden.manifest()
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
        let decoded: StarlightSurveyorsGolden.Description = try JSONDecoder().decode(
            StarlightSurveyorsGolden.Description.self, from: data)
        return try StarlightSurveyorsGolden.hash(decoded)
    }

    /// The problem with the set of frame names in the manifest `data` (a missing or an unknown extra entry), or nil
    /// when it is exactly the golden set.
    static func nameProblem(_ data: Data) throws -> String? {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        var expected: Set<String> = []
        for frame in StarlightSurveyorsGolden.frames { expected.insert(frame.name) }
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

    /// The manifest `data` with the element count `kind` of `frame`'s counts shifted by `delta`.
    static func shiftedElement(_ data: Data, frame: String, kind: String, by delta: Int) throws -> Data {
        try edited(data, frame: frame) { description in
            var counts: [String: Any] = try #require(description["counts"] as? [String: Any])
            var elements: [String: Any] = try #require(counts["elements"] as? [String: Any])
            let value: Int = try #require(elements[kind] as? Int)
            elements[kind] = value + delta
            counts["elements"] = elements
            description["counts"] = counts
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

    /// The manifest `data` with the pose field `field` of `frame`'s values shifted by `delta`.
    static func shiftedPose(_ data: Data, frame: String, field: String, by delta: Int) throws -> Data {
        try edited(data, frame: frame) { description in
            var values: [String: Any] = try #require(description["values"] as? [String: Any])
            var pose: [String: Any] = try #require(values["pose"] as? [String: Any])
            let value: Int = try #require(pose[field] as? Int)
            pose[field] = value + delta
            values["pose"] = pose
            description["values"] = values
        }
    }

    /// `point` (a JSON position `[x, y]`) moved by `dx`, `dy` quanta.
    static func movedPoint(_ point: Any?, dx: Int, dy: Int) throws -> [Int] {
        let position: [Int] = try #require(point as? [Int])
        try #require(position.count == 2)
        return [position[0] + dx, position[1] + dy]
    }

    /// The manifest `data` with position `index` of the list `key` of `frame`'s positions moved by `dx`, `dy` quanta.
    static func movedInList(_ data: Data, frame: String, key: String, index: Int, dx: Int = 0,
                            dy: Int = 0) throws -> Data {
        try edited(data, frame: frame) { description in
            var positions: [String: Any] = try #require(description["positions"] as? [String: Any])
            var points: [Any] = try #require(positions[key] as? [Any])
            points[index] = try movedPoint(points[index], dx: dx, dy: dy)
            positions[key] = points
            description["positions"] = positions
        }
    }

    /// The manifest `data` with the single position `key` of `frame`'s positions moved by `dx`, `dy` quanta.
    static func movedSingle(_ data: Data, frame: String, key: String, dx: Int = 0, dy: Int = 0) throws -> Data {
        try edited(data, frame: frame) { description in
            var positions: [String: Any] = try #require(description["positions"] as? [String: Any])
            positions[key] = try movedPoint(positions[key], dx: dx, dy: dy)
            description["positions"] = positions
        }
    }

    /// The pinned positions object of `frame` in `data`.
    static func pinnedPositions(_ data: Data, frame: String) throws -> [String: Any] {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        let entry: [String: Any] = try #require(frames[frame] as? [String: Any])
        let description: [String: Any] = try #require(entry["description"] as? [String: Any])
        return try #require(description["positions"] as? [String: Any])
    }

    /// The first golden frame (in the fixed order) whose pinned positions have a projecting point in the list `key`,
    /// and its 0-based index; nil when no frame has one.
    static func firstPlacedInList(_ data: Data, key: String) throws -> (frame: String, index: Int)? {
        for golden in StarlightSurveyorsGolden.frames {
            let positions: [String: Any] = try pinnedPositions(data, frame: golden.name)
            let points: [Any] = try #require(positions[key] as? [Any])
            for (index, item) in points.enumerated() where item is [Int] { return (golden.name, index) }
        }
        return nil
    }

    /// The first golden frame (in the fixed order) whose pinned positions have the single position `key` (not null).
    static func firstPlacedSingle(_ data: Data, key: String) throws -> String {
        for golden in StarlightSurveyorsGolden.frames {
            let positions: [String: Any] = try pinnedPositions(data, frame: golden.name)
            if positions[key] is [Int] { return golden.name }
        }
        Issue.record("no golden frame has a placed \(key)")
        throw CancellationError()
    }

    /// The golden frame named `name`.
    static func frame(_ name: String) throws -> StarlightSurveyorsGolden.Frame {
        for frame in StarlightSurveyorsGolden.frames where frame.name == name { return frame }
        Issue.record("no golden frame \(name)")
        throw CancellationError()
    }

    /// The play `frame` shows: the level's fresh play with the frame's actions applied and, when the frame commits,
    /// the commit.
    static func play(_ frame: StarlightSurveyorsGolden.Frame) throws -> StarlightSurveyorsPlay {
        let level: StarlightSurveyorsLevel = try StarlightSurveyorsExperienceCore.level(number: frame.level)
        var play: StarlightSurveyorsPlay = try StarlightSurveyorsExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        if frame.commits { try play.apply(.commit, expecting: play.fingerprint) }
        return play
    }
}

/// The code-only golden frames of Starlight Surveyors against the pinned file (see the file header).
@Suite struct StarlightSurveyorsRegressionGoldenTests {
    /// The 17 frames, their order, unique names, levels, tiers, time, actions, commits and crystal fractions; each
    /// level frame applies its stored witness's plan less the final lock (never the commit) at crystal fraction 0;
    /// the hero frame applies the hero level's whole plan and the commit at crystal fraction 1; the failed frame
    /// applies the commit alone at crystal fraction 0.
    @Test func theGoldenSetIsFixed() throws {
        typealias Core = StarlightSurveyorsExperienceCore
        let frames: [StarlightSurveyorsGolden.Frame] = StarlightSurveyorsGolden.frames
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
        #expect(StarlightSurveyorsGolden.levels == levels)
        #expect(StarlightSurveyorsGolden.width == 1_152)
        #expect(StarlightSurveyorsGolden.height == 768)
        #expect(StarlightSurveyorsGolden.schema == 1)
        #expect(StarlightSurveyorsGolden.quantum == 8)
        #expect(StarlightSurveyorsGolden.time == 0)
        #expect(StarlightSurveyorsGolden.failedLevel == 1)
        #expect(StarlightSurveyorsGolden.writeSwitch == "STARLIGHT_SURVEYORS_WRITE_GOLDEN")
        #expect(StarlightSurveyorsGolden.colourNames == GoldenSupport.colourNames)
        try #require(frames.count == 17)
        var index: Int = 0
        for level in levels {
            let plan: [StarlightSurveyorsAction] = try GoldenSupport.witnessPlan(level)
            #expect(plan.last == .lock, "level \(level) witness plan does not end with the final lock")
            #expect(Core.certifiedActions(level) == plan, "level \(level) certified plan is not the witness's")
            let open: [StarlightSurveyorsAction] = Array(plan.dropLast())
            for tier in 0..<3 {
                let frame: StarlightSurveyorsGolden.Frame = frames[index]
                #expect(frame.level == level)
                #expect(frame.tier == tier)
                #expect(frame.time == 0)
                #expect(!frame.commits, "\(frame.name) commits")
                #expect(frame.crystalFraction == 0, "\(frame.name) crystal fraction")
                #expect(frame.name == StarlightSurveyorsGolden.name(level: level, tier: tier))
                #expect(frame.actions == open, "\(frame.name) actions")
                #expect(!frame.actions.contains(.commit), "\(frame.name) applies the commit")
                index += 1
            }
        }
        let hero: StarlightSurveyorsGolden.Frame = frames[15]
        #expect(hero.name == "hero")
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        #expect(heroLevel == 1)
        #expect(StarlightSurveyorsGolden.heroLevel == heroLevel)
        #expect(hero.level == heroLevel)
        #expect(hero.tier == 0)
        #expect(hero.time == 0)
        #expect(hero.commits, "hero does not commit")
        #expect(hero.crystalFraction == 1, "hero crystal fraction")
        let heroPlan: [StarlightSurveyorsAction] = try GoldenSupport.witnessPlan(heroLevel)
        #expect(hero.actions == heroPlan)
        #expect(!hero.actions.contains(.commit), "hero lists the commit among its actions")
        // The hero scenario is the witness plan, then the commit.
        #expect(Core.heroEntries.count == hero.actions.count + 1)
        let failed: StarlightSurveyorsGolden.Frame = frames[16]
        #expect(failed.name == "failed")
        #expect(failed.level == 1 && failed.tier == 0 && failed.time == 0)
        #expect(failed.actions.isEmpty, "failed applies an action")
        #expect(failed.commits, "failed does not commit")
        #expect(failed.crystalFraction == 0, "failed crystal fraction")
        #expect(Core.commitFailsEntries.count == 1)
    }

    /// No action is applied for a level that cannot be generated, and its snapshot is refused.
    @Test func aLevelOutsideTheCatalogAppliesNoAction() {
        let outside: [Int] = [0, 101]
        for number in outside {
            #expect(StarlightSurveyorsGolden.openActions(number).isEmpty, "level \(number) applies an action")
            let frame: StarlightSurveyorsGolden.Frame = StarlightSurveyorsGolden.Frame(
                name: "level-\(number)-tier-0", level: number, tier: 0, time: 0, actions: [], commits: false,
                crystalFraction: 0)
            #expect(throws: (any Error).self) { _ = try StarlightSurveyorsGolden.snapshot(frame) }
        }
    }

    /// Every level frame is playing: no preview of steps, no grabbed ring, no inspection, the authored orbit, crystal
    /// fraction 0, one checkpoint left to lock, every earlier one locked and drawn as ghosts, the actions partly spent,
    /// no failure described (the predicted one is not), and the final lock and the commit then win it; the hero frame
    /// is won at crystal fraction 1 with every checkpoint locked; the failed frame shows a failed play (`unfinished`)
    /// with every action left and the broken mark.
    @Test func everyFrameIsOpenAndTheLastLockWinsItButTheHeroAndTheFailedOne() throws {
        for frame in StarlightSurveyorsGolden.frames {
            let play: StarlightSurveyorsPlay = try GoldenSupport.play(frame)
            let snapshot: StarlightSurveyorsSceneSnapshot = try StarlightSurveyorsGolden.snapshot(frame)
            let values: StarlightSurveyorsGolden.Values = StarlightSurveyorsGolden.values(snapshot)
            let checkpoints: Int = snapshot.level.checkpoints.count
            #expect(snapshot.preview == nil, "\(frame.name) previews a step")
            #expect(snapshot.grabbed == nil, "\(frame.name) grabs a ring")
            #expect(snapshot.inspected == nil, "\(frame.name) inspects a target")
            #expect(snapshot.orbit == .authored, "\(frame.name) orbit")
            #expect(snapshot.time == 0)
            #expect(snapshot.levelNumber == frame.level)
            #expect(snapshot.stage == play.stage, "\(frame.name) snapshot stage \(snapshot.stage)")
            #expect(snapshot.crystalFraction == frame.crystalFraction, "\(frame.name) crystal fraction")
            if frame.name == "failed" {
                #expect(play.stage == .failed, "failed frame stage \(play.stage)")
                var unfinished: Bool = false
                if case .unfinished = snapshot.failure { unfinished = true }
                #expect(unfinished, "failed frame failure \(String(describing: snapshot.failure))")
                #expect(values.failure == "unfinished", "failed frame described failure \(values.failure ?? "nil")")
                #expect(snapshot.actionsLeft == snapshot.budget, "failed frame actions left")
                #expect(snapshot.locks.isEmpty, "failed frame locks")
                #expect(StarlightSurveyorsGolden.brokenCount(snapshot) > 0, "failed frame broken marks")
                #expect(values.crystalFraction == 0, "failed frame crystal fraction")
                continue
            }
            #expect(values.failure == nil, "\(frame.name) describes failure \(values.failure ?? "")")
            #expect(StarlightSurveyorsGolden.brokenCount(snapshot) == 0, "\(frame.name) draws a broken mark")
            let spent: Int = GoldenSupport.spending(frame.actions)
            #expect(snapshot.actionsLeft == snapshot.budget - spent, "\(frame.name) actions left")
            #expect(snapshot.locks.count == GoldenSupport.locking(frame.actions), "\(frame.name) locks")
            if frame.name == "hero" {
                #expect(play.stage == .won, "hero stage \(play.stage)")
                #expect(snapshot.isWon, "hero is not won")
                #expect(snapshot.locks.count == checkpoints, "hero locks")
                #expect(values.crystalFraction == 1_000_000, "hero crystal fraction \(values.crystalFraction)")
                #expect(snapshot.ghostPairs.isEmpty, "hero draws ghosts")
                continue
            }
            #expect(play.stage == .playing, "\(frame.name) stage \(play.stage)")
            #expect(!snapshot.isWon, "\(frame.name) is won")
            #expect(!snapshot.isCommitted, "\(frame.name) is committed")
            #expect(snapshot.locks.count == checkpoints - 1, "\(frame.name) \(snapshot.locks.count) locks")
            #expect(!snapshot.drawnPairs.isEmpty, "\(frame.name) draws no preview pairs")
            #expect(snapshot.ghostPairs.isEmpty == (checkpoints == 1), "\(frame.name) ghost pairs")
            #expect(values.crystalFraction == 0, "\(frame.name) crystal fraction")
            var finished: StarlightSurveyorsPlay = play
            try finished.apply(.lock, expecting: finished.fingerprint)
            try finished.apply(.commit, expecting: finished.fingerprint)
            #expect(finished.stage == .won, "\(frame.name) the last lock and the commit do not win (\(finished.stage))")
        }
    }

    /// Every frame's description has the frame's identity and size, every reference point the geometry gives at the
    /// place it gives it, by kind and in order, counts and values that match the snapshot, the geometry and the
    /// drawing order, the Core's palette and the material enum's table.
    @Test func everyFrameDescribesItsSnapshot() throws {
        typealias G = StarlightSurveyorsSceneGeometry
        let camera: StarlightSurveyorsViewCamera = G.camera(aspect: 1_152.0 / 768.0)
        for frame in StarlightSurveyorsGolden.frames {
            let snapshot: StarlightSurveyorsSceneSnapshot = try StarlightSurveyorsGolden.snapshot(frame)
            let description: StarlightSurveyorsGolden.Description = try StarlightSurveyorsGolden.describe(frame)
            let level: StarlightSurveyorsLevel = snapshot.level
            let positions: StarlightSurveyorsGolden.Positions = description.positions
            #expect(description.name == frame.name)
            #expect(description.level == frame.level)
            #expect(description.tier == frame.tier)
            #expect(description.width == 1_152 && description.height == 768 && description.quantum == 8)
            // Every reference point lands where the description puts it, by kind and in order.
            var designated: [[Int]?] = []
            var bright: [[Int]?] = []
            var plain: [[Int]?] = []
            var lens: [[Int]?] = []
            var bezel: [[Int]?] = []
            var corners: [[Int]?] = []
            var pips: [[Int]?] = []
            var bar: [Int]?
            var margin: [Int]?
            for point in G.referencePoints(snapshot) {
                let expected: [Int]? = StarlightSurveyorsGolden.position(point.centre, camera: camera)
                switch point.kind {
                case .designatedStar: designated.append(expected)
                case .brightStar: bright.append(expected)
                case .plainStar: plain.append(expected)
                case .lensPoint: lens.append(expected)
                case .bezelPoint: bezel.append(expected)
                case .plateCorner: corners.append(expected)
                case .pip: pips.append(expected)
                case .actionsBar: bar = expected
                case .gaugeMargin: margin = expected
                }
            }
            #expect(positions.designatedStars == designated, "\(frame.name) designated stars")
            #expect(positions.brightStars == bright, "\(frame.name) bright stars")
            #expect(positions.plainStars == plain, "\(frame.name) plain stars")
            #expect(positions.lensPoints == lens, "\(frame.name) lens points")
            #expect(positions.bezelPoints == bezel, "\(frame.name) bezel points")
            #expect(positions.plateCorners == corners, "\(frame.name) plate corners")
            #expect(positions.pips == pips, "\(frame.name) pips")
            #expect(positions.actionsBar == bar, "\(frame.name) actions bar")
            #expect(positions.gaugeMargin == margin, "\(frame.name) gauge margin")
            #expect(positions.lensPoints.count == 4 * level.lenses.count, "\(frame.name) lens point count")
            #expect(positions.bezelPoints.count == 4 && positions.plateCorners.count == 4, "\(frame.name) frame points")
            #expect(positions.pips.count == level.checkpoints.count, "\(frame.name) pip count")
            #expect((positions.actionsBar == nil) == (snapshot.budget <= 0), "\(frame.name) actions bar presence")
            #expect(positions.gaugeMargin != nil, "\(frame.name) gauge margin behind the eye")
            #expect(positions.gaugeMargin == StarlightSurveyorsGolden.position(G.gaugeMargin, camera: camera),
                    "\(frame.name) gauge margin point")
            if let first = positions.actionsBar {
                let expected: [Int]? = StarlightSurveyorsGolden.position(G.actionsBar(0, snapshot), camera: camera)
                #expect(first == expected, "\(frame.name) first actions bar position")
            }
            let fixed: [[Int]?] = positions.bezelPoints + positions.plateCorners + positions.pips
            for point in fixed { #expect(point != nil, "\(frame.name) an instrument point behind the eye") }
            if frame.name != "failed" && frame.name != "hero" {
                #expect(!positions.designatedStars.isEmpty, "\(frame.name) no designated star is pinned")
            }
            // Counts.
            let counts: StarlightSurveyorsGolden.Counts = description.counts
            var byKind: [String: Int] = [:]
            for name in GoldenSupport.elementNames { byKind[name] = 0 }
            for element in G.paintOrder(snapshot) {
                let key: String = String(describing: element.kind)
                byKind[key] = (byKind[key] ?? 0) + 1
            }
            #expect(counts.elements.count == 28, "\(frame.name) \(counts.elements.count) element kinds")
            #expect(counts.elements == byKind, "\(frame.name) element counts")
            var held: Int = 0
            for index in level.lenses.indices where snapshot.isHeld(lens: index) { held += 1 }
            #expect(counts.drawnPairs == snapshot.drawnPairs.count, "\(frame.name) drawn pairs")
            #expect(counts.ghostPairs == snapshot.ghostPairs.count, "\(frame.name) ghost pairs")
            #expect(counts.heldLenses == held, "\(frame.name) held lenses")
            #expect(counts.lockedCheckpoints == snapshot.locks.count, "\(frame.name) locked checkpoints")
            #expect(counts.checkpoints == level.checkpoints.count, "\(frame.name) checkpoints")
            #expect(counts.broken == StarlightSurveyorsGolden.brokenCount(snapshot), "\(frame.name) broken")
            #expect(byKind["pip"] == level.checkpoints.count, "\(frame.name) drawn pips")
            #expect(byKind["backdrop"] == 1 && byKind["plate"] == 1 && byKind["bezel"] == 1,
                    "\(frame.name) backdrop, plate and bezel once")
            if frame.name == "failed" {
                #expect(counts.broken > 0, "failed frame broken marks \(counts.broken)")
            } else {
                #expect(counts.broken == 0, "\(frame.name) an open or won level draws something broken")
            }
            // Values.
            let values: StarlightSurveyorsGolden.Values = description.values
            #expect(values.stage == snapshot.stage.rawValue, "\(frame.name) stage")
            #expect(values.crystalFraction == Int((frame.crystalFraction * 1_000_000).rounded()),
                    "\(frame.name) crystal fraction")
            #expect(values.pose.x == snapshot.pose.x && values.pose.y == snapshot.pose.y
                    && values.pose.z == snapshot.pose.z && values.pose.zoom == snapshot.pose.zoom,
                    "\(frame.name) pose")
            #expect(values.actionsLeft == snapshot.actionsLeft, "\(frame.name) actions left")
            #expect(values.budget == snapshot.budget && values.budget == level.budget, "\(frame.name) budget")
            // Palette and materials.
            #expect(description.palette.count == StarlightSurveyorsPalette.all.count)
            #expect(description.palette.count == 26, "\(frame.name) \(description.palette.count) colours")
            for entry in StarlightSurveyorsPalette.all {
                let expected: [Int] = StarlightSurveyorsGolden.colour(entry.colour)
                #expect(description.palette[entry.name] == expected, "\(frame.name) colour \(entry.name)")
            }
            #expect(description.materials.count == StarlightSurveyorsMaterial.allCases.count)
            #expect(description.materials.count == 32, "\(frame.name) materials")
            for (index, entry) in description.materials.enumerated() {
                #expect(entry.code == index, "\(frame.name) material \(index) code")
                if index < GoldenSupport.materialNames.count {
                    #expect(entry.name == GoldenSupport.materialNames[index], "\(frame.name) material \(index) name")
                }
            }
        }
        // The element kind names are the enum's; the palette's hex values are the 8-bit colours described.
        var kinds: [String] = []
        for kind in StarlightSurveyorsElement.Kind.allCases { kinds.append(String(describing: kind)) }
        #expect(kinds == GoldenSupport.elementNames)
        for entry in StarlightSurveyorsPalette.all {
            let described: [Int] = StarlightSurveyorsGolden.colour(entry.colour)
            let hex: String = String(format: "#%02X%02X%02X", described[0], described[1], described[2])
            #expect(hex == entry.hex, "colour \(entry.name) \(hex)")
        }
    }

    /// The tiers of one level share every position, count, value, colour and material; only their identity differs.
    @Test func tiersShareEveryPositionAndCount() throws {
        for level in StarlightSurveyorsGolden.levels {
            var described: [StarlightSurveyorsGolden.Description] = []
            for tier in 0..<3 {
                let name: String = StarlightSurveyorsGolden.name(level: level, tier: tier)
                described.append(try StarlightSurveyorsGolden.describe(try GoldenSupport.frame(name)))
            }
            try #require(described.count == 3)
            for tier in 1..<3 {
                let a: StarlightSurveyorsGolden.Description = described[0]
                let b: StarlightSurveyorsGolden.Description = described[tier]
                #expect(a.positions == b.positions, "level \(level) tier \(tier) positions")
                #expect(a.counts == b.counts, "level \(level) tier \(tier) counts")
                #expect(a.values == b.values, "level \(level) tier \(tier) values")
                #expect(a.palette == b.palette && a.materials == b.materials,
                        "level \(level) tier \(tier) colours or materials")
                #expect(b.tier == tier && b.name != a.name && b.level == a.level,
                        "level \(level) tier \(tier) identity")
            }
        }
    }

    /// Descriptions, digests and the manifest are the same on every run (each computed twice).
    @Test func descriptionsAreDeterministic() throws {
        for frame in StarlightSurveyorsGolden.frames {
            let first: Data = try StarlightSurveyorsGolden.description(frame)
            let second: Data = try StarlightSurveyorsGolden.description(frame)
            #expect(first == second, "\(frame.name) description differs between runs")
            let digest: String = try StarlightSurveyorsGolden.digest(frame)
            let again: String = try StarlightSurveyorsGolden.digest(frame)
            #expect(digest == again, "\(frame.name) digest differs between runs")
            #expect(digest.count == 64)
            #expect(digest == StableHash.sha256Hex(Array(first)))
        }
        let manifest: Data = try StarlightSurveyorsGolden.manifest()
        let again: Data = try StarlightSurveyorsGolden.manifest()
        #expect(manifest == again)
    }

    /// Every frame matches the pinned file when it exists (schema 1, exactly the 17 frame names, equal to `manifest()`
    /// for the current code, any difference failing with the compare message); until it is pinned (research R14) every
    /// frame is compared against `manifest()`; the file is written only with STARLIGHT_SURVEYORS_WRITE_GOLDEN=1 (the
    /// regeneration hook).
    @Test func everyFrameMatchesThePinnedFile() throws {
        let file: URL = GoldenSupport.file
        let before: Data? = FileManager.default.fileExists(atPath: file.path) ? try Data(contentsOf: file) : nil
        if GoldenSupport.writing {
            let written: Bool = try StarlightSurveyorsGolden.writeIfRequested(to: file)
            #expect(written)
            let manifest: Data = try StarlightSurveyorsGolden.manifest()
            let onDisk: Data = try Data(contentsOf: file)
            #expect(onDisk == manifest, "the written file is not StarlightSurveyorsGolden.manifest()")
        }
        guard FileManager.default.fileExists(atPath: file.path) else {
            // Not pinned yet (research R14): the checks run against the computed manifest.
            print("starlight-surveyors golden: \(file.lastPathComponent) is not pinned yet; comparing with manifest()")
            let current: Data = try StarlightSurveyorsGolden.manifest()
            let problem: String? = try GoldenSupport.nameProblem(current)
            #expect(problem == nil, "\(problem ?? "")")
            for frame in StarlightSurveyorsGolden.frames {
                let result: String? = try StarlightSurveyorsGolden.compare(frame, pinned: current)
                #expect(result == nil, "\(result ?? "")")
            }
            return
        }
        let pinned: Data = try Data(contentsOf: file)
        guard let decoded = try? JSONDecoder().decode(StarlightSurveyorsGolden.Manifest.self, from: pinned) else {
            Issue.record("\(file.path) is unreadable")
            return
        }
        #expect(decoded.schema == 1)
        #expect(decoded.frames.keys.sorted() == GoldenSupport.expectedNames.sorted())
        let nameProblem: String? = try GoldenSupport.nameProblem(pinned)
        #expect(nameProblem == nil, "\(nameProblem ?? "")")
        for frame in StarlightSurveyorsGolden.frames {
            let result: String? = try StarlightSurveyorsGolden.compare(frame, pinned: pinned)
            #expect(result == nil, "\(result ?? "")")
            let entry: StarlightSurveyorsGolden.Entry = try #require(decoded.frames[frame.name],
                                                                     "golden-frames.json has no frame \(frame.name)")
            let recomputed: Data = try StarlightSurveyorsGolden.description(frame)
            let pinnedDescription: Data = try StarlightSurveyorsGolden.encoder.encode(entry.description)
            #expect(recomputed == pinnedDescription, "\(frame.name) description")
            let digest: String = try StarlightSurveyorsGolden.digest(frame)
            #expect(entry.digest == digest, "\(frame.name) digest")
        }
        let current: StarlightSurveyorsGolden.Manifest = try JSONDecoder().decode(
            StarlightSurveyorsGolden.Manifest.self, from: try StarlightSurveyorsGolden.manifest())
        #expect(current == decoded, "golden-frames.json is not manifest() for the current code")
        if !GoldenSupport.writing {
            // Without the switch the comparison never rewrites the file.
            let after: Data = try Data(contentsOf: file)
            #expect(after == before, "golden-frames.json changed without STARLIGHT_SURVEYORS_WRITE_GOLDEN=1")
        }
    }

    /// `writeIfRequested` writes nothing without the switch (absent, empty or not "1") and writes exactly the manifest
    /// with it; exercised on a temporary file, never the pinned one.
    @Test func theFileIsWrittenOnlyWithTheSwitch() throws {
        let directory: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("starlight-surveyors-golden-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let target: URL = directory.appendingPathComponent("golden-frames.json", isDirectory: false)
        let refusals: [[String: String]] = [
            [:], ["STARLIGHT_SURVEYORS_WRITE_GOLDEN": "0"], ["STARLIGHT_SURVEYORS_WRITE_GOLDEN": ""],
            ["STARLIGHT_SURVEYORS_WRITE_GOLDEN": "true"], ["CRYSTAL_QUARRY_WRITE_GOLDEN": "1"],
        ]
        for environment in refusals {
            let written: Bool = try StarlightSurveyorsGolden.writeIfRequested(to: target, environment: environment)
            #expect(!written, "written with \(environment)")
            #expect(!FileManager.default.fileExists(atPath: target.path), "file created with \(environment)")
        }
        let existing: Data = Data("an existing file".utf8)
        try existing.write(to: target)
        let refused: Bool = try StarlightSurveyorsGolden.writeIfRequested(to: target, environment: [:])
        #expect(!refused)
        let untouched: Data = try Data(contentsOf: target)
        #expect(untouched == existing, "an existing file was touched without the switch")
        let written: Bool = try StarlightSurveyorsGolden.writeIfRequested(
            to: target, environment: ["STARLIGHT_SURVEYORS_WRITE_GOLDEN": "1"])
        #expect(written)
        let rewritten: Data = try Data(contentsOf: target)
        let manifest: Data = try StarlightSurveyorsGolden.manifest()
        #expect(rewritten == manifest)
    }

    /// Each pinned digest is the digest of its pinned description.
    @Test func everyPinnedDigestIsTheDigestOfItsDescription() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let root: [String: Any] = try GoldenSupport.tree(data)
        let pinnedFrames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for frame in StarlightSurveyorsGolden.frames {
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
        let first: StarlightSurveyorsGolden.Frame = try GoldenSupport.frame("level-01-tier-0")

        let garbage: Data = Data("not a manifest".utf8)
        let unreadable: String? = try StarlightSurveyorsGolden.compare(first, pinned: garbage)
        #expect(unreadable == "golden-frames.json is unreadable")

        let empty: String? = try StarlightSurveyorsGolden.compare(first, pinned: Data())
        #expect(empty == "golden-frames.json is unreadable")

        let schemas: [Int] = [0, 2]
        for value in schemas {
            var root: [String: Any] = try GoldenSupport.tree(data)
            root["schema"] = value
            let schema: String? = try StarlightSurveyorsGolden.compare(first, pinned: try GoldenSupport.bytes(root))
            #expect(schema == "golden-frames.json has schema \(value), not 1", "\(schema ?? "nil")")
        }

        var incomplete: [String: Any] = try GoldenSupport.tree(data)
        var frames: [String: Any] = try #require(incomplete["frames"] as? [String: Any])
        frames.removeValue(forKey: "level-41-tier-1")
        incomplete["frames"] = frames
        let shortened: Data = try GoldenSupport.bytes(incomplete)
        let missing: String? = try StarlightSurveyorsGolden.compare(try GoldenSupport.frame("level-41-tier-1"),
                                                                    pinned: shortened)
        #expect(missing == "golden-frames.json has no frame level-41-tier-1")
        let other: String? = try StarlightSurveyorsGolden.compare(first, pinned: shortened)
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
        let renamed: String? = try StarlightSurveyorsGolden.compare(try GoldenSupport.frame("failed"),
                                                                    pinned: renamedData)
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
        let identityResult: String? = try StarlightSurveyorsGolden.compare(
            try GoldenSupport.frame("level-81-tier-0"), pinned: identity)
        #expect(identityResult?.hasPrefix("level-81-tier-0: identity differs") == true, "\(identityResult ?? "nil")")
        let identityKeys: [String] = ["level", "tier"]
        for key in identityKeys {
            let shiftedIdentity: String? = try StarlightSurveyorsGolden.compare(
                try GoldenSupport.frame("level-21-tier-0"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-0", key: key, by: 1))
            #expect(shiftedIdentity?.hasPrefix("level-21-tier-0: identity differs") == true,
                    "\(key): \(shiftedIdentity ?? "nil")")
        }

        // A changed frame size is named.
        let sizeKeys: [String] = ["width", "height", "quantum"]
        for key in sizeKeys {
            let size: String? = try StarlightSurveyorsGolden.compare(
                try GoldenSupport.frame("level-21-tier-2"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-2", key: key, by: 1))
            #expect(size == "level-21-tier-2: size differs", "\(key): \(size ?? "nil")")
        }

        // An unknown frame (not in the golden set) is named.
        let unknown: StarlightSurveyorsGolden.Frame = StarlightSurveyorsGolden.Frame(
            name: "level-02-tier-0", level: 2, tier: 0, time: 0, actions: [], commits: false, crystalFraction: 0)
        let unknownResult: String? = try StarlightSurveyorsGolden.compare(unknown, pinned: data)
        #expect(unknownResult == "golden-frames.json has no frame level-02-tier-0")
    }

    /// Both single positions and a point of every position list moved by two quanta fail naming the frame and the
    /// point; one quantum passes; a removed point of a list is named as a different number of points.
    @Test func positionChangesBeyondOneQuantumAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        for single in GoldenSupport.singles {
            let name: String = try GoldenSupport.firstPlacedSingle(data, key: single.key)
            let frame: StarlightSurveyorsGolden.Frame = try GoldenSupport.frame(name)
            let far: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dx: -2))
            #expect(far?.hasPrefix("\(name): \(single.word) at ") == true, "\(single.key): \(far ?? "nil")")
            let farY: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dy: 2))
            #expect(farY?.hasPrefix("\(name): \(single.word) at ") == true, "\(single.key): \(farY ?? "nil")")
            let near: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: single.key, dx: 1, dy: -1))
            #expect(near == nil, "\(single.key): \(near ?? "")")
        }

        for list in GoldenSupport.lists {
            let placed: (frame: String, index: Int) = try #require(
                try GoldenSupport.firstPlacedInList(data, key: list.key), "no frame has a \(list.word) position")
            let name: String = placed.frame
            let index: Int = placed.index
            let frame: StarlightSurveyorsGolden.Frame = try GoldenSupport.frame(name)
            let far: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dx: 2))
            #expect(far?.hasPrefix("\(name): \(list.word) \(index) at ") == true, "\(list.key): \(far ?? "nil")")
            let farY: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dy: -2))
            #expect(farY?.hasPrefix("\(name): \(list.word) \(index) at ") == true, "\(list.key): \(farY ?? "nil")")
            let near: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.movedInList(data, frame: name, key: list.key, index: index, dx: 1,
                                                             dy: 1))
            #expect(near == nil, "\(list.key): \(near ?? "")")
            let fewer: Data = try GoldenSupport.edited(data, frame: name) { description in
                var positions: [String: Any] = try #require(description["positions"] as? [String: Any])
                var points: [Any] = try #require(positions[list.key] as? [Any])
                points.removeLast()
                positions[list.key] = points
                description["positions"] = positions
            }
            let fewerResult: String? = try StarlightSurveyorsGolden.compare(frame, pinned: fewer)
            #expect(fewerResult?.hasPrefix("\(name): ") == true, "\(list.key): \(fewerResult ?? "nil")")
            #expect(fewerResult?.contains("\(list.word) points, pinned") == true,
                    "\(list.key): \(fewerResult ?? "nil")")
        }
    }

    /// A changed colour, count or value (naming it) or material entry fails naming the frame.
    @Test func colourCountValueAndMaterialChangesAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let name: String = "level-41-tier-2"
        let frame: StarlightSurveyorsGolden.Frame = try GoldenSupport.frame(name)

        for colourName in StarlightSurveyorsGolden.colourNames {
            let palette: Data = try GoldenSupport.edited(data, frame: name) { description in
                var colours: [String: Any] = try #require(description["palette"] as? [String: Any])
                var colour: [Int] = try #require(colours[colourName] as? [Int])
                try #require(colour.count == 3)
                colour[1] = colour[1] == 255 ? 254 : colour[1] + 1
                colours[colourName] = colour
                description["palette"] = colours
            }
            let paletteResult: String? = try StarlightSurveyorsGolden.compare(frame, pinned: palette)
            #expect(paletteResult == "\(name): colour \(colourName) differs", "\(paletteResult ?? "nil")")
        }

        for kind in GoldenSupport.elementNames {
            let counts: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.shiftedElement(data, frame: name, kind: kind, by: 1))
            #expect(counts?.hasPrefix("\(name): count elements.\(kind) ") == true, "\(kind): \(counts ?? "nil")")
        }
        for key in GoldenSupport.countKeys {
            let counts: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "counts", field: key, by: 1))
            #expect(counts?.hasPrefix("\(name): count \(key) ") == true, "\(key): \(counts ?? "nil")")
        }
        for key in GoldenSupport.integerValueKeys {
            let values: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "values", field: key, by: 1))
            #expect(values?.hasPrefix("\(name): value \(key) ") == true, "\(key): \(values ?? "nil")")
        }
        for key in GoldenSupport.poseKeys {
            let pose: String? = try StarlightSurveyorsGolden.compare(
                frame, pinned: try GoldenSupport.shiftedPose(data, frame: name, field: key, by: 1))
            #expect(pose?.hasPrefix("\(name): value pose.\(key) ") == true, "\(key): \(pose ?? "nil")")
        }

        // The stage and the failure are named too.
        let stage: String? = try StarlightSurveyorsGolden.compare(
            frame, pinned: try GoldenSupport.replacedValue(data, frame: name, field: "stage", with: "result"))
        #expect(stage?.hasPrefix("\(name): value stage ") == true, "\(stage ?? "nil")")
        let failure: String? = try StarlightSurveyorsGolden.compare(
            frame, pinned: try GoldenSupport.replacedValue(data, frame: name, field: "failure", with: "glare"))
        #expect(failure?.hasPrefix("\(name): value failure ") == true, "\(failure ?? "nil")")
        let failedFrame: StarlightSurveyorsGolden.Frame = try GoldenSupport.frame("failed")
        let cleared: String? = try StarlightSurveyorsGolden.compare(
            failedFrame, pinned: try GoldenSupport.replacedValue(data, frame: "failed", field: "failure",
                                                                 with: NSNull()))
        #expect(cleared == "failed: value failure unfinished, pinned null", "\(cleared ?? "nil")")

        // A material entry with another code or name, an added entry and a removed entry are named.
        let shiftedCode: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            var item: [String: Any] = try #require(list[20] as? [String: Any])
            let code: Int = try #require(item["code"] as? Int)
            item["code"] = code + 1
            list[20] = item
            description["materials"] = list
        }
        let shiftedResult: String? = try StarlightSurveyorsGolden.compare(frame, pinned: shiftedCode)
        #expect(shiftedResult?.hasPrefix("\(name): material 20 is ") == true, "\(shiftedResult ?? "nil")")
        let renamed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            var item: [String: Any] = try #require(list[31] as? [String: Any])
            item["name"] = "changed"
            list[31] = item
            description["materials"] = list
        }
        let renamedResult: String? = try StarlightSurveyorsGolden.compare(frame, pinned: renamed)
        #expect(renamedResult?.hasPrefix("\(name): material 31 is ") == true, "\(renamedResult ?? "nil")")
        let added: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            let extra: [String: Any] = ["code": 32, "name": "extra"]
            list.append(extra)
            description["materials"] = list
        }
        let addedResult: String? = try StarlightSurveyorsGolden.compare(frame, pinned: added)
        #expect(addedResult == "\(name): 32 materials, pinned 33", "\(addedResult ?? "nil")")
        let removed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            list.removeLast()
            description["materials"] = list
        }
        let removedResult: String? = try StarlightSurveyorsGolden.compare(frame, pinned: removed)
        #expect(removedResult == "\(name): 32 materials, pinned 31", "\(removedResult ?? "nil")")
    }

    /// A hand-edited description that kept its old digest is refused, naming the frame.
    @Test func aHandEditedDescriptionWithItsOldDigestIsRefused() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let edited: Data = try GoldenSupport.edited(data, frame: "hero", redigest: false) { description in
            var counts: [String: Any] = try #require(description["counts"] as? [String: Any])
            counts["drawnPairs"] = 99
            description["counts"] = counts
        }
        let message: String? = try StarlightSurveyorsGolden.compare(try GoldenSupport.frame("hero"), pinned: edited)
        #expect(message == "golden-frames.json entry hero: the digest does not match its description",
                "\(message ?? "nil")")

        let moved: Data = try GoldenSupport.edited(data, frame: "failed", redigest: false) { description in
            var positions: [String: Any] = try #require(description["positions"] as? [String: Any])
            if let point = positions["gaugeMargin"] as? [Int], point.count == 2 {
                positions["gaugeMargin"] = [point[0] + 1, point[1]]
            } else {
                positions["gaugeMargin"] = [0, 0]
            }
            description["positions"] = positions
        }
        let movedMessage: String? = try StarlightSurveyorsGolden.compare(try GoldenSupport.frame("failed"),
                                                                         pinned: moved)
        #expect(movedMessage == "golden-frames.json entry failed: the digest does not match its description",
                "\(movedMessage ?? "nil")")
    }
}
