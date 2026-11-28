// MyceliumArchitectRegressionGoldenTests — feature 518 (R02-G22-08) T-R02G2208-004 (FR-R02G2208-003, 004;
// SC-R02G2208-003; clarification Q3; research R4–R7). The code-only visual baseline of Mycelium Architect: the fixed
// golden set of 17 frames (levels 1, 21, 41, 61, 81 at tiers 0, 1, 2, each at time 0 after all of the stored witness's
// arrangement actions — `docs/games/mycelium-architect/levels/NNN.witness.json` without its final run — but not the
// run, with the full growth shown; then the hero frame: the level the hero scenario opens, seed `manifestSeed`, after
// the same actions with the hero pulse shown, tier 0; then the failed frame: level 1 after an immediate run, tier 0) in
// its fixed order with unique names; every level frame and the hero frame is still open, predicts no failure, has its
// actions bars partly spent and the run then wins it; the failed frame shows a failed play with its broken marks; every
// frame's counts and values match the snapshot, its palette (24 colours) is the Core's and its material table (24
// entries, codes 0 … 23) the material enum's; the tiers of a level share every position and count; deterministic
// descriptions and digests; every frame's recomputed description against the pinned file
// MyceliumArchitect/golden-frames.json, which holds exactly the 17 frame names under schema 1 and equals `manifest()`
// for the current code; every pinned digest against the digest of its pinned description; and the failures the
// comparison must name, built from the pinned manifest in memory (the pinned file is never written by them): the root,
// a terminal, the first site, the gauge plate's left end, the first actions bar or the first terminal pip moved by two
// 1/8-pixel quanta fails naming the frame while one quantum passes, a changed palette colour, a changed, added or
// removed material entry, a changed count or value (naming it), a changed identity or size, a missing frame, a renamed
// or unknown frame, an unknown extra entry in the file (checked by name equality, as `compare` looks up one frame at a
// time), a schema other than 1, an unreadable file and a hand-edited description that kept its old digest. A position
// may be null in the schema (a point behind the eye, or a level without sites); the helpers that pick a position to
// move skip nulls. `writeIfRequested` is exercised on a temporary file only: it writes nothing without the switch and
// exactly the manifest with it.
//
// The pinned file is written only when MYCELIUM_ARCHITECT_WRITE_GOLDEN=1 is set. Regenerate it after a reviewed visual
// change:
//     MYCELIUM_ARCHITECT_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 \
//         --filter MyceliumArchitectRegressionGoldenTests/everyFrameMatchesThePinnedFile
// Test data uses explicit types and plain loops, no nested closure literals (CI type-check rule), and no `try` inside
// `#expect`. Synthetic data only; no wall-clock asserts. Modelled on BinaryGardensRegressionGoldenTests (feature 508).
import Foundation
import Testing
import VisualCoreMath
@testable import MyceliumArchitectCore

/// File-private helpers of the golden tests, kept in one namespace so no name collides with other files of the target.
private enum GoldenSupport {
    /// The pinned golden file, found from this file (…/MyceliumArchitect/CoreTests/ → ../golden-frames.json).
    static let file: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("golden-frames.json", isDirectory: false)

    /// The repository's witness directory, found from this file (five levels up: CoreTests, MyceliumArchitect, the
    /// package, Packages).
    static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/mycelium-architect/levels", isDirectory: true)

    /// Whether this run may rewrite the pinned file.
    static var writing: Bool {
        ProcessInfo.processInfo.environment[MyceliumArchitectGolden.writeSwitch] == "1"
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

    /// The 24 described palette colours in declaration order.
    static let colourNames: [String] = [
        "cave", "caveTop", "spore", "floor", "grid", "site", "toxin", "rock", "veinCopper", "blocker", "ring",
        "nutrient", "emerald", "sprout", "cap", "capClosed", "capOpen", "gaugePlate", "weight", "limit", "actionsLit",
        "actionsUnlit", "broken", "glow",
    ]

    /// The 24 material names in code order.
    static let materialNames: [String] = [
        "backdrop", "floor", "grid", "site", "toxin", "rock", "blocker", "nutrient", "nutrientConsumed", "vein",
        "bloom", "sprout", "root", "terminalClosed", "terminalOpen", "gaugePlate", "weightFill", "limitTick",
        "pipFilled", "pipHollow", "actionsLit", "actionsUnlit", "fuzz", "spore",
    ]

    /// The count keys of a description, in the comparison's order.
    static let countKeys: [String] = [
        "sites", "rocks", "toxins", "fixedNutrients", "placedNutrients", "blockers", "seeds", "grownCells", "blooms",
        "openTerminals", "actionsBarsLit", "actionsBars", "terminalPipsLit", "terminalPips", "broken",
    ]

    /// The value keys of a description, in the comparison's order.
    static let valueKeys: [String] = ["shownPulse", "pulsesRun", "weight", "weightLimit", "actionsLeft"]

    /// The stored witness of level `number`.
    static func witness(_ number: Int) throws -> MyceliumArchitectWitness {
        let name: String = String(format: "%03d", number) + ".witness.json"
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(name))
        return try JSONDecoder().decode(MyceliumArchitectWitness.self, from: data)
    }

    /// The stored witness's arrangement actions of level `number`: its actions, which end with the run, without the
    /// run.
    static func witnessChanges(_ number: Int) throws -> [MyceliumArchitectAction] {
        let stored: MyceliumArchitectWitness = try witness(number)
        #expect(stored.actions.last == .run, "witness \(number) does not end with the run")
        var changes: [MyceliumArchitectAction] = []
        for action in stored.actions where action != .run { changes.append(action) }
        return changes
    }

    /// The pinned file's bytes when it exists, else the current manifest.
    static func pinnedOrCurrent() throws -> Data {
        if FileManager.default.fileExists(atPath: file.path) { return try Data(contentsOf: file) }
        return try MyceliumArchitectGolden.manifest()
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
        let decoded: MyceliumArchitectGolden.Description = try JSONDecoder().decode(
            MyceliumArchitectGolden.Description.self, from: data)
        return try MyceliumArchitectGolden.hash(decoded)
    }

    /// The problem with the set of frame names in the manifest `data` (a missing or an unknown extra entry), or nil
    /// when it is exactly the golden set.
    static func nameProblem(_ data: Data) throws -> String? {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        var expected: Set<String> = []
        for frame in MyceliumArchitectGolden.frames { expected.insert(frame.name) }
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

    /// The manifest `data` with terminal position `index` of `frame`'s description moved by `dx`, `dy` quanta.
    static func movedTerminal(_ data: Data, frame: String, index: Int, dx: Int = 0, dy: Int = 0) throws -> Data {
        try edited(data, frame: frame) { description in
            var points: [Any] = try #require(description["terminals"] as? [Any])
            points[index] = try movedPoint(points[index], dx: dx, dy: dy)
            description["terminals"] = points
        }
    }

    /// The manifest `data` with the single position `key` (`root`, `firstSite`, `gaugeLeft`, `firstActionsBar`,
    /// `firstTerminalPip`) of `frame` moved by `dx`, `dy` quanta.
    static func movedSingle(_ data: Data, frame: String, key: String, dx: Int = 0, dy: Int = 0) throws -> Data {
        try edited(data, frame: frame) { description in
            description[key] = try movedPoint(description[key], dx: dx, dy: dy)
        }
    }

    /// The first golden frame (in the fixed order) whose pinned description has a terminal position that projects,
    /// and its 0-based index; nil when no frame has one.
    static func firstPlacedTerminal(_ data: Data) throws -> (frame: String, index: Int)? {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for golden in MyceliumArchitectGolden.frames {
            let entry: [String: Any] = try #require(frames[golden.name] as? [String: Any])
            let description: [String: Any] = try #require(entry["description"] as? [String: Any])
            let points: [Any] = try #require(description["terminals"] as? [Any])
            for (index, item) in points.enumerated() where item is [Int] { return (golden.name, index) }
        }
        return nil
    }

    /// The first golden frame (in the fixed order) whose pinned description has the single position `key` (not null).
    static func firstPlacedSingle(_ data: Data, key: String) throws -> String {
        let root: [String: Any] = try tree(data)
        let frames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for golden in MyceliumArchitectGolden.frames {
            let entry: [String: Any] = try #require(frames[golden.name] as? [String: Any])
            let description: [String: Any] = try #require(entry["description"] as? [String: Any])
            if description[key] is [Int] { return golden.name }
        }
        Issue.record("no golden frame has a placed \(key)")
        throw CancellationError()
    }

    /// The golden frame named `name`.
    static func frame(_ name: String) throws -> MyceliumArchitectGolden.Frame {
        for frame in MyceliumArchitectGolden.frames where frame.name == name { return frame }
        Issue.record("no golden frame \(name)")
        throw CancellationError()
    }

    /// The play `frame` shows: the level's fresh play with the frame's actions applied.
    static func play(_ frame: MyceliumArchitectGolden.Frame) throws -> MyceliumArchitectPlay {
        let level: MyceliumArchitectLevel = try MyceliumArchitectExperienceCore.level(number: frame.level)
        var play: MyceliumArchitectPlay = try MyceliumArchitectExperienceCore.freshPlay(of: level)
        for action in frame.actions { try play.apply(action, expecting: play.fingerprint) }
        return play
    }
}

/// The code-only golden frames of Mycelium Architect against the pinned file (see the file header).
@Suite struct MyceliumArchitectRegressionGoldenTests {
    /// The 17 frames, their order, unique names, levels, tiers, time, actions and shown pulses; each level frame
    /// applies all of its stored witness's arrangement actions (never the run) with the full growth shown; the hero
    /// frame applies the hero level's actions and shows the hero pulse; the failed frame applies the run alone.
    @Test func theGoldenSetIsFixed() throws {
        typealias Core = MyceliumArchitectExperienceCore
        let frames: [MyceliumArchitectGolden.Frame] = MyceliumArchitectGolden.frames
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
        #expect(MyceliumArchitectGolden.levels == levels)
        #expect(MyceliumArchitectGolden.width == 1_152)
        #expect(MyceliumArchitectGolden.height == 768)
        #expect(MyceliumArchitectGolden.schema == 1)
        #expect(MyceliumArchitectGolden.quantum == 8)
        #expect(MyceliumArchitectGolden.time == 0)
        #expect(MyceliumArchitectGolden.writeSwitch == "MYCELIUM_ARCHITECT_WRITE_GOLDEN")
        #expect(MyceliumArchitectGolden.colourNames == GoldenSupport.colourNames)
        try #require(frames.count == 17)
        var index: Int = 0
        for level in levels {
            let changes: [MyceliumArchitectAction] = try GoldenSupport.witnessChanges(level)
            #expect(!changes.isEmpty, "level \(level) witness has no arrangement action")
            #expect(Core.certifiedActions(level) == changes, "level \(level) certified plan is not the witness's")
            for tier in 0..<3 {
                let frame: MyceliumArchitectGolden.Frame = frames[index]
                #expect(frame.level == level)
                #expect(frame.tier == tier)
                #expect(frame.time == 0)
                #expect(frame.shownPulse == nil, "\(frame.name) does not show the full growth")
                #expect(frame.name == MyceliumArchitectGolden.name(level: level, tier: tier))
                #expect(frame.actions == changes, "\(frame.name) actions")
                #expect(!frame.actions.contains(.run), "\(frame.name) applies the run")
                index += 1
            }
        }
        let hero: MyceliumArchitectGolden.Frame = frames[15]
        #expect(hero.name == "hero")
        let heroLevel: Int = Core.levelNumber(forSeed: Core.manifestSeed)
        #expect(hero.level == heroLevel)
        #expect(hero.tier == 0)
        #expect(hero.time == 0)
        let heroChanges: [MyceliumArchitectAction] = try GoldenSupport.witnessChanges(heroLevel)
        #expect(hero.actions == heroChanges)
        #expect(!hero.actions.contains(.run), "hero applies the run")
        let heroPulse: Int = try #require(Core.heroPulse(heroLevel))
        #expect(hero.shownPulse == heroPulse, "hero pulse \(String(describing: hero.shownPulse))")
        // The hero scenario is the certified actions, then one shown pulse.
        #expect(Core.heroEntries.count == hero.actions.count + 1)
        let failed: MyceliumArchitectGolden.Frame = frames[16]
        #expect(failed.name == "failed")
        #expect(failed.level == 1 && failed.tier == 0 && failed.time == 0)
        #expect(failed.actions == [.run])
        #expect(failed.shownPulse == nil)
    }

    /// No action is applied for a level that cannot be generated.
    @Test func aLevelOutsideTheCatalogAppliesNoAction() {
        let outside: [Int] = [0, 101]
        for number in outside {
            #expect(MyceliumArchitectGolden.openActions(number).isEmpty, "level \(number) applies an action")
        }
    }

    /// Every level frame and the hero frame is still open: stage `playing`, no predicted failure, no preview, no
    /// inspected cell, the authored orbit, the actions bars partly spent, its pulse shown, and the run then wins it;
    /// the failed frame shows a failed play with every action left and at least one broken mark.
    @Test func everyFrameIsOpenAndTheRunWinsItButTheFailedOne() throws {
        for frame in MyceliumArchitectGolden.frames {
            let play: MyceliumArchitectPlay = try GoldenSupport.play(frame)
            let snapshot: MyceliumArchitectSceneSnapshot = try MyceliumArchitectGolden.snapshot(frame)
            #expect(snapshot.preview == nil, "\(frame.name) previews a change")
            #expect(snapshot.inspectedCell == nil, "\(frame.name) inspects a cell")
            #expect(snapshot.orbit == .authored, "\(frame.name) orbit")
            #expect(snapshot.time == 0)
            #expect(snapshot.levelNumber == frame.level)
            let pulse: Int = frame.shownPulse ?? play.report.pulsesRun
            #expect(snapshot.shownPulse == pulse, "\(frame.name) shown pulse \(snapshot.shownPulse)")
            if frame.name == "failed" {
                #expect(play.stage == .failed, "failed frame stage \(play.stage)")
                #expect(snapshot.failure != nil, "failed frame has no failure")
                #expect(snapshot.actionsLeft == snapshot.budget, "failed frame actions left")
                #expect(MyceliumArchitectGolden.brokenCount(snapshot) > 0, "failed frame draws nothing broken")
                continue
            }
            #expect(play.stage == .playing, "\(frame.name) stage \(play.stage)")
            #expect(snapshot.stage == .playing, "\(frame.name) snapshot stage \(snapshot.stage)")
            #expect(snapshot.failure == nil, "\(frame.name) predicts a failure")
            #expect(!snapshot.isWon, "\(frame.name) is won")
            #expect(snapshot.actionsLeft == snapshot.budget - frame.actions.count, "\(frame.name) actions left")
            #expect(snapshot.actionsLeft < snapshot.budget, "\(frame.name) no spent actions bar")
            var finished: MyceliumArchitectPlay = play
            try finished.apply(.run, expecting: finished.fingerprint)
            #expect(finished.stage == .won, "\(frame.name) the run does not win (\(finished.stage))")
        }
    }

    /// Every frame's description has the frame's identity and size, the root, one position per terminal, every one
    /// projecting, the gauge plate's left end, a first site exactly when the level has sites, a first actions bar
    /// exactly when the budget is positive, a first terminal pip, counts and values that match the snapshot, the Core's
    /// palette and the material enum's table.
    @Test func everyFrameDescribesItsSnapshot() throws {
        typealias G = MyceliumArchitectSceneGeometry
        for frame in MyceliumArchitectGolden.frames {
            let snapshot: MyceliumArchitectSceneSnapshot = try MyceliumArchitectGolden.snapshot(frame)
            let description: MyceliumArchitectGolden.Description = try MyceliumArchitectGolden.describe(frame)
            let level: MyceliumArchitectLevel = snapshot.level
            #expect(description.name == frame.name)
            #expect(description.level == frame.level)
            #expect(description.tier == frame.tier)
            #expect(description.width == 1_152 && description.height == 768 && description.quantum == 8)
            #expect(description.root != nil, "\(frame.name) root behind the eye")
            #expect(description.gaugeLeft != nil, "\(frame.name) gauge left end behind the eye")
            #expect(description.terminals.count == level.terminals.count, "\(frame.name) terminal points")
            for point in description.terminals { #expect(point != nil, "\(frame.name) terminal behind the eye") }
            let sites: Int = (level.sites ?? []).count
            #expect((description.firstSite == nil) == (sites == 0), "\(frame.name) first site")
            #expect((description.firstActionsBar == nil) == (snapshot.budget <= 0), "\(frame.name) first actions bar")
            #expect(description.firstTerminalPip != nil, "\(frame.name) first terminal pip")
            // The gauge's left end lies left of the first actions bar's centre and above it on the screen.
            if let left = description.gaugeLeft, let bar = description.firstActionsBar {
                #expect(left[0] < bar[0] && left[1] < bar[1], "\(frame.name) gauge left end against the actions bar")
            }
            let counts: MyceliumArchitectGolden.Counts = description.counts
            #expect(counts.sites == sites, "\(frame.name) sites")
            #expect(counts.rocks == level.rocks.count, "\(frame.name) rocks")
            #expect(counts.toxins == level.toxins.count, "\(frame.name) toxins")
            #expect(counts.fixedNutrients == level.fixedNutrients.count, "\(frame.name) fixed nutrients")
            #expect(counts.placedNutrients == snapshot.arrangement.nutrients.count, "\(frame.name) placed nutrients")
            #expect(counts.blockers == snapshot.arrangement.blockers.count, "\(frame.name) blockers")
            #expect(counts.seeds == snapshot.arrangement.seeds.count, "\(frame.name) seeds")
            var grown: Int = 0
            for index in snapshot.grown.indices where snapshot.grownPulses[index] <= snapshot.shownPulse { grown += 1 }
            #expect(counts.grownCells == grown, "\(frame.name) grown cells")
            #expect(counts.grownCells >= 1, "\(frame.name) no root drawn")
            #expect(counts.blooms == G.shownBlooms(snapshot).count, "\(frame.name) blooms")
            var reached: Int = 0
            for pulse in snapshot.terminalPulses {
                if let value = pulse, value <= snapshot.shownPulse { reached += 1 }
            }
            #expect(counts.openTerminals == reached, "\(frame.name) open terminals")
            #expect(counts.terminalPipsLit == reached, "\(frame.name) lit terminal pips")
            #expect(counts.terminalPips == level.terminals.count, "\(frame.name) terminal pips")
            #expect(counts.actionsBarsLit == G.litActions(snapshot), "\(frame.name) lit actions bars")
            #expect(counts.actionsBarsLit == snapshot.actionsLeft, "\(frame.name) lit actions against actions left")
            #expect(counts.actionsBars == max(snapshot.budget, 0), "\(frame.name) actions bars")
            if frame.name == "failed" {
                #expect(counts.broken > 0, "failed frame draws nothing broken")
            } else {
                #expect(counts.broken == 0, "\(frame.name) an open level draws nothing broken")
                #expect(counts.openTerminals == level.terminals.count, "\(frame.name) a terminal stays closed")
            }
            let values: MyceliumArchitectGolden.Values = description.values
            #expect(values.shownPulse == snapshot.shownPulse, "\(frame.name) shown pulse")
            #expect(values.pulsesRun == snapshot.pulsesRun, "\(frame.name) pulses run")
            #expect(values.weight == snapshot.totalWeight, "\(frame.name) weight")
            #expect(values.weightLimit == level.weightLimit, "\(frame.name) weight limit")
            #expect(values.actionsLeft == snapshot.actionsLeft, "\(frame.name) actions left")
            #expect(description.palette.count == 24)
            for name in MyceliumArchitectGolden.colourNames {
                let expected: [Int] = MyceliumArchitectGolden.colour(MyceliumArchitectGolden.paletteColour(name))
                #expect(description.palette[name] == expected, "\(frame.name) colour \(name)")
            }
            #expect(description.materials.count == 24, "\(frame.name) materials")
            for (index, entry) in description.materials.enumerated() {
                #expect(entry.code == index, "\(frame.name) material \(index) code")
                if index < GoldenSupport.materialNames.count {
                    #expect(entry.name == GoldenSupport.materialNames[index], "\(frame.name) material \(index) name")
                }
            }
        }
        // The palette's hex values are the 8-bit colours described.
        for entry in MyceliumArchitectPalette.all {
            let described: [Int] = MyceliumArchitectGolden.colour(entry.colour)
            let hex: String = String(format: "#%02X%02X%02X", described[0], described[1], described[2])
            #expect(hex == entry.hex, "colour \(entry.name) \(hex)")
        }
    }

    /// The tiers of one level share every position, count, value, colour and material; only their identity differs.
    @Test func tiersShareEveryPositionAndCount() throws {
        for level in MyceliumArchitectGolden.levels {
            var described: [MyceliumArchitectGolden.Description] = []
            for tier in 0..<3 {
                let name: String = MyceliumArchitectGolden.name(level: level, tier: tier)
                described.append(try MyceliumArchitectGolden.describe(try GoldenSupport.frame(name)))
            }
            try #require(described.count == 3)
            for tier in 1..<3 {
                let a: MyceliumArchitectGolden.Description = described[0]
                let b: MyceliumArchitectGolden.Description = described[tier]
                #expect(a.root == b.root && a.terminals == b.terminals && a.firstSite == b.firstSite
                        && a.gaugeLeft == b.gaugeLeft && a.firstActionsBar == b.firstActionsBar
                        && a.firstTerminalPip == b.firstTerminalPip, "level \(level) tier \(tier) positions")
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
        for frame in MyceliumArchitectGolden.frames {
            let first: Data = try MyceliumArchitectGolden.description(frame)
            let second: Data = try MyceliumArchitectGolden.description(frame)
            #expect(first == second, "\(frame.name) description differs between runs")
            let digest: String = try MyceliumArchitectGolden.digest(frame)
            #expect(digest.count == 64)
            #expect(digest == StableHash.sha256Hex(Array(first)))
        }
        let manifest: Data = try MyceliumArchitectGolden.manifest()
        let again: Data = try MyceliumArchitectGolden.manifest()
        #expect(manifest == again)
    }

    /// Every frame matches the pinned file, which has schema 1, exactly the 17 frame names and equals `manifest()` for
    /// the current code; the file is written only with MYCELIUM_ARCHITECT_WRITE_GOLDEN=1 (the regeneration hook).
    @Test func everyFrameMatchesThePinnedFile() throws {
        let file: URL = GoldenSupport.file
        let before: Data? = FileManager.default.fileExists(atPath: file.path) ? try Data(contentsOf: file) : nil
        if GoldenSupport.writing {
            let written: Bool = try MyceliumArchitectGolden.writeIfRequested(to: file)
            #expect(written)
            let manifest: Data = try MyceliumArchitectGolden.manifest()
            let onDisk: Data = try Data(contentsOf: file)
            #expect(onDisk == manifest, "the written file is not MyceliumArchitectGolden.manifest()")
        }
        guard FileManager.default.fileExists(atPath: file.path) else {
            Issue.record("""
                \(file.path) is missing; review the visuals and run with MYCELIUM_ARCHITECT_WRITE_GOLDEN=1 \
                swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitectRegressionGoldenTests
                """)
            return
        }
        let pinned: Data = try Data(contentsOf: file)
        let decoded: MyceliumArchitectGolden.Manifest = try JSONDecoder().decode(
            MyceliumArchitectGolden.Manifest.self, from: pinned)
        #expect(decoded.schema == 1)
        #expect(decoded.frames.keys.sorted() == GoldenSupport.expectedNames.sorted())
        let nameProblem: String? = try GoldenSupport.nameProblem(pinned)
        #expect(nameProblem == nil, "\(nameProblem ?? "")")
        let current: MyceliumArchitectGolden.Manifest = try JSONDecoder().decode(
            MyceliumArchitectGolden.Manifest.self, from: try MyceliumArchitectGolden.manifest())
        #expect(current == decoded, "golden-frames.json is not manifest() for the current code")
        for frame in MyceliumArchitectGolden.frames {
            let result: String? = try MyceliumArchitectGolden.compare(frame, pinned: pinned)
            #expect(result == nil, "\(result ?? "")")
            let entry: MyceliumArchitectGolden.Entry = try #require(decoded.frames[frame.name])
            let recomputed: Data = try MyceliumArchitectGolden.description(frame)
            let pinnedDescription: Data = try MyceliumArchitectGolden.encoder.encode(entry.description)
            #expect(recomputed == pinnedDescription, "\(frame.name) description")
            let digest: String = try MyceliumArchitectGolden.digest(frame)
            #expect(entry.digest == digest, "\(frame.name) digest")
        }
        if !GoldenSupport.writing {
            // Without the switch the comparison never rewrites the file.
            let after: Data = try Data(contentsOf: file)
            #expect(after == before, "golden-frames.json changed without MYCELIUM_ARCHITECT_WRITE_GOLDEN=1")
        }
    }

    /// `writeIfRequested` writes nothing without the switch (absent, empty or not "1") and writes exactly the manifest
    /// with it; exercised on a temporary file, never the pinned one.
    @Test func theFileIsWrittenOnlyWithTheSwitch() throws {
        let directory: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("mycelium-architect-golden-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let target: URL = directory.appendingPathComponent("golden-frames.json", isDirectory: false)
        let refusals: [[String: String]] = [
            [:], ["MYCELIUM_ARCHITECT_WRITE_GOLDEN": "0"], ["MYCELIUM_ARCHITECT_WRITE_GOLDEN": ""],
            ["MYCELIUM_ARCHITECT_WRITE_GOLDEN": "true"], ["BINARY_GARDENS_WRITE_GOLDEN": "1"],
        ]
        for environment in refusals {
            let written: Bool = try MyceliumArchitectGolden.writeIfRequested(to: target, environment: environment)
            #expect(!written, "written with \(environment)")
            #expect(!FileManager.default.fileExists(atPath: target.path), "file created with \(environment)")
        }
        let existing: Data = Data("an existing file".utf8)
        try existing.write(to: target)
        let refused: Bool = try MyceliumArchitectGolden.writeIfRequested(to: target, environment: [:])
        #expect(!refused)
        let untouched: Data = try Data(contentsOf: target)
        #expect(untouched == existing, "an existing file was touched without the switch")
        let written: Bool = try MyceliumArchitectGolden.writeIfRequested(
            to: target, environment: ["MYCELIUM_ARCHITECT_WRITE_GOLDEN": "1"])
        #expect(written)
        let rewritten: Data = try Data(contentsOf: target)
        let manifest: Data = try MyceliumArchitectGolden.manifest()
        #expect(rewritten == manifest)
    }

    /// Each pinned digest is the digest of its pinned description.
    @Test func everyPinnedDigestIsTheDigestOfItsDescription() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let root: [String: Any] = try GoldenSupport.tree(data)
        let pinnedFrames: [String: Any] = try #require(root["frames"] as? [String: Any])
        for frame in MyceliumArchitectGolden.frames {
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
        let first: MyceliumArchitectGolden.Frame = try GoldenSupport.frame("level-01-tier-0")

        let garbage: Data = Data("not a manifest".utf8)
        let unreadable: String? = try MyceliumArchitectGolden.compare(first, pinned: garbage)
        #expect(unreadable == "golden-frames.json is unreadable")

        let empty: String? = try MyceliumArchitectGolden.compare(first, pinned: Data())
        #expect(empty == "golden-frames.json is unreadable")

        let schemas: [Int] = [0, 2]
        for value in schemas {
            var root: [String: Any] = try GoldenSupport.tree(data)
            root["schema"] = value
            let schema: String? = try MyceliumArchitectGolden.compare(first, pinned: try GoldenSupport.bytes(root))
            #expect(schema == "golden-frames.json has schema \(value), not 1", "\(schema ?? "nil")")
        }

        var incomplete: [String: Any] = try GoldenSupport.tree(data)
        var frames: [String: Any] = try #require(incomplete["frames"] as? [String: Any])
        frames.removeValue(forKey: "level-41-tier-1")
        incomplete["frames"] = frames
        let shortened: Data = try GoldenSupport.bytes(incomplete)
        let missing: String? = try MyceliumArchitectGolden.compare(try GoldenSupport.frame("level-41-tier-1"),
                                                                   pinned: shortened)
        #expect(missing == "golden-frames.json has no frame level-41-tier-1")
        let other: String? = try MyceliumArchitectGolden.compare(first, pinned: shortened)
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
        let renamed: String? = try MyceliumArchitectGolden.compare(try GoldenSupport.frame("failed"),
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
        let identityResult: String? = try MyceliumArchitectGolden.compare(
            try GoldenSupport.frame("level-81-tier-0"), pinned: identity)
        #expect(identityResult?.hasPrefix("level-81-tier-0: identity differs") == true, "\(identityResult ?? "nil")")
        let identityKeys: [String] = ["level", "tier"]
        for key in identityKeys {
            let shiftedIdentity: String? = try MyceliumArchitectGolden.compare(
                try GoldenSupport.frame("level-21-tier-0"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-0", key: key, by: 1))
            #expect(shiftedIdentity?.hasPrefix("level-21-tier-0: identity differs") == true,
                    "\(key): \(shiftedIdentity ?? "nil")")
        }

        // A changed frame size is named.
        let sizeKeys: [String] = ["width", "height", "quantum"]
        for key in sizeKeys {
            let size: String? = try MyceliumArchitectGolden.compare(
                try GoldenSupport.frame("level-21-tier-2"),
                pinned: try GoldenSupport.shifted(data, frame: "level-21-tier-2", key: key, by: 1))
            #expect(size == "level-21-tier-2: size differs", "\(key): \(size ?? "nil")")
        }

        // An unknown frame (not in the golden set) is named.
        let unknown: MyceliumArchitectGolden.Frame = MyceliumArchitectGolden.Frame(
            name: "level-02-tier-0", level: 2, tier: 0, time: 0, actions: [], shownPulse: nil)
        let unknownResult: String? = try MyceliumArchitectGolden.compare(unknown, pinned: data)
        #expect(unknownResult == "golden-frames.json has no frame level-02-tier-0")
    }

    /// The root, the first site, the gauge plate's left end, the first actions bar, the first terminal pip or a
    /// terminal moved by two quanta fails naming the frame; one quantum passes; a removed terminal point is named as a
    /// different number of points.
    @Test func positionChangesBeyondOneQuantumAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let singles: [String] = ["root", "firstSite", "gaugeLeft", "firstActionsBar", "firstTerminalPip"]
        let singleWords: [String] = ["root", "first site", "gauge left end", "first actions bar", "first terminal pip"]
        for (keyIndex, key) in singles.enumerated() {
            let name: String = try GoldenSupport.firstPlacedSingle(data, key: key)
            let frame: MyceliumArchitectGolden.Frame = try GoldenSupport.frame(name)
            let word: String = singleWords[keyIndex]
            let far: String? = try MyceliumArchitectGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: key, dx: -2))
            #expect(far?.hasPrefix("\(name): \(word) at ") == true, "\(key): \(far ?? "nil")")
            let farY: String? = try MyceliumArchitectGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: key, dy: 2))
            #expect(farY?.hasPrefix("\(name): \(word) at ") == true, "\(key): \(farY ?? "nil")")
            let near: String? = try MyceliumArchitectGolden.compare(
                frame, pinned: try GoldenSupport.movedSingle(data, frame: name, key: key, dx: 1, dy: -1))
            #expect(near == nil, "\(key): \(near ?? "")")
        }

        let placed: (frame: String, index: Int) = try #require(
            try GoldenSupport.firstPlacedTerminal(data), "no frame has a terminal position")
        let name: String = placed.frame
        let index: Int = placed.index
        let frame: MyceliumArchitectGolden.Frame = try GoldenSupport.frame(name)
        let far: String? = try MyceliumArchitectGolden.compare(
            frame, pinned: try GoldenSupport.movedTerminal(data, frame: name, index: index, dx: 2))
        #expect(far?.hasPrefix("\(name): terminal \(index) at ") == true, "\(far ?? "nil")")
        let farY: String? = try MyceliumArchitectGolden.compare(
            frame, pinned: try GoldenSupport.movedTerminal(data, frame: name, index: index, dy: -2))
        #expect(farY?.hasPrefix("\(name): terminal \(index) at ") == true, "\(farY ?? "nil")")
        let near: String? = try MyceliumArchitectGolden.compare(
            frame, pinned: try GoldenSupport.movedTerminal(data, frame: name, index: index, dx: 1, dy: 1))
        #expect(near == nil, "\(near ?? "")")
        let fewer: Data = try GoldenSupport.edited(data, frame: name) { description in
            var points: [Any] = try #require(description["terminals"] as? [Any])
            points.removeLast()
            description["terminals"] = points
        }
        let fewerResult: String? = try MyceliumArchitectGolden.compare(frame, pinned: fewer)
        #expect(fewerResult?.hasPrefix("\(name): ") == true, "\(fewerResult ?? "nil")")
        #expect(fewerResult?.contains("terminal points, pinned") == true, "\(fewerResult ?? "nil")")
    }

    /// A changed colour, count or value (naming it) or material entry fails naming the frame.
    @Test func colourCountValueAndMaterialChangesAreCaught() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let name: String = "level-41-tier-2"
        let frame: MyceliumArchitectGolden.Frame = try GoldenSupport.frame(name)

        for colourName in MyceliumArchitectGolden.colourNames {
            let palette: Data = try GoldenSupport.edited(data, frame: name) { description in
                var colours: [String: Any] = try #require(description["palette"] as? [String: Any])
                var colour: [Int] = try #require(colours[colourName] as? [Int])
                try #require(colour.count == 3)
                colour[1] = colour[1] == 255 ? 254 : colour[1] + 1
                colours[colourName] = colour
                description["palette"] = colours
            }
            let paletteResult: String? = try MyceliumArchitectGolden.compare(frame, pinned: palette)
            #expect(paletteResult == "\(name): colour \(colourName) differs", "\(paletteResult ?? "nil")")
        }

        for key in GoldenSupport.countKeys {
            let counts: String? = try MyceliumArchitectGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "counts", field: key, by: 1))
            #expect(counts?.hasPrefix("\(name): count \(key) ") == true, "\(key): \(counts ?? "nil")")
        }
        for key in GoldenSupport.valueKeys {
            let values: String? = try MyceliumArchitectGolden.compare(
                frame, pinned: try GoldenSupport.shiftedNested(data, frame: name, group: "values", field: key, by: 1))
            #expect(values?.hasPrefix("\(name): value \(key) ") == true, "\(key): \(values ?? "nil")")
        }

        // A material entry with another code or name, an added entry and a removed entry are named.
        let shiftedCode: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            var item: [String: Any] = try #require(list[17] as? [String: Any])
            let code: Int = try #require(item["code"] as? Int)
            item["code"] = code + 1
            list[17] = item
            description["materials"] = list
        }
        let shiftedResult: String? = try MyceliumArchitectGolden.compare(frame, pinned: shiftedCode)
        #expect(shiftedResult?.hasPrefix("\(name): material 17 is ") == true, "\(shiftedResult ?? "nil")")
        let renamed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            var item: [String: Any] = try #require(list[23] as? [String: Any])
            item["name"] = "changed"
            list[23] = item
            description["materials"] = list
        }
        let renamedResult: String? = try MyceliumArchitectGolden.compare(frame, pinned: renamed)
        #expect(renamedResult?.hasPrefix("\(name): material 23 is ") == true, "\(renamedResult ?? "nil")")
        let added: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            let extra: [String: Any] = ["code": 24, "name": "extra"]
            list.append(extra)
            description["materials"] = list
        }
        let addedResult: String? = try MyceliumArchitectGolden.compare(frame, pinned: added)
        #expect(addedResult == "\(name): 24 materials, pinned 25", "\(addedResult ?? "nil")")
        let removed: Data = try GoldenSupport.edited(data, frame: name) { description in
            var list: [Any] = try #require(description["materials"] as? [Any])
            list.removeLast()
            description["materials"] = list
        }
        let removedResult: String? = try MyceliumArchitectGolden.compare(frame, pinned: removed)
        #expect(removedResult == "\(name): 24 materials, pinned 23", "\(removedResult ?? "nil")")
    }

    /// A hand-edited description that kept its old digest is refused, naming the frame.
    @Test func aHandEditedDescriptionWithItsOldDigestIsRefused() throws {
        let data: Data = try GoldenSupport.pinnedOrCurrent()
        let edited: Data = try GoldenSupport.edited(data, frame: "hero", redigest: false) { description in
            var counts: [String: Any] = try #require(description["counts"] as? [String: Any])
            counts["actionsBars"] = 99
            description["counts"] = counts
        }
        let message: String? = try MyceliumArchitectGolden.compare(try GoldenSupport.frame("hero"), pinned: edited)
        #expect(message == "golden-frames.json entry hero: the digest does not match its description",
                "\(message ?? "nil")")

        let moved: Data = try GoldenSupport.edited(data, frame: "failed", redigest: false) { description in
            if let point = description["root"] as? [Int], point.count == 2 {
                description["root"] = [point[0] + 1, point[1]]
            } else {
                description["root"] = [0, 0]
            }
        }
        let movedMessage: String? = try MyceliumArchitectGolden.compare(try GoldenSupport.frame("failed"),
                                                                        pinned: moved)
        #expect(movedMessage == "golden-frames.json entry failed: the digest does not match its description",
                "\(movedMessage ?? "nil")")
    }
}
