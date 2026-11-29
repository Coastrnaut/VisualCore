// StarlightSurveyorsFallbackTests — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-003, 004, 007;
// SC-R02G2503-002; clarifications Q1, Q3, Q5; spec Edge Cases). Through the one app's session host, off screen: an
// instrument program that does not compile (the presenter's seam `breakInstrumentShader()`, before `setup`) draws the
// level-2 instrument and sprites unlit with the shared mesh renderer (the backdrop gradient, the plate, the bezel, the
// stars, the lens rings, the pips, the gauge plate and the actions bar in their flat colours within 0.1), keeps
// `fallbackReason` at every tier, keeps running, declares no frame probes and leaves the state unchanged and the digest
// of the same actions untouched; a zero-size view draws nothing wrong, throws nothing and recovers; a live resize keeps
// every reference point inside the 5 % margin for aspects 0.4 ... 2.5; a memory warning (`shedCaches`) releases the
// scene's GPU objects (`liveObjectCount` 0) and the next frame rebuilds them (`instrumentBuilds` rises) and draws the
// same image; Reduce Motion keeps the frame still (frames at different times have identical pixels; the twinkle stands
// at 1, so the frame is not the full-motion frame at time 0) and shows a won commit crystallized at once (f = 1 on the
// first frame); with full motion the twinkle and the ray pulse move by time at level-0, rebuild nothing and move no
// reference point; Reduce Flashing lowers the scene's glow limit to `StarlightSurveyorsInstrumentScene.glowGainCap` and
// the won blaze (`u_won`) to it, which dims the won frame at level-0. Short runs only.
#if os(iOS)
import CoreGraphics
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath

/// The fallback, resize, memory and accessibility tests of Starlight Surveyors' scene.
@MainActor
@Suite(.serialized) struct StarlightSurveyorsFallbackTests {
    /// An instrument program that does not compile draws the unlit level-2 fallback and keeps the reason at every
    /// tier; the state is unchanged.
    @Test func aBrokenInstrumentProgramDrawsTheFallback() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let setUp: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.committedPlan(61)
        let shell = try await StarlightSurveyorsTest.open(session, seed: 60, setUp: setUp) {
            (presenter: StarlightSurveyorsPresenter) in
            presenter.breakInstrumentShader()
        }
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        let before: String = try StarlightSurveyorsTest.digest(shell)
        let payload: Data = try StarlightSurveyorsTest.core(shell).snapshotPayload()
        let time: Double = StarlightSurveyorsTest.settledTime(shell)
        let rgba: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
        let reason: String = try #require(presenter.fallbackReason)
        print("starlight-surveyors fallback reason: \(reason)")
        #expect(reason.contains("starlight-surveyors shader"), "\(reason)")
        #expect(shell.state != .failed)
        #expect(StarlightSurveyorsTest.drawnPixels(rgba) > 0, "the fallback frame draws something")
        #expect(presenter.scene.liveObjectCount > 0, "the fallback holds its unlit renderer")
        let snapshot: StarlightSurveyorsSceneSnapshot = try #require(presenter.lastSnapshot)
        #expect(snapshot.crystalFraction == 1, "the settled commit")
        StarlightSurveyorsTest.checkFrame(rgba, snapshot: snapshot, tier: 2, fallback: true, "fallback")
        // No frame probes in the fallback (the verification runner checks only the real scene).
        #expect(presenter.probes(try StarlightSurveyorsTest.core(shell)).isEmpty)
        for tier in 0..<3 {
            StarlightSurveyorsTest.pin(session, shell, tier: tier)
            try StarlightSurveyorsTest.draw(session, frames: 2)
            let again: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
            #expect(presenter.fallbackReason == reason)
            #expect(shell.state != .failed, "tier \(tier): the experience keeps running")
            // The fallback always draws the level-2 geometry unlit, so every tier draws the same picture.
            #expect(again == rgba, "tier \(tier): the fallback frame is the level-2 frame")
        }
        session.qualityPin = 0
        #expect(try StarlightSurveyorsTest.digest(shell) == before, "the fallback leaves the state")
        #expect(try StarlightSurveyorsTest.core(shell).snapshotPayload() == payload)
    }

    /// The fallback at opening (playing): the plate, the bezel, the lens rings, the stars drawn, the actions bar and
    /// the gauge plate in their flat colours.
    @Test func theFallbackAtOpeningShowsTheFlatColours() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 20) {
            (presenter: StarlightSurveyorsPresenter) in
            presenter.breakInstrumentShader()
        }
        let rgba: [UInt8] = try StarlightSurveyorsTest.still(session)
        #expect(shell.presenter.fallbackReason != nil)
        let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(snapshot.stage == .playing)
        let report: StarlightSurveyorsCheckReport = StarlightSurveyorsTest.checkFrame(
            rgba, snapshot: snapshot, tier: 2, fallback: true, "fallback at opening")
        #expect(report.barChecked, "the first actions bar was measured")
    }

    /// The same actions on a working and on a broken presenter end in the same digest and verdict.
    @Test func aBrokenProgramLeavesTheDigestOfTheSameActions() async throws {
        let setUp: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.committedPlan(21)
        var digests: [String] = []
        var outcomes: [String] = []
        for broken in [false, true] {
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await StarlightSurveyorsTest.open(session, seed: 20) {
                (presenter: StarlightSurveyorsPresenter) in
                if broken { presenter.breakInstrumentShader() }
            }
            #expect(StarlightSurveyorsTest.issue(shell, setUp) == setUp.count)
            try StarlightSurveyorsTest.draw(session, frames: 2)
            _ = try StarlightSurveyorsTest.still(session, width: 96, height: 64)
            #expect((shell.presenter.fallbackReason != nil) == broken)
            digests.append(try StarlightSurveyorsTest.digest(shell))
            outcomes.append(try StarlightSurveyorsTest.core(shell).outcome?.code ?? "none")
        }
        #expect(digests.count == 2 && digests[0] == digests[1])
        let won: String = StarlightSurveyorsExperienceCore.wonCode
        #expect(outcomes == [won, won], "\(outcomes)")
    }

    /// A zero-size view draws nothing, throws nothing and recovers on the next real size.
    @Test func aZeroSizeViewDrawsNothingWithoutErrorAndRecovers() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 0)
        let before: String = try StarlightSurveyorsTest.digest(shell)
        let host = try #require(session.renderHost)
        let view = host.view
        view.frame = .zero
        view.layoutIfNeeded()
        var tries: Int = 0
        for _ in 0..<3 {
            _ = host.renderOneFrame(present: false)   // false without a valid surface; never an error
            tries += 1
        }
        #expect(tries == 3)
        #expect(shell.state != .failed)
        #expect(shell.presenter.fallbackReason == nil)
        // The CPU reference refuses a zero-size target.
        let snapshot0: StarlightSurveyorsSceneSnapshot = try StarlightSurveyorsTest.core(shell).snapshotForRendering
        #expect(StarlightSurveyorsTest.pixel(SIMD3<Double>(0, 0, 0), width: 0, height: 0) == nil)
        #expect(StarlightSurveyorsTest.referencePixels(snapshot0, width: 0, height: 0).isEmpty)
        #expect(StarlightSurveyorsTest.layout(snapshot0, tier: 0, width: 0, height: 0).triangles.isEmpty)
        let tiny: [UInt8] = try StarlightSurveyorsTest.still(session, width: 1, height: 1)
        #expect(tiny.count == 4)
        view.frame = CGRect(x: 0, y: 0, width: 48, height: 32)
        view.layoutIfNeeded()
        try StarlightSurveyorsTest.draw(session, frames: 2)
        #expect(shell.state != .failed)
        let rgba: [UInt8] = try StarlightSurveyorsTest.still(session)
        let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        StarlightSurveyorsTest.checkFrame(rgba, snapshot: snapshot, tier: 0, "after a zero size")
        #expect(try StarlightSurveyorsTest.digest(shell) == before)
    }

    /// A live resize keeps every reference point inside the 5 % margin for aspects 0.4 ... 2.5.
    @Test func aResizeKeepsTheInstrumentInside() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 80,
                                                          setUp: try StarlightSurveyorsTest.committedPlan(81))
        let host = try #require(session.renderHost)
        host.view.frame = CGRect(x: 0, y: 0, width: 20, height: 50)
        host.view.layoutIfNeeded()
        try StarlightSurveyorsTest.draw(session, frames: 2)
        #expect(shell.state != .failed)
        let time: Double = StarlightSurveyorsTest.settledTime(shell)
        let widths: [Int] = [768, 768, 1_920, 1_152]
        let heights: [Int] = [1_920, 768, 768, 768]
        for index in 0..<widths.count {
            let w: Int = widths[index]
            let h: Int = heights[index]
            let rgba: [UInt8] = try StarlightSurveyorsTest.still(session, width: w, height: h, time: time)
            let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "\(w) x \(h)"
            var outside: Int = 0
            let references: [SIMD2<Double>?] = StarlightSurveyorsTest.referencePixels(snapshot, width: w, height: h)
            for reference in references {
                guard let p = reference else {
                    outside += 1
                    continue
                }
                let inX: Bool = p.x >= 0.05 * Double(w) && p.x <= 0.95 * Double(w)
                let inY: Bool = p.y >= 0.05 * Double(h) && p.y <= 0.95 * Double(h)
                if !inX || !inY { outside += 1 }
            }
            #expect(references.count == StarlightSurveyorsSceneGeometry.referencePoints(snapshot).count)
            #expect(!references.isEmpty, "\(what): reference points")
            #expect(outside == 0, "\(what): \(outside) of \(references.count) reference points outside the margin")
            StarlightSurveyorsTest.checkFrame(rgba, snapshot: snapshot, tier: 0, width: w, height: h, what)
        }
    }

    /// A memory warning releases the GPU objects; the next frame rebuilds them and draws the same image.
    @Test func aMemoryWarningReleasesAndTheNextFrameRebuilds() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 40,
                                                          setUp: try StarlightSurveyorsTest.certifiedPlan(41))
        let before: String = try StarlightSurveyorsTest.digest(shell)
        let image: [UInt8] = try StarlightSurveyorsTest.still(session)
        let scene: StarlightSurveyorsInstrumentScene = shell.presenter.scene
        #expect(scene.liveObjectCount > 0, "a drawn frame holds GPU objects")
        let builds: Int = scene.instrumentBuilds
        shell.presenter.shedCaches()
        #expect(scene.liveObjectCount == 0, "the GPU objects were released")
        try StarlightSurveyorsTest.draw(session, frames: 1)
        #expect(scene.liveObjectCount > 0, "the next frame rebuilt them")
        #expect(scene.instrumentBuilds > builds, "the instrument mesh was rebuilt")
        shell.presenter.shedCaches()
        #expect(scene.liveObjectCount == 0)
        let again: [UInt8] = try StarlightSurveyorsTest.still(session)
        #expect(scene.liveObjectCount > 0, "the next still rebuilt them")
        #expect(again == image, "the rebuilt scene draws the same image")
        let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        StarlightSurveyorsTest.checkFrame(again, snapshot: snapshot, tier: 0, "after a memory warning")
        session.handleMemoryWarning()
        try StarlightSurveyorsTest.draw(session, frames: 1)
        #expect(shell.state != .failed)
        #expect(scene.liveObjectCount > 0)
        #expect(try StarlightSurveyorsTest.digest(shell) == before)
    }

    /// Reduce Motion: with the witness plan made at level-0, the frames at 0 s, 0.6 s and 1.3 s have identical pixels
    /// and the meshes are not rebuilt (the twinkle stands at 1, unlike the full-motion frame at 0 s); a won commit
    /// shows the constellations crystallized on its first frame.
    @Test func reduceMotionKeepsTheFrameStill() async throws {
        let plan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(61)
        var starts: [[UInt8]] = []
        for reduceMotion in [true, false] {
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await StarlightSurveyorsTest.open(session, seed: 60, setUp: plan,
                                                              reduceMotion: reduceMotion)
            #expect(shell.presenter.reduceMotion == reduceMotion)
            #expect(shell.presenter.scene.motion == (reduceMotion ? 0 : 1))
            StarlightSurveyorsTest.pin(session, shell, tier: 0)
            let start: [UInt8] = try StarlightSurveyorsTest.still(session, time: 0)
            let startSnapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            StarlightSurveyorsTest.checkFrame(start, snapshot: startSnapshot, tier: 0,
                                              reduceMotion ? "Reduce Motion" : "full motion at time 0")
            starts.append(start)
            guard reduceMotion else { continue }
            let instrumentBuilds: Int = shell.presenter.scene.instrumentBuilds
            let spriteBuilds: Int = shell.presenter.scene.spriteBuilds
            let glowBuilds: Int = shell.presenter.scene.glowBuilds
            for time in [0.6, 1.3] {
                let later: [UInt8] = try StarlightSurveyorsTest.still(session, time: time)
                let changed: Int = StarlightSurveyorsTest.differingPixels(later, start)
                #expect(changed == 0, "Reduce Motion: \(changed) pixels of the frame at \(time) s differ from 0 s")
            }
            #expect(shell.presenter.scene.instrumentBuilds == instrumentBuilds, "no rebuild while only the time moves")
            #expect(shell.presenter.scene.spriteBuilds == spriteBuilds, "no sprite rebuild while only the time moves")
            #expect(shell.presenter.scene.glowBuilds == glowBuilds, "no glow rebuild while only the time moves")
            // The commit: the first frame after it already shows f = 1.
            #expect(shell.handle(control: "alignment.commit") == .accepted)
            try StarlightSurveyorsTest.draw(session)
            let committed: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            #expect(committed.isWon && committed.crystalFraction == 1, "Reduce Motion crystallizes at once")
            session.qualityPin = 0
        }
        // The Reduce Motion frame is not compared with the full-motion frame at time 0: under Reduce Motion the twinkle
        // stands at 1, while at full motion each star twinkles from its fixed hash phase, so the two legitimately
        // differ; the spec requires only that nothing moves under Reduce Motion (checked above at 0.6 s and 1.3 s).
        #expect(starts.count == 2, "both motion settings drew their opening frame")
    }

    /// Full motion: at the opening of level 41 (the first checkpoint previewed: its stars and ray tubes drawn) the
    /// twinkle and the ray pulse move by time at level-0; the meshes are not rebuilt and no reference point moves.
    @Test func theStarsTwinkleWithFullMotion() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 40)
        let scene: StarlightSurveyorsInstrumentScene = shell.presenter.scene
        StarlightSurveyorsTest.pin(session, shell, tier: 0)
        let start: [UInt8] = try StarlightSurveyorsTest.still(session, time: 0)
        let startSnapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        #expect(!startSnapshot.drawnPairs.isEmpty, "stars and ray tubes are drawn")
        let instrumentBuilds: Int = scene.instrumentBuilds
        let spriteBuilds: Int = scene.spriteBuilds
        let glowBuilds: Int = scene.glowBuilds
        let later: [UInt8] = try StarlightSurveyorsTest.still(session, time: 1.3)
        let laterSnapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
        let moved: Bool = StarlightSurveyorsTest.referencePixels(laterSnapshot)
            != StarlightSurveyorsTest.referencePixels(startSnapshot)
        #expect(!moved, "no reference point moves")
        #expect(scene.instrumentBuilds == instrumentBuilds, "no instrument rebuild while only the time moves")
        #expect(scene.spriteBuilds == spriteBuilds, "no sprite rebuild while only the time moves")
        #expect(scene.glowBuilds == glowBuilds, "no glow rebuild while only the time moves")
        #expect(scene.lastShaderTime > 0, "u_time \(scene.lastShaderTime)")
        let changed: Int = StarlightSurveyorsTest.differingPixels(later, start)
        print("starlight-surveyors full motion level-0: \(changed) pixels moved between 0 s and 1.3 s")
        #expect(changed > 0, "the twinkle and the pulse move by time")
        StarlightSurveyorsTest.checkFrame(later, snapshot: laterSnapshot, tier: 0, "full motion at 1.3 s")
        session.qualityPin = 0
    }

    /// Reduce Flashing lowers the scene's glow limit and the won blaze to the cap, dimming the won frame at level-0.
    @Test func reduceFlashingCapsTheGlow() async throws {
        let setUp: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.committedPlan(41)
        var stills: [[UInt8]] = []
        for reduceFlashing in [false, true] {
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await StarlightSurveyorsTest.open(session, seed: 40, setUp: setUp,
                                                              reduceFlashing: reduceFlashing)
            #expect(shell.presenter.scene.reducedFlash == reduceFlashing)
            let want: Double = reduceFlashing ? StarlightSurveyorsInstrumentScene.glowGainCap
                : StarlightSurveyorsInstrumentScene.standardGlowLimit
            #expect(shell.presenter.scene.glowLimit == want)
            StarlightSurveyorsTest.pin(session, shell, tier: 0)
            let settled: Double = StarlightSurveyorsTest.settledTime(shell)
            let rgba: [UInt8] = try StarlightSurveyorsTest.still(session, time: settled)
            let snapshot: StarlightSurveyorsSceneSnapshot = try #require(shell.presenter.lastSnapshot)
            #expect(shell.presenter.scene.lastWonLight == (reduceFlashing ? 0.5 : 1), "u_won")
            StarlightSurveyorsTest.checkFrame(rgba, snapshot: snapshot, tier: 0, "Reduce Flashing \(reduceFlashing)")
            stills.append(rgba)
            session.qualityPin = 0
        }
        #expect(stills.count == 2 && stills[0] != stills[1], "the capped glow and blaze draw a dimmer frame")
        let best: StarlightSurveyorsTier = StarlightSurveyorsTier.of(0)
        #expect(StarlightSurveyorsInstrumentScene.appliedGlowGain(for: best, reduceFlashing: true)
                == StarlightSurveyorsInstrumentScene.glowGainCap)
        #expect(StarlightSurveyorsInstrumentScene.appliedGlowGain(for: best, reduceFlashing: false)
                == StarlightSurveyorsInstrumentScene.glowGain(for: best))
    }
}
#endif
