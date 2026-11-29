// StarlightSurveyorsRenderTests — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-001 ... 004, 006,
// 007, 010; SC-R02G2503-001, 002; clarifications Q1–Q5). Through the one app's session host, drawn off screen at the
// frame-check size of `StarlightSurveyorsTest` (1,152 × 768): catalog levels 1, 21, 41, 61 and 81 (seeds 0, 20, 40, 60,
// 80) at each quality tier level-0, level-1 and level-2, twice per level — at opening (playing, frame time 0) and after
// the witness plan's commit (won, settled at crystal fraction 1) — match the Core's CPU reference
// (`StarlightSurveyorsSceneGeometry.referencePoints` and the drawn meshes) of the presenter's last snapshot with the
// checks of clarification Q5 at a 6-pixel position tolerance (see `StarlightSurveyorsTestSupport`); the reference
// pixels and the drawn snapshot are the same at every tier. The presenter declares no frame probe before it drew a
// snapshot and two dark upper corners after, which match the drawn still at every tier. Committing the opening fails
// `unfinished` and draws the first checkpoint's pip outline in the broken colour where it was not broken before, is
// named in words, and undo draws the frame before it again; the won commit of level 1 blazes (`u_won` 1), settles at
// f = 1 (`u_crystal` 1) and glows at level-0 without moving the plate, the bezel or the gauge margin. Each test well
// under 10 s.
#if os(iOS)
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// The frame checks of Starlight Surveyors' scene against the CPU reference.
@MainActor
@Suite(.serialized) struct StarlightSurveyorsRenderTests {
    /// Every tier of the five openings matches the CPU reference at the same reference pixels; every frame measures
    /// the plate, the bezel and the gauge margin.
    @Test func theOpeningsMatchTheReference() async throws {
        var measured: [Int] = [0, 0, 0]
        for seed in StarlightSurveyorsTest.seeds {
            let counts: [Int] = try await checkLevel(seed: seed, committed: false)
            for tier in 0..<3 { measured[tier] += counts[tier] }
        }
        print("starlight-surveyors five openings: frames fully measured per tier \(measured)")
        for tier in 0..<3 {
            #expect(measured[tier] == StarlightSurveyorsTest.seeds.count, "tier \(tier): \(measured[tier]) of 5")
        }
    }

    /// Every tier of the five levels after the witness plan's commit (won, f = 1) matches the CPU reference.
    @Test func theCommittedLevelsMatchTheReference() async throws {
        var measured: [Int] = [0, 0, 0]
        for seed in StarlightSurveyorsTest.seeds {
            let counts: [Int] = try await checkLevel(seed: seed, committed: true)
            for tier in 0..<3 { measured[tier] += counts[tier] }
        }
        print("starlight-surveyors five commits: frames fully measured per tier \(measured)")
        for tier in 0..<3 {
            #expect(measured[tier] == StarlightSurveyorsTest.seeds.count, "tier \(tier): \(measured[tier]) of 5")
        }
    }

    /// No frame probe before a snapshot was drawn; after a frame, the two dark upper corners match the drawn still at
    /// every tier.
    @Test func theFrameProbesMatchTheDrawnFrame() async throws {
        let fresh: ExperienceShell<StarlightSurveyorsPresenter> =
            StarlightSurveyorsExperience.make(id: StarlightSurveyorsTest.id)
        let opening: StarlightSurveyorsExperienceCore = try StarlightSurveyorsExperienceCore.opening(number: 41)
        #expect(fresh.presenter.probes(opening).isEmpty, "no probe before a frame")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 40,
                                                          setUp: try StarlightSurveyorsTest.committedPlan(41))
        let time: Double = StarlightSurveyorsTest.settledTime(shell)
        for tier in 0..<3 {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            let still: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
            // The still is top-down; FrameChecks reads rows bottom-up, as RenderHost.readPixels gives them.
            let rgba: [UInt8] = StarlightSurveyorsTest.bottomUp(still, width: StarlightSurveyorsTest.width,
                                                                height: StarlightSurveyorsTest.height)
            let probes: [FrameProbe] = shell.presenter.probes(try StarlightSurveyorsTest.core(shell))
            #expect(probes.count == 2, "tier \(tier): two dark corners")
            for probe in probes {
                let found: FrameColorClass? = FrameChecks.probe(probe, rgba: rgba, width: StarlightSurveyorsTest.width,
                                                                height: StarlightSurveyorsTest.height)
                let seen: String = found?.rawValue ?? "none"
                #expect(found?.rawValue == probe.expected, "tier \(tier) \(probe.name): \(seen)")
            }
        }
        session.qualityPin = 0
    }

    /// Committing the opening fails `unfinished`: the first checkpoint's pip outline is drawn in the broken colour
    /// where it was not before; the plate does not move; the words name the failure; undo draws the frame before the
    /// commit again.
    @Test func aFailedCommitMarksTheFirstUnlockedPip() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 0)
        // Level-2: nothing glows and no sparkle or dust is drawn, so the broken mark is exactly its material colour.
        StarlightSurveyorsTest.pin(session, shell, tier: 2)
        let digest: String = try StarlightSurveyorsTest.digest(shell)
        let before: [UInt8] = try StarlightSurveyorsTest.still(session)
        let beforeSnapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(beforeSnapshot.stage == .playing, "no mark for the predicted failure while playing")
        #expect(shell.handle(control: "alignment.commit") == .accepted)
        try StarlightSurveyorsTest.draw(session)
        let core: StarlightSurveyorsExperienceCore = try StarlightSurveyorsTest.core(shell)
        #expect(core.play.stage == .failed, "\(core.play.stage)")
        #expect(core.outcome?.code == StarlightSurveyorsExperienceCore.failedCode)
        let failure: StarlightSurveyorsFailure = try #require(core.play.failure)
        guard case let .unfinished(checkpoint, locked, _) = failure else {
            Issue.record("the opening commit fails unfinished, not \(failure)")
            return
        }
        #expect(checkpoint == 0 && locked == 0)
        let named: String = try #require(StarlightSurveyorsMirror.failureText(failure, level: core.play.level))
        let text: String = shell.presenter.describe(core)
        #expect(text.contains(named), "\(text)")
        #expect(shell.presenter.mirror.status == "Failed: " + named)
        #expect(shell.presenter.mirror.textLine == core.play.level.failureDescription(failure))
        let rgba: [UInt8] = try StarlightSurveyorsTest.still(session, time: StarlightSurveyorsTest.settledTime(shell))
        let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(snapshot.failure == failure && snapshot.stage == .failed)
        #expect(snapshot.crystalFraction == 0, "a failed commit does not crystallize")
        #expect(snapshot.pose == beforeSnapshot.pose, "a commit turns nothing")
        #expect(snapshot.actionsLeft == beforeSnapshot.actionsLeft, "the commit spends nothing")
        StarlightSurveyorsTest.checkFrame(rgba, snapshot: snapshot, tier: 2, "failed commit")
        // The first pip: some broken pixel inside its projected diameter now, none before.
        var pipCentre: SIMD3<Double>?
        for point in StarlightSurveyorsSceneGeometry.referencePoints(snapshot)
            where point.kind == .pip && point.index == 0 {
            pipCentre = point.centre
        }
        let centre: SIMD3<Double> = try #require(pipCentre, "the first pip is a reference point")
        let count: Int = Swift.max(snapshot.level.checkpoints.count, 1)
        let diameter: Double = Swift.min(0.06, 1.4 / (2 * Double(count)))
        let p: SIMD2<Double> = try #require(StarlightSurveyorsTest.pixel(centre))
        let q: SIMD2<Double> = try #require(StarlightSurveyorsTest.pixel(centre + SIMD3<Double>(diameter, 0, 0)))
        let radius: Double = ((q - p) * (q - p)).sum().squareRoot()
        let w: Int = StarlightSurveyorsTest.width
        let h: Int = StarlightSurveyorsTest.height
        let marked: Bool = StarlightSurveyorsTest.anyPixel(rgba, near: p, radius: radius, width: w, height: h,
                                                           where: StarlightSurveyorsTest.isBroken)
        let markedBefore: Bool = StarlightSurveyorsTest.anyPixel(before, near: p, radius: radius, width: w, height: h,
                                                                 where: StarlightSurveyorsTest.isBroken)
        #expect(marked, "the first unlocked checkpoint's pip outline is broken")
        #expect(!markedBefore, "the mark appears only with the failed commit")
        #expect(shell.handle(control: "play.undo") == .accepted)
        #expect(try StarlightSurveyorsTest.digest(shell) == digest)
        let undone: [UInt8] = try StarlightSurveyorsTest.still(session)
        #expect(undone == before, "undo draws the frame before the commit")
        session.qualityPin = 0
    }

    /// Level 1's witness plan and its commit win: the instrument blazes (`u_won` 1) and settles crystallized
    /// (`u_crystal` 1), the glow mesh is drawn at level-0 and not at level-2, the frames change and pass the checks,
    /// and the plate, the bezel and the gauge margin do not move.
    @Test func aWonCommitCrystallizesTheConstellations() async throws {
        let plan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(1)
        #expect(!plan.isEmpty, "level 1 has a witness plan")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 0, setUp: plan)
        var planned: [Int: [UInt8]] = [:]
        for tier in [2, 0] {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            planned[tier] = try StarlightSurveyorsTest.still(session)
        }
        let arranged: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(!arranged.isWon && arranged.failure == nil, "the plan is predicted to win")
        #expect(shell.handle(control: "alignment.commit") == .accepted)
        try StarlightSurveyorsTest.draw(session)
        let core: StarlightSurveyorsExperienceCore = try StarlightSurveyorsTest.core(shell)
        #expect(core.play.stage == .won)
        #expect(core.outcome?.code == StarlightSurveyorsExperienceCore.wonCode)
        _ = shell.presenter.describe(core)
        #expect(shell.presenter.mirror.status == "Won")
        let time: Double = StarlightSurveyorsTest.settledTime(shell)
        let reference: StarlightSurveyorsSceneSnapshot = StarlightSurveyorsTest.settledSnapshot(core, time: time)
        for tier in [2, 0] {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            let won: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
            let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "level 1 won, tier \(tier)"
            #expect(snapshot == reference, "\(what): the drawn snapshot is the CPU reference's")
            #expect(snapshot.crystalFraction == 1, "\(what): settled")
            #expect(shell.presenter.scene.lastWonLight == 1, "\(what): u_won")
            #expect(shell.presenter.scene.lastCrystal == 1, "\(what): u_crystal")
            #expect(shell.presenter.scene.lastDrawCalls == StarlightSurveyorsSceneGeometry.drawCalls(
                StarlightSurveyorsTier.of(tier)), "\(what): draw calls")
            StarlightSurveyorsTest.checkFrame(won, snapshot: snapshot, tier: tier, what)
            let glow: Mesh = StarlightSurveyorsSceneGeometry.glow(snapshot, tier: StarlightSurveyorsTier.of(tier))
            #expect(glow.indices.isEmpty == (tier == 2), "\(what): glow only with shells")
            if let before = planned[tier] {
                #expect(StarlightSurveyorsTest.differingPixels(won, before) > 0, "\(what): the constellations blaze")
            }
        }
        // The plate, the bezel and the gauge margin do not move.
        let fixed: [StarlightSurveyorsReferencePoint.Kind] = [.plateCorner, .bezelPoint, .gaugeMargin]
        var pointsBefore: [SIMD3<Double>] = []
        var pointsAfter: [SIMD3<Double>] = []
        for point in StarlightSurveyorsSceneGeometry.referencePoints(arranged) where fixed.contains(point.kind) {
            pointsBefore.append(point.centre)
        }
        for point in StarlightSurveyorsSceneGeometry.referencePoints(reference) where fixed.contains(point.kind) {
            pointsAfter.append(point.centre)
        }
        #expect(!pointsBefore.isEmpty && pointsBefore == pointsAfter, "the instrument's frame stays in place")
        session.qualityPin = 0
    }

    // MARK: Helpers

    /// Draws level `seed % 100 + 1` at opening (or after its witness plan's commit, settled) at the three tiers and
    /// checks it against the CPU reference; returns, per tier, 1 when the plate, the bezel and the gauge margin were
    /// all measured.
    private func checkLevel(seed: UInt64, committed: Bool) async throws -> [Int] {
        let level: Int = StarlightSurveyorsExperienceCore.levelNumber(forSeed: seed)
        #expect(level == Int(seed) + 1)
        let setUp: [StarlightSurveyorsAction] = committed ? try StarlightSurveyorsTest.committedPlan(level) : []
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: seed, setUp: setUp)
        #expect(try StarlightSurveyorsTest.core(shell).levelNumber == level)
        let time: Double = committed ? StarlightSurveyorsTest.settledTime(shell) : 0
        let expected: StarlightSurveyorsSceneSnapshot = StarlightSurveyorsTest.settledSnapshot(
            try StarlightSurveyorsTest.coreAfter(level, setUp), time: time)
        var references: [[SIMD2<Double>?]] = []
        var snapshots: [StarlightSurveyorsSceneSnapshot] = []
        var measured: [Int] = []
        for tier in 0..<3 {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            let rgba: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
            let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "level \(level)\(committed ? " committed" : " opening") tier \(tier)"
            #expect(snapshot.levelNumber == level)
            #expect(snapshot.time == time, "\(what): time \(snapshot.time)")
            #expect(snapshot.crystalFraction == (committed ? 1 : 0), "\(what): crystal \(snapshot.crystalFraction)")
            #expect(snapshot.stage == (committed ? .won : .playing), "\(what): \(snapshot.stage)")
            if !committed {
                #expect(snapshot.actionsLeft == snapshot.budget, "\(what): nothing spent")
                #expect(snapshot.locks.isEmpty, "\(what): nothing locked")
            }
            #expect(snapshot == expected, "\(what): the drawn snapshot is the CPU reference's")
            let reason: String = shell.presenter.fallbackReason ?? ""
            #expect(shell.presenter.fallbackReason == nil, "\(reason)")
            #expect(shell.presenter.tierLog.last?.tier == tier)
            let report: StarlightSurveyorsCheckReport = StarlightSurveyorsTest.checkFrame(rgba, snapshot: snapshot,
                                                                                          tier: tier, what)
            let all: Bool = report.plateChecked && report.bezelChecked && report.marginChecked
            measured.append(all ? 1 : 0)
            references.append(StarlightSurveyorsTest.referencePixels(snapshot))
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
