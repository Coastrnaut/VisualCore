// CrystalQuarryFallbackTests — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-003, 004, 007; SC-R02G2403-002;
// clarifications Q1, Q3, Q5; spec Edge Cases). Through the one app's session host, off screen: a board program that
// does not compile (the presenter's seam `breakBoardShader()`, before `setup`) draws the level-2 slab unlit with the
// shared mesh renderer (the backdrop gradient, the largest chunk, the gems, the selected plane, the fracture, the
// lifted pieces, the gauge plate and the actions bar in their flat colours within 0.1), keeps `fallbackReason` at
// every tier, keeps running, declares no frame probes and leaves the state unchanged and the digest of the same
// actions untouched; a zero-size view draws nothing wrong, throws nothing and recovers; a live resize keeps every
// reference point inside the 5 % margin for aspects 0.4 ... 2.5; a memory warning (`shedCaches`) releases the scene's
// GPU objects (`liveObjectCount` 0) and the next frame rebuilds them (`boardBuilds` rises) and draws the same image;
// Reduce Motion keeps the frame still (frames at different times have identical pixels and equal the full-motion frame
// at time 0) and shows a commit's lift at once (f = 1 on the first frame); with full motion the dashed plane lines
// move by time at every tier, rebuild nothing and move no reference point; Reduce Flashing lowers the scene's glow
// limit to `CrystalQuarryBoardScene.glowGainCap` and the won blaze (`u_won`) to it, which dims the won frame at
// level-0. Short runs only.
#if os(iOS)
import CoreGraphics
@testable import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath

/// The fallback, resize, memory and accessibility tests of Crystal Quarry's scene.
@MainActor
@Suite(.serialized) struct CrystalQuarryFallbackTests {
    /// A board program that does not compile draws the unlit level-2 fallback and keeps the reason at every tier;
    /// the state is unchanged.
    @Test func aBrokenBoardProgramDrawsTheFallback() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let setUp: [CrystalQuarryAction] = try CrystalQuarryTest.committedPlan(61)
        let shell = try await CrystalQuarryTest.open(session, seed: 60, setUp: setUp) {
            (presenter: CrystalQuarryPresenter) in
            presenter.breakBoardShader()
        }
        let presenter: CrystalQuarryPresenter = shell.presenter
        let before: String = try CrystalQuarryTest.digest(shell)
        let payload: Data = try CrystalQuarryTest.core(shell).snapshotPayload()
        let time: Double = CrystalQuarryTest.settledTime(shell)
        let rgba: [UInt8] = try CrystalQuarryTest.still(session, time: time)
        let reason: String = try #require(presenter.fallbackReason)
        print("crystal-quarry fallback reason: \(reason)")
        #expect(reason.contains("crystal-quarry shader"), "\(reason)")
        #expect(shell.state != .failed)
        #expect(CrystalQuarryTest.drawnPixels(rgba) > 0, "the fallback frame draws something")
        #expect(presenter.scene.liveObjectCount > 0, "the fallback holds its unlit renderer")
        let snapshot: CrystalQuarrySceneSnapshot = try #require(presenter.lastSnapshot)
        #expect(snapshot.liftFraction == 1, "the settled commit")
        CrystalQuarryTest.checkFrame(rgba, snapshot: snapshot, tier: 2, fallback: true, "fallback")
        // No frame probes in the fallback (the verification runner checks only the real scene).
        #expect(presenter.probes(try CrystalQuarryTest.core(shell)).isEmpty)
        for tier in 0..<3 {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            try CrystalQuarryTest.draw(session, frames: 2)
            let again: [UInt8] = try CrystalQuarryTest.still(session, time: time)
            #expect(presenter.fallbackReason == reason)
            #expect(shell.state != .failed, "tier \(tier): the experience keeps running")
            // The fallback always draws the level-2 slab unlit, so every tier draws the same picture.
            #expect(again == rgba, "tier \(tier): the fallback frame is the level-2 frame")
        }
        session.qualityPin = 0
        #expect(try CrystalQuarryTest.digest(shell) == before, "the fallback leaves the state")
        #expect(try CrystalQuarryTest.core(shell).snapshotPayload() == payload)
    }

    /// The same actions on a working and on a broken presenter end in the same digest and verdict.
    @Test func aBrokenProgramLeavesTheDigestOfTheSameActions() async throws {
        let setUp: [CrystalQuarryAction] = try CrystalQuarryTest.committedPlan(21)
        var digests: [String] = []
        var outcomes: [String] = []
        for broken in [false, true] {
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await CrystalQuarryTest.open(session, seed: 20) { (presenter: CrystalQuarryPresenter) in
                if broken { presenter.breakBoardShader() }
            }
            #expect(CrystalQuarryTest.issue(shell, setUp) == setUp.count)
            try CrystalQuarryTest.draw(session, frames: 2)
            _ = try CrystalQuarryTest.still(session, width: 96, height: 64)
            #expect((shell.presenter.fallbackReason != nil) == broken)
            digests.append(try CrystalQuarryTest.digest(shell))
            outcomes.append(try CrystalQuarryTest.core(shell).outcome?.code ?? "none")
        }
        #expect(digests.count == 2 && digests[0] == digests[1])
        #expect(outcomes == [CrystalQuarryExperienceCore.wonCode, CrystalQuarryExperienceCore.wonCode], "\(outcomes)")
    }

    /// A zero-size view draws nothing, throws nothing and recovers on the next real size.
    @Test func aZeroSizeViewDrawsNothingWithoutErrorAndRecovers() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 0)
        let before: String = try CrystalQuarryTest.digest(shell)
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
        let snapshot0: CrystalQuarrySceneSnapshot = try CrystalQuarryTest.core(shell).snapshotForRendering
        #expect(CrystalQuarryTest.pixel(SIMD3<Double>(0, 0, 0), width: 0, height: 0) == nil)
        #expect(CrystalQuarryTest.referencePixels(snapshot0, width: 0, height: 0).isEmpty)
        #expect(CrystalQuarryTest.layout(snapshot0, width: 0, height: 0).order.isEmpty)
        #expect(CrystalQuarryTest.backdrop(width: 0, height: 0) == nil)
        let tiny: [UInt8] = try CrystalQuarryTest.still(session, width: 1, height: 1)
        #expect(tiny.count == 4)
        view.frame = CGRect(x: 0, y: 0, width: 48, height: 32)
        view.layoutIfNeeded()
        try CrystalQuarryTest.draw(session, frames: 2)
        #expect(shell.state != .failed)
        let rgba: [UInt8] = try CrystalQuarryTest.still(session)
        let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
        CrystalQuarryTest.checkFrame(rgba, snapshot: snapshot, tier: 0, "after a zero size")
        #expect(try CrystalQuarryTest.digest(shell) == before)
    }

    /// A live resize keeps every reference point inside the 5 % margin for aspects 0.4 ... 2.5.
    @Test func aResizeKeepsTheSlabInside() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 80, setUp: try CrystalQuarryTest.committedPlan(81))
        let host = try #require(session.renderHost)
        host.view.frame = CGRect(x: 0, y: 0, width: 20, height: 50)
        host.view.layoutIfNeeded()
        try CrystalQuarryTest.draw(session, frames: 2)
        #expect(shell.state != .failed)
        let time: Double = CrystalQuarryTest.settledTime(shell)
        let widths: [Int] = [768, 768, 1_920, 1_152]
        let heights: [Int] = [1_920, 768, 768, 768]
        for index in 0..<widths.count {
            let w: Int = widths[index]
            let h: Int = heights[index]
            let rgba: [UInt8] = try CrystalQuarryTest.still(session, width: w, height: h, time: time)
            let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let what: String = "\(w) x \(h)"
            var outside: Int = 0
            let references: [SIMD2<Double>?] = CrystalQuarryTest.referencePixels(snapshot, width: w, height: h)
            for reference in references {
                guard let p = reference else {
                    outside += 1
                    continue
                }
                let inX: Bool = p.x >= 0.05 * Double(w) && p.x <= 0.95 * Double(w)
                let inY: Bool = p.y >= 0.05 * Double(h) && p.y <= 0.95 * Double(h)
                if !inX || !inY { outside += 1 }
            }
            #expect(references.count == CrystalQuarryTest.referenceCount(snapshot))
            #expect(outside == 0, "\(what): \(outside) of \(references.count) reference points outside the margin")
            CrystalQuarryTest.checkFrame(rgba, snapshot: snapshot, tier: 0, width: w, height: h, what)
        }
    }

    /// A memory warning releases the GPU objects; the next frame rebuilds them and draws the same image.
    @Test func aMemoryWarningReleasesAndTheNextFrameRebuilds() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 40, setUp: try CrystalQuarryTest.certifiedPlan(41))
        let before: String = try CrystalQuarryTest.digest(shell)
        let image: [UInt8] = try CrystalQuarryTest.still(session)
        let scene: CrystalQuarryBoardScene = shell.presenter.scene
        #expect(scene.liveObjectCount > 0, "a drawn frame holds GPU objects")
        let builds: Int = scene.boardBuilds
        shell.presenter.shedCaches()
        #expect(scene.liveObjectCount == 0, "the GPU objects were released")
        try CrystalQuarryTest.draw(session, frames: 1)
        #expect(scene.liveObjectCount > 0, "the next frame rebuilt them")
        #expect(scene.boardBuilds > builds, "the board mesh was rebuilt")
        shell.presenter.shedCaches()
        #expect(scene.liveObjectCount == 0)
        let again: [UInt8] = try CrystalQuarryTest.still(session)
        #expect(scene.liveObjectCount > 0, "the next still rebuilt them")
        #expect(again == image, "the rebuilt scene draws the same image")
        let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
        CrystalQuarryTest.checkFrame(again, snapshot: snapshot, tier: 0, "after a memory warning")
        session.handleMemoryWarning()
        try CrystalQuarryTest.draw(session, frames: 1)
        #expect(shell.state != .failed)
        #expect(scene.liveObjectCount > 0)
        #expect(try CrystalQuarryTest.digest(shell) == before)
    }

    /// Reduce Motion: with the certified plan made at level-0, the frames at 0 s, 0.6 s and 1.3 s have identical
    /// pixels and the meshes are not rebuilt; that frame equals the full-motion frame at time 0; a commit shows the
    /// lifted pieces risen on its first frame.
    @Test func reduceMotionKeepsTheFrameStill() async throws {
        let plan: [CrystalQuarryAction] = try CrystalQuarryTest.certifiedPlan(61)
        var starts: [[UInt8]] = []
        for reduceMotion in [true, false] {
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await CrystalQuarryTest.open(session, seed: 60, setUp: plan, reduceMotion: reduceMotion)
            #expect(shell.presenter.reduceMotion == reduceMotion)
            #expect(shell.presenter.scene.motion == (reduceMotion ? 0 : 1))
            CrystalQuarryTest.pin(session, shell, tier: 0)
            let start: [UInt8] = try CrystalQuarryTest.still(session, time: 0)
            let startSnapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            CrystalQuarryTest.checkFrame(start, snapshot: startSnapshot, tier: 0,
                                         reduceMotion ? "Reduce Motion" : "full motion at time 0")
            starts.append(start)
            guard reduceMotion else { continue }
            let boardBuilds: Int = shell.presenter.scene.boardBuilds
            let glowBuilds: Int = shell.presenter.scene.glowBuilds
            for time in [0.6, 1.3] {
                let later: [UInt8] = try CrystalQuarryTest.still(session, time: time)
                let changed: Int = CrystalQuarryTest.differingPixels(later, start)
                #expect(changed == 0, "Reduce Motion: \(changed) pixels of the frame at \(time) s differ from 0 s")
            }
            #expect(shell.presenter.scene.boardBuilds == boardBuilds, "no board rebuild while only the time moves")
            #expect(shell.presenter.scene.glowBuilds == glowBuilds, "no glow rebuild while only the time moves")
            // The commit: the first frame after it already shows f = 1.
            #expect(shell.handle(control: "quarry.commit") == .accepted)
            try CrystalQuarryTest.draw(session)
            let committed: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            #expect(committed.isCommitted && committed.liftFraction == 1, "Reduce Motion lifts at once")
            session.qualityPin = 0
        }
        if starts.count == 2 {
            let changed: Int = CrystalQuarryTest.differingPixels(starts[0], starts[1])
            #expect(changed == 0, "the Reduce Motion frame differs from the full-motion frame at time 0 in \(changed)")
        }
    }

    /// Full motion: the dashed plane lines move by time at every tier; the meshes are not rebuilt and no reference
    /// point moves.
    @Test func theDashesMoveWithFullMotion() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 40, setUp: try CrystalQuarryTest.certifiedPlan(41))
        let scene: CrystalQuarryBoardScene = shell.presenter.scene
        for tier in [0, 2] {
            CrystalQuarryTest.pin(session, shell, tier: tier)
            let start: [UInt8] = try CrystalQuarryTest.still(session, time: 0)
            let startSnapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            #expect(startSnapshot.level.planes.count >= 2, "tier \(tier): an unselected, dashed plane")
            let boardBuilds: Int = scene.boardBuilds
            let glowBuilds: Int = scene.glowBuilds
            let later: [UInt8] = try CrystalQuarryTest.still(session, time: 1.3)
            let laterSnapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            let moved: Bool = CrystalQuarryTest.referencePixels(laterSnapshot)
                != CrystalQuarryTest.referencePixels(startSnapshot)
            #expect(!moved,
                    "tier \(tier): no reference point moves")
            #expect(scene.boardBuilds == boardBuilds, "tier \(tier): no board rebuild while only the time moves")
            #expect(scene.glowBuilds == glowBuilds, "tier \(tier): no glow rebuild while only the time moves")
            #expect(scene.lastShaderTime > 0, "tier \(tier): u_time \(scene.lastShaderTime)")
            let changed: Int = CrystalQuarryTest.differingPixels(later, start)
            print("crystal-quarry full motion tier \(tier): \(changed) pixels moved between 0 s and 1.3 s")
            #expect(changed > 0, "tier \(tier): the dashes move by time")
            CrystalQuarryTest.checkFrame(later, snapshot: laterSnapshot, tier: tier, "full motion at 1.3 s")
        }
        session.qualityPin = 0
    }

    /// Reduce Flashing lowers the scene's glow limit and the won blaze to the cap, dimming the won frame at level-0.
    @Test func reduceFlashingCapsTheGlow() async throws {
        let setUp: [CrystalQuarryAction] = try CrystalQuarryTest.committedPlan(41)
        var stills: [[UInt8]] = []
        for reduceFlashing in [false, true] {
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await CrystalQuarryTest.open(session, seed: 40, setUp: setUp,
                                                         reduceFlashing: reduceFlashing)
            #expect(shell.presenter.scene.reducedFlash == reduceFlashing)
            let want: Double = reduceFlashing ? CrystalQuarryBoardScene.glowGainCap
                : CrystalQuarryBoardScene.standardGlowLimit
            #expect(shell.presenter.scene.glowLimit == want)
            CrystalQuarryTest.pin(session, shell, tier: 0)
            let rgba: [UInt8] = try CrystalQuarryTest.still(session, time: CrystalQuarryTest.settledTime(shell))
            let snapshot: CrystalQuarrySceneSnapshot = try #require(shell.presenter.lastSnapshot)
            #expect(shell.presenter.scene.lastWonLight == (reduceFlashing ? 0.5 : 1), "u_won")
            CrystalQuarryTest.checkFrame(rgba, snapshot: snapshot, tier: 0, "Reduce Flashing \(reduceFlashing)")
            stills.append(rgba)
            session.qualityPin = 0
        }
        #expect(stills.count == 2 && stills[0] != stills[1], "the capped glow and blaze draw a dimmer frame")
        let best: CrystalQuarryTier = CrystalQuarryTier.of(0)
        #expect(CrystalQuarryBoardScene.appliedGlowGain(for: best, reduceFlashing: true)
                == CrystalQuarryBoardScene.glowGainCap)
        #expect(CrystalQuarryBoardScene.appliedGlowGain(for: best, reduceFlashing: false)
                == CrystalQuarryBoardScene.glowGain(for: best))
    }
}
#endif
