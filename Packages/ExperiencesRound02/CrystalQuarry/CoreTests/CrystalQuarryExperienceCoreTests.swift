// CrystalQuarryExperienceCoreTests — feature 533 (R02-G24-03) T-R02G2403-002 (FR-R02G2403-003, 004, 005, 008, 009;
// SC-R02G2403-002, 004; clarifications Q2, Q3, Q4; research R3, R11–R13, R16). The adapter of Crystal Quarry's kernel
// to the shared experience contract: the ten controls with their declared ranges; every control accepted and refused
// as stated (the engine's range and count refusals, `r02-g24.not-whole`, `r02-g24.plane` without touching the kernel,
// the kernel's own codes); the digest (domain `r02-g24.crystal-quarry.v1`: level number and play fingerprint)
// unchanged across 200 seeded snapshots (seed 2_533) under tier changes, time steps and lift-fraction changes, and
// every snapshot's pieces, lifts, support, exposure, fracture edges, chunk edges and largest chunk equal to the
// kernel's report; the lift fraction after commit, undo, redo, `level.next`, reset and restore (research R11); the
// palette of clarification Q2 and the tiers of Q3; snapshot schema 1 `{level, records}` restored through the kernel's
// replay (reset to the neighbouring seed 2_538's opening), damaged payloads refused; the table of certified candidates
// equal to what the generator skips (recomputed in 20 groups of 5) and the pinned catalog digest of R02-G24-02 over
// the levels it names; level 1 won through the controls by its witness plan; the scenario manifest (standard
// scenarios, `full-playthrough`, `hero`, R2-G24-QA-001 … 080 and three fixtures) valid, equal to the committed
// `scenario-manifest.json` (`UPDATE_SCENARIO_MANIFEST=1` rewrites it) and its digests, results and outcomes equal to
// what `ExperienceEngine` gives, every acceptance row ending in the state of its command. Host-run (`swift test`);
// explicit types, plain loops (CI type-check rule); no wall-clock assertion. Modelled on
// `ErosionPainterExperienceCoreTests` (feature 523). Feature 535 (R02-G24-05) T-R02G2405-004 (clarification Q5): schema
// 2 `{level, mode, progress, records, tutorial}` and digest v2, fifteen controls, `level.next` to the next open level
// (no wrap; `r02-g24.locked` when none); the progression itself is tested in `CrystalQuarryProgressionCoreTests`.
import Foundation
@testable import CrystalQuarryCore
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCoreSimulation

/// The id of the experience.
private let coreID: ExperienceID = ExperienceID(rawValue: CrystalQuarryExperienceCore.experienceID)!

/// The pinned catalog digest of R02-G24-02.
private let pinnedCatalogDigest: String = "eae8c1a8ae29f99abd7fb1a23096ad4a792bd0038e43ee87d8ec8bb1607501ef"

/// The digest of `core` as the engine writes it.
private func digest(of core: CrystalQuarryExperienceCore) throws -> String {
    var builder: DigestBuilder = DigestBuilder(domain: coreID.rawValue)
    try core.writeDigest(into: &builder)
    return builder.finish().hex
}

#if DEBUG || VISUALCORE_AUTOMATION
/// The manifest, built once per test process (it certifies 80 levels and more).
private let builtManifest: ScenarioManifest = CrystalQuarryExperienceCore.manifest(for: coreID)
#endif

@Suite struct CrystalQuarryExperienceCoreTests {
    typealias Core = CrystalQuarryExperienceCore
    typealias Cell = CrystalQuarryCell

    /// The seed of every seeded test of this feature.
    static let seed: UInt64 = 2_533
    /// The neighbouring seed of this feature.
    static let neighbourSeed: UInt64 = 2_538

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
    static func accepted(_ core: Core, _ action: CrystalQuarryAction) -> Core {
        let scripted: ScriptedAction = Core.scripted(action, in: core.play.level)
        return accepted(core, scripted.control, scripted.values)
    }

    /// The code `core` gives `control` with `values`; checks that a refusal changes nothing, the lift state included.
    static func code(_ core: Core, _ control: String, _ values: [Double] = []) throws -> String {
        var next: Core = core
        let result: ActionResult = next.apply(ExperienceAction(control: control, values: values, step: 0))
        if !result.isAccepted {
            #expect(next == core && next.committedAt == core.committedAt, "\(control) \(values) changed the state")
            #expect(next.liftSettled == core.liftSettled, "\(control) \(values) changed the lift state")
            #expect(try digest(of: next) == digest(of: core))
        }
        return result.code
    }

    /// The values of `cell`.
    static func values(_ cell: Cell) -> [Double] { [Double(cell.column), Double(cell.row)] }

    /// The opening of level 1 after its certified plan (not committed).
    static func planned() throws -> Core {
        var core: Core = try Self.core(1)
        for action in Core.certifiedActions(1) { core = Self.accepted(core, action) }
        return core
    }

    @Test func theFifteenControlsAreDeclaredWithTheirRanges() {
        var ids: [String] = []
        for control in Core.controls { ids.append(control.id) }
        #expect(ids == Core.actionIDs && ids.count == 15)
        #expect(ids == ["plane.select", "plane.rotate", "cell.split", "plan.unsplit", "cell.lift", "cell.unlift",
                        "quarry.commit", "play.undo", "play.redo", "level.next", "level.select", "mode.daily",
                        "mode.practice", "mode.campaign", "tutorial.dismiss"])
        #expect(Core.experienceID == "r02-g24.crystal-quarry" && Core.schemaVersion == 2)
        #expect(Core.digestDomain == "r02-g24.crystal-quarry.v2")
        #expect(CrystalQuarryExperienceRule.notWhole == "r02-g24.not-whole")
        #expect(CrystalQuarryExperienceRule.plane == "r02-g24.plane")
        #expect(Core.columnRange == 0...11 && Core.rowRange == 0...9 && Core.planeRange == 0...15)
        #expect(Core.liftSeconds == 0.5)
        for control in Core.controls {
            switch control.id {
            case "cell.split", "cell.lift", "cell.unlift":
                #expect(control.ranges == [0...11, 0...9], "\(control.id)")
            case "plane.select":
                #expect(control.ranges == [0...15], "\(control.id)")
            case "level.select":
                #expect(control.ranges == [1...100], "\(control.id)")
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
        for tier in CrystalQuarryTier.all { tierNames.append(tier.name) }
        #expect(tierNames == names)
        #expect(profile.levels[0].elementShare == 1 && profile.levels[1].elementShare == 0.5)
        #expect(profile.levels[2].elementShare == 0 && profile.levels[2].effectPasses == 0)
        #expect(profile.levels[0].iterationShare == 1 && profile.levels[1].iterationShare == 0.5)
        #expect(profile.levels[2].iterationShare == 0.25 && profile.levels[0].effectPasses == 2)
        #expect(profile.levels[1].effectPasses == 1)
        var bevels: [Int] = []
        var sparkle: [Int] = []
        var dust: [Int] = []
        var glow: [Int] = []
        var bevelled: [Bool] = []
        for tier in CrystalQuarryTier.all {
            bevels.append(tier.bevelSegments)
            sparkle.append(tier.sparkle)
            dust.append(tier.dust)
            glow.append(tier.glowShells)
            bevelled.append(tier.isBevelled)
        }
        #expect(bevels == [3, 1, 0] && sparkle == [48, 24, 0] && dust == [64, 32, 0] && glow == [2, 1, 0])
        #expect(bevelled == [true, true, false])
        #expect(CrystalQuarryTier.of(-1) == CrystalQuarryTier.all[0] && CrystalQuarryTier.of(7).index == 2)
        #expect(CrystalQuarryTier.of(0).bevelWidth(scale: 0.5) == 0.03)
        #expect(CrystalQuarryTier.of(2).bevelWidth(scale: 0.5) == 0)
        // The palette of clarification Q2, in its order.
        #expect(CrystalQuarryPalette.hex == ["#05070B", "#2B2F36", "#2BD98B", "#FF4F7B", "#141821"])
        #expect(CrystalQuarryPalette.all.count == 27)
        let expected: [String] = [
            "#141821", "#05070B", "#1B1D22", "#2A2D33", "#2B2F36", "#16181D", "#6E7A8C", "#3A3630", "#0A0B0E",
            "#FFB347", "#8FF5D2", "#2BD98B", "#0F7A4E", "#FF4F7B", "#9FB4C8", "#7F8FA6", "#E8F1FF", "#D7E3F4",
            "#1A1E26", "#4A3A2E", "#FFB347", "#E0E6EE", "#2BD98B", "#E8C26A", "#2A2E38", "#C34CFF", "#FFF1E0",
        ]
        for (index, entry) in CrystalQuarryPalette.all.enumerated() {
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
        let level: CrystalQuarryLevel = opening.play.level
        #expect(opening.levelNumber == 1 && opening.play.stage == .playing && opening.play.actionsSpent == 0)
        #expect(opening.play.selected == level.planes[0] && opening.liftFraction(time: 5, reduceMotion: false) == 0)
        // Select and rotate spend nothing.
        var core: Core = Self.accepted(opening, "plane.select", [1])
        #expect(core.play.selected == level.planes[1] && core.play.actionsSpent == 0)
        core = Self.accepted(core, "plane.select", [0])
        #expect(core.play.selected == level.planes[0])
        core = Self.accepted(core, "plane.rotate")
        #expect(core.play.selected.direction != level.planes[0].direction && core.play.actionsSpent == 0)
        core = Self.accepted(core, "plane.select", [0])
        // Split and lift spend one action each; unsplit and unlift spend nothing and refund nothing.
        let plan: [CrystalQuarryAction] = Core.certifiedActions(1)
        #expect(plan == [.split(Cell(column: 2, row: 0)), .lift(Cell(column: 2, row: 0))])
        core = Self.accepted(core, "cell.split", [2, 0])
        #expect(core.play.plan.splits.count == 1 && core.play.actionsSpent == 1)
        core = Self.accepted(core, "plan.unsplit")
        #expect(core.play.plan.splits.isEmpty && core.play.actionsSpent == 1)
        core = Self.accepted(core, "cell.split", [2, 0])
        core = Self.accepted(core, "cell.lift", [2, 0])
        #expect(core.play.plan.lifts.count == 1 && core.play.actionsSpent == 3)
        core = Self.accepted(core, "cell.unlift", [2, 0])
        #expect(core.play.plan.lifts.isEmpty && core.play.actionsSpent == 3)
        core = Self.accepted(core, "play.undo")
        #expect(core.play.plan.lifts.count == 1)
        core = Self.accepted(core, "play.redo")
        #expect(core.play.plan.lifts.isEmpty)
        // The commit wins with level 1's witness plan.
        var winning: Core = opening
        for action in plan { winning = Self.accepted(winning, action) }
        #expect(winning.play.report.wins && winning.outcome == nil)
        let won: Core = Self.accepted(winning, "quarry.commit")
        #expect(won.play.stage == .won && won.outcome?.code == Core.wonCode)
        // The next level (opened by the campaign win), a fresh play; since feature 535 no wrap from 100 to 1.
        let next: Core = Self.accepted(won, "level.next")
        #expect(next.levelNumber == 2 && next.play.actionsSpent == 0 && next.play.stage == .playing)
        #expect(next.outcome == nil && next.play.plan.splits.isEmpty && next.play.plan.lifts.isEmpty)
        #expect(try Self.code(try Self.core(100), "level.next") == "action.rule.r02-g24.locked")
        // A reset returns to the opening.
        var reset: Core = next
        reset.reset()
        let resetDigest: String = try digest(of: reset)
        let openingDigest: String = try digest(of: opening)
        #expect(reset == opening && resetDigest == openingDigest)
    }

    @Test func everyControlIsRefusedAsStated() throws {
        let opening: Core = try Self.core(1)
        let level: CrystalQuarryLevel = opening.play.level
        let outOfRange: String = "action.out-of-range"
        let wrongCount: String = "action.wrong-value-count"
        let notWhole: String = "action.rule.r02-g24.not-whole"
        let plane: String = "action.rule.r02-g24.plane"
        let kernel: String = "action.rule.r02-g24.action"
        let stage: String = "action.rule.r02-g24.stage"
        let budget: String = "action.rule.r02-g24.budget"
        // Outside the declared ranges, non-finite values and wrong counts: refused before the kernel.
        let ranged: [(String, [Double])] = [
            ("cell.split", [12, 0]), ("cell.split", [-1, 0]), ("cell.lift", [0, 10]), ("cell.unlift", [0, -1]),
            ("cell.lift", [12, 10]), ("plane.select", [16]), ("plane.select", [-1]),
        ]
        for (control, values) in ranged {
            #expect(try Self.code(opening, control, values) == outOfRange, "\(control) \(values)")
        }
        #expect(try Self.code(opening, "plane.select", [Double.nan]) != "accepted")
        #expect(try Self.code(opening, "cell.split", [Double.infinity, 0]) != "accepted")
        let counted: [(String, [Double])] = [
            ("cell.split", []), ("cell.split", [1]), ("cell.lift", [1, 1, 1]), ("cell.unlift", [1]),
            ("plane.select", []), ("plane.select", [1, 1]), ("plane.rotate", [1]), ("plan.unsplit", [1]),
            ("quarry.commit", [1]), ("play.undo", [1]), ("play.redo", [1]), ("level.next", [1]),
        ]
        for (control, values) in counted {
            #expect(try Self.code(opening, control, values) == wrongCount, "\(control) \(values)")
        }
        // Fractions: the adapter's own code.
        let fractions: [(String, [Double])] = [
            ("cell.split", [0.5, 0]), ("cell.lift", [1, 1.5]), ("cell.unlift", [2.5, 2]), ("plane.select", [0.5]),
        ]
        for (control, values) in fractions {
            #expect(try Self.code(opening, control, values) == notWhole, "\(control) \(values)")
        }
        // A plane index the level lacks: the adapter's code, the kernel untouched.
        #expect(level.planes.count == 3)
        #expect(try Self.code(opening, "plane.select", [3]) == plane)
        #expect(try Self.code(opening, "plane.select", [15]) == plane)
        // The kernel's own refusals.
        let off: Cell = try #require(Core.offLattice(level))
        let bedrock: Cell = try #require(Core.bedrockCell(level))
        let node: Cell = level.nodes[0].cell
        #expect(try Self.code(opening, "plane.select", [0]) == kernel, "the selected plane again")
        #expect(try Self.code(opening, "plan.unsplit") == kernel)
        #expect(try Self.code(opening, "cell.unlift", Self.values(node)) == kernel)
        #expect(try Self.code(opening, "cell.split", Self.values(off)) == kernel)
        #expect(try Self.code(opening, "cell.lift", Self.values(off)) == kernel)
        #expect(try Self.code(opening, "cell.unlift", Self.values(off)) == kernel)
        #expect(try Self.code(opening, "cell.split", Self.values(bedrock)) == kernel)
        #expect(try Self.code(opening, "cell.lift", Self.values(bedrock)) == kernel)
        #expect(try Self.code(opening, "play.undo") == kernel)
        #expect(try Self.code(opening, "play.redo") == kernel)
        let split: Core = Self.accepted(opening, "cell.split", [2, 0])
        #expect(try Self.code(split, "cell.split", [2, 0]) == kernel, "a repeated split")
        let lifted: Core = Self.accepted(opening, "cell.lift", Self.values(node))
        #expect(try Self.code(lifted, "cell.lift", Self.values(node)) == kernel, "a repeated lift")
        #expect(try Self.code(lifted, "cell.split", Self.values(node)) == kernel, "a split of a lifted piece")
        // The budget: level 1's whole budget spent lifting and unlifting, then refused; the commit is still allowed.
        var spent: Core = opening
        for _ in 0..<level.budget {
            spent = Self.accepted(spent, "cell.lift", Self.values(node))
            spent = Self.accepted(spent, "cell.unlift", Self.values(node))
        }
        #expect(spent.play.actionsLeft == 0)
        #expect(try Self.code(spent, "cell.lift", Self.values(node)) == budget)
        #expect(try Self.code(spent, "cell.split", [2, 0]) == budget)
        #expect(try Self.code(spent, "quarry.commit") == "accepted")
        // A won play is final: planning actions, the commit, undo and redo are refused by stage.
        let won: Core = Self.accepted(try Self.planned(), "quarry.commit")
        #expect(won.play.stage == .won)
        let finals: [(String, [Double])] = [
            ("plane.select", [1]), ("plane.rotate", []), ("cell.split", [2, 0]), ("plan.unsplit", []),
            ("cell.lift", Self.values(node)), ("cell.unlift", [2, 0]), ("quarry.commit", []), ("play.undo", []),
            ("play.redo", []),
        ]
        for (control, values) in finals {
            #expect(try Self.code(won, control, values) == stage, "\(control) \(values)")
        }
        #expect(try Self.code(won, "plane.select", [3]) == plane)
        // A failed play: the start plan fails buried; undo returns to playing.
        let failed: Core = Self.accepted(opening, "quarry.commit")
        #expect(failed.play.stage == .failed && failed.outcome?.code == Core.failedCode)
        #expect(failed.play.failure?.code == "buried")
        #expect(try Self.code(failed, "cell.lift", Self.values(node)) == stage)
        let retried: Core = Self.accepted(failed, "play.undo")
        let retriedDigest: String = try digest(of: retried)
        let openingDigest: String = try digest(of: opening)
        #expect(retried.play.stage == .playing && retriedDigest == openingDigest)
    }

    /// Checks every value `snapshot` derives against `report` and `level` directly.
    static func checkDerived(_ snapshot: CrystalQuarrySceneSnapshot, _ report: CrystalQuarryReport,
                             _ level: CrystalQuarryLevel, _ label: String) {
        var counts: [Int] = [Int](repeating: 0, count: level.seeds.count)
        var fractures: Int = 0
        var boundaries: Int = 0
        for row in 0..<level.height {
            for column in 0..<level.width {
                let cell: Cell = Cell(column: column, row: row)
                let piece: Cell = report.pieces[row][column]
                counts[report.chunks[row][column]] += 1
                #expect(snapshot.pieceOf(cell) == piece, "\(label) piece \(cell.words)")
                #expect(snapshot.isLifted(piece) == report.lifted.contains(piece), "\(label) lifted")
                #expect(snapshot.isSupported(piece) == report.supported.contains(piece), "\(label) supported")
                let neighbours: [Cell] = [Cell(column: column + 1, row: row), Cell(column: column, row: row + 1)]
                for other in neighbours where level.contains(other) {
                    let sameChunk: Bool = report.chunks[row][column] == report.chunks[other.row][other.column]
                    if !sameChunk { boundaries += 1 }
                    if sameChunk && piece != report.pieces[other.row][other.column] { fractures += 1 }
                }
            }
        }
        #expect(snapshot.fractureEdges.count == fractures && snapshot.chunkEdges.count == boundaries, "\(label)")
        for edge in snapshot.fractureEdges {
            let manhattan: Int = abs(edge.a.column - edge.b.column) + abs(edge.a.row - edge.b.row)
            #expect(edge.a < edge.b && manhattan == 1, "\(label) fracture edge")
            #expect(report.chunks[edge.a.row][edge.a.column] == report.chunks[edge.b.row][edge.b.column])
            #expect(report.pieces[edge.a.row][edge.a.column] != report.pieces[edge.b.row][edge.b.column])
        }
        for edge in snapshot.chunkEdges {
            #expect(edge.a < edge.b, "\(label) chunk edge")
            #expect(report.chunks[edge.a.row][edge.a.column] != report.chunks[edge.b.row][edge.b.column])
        }
        var largest: Int = 0
        for index in counts.indices where counts[index] > counts[largest] { largest = index }
        #expect(snapshot.largestChunk == largest, "\(label) largest chunk")
        for index in level.nodes.indices {
            #expect(snapshot.isExposed(node: index) == report.exposedNodes.contains(index), "\(label) node")
        }
        for index in level.seams.indices {
            #expect(snapshot.isExposed(seam: index) == report.exposedSeams.contains(index), "\(label) seam")
        }
    }

    @Test func theDigestIgnoresTierTimeAndLiftFractionAcross200SeededSnapshots() throws {
        var random: SeededRandom = SeededRandom(seed: Self.seed)
        let numbers: [Int] = [1, 21, 41, 61, 81]
        var openings: [Core] = []
        for number in numbers { openings.append(try Self.core(number)) }
        var digests: Set<String> = []
        for sample in 0..<200 {
            var core: Core = openings[sample % openings.count]
            let moves: Int = random.int(0...4)
            for _ in 0..<moves {
                let legal: [CrystalQuarryMove] = Core.legalMoves(core.play)
                guard !legal.isEmpty else { break }
                let move: CrystalQuarryMove = legal[random.int(0...(legal.count - 1))]
                for action in Core.actions(of: move, from: core.play) { core = Self.accepted(core, action) }
            }
            if random.int(0...4) == 0 { core = Self.accepted(core, "quarry.commit") }
            let base: String = try digest(of: core)
            digests.insert(base)
            let report: CrystalQuarryReport = core.play.report
            let level: CrystalQuarryLevel = core.play.level
            let committed: Bool = core.play.stage == .won || core.play.stage == .failed
            var varied: Core = core
            for _ in 0..<3 {
                varied.setQualityTier(random.int(-1...3))
                varied.update(step: random.int(0...1_000))
                let time: Double = random.double() * 600
                let reduceMotion: Bool = random.int(0...3) == 0
                if random.int(0...1) == 0 { varied.noteShown(time: time) }
                let later: Double = time + random.double()
                let snapshot: CrystalQuarrySceneSnapshot = varied.snapshot(time: later, reduceMotion: reduceMotion)
                #expect(try digest(of: varied) == base, "sample \(sample)")
                #expect(varied == core && varied.renderTier == CrystalQuarryTier.of(varied.qualityTier))
                // The snapshot is the kernel's report; the lift fraction presentation.
                let fraction: Double = varied.liftFraction(time: later, reduceMotion: reduceMotion)
                #expect(snapshot.liftFraction == fraction && snapshot.time == later, "sample \(sample)")
                #expect(fraction >= 0 && fraction <= 1 && (committed || fraction == 0), "sample \(sample)")
                #expect(!committed || !reduceMotion || fraction == 1, "sample \(sample)")
                #expect(snapshot.report == report && snapshot.level == level && snapshot.stage == core.play.stage)
                #expect(snapshot.plan == core.play.plan && snapshot.selected == core.play.selected)
                #expect(snapshot.actionsLeft == core.play.actionsLeft && snapshot.budget == level.budget)
                #expect(snapshot.levelNumber == core.levelNumber && snapshot.isCommitted == committed)
                #expect(snapshot.failure == (core.play.failure ?? report.failure))
                #expect(snapshot.fitScale == min(1.9 / Double(level.width), 1.5 / Double(level.height)))
                Self.checkDerived(snapshot, report, level, "sample \(sample)")
            }
        }
        #expect(digests.count > 20, "the samples cover many states: \(digests.count)")
    }

    @Test func theLiftFractionRisesAfterACommitAndFallsBack() throws {
        let planned: Core = try Self.planned()
        #expect(planned.liftFraction(time: 3, reduceMotion: true) == 0, "0 while playing")
        var won: Core = Self.accepted(planned, "quarry.commit")
        let wonDigest: String = try digest(of: won)
        // The first snapshot after the commit has f = 0; noteShown starts the rise.
        #expect(won.committedAt == nil && won.snapshot(time: 3, reduceMotion: false).liftFraction == 0)
        won.noteShown(time: 3)
        #expect(won.committedAt == 3)
        #expect(won.liftFraction(time: 2, reduceMotion: false) == 0)
        #expect(won.liftFraction(time: 3, reduceMotion: false) == 0)
        #expect(won.liftFraction(time: 3.25, reduceMotion: false) == 0.5)
        let early: Double = won.liftFraction(time: 3.1, reduceMotion: false)
        #expect(early > 0 && early < 0.5)
        #expect(won.liftFraction(time: 3.5, reduceMotion: false) == 1)
        #expect(won.liftFraction(time: 90, reduceMotion: false) == 1)
        #expect(won.liftFraction(time: 3.1, reduceMotion: true) == 1, "Reduce Motion stands the pieces risen")
        won.noteShown(time: 9)
        #expect(won.committedAt == 3, "only the first snapshot after the commit counts")
        #expect(try digest(of: won) == wonDigest)
        let settled: CrystalQuarrySceneSnapshot = won.snapshotForRendering
        #expect(settled.liftFraction == 1 && settled.time == 0 && settled.isWon && settled.isCommitted)
        // level.next and reset: down again.
        let next: Core = Self.accepted(won, "level.next")
        #expect(next.committedAt == nil && next.liftFraction(time: 90, reduceMotion: true) == 0)
        var reset: Core = won
        reset.reset()
        #expect(reset.committedAt == nil && reset.liftFraction(time: 90, reduceMotion: true) == 0)
        #expect(reset.snapshotForRendering.liftFraction == 0)
        // A failed commit rises as well; undo brings the pieces down, a redone commit rises again.
        var failed: Core = Self.accepted(try Self.core(1), "quarry.commit")
        failed.noteShown(time: 1)
        #expect(failed.liftFraction(time: 1.5, reduceMotion: false) == 1)
        var undone: Core = Self.accepted(failed, "play.undo")
        #expect(undone.committedAt == nil && undone.liftFraction(time: 9, reduceMotion: true) == 0)
        undone.noteShown(time: 2)
        #expect(undone.committedAt == nil, "noteShown changes nothing while playing")
        var redone: Core = Self.accepted(undone, "play.redo")
        #expect(redone.play.stage == .failed && redone.committedAt == nil)
        #expect(redone.liftFraction(time: 9, reduceMotion: false) == 0)
        redone.noteShown(time: 9)
        #expect(redone.liftFraction(time: 9.5, reduceMotion: false) == 1)
        // A restore: a committed play stands risen, a playing trace lies down.
        let back: Core = try Core.restore(payload: try won.snapshotPayload(), seed: 0)
        #expect(back.liftSettled && back.committedAt == nil && back.liftFraction(time: 0, reduceMotion: false) == 1)
        var backFailed: Core = try Core.restore(payload: try failed.snapshotPayload(), seed: 0)
        #expect(backFailed.liftFraction(time: 0, reduceMotion: false) == 1)
        backFailed.noteShown(time: 4)
        #expect(backFailed.committedAt == nil, "a settled lift needs no rise")
        let backUndone: Core = Self.accepted(backFailed, "play.undo")
        #expect(!backUndone.liftSettled && backUndone.liftFraction(time: 0, reduceMotion: true) == 0)
        let playing: Core = try Core.restore(payload: try planned.snapshotPayload(), seed: 0)
        #expect(!playing.liftSettled && playing.liftFraction(time: 0, reduceMotion: true) == 0)
    }

    @Test func theSnapshotClampsItsLiftFractionAndTime() throws {
        let play: CrystalQuarryPlay = try Self.core(1).play
        let high: CrystalQuarrySceneSnapshot = CrystalQuarrySceneSnapshot(play: play, liftFraction: 2, levelNumber: 1,
                                                                          time: -.infinity)
        let low: CrystalQuarrySceneSnapshot = CrystalQuarrySceneSnapshot(play: play, liftFraction: -1, levelNumber: 1,
                                                                         time: .nan)
        let broken: CrystalQuarrySceneSnapshot = CrystalQuarrySceneSnapshot(play: play, liftFraction: .nan,
                                                                            levelNumber: 1, time: -2)
        #expect(high.liftFraction == 1 && high.time == 0)
        #expect(low.liftFraction == 0 && low.time == 0 && broken.liftFraction == 0 && broken.time == 0)
        #expect(!low.isWon && !low.isCommitted && low.failure == play.report.failure)
        #expect(CrystalQuarrySceneSnapshot.fitScale(width: 12, height: 10) == 0.15)
        #expect(CrystalQuarrySceneSnapshot.fitScale(width: 4, height: 4) == 0.375)
        #expect(CrystalQuarrySceneSnapshot.fitScale(width: 0, height: 0) == 1.5)
        #expect(CrystalQuarrySceneSnapshot.slabWidth == 1.9 && CrystalQuarrySceneSnapshot.slabHeight == 1.5)
        let outside: Cell = Cell(column: -1, row: 0)
        #expect(high.pieceOf(outside) == outside && !high.isExposed(node: 99) && !high.isExposed(seam: -1))
        let edge: CrystalQuarryEdge = CrystalQuarryEdge(Cell(column: 1, row: 0), Cell(column: 0, row: 0))
        #expect(edge.a == Cell(column: 0, row: 0) && edge.isVertical)
        #expect(edge == CrystalQuarryEdge(a: Cell(column: 0, row: 0), b: Cell(column: 1, row: 0)))
    }

    /// The fields of a schema-2 payload after its level number: campaign mode, level 1 open, no records (feature 535).
    static let restOfPayload: String = ",\"mode\":{\"mode\":\"campaign\"},"
        + "\"progress\":{\"frontier\":1,\"solved\":[]},\"records\":[]}"

    @Test func theSnapshotRoundTripsAndDamagedPayloadsAreRefused() throws {
        let opening: Core = try Self.core(1)
        var core: Core = Self.accepted(opening, "cell.split", [2, 0])
        core = Self.accepted(core, "cell.lift", [2, 0])
        core = Self.accepted(core, "play.undo")
        core = Self.accepted(core, "plane.select", [1])
        let payload: Data = try core.snapshotPayload()
        let object: [String: Any] = try #require(try JSONSerialization.jsonObject(with: payload) as? [String: Any])
        #expect(Set(object.keys) == ["level", "mode", "progress", "records", "tutorial"])
        let restored: Core = try Core.restore(payload: payload, seed: Self.seed)
        let restoredDigest: String = try digest(of: restored)
        let savedDigest: String = try digest(of: core)
        #expect(restored == core && restoredDigest == savedDigest && restored.play.selected == core.play.selected)
        #expect(restored.openingNumber == Core.levelNumber(forSeed: Self.seed) && restored.openingNumber == 34)
        var reset: Core = try Core.restore(payload: payload, seed: Self.neighbourSeed)
        #expect(reset.openingNumber == 39)
        reset.reset()
        #expect(reset.levelNumber == Core.levelNumber(forSeed: Self.neighbourSeed) && reset.play.actionsSpent == 0)
        // Damaged payloads change nothing and are refused with their reason.
        #expect(throws: CrystalQuarryRestoreRefusal.damaged) {
            _ = try Core.restore(payload: Data("{\"level\":1}".utf8), seed: 0)
        }
        #expect(throws: CrystalQuarryRestoreRefusal.damaged) {
            _ = try Core.restore(payload: Data("not json".utf8), seed: 0)
        }
        #expect(throws: CrystalQuarryRestoreRefusal.levelNumber(0)) {
            _ = try Core.restore(payload: Data(("{\"level\":0" + Self.restOfPayload).utf8), seed: 0)
        }
        #expect(throws: CrystalQuarryRestoreRefusal.levelNumber(101)) {
            _ = try Core.restore(payload: Data(("{\"level\":101" + Self.restOfPayload).utf8), seed: 0)
        }
        var moved: [String: Any] = object
        moved["level"] = 2
        let otherLevel: Data = try JSONSerialization.data(withJSONObject: moved, options: [.sortedKeys])
        #expect(throws: CrystalQuarryRestoreRefusal.kernel(.malformed("seed 0"))) {
            _ = try Core.restore(payload: otherLevel, seed: 0)
        }
        // A won play restores won, a failed play failed.
        let won: Core = Self.accepted(try Self.planned(), "quarry.commit")
        let back: Core = try Core.restore(payload: try won.snapshotPayload(), seed: 0)
        #expect(back == won && back.outcome?.code == Core.wonCode)
        let failed: Core = Self.accepted(opening, "quarry.commit")
        let backFailed: Core = try Core.restore(payload: try failed.snapshotPayload(), seed: 0)
        #expect(backFailed == failed && backFailed.outcome?.code == Core.failedCode)
    }

    @Test func level1IsWonThroughTheControlsByItsWitnessPlan() async throws {
        var engine: ExperienceEngine<Core> = ExperienceEngine<Core>(id: coreID)
        try await engine.prepare(seed: 0)
        try engine.activate()
        let level: CrystalQuarryLevel = try Core.level(number: 1)
        for action in Core.certifiedActions(1) + [.commit] {
            let scripted: ScriptedAction = Core.scripted(action, in: level)
            #expect(engine.handle(control: scripted.control, values: scripted.values).isAccepted)
        }
        let core: Core = try #require(engine.core)
        #expect(core.levelNumber == 1 && core.play.stage == .won && core.outcome?.code == Core.wonCode)
        let snapshot: CrystalQuarrySceneSnapshot = core.snapshotForRendering
        #expect(snapshot.isWon && snapshot.time == 0 && snapshot.liftFraction == 1 && snapshot.failure == nil)
        #expect(!snapshot.report.lifted.isEmpty && !snapshot.fractureEdges.isEmpty)
        for (index, node) in level.nodes.enumerated() where node.kind == .target {
            #expect(snapshot.isExposed(node: index), "target \(index)")
        }
    }

    @Test(arguments: 0..<20) func theCertifiedCandidateTableIsWhatTheGeneratorSkips(group: Int) throws {
        #expect(Core.certifiedCandidates.count == 100)
        for number in (5 * group + 1)...(5 * group + 5) {
            let previous: CrystalQuarryLevel? = number > 1 ? try Core.level(number: number - 1) : nil
            let entry: CrystalQuarryManifestEntry = CrystalQuarryManifest.entries[number - 1]
            let generated: CrystalQuarryGeneratedLevel = try CrystalQuarryGenerator.generate(entry,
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
        var levels: [CrystalQuarryLevel] = []
        for number in numbers { levels.append(try Core.level(number: number)) }
        #expect(CrystalQuarryCatalog.digest(levels) == pinnedCatalogDigest)
        #expect(Core.levelNumber(forSeed: 0) == 1 && Core.levelNumber(forSeed: 2_533) == 34)
        #expect(throws: CrystalQuarryError.level("number")) { _ = try Core.level(number: 0) }
        #expect(throws: CrystalQuarryError.level("number")) { _ = try Core.level(number: 101) }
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
        #expect(rowIDs[0] == "R2-G24-QA-001" && rowIDs[79] == "R2-G24-QA-080")
        #expect(Set(rowIDs).count == 80 && Set(titles).count == 80)
        // The archived titles of rows 1, 22 and 80 (round2.md section 6.24.19).
        #expect(titles[0] == "Truth and state transitions: fresh install and zero-history start")
        #expect(titles[21] == "Numeric and geometry edge: mid-level save/resume")
        #expect(titles[79] == "Integration, privacy and devices: resume after an app process kill")
        var names: [String] = []
        for spec in manifest.scenarios { names.append(spec.name) }
        #expect(names == ScenarioManifest.standardNames + ["full-playthrough", "hero"] + acceptanceNames
            + ["fixture-level-1-solved", "fixture-commit-fails", "fixture-undo-redo"])
        #expect(manifest.kind == .game && manifest.round == 2 && manifest.experience == coreID)
        // The archived rows 1 … 10 name these levels (round2.md: 080, 087, … 036, 043).
        let named: [Int] = [80, 87, 94, 1, 8, 15, 22, 29, 36, 43]
        #expect(Array(Core.acceptanceLevels.prefix(10)) == named)
        #expect(Set(Core.acceptanceLevels).count == 80)
        // Every row's level has a split command and a certified lift (research R16; lifts-only plans use the first
        // legal split).
        for row in 1...80 {
            let number: Int = Core.acceptanceLevel(row)
            #expect(!Core.splitCommand(number).isEmpty && !Core.liftCommand(number).isEmpty, "row \(row)")
        }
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
        #expect(!Core.heroEntries.isEmpty && Core.rejectionEntries.count >= 30 && Core.inputActions.count >= 2)
        // The hero: level 1 won by its certified plan, every target exposed, drawn settled at f = 1.
        let hero: Core? = Core.played(seed: Core.manifestSeed, entries: Core.heroEntries)
        let heroSnapshot: CrystalQuarrySceneSnapshot? = hero?.snapshotForRendering
        #expect(hero?.play.stage == .won && heroSnapshot?.liftFraction == 1)
        if let heroSnapshot {
            for (index, node) in heroSnapshot.level.nodes.enumerated() where node.kind == .target {
                #expect(heroSnapshot.isExposed(node: index), "hero target \(index)")
            }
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
        // Won: completion, full-playthrough, hero, the solved fixture and the 16 commit-path rows; failed: the failing
        // fixture.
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
            let spec: ScenarioSpec = try #require(builtManifest.scenarios.first { $0.name == name })
            #expect(spec.seed == UInt64(number - 1), "\(name)")
            var results: [String] = []
            for entry in spec.entries where entry.action != nil { results.append(entry.result ?? "accepted") }
            let core: Core = try #require(Core.played(seed: spec.seed, entries: spec.entries), "\(name)")
            let level: CrystalQuarryLevel = core.play.level
            let accepted: Int = Self.count(Core.acceptedCode, in: results)
            #expect(accepted == results.count - 1 && core.levelNumber == number, "\(name): \(results)")
            switch Core.acceptanceCommand(row) {
            case 0:
                #expect(core.play.stage == .won && results.last == Core.stageCode, "\(name)")
            case 1:
                #expect(results == ["accepted", Core.outOfRangeCode], "\(name)")
                #expect(core.play.selected == level.planes[1] && core.play.actionsSpent == 0, "\(name)")
            case 2:
                #expect(results == ["accepted", Core.kernelActionCode], "\(name)")
                if Core.hasSeveralDirections(level) {
                    #expect(core.play.selected.direction != level.planes[0].direction, "\(name)")
                } else {
                    #expect(core.play.selected == level.planes[1], "\(name)")
                }
            case 3:
                #expect(results.last == Core.kernelActionCode && core.play.stage == .playing, "\(name)")
                #expect(core.play.plan.splits.count == 1, "\(name)")
            default:
                #expect(results.last == Core.kernelActionCode && core.play.stage == .playing, "\(name)")
                #expect(core.play.plan.lifts.count == 1, "\(name)")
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
