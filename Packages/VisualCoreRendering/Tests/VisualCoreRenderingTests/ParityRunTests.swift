// ParityRunTests — feature R03-G05-05 T-R03G0505-035 (agent I) (CLAUDE.md rule 13): `ParityRun.draw` draws every
// item's `ParityScene` on one 64 × 64 point host in order, hands each frame (drawn flag, scene and host errors, RGBA8
// pixels and size) to the inspection, and returns 0 leaked GPU objects after destroying the host. Three flat colours
// prove the scene is replaced between items (each frame holds its own colour on every pixel); a fragment that does
// not compile gives a scene error and a black frame without stopping the run; an inspection that throws ends the run
// with that error after the remaining items are skipped; no items draw nothing. `ParityFrame.issues` names what went
// wrong. Plain loops, explicit types.
import XCTest
@testable import VisualCoreRendering

@MainActor
final class ParityRunTests: XCTestCase {
    /// Points per side of the host view (the games' grid).
    static let side: Int = 64

    /// The error an inspection throws to end a run.
    struct Stop: Error, Equatable {}

    /// A fragment writing the flat colour `rgb` (each 0 … 255 divided by 255) with alpha 1; alpha is
    /// min(1, u_resolution.x), so the scene's `u_resolution` stays active and is bound without a warning.
    static func flat(_ rgb: SIMD3<Int>) -> String {
        """
        precision highp float;
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            color = vec4(\(Double(rgb.x)) / 255.0, \(Double(rgb.y)) / 255.0, \(Double(rgb.z)) / 255.0,
                         min(1.0, u_resolution.x));
        }
        """
    }

    /// The scene of a colour item, with no extra uniforms.
    static func scene(_ rgb: SIMD3<Int>) -> ParityScene {
        ParityScene(fragment: flat(rgb), name: "parity-run-\(rgb.x)-\(rgb.y)-\(rgb.z).frag",
                    setUniforms: { (_: ShaderProgram) -> Void in })
    }

    /// The pixels of `frame` whose RGB differs from `rgb` by more than 1 in some channel.
    static func offPixels(_ frame: ParityFrame, _ rgb: SIMD3<Int>) -> Int {
        var off: Int = 0
        var i: Int = 0
        while i + 3 < frame.pixels.count {
            for c in 0..<3 where abs(Int(frame.pixels[i + c]) - rgb[c]) > 1 {
                off += 1
                break
            }
            i += 4
        }
        return off
    }

    func testEveryItemIsDrawnOnOneHostInOrder() throws {
        let colours: [SIMD3<Int>] = [SIMD3<Int>(255, 0, 0), SIMD3<Int>(0, 128, 0), SIMD3<Int>(10, 20, 250)]
        var seen: [SIMD3<Int>] = []
        let leaked: Int = try ParityRun.draw(colours, side: Self.side, scene: { (rgb: SIMD3<Int>) -> ParityScene in
            Self.scene(rgb)
        }, inspect: { (rgb: SIMD3<Int>, frame: ParityFrame) -> Void in
            seen.append(rgb)
            XCTAssertTrue(frame.issues.isEmpty, "\(rgb): \(frame.issues)")
            XCTAssertTrue(frame.drawn, "\(rgb): drawn")
            XCTAssertNil(frame.sceneError, "\(rgb)")
            XCTAssertNil(frame.hostError, "\(rgb)")
            XCTAssertGreaterThanOrEqual(frame.width * frame.height, Self.side * Self.side, "\(rgb): covers the grid")
            XCTAssertEqual(frame.pixels.count, frame.width * frame.height * 4, "\(rgb): RGBA8")
            XCTAssertEqual(Self.offPixels(frame, rgb), 0, "\(rgb): every pixel holds the item's colour")
        })
        XCTAssertEqual(seen, colours, "inspected once per item, in order")
        XCTAssertEqual(leaked, 0, "no leaked GPU object after destroy")
    }

    func testABrokenFragmentGivesASceneErrorAndABlackFrame() throws {
        let items: [Int] = [0, 1, 2]
        var errors: [String?] = []
        var blackOff: Int = -1
        let leaked: Int = try ParityRun.draw(items, side: Self.side, scene: { (item: Int) -> ParityScene in
            if item == 1 {
                return ParityScene(fragment: "precision highp float;\nout vec4 color;\nvoid main() { color = ; }\n",
                                   name: "parity-run-broken.frag", setUniforms: { (_: ShaderProgram) -> Void in })
            }
            return Self.scene(SIMD3<Int>(200, 200, 200))
        }, inspect: { (item: Int, frame: ParityFrame) -> Void in
            errors.append(frame.sceneError)
            if item == 1 { blackOff = Self.offPixels(frame, SIMD3<Int>(0, 0, 0)) }
            if item == 2 { XCTAssertEqual(Self.offPixels(frame, SIMD3<Int>(200, 200, 200)), 0, "the run goes on") }
        })
        XCTAssertEqual(errors.count, 3)
        XCTAssertNil(errors[0])
        XCTAssertNotNil(errors[1], "the broken fragment is named")
        XCTAssertNil(errors[2])
        XCTAssertEqual(blackOff, 0, "the broken scene clears to black")
        XCTAssertEqual(leaked, 0)
    }

    func testAThrowingInspectionEndsTheRun() {
        let items: [Int] = [0, 1, 2]
        var inspected: Int = 0
        XCTAssertThrowsError(try ParityRun.draw(items, side: Self.side, scene: { (_: Int) -> ParityScene in
            Self.scene(SIMD3<Int>(0, 0, 255))
        }, inspect: { (item: Int, _: ParityFrame) -> Void in
            inspected += 1
            if item == 1 { throw Stop() }
        })) { (error: Error) in
            XCTAssertTrue(error is Stop, "the inspection's error is rethrown: \(error)")
        }
        XCTAssertEqual(inspected, 2, "the items after the throw are not drawn")
    }

    func testNoItemsDrawNothing() throws {
        var inspected: Int = 0
        let leaked: Int = try ParityRun.draw([Int](), side: Self.side, scene: { (_: Int) -> ParityScene in
            Self.scene(SIMD3<Int>(0, 0, 0))
        }, inspect: { (_: Int, _: ParityFrame) -> Void in
            inspected += 1
        })
        XCTAssertEqual(inspected, 0)
        XCTAssertEqual(leaked, 0)
    }

    func testIssuesNameEachFault() {
        let good: ParityFrame = ParityFrame(drawn: true, sceneError: nil, hostError: nil, pixels: [], width: 0,
                                            height: 0)
        XCTAssertEqual(good.issues, [])
        let bad: ParityFrame = ParityFrame(drawn: false, sceneError: "x.frag:1: error", hostError: .contextLost,
                                           pixels: [], width: 0, height: 0)
        XCTAssertEqual(bad.issues, ["frame not drawn", "x.frag:1: error", "host: contextLost"])
    }
}
