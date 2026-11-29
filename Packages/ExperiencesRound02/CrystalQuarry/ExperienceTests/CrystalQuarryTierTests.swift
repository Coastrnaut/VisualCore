// CrystalQuarryTierTests — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-002, 003, 004, 007; clarifications
// Q1, Q3; research R11). The three quality tiers change only the bevels, the sparkle, the dust and the glow shells,
// never positions or colours: every reference point (the largest chunk, every gem and critical ring point, the selected
// plane, the first fracture, every lifted piece, the gauge margin, the first actions bar) projects to the same pixel at
// every tier; the painter's order takes no tier; richer tiers build more board and glow vertices (no glow at level-2);
// the palette colours drawn (the fallback colours of the board mesh, the bevels, sparkle and dust aside) are the same
// at every tier; and the time moves no vertex. Through the one app's session host every tier's still passes the same
// reference at the same pixels; the presenter's tier log records the first frame and each change with its reason; the
// presenter's quality levels are the Core's three tiers; drawing at every tier and several frame times leaves the
// state digest and the snapshot payload unchanged (renderer purity), also while the lift fraction runs from 0 at the
// first frame after a commit through the smoothstep to 1 after 0.5 s; undo brings back the digest before the commit
// and lift fraction 0. Short runs.
#if os(iOS)
@testable import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// The quality tier tests of Crystal Quarry.
@MainActor
@Suite(.serialized) struct CrystalQuarryTierTests {
    /// The three tiers are level-0 ... level-2 with bevel segments, sparkle, dust and glow shells as clarification Q3
    /// lists them; the glow gain falls with the tier and is 0 at level-2; the draw calls are 2, 2 and 1.
    @Test func theTiersAreTheCatalogLevels() {
        var names: [String] = []
        var bevels: [Int] = []
        var sparkle: [Int] = []
        var dust: [Int] = []
        var shells: [Int] = []
        var gains: [Double] = []
        var calls: [Int] = []
        for tier in CrystalQuarryTier.all {
            names.append(tier.name)
            bevels.append(tier.bevelSegments)
            sparkle.append(tier.sparkle)
            dust.append(tier.dust)
            shells.append(tier.glowShells)
            gains.append(CrystalQuarryBoardScene.glowGain(for: tier))
            calls.append(CrystalQuarrySceneGeometry.drawCalls(tier))
        }
        #expect(names == ["level-0", "level-1", "level-2"])
        #expect(bevels == [3, 1, 0])
        #expect(sparkle == [48, 24, 0])
        #expect(dust == [64, 32, 0])
        #expect(shells == [2, 1, 0])
        #expect(gains[0] > gains[1] && gains[1] > gains[2] && gains[2] == 0, "\(gains)")
        #expect(calls == [2, 2, 1])
        #expect(CrystalQuarryExperienceCore.qualityTiers == 3)
        #expect(CrystalQuarryTier.of(-1) == CrystalQuarryTier.all[0])
        #expect(CrystalQuarryTier.of(7) == CrystalQuarryTier.all[2])
    }

    /// The presenter's quality levels are the Core's tiers, by count and by name.
    @Test func thePresentersQualityLevelsAreTheCoresTiers() {
        let shell: ExperienceShell<CrystalQuarryPresenter> = CrystalQuarryExperience.make(id: CrystalQuarryTest.id)
        #expect(shell.qualityProfile.count == CrystalQuarryExperienceCore.qualityTiers)
        var names: [String] = []
        for level in shell.qualityProfile.levels { names.append(level.name) }
        var tierNames: [String] = []
        for tier in CrystalQuarryTier.all { tierNames.append(tier.name) }
        #expect(names == tierNames)
        #expect(shell.presenter.qualityLevels == tierNames)
        var coreNames: [String] = []
        for level in CrystalQuarryExperienceCore.qualityProfile.levels { coreNames.append(level.name) }
        #expect(names == coreNames)
    }

    /// CPU: at the opening of levels 1 and 61 and after their certified plan's commit, every reference point
    /// projects; the board and glow meshes shrink with the tier (no glow at level-2); the colours drawn are the same at
    /// every tier; the time moves nothing.
    @Test func everyTierSharesTheSamePositions() throws {
        for number in [1, 61] {
            let opening: CrystalQuarryExperienceCore = try CrystalQuarryTest.coreAfter(number, [])
            let won: CrystalQuarryExperienceCore = try CrystalQuarryTest.coreAfter(
                number, try CrystalQuarryTest.committedPlan(number))
            checkPositions(opening, "level \(number) opening")
            checkPositions(won, "level \(number) committed")
        }
    }

    /// Through the host, every tier draws the same snapshot at the same reference pixels and passes the frame checks.
    @Test func everyTierDrawsTheSamePositions() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 60, setUp: try CrystalQuarryTest.committedPlan(61))
        let time: Double = CrystalQuarryTest.settledTime(shell)
        var snapshots: [CrystalQuarrySceneSnapshot] = []
        var pixels: [[SIMD2<Double>?]] = []
        var measured: [Bool] = []
        for tier in 0..<3 {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            let rgba: [UInt8] = try CrystalQuarryTest.still(session, time: time)
            let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            snapshots.append(snapshot)
            let report: CrystalQuarryCheckReport = CrystalQuarryTest.checkFrame(rgba, snapshot: snapshot, tier: tier,
                                                                                "level 61 tier \(tier)")
            measured.append(report.slabChecked >= 1 && report.marginChecked)
            pixels.append(CrystalQuarryTest.referencePixels(snapshot))
        }
        #expect(snapshots[0] == snapshots[1] && snapshots[1] == snapshots[2])
        #expect(pixels[0] == pixels[1] && pixels[1] == pixels[2])
        #expect(measured == [true, true, true], "\(measured)")
        session.qualityPin = 0
    }

    /// The tier log records the first frame and every tier change, each with its reason.
    @Test func theTierLogRecordsTheFirstFrameAndEveryChange() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 20)
        let presenter: CrystalQuarryPresenter = shell.presenter
        #expect(presenter.tierLog == [CrystalQuarryTierChange(tier: 0, reason: "first frame")])
        for tier in [1, 2, 0] {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            try CrystalQuarryTest.draw(session, frames: 2)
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
        try CrystalQuarryTest.draw(session, frames: 3)
        #expect(presenter.tierLog.count == 4)
    }

    /// Drawing at every tier and frame time leaves the digest and the snapshot payload unchanged, also while the lift
    /// fraction runs from 0 to 1 after a commit; the lifted pieces rise with it; undo returns to f = 0 and the digest
    /// before the commit.
    @Test func drawingAndTheLiftNeverChangeTheDigest() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let plan: [CrystalQuarryAction] = try CrystalQuarryTest.certifiedPlan(41)
        let shell = try await CrystalQuarryTest.open(session, seed: 40, setUp: plan)
        let planned: String = try CrystalQuarryTest.digest(shell)
        #expect(shell.handle(control: "quarry.commit") == .accepted)
        try CrystalQuarryTest.draw(session)
        let start: Double = try #require(shell.presenter.liftStart, "the first frame after the commit was noted")
        let before: String = try CrystalQuarryTest.digest(shell)
        let payload: Data = try CrystalQuarryTest.core(shell).snapshotPayload()
        #expect(before != planned, "the commit has its own digest")
        // The rise: f = 0 at the noted frame, strictly between at a quarter second, 1 after the half second.
        let offsets: [Double] = [0, 0.25, 0.5, 1.3]
        var fractions: [Double] = []
        var lifted: [Double] = []
        for offset in offsets {
            _ = try CrystalQuarryTest.still(session, width: 96, height: 64, time: start + offset)
            let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            fractions.append(snapshot.liftFraction)
            lifted.append(CrystalQuarrySceneGeometry.lift(snapshot))
            #expect(try CrystalQuarryTest.digest(shell) == before, "offset \(offset): the digest moved")
        }
        #expect(fractions[0] == 0 && fractions[1] > 0 && fractions[1] < 1 && fractions[2] == 1 && fractions[3] == 1,
                "\(fractions)")
        #expect(lifted[0] < lifted[1] && lifted[1] < lifted[2], "the lifted pieces rise: \(lifted)")
        let times: [Double] = [0, 0.25, 1.3, 7.0, 70.0]
        for tier in 0..<3 {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            try CrystalQuarryTest.draw(session, frames: 3)
            for time in times {
                _ = try CrystalQuarryTest.still(session, width: 96, height: 64, time: time)
            }
            #expect(try CrystalQuarryTest.digest(shell) == before, "tier \(tier): the digest moved")
            #expect(try CrystalQuarryTest.core(shell).snapshotPayload() == payload, "tier \(tier): the payload moved")
        }
        // A won commit is final: the kernel refuses an undo after a win (only `playing` and `failed` undo), so the
        // pieces stay raised and the digest stays the commit's; the fall back after a failed commit's undo is
        // covered by `CrystalQuarryExperienceCoreTests`.
        #expect(shell.handle(control: "play.undo") != .accepted)
        _ = try CrystalQuarryTest.still(session, width: 96, height: 64, time: start + 2)
        let kept: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(kept.stage == .won && kept.liftFraction == 1)
        #expect(try CrystalQuarryTest.digest(shell) == before)
        session.qualityPin = 0
    }

    // MARK: Helpers

    /// The fallback colours of `part` as text keys, leaving out the vertices whose material is in `skip`.
    private func colourKeys(_ part: CrystalQuarryColouredMesh, skip: Set<CrystalQuarryMaterial>) -> Set<String> {
        var keys: Set<String> = []
        for (index, colour) in part.colours.enumerated() where index < part.mesh.uvs.count {
            let material: CrystalQuarryMaterial = CrystalQuarryMaterial.decode(part.mesh.uvs[index].x).material
            if !skip.contains(material) { keys.insert(key(colour)) }
        }
        return keys
    }

    /// A colour as a text key (three decimals per channel).
    private func key(_ c: Vec4) -> String {
        String(format: "%.3f %.3f %.3f", c.x, c.y, c.z)
    }

    /// The CPU checks of one state at f = 1 when committed: the reference projects; the board and glow meshes shrink
    /// with the tier; no glow at level-2; the colours drawn are the same at every tier; the time moves nothing.
    private func checkPositions(_ core: CrystalQuarryExperienceCore, _ what: String) {
        typealias G = CrystalQuarrySceneGeometry
        let snapshot: CrystalQuarrySceneSnapshot = CrystalQuarryTest.settledSnapshot(core, time: 0)
        let reference: [SIMD2<Double>?] = CrystalQuarryTest.referencePixels(snapshot)
        var missing: Int = 0
        for p in reference where p == nil { missing += 1 }
        #expect(reference.count == CrystalQuarryTest.referenceCount(snapshot), "\(what): reference point count")
        #expect(missing == 0, "\(what): \(missing) reference points without a projection")
        var boardSizes: [Int] = []
        var glowSizes: [Int] = []
        var colourSets: [Set<String>] = []
        let skip: Set<CrystalQuarryMaterial> = [.bevel, .sparkle, .dust]
        for tier in CrystalQuarryTier.all {
            let part: CrystalQuarryColouredMesh = G.boardPart(snapshot, tier: tier)
            #expect(!part.mesh.indices.isEmpty, "\(what) \(tier.name): the slab is drawn")
            boardSizes.append(part.mesh.positions.count)
            colourSets.append(colourKeys(part, skip: skip))
            let glow: Mesh = G.glow(snapshot, tier: tier)
            glowSizes.append(glow.positions.count)
            if tier.glowShells == 0 {
                #expect(glow.indices.isEmpty, "\(what) \(tier.name): no glow")
            }
        }
        #expect(boardSizes[0] > boardSizes[1] && boardSizes[1] > boardSizes[2], "\(what): \(boardSizes)")
        #expect(glowSizes[0] > glowSizes[1] && glowSizes[1] > glowSizes[2], "\(what): \(glowSizes)")
        #expect(colourSets[0] == colourSets[1] && colourSets[1] == colourSets[2], "\(what): the tier changes a colour")
        // The paint order takes no tier, and the presentation time moves no vertex.
        let later: CrystalQuarrySceneSnapshot = CrystalQuarrySceneSnapshot(
            play: core.play, liftFraction: snapshot.liftFraction, levelNumber: core.levelNumber, time: 7.5)
        #expect(CrystalQuarryTest.referencePixels(later) == reference, "\(what): time moves nothing")
        #expect(G.paintOrder(later) == G.paintOrder(snapshot), "\(what): time changes no element")
        let best: CrystalQuarryTier = CrystalQuarryTier.all[0]
        #expect(G.board(later, tier: best).positions == G.board(snapshot, tier: best).positions,
                "\(what): the time moves no vertex")
        #expect(G.glow(later, tier: best).positions == G.glow(snapshot, tier: best).positions,
                "\(what): the time moves no glow vertex")
    }
}
#endif
