// PhotonOrchardPacingFlashTests — feature R03-G17-06 T-R03G1706-050 (agent H) (US5; FR-R03G1706-011;
// SC-R03G1706-008 on iOS 27.x; counterexample 3; contracts/interaction.md §What the caller does, steps 2 and 5, and
// contract L1 of R03-G18-06, `DrawnStatePacer`).
//
// testAlternatingPreviewStaysWithinThreeFlashes: a trembling finger on prism 0 of po-001 wants, on every even frame,
// the start setting (the fruit dark) and, on every odd frame, the +1 turn (the level solved), prism 0 selected in both.
// 120 wanted states go through one `DrawnStatePacer(spacing: 10)`; each paced state is drawn by the glowing final
// scene (tier 0, authored camera, standard highlight gain 0.5, the beat running with the frame) at 128 × 128 pixels,
// scale 1, offscreen. The shared `FlashCounter` finds at most 3 flashes per 8 × 8 pixel region in any 60 frames, and
// the largest number is printed (`PROBE pacing-flash …`).
//
// The drawn changes by hand: frame 0 draws the even state. A change needs 10 frames and the other state wanted, so it
// falls on frame 11 (10 wants the drawn one), and after that every 11 frames: 11, 22, …, 110, ten changes. At most
// ⌊59 ÷ 10⌋ + 1 = 6 fall in any 60 frames, which is at most 3 pairs of opposing changes.
//
// The host is destroyed with no leaked GPU object. No clock, no random source, no wall-clock assertion.
#if os(iOS)
import Foundation
import PhotonOrchardCore
import UIKit
import VisualCoreEffects
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
import XCTest
@testable import PhotonOrchardExperience
@testable import PhotonOrchardScene

@MainActor
final class PhotonOrchardPacingFlashTests: XCTestCase {
    /// The level whose one +1 turn solves it.
    static let levelID: String = "po-001"
    /// The frames drawn.
    static let frames: Int = 120
    /// The least number of frames between two drawn changes.
    static let spacing: Int = 10
    /// The frames between two drawn changes here: the first odd distance of at least `spacing`.
    static let changeStep: Int = 11
    /// The most changes in a 60-frame window: ⌊59 ÷ 10⌋ + 1.
    static let mostChanges: Int = 6

    func testAlternatingPreviewStaysWithinThreeFlashes() throws {
        typealias Shared = PhotonOrchardLitStillTests
        let curriculum: PhotonOrchardCurriculum = try PhotonOrchardCurriculum.load()
        let entry: PhotonCurriculumEntry = try Shared.entry(Self.levelID, in: curriculum)
        let play: PhotonOrchardPlay = PhotonOrchardPlay(level: entry.level)
        let turn: DialTurn = try XCTUnwrap(DialTurn(control: 0, direction: 1), "a unit turn")
        let turned: PhotonSetting = try XCTUnwrap(PhotonOrchardField.turned(entry.level, play.setting, turn),
                                                  "prism 0 turns by +1")
        XCTAssertEqual(turned, entry.target, "one +1 turn solves \(Self.levelID)")
        let fingerprint: String = entry.level.fingerprint
        let dark: OrchardDrawnState = OrchardDrawnState(levelFingerprint: fingerprint, setting: play.setting,
                                                        selection: .prism(0))
        let solved: OrchardDrawnState = OrchardDrawnState(levelFingerprint: fingerprint, setting: turned,
                                                          selection: .prism(0))

        let final: (scene: EffectScene, drawing: PhotonOrchardLitDrawing) = try Shared.finalScene(
            entry, setting: play.setting, tier: 0)
        let host: RenderHost = try RenderHost(scene: final.scene)
        let gain: Double = OrchardInputSettings.standard.highlightGain
        let edge: Int = Shared.flashSize
        let perSide: Int = edge / Shared.regionSize
        var series: [[Double]] = [[Double]](repeating: [], count: perSide * perSide)
        var pacer: DrawnStatePacer<OrchardDrawnState> = DrawnStatePacer<OrchardDrawnState>(spacing: Self.spacing)
        var last: OrchardDrawnState?
        var changes: [Int] = []
        for frame in 0..<Self.frames {
            let wanted: OrchardDrawnState = frame % 2 == 0 ? dark : solved
            let drawn: OrchardDrawnState = pacer.state(at: frame, wanted: wanted)
            if let last, last != drawn { changes.append(frame) }
            last = drawn
            final.drawing.update(setting: drawn.setting)
            final.drawing.setHighlight(drawn.selection, gain: gain)
            final.drawing.setBeat(frame)
            let time: Double = Double(frame) / 60.0
            let image: StillImage = try host.renderOffscreen(width: edge, height: edge, time: time)
            XCTAssertTrue(image.width == edge && image.height == edge, "frame \(frame): \(image.width) pixels wide")
            let means: [Double] = FlashCounter.regionMeans(rgba: image.rgba, width: image.width,
                                                           height: image.height, region: Shared.regionSize)
            XCTAssertEqual(means.count, series.count, "frame \(frame): the regions")
            for region in 0..<min(means.count, series.count) { series[region].append(means[region]) }
        }
        XCTAssertNil(final.drawing.sceneReason, "\(final.drawing.sceneReason ?? "")")
        XCTAssertNil(final.drawing.codeReason, "\(final.drawing.codeReason ?? "")")
        XCTAssertNil(final.drawing.fallbackReason, "\(final.drawing.fallbackReason ?? "")")
        XCTAssertNil(final.scene.lastError, "\(String(describing: final.scene.lastError))")
        XCTAssertNil(host.lastError, "\(String(describing: host.lastError))")
        Shared.finish(host, "pacing flashes")

        // The drawn changes, against the hand-made list of the file header.
        var expected: [Int] = []
        var next: Int = Self.changeStep
        while next < Self.frames {
            expected.append(next)
            next += Self.changeStep
        }
        XCTAssertEqual(changes, expected, "the frames of the drawn changes")
        var busiest: Int = 0
        for start in 0...(Self.frames - Shared.flashWindow) {
            var inside: Int = 0
            for frame in changes where frame >= start && frame < start + Shared.flashWindow { inside += 1 }
            busiest = max(busiest, inside)
        }
        XCTAssertLessThanOrEqual(busiest, Self.mostChanges, "\(busiest) changes in 60 frames")

        var worst: Int = 0
        var worstRegion: Int = 0
        var widest: Double = 0
        for (region, values) in series.enumerated() {
            XCTAssertEqual(values.count, Self.frames, "region \(region): \(values.count) samples")
            let high: Double = values.max() ?? 0
            let low: Double = values.min() ?? 0
            widest = max(widest, high - low)
            let flashes: Int = FlashCounter.mostInWindow(values, window: Shared.flashWindow, swing: Shared.flashSwing,
                                                         darker: Shared.flashDarker)
            if flashes > worst {
                worst = flashes
                worstRegion = region
            }
        }
        print("PROBE pacing-flash \(worst) region=\(worstRegion) changes=\(changes.count) busiest=\(busiest) "
              + "swing=\(Shared.text(widest))")
        XCTAssertGreaterThan(widest, 0, "the two states draw different pictures")
        XCTAssertLessThanOrEqual(worst, Shared.flashLimit, "region \(worstRegion) flashes \(worst) times in 60 frames")
    }
}
#endif
