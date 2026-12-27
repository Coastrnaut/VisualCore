// WavefrontWeaverReachTests+Controller — feature R03-G18-06 T-R03G1806-029 (agent J) (FR-R03G1806-001, 002;
// research D6). The one reach test that needs the controller. It is installed with the controller (T-R03G1806-048), the
// rest of the suite before it (T-R03G1806-047).
import Dispatch
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import WavefrontWeaverCore
@testable import WavefrontWeaverScene

extension WavefrontWeaverReachTests {
    /// The action of step `move` at `tick`.
    static func action(_ move: WeaveMove, tick: Int) -> WavefrontWeaverAction {
        switch move {
        case .move(let source, let axis): return .move(source: "s\(source)", axis: axis.rawValue, tick: tick)
        case .turn(let turn): return .turn(source: "s\(turn.control)", direction: turn.direction, tick: tick)
        }
    }

    /// What the controller answered, gathered from the worker threads under a lock.
    final class HoldBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var right: Int = 0
        private var wrong: [String] = []

        /// Counts a right touch, or notes `failure`.
        func add(_ failure: String?) {
            lock.lock()
            defer { lock.unlock() }
            if let failure { wrong.append(failure) } else { right += 1 }
        }

        var result: (right: Int, wrong: [String]) {
            lock.lock()
            defer { lock.unlock() }
            return (right, wrong.sorted())
        }
    }

    /// One touch-down of the real controller at every point of `phoneSweep` holds the control the pick gave there, and
    /// sends nothing.
    @Test func touchReachesItsControl() throws {
        let found: [Reach] = try Self.phoneSweep.get().found
        let levels: Int = try Self.cases.get().count
        let box: HoldBox = HoldBox()
        DispatchQueue.concurrentPerform(iterations: levels) { (index: Int) in
            do {
                try Self.touch(level: index, found.filter { $0.level == index }, box)
            } catch {
                box.add("level \(index): \(error)")
            }
        }
        let result: (right: Int, wrong: [String]) = box.result
        print("PROBE ww-reach controller 390x844 \(result.right) of \(found.count)")
        #expect(result.wrong.isEmpty, "\(result.wrong)")
        #expect(result.right == found.count)
        // 991 pairs with one control, 25 with two.
        #expect(result.right == 1_041)
    }

    /// Plays level `index` along its stored solution and touches the points of each state.
    static func touch(level index: Int, _ points: [Reach], _ box: HoldBox) throws {
        let stored: Case = try cases.get()[index]
        let moves: [WeaveMove] = try entries.get()[index].moves
        let cache: WavefrontSceneCache = WavefrontSceneCache(level: stored.level)
        let camera: OrbitCamera = View(start: stored.start, viewport: phone).camera
        var play: WavefrontWeaverPlay = WavefrontWeaverPlay(level: stored.level)
        for step in 0..<stored.states.count {
            if step > 0 { _ = try play.apply(action(moves[step - 1], tick: step)).get() }
            guard play.state == stored.states[step] else {
                throw FixtureError.missing("state \(step) of \(stored.level.id)")
            }
            let snapshot: Snapshot = try cache.snapshot(state: play.state, tier: lowest)
            for reach in points where reach.state == step {
                let name: String = "\(stored.level.id) state \(step): \(reach.control)"
                var controller: WavefrontWeaverInteraction = WavefrontWeaverInteraction(
                    level: stored.level, snapshot: stored.start, aspect: phone.x / phone.y)
                guard controller.camera == camera else {
                    box.add(name + " with another camera")
                    continue
                }
                let down: PointerEvent = PointerEvent(id: 1, phase: .began, location: reach.point, timestamp: 1)
                let output: WeaveInteractionOutput = controller.handle(down, viewport: phone, snapshot: snapshot,
                                                                       play: play, tick: step + 1)
                let isHeld: Bool = controller.session.source == reach.control && output.actions.isEmpty
                box.add(isHeld ? nil : name + " not held")
            }
        }
    }
}
