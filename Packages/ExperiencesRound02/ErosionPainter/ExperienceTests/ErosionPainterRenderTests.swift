// ErosionPainterRenderTests - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-001 ... 004, 006, 007, 010;
// SC-R02G2303-001, 002; clarifications Q1-Q5). Through the one app's session host, drawn off screen at the frame-check
// size of `ErosionPainterTest` (1,152 x 768) at frame time 0 and the shown epoch (the epochs run, shown at an opening
// and after every action): catalog levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60, 80) with their certified plan made
// (so the predicted run is the winning one), at each quality tier level-0, level-1 and level-2, match the Core's CPU
// reference (`ErosionPainterSceneGeometry.referencePoints` and `project`) of the presenter's last snapshot: at every
// point at least 6 px from every element drawn after it in the painter's order, the highest dry top shows the
// vermilion strata (red above blue by 0.08), every outlet notch is brighter than the backdrop there by 0.3, every cloud
// has luminance 0.45, the largest streak is turquoise (green and blue each above red by 0.08), every dry ridge crest
// differs from the terrain beside it by 0.1 and every basin centre by 0.05, the first actions bar (lit) has red above
// blue by 0.08, the ledger plate's left margin stands off the backdrop, and the median of each 9 x 9 lower-corner patch
// is within 0.06 of the gradient at its height; the reference pixels and the drawn snapshot are the same at every tier
// (the rain and the weather move by time and are never reference points). The openings (the starting arrangement; the
// predicted run fails) pass the same checks. The presenter declares no frame probe before it drew a snapshot and two
// dark lower corners after, which match the drawn still at every tier. A run that fails (found by a short search
// through the adapter, e.g. an immediate `erosion.run` on a level's opening) draws its failing element broken (the
// magenta `ErosionPainterPalette.broken`: the first mismatching canyon cell's outline and chevron, a depth failure's
// ghost frame, a worn ridge or a flood ring) where it was not broken before the run, moves nothing, is named in words,
// and undo draws the frame before it again; level 1 won by its certified plan and `erosion.run` carves the canyon (the
// glow of the canyon outlines at level-0, the brighter water and outlets of `u_won`) without moving any position and
// passes the same checks. Each test well under 10 s.
// Since feature 526 (R02-G23-06, T-R02G2306-005, FR-R02G2306-009) the won test draws one settling still (time 10)
// before its checked stills, since the presenter eases the won look, the glow and the glow shells by the frame clock.
#if os(iOS)
@testable import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// The frame checks of Erosion Painter's scene against the CPU reference.
@MainActor
@Suite(.serialized) struct ErosionPainterRenderTests {
    /// The catalog levels searched for a failing run, the checked ones first.
    static let failureLevels: [Int] = [1, 21, 41, 61, 81, 11, 31, 51, 71, 91]

    /// Every tier of the five levels with their certified plan made, at the epochs run, matches the CPU reference at
    /// the same reference pixels; every frame measures a terrain point, the ledger margin and the first actions bar
    /// (when lit).
    @Test func everyTierMatchesTheReferenceOnFiveLevels() async throws {
        var measured: [Int] = [0, 0, 0]
        for seed in ErosionPainterTest.seeds {
            let counts: [Int] = try await checkLevel(seed: seed, arranged: true)
            for tier in 0..<3 { measured[tier] += counts[tier] }
        }
        print("erosion-painter five levels: frames fully measured per tier \(measured)")
        for tier in 0..<3 {
            #expect(measured[tier] == ErosionPainterTest.seeds.count, "tier \(tier): \(measured[tier]) of 5")
        }
    }

    /// The five openings (the starting arrangement; the predicted run fails) pass the same checks at every tier.
    @Test func theOpeningsMatchTheReference() async throws {
        var measured: [Int] = [0, 0, 0]
        for seed in ErosionPainterTest.seeds {
            let counts: [Int] = try await checkLevel(seed: seed, arranged: false)
            for tier in 0..<3 { measured[tier] += counts[tier] }
        }
        print("erosion-painter five openings: frames fully measured per tier \(measured)")
        for tier in 0..<3 {
            #expect(measured[tier] == ErosionPainterTest.seeds.count, "tier \(tier): \(measured[tier]) of 5")
        }
    }

    /// No frame probe before a snapshot was drawn; after a frame, the two dark lower corners match the drawn still at
    /// every tier.
    @Test func theFrameProbesMatchTheDrawnFrame() async throws {
        let fresh: ExperienceShell<ErosionPainterPresenter> = ErosionPainterExperience.make(id: ErosionPainterTest.id)
        let opening: ErosionPainterExperienceCore = try ErosionPainterExperienceCore.opening(number: 41)
        #expect(fresh.presenter.probes(opening).isEmpty, "no probe before a frame")
        let session = ExperienceSession()
        defer { session.close() }
        let plan: [ErosionPainterAction] = try ErosionPainterTest.certifiedPlan(41)
        let shell = try await ErosionPainterTest.open(session, seed: 40, setUp: plan)
        for tier in 0..<3 {
            ErosionPainterTest.pin(session, shell, tier: tier)
            let still: [UInt8] = try ErosionPainterTest.still(session)
            // The still is top-down; FrameChecks reads rows bottom-up, as RenderHost.readPixels gives them.
            let rgba: [UInt8] = ErosionPainterTest.bottomUp(still, width: ErosionPainterTest.width,
                                                            height: ErosionPainterTest.height)
            let probes: [FrameProbe] = shell.presenter.probes(try ErosionPainterTest.core(shell))
            #expect(probes.count == 2, "tier \(tier): two dark corners")
            for probe in probes {
                let found: FrameColorClass? = FrameChecks.probe(probe, rgba: rgba, width: ErosionPainterTest.width,
                                                                height: ErosionPainterTest.height)
                let seen: String = found?.rawValue ?? "none"
                #expect(found?.rawValue == probe.expected, "tier \(tier) \(probe.name): \(seen)")
            }
        }
        session.qualityPin = 0
    }

    /// A run that fails draws its failing element in the broken colour where it was not broken before the run;
    /// nothing moves; the words name the failure; undo draws the frame before the run again.
    @Test func aFailedRunMarksTheFailingElementBroken() async throws {
        let found: ErosionPainterFailureCase = try #require(
            try ErosionPainterTest.failureCase(candidates: Self.failureLevels),
            "a catalog level with a failing run whose broken mark is clear")
        print("erosion-painter failure: level \(found.number), set-up \(found.setUp), \(found.code), points "
              + "\(found.points.count)")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await ErosionPainterTest.open(session, seed: UInt64(found.number - 1), setUp: found.setUp)
        // Level-2: nothing glows and no weather is drawn, so the broken mark is exactly its material colour.
        ErosionPainterTest.pin(session, shell, tier: 2)
        let digest: String = try ErosionPainterTest.digest(shell)
        let before: [UInt8] = try ErosionPainterTest.still(session)
        let beforeSnapshot: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(beforeSnapshot.stage == .playing, "no mark for the predicted failure while playing")
        #expect(shell.handle(control: "erosion.run") == .accepted)
        let failedDigest: String = try ErosionPainterTest.digest(shell)
        let core: ErosionPainterExperienceCore = try ErosionPainterTest.core(shell)
        #expect(core.play.stage == .failed, "\(core.play.stage)")
        let failure: ErosionPainterFailure = try #require(core.play.failure)
        #expect(failure.code == found.code)
        #expect(core.outcome?.code == ErosionPainterExperienceCore.failedCode)
        // The words name what the kernel's reason names.
        let named: String = try #require(ErosionPainterMirror.failureText(failure, level: core.play.level))
        let text: String = shell.presenter.describe(core)
        #expect(text.contains(named), "\(text)")
        #expect(shell.presenter.mirror.failureText == named)
        #expect(shell.presenter.mirror.status == "Failed: " + named)
        // The frame: the drawn snapshot is the CPU reference's, nothing moved, the broken mark is magenta.
        let rgba: [UInt8] = try ErosionPainterTest.still(session)
        let snapshot: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(snapshot.failure == failure)
        #expect(snapshot.stage == .failed)
        #expect(snapshot.arrangement == beforeSnapshot.arrangement, "a run edits and rains nothing")
        #expect(snapshot.actionsLeft == beforeSnapshot.actionsLeft, "the run spends nothing")
        #expect(snapshot.shownHeights == beforeSnapshot.shownHeights, "the run shows the predicted erosion")
        #expect(snapshot.shownEpoch == snapshot.epochsRun, "the run shows the epochs run")
        #expect(ErosionPainterTest.referencePixels(snapshot) == ErosionPainterTest.referencePixels(beforeSnapshot))
        let reference: ErosionPainterExperienceCore = try ErosionPainterTest.coreAfter(found.number,
                                                                                       found.setUp + [.run])
        #expect(snapshot == reference.snapshot(time: 0), "the drawn snapshot is the CPU reference's")
        ErosionPainterTest.checkFrame(rgba, snapshot: snapshot, tier: 2, "failed run")
        let points: [SIMD2<Double>] = ErosionPainterTest.brokenPoints(snapshot)
        #expect(points == found.points, "the broken mark's points are the search's")
        #expect(!points.isEmpty, "the broken mark is clear")
        var marked: Int = 0
        var unmarkedBefore: Int = 0
        for point in points {
            let magenta: Bool = ErosionPainterTest.anyPixel(rgba, near: point, radius: ErosionPainterTest.markRadius,
                                                            width: ErosionPainterTest.width,
                                                            height: ErosionPainterTest.height,
                                                            where: ErosionPainterTest.isBroken)
            if magenta { marked += 1 }
            let magentaBefore: Bool = ErosionPainterTest.anyPixel(before, near: point,
                                                                  radius: ErosionPainterTest.markRadius,
                                                                  width: ErosionPainterTest.width,
                                                                  height: ErosionPainterTest.height,
                                                                  where: ErosionPainterTest.isBroken)
            if !magentaBefore { unmarkedBefore += 1 }
        }
        print("erosion-painter failure \(found.code): broken points marked \(marked) of \(points.count), "
              + "unmarked before the run \(unmarkedBefore)")
        // Dashed marks and thin chevron arms: at least half of the mark's points show it.
        #expect(marked >= 1 && 2 * marked >= points.count, "\(found.code): \(marked) of \(points.count) marked")
        #expect(unmarkedBefore == points.count, "the mark appears only with the failed run")
        // Undo returns the failed run to the moment before the run.
        #expect(shell.handle(control: "play.undo") == .accepted)
        #expect(try ErosionPainterTest.digest(shell) == digest)
        #expect(failedDigest != digest, "the failed run has its own digest")
        let undone: [UInt8] = try ErosionPainterTest.still(session)
        #expect(undone == before, "undo draws the frame before the run")
        session.qualityPin = 0
    }

    /// Making level 1's certified plan and running the erosion through the shell wins; the canyon is carved (on the
    /// CPU: every canyon cell but at most the drainage tolerance is on target at the shown epoch and the canyon
    /// outlines glow at level-0; on the GPU: the won look (`u_won`) brightens the water and the outlets, so the frame
    /// changes at level-0 and level-2), nothing moves (the same arrangement, heights, shown epoch and reference pixels
    /// at level-2 and level-0), and the won frames pass the checks.
    @Test func aWonLevelCarvesTheCanyon() async throws {
        let plan: [ErosionPainterAction] = try ErosionPainterTest.certifiedPlan(1)
        #expect(!plan.isEmpty, "level 1 has a certified plan")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await ErosionPainterTest.open(session, seed: 0, setUp: plan)
        var arrangedFrames: [Int: [UInt8]] = [:]
        for tier in [2, 0] {
            ErosionPainterTest.pin(session, shell, tier: tier)
            arrangedFrames[tier] = try ErosionPainterTest.still(session)
        }
        let arranged: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(!arranged.isWon, "not won before the run")
        #expect(arranged.failure == nil, "the certified plan's run is predicted to win")
        #expect(shell.handle(control: "erosion.run") == .accepted)
        let core: ErosionPainterExperienceCore = try ErosionPainterTest.core(shell)
        #expect(core.play.stage == .won, "\(core.play.stage)")
        #expect(core.outcome?.code == ErosionPainterExperienceCore.wonCode)
        _ = shell.presenter.describe(core)
        #expect(shell.presenter.mirror.status == "Won")
        #expect(shell.presenter.mirror.failureText == nil)
        // Feature 526 (R02-G23-06, FR-R02G2306-009): the won look, the glow and the glow shells fade in by the frame
        // clock (0.15 s), so one settling still well after the last frame settles them; the checked stills are then
        // drawn at time 0 again (a frame clock that did not move forward settles the lights).
        _ = try ErosionPainterTest.still(session, time: 10)
        #expect(shell.presenter.lights.isSettled, "the settling frame settles the lights")
        #expect(shell.presenter.lights.won == 1, "the won look rests at 1")
        let reference: ErosionPainterSceneSnapshot = try ErosionPainterTest.coreAfter(1, plan + [.run])
            .snapshot(time: 0)
        var pixels: [[SIMD2<Double>?]] = []
        for tier in [2, 0] {
            ErosionPainterTest.pin(session, shell, tier: tier)
            let won: [UInt8] = try ErosionPainterTest.still(session)
            let snapshot: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "level 1 won, tier \(tier)"
            #expect(snapshot.stage == .won && snapshot.isWon, "\(what)")
            #expect(snapshot == reference, "\(what): the drawn snapshot is the CPU reference's")
            #expect(snapshot.arrangement == arranged.arrangement, "\(what): the run edits nothing")
            #expect(snapshot.shownHeights == arranged.shownHeights, "\(what): the run shows the predicted erosion")
            #expect(snapshot.shownEpoch == arranged.shownEpoch, "\(what): the run keeps the epochs run shown")
            #expect(snapshot.failure == nil, "\(what): no failure")
            ErosionPainterTest.checkFrame(won, snapshot: snapshot, tier: tier, what)
            checkCarved(snapshot, tier: ErosionPainterTier.of(tier), what)
            if let before = arrangedFrames[tier] {
                let changed: Int = ErosionPainterTest.differingPixels(won, before)
                print("erosion-painter \(what): \(changed) pixels changed by the won look")
                #expect(changed > 0, "\(what): the won look brightens the water and the outlets")
            }
            pixels.append(ErosionPainterTest.referencePixels(snapshot))
        }
        #expect(pixels.count == 2 && pixels[0] == pixels[1], "the tier moves no reference point of the won frame")
        #expect(pixels.first == ErosionPainterTest.referencePixels(arranged), "the win moves no reference point")
        session.qualityPin = 0
    }

    // MARK: Helpers

    /// CPU: on the won `snapshot` every canyon cell but at most the drainage tolerance is on target at the shown epoch,
    /// the glow has a group around every outlet, the first four pools and every canyon cell, and the glow mesh at
    /// `tier` is drawn exactly when the tier has shells.
    private func checkCarved(_ snapshot: ErosionPainterSceneSnapshot, tier: ErosionPainterTier, _ what: String) {
        typealias G = ErosionPainterSceneGeometry
        let level: ErosionPainterLevel = snapshot.level
        var onTarget: Int = 0
        for index in level.canyon.indices where snapshot.isOnTarget(index) { onTarget += 1 }
        #expect(onTarget >= level.canyon.count - level.drainageTolerance,
                "\(what): \(onTarget) of \(level.canyon.count) canyon cells on target")
        var pools: Int = 0
        for row in 0..<level.height {
            for column in 0..<level.width {
                let cell: ErosionPainterCell = ErosionPainterCell(column: column, row: row)
                if G.drain(cell, snapshot) == .pit && G.flow(cell, snapshot) > 0 { pools += 1 }
            }
        }
        var glows: Int = 0
        for element in G.paintOrder(snapshot) where element.kind == .glow { glows += 1 }
        let want: Int = level.outlets.count + Swift.min(pools, G.glowPoolLimit) + level.canyon.count
        #expect(glows == want, "\(what): glow groups \(glows), want \(want)")
        let glow: Mesh = G.glow(snapshot, tier: tier)
        if tier.glowShells > 0 {
            #expect(!glow.indices.isEmpty, "\(what): the outlets and the canyon glow")
        } else {
            #expect(glow.indices.isEmpty, "\(what): no glow at level-2")
        }
    }

    /// Draws level `seed % 100 + 1` (with its certified plan when `arranged`) at the epochs run at the three tiers and
    /// checks it against the CPU reference; returns, per tier, 1 when a terrain point, the ledger margin and the first
    /// actions bar (when lit) were all measured.
    private func checkLevel(seed: UInt64, arranged: Bool) async throws -> [Int] {
        let level: Int = ErosionPainterExperienceCore.levelNumber(forSeed: seed)
        #expect(level == Int(seed) + 1)
        let plan: [ErosionPainterAction] = arranged ? try ErosionPainterTest.certifiedPlan(level) : []
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await ErosionPainterTest.open(session, seed: seed, setUp: plan)
        #expect(try ErosionPainterTest.core(shell).levelNumber == level)
        let expectedCore: ErosionPainterExperienceCore = try ErosionPainterTest.coreAfter(level, plan)
        let expected: ErosionPainterSceneSnapshot = expectedCore.snapshot(time: 0)
        var references: [[SIMD2<Double>?]] = []
        var snapshots: [ErosionPainterSceneSnapshot] = []
        var measured: [Int] = []
        for tier in 0..<3 {
            ErosionPainterTest.pin(session, shell, tier: tier)
            let rgba: [UInt8] = try ErosionPainterTest.still(session)
            let snapshot: ErosionPainterSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "level \(level)\(arranged ? " arranged" : " opening") tier \(tier)"
            #expect(snapshot.levelNumber == level)
            #expect(snapshot.time == 0, "\(what): time \(snapshot.time)")
            #expect(snapshot.shownEpoch == snapshot.epochsRun, "\(what): epoch \(snapshot.shownEpoch)")
            #expect(snapshot.stage == .playing, "\(what): \(snapshot.stage)")
            #expect(snapshot.actionsLeft == snapshot.budget - plan.count, "\(what): actions spent")
            #expect(snapshot == expected, "\(what): the drawn snapshot is the CPU reference's")
            if arranged {
                #expect(snapshot.failure == nil, "\(what): the certified plan's run wins")
            } else {
                #expect(snapshot.failure != nil, "\(what): a level never starts won")
            }
            let reason: String = shell.presenter.fallbackReason ?? ""
            #expect(shell.presenter.fallbackReason == nil, "\(reason)")
            #expect(shell.presenter.tierLog.last?.tier == tier)
            let report: ErosionPainterCheckReport = ErosionPainterTest.checkFrame(rgba, snapshot: snapshot, tier: tier,
                                                                                  what)
            let barDone: Bool = report.barChecked || ErosionPainterSceneGeometry.litActions(snapshot) == 0
            let all: Bool = report.terrainChecked >= 1 && report.marginChecked && barDone
            measured.append(all ? 1 : 0)
            references.append(ErosionPainterTest.referencePixels(snapshot))
            snapshots.append(snapshot)
        }
        // The tier changes no coordinate and nothing measured.
        #expect(references[0] == references[1] && references[1] == references[2], "level \(level): tier coordinates")
        #expect(snapshots[0] == snapshots[1] && snapshots[1] == snapshots[2], "level \(level): tier snapshots")
        session.qualityPin = 0
        return measured
    }
}
#endif
