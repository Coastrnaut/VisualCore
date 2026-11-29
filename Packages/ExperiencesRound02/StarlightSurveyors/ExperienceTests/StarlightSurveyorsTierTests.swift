// StarlightSurveyorsTierTests — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-002, 003, 004, 007;
// clarifications Q1, Q3; research R11, R13, R14). The three quality tiers change only the ring and tube segments, the
// star detail, the sparkle, the stardust and the glow shells, never positions or colours: every reference point (the
// stars drawn, every lens's compass points, the bezel's compass points, the plate's corners, every pip, the first
// actions bar and the gauge margin) projects to the same pixel at every tier; richer tiers build more instrument and
// glow vertices (no glow at level-2) within the limits of clarification Q3 (instrument 24,000, 12,000 and 6,000;
// sprites 1,200; glow 3,000); the materials drawn (the stardust and the sparkle aside) are the same at every tier; and
// the time moves no vertex. Through the one app's session host every tier's still passes the same reference at the
// same pixels; the presenter's tier log records the first frame and each change with its reason; the presenter's
// quality levels are the Core's three tiers; drawing at every tier and several frame times leaves the state digest
// and the snapshot payload unchanged (renderer purity), also while the crystal fraction runs from 0 at the first frame
// after a won commit through the smoothstep to 1 after 0.5 s; a won commit is final (undo refused). Short runs.
#if os(iOS)
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes

/// The quality tier tests of Starlight Surveyors.
@MainActor
@Suite(.serialized) struct StarlightSurveyorsTierTests {
    /// The three tiers are level-0 ... level-2 with ring and tube segments, star detail, sparkle, stardust and glow
    /// shells as clarification Q3 lists them; the glow gain falls with the tier and is 0 at level-2; the draw calls
    /// are 3, 3 and 2.
    @Test func theTiersAreTheCatalogLevels() {
        var names: [String] = []
        var rings: [[Int]] = []
        var tubes: [[Int]] = []
        var detail: [Bool] = []
        var sparkle: [Int] = []
        var dust: [Int] = []
        var shells: [Int] = []
        var gains: [Double] = []
        var calls: [Int] = []
        for tier in StarlightSurveyorsTier.all {
            names.append(tier.name)
            rings.append([tier.ringSegments, tier.ringSides])
            tubes.append([tier.tubeSegments, tier.tubeSides])
            detail.append(tier.starDetail)
            sparkle.append(tier.sparkle)
            dust.append(tier.dust)
            shells.append(tier.glowShells)
            gains.append(StarlightSurveyorsInstrumentScene.glowGain(for: tier))
            calls.append(StarlightSurveyorsSceneGeometry.drawCalls(tier))
        }
        #expect(names == ["level-0", "level-1", "level-2"])
        #expect(rings == [[96, 12], [48, 6], [24, 4]])
        #expect(tubes == [[24, 8], [12, 6], [6, 3]])
        #expect(detail == [true, true, false])
        #expect(sparkle == [48, 24, 0])
        #expect(dust == [64, 32, 0])
        #expect(shells == [2, 1, 0])
        #expect(gains[0] > gains[1] && gains[1] > gains[2] && gains[2] == 0, "\(gains)")
        #expect(calls == [3, 3, 2])
        #expect(StarlightSurveyorsExperienceCore.qualityTiers == 3)
        #expect(StarlightSurveyorsTier.of(-1) == StarlightSurveyorsTier.all[0])
        #expect(StarlightSurveyorsTier.of(7) == StarlightSurveyorsTier.all[2])
        var details: [Double] = []
        for tier in StarlightSurveyorsTier.all { details.append(StarlightSurveyorsInstrumentScene.detail(tier)) }
        #expect(details == [1, 1, 0], "u_detail per tier")
    }

    /// The presenter's quality levels are the Core's tiers, by count and by name.
    @Test func thePresentersQualityLevelsAreTheCoresTiers() {
        let shell: ExperienceShell<StarlightSurveyorsPresenter> =
            StarlightSurveyorsExperience.make(id: StarlightSurveyorsTest.id)
        #expect(shell.qualityProfile.count == StarlightSurveyorsExperienceCore.qualityTiers)
        var names: [String] = []
        for level in shell.qualityProfile.levels { names.append(level.name) }
        var tierNames: [String] = []
        for tier in StarlightSurveyorsTier.all { tierNames.append(tier.name) }
        #expect(names == tierNames)
        #expect(shell.presenter.qualityLevels == tierNames)
        var coreNames: [String] = []
        for level in StarlightSurveyorsExperienceCore.qualityProfile.levels { coreNames.append(level.name) }
        #expect(names == coreNames)
    }

    /// CPU: at the opening of levels 1 and 61 and after their witness plan's commit, every reference point projects;
    /// the instrument and glow meshes shrink with the tier (no glow at level-2) within the limits; the materials drawn
    /// are the same at every tier; the time moves nothing.
    @Test func everyTierSharesTheSamePositions() throws {
        for number in [1, 61] {
            let opening: StarlightSurveyorsExperienceCore = try StarlightSurveyorsTest.coreAfter(number, [])
            let won: StarlightSurveyorsExperienceCore = try StarlightSurveyorsTest.coreAfter(
                number, try StarlightSurveyorsTest.committedPlan(number))
            checkPositions(opening, "level \(number) opening")
            checkPositions(won, "level \(number) committed")
        }
    }

    /// Through the host, every tier draws the same snapshot at the same reference pixels and passes the frame checks.
    @Test func everyTierDrawsTheSamePositions() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 60,
                                                          setUp: try StarlightSurveyorsTest.committedPlan(61))
        let time: Double = StarlightSurveyorsTest.settledTime(shell)
        var snapshots: [StarlightSurveyorsSceneSnapshot] = []
        var pixels: [[SIMD2<Double>?]] = []
        var measured: [Bool] = []
        for tier in 0..<3 {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            let rgba: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
            let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            snapshots.append(snapshot)
            let report: StarlightSurveyorsCheckReport = StarlightSurveyorsTest.checkFrame(
                rgba, snapshot: snapshot, tier: tier, "level 61 tier \(tier)")
            measured.append(report.plateChecked && report.bezelChecked && report.marginChecked)
            pixels.append(StarlightSurveyorsTest.referencePixels(snapshot))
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
        let shell = try await StarlightSurveyorsTest.open(session, seed: 20)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        #expect(presenter.tierLog == [StarlightSurveyorsTierChange(tier: 0, reason: "first frame")])
        for tier in [1, 2, 0] {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            try StarlightSurveyorsTest.draw(session, frames: 2)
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
        try StarlightSurveyorsTest.draw(session, frames: 3)
        #expect(presenter.tierLog.count == 4)
    }

    /// Drawing at every tier and frame time leaves the digest and the snapshot payload unchanged, also while the
    /// crystal fraction runs from 0 to 1 after a won commit; a won commit is final (undo refused, f stays 1).
    @Test func drawingAndTheCrystalNeverChangeTheDigest() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let plan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(41)
        let shell = try await StarlightSurveyorsTest.open(session, seed: 40, setUp: plan)
        let planned: String = try StarlightSurveyorsTest.digest(shell)
        #expect(shell.handle(control: "alignment.commit") == .accepted)
        try StarlightSurveyorsTest.draw(session)
        let start: Double = try #require(shell.presenter.crystalStart, "the first frame after the commit was noted")
        let before: String = try StarlightSurveyorsTest.digest(shell)
        let payload: Data = try StarlightSurveyorsTest.core(shell).snapshotPayload()
        #expect(before != planned, "the commit has its own digest")
        // The crystal: f = 0 at the noted frame, strictly between at a quarter second, 1 after the half second.
        let offsets: [Double] = [0, 0.25, 0.5, 1.3]
        var fractions: [Double] = []
        var crystals: [Double] = []
        for offset in offsets {
            _ = try StarlightSurveyorsTest.still(session, width: 96, height: 64, time: start + offset)
            let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            fractions.append(snapshot.crystalFraction)
            crystals.append(shell.presenter.scene.lastCrystal)
            #expect(try StarlightSurveyorsTest.digest(shell) == before, "offset \(offset): the digest moved")
        }
        #expect(fractions[0] == 0 && fractions[1] > 0 && fractions[1] < 1 && fractions[2] == 1 && fractions[3] == 1,
                "\(fractions)")
        #expect(crystals == fractions, "u_crystal follows f: \(crystals)")
        let times: [Double] = [0, 0.25, 1.3, 7.0, 70.0]
        for tier in 0..<3 {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            try StarlightSurveyorsTest.draw(session, frames: 3)
            for time in times {
                _ = try StarlightSurveyorsTest.still(session, width: 96, height: 64, time: time)
            }
            #expect(try StarlightSurveyorsTest.digest(shell) == before, "tier \(tier): the digest moved")
            #expect(try StarlightSurveyorsTest.core(shell).snapshotPayload() == payload,
                    "tier \(tier): the payload moved")
        }
        // A won commit is final: the kernel refuses an undo after a win (only `playing` and `failed` undo), so the
        // constellations stay crystallized and the digest stays the commit's; f back to 0 after a failed commit's
        // undo is covered by `StarlightSurveyorsExperienceCoreTests`.
        #expect(shell.handle(control: "play.undo") != .accepted)
        _ = try StarlightSurveyorsTest.still(session, width: 96, height: 64, time: start + 2)
        let kept: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(kept.stage == .won && kept.crystalFraction == 1)
        #expect(try StarlightSurveyorsTest.digest(shell) == before)
        session.qualityPin = 0
    }

    // MARK: Helpers

    /// The material codes of `mesh`'s vertices, leaving out `skip`.
    private func materials(_ mesh: Mesh, skip: Set<Int>) -> Set<Int> {
        var codes: Set<Int> = []
        for uv in mesh.uvs {
            let code: Int = StarlightSurveyorsTest.material(uv)
            if !skip.contains(code) { codes.insert(code) }
        }
        return codes
    }

    /// Whether every position of `mesh` is finite.
    private func isFinite(_ mesh: Mesh) -> Bool {
        for p in mesh.positions where !(p.x.isFinite && p.y.isFinite && p.z.isFinite) { return false }
        return true
    }

    /// The CPU checks of one state at f = 1 when won: the reference projects; the instrument and glow meshes shrink
    /// with the tier within the limits; no glow at level-2; the materials drawn are the same at every tier; the time
    /// moves nothing.
    private func checkPositions(_ core: StarlightSurveyorsExperienceCore, _ what: String) {
        typealias G = StarlightSurveyorsSceneGeometry
        let snapshot: StarlightSurveyorsSceneSnapshot = StarlightSurveyorsTest.settledSnapshot(core, time: 0)
        let reference: [SIMD2<Double>?] = StarlightSurveyorsTest.referencePixels(snapshot)
        var missing: Int = 0
        for p in reference where p == nil { missing += 1 }
        #expect(!reference.isEmpty, "\(what): reference points")
        #expect(missing == 0, "\(what): \(missing) reference points without a projection")
        let camera: StarlightSurveyorsViewCamera = StarlightSurveyorsTest.camera(width: StarlightSurveyorsTest.width,
                                                                                 height: StarlightSurveyorsTest.height)
        let instrumentLimits: [Int] = [24_000, 12_000, 6_000]
        var instrumentSizes: [Int] = []
        var spriteSizes: [Int] = []
        var glowSizes: [Int] = []
        var instrumentCodes: [Set<Int>] = []
        var spriteCodes: [Set<Int>] = []
        let decoration: Set<Int> = [StarlightSurveyorsTest.stardustMaterial, StarlightSurveyorsTest.sparkleMaterial]
        for tier in StarlightSurveyorsTier.all {
            let instrument: Mesh = G.instrument(snapshot, tier: tier)
            let sprites: Mesh = G.sprites(snapshot, tier: tier, camera: camera)
            let glow: Mesh = G.glow(snapshot, tier: tier)
            #expect(!instrument.indices.isEmpty, "\(what) \(tier.name): the instrument is drawn")
            #expect(isFinite(instrument) && isFinite(sprites) && isFinite(glow), "\(what) \(tier.name): finite")
            #expect(instrument.positions.count <= instrumentLimits[tier.index],
                    "\(what) \(tier.name): \(instrument.positions.count) instrument vertices")
            #expect(sprites.positions.count <= 1_200, "\(what) \(tier.name): \(sprites.positions.count) sprites")
            #expect(glow.positions.count <= 3_000, "\(what) \(tier.name): \(glow.positions.count) glow vertices")
            instrumentSizes.append(instrument.positions.count)
            spriteSizes.append(sprites.positions.count)
            glowSizes.append(glow.positions.count)
            instrumentCodes.append(materials(instrument, skip: decoration))
            spriteCodes.append(materials(sprites, skip: decoration))
            if tier.glowShells == 0 {
                #expect(glow.indices.isEmpty, "\(what) \(tier.name): no glow")
            }
        }
        #expect(instrumentSizes[0] > instrumentSizes[1] && instrumentSizes[1] > instrumentSizes[2],
                "\(what): \(instrumentSizes)")
        #expect(spriteSizes[0] >= spriteSizes[1] && spriteSizes[1] >= spriteSizes[2], "\(what): \(spriteSizes)")
        #expect(glowSizes[0] >= glowSizes[1] && glowSizes[1] >= glowSizes[2] && glowSizes[2] == 0,
                "\(what): \(glowSizes)")
        #expect(instrumentCodes[0] == instrumentCodes[1] && instrumentCodes[1] == instrumentCodes[2],
                "\(what): the tier changes an instrument material")
        #expect(spriteCodes[0] == spriteCodes[1] && spriteCodes[1] == spriteCodes[2],
                "\(what): the tier changes a sprite material")
        // The presentation time moves no vertex and no reference point.
        let later: StarlightSurveyorsSceneSnapshot = StarlightSurveyorsSceneSnapshot(
            play: core.play, crystalFraction: snapshot.crystalFraction, levelNumber: core.levelNumber, time: 7.5)
        #expect(StarlightSurveyorsTest.referencePixels(later) == reference, "\(what): time moves nothing")
        let best: StarlightSurveyorsTier = StarlightSurveyorsTier.all[0]
        #expect(G.instrument(later, tier: best).positions == G.instrument(snapshot, tier: best).positions,
                "\(what): the time moves no instrument vertex")
        #expect(G.sprites(later, tier: best, camera: camera).positions
                    == G.sprites(snapshot, tier: best, camera: camera).positions,
                "\(what): the time moves no sprite vertex")
        #expect(G.glow(later, tier: best).positions == G.glow(snapshot, tier: best).positions,
                "\(what): the time moves no glow vertex")
    }
}
#endif
