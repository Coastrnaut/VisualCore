// Round4ShaderStillsTests — feature R04-F05 T-R04F05-031 (agent D) (FR-R04F05-012; SC-R04F05-008; data-model
// specs/r04-f05-shader-variant-compilation-and-emis/data-model.md §Stills; research D9, D11). Four 128 × 128 stills of
// the shader pieces from the real renderer: `LitProgramSource.table(stages:)` → program cache → `LitPartDrawing` in
// `LitPieceScene` → `RenderHost.renderOffscreen`.
//   - `stages`: three cubes; one keeps the shared vertex stage, two are moved by a stage of their own, one of them
//     coloured through a define. `motion`: three slabs, one at rest, one moved, one twisted.
//   - `dispersion`: a chamfered octahedron that shows the sky behind it with one index per colour; with three equal
//     indices the picture is that of a second program with one ray, which uses the built-in `refract`.
//   - `contours`: lines of equal height on a sphere, drawn near the middle and one even tone towards the rim.
//   - Mask measure of `stages` and `motion`, per colour: drawn = share of the mask's cells with a lit cell within 1
//     (at least 0.95); stray = share of the lit cells outside the mask dilated by 1 (at most 0.02). The mask is the
//     mesh moved by the CPU twin. `ProjectedCoverage.ratios` divides stray by the empty cells, which lets a wrong pose
//     pass, so it is not used. A control is the mask of a wrong pose, which must fail the same measure.
//   - Output: `PROBE round4-still <id> sha256=<hex>` and one line `PROBE round4-measure <id> …`; the PNG goes to
//     `VC_WRITE_STILLS`/<id>.png when that names a folder. No golden pixels: GPU rounding differs.
// Every host is destroyed with no GPU part left and no leaked GPU object. Explicit types, plain loops, no clock.
#if os(iOS)
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreTestSupport
@testable import VisualCoreRendering

/// The mask measure of one colour of a still.
private struct MaskMeasure {
    /// The share of the mask's cells with a lit cell within 1.
    let drawn: Double
    /// The share of the lit cells outside the mask dilated by 1.
    let stray: Double

    /// Whether both limits hold: drawn at least 0.95, stray at most 0.02.
    var passes: Bool { drawn >= 0.95 && stray <= 0.02 }
}

/// The values a still binds; changed between two frames of one scene.
@MainActor
private final class StillValues {
    /// The move of each key.
    var moves: [Int: VertexMotion.Move] = [:]
    /// The twist of each key.
    var twists: [Int: VertexMotion.Twist] = [:]
    /// The flat colour of each key.
    var tones: [Int: SIMD3<Double>] = [:]
    /// The index ratios of the crystal, outside ÷ inside.
    var ratios: SIMD3<Double> = SIMD3<Double>(1, 1, 1)
    /// One pixel in world units on a surface that faces the camera.
    var footprint: Double = 0

    /// Binds what the program of `key` uses.
    func bind(_ key: Int, _ program: ShaderProgram) {
        if let move = moves[key] {
            program.setIfPresent("u_centre", move.centre)
            program.setIfPresent("u_axis", move.axis)
            program.setIfPresent("u_turn", SIMD2<Float>(move.turn))
            program.setIfPresent("u_growth", move.growth)
            program.setIfPresent("u_shift", move.shift)
        }
        if let twist = twists[key] {
            program.setIfPresent("u_centre", twist.centre)
            program.setIfPresent("u_axis", twist.axis)
            program.setIfPresent("u_rate", twist.rate)
        }
        if let tone = tones[key] { program.setIfPresent("u_tone", tone) }
        program.setIfPresent("u_ratios", ratios)
        program.setIfPresent("u_footprint", footprint)
    }
}

@Suite("Round4ShaderStillsTests", .serialized) @MainActor
struct Round4ShaderStillsTests {
    /// The still edge in pixels.
    static let size: Int = 128
    /// A channel above this value is lit; the parts are flat, so a lit channel is 255.
    static let litThreshold: UInt8 = 10

    // MARK: - Texts

    /// A vertex stage that moves its piece; with `STILL_TWIST` it twists it instead.
    static let motionVertex: String = """
    precision highp float;
    #include "vc/motion.glsl"
    layout(location = 0) in vec3 a_position;
    uniform mat4 u_mvp;
    uniform vec3 u_centre;
    uniform vec3 u_axis;
    #ifdef STILL_TWIST
    uniform float u_rate;
    #else
    uniform vec2 u_turn;
    uniform float u_growth;
    uniform vec3 u_shift;
    #endif
    void main() {
    #ifdef STILL_TWIST
        vec3 moved = vc_motionTwist(a_position, u_centre, u_axis, u_rate);
    #else
        vec3 moved = vc_motionMove(a_position, u_centre, u_axis, u_turn, u_growth, u_shift);
    #endif
        gl_Position = u_mvp * vec4(moved, 1.0);
    }

    """

    static let redFragment: String = """
    precision highp float;
    out vec4 color;
    void main() { color = vec4(1.0, 0.0, 0.0, 1.0); }

    """

    /// Green, or blue through the define.
    static let tintFragment: String = """
    precision highp float;
    out vec4 color;
    void main() {
    #ifdef STILL_TINT
        color = vec4(0.0, 0.0, float(STILL_TINT), 1.0);
    #else
        color = vec4(0.0, 1.0, 0.0, 1.0);
    #endif
    }

    """

    static let toneFragment: String = """
    precision highp float;
    uniform vec3 u_tone;
    out vec4 color;
    void main() { color = vec4(u_tone, 1.0); }

    """

    /// The grey sky behind the crystal: zenith 0.1, horizon 0.9, ground 0.05, no dusk, no sun light, night 1.
    static let skyText: String = """
    precision highp float;
    #include "vc/disperse.glsl"
    #include "vc/sky.glsl"
    in vec3 v_normal;
    in vec3 v_toViewer;
    uniform vec3 u_ratios;
    out vec4 color;
    float grey(vec3 ray) {
        return vc_sky(ray, vec3(0.0, 1.0, 0.0), vec3(0.1), vec3(0.9), vec3(0.05), vec3(0.0), vec3(1.0), vec3(0.0),
                      vec3(0.01, 0.0, 1.0)).r;
    }

    """

    /// One ray per channel; the values are written as they are, without sRGB encoding.
    static let crystalFragment: String = skyText + """
    void main() {
        vec3 red;
        vec3 green;
        vec3 blue;
        vc_dispersedRays(-v_toViewer, v_normal, u_ratios, red, green, blue);
        color = vec4(grey(red), grey(green), grey(blue), 1.0);
    }

    """

    /// One ray by the built-in `refract`, which entering glass never returns zero.
    static let oneRayFragment: String = skyText + """
    void main() {
        vec3 i = normalize(-v_toViewer);
        vec3 n = normalize(v_normal);
        if (dot(n, i) > 0.0) { n = -n; }
        color = vec4(vec3(grey(refract(i, n, u_ratios.g))), 1.0);
    }

    """

    /// Lines at every 0.2 of height with half width 0.02; the footprint grows as the surface turns away. With
    /// `STILL_FACING` the picture is the facing angle's cosine in red and full blue instead.
    static let contourFragment: String = """
    precision highp float;
    #include "vc/contour.glsl"
    in vec3 v_normal;
    in vec3 v_toViewer;
    in vec3 v_world;
    uniform float u_footprint;
    out vec4 color;
    void main() {
        float facing = dot(normalize(v_normal), normalize(v_toViewer));
    #ifdef STILL_FACING
        color = vec4(max(facing, 0.0), 0.0, 1.0, 1.0);
    #else
        color = vec4(vec3(vc_contour(v_world.y, 0.2, 0.02, u_footprint / max(facing, 0.05))), 1.0);
    #endif
    }

    """

    // MARK: - Meshes, camera, drawing

    /// `mesh` with every position mapped by `move`; the normals stay, no still of a moved piece is lit.
    static func mapped(_ mesh: Mesh, _ move: (SIMD3<Double>) -> SIMD3<Double>) -> Mesh {
        var out: Mesh = mesh
        for i in 0..<mesh.positions.count {
            let p: Vec3 = mesh.positions[i]
            let q: SIMD3<Double> = move(SIMD3<Double>(p.x, p.y, p.z))
            out.positions[i] = Vec3(q.x, q.y, q.z)
        }
        return out
    }

    /// The fixed camera for the box around `meshes` as drawn: yaw −0.6, pitch 0.35, distance 3.0 × half its diagonal.
    static func camera(_ meshes: [Mesh]) throws -> OrbitCamera {
        let box: MeshBounds = try Mesh.merged(meshes).bounds
        let centre: Vec3 = try #require(box.center)
        let radius: Double = try #require(box.radius)
        return OrbitCamera(target: centre, distance: 3.0 * radius, yaw: -0.6, pitch: 0.35, fovY: Double.pi / 3)
    }

    /// Builds the table of `stages` and hands a function that draws pieces in one frame to `body`; then checks that
    /// nothing is left.
    private static func draw(_ id: String, stages: [LitProgramStage], camera: OrbitCamera, values: StillValues,
                             _ body: (_ frame: ([LitPart<Int>]) throws -> StillImage) throws -> Void) throws {
        let table: [Int: LitProgramSource] = try LitProgramSource.table(stages: stages)
        var order: [Int] = []
        for stage in stages { order.append(stage.program) }
        let scene: LitPieceScene = LitPieceScene(
            label: "round4-\(id)", camera: camera, order: order,
            programs: { (programClass: Int) -> LitProgramSource in
                LitProgramSource.lookup(table, classIndex: programClass, game: "round-four still",
                                        vertex: LitProgramUniforms.vertex, vertexName: "still.vert",
                                        fragmentName: "still.frag")
            },
            uniforms: { (key: Int, _: Int, program: ShaderProgram) in values.bind(key, program) })
        let host: RenderHost = try RenderHost(scene: scene)
        defer {
            host.destroy()
            #expect(scene.gpuParts == 0, "\(id): teardown released the parts")
            #expect(host.resources.stats.leaked == 0, "\(id): leaked GPU objects")
        }
        try body { (pieces: [LitPart<Int>]) throws -> StillImage in
            scene.show(pieces)
            let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
            #expect(scene.gpuParts == pieces.count, "\(id)")
            return image
        }
    }

    /// Prints the still's probe line and writes its PNG when a folder is named.
    static func publish(_ image: StillImage, id: String) throws {
        _ = try StillProbe.publish(image, probe: "round4-still", id: id, folder: RegressionFixtures.stillsFolder)
    }

    // MARK: - Mask measure

    /// The cells of `image` whose `channel` is lit.
    static func lit(_ image: StillImage, channel: Int) -> [Bool] {
        var cells: [Bool] = [Bool](repeating: false, count: size * size)
        for y in 0..<size {
            for x in 0..<size where image.pixel(x: x, y: y)[channel] > litThreshold { cells[y * size + x] = true }
        }
        return cells
    }

    /// The measure of the file header for the lit cells of one colour against the mask of `mesh`.
    private static func measure(_ lit: [Bool], _ mesh: Mesh, _ camera: OrbitCamera) -> MaskMeasure {
        let mask: ProjectedCoverage = ProjectedCoverage.mask([mesh], viewProjection: camera.viewProjection(aspect: 1),
                                                             size: size)
        let near: ProjectedCoverage = ProjectedCoverage(size: size, cells: lit).dilated(radius: 1)
        let grown: ProjectedCoverage = mask.dilated(radius: 1)
        var masked: Int = 0
        var reached: Int = 0
        var drawn: Int = 0
        var outside: Int = 0
        for p in 0..<(size * size) {
            if mask.cells[p] {
                masked += 1
                if near.cells[p] { reached += 1 }
            }
            if lit[p] {
                drawn += 1
                if !grown.cells[p] { outside += 1 }
            }
        }
        // An empty mask or picture proves nothing, so it fails both limits.
        guard masked > 0, drawn > 0 else { return MaskMeasure(drawn: 0, stray: 1) }
        return MaskMeasure(drawn: Double(reached) / Double(masked), stray: Double(outside) / Double(drawn))
    }

    /// Checks each colour of `image` against its mesh as the twin moves it, and each control against the same cells.
    private static func checkMasks(_ id: String, _ image: StillImage, _ camera: OrbitCamera, moved: [Mesh],
                                   controls: [(channel: Int, name: String, mesh: Mesh)]) {
        var text: String = "PROBE round4-measure \(id)"
        for channel in 0..<moved.count {
            let result: MaskMeasure = measure(lit(image, channel: channel), moved[channel], camera)
            #expect(result.passes, "\(id) colour \(channel): drawn \(result.drawn) stray \(result.stray)")
            text += " \(channel)=\(result.drawn)/\(result.stray)"
        }
        for control in controls {
            let result: MaskMeasure = measure(lit(image, channel: control.channel), control.mesh, camera)
            #expect(!result.passes, "\(id) colour \(control.channel): the \(control.name) mask must fail: \(result)")
            text += " \(control.name)-\(control.channel)=\(result.drawn)/\(result.stray)"
        }
        print(text)
    }

    // MARK: - Stills

    @Test func stages() throws {
        let tint: DefineSet = try DefineSet(["STILL_TINT": "1"])
        let stages: [LitProgramStage] = [
            LitProgramStage(program: 0, vertex: LitProgramUniforms.vertex, vertexName: "still-shared.vert",
                            fragment: Self.redFragment, fragmentName: "still-red.frag"),
            LitProgramStage(program: 1, vertex: Self.motionVertex, vertexName: "still-motion.vert",
                            fragment: Self.tintFragment, fragmentName: "still-tint.frag"),
            LitProgramStage(program: 2, vertex: Self.motionVertex, vertexName: "still-motion.vert",
                            fragment: Self.tintFragment, fragmentName: "still-tint.frag", defines: tint),
        ]
        let values: StillValues = StillValues()
        var parts: [LitPart<Int>] = []
        var rest: [Mesh] = []
        var moved: [Mesh] = []
        for index in 0..<3 {
            let centre: SIMD3<Double> = SIMD3<Double>(2 * Double(index) - 2, 0, 0)
            let cube: Mesh = Self.mapped(Mesh.cube()) { $0 + centre }
            parts.append(LitPart<Int>(key: index, mesh: cube, programClass: index))
            rest.append(cube)
            if index == 0 {
                moved.append(cube)
                continue
            }
            let move: VertexMotion.Move = try VertexMotion.Move(
                centre: centre, axis: SIMD3<Double>(0, 0, 1), angle: 0.7, shift: SIMD3<Double>(0, 0.6, 0))
            values.moves[index] = move
            moved.append(Self.mapped(cube) { move.position($0) })
        }
        let camera: OrbitCamera = try Self.camera(moved)
        try Self.draw("stages", stages: stages, camera: camera, values: values) { frame in
            let image: StillImage = try frame(parts)
            Self.checkMasks("stages", image, camera, moved: moved,
                            controls: [(channel: 1, name: "rest", mesh: rest[1]),
                                       (channel: 2, name: "rest", mesh: rest[2])])
            try Self.publish(image, id: "stages")
        }
    }

    @Test func dispersion() throws {
        var octahedron: ExactPolytope = try ExactPolytope(boxMin: (-4, -4, -4), boxMax: (4, 4, 4))
        let signs: [Int32] = [1, -1]
        for sx in signs {
            for sy in signs {
                for sz in signs { octahedron = try octahedron.clipped(by: try HalfSpace(a: sx, b: sy, c: sz, d: 4)) }
            }
        }
        let crystal: Mesh = PolytopeMeshes.mesh(try PolytopeMeshes.chamfered(octahedron, depth: 1))
        let stages: [LitProgramStage] = [
            LitProgramStage(program: 0, vertex: LitProgramUniforms.vertex, vertexName: "still-shared.vert",
                            fragment: Self.crystalFragment, fragmentName: "still-crystal.frag"),
            LitProgramStage(program: 1, vertex: LitProgramUniforms.vertex, vertexName: "still-shared.vert",
                            fragment: Self.oneRayFragment, fragmentName: "still-one-ray.frag"),
        ]
        let values: StillValues = StillValues()
        let camera: OrbitCamera = try Self.camera([crystal])
        try Self.draw("dispersion", stages: stages, camera: camera, values: values) { frame in
            values.ratios = SIMD3<Double>(1 / 1.50, 1 / 1.52, 1 / 1.54)
            let image: StillImage = try frame([LitPart<Int>(key: 0, mesh: crystal, programClass: 0)])
            values.ratios = SIMD3<Double>(repeating: 1 / 1.52)
            let equal: StillImage = try frame([LitPart<Int>(key: 0, mesh: crystal, programClass: 0)])
            let single: StillImage = try frame([LitPart<Int>(key: 0, mesh: crystal, programClass: 1)])
            var split: Int = 0
            var worst: Int = 0
            for p in 0..<(Self.size * Self.size) {
                let i: Int = p * 4
                if abs(Int(image.rgba[i]) - Int(image.rgba[i + 2])) >= 8 { split += 1 }
                for c in 0..<3 { worst = max(worst, abs(Int(equal.rgba[i + c]) - Int(single.rgba[i + c]))) }
            }
            // The darkest tone is the ground's 0.05, or 13/255, so every pixel of the crystal counts as lit.
            let shape: MaskMeasure = Self.measure(Self.lit(single, channel: 0), crystal, camera)
            print("PROBE round4-measure dispersion split=\(split) equal=\(worst) 0=\(shape.drawn)/\(shape.stray)")
            #expect(split >= 40, "\(split) pixels show a colour split of at least 8/255")
            #expect(shape.passes, "the crystal is drawn: \(shape)")
            #expect(worst <= 1, "three equal ratios are one ray: \(worst)/255")
            try Self.publish(image, id: "dispersion")
        }
    }

    @Test func contours() throws {
        let sphere: Mesh = Mesh.uvSphere(radius: 1)
        let facing: DefineSet = try DefineSet(["STILL_FACING": "1"])
        let stages: [LitProgramStage] = [
            LitProgramStage(program: 0, vertex: LitProgramUniforms.vertex, vertexName: "still-shared.vert",
                            fragment: Self.contourFragment, fragmentName: "still-contour.frag"),
            LitProgramStage(program: 1, vertex: LitProgramUniforms.vertex, vertexName: "still-shared.vert",
                            fragment: Self.contourFragment, fragmentName: "still-contour.frag", defines: facing),
        ]
        let values: StillValues = StillValues()
        let camera: OrbitCamera = try Self.camera([sphere])
        values.footprint = 2 * camera.distance * tan(Double.pi / 6) / Double(Self.size)
        #expect(abs(values.footprint - 0.0469) < 1e-4, "one pixel is \(values.footprint)")
        try Self.draw("contours", stages: stages, camera: camera, values: values) { frame in
            let image: StillImage = try frame([LitPart<Int>(key: 0, mesh: sphere, programClass: 0)])
            let angles: StillImage = try frame([LitPart<Int>(key: 0, mesh: sphere, programClass: 1)])
            var bright: Int = 0
            var dark: Int = 0
            for y in 48..<80 {
                let tone: UInt8 = image.pixel(x: 64, y: y).x
                if tone > 230 { bright += 1 }
                if tone < 25 { dark += 1 }
            }
            #expect(bright >= 4, "\(bright) pixels of the middle column lie on a line")
            #expect(dark >= 4, "\(dark) pixels of the middle column lie between lines")

            // The rim: where the surface turns away (facing at most 0.4) the footprint is over half a spacing.
            var rim: Int = 0
            var lowest: Int = 255
            var highest: Int = 0
            for y in 0..<Self.size {
                for x in 0..<Self.size {
                    let angle: SIMD4<UInt8> = angles.pixel(x: x, y: y)
                    guard angle.z == 255, angle.x <= 102 else { continue }
                    let tone: Int = Int(image.pixel(x: x, y: y).x)
                    rim += 1
                    lowest = min(lowest, tone)
                    highest = max(highest, tone)
                }
            }
            print("PROBE round4-measure contours bright=\(bright) dark=\(dark) rim=\(rim) tones=\(lowest)…\(highest)")
            #expect(rim >= 100, "the rim has \(rim) pixels")
            #expect(highest - lowest <= 2, "the rim's tones are \(lowest) … \(highest)")
            #expect(abs(lowest - 179) <= 2, "2 · halfWidth ÷ spacing + ½ = 0.7, not \(lowest)/255")
            try Self.publish(image, id: "contours")
        }
    }

    /// A slab 0.8 × 2 × 0.2 centred at (`x`, 0, 0): 16 stacked walls without caps.
    static func slab(_ x: Double) throws -> Mesh {
        var walls: [Mesh] = []
        for k in 0..<16 {
            let low: Double = -1 + 0.125 * Double(k)
            let high: Double = low + 0.125
            var lower: [Vec3] = []
            var upper: [Vec3] = []
            for corner in [SIMD2<Double>(-0.4, -0.1), SIMD2<Double>(-0.4, 0.1), SIMD2<Double>(0.4, 0.1),
                           SIMD2<Double>(0.4, -0.1)] {
                lower.append(Vec3(x + corner.x, low, corner.y))
                upper.append(Vec3(x + corner.x, high, corner.y))
            }
            walls.append(try Mesh.loft(lower: lower, upper: upper, closed: true))
        }
        return try Mesh.merged(walls)
    }

    @Test func motion() throws {
        let twisted: DefineSet = try DefineSet(["STILL_TWIST": "1"])
        let stages: [LitProgramStage] = [
            LitProgramStage(program: 0, vertex: Self.motionVertex, vertexName: "still-motion.vert",
                            fragment: Self.toneFragment, fragmentName: "still-tone.frag"),
            LitProgramStage(program: 1, vertex: Self.motionVertex, vertexName: "still-motion.vert",
                            fragment: Self.toneFragment, fragmentName: "still-tone.frag", defines: twisted),
        ]
        let rest: [Mesh] = [try Self.slab(-1.4), try Self.slab(0), try Self.slab(1.4)]
        let move: VertexMotion.Move = try VertexMotion.Move(
            axis: SIMD3<Double>(0, 0, 1), angle: 1, growth: 0.8, shift: SIMD3<Double>(0, 0.3, 0))
        let pivot: SIMD3<Double> = SIMD3<Double>(1.4, 0, 0)
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let twist: VertexMotion.Twist = try VertexMotion.Twist(centre: pivot, axis: up, rate: Double.pi / 4)
        let counter: VertexMotion.Twist = try VertexMotion.Twist(centre: pivot, axis: up, rate: -Double.pi / 4)
        let values: StillValues = StillValues()
        values.moves = [0: try VertexMotion.Move(), 1: move]
        values.twists = [2: twist]
        values.tones = [0: SIMD3<Double>(1, 0, 0), 1: SIMD3<Double>(0, 1, 0), 2: SIMD3<Double>(0, 0, 1)]
        let moved: [Mesh] = [rest[0], Self.mapped(rest[1]) { move.position($0) },
                             Self.mapped(rest[2]) { twist.position($0) }]
        let countered: Mesh = Self.mapped(rest[2]) { counter.position($0) }
        let camera: OrbitCamera = try Self.camera(moved)
        try Self.draw("motion", stages: stages, camera: camera, values: values) { frame in
            var parts: [LitPart<Int>] = []
            for index in 0..<3 {
                parts.append(LitPart<Int>(key: index, mesh: rest[index], programClass: index == 2 ? 1 : 0))
            }
            let image: StillImage = try frame(parts)
            Self.checkMasks("motion", image, camera, moved: moved,
                            controls: [(channel: 1, name: "rest", mesh: rest[1]),
                                       (channel: 2, name: "rest", mesh: rest[2]),
                                       (channel: 2, name: "counter", mesh: countered)])
            try Self.publish(image, id: "motion")
        }
    }
}
#endif
