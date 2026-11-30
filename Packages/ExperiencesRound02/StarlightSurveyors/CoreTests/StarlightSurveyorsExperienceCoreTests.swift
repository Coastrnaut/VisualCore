// StarlightSurveyorsExperienceCoreTests — feature 543 (R02-G25-03) T-R02G2503-002 (FR-R02G2503-003, 004, 005, 008, 009;
// SC-R02G2503-002, 004; clarifications Q2, Q3, Q4; research R3, R11–R13, R16). The adapter of Starlight Surveyors'
// kernel to the shared experience contract: the eight controls with their declared ranges (axis 0 … 2, step −1 … 1);
// every control accepted and refused as stated (the engine's range and count refusals, `r02-g25.not-whole`,
// `r02-g25.step` without touching the kernel, the kernel's `r02-g25.action`, `r02-g25.budget` and `r02-g25.stage`);
// the digest (domain `r02-g25.starlight-surveyors.v1`: level number and play fingerprint) unchanged across 200 seeded
// snapshots (seed 2_543) under tier changes, time steps and crystal-fraction changes, every snapshot's report, sky,
// drawn and ghost pairs, held lenses and constellation lines equal to the kernel's, and the sky helper equal to the
// kernel's pair report (u, v, projected, inside-viewport) for every star of every snapshot; the crystal fraction after
// a won commit, a failed commit, undo, `level.next`, reset and restore (research R11); the palette of clarification Q2
// and the tiers of Q3; snapshot schema 1 `{level, records}` restored through the kernel's replay (reset to the
// neighbouring seed 2_548's opening), damaged payloads refused; the table of certified candidates equal to what the
// generator skips (recomputed in 20 groups of 5) and the pinned catalog digest of R02-G25-02 over the levels it names;
// level 1 won through the controls by its witness plan; the scenario manifest (standard scenarios, `full-playthrough`,
// `hero`, R2-G25-QA-001 … 080 and three fixtures, 94 in all) valid, equal to the committed `scenario-manifest.json`
// (`UPDATE_SCENARIO_MANIFEST=1` rewrites it) and its digests, results and outcomes equal to what `ExperienceEngine`
// gives, every acceptance row ending in the state of its command. Host-run (`swift test`); explicit types, plain loops
// (CI type-check rule); no wall-clock assertion. Modelled on `CrystalQuarryExperienceCoreTests` (feature 533).
// Feature 545 (R02-G25-05) T-R02G2505-004 (clarification Q5): schema 2 `{level, mode, progress, records, tutorial}` and
// digest v2, thirteen controls, `level.next` to the next open level (no wrap; `r02-g25.locked` when none); the
// progression itself is tested in `StarlightSurveyorsProgressionCoreTests`.
// Feature 547 (R02-G25-07) T-R02G2507-003 (clarification Q5): schema 3 `{level, mode, progress, records, sound,
// tutorial}` and digest v3, seventeen controls (the manifest's control list among them); a win records its winning
// trace (digested); the replay controls and their codes (`r02-g25.no-replay`, `r02-g25.replay-end`, `r02-g25.replay`),
// the hint nil and only `tutorial.dismiss` and `settings.sound` allowed beside them during replay; a replay saved
// mid-way restores while a changed, reordered, unlock-, undo- or redo-carrying one or one naming another level is
// refused `damaged`; reconciliation on restore (dropped results counted, never digested or compared, a replay whose
// result is gone back to campaign or the frontier); the sound setting (saved and compared, not digested); migrations
// 2 → 3 and 1 → 3. Seed 5_470.
import Foundation
@testable import StarlightSurveyorsCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreSimulation

/// The id of the experience.
private let coreID: ExperienceID = ExperienceID(rawValue: StarlightSurveyorsExperienceCore.experienceID)!

/// The pinned catalog digest of R02-G25-02.
private let pinnedCatalogDigest: String = "c96489928486697434c08de96a6e22bfac4267aa47fdb4d39cd6c81ae3696e53"

/// The digest of `core` as the engine writes it.
private func digest(of core: StarlightSurveyorsExperienceCore) throws -> String {
    var builder: DigestBuilder = DigestBuilder(domain: coreID.rawValue)
    try core.writeDigest(into: &builder)
    return builder.finish().hex
}

#if DEBUG || VISUALCORE_AUTOMATION
/// The manifest, built once per test process (it certifies 80 levels and more).
private let builtManifest: ScenarioManifest = StarlightSurveyorsExperienceCore.manifest(for: coreID)
#endif

@Suite struct StarlightSurveyorsExperienceCoreTests {
    typealias Core = StarlightSurveyorsExperienceCore
    typealias Snapshot = StarlightSurveyorsSceneSnapshot

    /// The seed of every seeded test of this feature.
    static let seed: UInt64 = 2_543
    /// The neighbouring seed of this feature.
    static let neighbourSeed: UInt64 = 2_548

    /// The opening of level `number`.
    static func core(_ number: Int) throws -> Core { try Core.opening(number: number) }

    /// `core` after `control` with `values`, which must be accepted.
    static func accepted(_ core: Core, _ control: String, _ values: [Double] = []) -> Core {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        #expect(result.isAccepted, "\(control) \(values): \(result.code)")
        return next
    }

    /// `core` after the kernel action `action`, which must be accepted.
    static func accepted(_ core: Core, _ action: StarlightSurveyorsAction) -> Core {
        let scripted: ScriptedAction = Core.scripted(action)
        return accepted(core, scripted.control, scripted.values)
    }

    /// The code `core` gives `control` with `values`; checks that a refusal changes nothing, the crystal state
    /// included.
    static func code(_ core: Core, _ control: String, _ values: [Double] = []) throws -> String {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        if !result.isAccepted {
            #expect(next == core && next.committedAt == core.committedAt, "\(control) \(values) changed the state")
            #expect(next.crystalSettled == core.crystalSettled, "\(control) \(values) changed the crystal state")
            #expect(next.play.records == core.play.records, "\(control) \(values) recorded something")
            #expect(try digest(of: next) == digest(of: core))
        }
        return result.code
    }

    /// The opening of level 1 after its witness plan (not committed).
    static func planned() throws -> Core {
        var core: Core = try Self.core(1)
        for action in Core.certifiedActions(1) { core = Self.accepted(core, action) }
        return core
    }

    @Test func theSeventeenControlsAreDeclaredWithTheirRanges() {
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Core.actionIDs && ids.count == 17)
        #expect(ids == ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock", "alignment.commit",
                        "play.undo", "play.redo", "level.next", "level.select", "mode.daily", "mode.practice",
                        "mode.campaign", "tutorial.dismiss", "replay.start", "replay.step", "replay.stop",
                        "settings.sound"])
        #expect(Core.experienceID == "r02-g25.starlight-surveyors" && Core.schemaVersion == 3)
        #expect(Core.digestDomain == "r02-g25.starlight-surveyors.v3")
        #expect(StarlightSurveyorsExperienceRule.noReplay == "r02-g25.no-replay")
        #expect(StarlightSurveyorsExperienceRule.replayEnd == "r02-g25.replay-end")
        #expect(StarlightSurveyorsExperienceRule.replay == "r02-g25.replay")
        #expect(Core.soundRange == 0...1)
        #expect(Core.replayControls == ["replay.start", "replay.step", "replay.stop", "tutorial.dismiss",
                                        "settings.sound"])
        #expect(StarlightSurveyorsExperienceRule.notWhole == "r02-g25.not-whole")
        #expect(StarlightSurveyorsExperienceRule.step == "r02-g25.step")
        #expect(Core.axisRange == 0...2 && Core.stepRange == -1...1 && Core.crystalSeconds == 0.5)
        for control in Core.controls {
            switch control.id {
            case "gimbal.turn":
                #expect(control.ranges == [0...2, -1...1], "\(control.id)")
            case "zoom.step":
                #expect(control.ranges == [-1...1], "\(control.id)")
            case "level.select", "replay.start":
                #expect(control.ranges == [1...100], "\(control.id)")
            case "settings.sound":
                #expect(control.ranges == [0...1], "\(control.id)")
            case "mode.daily":
                #expect(control.ranges == [1...9999, 1...12, 1...31], "\(control.id)")
            default:
                #expect(control.ranges.isEmpty, "\(control.id)")
            }
        }
        // Three quality tiers, best first, named as the scene's tiers (clarification Q3, research R13).
        #expect(Core.qualityTiers == 3)
        let profile: QualityProfile = Core.qualityProfile
        var names: [String] = []
        for level in profile.levels { names.append(level.name) }
        #expect(names == ["level-0", "level-1", "level-2"])
        var tierNames: [String] = []
        for tier in StarlightSurveyorsTier.all { tierNames.append(tier.name) }
        #expect(tierNames == names)
        #expect(profile.levels[0].elementShare == 1 && profile.levels[1].elementShare == 0.5)
        #expect(profile.levels[2].elementShare == 0 && profile.levels[2].effectPasses == 0)
        #expect(profile.levels[0].iterationShare == 1 && profile.levels[1].iterationShare == 0.5)
        #expect(profile.levels[2].iterationShare == 0.25 && profile.levels[0].effectPasses == 2)
        #expect(profile.levels[1].effectPasses == 1)
        var rings: [Int] = []
        var ringSides: [Int] = []
        var tubes: [Int] = []
        var tubeSides: [Int] = []
        var sparkle: [Int] = []
        var dust: [Int] = []
        var glow: [Int] = []
        var detail: [Bool] = []
        var indices: [Int] = []
        for tier in StarlightSurveyorsTier.all {
            rings.append(tier.ringSegments)
            ringSides.append(tier.ringSides)
            tubes.append(tier.tubeSegments)
            tubeSides.append(tier.tubeSides)
            sparkle.append(tier.sparkle)
            dust.append(tier.dust)
            glow.append(tier.glowShells)
            detail.append(tier.starDetail)
            indices.append(tier.index)
        }
        #expect(rings == [96, 48, 24] && ringSides == [12, 6, 4] && tubes == [24, 12, 6] && tubeSides == [8, 6, 3])
        #expect(sparkle == [48, 24, 0] && dust == [64, 32, 0] && glow == [2, 1, 0] && indices == [0, 1, 2])
        #expect(detail == [true, true, false])
        #expect(StarlightSurveyorsTier.of(-1) == StarlightSurveyorsTier.all[0])
        #expect(StarlightSurveyorsTier.of(7).index == 2)
        // The palette of clarification Q2, in its order.
        #expect(StarlightSurveyorsPalette.hex == ["#03050C", "#10162B", "#E9E4F7", "#D4A443", "#0B1022"])
        #expect(StarlightSurveyorsPalette.all.count == 26)
        let expected: [String] = [
            "#0B1022", "#03050C", "#9AA6D6", "#D4A443", "#7A5A1E", "#FFE3A1", "#10162B", "#2A3150", "#8FA8D0",
            "#D8F4FF", "#E9E4F7", "#F4EEFC", "#FFE7A8", "#FFC86B", "#6F7896", "#B9B2E0", "#5B6488", "#121829",
            "#E0E6EE", "#D4A443", "#FFE3A1", "#2A3048", "#E8C26A", "#2A2E38", "#C34CFF", "#FFF4DC",
        ]
        for (index, entry) in StarlightSurveyorsPalette.all.enumerated() {
            #expect(entry.hex == expected[index], "\(entry.name)")
            let scanner: Scanner = Scanner(string: String(entry.hex.dropFirst()))
            var value: UInt64 = 0
            #expect(scanner.scanHexInt64(&value))
            let red: Double = Double((value >> 16) & 0xFF) / 255
            let green: Double = Double((value >> 8) & 0xFF) / 255
            let blue: Double = Double(value & 0xFF) / 255
            #expect(entry.colour.x == red && entry.colour.y == green && entry.colour.z == blue, "\(entry.name)")
            #expect(entry.colour.w == 1, "\(entry.name)")
        }
    }

    @Test func everyControlIsAcceptedAsStated() throws {
        let opening: Core = try Self.core(1)
        let level: StarlightSurveyorsLevel = opening.play.level
        let start: StarlightSurveyorsPose = level.start
        #expect(opening.levelNumber == 1 && opening.play.stage == .playing && opening.play.actionsSpent == 0)
        #expect(opening.play.pose == start && opening.crystalFraction(time: 5, reduceMotion: true) == 0)
        #expect(level.turnable == [.x, .z] && level.zooms == [8, 10] && start.zoom == 10 && level.budget == 9)
        // Turns and zooms spend one action each.
        var core: Core = Self.accepted(opening, "gimbal.turn", [0, 1])
        #expect(core.play.pose.x == (start.x + 1) % 72 && core.play.actionsSpent == 1)
        core = Self.accepted(core, "gimbal.turn", [2, -1])
        #expect(core.play.pose.z == (start.z + 71) % 72 && core.play.actionsSpent == 2)
        core = Self.accepted(core, "zoom.step", [-1])
        #expect(core.play.pose.zoom == 8 && core.play.actionsSpent == 3)
        core = Self.accepted(core, "zoom.step", [1])
        #expect(core.play.pose.zoom == 10 && core.play.actionsSpent == 4)
        // Lock and unlock spend nothing and refund nothing.
        core = Self.accepted(core, "checkpoint.lock")
        #expect(core.play.locks == [core.play.pose] && core.play.actionsSpent == 4)
        core = Self.accepted(core, "checkpoint.unlock")
        #expect(core.play.locks.isEmpty && core.play.actionsSpent == 4)
        core = Self.accepted(core, "play.undo")
        #expect(core.play.locks.count == 1)
        core = Self.accepted(core, "play.redo")
        #expect(core.play.locks.isEmpty)
        // The commit wins with level 1's witness plan.
        let plan: [StarlightSurveyorsAction] = Core.certifiedActions(1)
        #expect(plan == [.turn(.x, .up), .turn(.z, .down), .zoom(.down), .lock])
        let planned: Core = try Self.planned()
        #expect(planned.play.report.wins && planned.outcome == nil)
        let won: Core = Self.accepted(planned, "alignment.commit")
        #expect(won.play.stage == .won && won.outcome?.code == Core.wonCode && won.play.actionsSpent == 3)
        // The next level (opened by the campaign win), a fresh play; since feature 545 no wrap from 100 to 1.
        let next: Core = Self.accepted(won, "level.next")
        #expect(next.levelNumber == 2 && next.play.actionsSpent == 0 && next.play.stage == .playing)
        #expect(next.outcome == nil && next.play.locks.isEmpty && next.play.pose == next.play.level.start)
        #expect(try Self.code(try Self.core(100), "level.next") == "action.rule.r02-g25.locked")
        // A reset returns to the opening.
        var reset: Core = next
        reset.reset()
        let resetDigest: String = try digest(of: reset)
        let openingDigest: String = try digest(of: opening)
        #expect(reset == opening && resetDigest == openingDigest)
    }

    @Test func everyControlIsRefusedAsStated() throws {
        let opening: Core = try Self.core(1)
        let level: StarlightSurveyorsLevel = opening.play.level
        let outOfRange: String = "action.out-of-range"
        let wrongCount: String = "action.wrong-value-count"
        let notWhole: String = "action.rule.r02-g25.not-whole"
        let step: String = "action.rule.r02-g25.step"
        let kernel: String = "action.rule.r02-g25.action"
        let stage: String = "action.rule.r02-g25.stage"
        let budget: String = "action.rule.r02-g25.budget"
        // Outside the declared ranges, non-finite values and wrong counts: refused before the kernel.
        let ranged: [(String, [Double])] = [
            ("gimbal.turn", [3, 1]), ("gimbal.turn", [-1, 1]), ("gimbal.turn", [0, 2]), ("gimbal.turn", [0, -2]),
            ("gimbal.turn", [1, 18]), ("zoom.step", [2]), ("zoom.step", [-2]),
        ]
        for (control, values) in ranged {
            #expect(try Self.code(opening, control, values) == outOfRange, "\(control) \(values)")
        }
        #expect(try Self.code(opening, "zoom.step", [Double.nan]) != "accepted")
        #expect(try Self.code(opening, "gimbal.turn", [Double.infinity, 1]) != "accepted")
        let counted: [(String, [Double])] = [
            ("gimbal.turn", []), ("gimbal.turn", [1]), ("gimbal.turn", [0, 1, 1]), ("zoom.step", []),
            ("zoom.step", [1, 1]), ("checkpoint.lock", [1]), ("checkpoint.unlock", [1]), ("alignment.commit", [1]),
            ("play.undo", [1]), ("play.redo", [1]), ("level.next", [1]),
        ]
        for (control, values) in counted {
            #expect(try Self.code(opening, control, values) == wrongCount, "\(control) \(values)")
        }
        // Fractions and steps of 0: the adapter's own codes, the kernel untouched.
        let fractions: [(String, [Double])] = [
            ("gimbal.turn", [0.5, 1]), ("gimbal.turn", [2, -0.5]), ("zoom.step", [0.5]), ("zoom.step", [-0.25]),
        ]
        for (control, values) in fractions {
            #expect(try Self.code(opening, control, values) == notWhole, "\(control) \(values)")
        }
        for axis in 0...2 {
            #expect(try Self.code(opening, "gimbal.turn", [Double(axis), 0]) == step, "axis \(axis)")
        }
        #expect(try Self.code(opening, "zoom.step", [0]) == step)
        // The kernel's own refusals: the fixed gimbal y, a zoom past the largest listed zoom, nothing to unlock, undo
        // or redo.
        #expect(Core.fixedAxis(level) == .y)
        #expect(try Self.code(opening, "gimbal.turn", [1, 1]) == kernel)
        #expect(try Self.code(opening, "gimbal.turn", [1, -1]) == kernel)
        #expect(try Self.code(opening, "zoom.step", [1]) == kernel)
        #expect(try Self.code(opening, "checkpoint.unlock") == kernel)
        #expect(try Self.code(opening, "play.undo") == kernel)
        #expect(try Self.code(opening, "play.redo") == kernel)
        let lowest: Core = Self.accepted(opening, "zoom.step", [-1])
        #expect(try Self.code(lowest, "zoom.step", [-1]) == kernel)
        let locked: Core = Self.accepted(opening, "checkpoint.lock")
        #expect(level.checkpoints.count == 1)
        #expect(try Self.code(locked, "checkpoint.lock") == kernel, "every checkpoint locked")
        // The budget: level 1's whole budget spent turning x up and down, then refused; lock, unlock and the commit
        // are still allowed (the kernel checks a zoom's legality first, so the budget shows on the legal zoom down).
        var spent: Core = opening
        for index in 0..<level.budget {
            spent = Self.accepted(spent, "gimbal.turn", [0, index % 2 == 0 ? 1 : -1])
        }
        #expect(spent.play.actionsLeft == 0)
        #expect(try Self.code(spent, "gimbal.turn", [0, 1]) == budget)
        #expect(try Self.code(spent, "gimbal.turn", [2, -1]) == budget)
        #expect(try Self.code(spent, "zoom.step", [-1]) == budget)
        #expect(try Self.code(spent, "zoom.step", [1]) == kernel, "past the list before the budget")
        #expect(try Self.code(spent, "gimbal.turn", [1, 1]) == kernel, "a fixed gimbal before the budget")
        #expect(try Self.code(spent, "checkpoint.lock") == "accepted")
        #expect(try Self.code(spent, "alignment.commit") == "accepted")
        // A won play is final: every action, the commit, undo and redo are refused by stage.
        let won: Core = Self.accepted(try Self.planned(), "alignment.commit")
        #expect(won.play.stage == .won)
        let finals: [(String, [Double])] = [
            ("gimbal.turn", [0, 1]), ("gimbal.turn", [1, 1]), ("zoom.step", [-1]), ("checkpoint.lock", []),
            ("checkpoint.unlock", []), ("alignment.commit", []), ("play.undo", []), ("play.redo", []),
        ]
        for (control, values) in finals {
            #expect(try Self.code(won, control, values) == stage, "\(control) \(values)")
        }
        #expect(try Self.code(won, "zoom.step", [0]) == step, "the adapter's step code comes first")
        // A failed play: the opening commit fails unfinished; undo returns to playing.
        let failed: Core = Self.accepted(opening, "alignment.commit")
        #expect(failed.play.stage == .failed && failed.outcome?.code == Core.failedCode)
        #expect(failed.play.failure?.code == "unfinished")
        #expect(try Self.code(failed, "gimbal.turn", [0, 1]) == stage)
        #expect(try Self.code(failed, "play.redo") == stage)
        let retried: Core = Self.accepted(failed, "play.undo")
        let retriedDigest: String = try digest(of: retried)
        let openingDigest: String = try digest(of: opening)
        #expect(retried.play.stage == .playing && retriedDigest == openingDigest)
    }

    /// Checks every value `snapshot` derives against the kernel directly: the sky, the projection helper (equal to the
    /// kernel's pair report of every star at the current pose), drawn and ghost pairs, held lenses and constellation
    /// lines.
    static func checkDerived(_ snapshot: Snapshot, _ play: StarlightSurveyorsPlay, _ label: String) {
        let level: StarlightSurveyorsLevel = play.level
        let basis: [[Int]] = StarlightSurveyorsSky.basis(play.pose)
        #expect(snapshot.sky.count == level.stars.count, "\(label) sky")
        for star in level.stars.indices {
            let camera: StarlightSurveyorsCamera = StarlightSurveyorsSky.camera(level.stars[star], basis: basis)
            #expect(snapshot.sky[star] == camera, "\(label) star \(star)")
            // The kernel's pair report of this star (against lens 0) at the current pose.
            let kernel: StarlightSurveyorsPairReport = StarlightSurveyorsSky.pairReport(
                checkpoint: 0, pair: 0, star: star, lens: 0, camera: camera, lensValue: level.lenses[0],
                zoom: play.pose.zoom, near: level.near)
            let helper: (projected: Bool, insideViewport: Bool, u: StarlightSurveyorsFraction?,
                         v: StarlightSurveyorsFraction?) = snapshot.skyProjection(star: star)
            #expect(helper.projected == kernel.projected && helper.insideViewport == kernel.insideViewport,
                    "\(label) star \(star)")
            #expect(helper.u == kernel.u && helper.v == kernel.v, "\(label) star \(star)")
            let position: (u: StarlightSurveyorsFraction, v: StarlightSurveyorsFraction)? =
                snapshot.skyPosition(star: star)
            let drawn: Bool = level.stars[star].kind != .designated && kernel.projected && kernel.insideViewport
            #expect((position != nil) == drawn, "\(label) star \(star) drawn")
            if let position {
                #expect(position.u == kernel.u && position.v == kernel.v, "\(label) star \(star) position")
            }
        }
        // The preview's pair reports are the helper's at the current pose.
        let committed: Bool = play.stage == .won || play.stage == .failed
        if let preview = play.report.preview {
            for pair in preview.pairs {
                let helper: (projected: Bool, insideViewport: Bool, u: StarlightSurveyorsFraction?,
                             v: StarlightSurveyorsFraction?) = snapshot.skyProjection(star: pair.star)
                #expect(helper.projected == pair.projected && helper.insideViewport == pair.insideViewport)
                #expect(helper.u == pair.u && helper.v == pair.v, "\(label) preview pair \(pair.pair)")
            }
        }
        var lockedPairs: [StarlightSurveyorsPairReport] = []
        for checkpoint in play.report.checkpoints { lockedPairs += checkpoint.pairs }
        if committed {
            #expect(snapshot.drawnPairs == lockedPairs && snapshot.ghostPairs.isEmpty, "\(label) committed pairs")
        } else {
            #expect(snapshot.drawnPairs == (play.report.preview?.pairs ?? []), "\(label) preview pairs")
            #expect(snapshot.ghostPairs == lockedPairs, "\(label) ghost pairs")
        }
        for lens in level.lenses.indices {
            var held: Bool = false
            for pair in snapshot.drawnPairs where pair.lens == lens && pair.insideLens { held = true }
            #expect(snapshot.isHeld(lens: lens) == held, "\(label) lens \(lens)")
        }
        var drawnReports: [StarlightSurveyorsCheckpointReport] = committed ? play.report.checkpoints : []
        if !committed, let preview = play.report.preview { drawnReports.append(preview) }
        for checkpoint in level.checkpoints.indices {
            let lines: [(Int, Int)] = snapshot.constellationLines(checkpoint: checkpoint)
            var pairs: [StarlightSurveyorsPairReport] = []
            for report in drawnReports where report.checkpoint == checkpoint { pairs = report.pairs }
            var expected: Int = 0
            let count: Int = pairs.count
            if count >= 2 {
                for index in 0..<(count - 1) where pairs[index].insideViewport && pairs[index + 1].insideViewport {
                    expected += 1
                }
                if count >= 3 && pairs[count - 1].insideViewport && pairs[0].insideViewport { expected += 1 }
                if count == 4 && pairs[0].insideViewport && pairs[2].insideViewport { expected += 1 }
            }
            #expect(lines.count == expected, "\(label) checkpoint \(checkpoint) lines")
            for line in lines {
                #expect(pairs[line.0].insideViewport && pairs[line.1].insideViewport, "\(label) line")
            }
        }
    }

    @Test func theDigestIgnoresTierTimeAndCrystalFractionAcross200SeededSnapshots() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let numbers: [Int] = [1, 21, 41, 61, 81]
        var openings: [Core] = []
        for number in numbers { openings.append(try Self.core(number)) }
        var digests: Set<String> = []
        for sample in 0..<200 {
            var core: Core = openings[sample % openings.count]
            let moves: Int = random.int(0...6)
            for _ in 0..<moves {
                let legal: [StarlightSurveyorsAction] = Core.legalActions(core.play)
                guard !legal.isEmpty else { break }
                core = Self.accepted(core, legal[random.int(0...(legal.count - 1))])
            }
            if random.int(0...4) == 0 { core = Self.accepted(core, "alignment.commit") }
            if random.int(0...9) == 0 {
                var won: Core = openings[sample % openings.count]
                for action in Core.certifiedActions(won.levelNumber) { won = Self.accepted(won, action) }
                core = Self.accepted(won, "alignment.commit")
            }
            let base: String = try digest(of: core)
            digests.insert(base)
            let play: StarlightSurveyorsPlay = core.play
            let won: Bool = play.stage == .won
            var varied: Core = core
            for _ in 0..<3 {
                varied.setQualityTier(random.int(-1...3))
                varied.update(step: random.int(0...1_000))
                let time: Double = random.double() * 600
                let reduceMotion: Bool = random.int(0...3) == 0
                if random.int(0...1) == 0 { varied.noteShown(time: time) }
                let later: Double = time + random.double()
                let snapshot: Snapshot = varied.snapshot(time: later, reduceMotion: reduceMotion)
                #expect(try digest(of: varied) == base, "sample \(sample)")
                #expect(varied == core && varied.renderTier == StarlightSurveyorsTier.of(varied.qualityTier))
                // The snapshot is the kernel's report and sky; the crystal fraction presentation.
                let fraction: Double = varied.crystalFraction(time: later, reduceMotion: reduceMotion)
                #expect(snapshot.crystalFraction == fraction && snapshot.time == later, "sample \(sample)")
                #expect(fraction >= 0 && fraction <= 1 && (won || fraction == 0), "sample \(sample)")
                #expect(!won || !reduceMotion || fraction == 1, "sample \(sample)")
                #expect(snapshot.report == play.report && snapshot.level == play.level && snapshot.stage == play.stage)
                #expect(snapshot.pose == play.pose && snapshot.locks == play.locks)
                #expect(snapshot.actionsLeft == play.actionsLeft && snapshot.budget == play.level.budget)
                #expect(snapshot.levelNumber == core.levelNumber && snapshot.isWon == won)
                #expect(snapshot.isCommitted == (won || play.stage == .failed))
                #expect(snapshot.failure == (play.failure ?? play.report.failure))
                Self.checkDerived(snapshot, play, "sample \(sample)")
            }
        }
        #expect(digests.count > 20, "the samples cover many states: \(digests.count)")
    }

    @Test func theCrystalFractionRisesAfterAWonCommitAndFallsBack() throws {
        let planned: Core = try Self.planned()
        #expect(planned.crystalFraction(time: 3, reduceMotion: true) == 0, "0 while playing")
        var won: Core = Self.accepted(planned, "alignment.commit")
        let wonDigest: String = try digest(of: won)
        // The first snapshot after the commit has f = 0; noteShown starts the blaze.
        #expect(won.committedAt == nil && won.snapshot(time: 3, reduceMotion: false).crystalFraction == 0)
        won.noteShown(time: 3)
        #expect(won.committedAt == 3)
        #expect(won.crystalFraction(time: 2, reduceMotion: false) == 0)
        #expect(won.crystalFraction(time: 3, reduceMotion: false) == 0)
        #expect(won.crystalFraction(time: 3.25, reduceMotion: false) == 0.5)
        let early: Double = won.crystalFraction(time: 3.1, reduceMotion: false)
        #expect(early > 0 && early < 0.5)
        #expect(won.crystalFraction(time: 3.5, reduceMotion: false) == 1)
        #expect(won.crystalFraction(time: 90, reduceMotion: false) == 1)
        #expect(won.crystalFraction(time: 3.1, reduceMotion: true) == 1, "Reduce Motion stands it crystallized")
        won.noteShown(time: 9)
        #expect(won.committedAt == 3, "only the first snapshot after the commit counts")
        #expect(try digest(of: won) == wonDigest)
        let settled: Snapshot = won.snapshotForRendering
        #expect(settled.crystalFraction == 1 && settled.time == 0 && settled.isWon && settled.isCommitted)
        // level.next and reset: dark again.
        let next: Core = Self.accepted(won, "level.next")
        #expect(next.committedAt == nil && next.crystalFraction(time: 90, reduceMotion: true) == 0)
        var reset: Core = won
        reset.reset()
        #expect(reset.committedAt == nil && reset.crystalFraction(time: 90, reduceMotion: true) == 0)
        #expect(reset.snapshotForRendering.crystalFraction == 0)
        // A failed commit stays dark, even under Reduce Motion; undo and a redone failing commit too.
        var failed: Core = Self.accepted(try Self.core(1), "alignment.commit")
        failed.noteShown(time: 1)
        #expect(failed.committedAt == nil && failed.crystalFraction(time: 1.5, reduceMotion: true) == 0)
        #expect(failed.snapshotForRendering.crystalFraction == 0 && failed.snapshotForRendering.isCommitted)
        var undone: Core = Self.accepted(failed, "play.undo")
        #expect(undone.committedAt == nil && undone.crystalFraction(time: 9, reduceMotion: true) == 0)
        undone.noteShown(time: 2)
        #expect(undone.committedAt == nil, "noteShown changes nothing while playing")
        let redone: Core = Self.accepted(undone, "play.redo")
        #expect(redone.play.stage == .failed && redone.crystalFraction(time: 9, reduceMotion: true) == 0)
        // A won play is final, so a new winning commit (after an unlock and its undo) blazes from the next frame drawn.
        let beforeWin: Core = Self.accepted(Self.accepted(planned, "checkpoint.unlock"), "play.undo")
        var rewon: Core = Self.accepted(beforeWin, "alignment.commit")
        #expect(rewon.committedAt == nil && rewon.crystalFraction(time: 4, reduceMotion: false) == 0)
        rewon.noteShown(time: 4)
        #expect(rewon.crystalFraction(time: 4.5, reduceMotion: false) == 1)
        // A restore: a won play stands crystallized, a playing or failed trace stays dark.
        var back: Core = try Core.restore(payload: try won.snapshotPayload(), seed: 0)
        #expect(back.crystalSettled && back.committedAt == nil && back.crystalFraction(time: 0, reduceMotion: false) == 1)
        back.noteShown(time: 4)
        #expect(back.committedAt == nil, "a settled crystal needs no blaze")
        let backFailed: Core = try Core.restore(payload: try failed.snapshotPayload(), seed: 0)
        #expect(!backFailed.crystalSettled && backFailed.crystalFraction(time: 0, reduceMotion: true) == 0)
        let backUndone: Core = Self.accepted(backFailed, "play.undo")
        #expect(!backUndone.crystalSettled && backUndone.crystalFraction(time: 0, reduceMotion: true) == 0)
        let playing: Core = try Core.restore(payload: try planned.snapshotPayload(), seed: 0)
        #expect(!playing.crystalSettled && playing.crystalFraction(time: 0, reduceMotion: true) == 0)
    }

    @Test func theSnapshotClampsItsCrystalFractionAndTime() throws {
        let play: StarlightSurveyorsPlay = try Self.core(1).play
        let high: Snapshot = Snapshot(play: play, crystalFraction: 2, levelNumber: 1, time: -.infinity)
        let low: Snapshot = Snapshot(play: play, crystalFraction: -1, levelNumber: 1, time: .nan)
        let broken: Snapshot = Snapshot(play: play, crystalFraction: .nan, levelNumber: 1, time: -2)
        #expect(high.crystalFraction == 1 && high.time == 0)
        #expect(low.crystalFraction == 0 && low.time == 0 && broken.crystalFraction == 0 && broken.time == 0)
        #expect(!low.isWon && !low.isCommitted && low.failure == play.report.failure)
        #expect(low.failure?.code == "unfinished" && low.ghostPairs.isEmpty)
        #expect(low.drawnPairs.count == play.level.checkpoints[0].count)
        // Stars the level lacks: not projected, no position, no lines for a checkpoint not drawn.
        #expect(!high.skyProjection(star: -1).projected && high.skyProjection(star: 99).u == nil)
        #expect(high.skyPosition(star: 99) == nil && !high.isHeld(lens: 99))
        #expect(high.constellationLines(checkpoint: 5).isEmpty)
        // A designated star has no plate position from the sky helper (it is drawn from the pair reports).
        for star in play.level.stars.indices where play.level.stars[star].kind == .designated {
            #expect(high.skyPosition(star: star) == nil, "designated star \(star)")
        }
    }

    /// The fields of a schema-3 payload after its level number: campaign mode, level 1 open, no records (feature 545;
    /// the sound key absent reads as off, feature 547).
    static let restOfPayload: String = ",\"mode\":{\"mode\":\"campaign\"},"
        + "\"progress\":{\"frontier\":1,\"solved\":[]},\"records\":[]}"

    @Test func theSnapshotRoundTripsAndDamagedPayloadsAreRefused() throws {
        let opening: Core = try Self.core(1)
        var core: Core = Self.accepted(opening, "gimbal.turn", [0, 1])
        core = Self.accepted(core, "checkpoint.lock")
        core = Self.accepted(core, "play.undo")
        core = Self.accepted(core, "zoom.step", [-1])
        let payload: Data = try core.snapshotPayload()
        let object: [String: Any] = try #require(try JSONSerialization.jsonObject(with: payload) as? [String: Any])
        #expect(Set(object.keys) == ["level", "mode", "progress", "records", "sound", "tutorial"])
        let restored: Core = try Core.restore(payload: payload, seed: Self.seed)
        let restoredDigest: String = try digest(of: restored)
        let savedDigest: String = try digest(of: core)
        #expect(restored == core && restoredDigest == savedDigest && restored.play.pose == core.play.pose)
        #expect(restored.openingNumber == Core.levelNumber(forSeed: Self.seed) && restored.openingNumber == 44)
        var reset: Core = try Core.restore(payload: payload, seed: Self.neighbourSeed)
        #expect(reset.openingNumber == 49)
        reset.reset()
        #expect(reset.levelNumber == Core.levelNumber(forSeed: Self.neighbourSeed) && reset.play.actionsSpent == 0)
        // Damaged payloads change nothing and are refused with their reason.
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            _ = try Core.restore(payload: Data("{\"level\":1}".utf8), seed: 0)
        }
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            _ = try Core.restore(payload: Data("not json".utf8), seed: 0)
        }
        #expect(throws: StarlightSurveyorsRestoreRefusal.levelNumber(0)) {
            _ = try Core.restore(payload: Data(("{\"level\":0" + Self.restOfPayload).utf8), seed: 0)
        }
        #expect(throws: StarlightSurveyorsRestoreRefusal.levelNumber(101)) {
            _ = try Core.restore(payload: Data(("{\"level\":101" + Self.restOfPayload).utf8), seed: 0)
        }
        var moved: [String: Any] = object
        moved["level"] = 2
        let otherLevel: Data = try JSONSerialization.data(withJSONObject: moved, options: [.sortedKeys])
        #expect(throws: StarlightSurveyorsRestoreRefusal.kernel(.malformed("seed 0"))) {
            _ = try Core.restore(payload: otherLevel, seed: 0)
        }
        // A won play restores won, a failed play failed.
        let won: Core = Self.accepted(try Self.planned(), "alignment.commit")
        let back: Core = try Core.restore(payload: try won.snapshotPayload(), seed: 0)
        #expect(back == won && back.outcome?.code == Core.wonCode)
        let failed: Core = Self.accepted(opening, "alignment.commit")
        let backFailed: Core = try Core.restore(payload: try failed.snapshotPayload(), seed: 0)
        #expect(backFailed == failed && backFailed.outcome?.code == Core.failedCode)
    }

    // MARK: Feature 547 — traces, replay, reconciliation on restore, the sound setting, migrations 1 → 3 and 2 → 3

    /// The seed of feature 547's tests (restores and resets).
    static let replaySeed: UInt64 = 5_470

    /// `core` after the certified plan of its level and the commit (a win).
    static func won(_ core: Core) -> Core {
        var next: Core = core
        let steps: [StarlightSurveyorsAction] = Core.certifiedActions(core.levelNumber) + [.commit]
        for step in steps { next = accepted(next, step) }
        #expect(next.play.stage == .won, "level \(core.levelNumber) won")
        return next
    }

    /// Level 1's opening after a turn of gimbal z up, undone (a detour the trace leaves out; 1 turn counted).
    static func detoured() throws -> Core {
        accepted(accepted(try core(1), "gimbal.turn", [2, 1]), "play.undo")
    }

    /// Level 1's winning trace: the certified turn x +1, turn z −1, zoom −1 and lock, then the commit.
    static let levelOneTrace: [StarlightSurveyorsAction] = [.turn(.x, .up), .turn(.z, .down), .zoom(.down), .lock,
                                                            .commit]

    /// The JSON object of `core`'s snapshot payload.
    static func object(_ core: Core) throws -> [String: Any] {
        try #require(try JSONSerialization.jsonObject(with: core.snapshotPayload()) as? [String: Any])
    }

    /// The sorted JSON data of `object`.
    static func data(_ object: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    /// `object` in mode `replay(level)`.
    static func inReplay(_ object: [String: Any], level: Int) -> [String: Any] {
        var changed: [String: Any] = object
        changed["mode"] = ["level": level, "mode": "replay"] as [String: Any]
        return changed
    }

    /// `object` with the saved result of `level` changed by `fields` (a key mapped to NSNull is removed).
    static func withResult(_ object: [String: Any], level: Int, fields: [String: Any]) throws -> [String: Any] {
        var progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        let solved: [Any] = try #require(progress["solved"] as? [Any])
        var entries: [Any] = []
        for entry in solved {
            guard var result = entry as? [String: Any], result["level"] as? Int == level else {
                entries.append(entry)
                continue
            }
            for (key, value) in fields {
                if value is NSNull { result[key] = nil } else { result[key] = value }
            }
            entries.append(result)
        }
        progress["solved"] = entries
        var changed: [String: Any] = object
        changed["progress"] = progress
        return changed
    }

    /// `object` with one more saved result `result` (level, actions spent and stars, no trace).
    static func addingResult(_ object: [String: Any], _ result: [String: Any]) throws -> [String: Any] {
        var progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        var solved: [Any] = try #require(progress["solved"] as? [Any])
        solved.append(result)
        progress["solved"] = solved
        var changed: [String: Any] = object
        changed["progress"] = progress
        return changed
    }

    /// `object` with the frontier `frontier`.
    static func withFrontier(_ object: [String: Any], _ frontier: Int) throws -> [String: Any] {
        var progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        progress["frontier"] = frontier
        var changed: [String: Any] = object
        changed["progress"] = progress
        return changed
    }

    @Test func aWinRecordsItsWinningTraceAndTheDigestCoversIt() throws {
        // Level 1: a turn made and undone, then the certified plan and the commit: 4 turns and zooms spent (2 stars),
        // the trace the plan alone.
        let core: Core = Self.won(try Self.detoured())
        let result: StarlightSurveyorsProgress.Result = try #require(core.progress.solved[1])
        #expect(result.trace == Self.levelOneTrace && result.verified)
        #expect(result.actionsSpent == 4 && result.stars == 2)
        #expect(StarlightSurveyorsReconciliation.verifies(level: 1, result: result))
        #expect(result.trace == StarlightSurveyorsReconciliation.winningTrace(core.play))
        #expect(core.canReplay(level: 1) && !core.canReplay(level: 2) && !core.isReplaying)
        #expect(core.replayPosition == 0 && core.replayLength == 0)
        // The digest covers the trace: the same progress without it digests differently.
        let untraced: [String: Any] = try Self.withResult(try Self.object(core), level: 1,
                                                          fields: ["trace": NSNull(), "verified": NSNull()])
        let plain: Core = try Core.restore(payload: try Self.data(untraced), seed: Self.replaySeed)
        #expect(plain.progress.solved[1] == StarlightSurveyorsProgress.Result(actionsSpent: 4, stars: 2))
        #expect(!plain.canReplay(level: 1) && plain.reconciliationDropped == 0 && plain != core)
        #expect(try digest(of: plain) != digest(of: core))
        // A practice win records nothing.
        let practice: Core = Self.won(Self.accepted(try Self.core(1), "mode.practice"))
        #expect(practice.progress.solved.isEmpty)
    }

    @Test func theReplayControlsFollowTheirRules() throws {
        let opening: Core = try Self.core(1)
        let noReplay: String = "action.rule.r02-g25.no-replay"
        let replayEnd: String = "action.rule.r02-g25.replay-end"
        let inReplay: String = "action.rule.r02-g25.replay"
        // Without a verified traced result, and outside replay.
        #expect(try Self.code(opening, "replay.start", [1]) == noReplay)
        #expect(try Self.code(opening, "replay.step") == noReplay)
        #expect(try Self.code(opening, "replay.stop") == noReplay)
        #expect(try Self.code(opening, "replay.start", [1.5]) == "action.rule.r02-g25.not-whole")
        #expect(try Self.code(opening, "replay.start", [0]) == "action.out-of-range")
        #expect(try Self.code(opening, "replay.start", [101]) == "action.out-of-range")
        let counted: [(String, [Double])] = [("replay.start", []), ("replay.start", [1, 1]), ("replay.step", [1]),
                                             ("replay.stop", [1]), ("settings.sound", []), ("settings.sound", [1, 1])]
        for (control, values) in counted {
            #expect(try Self.code(opening, control, values) == "action.wrong-value-count", "\(control) \(values)")
        }
        // Level 1 won with a detour, then replayed: a fresh certified play, tutorial done, no hint, presentation reset.
        let won: Core = Self.won(try Self.detoured())
        let progress: StarlightSurveyorsProgress = won.progress
        var dressed: Core = won
        dressed.setOrbit(StarlightSurveyorsViewOrbit(yaw: 0.3, pitch: 0.2))
        dressed.inspect(.gimbal(.x))
        dressed.grab(.x)
        var replay: Core = Self.accepted(dressed, "replay.start", [1])
        #expect(replay.mode == .replay(level: 1) && replay.isReplaying && replay.tutorial == .done)
        #expect(replay.levelNumber == 1 && replay.play.actionsSpent == 0 && replay.play.stage == .playing)
        #expect(replay.play.level == (try Core.level(number: 1)), "the campaign budget")
        #expect(replay.outcome == nil && replay.hint(level: 3) == nil && replay.hint(level: 1) == nil)
        #expect(replay.orbit == .authored && replay.previewed == nil && replay.inspected == nil)
        #expect(replay.grabbed == nil)
        #expect(replay.replayPosition == 0 && replay.replayLength == 5 && replay.progress == progress)
        // Every other action is refused, except tutorial.dismiss and settings.sound.
        let refused: [(String, [Double])] = [
            ("gimbal.turn", [0, 1]), ("gimbal.turn", [0, 0]), ("zoom.step", [-1]), ("checkpoint.lock", []),
            ("checkpoint.unlock", []), ("alignment.commit", []), ("play.undo", []), ("play.redo", []),
            ("level.next", []), ("level.select", [1]), ("mode.daily", [2026, 11, 29]), ("mode.practice", []),
            ("mode.campaign", []),
        ]
        for (control, values) in refused {
            #expect(try Self.code(replay, control, values) == inReplay, "\(control) \(values)")
        }
        replay = Self.accepted(replay, "tutorial.dismiss")
        replay = Self.accepted(replay, "settings.sound", [1])
        #expect(replay.soundOn && replay.isReplaying && replay.replayPosition == 0)
        // Each step applies the next trace action, as the action itself would; the commit step wins.
        var campaign: Core = opening
        for index in 0..<Self.levelOneTrace.count {
            campaign = Self.accepted(campaign, Self.levelOneTrace[index])
            replay = Self.accepted(replay, "replay.step")
            #expect(replay.play.pose == campaign.play.pose && replay.play.locks == campaign.play.locks, "\(index)")
            #expect(replay.play.fingerprint == campaign.play.fingerprint, "step \(index + 1)")
            #expect(replay.replayPosition == index + 1 && replay.tutorial == .done, "step \(index + 1)")
        }
        // After the commit: won, crystallizing from the next frame drawn, recorded nowhere.
        #expect(replay.play.stage == .won && replay.replayPosition == 5 && replay.progress == progress)
        #expect(replay.outcome?.code == Core.wonCode && replay.committedAt == nil && !replay.crystalSettled)
        #expect(try Self.code(replay, "replay.step") == replayEnd)
        // replay.start during a replay restarts it.
        let restarted: Core = Self.accepted(replay, "replay.start", [1])
        #expect(restarted.replayPosition == 0 && restarted.play.stage == .playing)
        #expect(restarted.mode == .replay(level: 1))
        // replay.stop returns to campaign at that level, fresh, with the level's tutorial.
        let stopped: Core = Self.accepted(replay, "replay.stop")
        #expect(stopped.mode == .campaign && stopped.levelNumber == 1 && stopped.play.actionsSpent == 0)
        #expect(stopped.tutorial == StarlightSurveyorsTutorialStep.initial(level: 1) && stopped.progress == progress)
        #expect(!stopped.isReplaying && stopped.replayLength == 0 && stopped.soundOn)
        #expect(try Self.code(stopped, "replay.stop") == noReplay)
        #expect(try Self.code(stopped, "replay.step") == noReplay)
        // A daily win of a level that is not open: replay.stop goes to the frontier.
        var daily: Core = Self.accepted(opening, "mode.daily", [2026, 11, 29])
        let dailyLevel: Int = daily.levelNumber
        #expect(dailyLevel == 89 && !daily.progress.isOpen(dailyLevel))
        daily = Self.won(daily)
        #expect(daily.canReplay(level: dailyLevel))
        let dailyReplay: Core = Self.accepted(daily, "replay.start", [Double(dailyLevel)])
        let dailyPlan: [StarlightSurveyorsAction] = Core.certifiedActions(dailyLevel)
        #expect(dailyReplay.mode == .replay(level: dailyLevel) && dailyReplay.replayLength == dailyPlan.count + 1)
        let back: Core = Self.accepted(dailyReplay, "replay.stop")
        #expect(back.mode == .campaign && back.levelNumber == back.progress.frontier && back.levelNumber == 1)
    }

    @Test func aReplaySavedMidwayRestoresAndAChangedOneIsRefusedDamaged() throws {
        let won: Core = Self.won(try Self.core(1))
        var replay: Core = Self.accepted(won, "replay.start", [1])
        replay = Self.accepted(replay, "replay.step")
        replay = Self.accepted(replay, "settings.sound", [1])
        // Saved mid-way: restored as it was, nothing dropped.
        let restored: Core = try Core.restore(payload: try replay.snapshotPayload(), seed: Self.replaySeed)
        #expect(restored == replay && restored.replayPosition == 1 && restored.isReplaying)
        #expect(restored.reconciliationDropped == 0 && restored.soundOn && restored.replayLength == 5)
        #expect(try digest(of: restored) == digest(of: replay))
        let resumed: Core = Self.accepted(restored, "replay.step")
        let twoActions: Core = Self.accepted(Self.accepted(try Self.core(1), "gimbal.turn", [0, 1]), "gimbal.turn",
                                             [2, -1])
        #expect(resumed.replayPosition == 2 && resumed.play.pose == twoActions.play.pose)
        // Saved after its last step: restored won, settled.
        var finished: Core = resumed
        for _ in 0..<3 { finished = Self.accepted(finished, "replay.step") }
        let backFinished: Core = try Core.restore(payload: try finished.snapshotPayload(), seed: Self.replaySeed)
        #expect(backFinished == finished && backFinished.play.stage == .won && backFinished.replayPosition == 5)
        #expect(backFinished.crystalSettled)
        // A changed replay (another first action) and replays carrying an unlock, an undo or a redo are damaged.
        let campaign: Core = Self.accepted(won, "level.select", [1])
        let changed: Core = Self.accepted(campaign, "gimbal.turn", [2, 1])
        let unlocked: Core = Self.accepted(Self.accepted(campaign, "checkpoint.lock"), "checkpoint.unlock")
        let undone: Core = Self.accepted(Self.accepted(campaign, "gimbal.turn", [0, 1]), "play.undo")
        let redone: Core = Self.accepted(undone, "play.redo")
        let tampered: [Core] = [changed, unlocked, undone, redone]
        for core in tampered {
            let payload: Data = try Self.data(Self.inReplay(try Self.object(core), level: 1))
            #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
                _ = try Core.restore(payload: payload, seed: Self.replaySeed)
            }
        }
        // A reordered replay: the two turn records of a replay saved after two steps swapped.
        var object: [String: Any] = try Self.object(resumed)
        var records: [Any] = try #require(object["records"] as? [Any])
        try #require(records.count >= 2)
        records.swapAt(records.count - 1, records.count - 2)
        object["records"] = records
        let reordered: Data = try Self.data(object)
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            _ = try Core.restore(payload: reordered, seed: Self.replaySeed)
        }
        // A replay naming another level than the saved one is damaged.
        let otherLevel: Data = try Self.data(Self.inReplay(try Self.object(replay), level: 2))
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            _ = try Core.restore(payload: otherLevel, seed: Self.replaySeed)
        }
    }

    @Test func restoreReconcilesTheSavedResults() throws {
        let won: Core = Self.won(try Self.core(1))
        let honest: [String: Any] = try Self.addingResult(try Self.object(won),
                                                          ["level": 5, "actionsSpent": 4, "stars": 1])
        // An honest save keeps everything; the untraced, unverified result of level 5 is kept unverified.
        let kept: Core = try Core.restore(payload: try Self.data(honest), seed: Self.replaySeed)
        #expect(kept.reconciliationDropped == 0 && kept.progress.solved.count == 2 && kept.canReplay(level: 1))
        #expect(kept.progress.solved[5] == StarlightSurveyorsProgress.Result(actionsSpent: 4, stars: 1))
        // Edited results that do not replay are dropped and counted; the frontier stays as saved.
        let commitOnly: Any = try JSONSerialization.jsonObject(
            with: try Core.payloadEncoder().encode([StarlightSurveyorsAction.commit]))
        let edits: [[String: Any]] = [
            ["stars": 2],                                                          // stars against the rule
            ["actionsSpent": 1],                                                   // below what the trace spends
            ["trace": commitOnly],                                                 // a failing commit
            ["trace": NSNull()],                                                   // verified, without a trace
        ]
        for fields in edits {
            let edited: [String: Any] = try Self.withResult(honest, level: 1, fields: fields)
            let restored: Core = try Core.restore(payload: try Self.data(edited), seed: Self.replaySeed)
            #expect(restored.reconciliationDropped == 1 && restored.progress.solved[1] == nil, "\(fields)")
            #expect(restored.progress.frontier == won.progress.frontier && restored.progress.solved[5] != nil)
            // The dropped count is neither digested nor part of ==: equal to the save without that result.
            var without: [String: Any] = honest
            var progress: [String: Any] = try #require(without["progress"] as? [String: Any])
            progress["solved"] = [["level": 5, "actionsSpent": 4, "stars": 1]]
            without["progress"] = progress
            let clean: Core = try Core.restore(payload: try Self.data(without), seed: Self.replaySeed)
            #expect(clean.reconciliationDropped == 0 && restored == clean, "\(fields)")
            #expect(try digest(of: restored) == digest(of: clean), "\(fields)")
        }
        // A saved replay whose result is dropped returns to campaign at that level (open: frontier 2).
        let replayStarted: Core = Self.accepted(won, "replay.start", [1])
        let badReplay: [String: Any] = try Self.withResult(try Self.object(replayStarted), level: 1,
                                                           fields: ["stars": 2])
        let returned: Core = try Core.restore(payload: try Self.data(badReplay), seed: Self.replaySeed)
        #expect(returned.mode == .campaign && returned.levelNumber == 1 && returned.reconciliationDropped == 1)
        #expect(!returned.isReplaying && returned.play.actionsSpent == 0 && !returned.crystalSettled)
        #expect(returned.tutorial == StarlightSurveyorsTutorialStep.initial(level: 1))
        // A saved replay of an unverified result (never replayable) returns to campaign.
        let unverified: [String: Any] = try Self.withResult(try Self.object(replayStarted), level: 1,
                                                            fields: ["trace": NSNull(), "verified": NSNull()])
        let toCampaign: Core = try Core.restore(payload: try Self.data(try Self.withFrontier(unverified, 1)),
                                                seed: Self.replaySeed)
        #expect(toCampaign.mode == .campaign && toCampaign.levelNumber == 1 && toCampaign.reconciliationDropped == 0)
        // A dropped replay of a level that is not open (a daily win), saved after its commit, returns to the frontier
        // with the crystal state cleared.
        var daily: Core = Self.accepted(try Self.core(1), "mode.daily", [2026, 11, 29])
        daily = Self.won(daily)
        var dailyReplay: Core = Self.accepted(daily, "replay.start", [89])
        for _ in 0..<dailyReplay.replayLength { dailyReplay = Self.accepted(dailyReplay, "replay.step") }
        #expect(dailyReplay.play.stage == .won)
        let dailyResult: StarlightSurveyorsProgress.Result = try #require(daily.progress.solved[89])
        let badStars: Int = dailyResult.stars == 3 ? 2 : 3
        let badDaily: [String: Any] = try Self.withResult(try Self.object(dailyReplay), level: 89,
                                                          fields: ["stars": badStars])
        let toFrontier: Core = try Core.restore(payload: try Self.data(badDaily), seed: Self.replaySeed)
        #expect(toFrontier.mode == .campaign && toFrontier.levelNumber == 1 && toFrontier.progress.frontier == 1)
        #expect(toFrontier.reconciliationDropped == 1 && toFrontier.progress.solved[89] == nil)
        #expect(toFrontier.play.stage == .playing && !toFrontier.crystalSettled && toFrontier.committedAt == nil)
    }

    @Test func theSoundSettingIsSavedAndComparedButNotDigested() throws {
        let opening: Core = try Self.core(1)
        #expect(!opening.soundOn && opening.reconciliationDropped == 0)
        var previewing: Core = opening
        previewing.setPreview([.turn(.x, .up)])
        let on: Core = Self.accepted(previewing, "settings.sound", [1])
        #expect(on.soundOn && on != opening && on.play == opening.play && on.previewed != nil)
        #expect(try digest(of: on) == digest(of: opening))
        let text: String = String(decoding: try on.snapshotPayload(), as: UTF8.self)
        #expect(text.contains(",\"sound\":true,"))
        #expect(String(decoding: try opening.snapshotPayload(), as: UTF8.self).contains(",\"sound\":false,"))
        #expect(Set(try Self.object(on).keys) == ["level", "mode", "progress", "records", "sound", "tutorial"])
        let restored: Core = try Core.restore(payload: try on.snapshotPayload(), seed: Self.replaySeed)
        #expect(restored.soundOn && restored == on)
        let off: Core = Self.accepted(on, "settings.sound", [0])
        #expect(!off.soundOn && off == opening)
        #expect(try Self.code(on, "settings.sound", [0.5]) == "action.rule.r02-g25.not-whole")
        #expect(try Self.code(on, "settings.sound", [2]) == "action.out-of-range")
        #expect(try Self.code(on, "settings.sound", [-1]) == "action.out-of-range")
        // Allowed in every mode; the mode is kept.
        let practice: Core = Self.accepted(Self.accepted(opening, "mode.practice"), "settings.sound", [1])
        #expect(practice.soundOn && practice.mode == .practice)
        var reset: Core = on
        reset.reset()
        #expect(!reset.soundOn)
        // A payload without the key (before schema 3) restores with the sound off.
        var object: [String: Any] = try Self.object(on)
        object["sound"] = nil
        let silent: Core = try Core.restore(payload: try Self.data(object), seed: Self.replaySeed)
        #expect(!silent.soundOn && silent == opening)
    }

    @Test func schemaTwoAndSchemaOnePayloadsMigrateToSchemaThree() throws {
        // 2 → 3: a schema-2 object (results without trace or verified, no sound) gains empty traces, verified false
        // and sound off; restored, the results are kept unverified and nothing is dropped.
        let won: Core = Self.won(try Self.core(1))
        var schemaTwo: [String: Any] = try Self.withResult(try Self.object(won), level: 1,
                                                           fields: ["trace": NSNull(), "verified": NSNull()])
        schemaTwo["sound"] = nil
        let migrated: [String: Any] = try Core.migratedToSchemaThree(schemaTwo)
        let chained: [String: Any] = try Core.migrations.migrate(schemaTwo, from: 2)
        #expect(try Self.data(migrated) == Self.data(chained))
        #expect(migrated["sound"] as? Bool == false)
        let progress: [String: Any] = try #require(migrated["progress"] as? [String: Any])
        let solved: [Any] = try #require(progress["solved"] as? [Any])
        let entry: [String: Any] = try #require(solved.first as? [String: Any])
        #expect((entry["trace"] as? [Any])?.isEmpty == true && entry["verified"] as? Bool == false)
        let restored: Core = try Core.restore(payload: try Self.data(migrated), seed: Self.replaySeed)
        #expect(!restored.soundOn && restored.reconciliationDropped == 0 && !restored.canReplay(level: 1))
        #expect(restored.progress.solved[1] == StarlightSurveyorsProgress.Result(actionsSpent: 3, stars: 3))
        #expect(restored.progress.frontier == 2 && restored.play == won.play)
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) { try Core.migratedToSchemaThree(["level": 1]) }
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            try Core.migratedToSchemaThree(["progress": ["frontier": 1] as [String: Any]])
        }
        // 1 → 3 through the chain: levels 1 … n open, nothing won, campaign, sound off.
        let first: StarlightSurveyorsAction = try #require(Core.certifiedActions(3).first)
        let played: Core = Self.accepted(try Self.core(3), first)
        let records: Any = try JSONSerialization.jsonObject(with: try Core.payloadEncoder().encode(played.play.records))
        let schemaOne: [String: Any] = ["level": 3, "records": records]
        let fromOne: [String: Any] = try Core.migrations.migrate(schemaOne, from: 1)
        #expect(fromOne["sound"] as? Bool == false)
        let restoredOne: Core = try Core.restore(payload: try Self.data(fromOne), seed: Self.replaySeed)
        #expect(restoredOne.play == played.play && restoredOne.progress.frontier == 3)
        #expect(restoredOne.progress.solved.isEmpty && !restoredOne.soundOn && restoredOne.mode == .campaign)
        #expect(restoredOne.reconciliationDropped == 0)
        #expect(try digest(of: restoredOne) == digest(of: played))
    }

    @Test func level1IsWonThroughTheControlsByItsWitnessPlan() async throws {
        var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: coreID)
        try await engine.prepare(seed: 0)
        try engine.activate()
        let level: StarlightSurveyorsLevel = try Core.level(number: 1)
        for action in Core.certifiedActions(1) + [.commit] {
            let scripted: ScriptedAction = Core.scripted(action)
            #expect(engine.handle(control: scripted.control, values: scripted.values).isAccepted)
        }
        let core: Core = try #require(engine.core)
        #expect(core.levelNumber == 1 && core.play.stage == .won && core.outcome?.code == Core.wonCode)
        let snapshot: Snapshot = core.snapshotForRendering
        #expect(snapshot.isWon && snapshot.time == 0 && snapshot.crystalFraction == 1 && snapshot.failure == nil)
        #expect(snapshot.locks.count == level.checkpoints.count && !snapshot.drawnPairs.isEmpty)
        for pair in snapshot.drawnPairs {
            #expect(pair.projected && pair.insideViewport && pair.insideLens, "pair \(pair.pair)")
            #expect(snapshot.isHeld(lens: pair.lens), "lens \(pair.lens)")
        }
    }

    @Test(arguments: 0..<20) func theCertifiedCandidateTableIsWhatTheGeneratorSkips(group: Int) throws {
        #expect(Core.certifiedCandidates.count == 100)
        var nonZero: Int = 0
        for value in Core.certifiedCandidates where value != 0 { nonZero += 1 }
        #expect(nonZero == 12)
        for number in (5 * group + 1)...(5 * group + 5) {
            let previous: StarlightSurveyorsLevel? = number > 1 ? try Core.level(number: number - 1) : nil
            let entry: StarlightSurveyorsManifestEntry = StarlightSurveyorsManifest.entries[number - 1]
            let generated: StarlightSurveyorsGeneratedLevel = try StarlightSurveyorsGenerator.generate(
                entry, previous: previous)
            #expect(generated.skipped == Core.certifiedCandidates[number - 1], "level \(number)")
            #expect(try Core.generated(number: number) == generated, "level \(number)")
        }
    }

    @Test func theTableNamesThePinnedCatalog() throws {
        var numbers: [Int] = []
        for number in Core.levelNumbers { numbers.append(number) }
        #if DEBUG || VISUALCORE_AUTOMATION
        Core.prewarm(numbers)
        #endif
        var levels: [StarlightSurveyorsLevel] = []
        for number in numbers { levels.append(try Core.level(number: number)) }
        #expect(StarlightSurveyorsCatalog.digest(levels) == pinnedCatalogDigest)
        #expect(Core.levelNumber(forSeed: 0) == 1 && Core.levelNumber(forSeed: 2_543) == 44)
        #expect(throws: StarlightSurveyorsError.level("number")) { _ = try Core.level(number: 0) }
        #expect(throws: StarlightSurveyorsError.level("number")) { _ = try Core.level(number: 101) }
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    @Test func theManifestIsAValidRoundTwoGame() {
        let manifest: ScenarioManifest = builtManifest
        let problems: [String] = ScenarioManifestValidator.problems(
            manifest, controls: Core.controls, content: ContentRequirement(fixtures: 3, acceptance: 80, levels: 100))
        #expect(problems.isEmpty, "\(problems)")
        #expect(manifest.scenarios.count == 94)
        var acceptanceNames: [String] = []
        var rowIDs: [String] = []
        var titles: [String] = []
        for row in 1...80 {
            acceptanceNames.append(Core.acceptanceName(row))
            rowIDs.append(Core.acceptanceRowID(row))
            titles.append(Core.acceptanceTitle(row))
        }
        #expect(rowIDs[0] == "R2-G25-QA-001" && rowIDs[79] == "R2-G25-QA-080")
        #expect(Set(rowIDs).count == 80 && Set(titles).count == 80)
        // The archived titles of rows 1, 22 and 80 (round2.md section 6.25.19).
        #expect(titles[0] == "Truth and state transitions: fresh install and zero-history start")
        #expect(titles[21] == "Numeric and geometry edge: mid-level save/resume")
        #expect(titles[79] == "Integration, privacy and devices: resume after an app process kill")
        var names: [String] = []
        for spec in manifest.scenarios { names.append(spec.name) }
        #expect(names == ScenarioManifest.standardNames + ["full-playthrough", "hero"] + acceptanceNames
            + ["fixture-level-1-solved", "fixture-commit-fails", "fixture-undo-redo"])
        #expect(manifest.kind == .game && manifest.round == 2 && manifest.experience == coreID)
        // The archived rows name these levels (round2.md: rows 1 … 5 083, 090, 097, 004, 011; row 10 046, row 11 053,
        // row 18 002).
        let levels: [Int] = Core.acceptanceLevels
        #expect(Array(levels.prefix(5)) == [83, 90, 97, 4, 11])
        #expect(levels[9] == 46 && levels[10] == 53 && levels[17] == 2)
        #expect(Set(levels).count == 80)
        var declared: Set<String> = []
        for control in Core.controls { declared.insert(control.id) }
        var used: Set<String> = []
        for spec in manifest.scenarios {
            if spec.name.hasPrefix("acceptance-") {
                #expect(spec.entries.count >= 2, "\(spec.name)")
            } else {
                #expect(spec.seed == Core.manifestSeed, "\(spec.name)")
            }
            #expect(spec.entries.count <= 64, "\(spec.name) is short")
            for entry in spec.entries {
                if let action = entry.action { used.insert(action.control) }
            }
        }
        #expect(used == declared, "\(declared.subtracting(used))")
        #expect(!Core.heroEntries.isEmpty && Core.rejectionEntries.count >= 30 && Core.inputActions.count == 2)
        // The hero: level 1 won by its witness plan, every checkpoint locked, drawn settled at f = 1.
        let hero: Core? = Core.played(seed: Core.manifestSeed, entries: Core.heroEntries)
        let heroSnapshot: Snapshot? = hero?.snapshotForRendering
        #expect(hero?.play.stage == .won && heroSnapshot?.crystalFraction == 1)
        if let heroSnapshot {
            #expect(heroSnapshot.locks.count == heroSnapshot.level.checkpoints.count)
        }
        // Every certified action of the manifest's levels is the witness plan's (the stored witnesses' actions).
        for number in [1, 2, 3] {
            let generated: StarlightSurveyorsGeneratedLevel? = try? Core.generated(number: number)
            #expect(Core.certifiedActions(number) + [.commit] == generated?.solution.actions, "level \(number)")
        }
    }

    @Test func derivedDigestsResultsAndOutcomesAreWhatTheEngineGives() async throws {
        var outcomes: [String: Int] = [:]
        for spec in builtManifest.scenarios {
            var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: coreID)
            try await engine.prepare(seed: spec.seed)
            try engine.activate()
            let initial: String = try engine.digest().hex
            var results: [String] = []
            for entry in spec.entries {
                try engine.run(steps: entry.steps)
                if let action = entry.action {
                    results.append(engine.handle(control: action.control, values: action.values).code)
                }
            }
            if let expected = spec.expect.initialDigest { #expect(initial == expected, "\(spec.name)") }
            if let expected = spec.expect.finalDigest {
                #expect(try engine.digest().hex == expected, "\(spec.name)")
            }
            var expectedResults: [String] = []
            for entry in spec.entries where entry.action != nil { expectedResults.append(entry.result ?? "accepted") }
            #expect(results == expectedResults, "\(spec.name): \(results)")
            if let outcome = spec.expect.outcome {
                #expect(engine.core?.outcome?.code == outcome, "\(spec.name)")
                outcomes[outcome, default: 0] += 1
            }
        }
        // Won: completion, full-playthrough, hero, the solved fixture and the 16 commit-alignment rows; failed: the
        // failing fixture.
        #expect(outcomes[Core.wonCode] == 20 && outcomes[Core.failedCode] == 1, "\(outcomes)")
    }

    /// The number of `code` among `results`.
    static func count(_ code: String, in results: [String]) -> Int {
        var total: Int = 0
        for each in results where each == code { total += 1 }
        return total
    }

    @Test func everyAcceptanceRowEndsInTheStateOfItsCommand() throws {
        for row in 1...80 {
            let number: Int = Core.acceptanceLevel(row)
            let name: String = Core.acceptanceName(row)
            var found: ScenarioSpec?
            for spec in builtManifest.scenarios where spec.name == name { found = spec }
            let spec: ScenarioSpec = try #require(found, "\(name)")
            #expect(spec.seed == UInt64(number - 1), "\(name)")
            var results: [String] = []
            for entry in spec.entries where entry.action != nil { results.append(entry.result ?? "accepted") }
            let core: Core = try #require(Core.played(seed: spec.seed, entries: spec.entries), "\(name)")
            let opening: StarlightSurveyorsPlay = try Self.core(number).play
            let accepted: Int = Self.count(Core.acceptedCode, in: results)
            #expect(accepted == results.count - 1 && core.levelNumber == number, "\(name): \(results)")
            switch Core.acceptanceCommand(row) {
            case 0:
                #expect(core.play.stage == .won && results.last == Core.stageCode, "\(name)")
            case 1:
                #expect(results == ["accepted", Core.kernelActionCode], "\(name)")
                #expect(core.play.pose != opening.pose && core.play.actionsSpent == 1, "\(name)")
            case 2:
                #expect(results == ["accepted", Core.outOfRangeCode], "\(name)")
                if opening.level.zooms.count > 1 {
                    #expect(core.play.pose.zoom != opening.pose.zoom && core.play.actionsSpent == 1, "\(name)")
                } else {
                    #expect(core.play.locks.count == 1 && core.play.actionsSpent == 0, "\(name)")
                }
            case 3:
                #expect(results == ["accepted", Core.stepCode] && core.play.stage == .playing, "\(name)")
            default:
                #expect(results.last == Core.budgetCode && core.play.actionsLeft == 0, "\(name)")
                #expect(core.play.locks.isEmpty && core.play.stage == .playing, "\(name)")
                #expect(results.count == opening.level.budget + 3, "\(name)")
            }
        }
    }

    /// The JSON form with the control ids, named by `Catalog/registrations.json`. `UPDATE_SCENARIO_MANIFEST=1`
    /// rewrites it.
    @Test func theCommittedManifestFileMatches() throws {
        let file: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("scenario-manifest.json")
        var object: [String: Any] = try #require(
            try JSONSerialization.jsonObject(with: builtManifest.encoded()) as? [String: Any])
        var controlIDs: [String] = []
        for control in Core.controls { controlIDs.append(control.id) }
        object["controls"] = controlIDs
        let data: Data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .prettyPrinted])
            + Data("\n".utf8)
        if ProcessInfo.processInfo.environment["UPDATE_SCENARIO_MANIFEST"] == "1" { try data.write(to: file) }
        #expect(try Data(contentsOf: file) == data, "run with UPDATE_SCENARIO_MANIFEST=1 and commit the file")
    }
    #endif
}
