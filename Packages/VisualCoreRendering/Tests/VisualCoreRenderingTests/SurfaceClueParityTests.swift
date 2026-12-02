// SurfaceClueParityTests — feature R03-F08 T-R03F08-009 (US5; FR-R03F08-009; SC-R03F08-006; spec clarification Q3):
// vc/clue3d.glsl equals the CPU twin SurfaceClue. Following SurfaceShaderParityTests, a 64 × 64 grid of cells derives
// each cell's object-space position and normal from its (x, y) by a formula shared by the shader and the twin: the
// four quadrants use an x-, y- and z-dominant normal and a diagonal x/y tie, so every projection is exercised. Four
// (shape, pattern) pairs render one frame each; every GPU byte is compared with round(twin × 255) within 2. The
// difference frame draws 4 flat z-facing faces, one clue each, and every pair of faces differs in at least 10% of
// their aligned pixels (coverage thresholded at 0.5). Each frame prints one
// `PROBE surface-clue… <runtime> 64x64 sha256=<hex>` line and is attached; no GPU object is left after destroy.
import CryptoKit
import Foundation
import UIKit
import VisualCoreParameters
import XCTest
@testable import VisualCoreRendering

@MainActor
final class SurfaceClueParityTests: XCTestCase {
    /// Cells per side.
    static let grid: Int = 64
    /// The largest allowed difference between the GPU byte and the rounded CPU value.
    static let toleranceBytes: Int = 2
    /// The clue cell size in object-space units.
    static let cellSize: Double = 0.5
    /// The soft-edge half width in clue-cell units.
    static let antialias: Double = 0.05
    /// The object-space scale of the parity positions; chosen so that no sample's q / cell lies within 0.003 of an
    /// integer, where float and double could wrap to opposite cell edges.
    static let positionScale: Double = 1.23
    /// The smallest fraction of aligned pixels in which two faces of the difference frame must differ.
    static let minimumDifference: Double = 0.10
    /// The (shape, pattern) pairs of the parity frames.
    static let parityPairs: [(ClueShape, CluePattern)] = [
        (.circle, .solid), (.triangle, .stripes), (.hexagon, .dots), (.star, .crosshatch),
    ]
    /// The (shape, pattern) pairs of the difference frame's faces, in face order (bottom left, bottom right, top
    /// left, top right).
    static let facePairs: [(ClueShape, CluePattern)] = [
        (.circle, .solid), (.square, .stripes), (.triangle, .dots), (.plus, .crosshatch),
    ]

    // MARK: - Shared formulas

    /// The object-space position of cell (x, y): scale · (u, v, 0.37 + 0.6 u − 0.4 v), u and v the cell centre in
    /// −1…1.
    static func position(_ x: Int, _ y: Int) -> SIMD3<Double> {
        let u: Double = (Double(x) + 0.5) / Double(grid) * 2 - 1
        let v: Double = (Double(y) + 0.5) / Double(grid) * 2 - 1
        return positionScale * SIMD3<Double>(u, v, 0.37 + 0.6 * u - 0.4 * v)
    }

    /// The normal of cell (x, y): bottom left x dominant, bottom right y dominant, top left z dominant, top right a
    /// diagonal tie of x and y (x wins).
    static func normal(_ x: Int, _ y: Int) -> SIMD3<Double> {
        if y < grid / 2 { return x < grid / 2 ? SIMD3<Double>(1, 0.2, 0.1) : SIMD3<Double>(0.1, 1, 0.2) }
        return x < grid / 2 ? SIMD3<Double>(0.2, 0.1, 1) : SIMD3<Double>(-0.7, 0.7, 0.3)
    }

    /// The parity fragment: the GLSL form of `position` and `normal`, coverage written to every channel.
    static func parityFragment(shape: ClueShape, pattern: CluePattern) -> String {
        """
        precision highp float;
        #include "vc/clue3d.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 cell = floor(gl_FragCoord.xy * \(Double(grid)) / u_resolution);
            vec2 uv = (cell + 0.5) / \(Double(grid)) * 2.0 - 1.0;
            vec3 pos = \(positionScale) * vec3(uv, 0.37 + 0.6 * uv.x - 0.4 * uv.y);
            vec3 n;
            if (cell.y < \(Double(grid / 2))) {
                n = cell.x < \(Double(grid / 2)) ? vec3(1.0, 0.2, 0.1) : vec3(0.1, 1.0, 0.2);
            } else {
                n = cell.x < \(Double(grid / 2)) ? vec3(0.2, 0.1, 1.0) : vec3(-0.7, 0.7, 0.3);
            }
            float c = vc_clueSurface(pos, n, \(cellSize), \(shape.rawValue), \(pattern.rawValue), \(antialias));
            color = vec4(c, c, c, 1.0);
        }
        """
    }

    /// The difference fragment: the surface splits into 2 × 2 faces; each face is a flat z-facing surface at
    /// z = 0.37 whose local position runs 0…1 (two clue cells per side) and carries the clue of `facePairs`.
    static func differenceFragment() -> String {
        var branches: [String] = []
        for (index, pair) in facePairs.enumerated() {
            let keyword: String = index == 0 ? "if" : "else if"
            branches.append("    \(keyword) (face == \(index)) { shape = \(pair.0.rawValue); "
                            + "pattern = \(pair.1.rawValue); }")
        }
        return """
        precision highp float;
        #include "vc/clue3d.glsl"
        uniform vec2 u_resolution;
        out vec4 color;
        void main() {
            vec2 uv = gl_FragCoord.xy / u_resolution * 2.0;
            vec2 corner = floor(uv);
            vec2 local = uv - corner;
            int face = int(corner.y) * 2 + int(corner.x);
            int shape = 0;
            int pattern = 0;
        \(branches.joined(separator: "\n"))
            float c = vc_clueSurface(vec3(local, 0.37), vec3(0.0, 0.0, 1.0), \(cellSize), shape, pattern,
                                     \(antialias));
            color = vec4(c, c, c, 1.0);
        }
        """
    }

    // MARK: - Rendering

    /// Renders `fragment` into a 64 × 64 point view, checks for no compile error and no leak after destroy, and returns
    /// the RGBA8 pixels (bottom row first) with the surface size.
    func render(_ fragment: String, name: String) throws -> (pixels: [UInt8], width: Int, height: Int) {
        let scene: FullScreenShaderScene = FullScreenShaderScene(fragment: fragment, fragmentName: name,
                                                                 bundle: ShaderBundle(files: [:]))
        let host: RenderHost = try RenderHost(scene: scene)
        host.view.frame = CGRect(x: 0, y: 0, width: Self.grid, height: Self.grid)
        host.view.layoutIfNeeded()
        XCTAssertTrue(host.renderOneFrame(present: false), name)
        XCTAssertNil(scene.errorMessage, name)
        let pixels: [UInt8] = host.readPixels()
        let (w, h) = host.pixelSize
        host.destroy()
        XCTAssertEqual(host.resources.stats.leaked, 0, "\(name): leaked GPU objects")
        XCTAssertGreaterThanOrEqual(w * h, Self.grid * Self.grid, name)
        XCTAssertEqual(pixels.count, w * h * 4, name)
        return (pixels, w, h)
    }

    /// The lowercase hex SHA-256 of `bytes`.
    static func sha256(_ bytes: [UInt8]) -> String {
        SHA256.hash(data: Data(bytes)).map { String(format: "%02x", $0) }.joined()
    }

    /// Prints the frame's PROBE line and attaches its RGBA8 pixels.
    func probe(_ key: String, pixels: [UInt8]) {
        let runtime: String = UIDevice.current.systemVersion
        let attachment: XCTAttachment = XCTAttachment(data: Data(pixels), uniformTypeIdentifier: "public.data")
        attachment.name = "\(key)-frame"
        attachment.lifetime = .keepAlways
        add(attachment)
        print("PROBE \(key) \(runtime) \(Self.grid)x\(Self.grid) sha256=\(Self.sha256(pixels))")
    }

    /// The byte round(clamp(v, 0, 1) × 255).
    static func byte(_ v: Double) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }

    // MARK: - Parity

    /// Four frames, one per pair of `parityPairs`: every pixel of the 64 × 64 cell grid (4096 sample points, all three
    /// projections and the tie) equals round(SurfaceClue.coverage × 255) within 2 per channel.
    func testSurfaceClueMatchesTwin() throws {
        var overall: Int = 0
        for (shape, pattern) in Self.parityPairs {
            let name: String = "surface-clue-\(shape.rawValue)-\(pattern.rawValue)"
            let (pixels, w, h) = try render(Self.parityFragment(shape: shape, pattern: pattern), name: name + ".frag")
            guard w > 0, h > 0, pixels.count == w * h * 4 else {
                XCTFail("\(name): no pixels")
                continue
            }
            var table: [Int] = [Int](repeating: 0, count: Self.grid * Self.grid)
            for cy in 0..<Self.grid {
                for cx in 0..<Self.grid {
                    let c: Double = SurfaceClue.coverage(position: Self.position(cx, cy), normal: Self.normal(cx, cy),
                                                         cell: Self.cellSize, shape: shape, pattern: pattern,
                                                         antialias: Self.antialias)
                    table[cy * Self.grid + cx] = Self.byte(c)
                }
            }
            var worst: Int = 0
            for y in 0..<h {
                let cy: Int = Int(((Double(y) + 0.5) * Double(Self.grid) / Double(h)).rounded(.down))
                for x in 0..<w {
                    let cx: Int = Int(((Double(x) + 0.5) * Double(Self.grid) / Double(w)).rounded(.down))
                    let want: Int = table[cy * Self.grid + cx]
                    let i: Int = (y * w + x) * 4
                    for c in 0..<3 { worst = max(worst, abs(Int(pixels[i + c]) - want)) }
                }
            }
            print("SurfaceClueParityTests \(shape) × \(pattern): max error \(worst)/255 over "
                  + "\(Self.grid * Self.grid) cells")
            XCTAssertLessThanOrEqual(worst, Self.toleranceBytes, "\(shape) × \(pattern)")
            overall = max(overall, worst)
            probe(name, pixels: pixels)
        }
        print("SurfaceClueParityTests parity: \(Self.parityPairs.count) frames, max error \(overall)/255")
    }

    // MARK: - Difference

    /// One frame of 4 faces: each face matches the twin within 2 per pixel at its local position, and every pair of
    /// faces differs in at least 10% of the aligned pixels of their coverage masks (byte ≥ 128).
    func testFourClueFacesDifferPairwise() throws {
        let (pixels, w, h) = try render(Self.differenceFragment(), name: "surface-clue-faces.frag")
        guard w > 0, h > 0, pixels.count == w * h * 4 else { return XCTFail("no pixels") }
        XCTAssertEqual(w % 2, 0, "even surface width")
        XCTAssertEqual(h % 2, 0, "even surface height")
        let halfW: Int = w / 2, halfH: Int = h / 2
        var masks: [[Bool]] = [[Bool]](repeating: [], count: Self.facePairs.count)
        var worst: Int = 0
        for face in 0..<Self.facePairs.count {
            let (shape, pattern) = Self.facePairs[face]
            let x0: Int = (face % 2) * halfW, y0: Int = (face / 2) * halfH
            var mask: [Bool] = []
            mask.reserveCapacity(halfW * halfH)
            for ly in 0..<halfH {
                for lx in 0..<halfW {
                    let local: SIMD3<Double> = SIMD3<Double>((Double(lx) + 0.5) / Double(halfW),
                                                             (Double(ly) + 0.5) / Double(halfH), 0.37)
                    let want: Int = Self.byte(SurfaceClue.coverage(position: local, normal: SIMD3<Double>(0, 0, 1),
                                                                   cell: Self.cellSize, shape: shape,
                                                                   pattern: pattern, antialias: Self.antialias))
                    let value: Int = Int(pixels[((y0 + ly) * w + x0 + lx) * 4])
                    worst = max(worst, abs(value - want))
                    mask.append(value >= 128)
                }
            }
            masks[face] = mask
            let inked: Int = mask.filter { $0 }.count
            print("SurfaceClueParityTests face \(face) \(shape) × \(pattern): \(inked)/\(mask.count) px inked")
        }
        XCTAssertLessThanOrEqual(worst, Self.toleranceBytes, "faces match the twin")
        var pairs: Int = 0
        for a in 0..<masks.count {
            for b in (a + 1)..<masks.count {
                var differing: Int = 0
                for i in 0..<masks[a].count where masks[a][i] != masks[b][i] { differing += 1 }
                let fraction: Double = masks[a].isEmpty ? 0 : Double(differing) / Double(masks[a].count)
                print("SurfaceClueParityTests faces \(a) and \(b): \(String(format: "%.3f", fraction)) differ")
                XCTAssertGreaterThanOrEqual(fraction, Self.minimumDifference, "faces \(a) and \(b)")
                pairs += 1
            }
        }
        XCTAssertEqual(pairs, 6)
        print("SurfaceClueParityTests difference: max error \(worst)/255")
        probe("surface-clue", pixels: pixels)
    }
}
