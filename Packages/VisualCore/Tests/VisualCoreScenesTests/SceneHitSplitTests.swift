// SceneHitSplitTests — feature R03-G07-06 T-R03G0706-003 (agent A) (research D8, lift L1; contract
// specs/r03-g07-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). `isUpper` at, just
// below and just above the split (the boundary is upper), only y read, NaN false; `upper` returns `fallbackUpper` for
// a fallback hit and `isUpper` otherwise; and the rule equals Harmonic Archipelago's `isCrown` body
// (`point.y >= anchor.y + 0.04`, copied below since VisualCore tests cannot import the game) on a table of anchors and
// points at, below and above each split, infinite heights included. Fixed inputs only, plain loops and explicit types.
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

/// Harmonic Archipelago's crown split above the anchor (`HarmonicArchipelagoPicking.crownSplit`).
private let archipelagoCrownSplit: Double = 0.04

/// Harmonic Archipelago's `isCrown` comparison for an island in range, copied verbatim.
private func archipelagoIsCrown(_ point: Vec3, anchorY: Double) -> Bool {
    point.y >= anchorY + archipelagoCrownSplit
}

@Suite struct SceneHitSplitTests {
    @Test func theBoundaryIsUpper() {
        let height: Double = 0.37
        #expect(SceneHitSplit.isUpper(Vec3(0, height, 0), at: height))
        #expect(SceneHitSplit.isUpper(Vec3(0, height.nextUp, 0), at: height))
        #expect(!SceneHitSplit.isUpper(Vec3(0, height.nextDown, 0), at: height))
        #expect(SceneHitSplit.isUpper(Vec3(4, 2, -3), at: height))
        #expect(!SceneHitSplit.isUpper(Vec3(4, -2, -3), at: height))
        #expect(SceneHitSplit.isUpper(Vec3(0, 0, 0), at: 0))
        #expect(SceneHitSplit.isUpper(Vec3(0, -0.0, 0), at: 0))
    }

    @Test func onlyYIsRead() {
        #expect(SceneHitSplit.isUpper(Vec3(.nan, 1, .infinity), at: 0.5))
        #expect(!SceneHitSplit.isUpper(Vec3(.infinity, 0, .nan), at: 0.5))
    }

    @Test func nanIsLower() {
        #expect(!SceneHitSplit.isUpper(Vec3(0, .nan, 0), at: 0))
        #expect(!SceneHitSplit.isUpper(Vec3(0, 1, 0), at: .nan))
        #expect(!SceneHitSplit.isUpper(Vec3(0, .nan, 0), at: .nan))
    }

    @Test func infinitiesCompareAsArchipelagoDoes() {
        // The documented IEEE comparison (Archipelago's isCrown): +∞ is above, −∞ below any finite height.
        #expect(SceneHitSplit.isUpper(Vec3(0, .infinity, 0), at: 1))
        #expect(!SceneHitSplit.isUpper(Vec3(0, -.infinity, 0), at: 1))
        #expect(SceneHitSplit.isUpper(Vec3(0, 1, 0), at: -.infinity))
        #expect(!SceneHitSplit.isUpper(Vec3(0, 1, 0), at: .infinity))
    }

    @Test func fallbackHitsTakeTheGamesControl() {
        let below: Vec3 = Vec3(0, -1, 0)
        let above: Vec3 = Vec3(0, 1, 0)
        #expect(SceneHitSplit.upper(point: below, meshFallback: true, at: 0, fallbackUpper: true))
        #expect(!SceneHitSplit.upper(point: above, meshFallback: true, at: 0, fallbackUpper: false))
        #expect(SceneHitSplit.upper(point: Vec3(0, .nan, 0), meshFallback: true, at: 0, fallbackUpper: true))
        #expect(SceneHitSplit.upper(point: above, meshFallback: false, at: 0, fallbackUpper: false))
        #expect(!SceneHitSplit.upper(point: below, meshFallback: false, at: 0, fallbackUpper: true))
    }

    @Test func equalsArchipelagoIsCrownOnATable() {
        let anchors: [Double] = [-0.3, 0, 0.12, 0.5, 1.75, -2.25]
        var checked: Int = 0
        for anchorY in anchors {
            let height: Double = anchorY + archipelagoCrownSplit
            let ys: [Double] = [height, height.nextDown, height.nextUp, anchorY, anchorY + 0.08, height - 0.001,
                                height + 0.001, anchorY - 1, anchorY + 1, .nan, .infinity, -.infinity]
            for y in ys {
                for x in [-1.5, 0.0, 2.25] {
                    let point: Vec3 = Vec3(x, y, -x)
                    let crown: Bool = archipelagoIsCrown(point, anchorY: anchorY)
                    #expect(SceneHitSplit.isUpper(point, at: height) == crown)
                    // A ray hit ignores the fallback control (passed as the opposite answer here).
                    #expect(SceneHitSplit.upper(point: point, meshFallback: false, at: height,
                                                fallbackUpper: !crown) == crown)
                    checked += 1
                }
            }
        }
        #expect(checked == 216)
    }
}
