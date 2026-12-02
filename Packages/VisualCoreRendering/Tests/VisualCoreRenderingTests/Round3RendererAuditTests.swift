// Round3RendererAuditTests — feature R03-F02 T-R03F02-003, 004, 009 and 010 (FR-R03F02-002, 003, 007;
// SC-R03F02-001, 003, 004, 006; contracts/audit.md). The Round 3 requirement table
// (docs/architecture/renderer-requirements-round3.json, schema 1) is decoded and validated before any host exists; a
// fresh RenderHost's capability report and four pixel probes (depth, additive, half-float, two draw buffers) answer
// every entry. Simulator values are context only (constitution V); device values come from the device campaign.
import CVisualCoreGL
import CryptoKit
import Foundation
import UIKit
import VisualCoreShaderSource
import XCTest
@testable import VisualCoreRendering

@MainActor
final class Round3RendererAuditTests: XCTestCase {

    // MARK: Requirement table

    /// The four Round 3 families, in table order (nonisolated: the table decoder reads it off the main actor).
    nonisolated static let families: [String] = ["Wave mathematics", "Chromatic logic", "Temporal puzzles", "Crystal solids"]

    /// A GPU feature a table entry may require, with the probe that answers it (nil: read from the report).
    enum Feature: String, CaseIterable {
        case depthTarget, additiveBlend, halfFloatTarget, drawBuffers, fragmentHighp, textureSize

        /// The probe a family runs for this feature; `drawBuffers` is checked against the report and also drawn.
        var probe: Probe? {
            switch self {
            case .depthTarget: .depth
            case .additiveBlend: .additive
            case .halfFloatTarget: .halfFloat
            case .drawBuffers: .twoDrawBuffers
            case .fragmentHighp, .textureSize: nil
            }
        }
    }

    /// Why a requirement table was refused (contracts/audit.md); thrown before any report is read.
    enum TableError: Error, Equatable {
        case schema(Int)
        case unknownFamily(String)
        case unknownFeature(String)
        case negativeMinimum(String)
        case duplicate(String)
        case foreignGame(String)
    }

    /// One requirement: a family needs `feature` at `minimum` (1 for a boolean feature, bits, or pixels).
    struct Entry: Decodable, Equatable {
        var family: String
        var feature: String
        var minimum: Int
        var games: [String]
        var reason: String
        var fallback: String?
    }

    /// The decoded and validated Round 3 requirement table (schema 1).
    struct RequirementTable: Decodable {
        var schema: Int
        var round: Int
        var families: [String]
        var entries: [Entry]

        /// The schema number alone, read first so an unknown schema is refused before the rest is decoded.
        private struct Header: Decodable { var schema: Int }

        /// Reads the table at `url` and the Round 3 ids and families of the catalog at `catalog`, then validates.
        static func load(from url: URL, catalog: URL) throws -> RequirementTable {
            try decode(Data(contentsOf: url), catalog: round3Families(catalog: Data(contentsOf: catalog)))
        }

        /// Decodes `data` and refuses an unknown schema, family or feature, a negative minimum, a duplicate
        /// (family, feature) and a game id that is not in `catalog` (Round 3 id → family) or sits under another family.
        static func decode(_ data: Data, catalog: [String: String]) throws -> RequirementTable {
            let header = try JSONDecoder().decode(Header.self, from: data)
            guard header.schema == 1 else { throw TableError.schema(header.schema) }
            let table = try JSONDecoder().decode(RequirementTable.self, from: data)
            for family in table.families where !Round3RendererAuditTests.families.contains(family) {
                throw TableError.unknownFamily(family)
            }
            var seen = Set<String>()
            for entry in table.entries {
                let key = "\(entry.family)/\(entry.feature)"
                guard Round3RendererAuditTests.families.contains(entry.family) else {
                    throw TableError.unknownFamily(entry.family)
                }
                guard Feature(rawValue: entry.feature) != nil else { throw TableError.unknownFeature(entry.feature) }
                guard entry.minimum >= 0 else { throw TableError.negativeMinimum(key) }
                guard seen.insert(key).inserted else { throw TableError.duplicate(key) }
                for game in entry.games where catalog[game] != entry.family {
                    throw TableError.foreignGame(game)
                }
            }
            return table
        }

        /// The catalog's Round 3 experiences (ids starting `r03-`) mapped to their family.
        static func round3Families(catalog data: Data) throws -> [String: String] {
            let root = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let experiences = root?["experiences"] as? [[String: Any]] ?? []
            var result: [String: String] = [:]
            for experience in experiences {
                guard let id = experience["id"] as? String, id.hasPrefix("r03-") else { continue }
                result[id] = experience["family"] as? String ?? ""
            }
            return result
        }
    }

    /// The repository root, found by walking up from this source file to the folder holding the requirement table.
    static func repositoryRoot(file: String = #filePath) throws -> URL {
        var url = URL(fileURLWithPath: file).deletingLastPathComponent()
        for _ in 0..<8 {
            if FileManager.default.fileExists(atPath: url.appendingPathComponent(tablePath).path) { return url }
            url.deleteLastPathComponent()
        }
        throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: tablePath])
    }

    /// The tracked table, relative to the repository root.
    static let tablePath = "docs/architecture/renderer-requirements-round3.json"
    /// The experience catalog, relative to the repository root.
    static let catalogPath = "docs/catalog/experience-catalog.json"

    /// The tracked table and catalog, loaded and validated.
    static func trackedTable() throws -> (table: RequirementTable, catalog: [String: String]) {
        let root = try repositoryRoot()
        let catalog = try RequirementTable.round3Families(catalog: Data(contentsOf: root.appendingPathComponent(catalogPath)))
        let table = try RequirementTable.load(from: root.appendingPathComponent(tablePath),
                                              catalog: root.appendingPathComponent(catalogPath))
        return (table, catalog)
    }

    // MARK: Check

    /// A pixel probe of the audit.
    enum Probe: String, CaseIterable {
        case depth, additive, halfFloat, twoDrawBuffers
    }

    /// A probe's outcome: its frame bytes when it passed, the reason when it failed or could not run.
    enum ProbeOutcome: Equatable {
        case passed([UInt8])
        case failed(String)
        case unavailable(String)
    }

    /// The probe outcomes of one family on one host.
    typealias ProbeResults = [Probe: ProbeOutcome]

    /// One entry's result on one runtime.
    enum CheckResult: Equatable {
        case passed
        case failed(minimum: Int, reported: Int)
        case unanswered
    }

    /// Checks `entry` against the report and the family's probes: `textureSize` reads `maxTextureSize` (0 = absent),
    /// `drawBuffers` `maxDrawBuffers`, `fragmentHighp` `fragmentHighp?.precisionBits`; a probe-backed feature is 1 when
    /// its probe passed, 0 when it failed and unanswered when the probe was unavailable or not run.
    static func check(_ entry: Entry, _ caps: RenderCapabilities, probes: ProbeResults) -> CheckResult {
        let reported: Int?
        switch Feature(rawValue: entry.feature) {
        case .textureSize: reported = caps.maxTextureSize > 0 ? caps.maxTextureSize : nil
        case .drawBuffers: reported = caps.maxDrawBuffers
        case .fragmentHighp: reported = caps.fragmentHighp?.precisionBits
        case .depthTarget: reported = probes[.depth].flatMap(probeValue)
        case .additiveBlend: reported = probes[.additive].flatMap(probeValue)
        case .halfFloatTarget: reported = probes[.halfFloat].flatMap(probeValue)
        case nil: reported = nil
        }
        guard let reported else { return .unanswered }
        return reported >= entry.minimum ? .passed : .failed(minimum: entry.minimum, reported: reported)
    }

    /// 1 for a passed probe, 0 for a failed one, nil for an unavailable one.
    static func probeValue(_ outcome: ProbeOutcome) -> Int? {
        switch outcome {
        case .passed: 1
        case .failed: 0
        case .unavailable: nil
        }
    }

    // MARK: Probes

    /// Probe target edge in pixels.
    static let size = 64
    /// The failure reason of a read-back that returned nothing (GL error, stale generation); retried once.
    static let emptyReadBack = "empty read-back"

    /// Vertex stage: a rectangle `uRect` (x0, y0, x1, y1 in clip space) at depth `uZ`, six vertices, counter-clockwise.
    static let vertex = """
    uniform vec4 uRect;
    uniform float uZ;
    void main() {
        int i = gl_VertexID;
        int c = i < 3 ? i : (i == 3 ? 2 : (i == 4 ? 1 : 3));
        vec2 t = vec2(float(c & 1), float((c >> 1) & 1));
        gl_Position = vec4(mix(uRect.xy, uRect.zw, t), uZ, 1.0);
    }
    """
    /// Fragment stage: the uniform colour.
    static let fragment = "precision highp float;\nuniform vec4 uColor;\nout vec4 c;\nvoid main() { c = uColor; }"
    /// Fragment stage with two outputs: red to location 0, blue to location 1.
    static let twoOutputs = """
    precision mediump float;
    layout(location = 0) out vec4 c0;
    layout(location = 1) out vec4 c1;
    void main() { c0 = vec4(1.0, 0.0, 0.0, 1.0); c1 = vec4(0.0, 0.0, 1.0, 1.0); }
    """
    /// The whole target in clip space.
    static let full = SIMD4<Float>(-1, -1, 1, 1)

    /// The RGBA bytes of pixel (x, y) in a bottom-up read-back of a `size`-wide target.
    static func pixel(_ bytes: [UInt8], _ x: Int, _ y: Int) -> [Int] {
        let i = (y * size + x) * 4
        return (0..<4).map { Int(bytes[i + $0]) }
    }

    /// Draws rectangle `rect` at depth `z` in `color` with `program` (already in use).
    static func draw(_ program: ShaderProgram, _ rect: SIMD4<Float>, z: Float, _ color: SIMD4<Float>) {
        program.set("uRect", rect)
        program.set("uZ", z)
        program.set("uColor", color)
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 6)
    }

    /// Binds `target`, sets the viewport and clears colour (and depth) to black.
    static func begin(_ target: RenderTarget) {
        target.bind()
        vcglViewport(0, 0, GLsizei(size), GLsizei(size))
        vcglDepthMask(GLboolean(GL_TRUE))
        vcglClearColor(0, 0, 0, 1)
        vcglClearDepthf(1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT))
    }

    /// Leaves blending, depth testing and culling off for the next probe.
    static func resetState() {
        vcglDisable(GLenum(GL_BLEND))
        vcglDisable(GLenum(GL_DEPTH_TEST))
        vcglDisable(GLenum(GL_CULL_FACE))
    }

    /// Runs `probe` and runs it once more when its read-back came back empty (context loss, spec edge case).
    static func withRetry(_ probe: () -> ProbeOutcome) -> ProbeOutcome {
        let first = probe()
        if case .failed(let why) = first, why == emptyReadBack { return probe() }
        return first
    }

    /// Depth probe: in a depth target under the opaque 3D state the near quad (z −0.5, green) is drawn before the far
    /// quad (z +0.5, red); the centre pixel must stay green.
    static func depthProbe(_ resources: ResourceRegistry, _ program: ShaderProgram) -> ProbeOutcome {
        let target: RenderTarget
        do { target = try resources.makeRenderTarget(width: size, height: size, depth: true, label: "audit depth") } catch {
            return .failed("depth target: \(error)")
        }
        defer { resources.release(target); resetState() }
        begin(target)
        guard GLState.apply(Pipeline(program: program, state: .opaque3D), resources: resources) else {
            return .failed("opaque 3D pipeline not applied")
        }
        draw(program, full, z: -0.5, SIMD4<Float>(0, 1, 0, 1))
        draw(program, full, z: 0.5, SIMD4<Float>(1, 0, 0, 1))
        let bytes = target.readPixels()
        guard bytes.count == size * size * 4 else { return .failed(emptyReadBack) }
        let centre = pixel(bytes, size / 2, size / 2)
        return centre[1] > 250 && centre[0] < 5 ? .passed(bytes) : .failed("centre \(centre), expected the near green")
    }

    /// Additive probe: two overlapping grey quads under additive blending; in the overlap every colour channel must
    /// exceed each single-quad region by at least 20/255.
    static func additiveProbe(_ resources: ResourceRegistry, _ program: ShaderProgram) -> ProbeOutcome {
        let target: RenderTarget
        do { target = try resources.makeRenderTarget(width: size, height: size, label: "audit additive") } catch {
            return .failed("additive target: \(error)")
        }
        defer { resources.release(target); resetState() }
        begin(target)
        guard GLState.apply(Pipeline(program: program, state: .additive), resources: resources) else {
            return .failed("additive pipeline not applied")
        }
        let grey = SIMD4<Float>(0.35, 0.35, 0.35, 1)
        draw(program, SIMD4<Float>(-1, -1, 0.5, 1), z: 0, grey)
        draw(program, SIMD4<Float>(-0.5, -1, 1, 1), z: 0, grey)
        let bytes = target.readPixels()
        guard bytes.count == size * size * 4 else { return .failed(emptyReadBack) }
        let left = pixel(bytes, 8, size / 2), right = pixel(bytes, 56, size / 2), both = pixel(bytes, size / 2, size / 2)
        for channel in 0..<3 where both[channel] < max(left[channel], right[channel]) + 20 {
            return .failed("overlap \(both) not 20/255 above \(left) and \(right)")
        }
        return .passed(bytes)
    }

    /// Half-float probe: unavailable (no target made, no frame) when the report lacks the half-float colour-buffer
    /// extension; otherwise writes 2.0 into an `.rgba16f` target and reads more than 1.5 back. The frame bytes are the
    /// read-back floats as 32-bit little-endian values.
    static func halfFloatProbe(_ caps: RenderCapabilities, _ resources: ResourceRegistry?,
                               _ program: ShaderProgram?) -> ProbeOutcome {
        guard caps.reportsColorBufferHalfFloat else {
            return .unavailable("GL_EXT_color_buffer_half_float not reported")
        }
        guard let resources, let program else { return .failed("no registry or program") }
        let target: RenderTarget
        do { target = try resources.makeRenderTarget(width: size, height: size, format: .rgba16f, label: "audit half") } catch {
            return .failed("half-float target: \(error)")
        }
        defer { resources.release(target); resetState() }
        begin(target)
        guard GLState.apply(Pipeline(program: program, state: .opaque), resources: resources) else {
            return .failed("opaque pipeline not applied")
        }
        draw(program, full, z: 0, SIMD4<Float>(2, 2, 2, 1))
        let floats = target.readFloatPixels()
        guard floats.count == size * size * 4 else { return .failed(emptyReadBack) }
        let i = (size / 2 * size + size / 2) * 4
        let centre = Array(floats[i..<i + 3])
        guard centre.allSatisfy({ $0 > 1.5 }) else { return .failed("centre \(centre), expected above 1.5") }
        return .passed(floats.withUnsafeBytes { Array($0) })
    }

    /// Two-draw-buffer probe (raw GL): a framebuffer with two RGBA8 colour textures and `glDrawBuffers` on both; the
    /// two-output shader must leave red in attachment 0 and blue in attachment 1. The frame bytes are both
    /// attachments, 0 then 1. Every GL object is deleted in `defer`.
    static func twoDrawBuffersProbe(_ resources: ResourceRegistry, _ program: ShaderProgram) -> ProbeOutcome {
        var textures = [GLuint](repeating: 0, count: 2)
        var framebuffer: GLuint = 0
        vcglGenTextures(2, &textures)
        defer {
            vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), 0)
            if framebuffer != 0 { vcglDeleteFramebuffers(1, &framebuffer) }
            vcglDeleteTextures(2, textures)
            resetState()
        }
        for texture in textures {
            vcglBindTexture(GLenum(GL_TEXTURE_2D), texture)
            vcglTexImage2D(GLenum(GL_TEXTURE_2D), 0, GLint(GL_RGBA8), GLsizei(size), GLsizei(size), 0,
                           GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), nil)
            vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MIN_FILTER), GL_NEAREST)
            vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MAG_FILTER), GL_NEAREST)
        }
        let attachments: [GLenum] = [GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_COLOR_ATTACHMENT1)]
        vcglGenFramebuffers(1, &framebuffer)
        vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), framebuffer)
        for (attachment, texture) in zip(attachments, textures) {
            vcglFramebufferTexture2D(GLenum(GL_FRAMEBUFFER), attachment, GLenum(GL_TEXTURE_2D), texture, 0)
        }
        let status = vcglCheckFramebufferStatus(GLenum(GL_FRAMEBUFFER))
        guard status == GLenum(GL_FRAMEBUFFER_COMPLETE) else { return .failed("framebuffer incomplete 0x\(String(status, radix: 16))") }
        vcglDrawBuffers(2, attachments)
        vcglViewport(0, 0, GLsizei(size), GLsizei(size))
        vcglClearColor(0, 0, 0, 1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT))
        guard GLState.apply(Pipeline(program: program, state: .opaque), resources: resources) else {
            return .failed("opaque pipeline not applied")
        }
        program.set("uRect", full)
        program.set("uZ", Float(0))
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 6)
        var frame: [UInt8] = []
        let expected: [(red: Bool, name: String)] = [(true, "attachment 0 red"), (false, "attachment 1 blue")]
        for (attachment, want) in zip(attachments, expected) {
            vcglReadBuffer(attachment)
            var bytes = [UInt8](repeating: 0, count: size * size * 4)
            vcglReadPixels(0, 0, GLsizei(size), GLsizei(size), GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), &bytes)
            guard vcglGetError() == GLenum(GL_NO_ERROR) else { return .failed(emptyReadBack) }
            let centre = pixel(bytes, size / 2, size / 2)
            let ok = want.red ? centre[0] > 250 && centre[2] < 5 : centre[2] > 250 && centre[0] < 5
            guard ok else { return .failed("\(want.name) expected, centre \(centre)") }
            frame += bytes
        }
        vcglReadBuffer(GLenum(GL_COLOR_ATTACHMENT0))
        return .passed(frame)
    }

    /// The probes `family` needs: one per probe-backed feature among its entries, in `Probe` order.
    static func probesNeeded(_ table: RequirementTable, family: String) -> [Probe] {
        let needed = Set(table.entries.filter { $0.family == family }.compactMap { Feature(rawValue: $0.feature)?.probe })
        return Probe.allCases.filter(needed.contains)
    }

    /// Runs every family's probes in the current context (call inside a scene's setup) with one retry each.
    static func runProbes(_ table: RequirementTable, _ caps: RenderCapabilities,
                          _ resources: ResourceRegistry) throws -> [String: ProbeResults] {
        let colour = try resources.program(vertex: vertex, fragment: fragment)
        let two = try resources.program(vertex: vertex, fragment: twoOutputs)
        defer { resources.release(colour); resources.release(two) }
        var results: [String: ProbeResults] = [:]
        for family in table.families {
            var probes: ProbeResults = [:]
            for probe in probesNeeded(table, family: family) {
                probes[probe] = withRetry {
                    switch probe {
                    case .depth: depthProbe(resources, colour)
                    case .additive: additiveProbe(resources, colour)
                    case .halfFloat: halfFloatProbe(caps, resources, colour)
                    case .twoDrawBuffers: twoDrawBuffersProbe(resources, two)
                    }
                }
            }
            results[family] = probes
        }
        return results
    }

    /// A family name as a log key: lower case, spaces as hyphens ("wave-mathematics").
    static func familyKey(_ family: String) -> String {
        family.lowercased().replacingOccurrences(of: " ", with: "-")
    }

    /// Lower-case hex SHA-256 of `bytes`.
    static func sha256(_ bytes: [UInt8]) -> String {
        SHA256.hash(data: Data(bytes)).map { String(format: "%02x", $0) }.joined()
    }

    /// The attachment (named `<family>-<probe>`) and `PROBE` log line of a passed probe; nil for any other outcome,
    /// so a failed or unavailable probe writes no frame.
    static func frame(family: String, probe: Probe, runtime: String,
                      outcome: ProbeOutcome) -> (attachment: XCTAttachment, line: String)? {
        guard case .passed(let bytes) = outcome else { return nil }
        let key = familyKey(family)
        let attachment = XCTAttachment(data: Data(bytes), uniformTypeIdentifier: "public.data")
        attachment.name = "\(key)-\(probe.rawValue)"
        attachment.lifetime = .keepAlways
        return (attachment, "PROBE \(key) \(runtime) \(size)x\(size) \(probe.rawValue) sha256=\(sha256(bytes))")
    }

    // MARK: Pure tests: table (T-R03F02-003)

    /// A small catalog for the in-memory tables: one Wave mathematics and one Chromatic logic game.
    static let miniCatalog = ["r03-g01.harmonic-helix": "Wave mathematics", "r03-g03.sample": "Chromatic logic"]

    /// A valid one-entry table as a JSON object, ready to be altered by a refusal case.
    static func validTable() -> [String: Any] {
        var entry: [String: Any] = [:]
        entry["family"] = "Wave mathematics"
        entry["feature"] = "depthTarget"
        entry["minimum"] = 1
        entry["games"] = ["r03-g01.harmonic-helix"]
        entry["reason"] = "depth-tested geometry"
        entry["fallback"] = NSNull()
        var table: [String: Any] = [:]
        table["schema"] = 1
        table["round"] = 3
        table["families"] = families
        table["entries"] = [entry]
        return table
    }

    /// `table` with its first entry's `key` set to `value`.
    static func altered(_ key: String, _ value: Any) -> [String: Any] {
        var table = validTable()
        var entries = table["entries"] as? [[String: Any]] ?? []
        entries[0][key] = value
        table["entries"] = entries
        return table
    }

    /// Decodes `object` against the mini catalog.
    static func decode(_ object: [String: Any]) throws -> RequirementTable {
        try RequirementTable.decode(JSONSerialization.data(withJSONObject: object), catalog: miniCatalog)
    }

    func testAValidInMemoryTableDecodes() throws {
        let table = try Self.decode(Self.validTable())
        XCTAssertEqual(table.entries.count, 1)
        XCTAssertEqual(table.families, Self.families)
    }

    func testInvalidTablesAreRefusedBeforeAnyHostExists() throws {
        var schema = Self.validTable()
        schema["schema"] = 2
        var duplicate = Self.validTable()
        let entries = duplicate["entries"] as? [[String: Any]] ?? []
        duplicate["entries"] = entries + entries
        var cases: [(name: String, table: [String: Any], error: TableError)] = []
        cases.append(("schema", schema, .schema(2)))
        cases.append(("family", Self.altered("family", "Sound shapes"), .unknownFamily("Sound shapes")))
        cases.append(("feature", Self.altered("feature", "geometryShader"), .unknownFeature("geometryShader")))
        cases.append(("minimum", Self.altered("minimum", -1), .negativeMinimum("Wave mathematics/depthTarget")))
        cases.append(("duplicate", duplicate, .duplicate("Wave mathematics/depthTarget")))
        cases.append(("foreign id", Self.altered("games", ["r02-g01.sample"]), .foreignGame("r02-g01.sample")))
        cases.append(("other family", Self.altered("games", ["r03-g03.sample"]), .foreignGame("r03-g03.sample")))
        for refusal in cases {
            XCTAssertThrowsError(try Self.decode(refusal.table), refusal.name) { error in
                XCTAssertEqual(error as? TableError, refusal.error, refusal.name)
            }
        }
    }

    func testTheTrackedTableCoversAllTwentyFiveRound3GamesUnderTheirFamilies() throws {
        let (table, catalog) = try Self.trackedTable()
        XCTAssertEqual(table.round, 3)
        XCTAssertEqual(table.families, Self.families)
        XCTAssertEqual(catalog.count, 25, "Round 3 ids in the catalog")
        var listed: [String: String] = [:]
        for entry in table.entries {
            for game in entry.games { listed[game] = entry.family }
        }
        XCTAssertEqual(Set(listed.keys), Set(catalog.keys), "every Round 3 id is listed")
        for (game, family) in listed {
            XCTAssertEqual(catalog[game], family, game)
        }
    }

    // MARK: Pure tests: check (T-R03F02-003)

    /// An entry of `feature` at `minimum` for the check tests.
    static func entry(_ feature: Feature, _ minimum: Int) -> Entry {
        Entry(family: "Wave mathematics", feature: feature.rawValue, minimum: minimum, games: [], reason: "", fallback: nil)
    }

    func testTheCheckMapsReportedValuesAndAnAbsentValueIsUnanswered() {
        var caps = RenderCapabilities()
        caps.maxTextureSize = 4096
        caps.maxDrawBuffers = 4
        caps.fragmentHighp = RenderCapabilities.ShaderPrecision(rangeMin: 127, rangeMax: 127, precisionBits: 23)
        var cases: [(entry: Entry, expected: CheckResult)] = []
        cases.append((Self.entry(.textureSize, 2048), .passed))
        cases.append((Self.entry(.textureSize, 8192), .failed(minimum: 8192, reported: 4096)))
        cases.append((Self.entry(.drawBuffers, 2), .passed))
        cases.append((Self.entry(.drawBuffers, 8), .failed(minimum: 8, reported: 4)))
        cases.append((Self.entry(.fragmentHighp, 23), .passed))
        cases.append((Self.entry(.fragmentHighp, 24), .failed(minimum: 24, reported: 23)))
        for item in cases {
            XCTAssertEqual(Self.check(item.entry, caps, probes: [:]), item.expected, item.entry.feature)
        }
        let absent = RenderCapabilities()
        for feature in [Feature.textureSize, .drawBuffers, .fragmentHighp] {
            XCTAssertEqual(Self.check(Self.entry(feature, 1), absent, probes: [:]), .unanswered, feature.rawValue)
        }
    }

    func testProbeBackedFeaturesReadTheirProbeOutcome() {
        let caps = RenderCapabilities()
        var probes: ProbeResults = [:]
        probes[.depth] = .passed([])
        probes[.additive] = .failed("dim overlap")
        probes[.halfFloat] = .unavailable("no extension")
        XCTAssertEqual(Self.check(Self.entry(.depthTarget, 1), caps, probes: probes), .passed)
        XCTAssertEqual(Self.check(Self.entry(.additiveBlend, 1), caps, probes: probes), .failed(minimum: 1, reported: 0))
        XCTAssertEqual(Self.check(Self.entry(.halfFloatTarget, 1), caps, probes: probes), .unanswered)
        XCTAssertEqual(Self.check(Self.entry(.depthTarget, 1), caps, probes: [:]), .unanswered, "probe not run")
    }

    // MARK: Pure test: forced unavailable (T-R03F02-010)

    func testHalfFloatWithoutTheExtensionIsUnavailableAndWritesNoFrame() {
        var caps = RenderCapabilities()
        caps.extensions = ["GL_EXT_texture_filter_anisotropic"]
        XCTAssertFalse(caps.reportsColorBufferHalfFloat)
        let outcome = Self.halfFloatProbe(caps, nil, nil)
        guard case .unavailable = outcome else { return XCTFail("expected unavailable, got \(outcome)") }
        XCTAssertNil(Self.frame(family: "Wave mathematics", probe: .halfFloat, runtime: "0", outcome: outcome),
                     "an unavailable probe produces no frame or attachment")
        let entry = Self.entry(.halfFloatTarget, 1)
        XCTAssertEqual(Self.check(entry, caps, probes: [.halfFloat: outcome]), .unanswered)
    }

    // MARK: Simulator test (T-R03F02-004, 009)

    func testEveryTableEntryIsAnsweredOnAFreshHost() throws {
        let (table, _) = try Self.trackedTable()
        let host = try RenderHost(scene: ClearColorScene(red: 0, green: 0, blue: 0))
        defer { host.destroy() }
        let caps = host.capabilities
        let runtime = UIDevice.current.systemVersion
        var results: [String: ProbeResults] = [:]
        var setupError: String?
        host.replaceScene(ProbeScene(setup: { ctx in
            do { results = try Self.runProbes(table, caps, ctx.resources) } catch { setupError = "\(error)" }
        }))
        XCTAssertNil(setupError, "probe programs")
        var frames = 0, expectedFrames = 0
        for family in table.families {
            let probes = results[family] ?? [:]
            for probe in Self.probesNeeded(table, family: family) {
                expectedFrames += 1
                let outcome = probes[probe] ?? .failed("not run")
                guard let frame = Self.frame(family: family, probe: probe, runtime: runtime, outcome: outcome) else {
                    print("PROBE-NOT-PASSED \(Self.familyKey(family)) \(runtime) \(probe.rawValue) \(outcome)")
                    XCTFail("\(family) \(probe.rawValue): \(outcome)")
                    continue
                }
                add(frame.attachment)
                print(frame.line)
                frames += 1
            }
        }
        XCTAssertEqual(frames, expectedFrames, "one frame per family and probe part")
        var bad = 0
        for entry in table.entries {
            let result = Self.check(entry, caps, probes: results[entry.family] ?? [:])
            switch result {
            case .passed:
                if entry.fallback != nil { XCTFail("\(entry.family) \(entry.feature) passes but names a fallback") }
            case .failed(let minimum, let reported):
                bad += 1
                print("FAIL \(entry.family) \(entry.feature) minimum \(minimum) reported \(reported)")
            case .unanswered:
                bad += 1
                print("FAIL \(entry.family) \(entry.feature) minimum \(entry.minimum) reported none")
            }
        }
        XCTAssertEqual(bad, 0, "failed or unanswered entries (simulator context only)")
    }
}
