// ErosionPainterExperienceCoreTests — feature 523 (R02-G23-03) T-R02G2303-002 (FR-R02G2303-003, 004, 005, 008, 009;
// SC-R02G2303-002, 004; clarifications Q3, Q4; research R3, R11–R13, R16). The adapter of Erosion Painter's kernel to
// the shared experience contract: the ten controls with their declared ranges; every control accepted and refused as
// stated (the engine's range and count refusals, `r02-g23.not-whole`, the kernel's own codes, `r02-g23.epoch` without
// touching the kernel); the shown epoch reset to the epochs run after every other accepted action and kept by a
// refusal; the digest (domain `r02-g23.erosion-painter.v1`: level number and play fingerprint) unchanged across 200
// seeded snapshots (seed 2_523) under tier changes, time steps and shown-epoch changes, and every snapshot's shown
// heights, drains, flow, sediment, ledger, ridges, canyon and basin equal to the kernel's report at that epoch;
// snapshot schema 1 `{level, records}` restored through the kernel's replay (reset to the neighbouring seed 2_528's
// opening), damaged payloads refused; the table of certified candidates equal to what the generator skips (recomputed
// in 20 groups of 5) and the pinned catalog digest of R02-G23-02 over the levels it names; level 1 won through the
// controls by its witness plan; the scenario manifest (standard scenarios, `full-playthrough`, `hero`, R2-G23-QA-001 …
// 080 and three fixtures) valid, equal to the committed `scenario-manifest.json` (`UPDATE_SCENARIO_MANIFEST=1` rewrites
// it) and its digests, results and outcomes equal to what `ExperienceEngine` gives, every acceptance row ending in the
// state of its family. Host-run (`swift test`); explicit types, plain loops (CI type-check rule). Modelled on
// `MyceliumArchitectExperienceCoreTests` (feature 513). Feature 525 (R02-G23-05) T-R02G2305-004 (clarification
// Q5): schema 2 `{level, mode, progress, records, tutorial}` and digest v2, fifteen controls, `level.next` to the next
// open level (no wrap; `r02-g23.locked` when none); the progression itself is tested in
// `ErosionPainterProgressionCoreTests`.
import Foundation
@testable import ErosionPainterCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreSimulation

/// The id of the experience.
private let coreID: ExperienceID = ExperienceID(rawValue: ErosionPainterExperienceCore.experienceID)!

/// The pinned catalog digest of R02-G23-02.
private let pinnedCatalogDigest: String = "4237a40d4bf37d5afd9d7508ffc636bd6cc40b8bf237fa70fee0a4cb5b0aae83"

/// The digest of `core` as the engine writes it.
private func digest(of core: ErosionPainterExperienceCore) throws -> String {
    var builder: DigestBuilder = DigestBuilder(domain: coreID.rawValue)
    try core.writeDigest(into: &builder)
    return builder.finish().hex
}

#if DEBUG || VISUALCORE_AUTOMATION
/// The manifest, built once per test process (it certifies 80 levels and more).
private let builtManifest: ScenarioManifest = ErosionPainterExperienceCore.manifest(for: coreID)
#endif

@Suite struct ErosionPainterExperienceCoreTests {
    typealias Core = ErosionPainterExperienceCore
    typealias Cell = ErosionPainterCell

    /// The seed of every seeded test of this feature.
    static let seed: UInt64 = 2_523
    /// The neighbouring seed of this feature.
    static let neighbourSeed: UInt64 = 2_528

    /// The opening of level `number`.
    static func core(_ number: Int) throws -> Core { try Core.opening(number: number) }

    /// `core` after `control` with `values`, which must be accepted.
    static func accepted(_ core: Core, _ control: String, _ values: [Double] = []) -> Core {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        #expect(result.isAccepted, "\(control) \(values): \(result.code)")
        return next
    }

    /// The code `core` gives `control` with `values`; checks that a refusal changes nothing, the shown epoch included.
    static func code(_ core: Core, _ control: String, _ values: [Double] = []) throws -> String {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        if !result.isAccepted {
            #expect(next == core && next.shownEpoch == core.shownEpoch, "\(control) \(values) changed the state")
            #expect(try digest(of: next) == digest(of: core))
        }
        return result.code
    }

    /// The values of `cell`.
    static func values(_ cell: Cell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    @Test func theFifteenControlsAreDeclaredWithTheirRanges() {
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Core.actionIDs && ids.count == 15)
        #expect(ids == ["cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear", "erosion.run",
                        "play.undo", "play.redo", "level.next", "erosion.show", "level.select", "mode.daily",
                        "mode.practice", "mode.campaign", "tutorial.dismiss"])
        #expect(Core.experienceID == "r02-g23.erosion-painter" && Core.schemaVersion == 2)
        #expect(Core.digestDomain == "r02-g23.erosion-painter.v2")
        #expect(ErosionPainterExperienceRule.notWhole == "r02-g23.not-whole")
        #expect(ErosionPainterExperienceRule.epoch == "r02-g23.epoch")
        #expect(Core.cellRange == 0...15 && Core.epochRange == 0...32)
        for control in Core.controls {
            switch control.id {
            case "cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear":
                #expect(control.ranges == [0...15, 0...15], "\(control.id)")
            case "erosion.show":
                #expect(control.ranges == [0...32], "\(control.id)")
            case "level.select":
                #expect(control.ranges == [1...100], "\(control.id)")
            case "mode.daily":
                #expect(control.ranges == [1...9999, 1...12, 1...31], "\(control.id)")
            default:
                #expect(control.ranges.isEmpty, "\(control.id)")
            }
        }
        // Three quality tiers, best first, named as the scene's tiers (clarification Q3).
        #expect(Core.qualityTiers == 3)
        let profile: QualityProfile = Core.qualityProfile
        var names: [String] = []
        for level in profile.levels { names.append(level.name) }
        #expect(names == ["level-0", "level-1", "level-2"])
        var tierNames: [String] = []
        for tier in ErosionPainterTier.all { tierNames.append(tier.name) }
        #expect(tierNames == names)
        #expect(profile.levels[0].elementShare == 1 && profile.levels[1].elementShare == 0.5)
        #expect(profile.levels[2].elementShare == 0 && profile.levels[2].effectPasses == 0)
        #expect(profile.levels[0].iterationShare == 1 && profile.levels[1].iterationShare == 0.5)
        #expect(profile.levels[2].iterationShare == 0.25 && profile.levels[0].effectPasses == 2)
        var subdivisions: [Int] = []
        var dashFactors: [Int] = []
        var rain: [Int] = []
        var particles: [Int] = []
        var glow: [Int] = []
        var bevelled: [Bool] = []
        for tier in ErosionPainterTier.all {
            subdivisions.append(tier.subdivisions)
            dashFactors.append(tier.dashFactor)
            rain.append(tier.rainStreaks)
            particles.append(tier.particles)
            glow.append(tier.glowShells)
            bevelled.append(tier.bevelled)
        }
        #expect(subdivisions == [4, 2, 1] && dashFactors == [3, 1, 0] && rain == [6, 4, 2])
        #expect(particles == [64, 32, 0] && glow == [2, 1, 0] && bevelled == [true, true, false])
        #expect(ErosionPainterTier.of(-1) == ErosionPainterTier.all[0] && ErosionPainterTier.of(7).index == 2)
        // Dashes 1 + ⌊factor · F / F_max⌋ (research R6).
        #expect(ErosionPainterTier.of(0).dashes(flow: 12, largest: 12) == 4)
        #expect(ErosionPainterTier.of(0).dashes(flow: 5, largest: 12) == 2)
        #expect(ErosionPainterTier.of(1).dashes(flow: 12, largest: 12) == 2)
        #expect(ErosionPainterTier.of(2).dashes(flow: 12, largest: 12) == 1)
        // The palette of clarification Q2.
        #expect(ErosionPainterPalette.hex == ["#070A1C", "#E2532D", "#2EE6D6", "#3A2350", "#1C1030"])
        #expect(ErosionPainterPalette.all.count == 26)
        let expected: [String] = [
            "#1C1030", "#070A1C", "#FF5A36", "#1A1424", "#E2532D", "#B8402A", "#3A2350", "#D9A066", "#2EE6D6",
            "#1A9FB0", "#7FE9F0", "#E8E4F0", "#9A93B8", "#F2C9A0", "#5B3A8C", "#F5E6D3", "#FFC857", "#1E1A33",
            "#E2532D", "#D9A066", "#2EE6D6", "#E0E6EE", "#F2A23A", "#2A2440", "#FF4FD8", "#FFF4E8",
        ]
        for (index, entry) in ErosionPainterPalette.all.enumerated() {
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
        let level: ErosionPainterLevel = opening.play.level
        let sites: [Cell] = try #require(level.rainSites)
        let editable: [Cell] = level.editable.sorted()
        #expect(opening.levelNumber == 1 && opening.play.stage == .playing && opening.play.actionsSpent == 0)
        #expect(opening.shownEpoch == opening.play.report.epochs.count && opening.shownEpoch == level.epochs)
        // Raise, lower, spillway, rain and clear rain, each one action.
        var core: Core = Self.accepted(opening, "cell.raise", Self.values(editable[1]))
        #expect(core.play.arrangement.edits == [ErosionPainterEdit(cell: editable[1], delta: 1)])
        #expect(core.play.actionsSpent == 1 && core.shownEpoch == core.play.report.epochs.count)
        core = Self.accepted(core, "cell.lower", Self.values(editable[1]))
        #expect(core.play.arrangement.edits.isEmpty && core.play.actionsSpent == 2)
        core = Self.accepted(core, "cell.spillway", Self.values(editable[2]))
        #expect(core.play.arrangement.edits == [ErosionPainterEdit(cell: editable[2], delta: -2)])
        core = Self.accepted(core, "cell.rain", Self.values(sites[0]))
        #expect(core.play.arrangement.clouds == [sites[0]] && core.play.actionsSpent == 4)
        core = Self.accepted(core, "cell.clear", Self.values(sites[0]))
        #expect(core.play.arrangement.clouds.isEmpty && core.play.actionsSpent == 5)
        core = Self.accepted(core, "play.undo")
        #expect(core.play.arrangement.clouds == [sites[0]] && core.play.actionsSpent == 4)
        core = Self.accepted(core, "play.redo")
        #expect(core.play.arrangement.clouds.isEmpty)
        core = Self.accepted(core, "play.undo")
        // The shown epoch: every epoch 0 … the epochs run, presentation only.
        let before: String = try digest(of: core)
        let epochs: Int = core.play.report.epochs.count
        for epoch in 0...epochs {
            let shown: Core = Self.accepted(core, "erosion.show", [Double(epoch)])
            let shownDigest: String = try digest(of: shown)
            #expect(shown.shownEpoch == epoch && shown == core && shownDigest == before)
            #expect(shown.snapshot(time: 0).shownEpoch == epoch)
        }
        // The run wins with level 1's witness plan (a spillway at (2, 1)); the shown epoch stays presentation.
        var planned: Core = opening
        for action in Core.certifiedActions(1) {
            let scripted: ScriptedAction = Core.scripted(action)
            planned = Self.accepted(planned, scripted.control, scripted.values)
        }
        planned = Self.accepted(planned, "erosion.show", [0])
        #expect(planned.shownEpoch == 0)
        planned = Self.accepted(planned, "erosion.run")
        #expect(planned.play.stage == .won && planned.outcome?.code == Core.wonCode)
        #expect(planned.shownEpoch == planned.play.report.epochs.count, "the run shows the epochs run again")
        planned = Self.accepted(planned, "erosion.show", [1])
        #expect(planned.shownEpoch == 1)
        // The next level (opened by the campaign win), a fresh play; since feature 525 no wrap from 100 to 1.
        let next: Core = Self.accepted(planned, "level.next")
        #expect(next.levelNumber == 2 && next.play.actionsSpent == 0 && next.play.stage == .playing)
        #expect(next.shownEpoch == next.play.report.epochs.count && next.outcome == nil)
        #expect(try Self.code(try Self.core(100), "level.next") == "action.rule.r02-g23.locked")
        // A reset returns to the opening with the epochs run shown.
        var reset: Core = Self.accepted(next, "erosion.show", [0])
        reset.reset()
        #expect(reset == opening && reset.shownEpoch == opening.shownEpoch)
    }

    @Test func everyControlIsRefusedAsStated() throws {
        let opening: Core = try Self.core(1)
        let level: ErosionPainterLevel = opening.play.level
        let sites: [Cell] = try #require(level.rainSites)
        let editable: [Cell] = level.editable.sorted()
        let outOfRange: String = "action.out-of-range"
        let wrongCount: String = "action.wrong-value-count"
        let notWhole: String = "action.rule.r02-g23.not-whole"
        let kernel: String = "action.rule.r02-g23.action"
        let stage: String = "action.rule.r02-g23.stage"
        let budget: String = "action.rule.r02-g23.budget"
        let epoch: String = "action.rule.r02-g23.epoch"
        // Outside the declared ranges, non-finite values and wrong counts: refused before the kernel.
        let ranged: [(String, [Double])] = [
            ("cell.raise", [16, 0]), ("cell.raise", [-1, 0]), ("cell.lower", [0, 16]), ("cell.spillway", [0, -1]),
            ("cell.rain", [16, 16]), ("cell.clear", [-1, -1]), ("erosion.show", [33]), ("erosion.show", [-1]),
        ]
        for (control, values) in ranged {
            #expect(try Self.code(opening, control, values) == outOfRange, "\(control) \(values)")
        }
        #expect(try Self.code(opening, "erosion.show", [Double.nan]) != "accepted")
        #expect(try Self.code(opening, "cell.raise", [Double.infinity, 0]) != "accepted")
        let counted: [(String, [Double])] = [
            ("cell.raise", []), ("cell.raise", [1]), ("cell.lower", [1, 1, 1]), ("cell.spillway", [1]),
            ("cell.rain", []), ("cell.clear", [1]), ("erosion.run", [1]), ("play.undo", [1]), ("play.redo", [1]),
            ("level.next", [1]), ("erosion.show", []), ("erosion.show", [1, 1]),
        ]
        for (control, values) in counted {
            #expect(try Self.code(opening, control, values) == wrongCount, "\(control) \(values)")
        }
        // Fractions: the adapter's own code.
        let fractions: [(String, [Double])] = [
            ("cell.raise", [0.5, 0]), ("cell.lower", [1, 1.5]), ("cell.spillway", [2.5, 2]), ("cell.rain", [0.5, 1]),
            ("cell.clear", [3, 6.5]), ("erosion.show", [0.5]),
        ]
        for (control, values) in fractions {
            #expect(try Self.code(opening, control, values) == notWhole, "\(control) \(values)")
        }
        // The kernel's own refusals: a cell that is not editable or off the board (within the ranges), rain on the
        // outlet, on the fixed rain cell or off the rain sites, a clear without a placed cloud, nothing to undo or redo.
        let locked: Cell = Core.firstNotEditable(level)
        #expect(!level.editable.contains(locked))
        #expect(try Self.code(opening, "cell.raise", Self.values(locked)) == kernel)
        #expect(try Self.code(opening, "cell.lower", Self.values(locked)) == kernel)
        #expect(try Self.code(opening, "cell.spillway", Self.values(locked)) == kernel)
        #expect(try Self.code(opening, "cell.raise", [15, 15]) == kernel)
        #expect(try Self.code(opening, "cell.rain", [15, 15]) == kernel)
        #expect(try Self.code(opening, "cell.rain", Self.values(level.outlets[0])) == kernel)
        #expect(try Self.code(opening, "cell.rain", Self.values(level.fixedRain[0])) == kernel)
        let nonSite: Cell = try #require(Core.notRainSite(level))
        #expect(try Self.code(opening, "cell.rain", Self.values(nonSite)) == kernel)
        #expect(try Self.code(opening, "cell.clear", Self.values(sites[0])) == kernel)
        #expect(try Self.code(opening, "play.undo") == kernel)
        #expect(try Self.code(opening, "play.redo") == kernel)
        // Limits: level 1 allows one placed cloud and a reserve of 4.
        let rained: Core = Self.accepted(opening, "cell.rain", Self.values(sites[0]))
        #expect(level.maxClouds == 1 && level.reserve == 4)
        #expect(try Self.code(rained, "cell.rain", Self.values(sites[1])) == kernel, "the cloud limit")
        #expect(try Self.code(rained, "cell.rain", Self.values(sites[0])) == kernel, "a rained cell")
        var raised: Core = opening
        for _ in 0..<level.reserve { raised = Self.accepted(raised, "cell.raise", Self.values(editable[1])) }
        #expect(try Self.code(raised, "cell.raise", Self.values(editable[1])) == kernel, "no reserve left")
        // An epoch above the epochs run: the adapter's code, the kernel untouched.
        let runs: Int = rained.play.report.epochs.count
        let shownBefore: Core = Self.accepted(rained, "erosion.show", [0])
        #expect(try Self.code(shownBefore, "erosion.show", [Double(runs + 1)]) == epoch)
        #expect(try Self.code(shownBefore, "erosion.show", [32]) == epoch)
        #expect(try Self.code(opening, "erosion.show", [Double(opening.play.report.epochs.count + 1)]) == epoch)
        // A refusal keeps the shown epoch; an accepted action shows the epochs run again.
        #expect(try Self.code(shownBefore, "cell.raise", Self.values(locked)) == kernel)
        let undone: Core = Self.accepted(shownBefore, "play.undo")
        #expect(shownBefore.shownEpoch == 0 && undone.shownEpoch == undone.play.report.epochs.count)
        // The budget: level 1's whole budget spent toggling a raise and a lower, then refused.
        var spent: Core = opening
        for index in 0..<level.budget {
            spent = Self.accepted(spent, index % 2 == 0 ? "cell.raise" : "cell.lower", Self.values(editable[1]))
        }
        #expect(spent.play.actionsLeft == 0)
        let further: String = level.budget % 2 == 0 ? "cell.raise" : "cell.lower"
        #expect(try Self.code(spent, further, Self.values(editable[1])) == budget)
        // A won play is final: arrangement actions, the run and undo are refused by stage; showing still works.
        var winning: Core = opening
        for action in Core.certifiedActions(1) {
            let scripted: ScriptedAction = Core.scripted(action)
            winning = Self.accepted(winning, scripted.control, scripted.values)
        }
        let won: Core = Self.accepted(winning, "erosion.run")
        #expect(try Self.code(won, "cell.raise", Self.values(editable[1])) == stage)
        #expect(try Self.code(won, "cell.rain", Self.values(sites[0])) == stage)
        #expect(try Self.code(won, "erosion.run") == stage)
        #expect(try Self.code(won, "play.undo") == stage)
        #expect(try Self.code(won, "play.redo") == stage)
        #expect(try Self.code(won, "erosion.show", [Double(won.play.report.epochs.count + 1)]) == epoch)
        #expect(Self.accepted(won, "erosion.show", [0]).shownEpoch == 0)
        // A failed play: undo returns to playing.
        let failed: Core = Self.accepted(opening, "erosion.run")
        #expect(failed.play.stage == .failed && failed.outcome?.code == Core.failedCode)
        #expect(try Self.code(failed, "cell.raise", Self.values(editable[1])) == stage)
        let retried: Core = Self.accepted(failed, "play.undo")
        let retriedDigest: String = try digest(of: retried)
        let openingDigest: String = try digest(of: opening)
        #expect(retried.play.stage == .playing && retriedDigest == openingDigest)
    }

    /// The heights, drains and flow of `report` at epoch `epoch` (0 … n), as clarification Q3 states them.
    static func expectedShown(_ report: ErosionPainterReport, _ epoch: Int)
        -> (heights: [[Int]], drains: [[ErosionPainterDrain]], flow: [[Int]]) {
        let run: Int = report.epochs.count
        if epoch == 0 {
            var zeros: [[Int]] = []
            for line in report.startHeights { zeros.append([Int](repeating: 0, count: line.count)) }
            return (report.startHeights, report.epochs[0].drains, zeros)
        }
        if epoch == run { return (report.finalHeights, report.finalDrains, report.epochs[epoch - 1].flow) }
        return (report.epochs[epoch].heights, report.epochs[epoch - 1].drains, report.epochs[epoch - 1].flow)
    }

    /// Checks every value `snapshot` derives at its shown epoch against `report` and `level` directly.
    static func checkDerived(_ snapshot: ErosionPainterSceneSnapshot, _ report: ErosionPainterReport,
                             _ level: ErosionPainterLevel, _ label: String) {
        let epoch: Int = snapshot.shownEpoch
        let shown: (heights: [[Int]], drains: [[ErosionPainterDrain]], flow: [[Int]]) =
            expectedShown(report, epoch)
        #expect(snapshot.shownHeights == shown.heights && snapshot.shownDrains == shown.drains, "\(label)")
        #expect(snapshot.shownFlow == shown.flow, "\(label)")
        var largest: Int = 1
        var ground: Int = 0
        for row in 0..<level.height {
            for column in 0..<level.width {
                largest = max(largest, shown.flow[row][column])
                ground += shown.heights[row][column]
                var deposited: Int = 0
                for index in 0..<epoch { deposited += report.epochs[index].deposited[row][column] }
                #expect(snapshot.sediment[row][column] == deposited, "\(label) sediment (\(column), \(row))")
            }
        }
        var exported: Int = 0
        for index in 0..<epoch { exported += report.epochs[index].exported }
        #expect(snapshot.largestFlow == largest, "\(label)")
        #expect(snapshot.shownLedger == ErosionPainterLedger(ground: ground, reserve: report.ledger.reserve,
                                                             exported: exported), "\(label)")
        if epoch == report.epochs.count { #expect(snapshot.shownLedger == report.ledger, "\(label) final ledger") }
        #expect(snapshot.shownLedger.total == level.materialTotal, "\(label) the ledger balances")
        for (index, ridge) in level.ridges.enumerated() {
            let held: Bool = shown.heights[ridge.cell.row][ridge.cell.column] >= ridge.guardHeight
            #expect(snapshot.isHeld(index) == held, "\(label) ridge \(index)")
        }
        for (index, target) in level.canyon.enumerated() {
            let row: Int = target.cell.row
            let column: Int = target.cell.column
            let onTarget: Bool = shown.drains[row][column] == .toward(target.drain)
                && abs(shown.heights[row][column] - target.targetHeight) <= level.depthTolerance
            #expect(snapshot.isOnTarget(index) == onTarget, "\(label) canyon \(index)")
        }
        var dry: Bool = true
        if epoch > 0 {
            let routed: ErosionPainterEpoch = report.epochs[epoch - 1]
            for cell in level.basin where routed.drains[cell.row][cell.column] == .pit
                && routed.flow[cell.row][cell.column] > 0 {
                dry = false
            }
        }
        #expect(snapshot.isBasinDry == dry, "\(label) basin")
        #expect(!snapshot.isHeld(level.ridges.count) && !snapshot.isOnTarget(level.canyon.count))
    }

    @Test func theDigestIgnoresTierTimeAndShownEpochAcross200SeededSnapshots() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let numbers: [Int] = [1, 21, 41, 61, 81]
        var openings: [Core] = []
        for number in numbers { openings.append(try Self.core(number)) }
        var digests: Set<String> = []
        for sample in 0..<200 {
            var core: Core = openings[sample % openings.count]
            let moves: Int = random.int(0...4)
            for _ in 0..<moves {
                let legal: [ErosionPainterAction] = Core.legalMoves(core.play)
                guard !legal.isEmpty else { break }
                let action: ErosionPainterAction = legal[random.int(0...(legal.count - 1))]
                let scripted: ScriptedAction = Core.scripted(action)
                core = Self.accepted(core, scripted.control, scripted.values)
            }
            if random.int(0...4) == 0 { core = Self.accepted(core, "erosion.run") }
            let base: String = try digest(of: core)
            digests.insert(base)
            let report: ErosionPainterReport = core.play.report
            let level: ErosionPainterLevel = core.play.level
            var varied: Core = core
            for _ in 0..<3 {
                varied.setQualityTier(random.int(-1...3))
                varied.update(step: random.int(0...1_000))
                let epoch: Int = random.int(0...report.epochs.count)
                varied = Self.accepted(varied, "erosion.show", [Double(epoch)])
                let time: Double = random.double() * 600
                let snapshot: ErosionPainterSceneSnapshot = varied.snapshot(time: time)
                #expect(try digest(of: varied) == base, "sample \(sample)")
                #expect(varied == core && varied.renderTier == ErosionPainterTier.of(varied.qualityTier))
                // The snapshot is the kernel's report, the shown epoch presentation.
                #expect(snapshot.shownEpoch == epoch && snapshot.time == time)
                #expect(snapshot.epochsRun == report.epochs.count && snapshot.report == report)
                #expect(snapshot.level == level && snapshot.stage == core.play.stage)
                #expect(snapshot.arrangement == core.play.arrangement && snapshot.actionsLeft == core.play.actionsLeft)
                #expect(snapshot.budget == level.budget && snapshot.levelNumber == core.levelNumber)
                #expect(snapshot.failure == (core.play.failure ?? report.failure))
                #expect(snapshot.fitScale == 1.9 / Double(max(level.width, level.height)))
                Self.checkDerived(snapshot, report, level, "sample \(sample) epoch \(epoch)")
            }
        }
        #expect(digests.count > 20, "the samples cover many states: \(digests.count)")
    }

    @Test func theSnapshotClampsItsEpochAndTime() throws {
        let opening: Core = try Self.core(1)
        let play: ErosionPainterPlay = opening.play
        let high: ErosionPainterSceneSnapshot = ErosionPainterSceneSnapshot(play: play, shownEpoch: 99, levelNumber: 1,
                                                                            time: -.infinity)
        let low: ErosionPainterSceneSnapshot = ErosionPainterSceneSnapshot(play: play, shownEpoch: -3, levelNumber: 1,
                                                                           time: .nan)
        #expect(high.shownEpoch == play.report.epochs.count && high.time == 0)
        #expect(low.shownEpoch == 0 && low.time == 0 && low.isBasinDry && low.largestFlow == 1)
        #expect(low.shownHeights == play.report.startHeights && !low.isWon)
        #expect(ErosionPainterSceneSnapshot.fitScale(width: 6, height: 6) == 1.9 / 6)
        #expect(ErosionPainterSceneSnapshot.fitScale(width: 0, height: 0) == 1.9)
        #expect(high.shownHeight(Cell(column: -1, row: 0)) == nil)
    }

    /// The fields of a schema-2 payload after its level number: campaign mode, level 1 open, no records (feature 525).
    static let restOfPayload: String = ",\"mode\":{\"mode\":\"campaign\"},"
        + "\"progress\":{\"frontier\":1,\"solved\":[]},\"records\":[]}"

    @Test func theSnapshotRoundTripsAndDamagedPayloadsAreRefused() throws {
        let opening: Core = try Self.core(1)
        let sites: [Cell] = try #require(opening.play.level.rainSites)
        let editable: [Cell] = opening.play.level.editable.sorted()
        var core: Core = Self.accepted(opening, "cell.raise", Self.values(editable[1]))
        core = Self.accepted(core, "cell.rain", Self.values(sites[0]))
        core = Self.accepted(core, "play.undo")
        core = Self.accepted(core, "erosion.show", [0])
        let payload: Data = try core.snapshotPayload()
        let object: [String: Any] = try #require(try JSONSerialization.jsonObject(with: payload) as? [String: Any])
        #expect(Set(object.keys) == ["level", "mode", "progress", "records", "tutorial"])
        let restored: Core = try Core.restore(payload: payload, seed: Self.seed)
        let restoredDigest: String = try digest(of: restored)
        let savedDigest: String = try digest(of: core)
        #expect(restored == core && restoredDigest == savedDigest)
        #expect(restored.play.canRedo && restored.shownEpoch == restored.play.report.epochs.count)
        #expect(restored.openingNumber == Core.levelNumber(forSeed: Self.seed) && restored.openingNumber == 24)
        var reset: Core = try Core.restore(payload: payload, seed: Self.neighbourSeed)
        #expect(reset.openingNumber == 29)
        reset.reset()
        #expect(reset.levelNumber == Core.levelNumber(forSeed: Self.neighbourSeed) && reset.play.actionsSpent == 0)
        // Damaged payloads change nothing and are refused with their reason.
        #expect(throws: ErosionPainterRestoreRefusal.damaged) {
            _ = try Core.restore(payload: Data("{\"level\":1}".utf8), seed: 0)
        }
        #expect(throws: ErosionPainterRestoreRefusal.damaged) {
            _ = try Core.restore(payload: Data("not json".utf8), seed: 0)
        }
        #expect(throws: ErosionPainterRestoreRefusal.levelNumber(0)) {
            _ = try Core.restore(payload: Data(("{\"level\":0" + Self.restOfPayload).utf8), seed: 0)
        }
        #expect(throws: ErosionPainterRestoreRefusal.levelNumber(101)) {
            _ = try Core.restore(payload: Data(("{\"level\":101" + Self.restOfPayload).utf8), seed: 0)
        }
        var moved: [String: Any] = object
        moved["level"] = 2
        let otherLevel: Data = try JSONSerialization.data(withJSONObject: moved, options: [.sortedKeys])
        #expect(throws: ErosionPainterRestoreRefusal.kernel(.malformed("seed 0"))) {
            _ = try Core.restore(payload: otherLevel, seed: 0)
        }
        // A won play restores won, a failed play failed.
        var winning: Core = opening
        for action in Core.certifiedActions(1) {
            let scripted: ScriptedAction = Core.scripted(action)
            winning = Self.accepted(winning, scripted.control, scripted.values)
        }
        let won: Core = Self.accepted(winning, "erosion.run")
        let back: Core = try Core.restore(payload: try won.snapshotPayload(), seed: 0)
        #expect(back == won && back.outcome?.code == Core.wonCode)
        let failed: Core = Self.accepted(opening, "erosion.run")
        let backFailed: Core = try Core.restore(payload: try failed.snapshotPayload(), seed: 0)
        #expect(backFailed == failed && backFailed.outcome?.code == Core.failedCode)
        #expect(backFailed.shownEpoch == failed.play.report.epochs.count)
    }

    @Test func level1IsWonThroughTheControlsByItsWitnessPlan() async throws {
        #expect(Core.certifiedActions(1) == [.spillway(Cell(column: 2, row: 1))])
        var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: coreID)
        try await engine.prepare(seed: 0)
        try engine.activate()
        for action in Core.certifiedActions(1) + [.run] {
            let scripted: ScriptedAction = Core.scripted(action)
            #expect(engine.handle(control: scripted.control, values: scripted.values).isAccepted)
        }
        let core: Core = try #require(engine.core)
        #expect(core.levelNumber == 1 && core.play.stage == .won && core.outcome?.code == Core.wonCode)
        let snapshot: ErosionPainterSceneSnapshot = core.snapshotForRendering
        #expect(snapshot.isWon && snapshot.time == 0 && snapshot.shownEpoch == snapshot.epochsRun)
        for index in core.play.level.canyon.indices { #expect(snapshot.isOnTarget(index), "canyon \(index)") }
        for index in core.play.level.ridges.indices { #expect(snapshot.isHeld(index), "ridge \(index)") }
        #expect(snapshot.isBasinDry)
    }

    @Test(arguments: 0..<20) func theCertifiedCandidateTableIsWhatTheGeneratorSkips(group: Int) throws {
        #expect(Core.certifiedCandidates.count == 100)
        for number in (5 * group + 1)...(5 * group + 5) {
            let previous: ErosionPainterLevel? = number > 1 ? try Core.level(number: number - 1) : nil
            let entry: ErosionPainterManifestEntry = ErosionPainterManifest.entries[number - 1]
            let generated: ErosionPainterGeneratedLevel = try ErosionPainterGenerator.generate(entry,
                                                                                              previous: previous)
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
        var levels: [ErosionPainterLevel] = []
        for number in numbers { levels.append(try Core.level(number: number)) }
        #expect(ErosionPainterGenerator.digest(levels) == pinnedCatalogDigest)
        #expect(Core.levelNumber(forSeed: 0) == 1 && Core.levelNumber(forSeed: 2_523) == 24)
        #expect(throws: ErosionPainterError.level("number")) { _ = try Core.level(number: 0) }
        #expect(throws: ErosionPainterError.level("number")) { _ = try Core.level(number: 101) }
    }

    #if DEBUG || VISUALCORE_AUTOMATION
    @Test func theManifestIsAValidRoundTwoGame() {
        let manifest: ScenarioManifest = builtManifest
        let problems: [String] = ScenarioManifestValidator.problems(
            manifest, controls: Core.controls, content: ContentRequirement(fixtures: 3, acceptance: 80, levels: 100))
        #expect(problems.isEmpty, "\(problems)")
        var acceptanceNames: [String] = []
        var rowIDs: [String] = []
        var titles: [String] = []
        for row in 1...80 {
            acceptanceNames.append(Core.acceptanceName(row))
            rowIDs.append(Core.acceptanceRowID(row))
            titles.append(Core.acceptanceTitle(row))
        }
        #expect(rowIDs[0] == "R2-G23-QA-001" && rowIDs[79] == "R2-G23-QA-080")
        #expect(Set(rowIDs).count == 80 && Set(titles).count == 80)
        // The archived titles of rows 1, 22 and 80 (round2.md section 6.23.19).
        #expect(titles[0] == "Truth and state transitions: fresh install and zero-history start")
        #expect(titles[21] == "Numeric and geometry edge: mid-level save/resume")
        #expect(titles[79] == "Integration, privacy and devices: resume after an app process kill")
        var names: [String] = []
        for spec in manifest.scenarios { names.append(spec.name) }
        #expect(names == ScenarioManifest.standardNames + ["full-playthrough", "hero"] + acceptanceNames
            + ["fixture-level-1-solved", "fixture-run-fails", "fixture-undo-redo"])
        #expect(manifest.kind == .game && manifest.round == 2 && manifest.experience == coreID)
        // The archived rows 1 … 10 name these levels (round2.md: 077, 084, … 033, 040).
        let named: [Int] = [77, 84, 91, 98, 5, 12, 19, 26, 33, 40]
        #expect(Array(Core.acceptanceLevels.prefix(10)) == named)
        #expect(Set(Core.acceptanceLevels).count == 80)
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
        // The hero shows the last epoch of the certified plan of level 1 with every canyon cell on target.
        let hero: Core? = Core.played(seed: Core.manifestSeed, entries: Core.heroEntries)
        let heroSnapshot: ErosionPainterSceneSnapshot? = hero?.snapshotForRendering
        #expect(hero?.play.stage == .playing && heroSnapshot?.shownEpoch == heroSnapshot?.epochsRun)
        if let heroSnapshot {
            for index in heroSnapshot.level.canyon.indices { #expect(heroSnapshot.isOnTarget(index), "hero \(index)") }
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
        // Won: completion, full-playthrough, the solved fixture, the five odd witness rows, the rendering and the
        // persistence rows; failed: the failing fixture, the five even witness rows (exhausted paths) and the two truth
        // rows whose command is the run (rows 1 and 6).
        #expect(outcomes[Core.wonCode] == 28 && outcomes[Core.failedCode] == 8, "\(outcomes)")
    }

    /// The kernel record kinds of `core`'s play after its opening records (begin and the tutorial's dismissal).
    static func kinds(_ core: Core) -> [ErosionPainterRecord.Kind] {
        var result: [ErosionPainterRecord.Kind] = []
        for record in core.play.records where record.kind != .begin && record.kind != .dismissTutorial {
            result.append(record.kind)
        }
        return result
    }

    /// The number of `code` among `results`.
    static func count(_ code: String, in results: [String]) -> Int {
        var total: Int = 0
        for each in results where each == code { total += 1 }
        return total
    }

    @Test func everyAcceptanceRowEndsInTheStateOfItsFamily() throws {
        var runFailures: Set<String> = []
        for row in 1...80 {
            let level: Int = Core.acceptanceLevel(row)
            let name: String = Core.acceptanceName(row)
            let spec: ScenarioSpec = try #require(builtManifest.scenarios.first { $0.name == name })
            #expect(spec.seed == UInt64(level - 1), "\(name)")
            var results: [String] = []
            for entry in spec.entries where entry.action != nil { results.append(entry.result ?? "accepted") }
            let core: Core = try #require(Core.played(seed: spec.seed, entries: spec.entries), "\(name)")
            let opening: String = try #require(Core.expectedDigest(for: coreID, seed: spec.seed, entries: []))
            let final: String = try digest(of: core)
            let kinds: [ErosionPainterRecord.Kind] = Self.kinds(core)
            switch Core.acceptanceFamily(row) {
            case .truth:
                let command: ErosionPainterAction = try #require(Core.truthCommand(row: row, number: level), "\(name)")
                let expected: [String] = [Core.epochCode, Core.outOfRangeCode, Core.kernelActionCode,
                                          Core.kernelActionCode, Core.kernelActionCode]
                #expect(results == ["accepted", expected[(row - 1) % 5]], "\(name): \(results)")
                #expect(kinds == [ErosionPainterPlay.kind(of: command)], "\(name)")
                #expect(core.play.stage == ((row - 1) % 5 == 0 ? .failed : .playing), "\(name)")
            case .witness:
                if row % 2 == 1 {
                    #expect(core.play.stage == .won && Self.count(Core.acceptedCode, in: results) == results.count)
                    #expect(Self.count(.undo, in: kinds) == 2 && Self.count(.run, in: kinds) == 2, "\(name)")
                    let perturbed: Core? = Core.played(seed: spec.seed, entries: Array(spec.entries.dropLast(4)))
                    #expect(perturbed?.play.stage == .failed, "\(name): the perturbed plan fails")
                    if let failure = perturbed?.play.failure { runFailures.insert(failure.code) }
                } else {
                    #expect(core.play.stage == .failed && core.play.actionsLeft == 0, "\(name)")
                    #expect(Array(results.suffix(3)) == [Core.budgetCode, "accepted", Core.stageCode], "\(name)")
                    if let failure = core.play.failure { runFailures.insert(failure.code) }
                }
            case .numeric:
                #expect(final == opening && core.play.stage == .playing && core.play.actionsSpent == 0, "\(name)")
                #expect(Self.count(Core.outOfRangeCode, in: results) == 3, "\(name)")
                #expect(Self.count(Core.kernelActionCode, in: results) == 2, "\(name)")
                #expect(Self.count(Core.notWholeCode, in: results) == 1, "\(name)")
                #expect(Self.count(Core.epochCode, in: results) == 1, "\(name)")
                #expect(core.shownEpoch == core.play.report.epochs.count, "\(name)")
            case .touch:
                let probe: ErosionPainterAction = try #require(Core.probeMove(level), "\(name)")
                let moved: String = try #require(Core.expectedDigest(for: coreID, seed: spec.seed,
                                                                     entries: [Core.actionEntry(probe)]))
                #expect(final == moved && final != opening, "\(name)")
                #expect(core.shownEpoch == Core.touchEpoch(level) && results.last == Core.kernelActionCode, "\(name)")
            case .rendering:
                #expect(core.play.stage == .won && results.last == Core.stageCode, "\(name)")
                var tiered: Core = core
                for tier in 0..<Core.qualityTiers {
                    tiered.setQualityTier(tier)
                    let snapshot: ErosionPainterSceneSnapshot = tiered.snapshot(time: Double(tier) * 0.75)
                    #expect(snapshot.isWon && snapshot.failure == nil, "\(name)")
                    var offTarget: Int = 0
                    for index in snapshot.level.canyon.indices where !snapshot.isOnTarget(index) { offTarget += 1 }
                    #expect(offTarget <= snapshot.level.drainageTolerance, "\(name): \(offTarget) off target")
                    for index in snapshot.level.ridges.indices { #expect(snapshot.isHeld(index), "\(name)") }
                    #expect(try digest(of: tiered) == final, "\(name): tier \(tier)")
                }
            case .accessibility:
                #expect(core.play.stage == .playing && Array(kinds.suffix(2)) == [.run, .undo], "\(name)")
                let beforeRun: String = try #require(Core.expectedDigest(for: coreID, seed: spec.seed,
                                                                         entries: Array(spec.entries.dropLast(2))))
                #expect(final == beforeRun, "\(name): the honest retry")
                let failedRun: Core? = Core.played(seed: spec.seed, entries: Array(spec.entries.dropLast()))
                let failure: ErosionPainterFailure = try #require(failedRun?.play.failure, "\(name)")
                runFailures.insert(failure.code)
                #expect(!core.play.level.failureDescription(failure).isEmpty, "\(name): named in words")
            case .persistence:
                #expect(core.play.stage == .won && Array(kinds.prefix(4).dropFirst()) == [.undo, .redo, .undo])
                let restored: Core = try Core.restore(payload: core.snapshotPayload(), seed: spec.seed)
                let restoredDigest: String = try digest(of: restored)
                #expect(restored == core && restoredDigest == final, "\(name)")
            case .integration:
                #expect(core.levelNumber == Core.nextLevel(after: level) && core.play.stage == .playing, "\(name)")
                #expect(core.play.actionsSpent == 0 && kinds.count == 2 && kinds.last == .undo, "\(name)")
                #expect(results.last == Core.kernelActionCode, "\(name)")
            }
        }
        #expect(runFailures.isSubset(of: Set(Core.preferredFailures)) && runFailures.count >= 2, "\(runFailures)")
    }

    /// The number of `kind` among `kinds`.
    static func count(_ kind: ErosionPainterRecord.Kind, in kinds: [ErosionPainterRecord.Kind]) -> Int {
        var total: Int = 0
        for each in kinds where each == kind { total += 1 }
        return total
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
