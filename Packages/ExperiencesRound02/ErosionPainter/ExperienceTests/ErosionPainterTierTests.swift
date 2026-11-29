// ErosionPainterTierTests - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-002, 003, 004, 007; clarifications Q1,
// Q3). The three quality tiers change only the top tessellation and rims or walls, the dashes per streak, the rain
// streaks, the weather particles and the glow shells, never positions or colours: the camera depends on neither the
// snapshot, the tier nor the time; every reference point (the grid centre, the highest top, every outlet, ridge, basin
// cell and cloud, the largest streak, the ledger margin, the first actions bar; never a rain streak or a weather
// particle) projects to the same pixel at every tier; the painter's order takes no tier; the weather has the tier's
// particles; richer tiers build more board and glow vertices (no glow at level-2); the palette colours drawn (the
// fallback colours of the board mesh, the strata of the rims, walls and skirt and the rain and weather decoration
// aside) are the same at every tier; and the time moves no vertex. Through the one app's session host every tier's
// off-screen still passes the same reference at the same pixels; the presenter's tier log records the first frame and
// each change with its reason; the presenter's quality levels are the Core's three tiers; drawing at every tier and
// several frame times, and showing an epoch, leave the state digest and the snapshot payload unchanged (renderer
// purity); the shown epoch draws that epoch's heights and water (epoch 0: the start heights, no streak and no pool), an
// epoch above the epochs run and a fractional epoch are refused, and showing the epochs run again draws the same
// snapshot. Short runs.
#if os(iOS)
@testable import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// The quality tier tests of Erosion Painter.
@MainActor
@Suite(.serialized) struct ErosionPainterTierTests {
    /// The three tiers are level-0 ... level-2 with sub-quads, dashes, rain streaks, particles, glow shells and rims as
    /// clarification Q3 lists them; the glow gain falls with the tier and is 0 at level-2.
    @Test func theTiersAreTheCatalogLevels() {
        var names: [String] = []
        var subdivisions: [Int] = []
        var dashes: [Int] = []
        var rain: [Int] = []
        var particles: [Int] = []
        var shells: [Int] = []
        var bevelled: [Bool] = []
        var gains: [Double] = []
        for tier in ErosionPainterTier.all {
            names.append(tier.name)
            subdivisions.append(tier.subdivisions)
            dashes.append(tier.dashFactor)
            rain.append(tier.rainStreaks)
            particles.append(tier.particles)
            shells.append(tier.glowShells)
            bevelled.append(tier.bevelled)
            gains.append(ErosionPainterBoardScene.glowGain(for: tier))
        }
        #expect(names == ["level-0", "level-1", "level-2"])
        #expect(subdivisions == [4, 2, 1])
        #expect(dashes == [3, 1, 0])
        #expect(rain == [6, 4, 2])
        #expect(particles == [64, 32, 0])
        #expect(shells == [2, 1, 0])
        #expect(bevelled == [true, true, false])
        #expect(gains[0] > gains[1] && gains[1] > gains[2] && gains[2] == 0, "\(gains)")
        #expect(ErosionPainterExperienceCore.qualityTiers == 3)
        #expect(ErosionPainterTier.of(-1) == ErosionPainterTier.all[0])
        #expect(ErosionPainterTier.of(7) == ErosionPainterTier.all[2])
        var calls: [Int] = []
        for tier in ErosionPainterTier.all { calls.append(ErosionPainterSceneGeometry.drawCalls(tier)) }
        #expect(calls == [2, 2, 1])
    }

    /// The presenter's quality levels are the Core's tiers, by count and by name.
    @Test func thePresentersQualityLevelsAreTheCoresTiers() {
        let shell: ExperienceShell<ErosionPainterPresenter> = ErosionPainterExperience.make(id: ErosionPainterTest.id)
        #expect(shell.qualityProfile.count == ErosionPainterExperienceCore.qualityTiers)
        var names: [String] = []
        for level in shell.qualityProfile.levels { names.append(level.name) }
        var tierNames: [String] = []
        for tier in ErosionPainterTier.all { tierNames.append(tier.name) }
        #expect(names == tierNames)
        #expect(shell.presenter.qualityLevels == tierNames)
        #expect(shell.presenter.qualityLevels.count == ErosionPainterExperienceCore.qualityTiers)
        var coreNames: [String] = []
        for level in ErosionPainterExperienceCore.qualityProfile.levels { coreNames.append(level.name) }
        #expect(names == coreNames)
    }

    /// CPU: at the opening of levels 1 and 61 and with their certified plan made, every reference point projects;
    /// the weather follows the tier; the board and glow meshes shrink with the tier (no glow at level-2); the colours
    /// drawn are the same at every tier; the time moves nothing.
    @Test func everyTierSharesTheSamePositions() throws {
        let numbers: [Int] = [1, 61]
        for number in numbers {
            let plan: [ErosionPainterAction] = try ErosionPainterTest.certifiedPlan(number)
            let states: [ErosionPainterExperienceCore] = [
                try ErosionPainterTest.coreAfter(number, []),
                try ErosionPainterTest.coreAfter(number, plan),
            ]
            for (stateIndex, core) in states.enumerated() {
                checkPositions(core, "level \(number) state \(stateIndex)")
            }
        }
    }

    /// Through the host, every tier draws the same snapshot at the same reference pixels and passes the frame checks.
    @Test func everyTierDrawsTheSamePositions() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let plan: [ErosionPainterAction] = try ErosionPainterTest.certifiedPlan(61)
        let shell = try await ErosionPainterTest.open(session, seed: 60, setUp: plan)
        var snapshots: [ErosionPainterSceneSnapshot] = []
        var pixels: [[SIMD2<Double>?]] = []
        var measured: [Bool] = []
        for tier in 0..<3 {
            ErosionPainterTest.pin(session, shell, tier: tier)
            let rgba: [UInt8] = try ErosionPainterTest.still(session)
            let snapshot: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            snapshots.append(snapshot)
            let report: ErosionPainterCheckReport = ErosionPainterTest.checkFrame(rgba, snapshot: snapshot, tier: tier,
                                                                                  "level 61 tier \(tier)")
            measured.append(report.terrainChecked >= 1 && report.marginChecked)
            pixels.append(ErosionPainterTest.referencePixels(snapshot))
        }
        // The same snapshot feeds every tier (stills at the same frame time), so the reference is the same.
        #expect(snapshots[0] == snapshots[1] && snapshots[1] == snapshots[2])
        #expect(pixels[0] == pixels[1] && pixels[1] == pixels[2])
        #expect(measured == [true, true, true], "\(measured)")
        session.qualityPin = 0
    }

    /// The tier log records the first frame and every tier change, each with its reason.
    @Test func theTierLogRecordsTheFirstFrameAndEveryChange() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await ErosionPainterTest.open(session, seed: 20)
        let presenter: ErosionPainterPresenter = shell.presenter
        #expect(presenter.tierLog == [ErosionPainterTierChange(tier: 0, reason: "first frame")])
        let order: [Int] = [1, 2, 0]
        for tier in order {
            ErosionPainterTest.pin(session, shell, tier: tier)
            try ErosionPainterTest.draw(session, frames: 2)
            #expect(presenter.tierLog.last?.tier == tier)
        }
        var tiers: [Int] = []
        for change in presenter.tierLog {
            tiers.append(change.tier)
            #expect(!change.reason.isEmpty, "tier \(change.tier) has a reason")
        }
        #expect(tiers == [0, 1, 2, 0])
        for change in presenter.tierLog.dropFirst() {
            #expect(change.reason == "quality controller changed the tier")
        }
        // Drawing again at the same tier adds nothing.
        try ErosionPainterTest.draw(session, frames: 3)
        #expect(presenter.tierLog.count == 4)
    }

    /// Drawing at every tier and frame time, and showing an epoch, leave the digest and the snapshot payload unchanged
    /// (renderer purity); the shown epoch draws that epoch (epoch 0: the start heights, no water); an epoch above the
    /// epochs run and a fractional epoch are refused and change nothing; showing the epochs run again draws the same
    /// snapshot.
    @Test func drawingNeverChangesTheDigest() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let plan: [ErosionPainterAction] = try ErosionPainterTest.certifiedPlan(41)
        let shell = try await ErosionPainterTest.open(session, seed: 40, setUp: plan)
        let before: String = try ErosionPainterTest.digest(shell)
        let payload: Data = try ErosionPainterTest.core(shell).snapshotPayload()
        let times: [Double] = [0, 0.25, 1.3, 7.0, 70.0]
        for tier in 0..<3 {
            ErosionPainterTest.pin(session, shell, tier: tier)
            try ErosionPainterTest.draw(session, frames: 3)
            for time in times {
                _ = try ErosionPainterTest.still(session, width: 96, height: 64, time: time)
            }
            #expect(try ErosionPainterTest.digest(shell) == before, "tier \(tier): the digest moved")
            let now: Data = try ErosionPainterTest.core(shell).snapshotPayload()
            #expect(now == payload, "tier \(tier): the payload moved")
        }
        ErosionPainterTest.pin(session, shell, tier: 0)
        _ = try ErosionPainterTest.still(session, width: 96, height: 64)
        let full: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(full.time == 0 && full.shownEpoch == full.epochsRun, "the epochs run at time 0")
        #expect(full.epochsRun >= 2, "the certified plan runs more than one epoch")
        // Showing an earlier epoch is presentation only, and draws exactly that epoch's values.
        let epoch: Int = full.epochsRun / 2
        let shown: ActionResult = shell.handle(control: "erosion.show", values: [Double(epoch)])
        #expect(shown == .accepted, "\(shown.code)")
        let rgba: [UInt8] = try ErosionPainterTest.still(session)
        let drawn: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(drawn.shownEpoch == epoch, "the epoch is drawn")
        var reference: ErosionPainterExperienceCore = try ErosionPainterTest.coreAfter(41, plan)
        #expect(reference.apply(ErosionPainterTest.showAction(epoch)) == .accepted)
        #expect(drawn == reference.snapshot(time: 0), "the drawn snapshot is the CPU reference's")
        #expect(drawn.shownHeights == full.report.epochs[epoch].heights, "epoch \(epoch)'s heights")
        ErosionPainterTest.checkFrame(rgba, snapshot: drawn, tier: 0, "level 41 epoch \(epoch)")
        #expect(try ErosionPainterTest.digest(shell) == before, "showing leaves the digest")
        #expect(try ErosionPainterTest.core(shell).snapshotPayload() == payload, "showing leaves the payload")
        // Epoch 0: the start heights with no water drawn.
        #expect(shell.handle(control: "erosion.show", values: [0]) == .accepted)
        _ = try ErosionPainterTest.still(session, width: 96, height: 64)
        let start: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(start.shownEpoch == 0 && start.shownHeights == start.report.startHeights)
        var water: Int = 0
        for element in ErosionPainterSceneGeometry.paintOrder(start) where element.kind == .streak
            || element.kind == .pool {
            water += 1
        }
        #expect(water == 0, "epoch 0 draws no water: \(water)")
        #expect(try ErosionPainterTest.digest(shell) == before, "epoch 0 leaves the digest")
        // An epoch above the epochs run (inside the declared 0 ... 32) and a fractional epoch are refused.
        let refusals: [(value: Double, code: String)] = [
            (Double(full.epochsRun + 1), "action.rule." + ErosionPainterExperienceRule.epoch),
            (0.5, "action.rule." + ErosionPainterExperienceRule.notWhole),
        ]
        for refusal in refusals {
            let refused: ActionResult = shell.handle(control: "erosion.show", values: [refusal.value])
            #expect(refused.code == refusal.code, "erosion.show [\(refusal.value)]: \(refused.code)")
            #expect(try ErosionPainterTest.core(shell).shownEpoch == 0)
            #expect(try ErosionPainterTest.digest(shell) == before)
        }
        // Showing the epochs run again draws the same snapshot.
        #expect(shell.handle(control: "erosion.show", values: [Double(full.epochsRun)]) == .accepted)
        _ = try ErosionPainterTest.still(session, width: 96, height: 64)
        #expect(shell.presenter.lastSnapshot == full, "the epochs run are drawn again")
        session.qualityPin = 0
    }

    // MARK: Helpers

    /// The fallback colours of `part` as text keys, leaving out the vertices whose material is in `skip`.
    private func colourKeys(_ part: ErosionPainterColouredMesh, skip: Set<ErosionPainterMaterial>) -> Set<String> {
        var keys: Set<String> = []
        for (index, colour) in part.colours.enumerated() where index < part.mesh.uvs.count {
            let material: ErosionPainterMaterial = ErosionPainterMaterial.decode(part.mesh.uvs[index].x).material
            if !skip.contains(material) { keys.insert(key(colour)) }
        }
        return keys
    }

    /// A colour as a text key (three decimals per channel).
    private func key(_ c: Vec4) -> String {
        String(format: "%.3f %.3f %.3f", c.x, c.y, c.z)
    }

    /// The CPU checks of one state: the reference projects and holds no rain streak or weather particle; the weather
    /// has the tier's particles; the board and glow meshes shrink with the tier; no glow at level-2; the colours drawn
    /// are the same at every tier; the time moves nothing.
    private func checkPositions(_ core: ErosionPainterExperienceCore, _ what: String) {
        typealias G = ErosionPainterSceneGeometry
        let snapshot: ErosionPainterSceneSnapshot = core.snapshot(time: 0)
        #expect(snapshot.shownEpoch == snapshot.epochsRun, "\(what): the epochs run are shown")
        let reference: [SIMD2<Double>?] = ErosionPainterTest.referencePixels(snapshot)
        var missing: Int = 0
        for p in reference where p == nil { missing += 1 }
        #expect(reference.count == ErosionPainterTest.referenceCount(snapshot),
                "\(what): grid centre, highest top, outlets, ridges, basin, clouds, streak, ledger margin, first bar")
        #expect(missing == 0, "\(what): \(missing) reference points without a projection")
        var boardSizes: [Int] = []
        var glowSizes: [Int] = []
        var colourSets: [Set<String>] = []
        // The strata of the rims (bevelled) and walls (level-2) differ by construction; rain and weather decorate.
        let skip: Set<ErosionPainterMaterial> = [.wall, .skirt, .rain, .weather]
        for tier in ErosionPainterTier.all {
            let part: ErosionPainterColouredMesh = G.boardPart(snapshot, tier: tier)
            #expect(!part.mesh.indices.isEmpty, "\(what) \(tier.name): the terrain is drawn")
            boardSizes.append(part.mesh.positions.count)
            colourSets.append(colourKeys(part, skip: skip))
            let glow: Mesh = G.glow(snapshot, tier: tier)
            glowSizes.append(glow.positions.count)
            if tier.glowShells == 0 {
                #expect(glow.indices.isEmpty, "\(what) \(tier.name): no glow")
            }
            // The decoration that moves by time follows the tier; the reference points never include it.
            #expect(G.particles(tier).count == tier.particles, "\(what) \(tier.name): weather particles")
        }
        // Finer tops, more dashes, rain and weather on richer tiers; more glow shells.
        #expect(boardSizes[0] > boardSizes[1] && boardSizes[1] > boardSizes[2], "\(what): \(boardSizes)")
        #expect(glowSizes[0] > glowSizes[1] && glowSizes[1] > glowSizes[2], "\(what): \(glowSizes)")
        // The colours drawn (strata, rain and weather aside) are the same at every tier.
        #expect(colourSets[0] == colourSets[1] && colourSets[1] == colourSets[2], "\(what): the tier changes a colour")
        // The paint order is the same for every tier and time (it takes no tier), and the time moves no vertex.
        let later: ErosionPainterSceneSnapshot = core.snapshot(time: 7.5)
        #expect(ErosionPainterTest.referencePixels(later) == reference, "\(what): time moves nothing")
        #expect(G.paintOrder(later) == G.paintOrder(snapshot), "\(what): time changes no element")
        let best: ErosionPainterTier = ErosionPainterTier.all[0]
        #expect(G.board(later, tier: best).positions == G.board(snapshot, tier: best).positions,
                "\(what): the time moves no vertex")
        #expect(G.glow(later, tier: best).positions == G.glow(snapshot, tier: best).positions,
                "\(what): the time moves no glow vertex")
    }
}
#endif
