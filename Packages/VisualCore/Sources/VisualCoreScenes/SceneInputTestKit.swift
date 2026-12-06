// SceneInputTestKit.swift — feature R03-G06-06 T-R03G0606-039 (agent S) (CLAUDE.md rule 13). The pure input-test
// support the six round-three input tests (Gradient Locksmith, Color Alchemy Spires, Prism Symphony, Harmonic
// Archipelago, Ripple Clockwork, Harmonic Helix) each kept privately, lifted with the same arithmetic in the same
// order so every synthetic event, sampled point and probe line stays bit-identical:
//   - `ScenePointerScript`: one-pointer scripts (pointer id 1, one move per 1/60 s from `t0`, `t0 + i / 60`): a drag
//     by a fixed step, a straight drag to an end point, a twist tangential about a `RingTwist` centre in the
//     direction of positive travel (its summed travel returned too), and a tap (down, up 0.05 s later);
//   - `PickableSampling.points(of:in:limit:)`: the world points of one pickable (tube or ribbon samples, mesh
//     vertices, none for any other shape), at most `limit`, evenly strided from the middle of the first stride;
//   - `SceneOutputLog`: the list of outputs an input view handed to its output handler, in order.
// Test support (rule R5): compiled only with `DEBUG` or `VISUALCORE_AUTOMATION`, never in a Release app. Pure and
// deterministic: no clock, no randomness, no UIKit.
#if DEBUG || VISUALCORE_AUTOMATION
import VisualCoreMath

/// Synthetic one-pointer event scripts of the input tests (see the file header).
///
/// Range: every event has pointer id ``pointerID``; move i (1 … moves) is stamped `t0 + i / 60`, the up (when
/// released) `t0 + (moves + 1) / 60`. Cost: O(moves). Deterministic.
public enum ScenePointerScript {
    /// The pointer id of every scripted event: 1.
    public static let pointerID: Int = 1
    /// The event rate of a script, events per second: 60.
    public static let rate: Double = 60
    /// The time from down to up of ``tap(at:t0:)``, seconds: 0.05.
    public static let tapHold: Double = 0.05

    /// A drag: down at `start` at `t0`, `moves` moves of `step` each (view points), then up at the last point (no up
    /// when `release` is false).
    ///
    /// Precondition: `moves` ≥ 1. Range: any finite points and times. Cost: O(moves). Deterministic.
    public static func drag(from start: Vec2, step: Vec2, moves: Int, t0: Double = 1,
                            release: Bool = true) -> [PointerEvent] {
        precondition(moves >= 1, "ScenePointerScript needs at least one move")
        var events: [PointerEvent] = [PointerEvent(id: pointerID, phase: .began, location: start, timestamp: t0)]
        var p: Vec2 = start
        for i in 1...moves {
            p = Vec2(p.x + step.x, p.y + step.y)
            events.append(PointerEvent(id: pointerID, phase: .moved, location: p, timestamp: t0 + Double(i) / rate))
        }
        if release {
            events.append(PointerEvent(id: pointerID, phase: .ended, location: p,
                                       timestamp: t0 + Double(moves + 1) / rate))
        }
        return events
    }

    /// A straight drag: down at `start` at `t0`, `moves` evenly spaced moves to `end` (move i at
    /// `start + (end − start) · i / moves`), then up at `end` (no up when `release` is false).
    ///
    /// Precondition: `moves` ≥ 1. Range: any finite points and times. Cost: O(moves). Deterministic.
    public static func drag(from start: Vec2, to end: Vec2, moves: Int, t0: Double,
                            release: Bool = true) -> [PointerEvent] {
        precondition(moves >= 1, "ScenePointerScript needs at least one move")
        var events: [PointerEvent] = [PointerEvent(id: pointerID, phase: .began, location: start, timestamp: t0)]
        for i in 1...moves {
            let f: Double = Double(i) / Double(moves)
            let p: Vec2 = Vec2(start.x + (end.x - start.x) * f, start.y + (end.y - start.y) * f)
            events.append(PointerEvent(id: pointerID, phase: .moved, location: p, timestamp: t0 + Double(i) / rate))
        }
        if release {
            events.append(PointerEvent(id: pointerID, phase: .ended, location: end,
                                       timestamp: t0 + Double(moves + 1) / rate))
        }
        return events
    }

    /// A twist: down at `start` at `t0`, `moves` moves of `arc` view points each, tangential about `twist.centre`
    /// and turned to the direction of positive `twist.travel`, then up at the last point (no up when `release` is
    /// false); with the summed travel of the moves. Without a twist (nil) it is the drag of step (`arc`, 0) and the
    /// travel is 0.
    ///
    /// A finger at the centre moves along the tangent of a 1e-9 radius. Precondition: `moves` ≥ 1. Range: any finite
    /// input. Cost: O(moves). Deterministic.
    public static func twist(from start: Vec2, twist: RingTwist?, arc: Double, moves: Int, t0: Double = 1,
                             release: Bool = true) -> (events: [PointerEvent], travel: Double) {
        guard let twist else {
            return (drag(from: start, step: Vec2(arc, 0), moves: moves, t0: t0, release: release), 0)
        }
        precondition(moves >= 1, "ScenePointerScript needs at least one move")
        var events: [PointerEvent] = [PointerEvent(id: pointerID, phase: .began, location: start, timestamp: t0)]
        var p: Vec2 = start
        var travel: Double = 0
        for i in 1...moves {
            let rx: Double = p.x - twist.centre.x
            let ry: Double = p.y - twist.centre.y
            let length: Double = max((rx * rx + ry * ry).squareRoot(), 1e-9)
            var delta: Vec2 = Vec2(-ry / length * arc, rx / length * arc)
            if twist.travel(at: p, delta: delta) < 0 { delta = Vec2(-delta.x, -delta.y) }
            travel += twist.travel(at: p, delta: delta)
            p = Vec2(p.x + delta.x, p.y + delta.y)
            events.append(PointerEvent(id: pointerID, phase: .moved, location: p, timestamp: t0 + Double(i) / rate))
        }
        if release {
            events.append(PointerEvent(id: pointerID, phase: .ended, location: p,
                                       timestamp: t0 + Double(moves + 1) / rate))
        }
        return (events, travel)
    }

    /// A tap at `point`: down at `t0`, up ``tapHold`` seconds later at the same point.
    ///
    /// Range: any finite point and time. Cost: O(1). Deterministic.
    public static func tap(at point: Vec2, t0: Double) -> [PointerEvent] {
        [PointerEvent(id: pointerID, phase: .began, location: point, timestamp: t0),
         PointerEvent(id: pointerID, phase: .ended, location: point, timestamp: t0 + tapHold)]
    }
}

/// The world points of a pickable that the input tests project to find a view point picking it.
///
/// Cost: O(limit) after the lookup. Deterministic.
public enum PickableSampling {
    /// The world points of the first pickable named `id` in `pickables`: its tube or ribbon samples or its mesh
    /// vertices (none for any other shape or when no pickable has the id); when there are more than `limit`, every
    /// (count ÷ limit)-th point from index count ÷ (2 · limit), at most `limit` of them.
    ///
    /// Precondition: `limit` ≥ 1. Range: 0 … `limit` points. Cost: O(n + limit) for n pickables. Deterministic.
    public static func points(of id: Int, in pickables: [Pickable], limit: Int) -> [Vec3] {
        precondition(limit >= 1, "PickableSampling needs a positive limit")
        var all: [Vec3] = []
        for pickable in pickables where pickable.id == id {
            switch pickable.shape {
            case .tube(let samples, _): all = samples.positions
            case .ribbon(let samples, _): all = samples.positions
            case .mesh(let mesh): all = mesh.positions
            default: all = []
            }
            break
        }
        guard all.count > limit else { return all }
        var out: [Vec3] = []
        let stride: Int = all.count / limit
        var i: Int = all.count / (2 * limit)
        while i < all.count && out.count < limit {
            out.append(all[i])
            i += stride
        }
        return out
    }
}

/// Collects every output an input view hands to its output handler, in order (test only).
///
/// Cost: O(1) amortised per output. Deterministic.
@MainActor
public final class SceneOutputLog<Output> {
    /// The outputs received so far, oldest first.
    public var outputs: [Output] = []

    /// An empty log.
    public init() {}

    /// Appends `output`. Cost: O(1) amortised.
    public func record(_ output: Output) {
        outputs.append(output)
    }
}
#endif
