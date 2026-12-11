// TwistSessionReframeTests — feature R03-G08-06 T-R03G0806-003 (agent A) (research D8, lift M1; contract
// specs/r03-g08-06-touch-and-spatial-interaction/contracts/interaction.md §VisualCoreScenes). The shared re-frame of a
// twist-control session equals the body Bessel Fountain, Gradient Locksmith and Harmonic Archipelago each kept
// (`framer.reframe(session.orbit, viewport:, pointersDown: !session.pointers.isEmpty)`, then `rebuild(orbit:)`), kept
// here as the reference: a declined re-frame leaves the orbit unchanged, a pointer down leaves it unchanged, otherwise
// the gesture is rebuilt over the framer's orbit with the same step travel. The three framers stand in for the three
// games' authored level bounds (VisualCore tests cannot import the games; the games' own tests pin their levels),
// each at a portrait, a square and a landscape viewport, from the authored and from a moved orbit. Fixed inputs,
// plain loops and explicit types (CI type-check rule); no randomness, no wall-clock asserts.
import Foundation
import Testing
import VisualCoreMath
@testable import VisualCoreScenes

@Suite struct TwistSessionReframeTests {
    private typealias Session = TwistControlSession<Int>

    /// Stand-ins for three authored level bounds (centre, radius).
    private static let bounds: [(centre: Vec3, radius: Double)] = [
        (Vec3(0, 1.25, 0), 3.5),
        (Vec3(0.5, -0.25, 1), 2.25),
        (Vec3(-1, 0, 0.75), 6),
    ]
    private static let viewports: [Vec2] = [Vec2(390, 844), Vec2(600, 600), Vec2(844, 390)]
    private static let stepTravel: Double = 24

    /// The games' copy before the lift, the oracle.
    private func referenceReframe(_ session: inout Session, framer: inout SphereFramer, viewport: Vec2) {
        guard let orbit = framer.reframe(session.orbit, viewport: viewport,
                                         pointersDown: !session.pointers.isEmpty) else { return }
        session.rebuild(orbit: orbit)
    }

    private func pointer(_ id: Int, _ phase: PointerPhase, _ location: Vec2, _ time: Double) -> PointerEvent {
        PointerEvent(id: id, phase: phase, location: location, timestamp: time)
    }

    /// A one-finger drag on empty space (it orbits), lifted.
    private func orbitDrag(_ session: inout Session, viewport: Vec2) {
        let start: Vec2 = Vec2(150, 150)
        var point: Vec2 = start
        _ = session.handle(pointer(1, .began, start, 0), viewport: viewport, usable: true, ended: false,
                           target: { () -> TwistTarget<Int> in .empty })
        for index in 1...6 {
            point = start + Vec2(10 * Double(index), 5 * Double(index))
            _ = session.handle(pointer(1, .moved, point, 0.01 * Double(index)), viewport: viewport, usable: true,
                               ended: false, target: { () -> TwistTarget<Int> in .empty })
        }
        _ = session.handle(pointer(1, .ended, point, 0.1), viewport: viewport, usable: true, ended: false,
                           target: { () -> TwistTarget<Int> in .empty })
        session.settle()
    }

    @Test func equalsTheGamesBodyAtEveryViewport() {
        for entry in Self.bounds {
            for moved in [false, true] {
                var framer: SphereFramer = SphereFramer(centre: entry.centre, radius: entry.radius)
                var session: Session = Session(orbit: framer.initialOrbit, stepTravel: Self.stepTravel)
                if moved { orbitDrag(&session, viewport: Self.viewports[2]) }
                var oracleFramer: SphereFramer = framer
                var oracle: Session = session
                for viewport in Self.viewports {
                    session.reframe(framer: &framer, viewport: viewport)
                    referenceReframe(&oracle, framer: &oracleFramer, viewport: viewport)
                    #expect(session.orbit == oracle.orbit, "radius \(entry.radius) moved \(moved) at \(viewport)")
                    #expect(framer == oracleFramer, "the framed aspect at \(viewport)")
                    #expect(session.gesture.stepTravel == Self.stepTravel, "the step travel is kept")
                }
            }
        }
    }

    @Test func aDeclinedReframeChangesNothing() {
        for entry in Self.bounds {
            var framer: SphereFramer = SphereFramer(centre: entry.centre, radius: entry.radius)
            var session: Session = Session(orbit: framer.initialOrbit, stepTravel: Self.stepTravel)
            orbitDrag(&session, viewport: Self.viewports[1])
            let before: BoundedOrbit = session.orbit
            let declined: [Vec2] = [Vec2(844, 390), Vec2(500, 0), Vec2(Double.nan, 400), Vec2(400, Double.infinity)]
            for viewport in declined {
                session.reframe(framer: &framer, viewport: viewport)
                #expect(session.orbit == before, "declined at \(viewport)")
                #expect(framer.framedAspect == nil)
            }
        }
    }

    @Test func aPointerDownChangesNothing() {
        for entry in Self.bounds {
            var framer: SphereFramer = SphereFramer(centre: entry.centre, radius: entry.radius)
            var session: Session = Session(orbit: framer.initialOrbit, stepTravel: Self.stepTravel)
            _ = session.handle(pointer(1, .began, Vec2(100, 100), 0), viewport: Self.viewports[0], usable: true,
                               ended: false, target: { () -> TwistTarget<Int> in .empty })
            let before: BoundedOrbit = session.orbit
            session.reframe(framer: &framer, viewport: Self.viewports[0])
            #expect(session.orbit == before)
            #expect(framer.framedAspect == nil, "the framer did not record the portrait aspect")
            #expect(session.pointers == [1], "the touch is kept")
        }
    }

    @Test func otherwiseTheGestureIsRebuiltOverTheFramersOrbit() throws {
        for entry in Self.bounds {
            var framer: SphereFramer = SphereFramer(centre: entry.centre, radius: entry.radius)
            var probe: SphereFramer = framer
            var session: Session = Session(orbit: framer.initialOrbit, stepTravel: Self.stepTravel)
            let reframed: BoundedOrbit? = probe.reframe(session.orbit, viewport: Self.viewports[0], pointersDown: false)
            let wanted: BoundedOrbit = try #require(reframed)
            session.reframe(framer: &framer, viewport: Self.viewports[0])
            #expect(session.orbit == wanted)
            #expect(framer == probe)
            #expect(session.gesture.stepTravel == Self.stepTravel)
        }
    }
}
