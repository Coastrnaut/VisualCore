// MemoryWarningObserverTests — feature R03-G04-05 T-R03G0405-036 and T-037: the shared memory-warning observer runs
// its action once per warning while started and never after stop; the unlit fallback keeps the reason texts the
// round-three lit drawings reported.
import UIKit
import XCTest
@testable import VisualCoreRendering

@MainActor
final class MemoryWarningObserverTests: XCTestCase {
    private func warn() {
        NotificationCenter.default.post(name: UIApplication.didReceiveMemoryWarningNotification, object: nil)
    }

    func testAWarningRunsTheActionOnceAndAStoppedObserverNever() {
        let observer = MemoryWarningObserver()
        var calls = 0
        warn()
        XCTAssertEqual(calls, 0)
        observer.start { calls += 1 }
        observer.start { calls += 100 }
        XCTAssertTrue(observer.isObserving)
        warn()
        XCTAssertEqual(calls, 1, "one observer, the first action")
        observer.stop()
        observer.stop()
        XCTAssertFalse(observer.isObserving)
        warn()
        XCTAssertEqual(calls, 1, "a stopped observer never runs")
    }

    func testUnlitFallbackReasons() throws {
        struct Refused: Error {}
        var results: [(Bool, String)] = []
        let scene = ProbeScene(setup: { ctx in
            let good = UnlitFallback.start(ProbeScene(), reason: "lit failed", context: ctx)
            let bad = UnlitFallback.start(ProbeScene(setup: { _ in throw Refused() }), reason: "lit failed",
                                          context: ctx)
            let none = UnlitFallback.start(ProbeScene?.none, reason: "lit failed", context: ctx)
            results = [(good.scene != nil, good.reason), (bad.scene != nil, bad.reason),
                       (none.scene != nil, none.reason)]
        })
        let host = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: 8, height: 8)
        host.view.layoutIfNeeded()
        defer { host.destroy() }
        XCTAssertEqual(results.count, 3)
        XCTAssertTrue(results[0].0)
        XCTAssertEqual(results[0].1, "lit failed")
        XCTAssertFalse(results[1].0)
        XCTAssertEqual(results[1].1, "lit failed; unlit: Refused()")
        XCTAssertFalse(results[2].0)
        XCTAssertEqual(results[2].1, "lit failed")
    }
}
