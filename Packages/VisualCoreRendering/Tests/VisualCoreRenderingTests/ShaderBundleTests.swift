// ShaderBundleTests — feature 012 T-A01-104: the VisualCore GLSL library ships with the package and every include
// compiles (alone and together, thanks to include guards) on the real ANGLE compiler.
import XCTest
import VisualCoreShaderSource
@testable import VisualCoreRendering

@MainActor
final class ShaderBundleTests: XCTestCase {
    static let includes = ["vc/hash.glsl", "vc/noise.glsl", "vc/palette.glsl", "vc/sdf.glsl", "vc/color.glsl", "vc/field.glsl",
                           "vc/clue.glsl", "vc/spectral.glsl",   // feature 210 (R02-F10) T-R02F10-005, -006
                           "vc/sdfshape.glsl",   // feature 211 (R02-F11) T-R02F11-006
                           "vc/sky.glsl",   // feature 218 (R02-F18) T-R02F18-005
                           "vc/surface.glsl",   // R03-F05 T-R03F05-004
                           "vc/clue3d.glsl",   // R03-F08 T-R03F08-009
                           "vc/lighting.glsl",   // R03-G02-05 T-R03G0205-006
                           "vc/hue.glsl",   // R03-G03-05 T-R03G0305-006
                           "vc/hueclue.glsl",   // R03-G03-07 T-R03G0307-007
                           "vc/wave.glsl",   // R03-G04-05 T-R03G0405-006
                           "vc/fit.glsl",   // R03-G04-05 T-R03G0405-034
                           "vc/radial.glsl",   // R03-G05-05 T-R03G0505-005
                           "vc/code.glsl",   // R03-G06-05 T-R03G0605-005
                           "vc/glass.glsl",   // R03-G06-05 T-R03G0605-040
                           "vc/highlight.glsl",   // R03-G06-06 T-R03G0606-007
                           "vc/saturate.glsl",   // R03-G08-06 lift M7
                           "vc/glassfilm.glsl",   // R03-G10-05 T-R03G1005-030
                           "vc/lamp.glsl",   // R03-G16-05 lift (clarify Q6)
                           "vc/level.glsl",   // R03-G17-05 lift (clarify Q1)
                           "vc/ghosttrail.glsl",   // R03-G20-05 lift (T-R03G2005-009)
                           "vc/disperse.glsl", "vc/contour.glsl", "vc/motion.glsl",
                           "vc/peak.glsl"]   // R04-F05 T-R04F05-009

    func testLibraryIsBundled() {
        XCTAssertEqual(Set(ShaderBundle.visualCoreLibrary.keys), Set(Self.includes))
        let bundle = ShaderBundle(files: ["a.frag": "void main() {}", "b.glsl": "float b() { return 1.0; }"])
        XCTAssertEqual(bundle.names, ["a.frag", "b.glsl"])
        XCTAssertNil(bundle.source("vc/hash.glsl"), "library includes are not app files")
        for name in Self.includes { XCTAssertTrue(bundle.library.contains(name), name) }
    }

    func testEveryIncludeCompilesAloneAndTogether() throws {
        var bodies: [String: String] = [:]
        for name in Self.includes {
            bodies[name] = "precision highp float;\n#include \"\(name)\"\nout vec4 color;\nvoid main() { color = vec4(1.0); }\n"
        }
        bodies["all"] = "precision highp float;\n" + (Self.includes + Self.includes).map { "#include \"\($0)\"" }.joined(separator: "\n") + """

        in vec2 v_uv;
        out vec4 color;
        void main() {
            float n = vc_fbm(v_uv * 4.0, 5, 2.0, 0.5) + vc_valueNoise(v_uv) + vc_hash21(v_uv);
            float d = vc_smoothUnion(vc_sdSphere(vec3(v_uv, 0.0), 0.5), vc_sdBox(vec3(v_uv, 0.0), vec3(0.2)), 0.1) + vc_sdTorus(vec3(v_uv, 0.0), vec2(0.3, 0.1));
            color = vec4(vc_srgbEncode(vc_palette(n) + vc_srgbDecode(vec3(d))), 1.0);
        }
        """
        let bundle = ShaderBundle(files: [:])
        var failures: [String] = []
        let host = try RenderHost(scene: ProbeScene(setup: { ctx in
            for (name, body) in bodies {
                do { ctx.resources.release(try ctx.resources.program(vertex: FullScreenShaderScene.vertexSource, fragment: body,
                                                                      library: bundle.library, fragmentName: "probe-\(name.replacingOccurrences(of: "/", with: "-")).frag")) }
                catch { failures.append("\(name): \(error)") }
            }
        }))
        host.view.frame = CGRect(x: 0, y: 0, width: 8, height: 8)
        host.view.layoutIfNeeded()
        _ = host.renderOneFrame(present: false)
        host.destroy()
        XCTAssertEqual(failures, [])
    }
}
