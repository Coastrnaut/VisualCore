// CrystalQuarryRenderTests — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-001 ... 004, 006, 007, 010;
// SC-R02G2403-001, 002; clarifications Q1–Q5). Through the one app's session host, drawn off screen at the frame-check
// size of `CrystalQuarryTest` (1,152 × 768): catalog levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60, 80) at each
// quality tier level-0, level-1 and level-2, twice per level — at opening (the start plan, playing, frame time 0) and
// after the certified plan's commit (won, settled at lift fraction 1) — match the Core's CPU reference
// (`CrystalQuarrySceneGeometry.referencePoints` and `project`) of the presenter's last snapshot with the checks of
// clarification Q5 at a 6-pixel position tolerance (see `CrystalQuarryTestSupport`); the reference pixels and the drawn
// snapshot are the same at every tier. The presenter declares no frame probe before it drew a snapshot and two dark
// upper corners after, which match the drawn still at every tier. Committing the start plan fails `buried` and draws
// the buried target in the broken colour where it was not broken before, is named in words, and undo draws the frame
// before it again; the won commit of level 1 raises the lifted pieces, blazes (`u_won` 1) and glows at level-0 without
// moving any unlifted reference point. Each test well under 10 s.
// Since feature 536 (R02-G24-06, T-R02G2406-005, FR-R02G2406-009) the won test draws one settling still at the settled
// time before its checked stills, since the presenter eases the won blaze, the glow and the glow shells by the frame
// clock (0.15 s fades), and checks that the lights rest with the won level at 1 before it checks `u_won` 1.
#if os(iOS)
@testable import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// The frame checks of Crystal Quarry's scene against the CPU reference.
@MainActor
@Suite(.serialized) struct CrystalQuarryRenderTests {
    /// Every tier of the five openings matches the CPU reference at the same reference pixels; every frame measures a
    /// slab point, the gauge margin and the first actions bar.
    @Test func theOpeningsMatchTheReference() async throws {
        var measured: [Int] = [0, 0, 0]
        for seed in CrystalQuarryTest.seeds {
            let counts: [Int] = try await checkLevel(seed: seed, committed: false)
            for tier in 0..<3 { measured[tier] += counts[tier] }
        }
        print("crystal-quarry five openings: frames fully measured per tier \(measured)")
        for tier in 0..<3 {
            #expect(measured[tier] == CrystalQuarryTest.seeds.count, "tier \(tier): \(measured[tier]) of 5")
        }
    }

    /// Every tier of the five levels after the certified plan's commit (won, f = 1) matches the CPU reference.
    @Test func theCommittedLevelsMatchTheReference() async throws {
        var measured: [Int] = [0, 0, 0]
        for seed in CrystalQuarryTest.seeds {
            let counts: [Int] = try await checkLevel(seed: seed, committed: true)
            for tier in 0..<3 { measured[tier] += counts[tier] }
        }
        print("crystal-quarry five commits: frames fully measured per tier \(measured)")
        for tier in 0..<3 {
            #expect(measured[tier] == CrystalQuarryTest.seeds.count, "tier \(tier): \(measured[tier]) of 5")
        }
    }

    /// No frame probe before a snapshot was drawn; after a frame, the two dark upper corners match the drawn still at
    /// every tier.
    @Test func theFrameProbesMatchTheDrawnFrame() async throws {
        let fresh: ExperienceShell<CrystalQuarryPresenter> = CrystalQuarryExperience.make(id: CrystalQuarryTest.id)
        let opening: CrystalQuarryExperienceCore = try CrystalQuarryExperienceCore.opening(number: 41)
        #expect(fresh.presenter.probes(opening).isEmpty, "no probe before a frame")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 40, setUp: try CrystalQuarryTest.committedPlan(41))
        let time: Double = CrystalQuarryTest.settledTime(shell)
        for tier in 0..<3 {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            let still: [UInt8] = try CrystalQuarryTest.still(session, time: time)
            // The still is top-down; FrameChecks reads rows bottom-up, as RenderHost.readPixels gives them.
            let rgba: [UInt8] = CrystalQuarryTest.bottomUp(still, width: CrystalQuarryTest.width,
                                                           height: CrystalQuarryTest.height)
            let probes: [FrameProbe] = shell.presenter.probes(try CrystalQuarryTest.core(shell))
            #expect(probes.count == 2, "tier \(tier): two dark corners")
            for probe in probes {
                let found: FrameColorClass? = FrameChecks.probe(probe, rgba: rgba, width: CrystalQuarryTest.width,
                                                                height: CrystalQuarryTest.height)
                let seen: String = found?.rawValue ?? "none"
                #expect(found?.rawValue == probe.expected, "tier \(tier) \(probe.name): \(seen)")
            }
        }
        session.qualityPin = 0
    }

    /// Committing the start plan fails `buried`: the buried target is drawn in the broken colour where it was not
    /// before; nothing moves; the words name the failure; undo draws the frame before the commit again.
    @Test func aFailedCommitMarksTheBuriedTarget() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 0)
        // Level-2: nothing glows and no sparkle or dust is drawn, so the broken mark is exactly its material colour.
        CrystalQuarryTest.pin(session, shell, tier: 2)
        let digest: String = try CrystalQuarryTest.digest(shell)
        let before: [UInt8] = try CrystalQuarryTest.still(session)
        let beforeSnapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(beforeSnapshot.stage == .playing, "no mark for the predicted failure while playing")
        #expect(shell.handle(control: "quarry.commit") == .accepted)
        try CrystalQuarryTest.draw(session)
        let core: CrystalQuarryExperienceCore = try CrystalQuarryTest.core(shell)
        #expect(core.play.stage == .failed, "\(core.play.stage)")
        #expect(core.outcome?.code == CrystalQuarryExperienceCore.failedCode)
        let failure: CrystalQuarryFailure = try #require(core.play.failure)
        guard case let .buried(node) = failure else {
            Issue.record("the start plan fails buried, not \(failure)")
            return
        }
        let named: String = try #require(CrystalQuarryMirror.failureText(failure, level: core.play.level))
        let text: String = shell.presenter.describe(core)
        #expect(text.contains(named), "\(text)")
        #expect(shell.presenter.mirror.status == "Failed: " + named)
        let rgba: [UInt8] = try CrystalQuarryTest.still(session, time: CrystalQuarryTest.settledTime(shell))
        let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(snapshot.failure == failure && snapshot.stage == .failed)
        #expect(snapshot.plan == beforeSnapshot.plan, "a commit plans nothing")
        #expect(snapshot.actionsLeft == beforeSnapshot.actionsLeft, "the commit spends nothing")
        #expect(CrystalQuarryTest.referencePixels(snapshot) == CrystalQuarryTest.referencePixels(beforeSnapshot),
                "no lifted piece, so nothing moves")
        CrystalQuarryTest.checkFrame(rgba, snapshot: snapshot, tier: 2, "failed commit")
        // The buried target's star: some broken pixel inside its projected radius now, none before.
        let scene: CrystalQuarrySceneGeometry.Layout = CrystalQuarrySceneGeometry.Layout(snapshot)
        let centre: SIMD3<Double> = scene.gemCentre(node)
        let p: SIMD2<Double> = try #require(CrystalQuarryTest.pixel(centre))
        let edge: SIMD3<Double> = centre + SIMD3<Double>(CrystalQuarrySceneGeometry.targetRadius * scene.s, 0, 0)
        let q: SIMD2<Double> = try #require(CrystalQuarryTest.pixel(edge))
        let radius: Double = ((q - p) * (q - p)).sum().squareRoot()
        let w: Int = CrystalQuarryTest.width
        let h: Int = CrystalQuarryTest.height
        let marked: Bool = CrystalQuarryTest.anyPixel(rgba, near: p, radius: radius, width: w, height: h,
                                                      where: CrystalQuarryTest.isBroken)
        let markedBefore: Bool = CrystalQuarryTest.anyPixel(before, near: p, radius: radius, width: w, height: h,
                                                            where: CrystalQuarryTest.isBroken)
        #expect(marked, "the buried target's star is broken")
        #expect(!markedBefore, "the mark appears only with the failed commit")
        #expect(shell.handle(control: "play.undo") == .accepted)
        #expect(try CrystalQuarryTest.digest(shell) == digest)
        let undone: [UInt8] = try CrystalQuarryTest.still(session)
        #expect(undone == before, "undo draws the frame before the commit")
        session.qualityPin = 0
    }

    /// Level 1's certified plan and its commit win: the lifted pieces rise (their reference points move up and
    /// nothing else moves), the board blazes (`u_won` 1), the glow mesh is drawn at level-0 and not at level-2, and
    /// the frames change and pass the checks.
    @Test func aWonCommitPartsTheSlate() async throws {
        let plan: [CrystalQuarryAction] = try CrystalQuarryTest.certifiedPlan(1)
        #expect(!plan.isEmpty, "level 1 has a certified plan")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 0, setUp: plan)
        var planned: [Int: [UInt8]] = [:]
        for tier in [2, 0] {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            planned[tier] = try CrystalQuarryTest.still(session)
        }
        let arranged: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(!arranged.isWon && arranged.failure == nil, "the plan is predicted to win")
        #expect(shell.handle(control: "quarry.commit") == .accepted)
        try CrystalQuarryTest.draw(session)
        let core: CrystalQuarryExperienceCore = try CrystalQuarryTest.core(shell)
        #expect(core.play.stage == .won)
        #expect(core.outcome?.code == CrystalQuarryExperienceCore.wonCode)
        _ = shell.presenter.describe(core)
        #expect(shell.presenter.mirror.status == "Won")
        let time: Double = CrystalQuarryTest.settledTime(shell)
        let reference: CrystalQuarrySceneSnapshot = CrystalQuarryTest.settledSnapshot(core, time: time)
        // Feature 536 (R02-G24-06, FR-R02G2406-009): the won blaze, the glow and the glow shells fade in by the frame
        // clock, so one settling still at the settled time (at least 0.5 s after the last live frame, well over the
        // 0.15 s fade) brings them to rest; the checked stills at the same time then settle them again (a frame clock
        // that did not move forward settles the lights).
        _ = try CrystalQuarryTest.still(session, time: time)
        #expect(shell.presenter.lights.isSettled, "the settling frame settles the lights")
        #expect(shell.presenter.lights.won == 1, "the won blaze rests at 1")
        #expect(shell.presenter.lastWonLight == 1, "the settled won blaze draws u_won 1")
        for tier in [2, 0] {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            let won: [UInt8] = try CrystalQuarryTest.still(session, time: time)
            let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "level 1 won, tier \(tier)"
            #expect(snapshot == reference, "\(what): the drawn snapshot is the CPU reference's")
            #expect(snapshot.liftFraction == 1, "\(what): settled")
            #expect(shell.presenter.scene.lastWonLight == 1, "\(what): u_won")
            CrystalQuarryTest.checkFrame(won, snapshot: snapshot, tier: tier, what)
            let glow: Mesh = CrystalQuarrySceneGeometry.glow(snapshot, tier: CrystalQuarryTier.of(tier))
            #expect(glow.indices.isEmpty == (tier == 2), "\(what): glow only with shells")
            if let before = planned[tier] {
                #expect(CrystalQuarryTest.differingPixels(won, before) > 0, "\(what): the slate parts")
            }
        }
        // Only the lifted pieces' points move, and they move up.
        let pointsBefore: [CrystalQuarryReferencePoint] = CrystalQuarrySceneGeometry.referencePoints(arranged)
        let pointsAfter: [CrystalQuarryReferencePoint] = CrystalQuarrySceneGeometry.referencePoints(reference)
        #expect(pointsBefore.count == pointsAfter.count)
        var risen: Int = 0
        for index in 0..<Swift.min(pointsBefore.count, pointsAfter.count) {
            let a: CrystalQuarryReferencePoint = pointsBefore[index]
            let b: CrystalQuarryReferencePoint = pointsAfter[index]
            if b.kind == .lifted {
                #expect(b.centre.z > a.centre.z, "lifted point \(index) rises")
                risen += 1
            }
        }
        #expect(risen == reference.report.lifted.count)
        session.qualityPin = 0
    }

    // MARK: Helpers

    /// Draws level `seed % 100 + 1` at opening (or after its certified plan's commit, settled) at the three tiers and
    /// checks it against the CPU reference; returns, per tier, 1 when a slab point, the gauge margin and the first
    /// actions bar (when lit) were all measured.
    private func checkLevel(seed: UInt64, committed: Bool) async throws -> [Int] {
        let level: Int = CrystalQuarryExperienceCore.levelNumber(forSeed: seed)
        #expect(level == Int(seed) + 1)
        let setUp: [CrystalQuarryAction] = committed ? try CrystalQuarryTest.committedPlan(level) : []
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: seed, setUp: setUp)
        #expect(try CrystalQuarryTest.core(shell).levelNumber == level)
        let time: Double = committed ? CrystalQuarryTest.settledTime(shell) : 0
        let expected: CrystalQuarrySceneSnapshot = CrystalQuarryTest.settledSnapshot(
            try CrystalQuarryTest.coreAfter(level, setUp), time: time)
        var references: [[SIMD2<Double>?]] = []
        var snapshots: [CrystalQuarrySceneSnapshot] = []
        var measured: [Int] = []
        for tier in 0..<3 {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            let rgba: [UInt8] = try CrystalQuarryTest.still(session, time: time)
            let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "level \(level)\(committed ? " committed" : " opening") tier \(tier)"
            #expect(snapshot.levelNumber == level)
            #expect(snapshot.time == time, "\(what): time \(snapshot.time)")
            #expect(snapshot.liftFraction == (committed ? 1 : 0), "\(what): lift \(snapshot.liftFraction)")
            #expect(snapshot.stage == (committed ? .won : .playing), "\(what): \(snapshot.stage)")
            if !committed {
                #expect(snapshot.actionsLeft == snapshot.budget, "\(what): nothing spent")
                #expect(snapshot.failure != nil, "\(what): a level never starts won")
            }
            #expect(snapshot == expected, "\(what): the drawn snapshot is the CPU reference's")
            let reason: String = shell.presenter.fallbackReason ?? ""
            #expect(shell.presenter.fallbackReason == nil, "\(reason)")
            #expect(shell.presenter.tierLog.last?.tier == tier)
            let report: CrystalQuarryCheckReport = CrystalQuarryTest.checkFrame(rgba, snapshot: snapshot, tier: tier,
                                                                                what)
            let barDone: Bool = report.barChecked || CrystalQuarrySceneGeometry.litActions(snapshot) == 0
            let all: Bool = report.slabChecked >= 1 && report.marginChecked && barDone
            measured.append(all ? 1 : 0)
            references.append(CrystalQuarryTest.referencePixels(snapshot))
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
