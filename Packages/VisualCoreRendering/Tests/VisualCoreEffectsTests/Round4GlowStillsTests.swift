// Round4GlowStillsTests — feature R04-F05 T-R04F05-032 (agent C) (FR-R04F05-012; SC-R04F05-008; data-model.md §Stills 5
// and 6; research D10). Two 128 × 128 stills of the glow from the real renderer, off screen: a red, a blue and a yellow
// tube in flat colour, drawn by `LitPieceScene` inside an `EffectScene` that runs the graph of one glow setting, once
// with the luminance key (`glow-luminance`) and once with the peak key (`glow-peak`).
//   - Camera: `OrbitCamera` at the centre of the tubes' common box, 3.0 × its radius away, yaw −0.6, pitch 0.35, field
//     of view 60°. The tubes stand in a row along the camera's own right axis, so they keep their gaps on screen.
//   - Layout, checked on the CPU masks: every tube is 6 to 10 pixels wide and at least 24 pixels from the next. The
//     glow reaches at most 10 pixels, so the ring at 3 to 6 pixels around a tube is lit by that tube alone.
//   - Ring of a tube: its mask dilated by 6 without its mask dilated by 2. Luminance key: every ring pixel of red and
//     blue is 0, the ring mean of yellow is above 8/255. Peak key: all three means are above 8/255 and the hue of each
//     ring is its tube's within 10°. A ring mean is the mean over the ring of the pixel's largest colour byte.
//   - Output: `PROBE round4-still <id> sha256=<hex>`, and one line of measures per tube; the PNG goes to
//     `VC_WRITE_STILLS`/<id>.png when that names a folder. No golden pixels: GPU rounding differs.
// Explicit types, plain loops, no clock, no random source.
#if os(iOS)
import Testing
import VisualCoreEffectsGraph
import VisualCoreMath
import VisualCoreScenes
import VisualCoreTestSupport
@testable import VisualCoreEffects
@testable import VisualCoreRendering

/// One glowing tube: its name, linear colour (each channel 0 or 1, so its sRGB code is the same number) and mesh.
private struct GlowTube {
    let name: String
    let colour: SIMD3<Double>
    let mesh: Mesh
}

/// What the ring of one tube shows.
private struct RingReading {
    /// The largest colour byte of any ring pixel.
    let highest: Int
    /// The mean over the ring of each pixel's largest colour byte.
    let mean: Double
    /// The hue distance of the ring's mean linear colour from the tube's, degrees; nil when the ring is grey or black.
    let hueDistance: Double?
}

@Suite("Round4GlowStillsTests", .serialized) @MainActor
struct Round4GlowStillsTests {
    /// The still edge in pixels.
    static let size: Int = 128
    /// The least mean of a glowing ring, in bytes.
    static let glowLimit: Double = 8
    /// The largest hue distance of a glowing ring from its tube, in degrees.
    static let hueLimit: Double = 10
    /// The camera's angles in radians.
    static let yaw: Double = -0.6
    static let pitch: Double = 0.35

    /// The fragment stage of a tube: one flat colour.
    static let flatFragment: String = """
    precision highp float;
    uniform vec3 u_flat;
    out vec4 color;
    void main() { color = vec4(u_flat, 1.0); }

    """

    // MARK: - Fixtures

    /// The red, blue and yellow tubes, 1 apart along the camera's right axis: 0.56 between the cap
    /// centres and 0.1 in radius, so 6 pixels wide, 25 and more apart, no silhouette edge within a third of a pixel
    /// of a pixel centre.
    private static func tubes() throws -> [GlowTube] {
        let level: OrbitCamera = OrbitCamera(target: Vec3(0, 0, 0), distance: 3, yaw: yaw, pitch: 0)
        let forward: Vec3 = level.eye * (-1.0 / 3.0)
        let right: Vec3 = forward.cross(Vec3(0, 1, 0))
        let table: [(name: String, colour: SIMD3<Double>, place: Double)] = [
            (name: "red", colour: SIMD3<Double>(1, 0, 0), place: -1),
            (name: "blue", colour: SIMD3<Double>(0, 0, 1), place: 0),
            (name: "yellow", colour: SIMD3<Double>(1, 1, 0), place: 1),
        ]
        var tubes: [GlowTube] = []
        for entry in table {
            let centre: Vec3 = right * entry.place
            let mesh: Mesh = try Mesh.capsule(from: centre + Vec3(0, -0.28, 0), to: centre + Vec3(0, 0.28, 0),
                                              radius: 0.1, segments: 8)
            tubes.append(GlowTube(name: entry.name, colour: entry.colour, mesh: mesh))
        }
        return tubes
    }

    /// The fixed camera for the box around `tubes`.
    private static func camera(_ tubes: [GlowTube]) throws -> OrbitCamera {
        var meshes: [Mesh] = []
        for tube in tubes { meshes.append(tube.mesh) }
        let box: MeshBounds = try Mesh.merged(meshes).bounds
        let centre: Vec3 = try #require(box.center)
        let radius: Double = try #require(box.radius)
        return OrbitCamera(target: centre, distance: 3.0 * radius, yaw: yaw, pitch: pitch, fovY: Double.pi / 3)
    }

    /// The first and last column that `mask` covers in the still's middle row, or nil when it covers none there.
    private static func span(_ mask: ProjectedCoverage) -> (first: Int, last: Int)? {
        var first: Int = -1
        var last: Int = -1
        for x in 0..<size where mask[x: x, y: size / 2] {
            if first < 0 { first = x }
            last = x
        }
        return first < 0 ? nil : (first: first, last: last)
    }

    /// The pixels of the ring of `mask`: dilated by 6 without dilated by 2.
    private static func ring(_ mask: ProjectedCoverage) -> [Int] {
        let outer: ProjectedCoverage = mask.dilated(radius: 6)
        let inner: ProjectedCoverage = mask.dilated(radius: 2)
        var pixels: [Int] = []
        for p in 0..<(size * size) where outer.cells[p] && !inner.cells[p] { pixels.append(p) }
        return pixels
    }

    /// The largest colour byte of pixel `p`.
    private static func brightest(_ image: StillImage, _ p: Int) -> Int {
        Int(max(image.rgba[p * 4], max(image.rgba[p * 4 + 1], image.rgba[p * 4 + 2])))
    }

    /// Reads the ring `pixels` of `image` around a tube of `colour`.
    private static func reading(_ image: StillImage, pixels: [Int], colour: SIMD3<Double>) -> RingReading {
        var highest: Int = 0
        var sum: Int = 0
        for p in pixels {
            let value: Int = brightest(image, p)
            highest = max(highest, value)
            sum += value
        }
        let mean: SIMD3<Double> = PixelStatistics.linearMean(image.rgba, pixels: pixels)
        var distance: Double?
        if let measured: Double = HueReading.hue(mean), let wanted: Double = HueReading.hue(colour) {
            distance = HueReading.distance(measured, wanted)
        }
        return RingReading(highest: highest, mean: Double(sum) / Double(max(pixels.count, 1)), hueDistance: distance)
    }

    // MARK: - Drawing

    /// Draws the tubes with the glow measured by `key`, checks layout and tubes, publishes the still `id` and returns
    /// the ring readings in the order red, blue, yellow.
    private static func still(_ id: String, key: GlowKey) throws -> [RingReading] {
        let tubes: [GlowTube] = try tubes()
        let camera: OrbitCamera = try camera(tubes)
        let matrix: Mat4 = camera.viewProjection(aspect: 1)
        var masks: [ProjectedCoverage] = []
        var spans: [(first: Int, last: Int)] = []
        for tube in tubes {
            let mask: ProjectedCoverage = ProjectedCoverage.mask([tube.mesh], viewProjection: matrix, size: size)
            let span: (first: Int, last: Int) = try #require(span(mask), "\(tube.name)")
            let width: Int = span.last - span.first + 1
            #expect(width >= 6 && width <= 10, "\(tube.name) is \(width) pixels wide")
            masks.append(mask)
            spans.append(span)
        }
        for i in 1..<spans.count {
            let gap: Int = spans[i].first - spans[i - 1].last - 1
            #expect(gap >= 24, "\(tubes[i - 1].name) and \(tubes[i].name) are \(gap) pixels apart")
        }

        var pieces: [LitPart<Int>] = []
        var colours: [SIMD3<Float>] = []
        for (index, tube) in tubes.enumerated() {
            pieces.append(LitPart<Int>(key: index, mesh: tube.mesh, programClass: 0))
            colours.append(SIMD3<Float>(Float(tube.colour.x), Float(tube.colour.y), Float(tube.colour.z)))
        }
        let table: [SIMD3<Float>] = colours
        let source: LitProgramSource = LitProgramSource(vertex: LitProgramUniforms.vertex, fragment: flatFragment,
                                                        vertexName: "glow-tube.vert", fragmentName: "glow-tube.frag")
        let content: LitPieceScene = LitPieceScene(
            label: id, camera: camera, order: [0], programs: { (_: Int) -> LitProgramSource in source },
            uniforms: { (piece: Int, _: Int, program: ShaderProgram) -> Void in program.set("u_flat", table[piece]) })
        content.show(pieces)
        // The tubes are emitters above the part cap; 0.25 stands for the cap of ordinary parts.
        let glow: GlowSetting = try GlowSetting(threshold: 0.55, knee: 0.2, intensity: 1, radius: 4, quality: 0,
                                                softStartAbove: 0.25)
        let scene: EffectScene = EffectScene(content: content, graph: glow.graph(reduceFlashing: false, key: key))
        let host: RenderHost = try RenderHost(scene: scene)
        defer {
            #expect(host.destroyCountingLeaks() == 0, "\(id): leaked GPU objects")
            #expect(content.gpuParts == 0, "\(id): teardown released the parts")
        }
        let image: StillImage = try host.renderOffscreen(width: size, height: size, time: 0)
        #expect(scene.lastError == nil, "\(id)")
        #expect(scene.renderer?.failedPasses == [], "\(id)")
        try #require(image.width == size && image.height == size, "\(id)")

        var readings: [RingReading] = []
        for (index, tube) in tubes.enumerated() {
            // The tube itself: its own channels full, the others black, in every pixel at least 1 inside its edge.
            var wrong: Int = 0
            var seen: Int = 0
            let inside: ProjectedCoverage = masks[index].eroded(radius: 1)
            for p in 0..<(size * size) where inside.cells[p] {
                seen += 1
                for channel in 0..<3 where Double(image.rgba[p * 4 + channel]) != tube.colour[channel] * 255 {
                    wrong += 1
                }
            }
            #expect(seen > 40, "\(id) \(tube.name): \(seen) pixels inside")
            #expect(wrong == 0, "\(id) \(tube.name): \(wrong) wrong channels inside the tube")
            let pixels: [Int] = ring(masks[index])
            #expect(pixels.count > 100, "\(id) \(tube.name): \(pixels.count) ring pixels")
            let reading: RingReading = reading(image, pixels: pixels, colour: tube.colour)
            let hue: String = reading.hueDistance.map { "\($0)" } ?? "none"
            print("PROBE round4-ring \(id) \(tube.name) width \(spans[index].last - spans[index].first + 1) "
                  + "pixels \(pixels.count) mean \(reading.mean) highest \(reading.highest) hue-distance \(hue)")
            readings.append(reading)
        }
        try StillProbe.publish(image, probe: "round4-still", id: id, folder: RegressionFixtures.stillsFolder)
        return readings
    }

    // MARK: - Stills

    @Test func glowLuminance() throws {
        let rings: [RingReading] = try Self.still("glow-luminance", key: .luminance)
        try #require(rings.count == 3)
        #expect(rings[0].highest == 0, "red does not glow: \(rings[0].highest)")
        #expect(rings[1].highest == 0, "blue does not glow: \(rings[1].highest)")
        #expect(rings[2].mean > Self.glowLimit, "yellow glows: \(rings[2].mean)")
    }

    @Test func glowPeak() throws {
        let rings: [RingReading] = try Self.still("glow-peak", key: .peak)
        try #require(rings.count == 3)
        let names: [String] = ["red", "blue", "yellow"]
        for (index, name) in names.enumerated() {
            #expect(rings[index].mean > Self.glowLimit, "\(name) glows: \(rings[index].mean)")
            let distance: Double = try #require(rings[index].hueDistance, "\(name) has a hue")
            #expect(distance <= Self.hueLimit, "\(name): \(distance)°")
        }
    }
}
#endif
