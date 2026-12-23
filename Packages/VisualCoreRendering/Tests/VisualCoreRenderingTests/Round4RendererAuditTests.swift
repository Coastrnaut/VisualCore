// Round4RendererAuditTests — feature R04-F02 T-R04F02-004, 005, 009 and 010, analyze amendments A1, A2, A3 and A5
// (FR-R04F02-002, 003, 007; SC-R04F02-003, 004, 006; contracts/audit.md). The Round 4 requirement table
// (docs/architecture/renderer-requirements-round4.json, schema 1) is decoded and validated before any host exists; a
// fresh RenderHost's capability report and seven pixel probe parts (Round 3's depth, additive, half-float and two draw
// buffers, plus raw-GL stencil, instancing and depth-texture probes) answer every entry. Round 3's probe bodies,
// shader sources, retry, family key and hash are reused; Round 4 has its own parts, check, runner and frame (A1–A3).
// Simulator values are context only (constitution V); device values come from the device campaign.
import CVisualCoreGL
import CryptoKit
import Foundation
import UIKit
import VisualCoreShaderSource
import XCTest
@testable import VisualCoreRendering

@MainActor
final class Round4RendererAuditTests: XCTestCase {

    /// Round 3's audit, whose probe bodies, sources, retry, family key and hash Round 4 reuses.
    typealias R3 = Round3RendererAuditTests

    // MARK: Requirement table

    /// The eight Round 4 families in catalog order of first appearance (nonisolated: the decoder reads it off the main
    /// actor).
    nonisolated static let families: [String] = [
        "Crystal solids", "Wave mathematics", "Temporal puzzles", "Chromatic logic",
        "Shadow construction", "Spatial puzzles", "Wave optics", "Acoustic geometry",
    ]

    /// A probe part of the Round 4 audit; the raw value is the part name of the attachment and the `PROBE` line.
    enum Part: String, CaseIterable {
        case depth, additive, halfFloat, twoDrawBuffers, stencil, instancing, depthTexture
    }

    /// A GPU feature a Round 4 entry may require: Round 3's six keys and three new ones.
    enum Feature: String, CaseIterable {
        case depthTarget, additiveBlend, halfFloatTarget, drawBuffers, fragmentHighp, textureSize
        case stencilBits, instancedDraw, depthTexture

        /// The probe part a family runs for this feature (nil: read from the report alone). `drawBuffers` is checked
        /// against the report's `maxDrawBuffers` and also drawn, as in Round 3.
        var part: Part? {
            switch self {
            case .depthTarget: .depth
            case .additiveBlend: .additive
            case .halfFloatTarget: .halfFloat
            case .drawBuffers: .twoDrawBuffers
            case .stencilBits: .stencil
            case .instancedDraw: .instancing
            case .depthTexture: .depthTexture
            case .fragmentHighp, .textureSize: nil
            }
        }
    }

    /// Why a requirement table was refused (contracts/audit.md). All but `fallbackOnPass` are thrown by the decoder
    /// before any report is read; `fallbackOnPass` is the run-time refusal of an entry that passes yet names a
    /// fallback.
    enum TableError4: Error, Equatable {
        case schema(Int)
        case unknownFamily(String)
        case unknownFeature(String)
        case negativeMinimum(String)
        case duplicate(String)
        case foreignGame(String)
        case fallbackOnPass(String)
    }

    /// One requirement; the entry shape is Round 3's.
    typealias Entry = Round3RendererAuditTests.Entry

    /// The decoded and validated Round 4 requirement table (schema 1, round 4).
    struct RequirementTable4: Decodable {
        var schema: Int
        var round: Int
        var families: [String]
        var entries: [Entry]

        /// The schema number alone, read first so an unknown schema is refused before the rest is decoded.
        private struct Header: Decodable { var schema: Int }

        /// Reads the table at `url` and the Round 4 ids and families of the catalog at `catalog`, then validates.
        static func load(from url: URL, catalog: URL) throws -> RequirementTable4 {
            try decode(Data(contentsOf: url), catalog: round4Families(catalog: Data(contentsOf: catalog)))
        }

        /// Decodes `data` and refuses an unknown schema, family or feature, a negative minimum, a duplicate
        /// (family, feature) and a game id that is not in `catalog` (Round 4 id → family) or sits under another family.
        static func decode(_ data: Data, catalog: [String: String]) throws -> RequirementTable4 {
            let header = try JSONDecoder().decode(Header.self, from: data)
            guard header.schema == 1 else { throw TableError4.schema(header.schema) }
            let table = try JSONDecoder().decode(RequirementTable4.self, from: data)
            for family in table.families where !Round4RendererAuditTests.families.contains(family) {
                throw TableError4.unknownFamily(family)
            }
            var seen = Set<String>()
            for entry in table.entries {
                let key = Round4RendererAuditTests.key(entry)
                guard Round4RendererAuditTests.families.contains(entry.family) else {
                    throw TableError4.unknownFamily(entry.family)
                }
                guard Feature(rawValue: entry.feature) != nil else { throw TableError4.unknownFeature(entry.feature) }
                guard entry.minimum >= 0 else { throw TableError4.negativeMinimum(key) }
                guard seen.insert(key).inserted else { throw TableError4.duplicate(key) }
                for game in entry.games where !game.hasPrefix("r04-") || catalog[game] != entry.family {
                    throw TableError4.foreignGame(game)
                }
            }
            return table
        }

        /// The catalog's Round 4 experiences (ids starting `r04-`) mapped to their family.
        static func round4Families(catalog data: Data) throws -> [String: String] {
            let root = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let experiences = root?["experiences"] as? [[String: Any]] ?? []
            var result: [String: String] = [:]
            for experience in experiences {
                guard let id = experience["id"] as? String, id.hasPrefix("r04-") else { continue }
                result[id] = experience["family"] as? String ?? ""
            }
            return result
        }
    }

    /// An entry's "family/feature" key, used in refusals and duplicate detection.
    nonisolated static func key(_ entry: Entry) -> String { "\(entry.family)/\(entry.feature)" }

    /// Refuses an entry that passes yet names a fallback (`TableError4.fallbackOnPass`); any other pairing is accepted.
    static func refuseFallbackOnPass(_ entry: Entry, _ result: R3.CheckResult) throws {
        if result == .passed, entry.fallback != nil { throw TableError4.fallbackOnPass(key(entry)) }
    }

    /// The tracked table, relative to the repository root.
    static let tablePath = "docs/architecture/renderer-requirements-round4.json"
    /// The experience catalog, relative to the repository root.
    static let catalogPath = "docs/catalog/experience-catalog.json"

    /// The repository root, found by walking up from this source file to the folder holding the Round 4 table.
    static func repositoryRoot(file: String = #filePath) throws -> URL {
        var url = URL(fileURLWithPath: file).deletingLastPathComponent()
        for _ in 0..<8 {
            if FileManager.default.fileExists(atPath: url.appendingPathComponent(tablePath).path) { return url }
            url.deleteLastPathComponent()
        }
        throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: tablePath])
    }

    /// The tracked table and the catalog's Round 4 ids, loaded and validated.
    static func trackedTable() throws -> (table: RequirementTable4, catalog: [String: String]) {
        let root = try repositoryRoot()
        let catalogURL = root.appendingPathComponent(catalogPath)
        let catalog = try RequirementTable4.round4Families(catalog: Data(contentsOf: catalogURL))
        let table = try RequirementTable4.load(from: root.appendingPathComponent(tablePath), catalog: catalogURL)
        return (table, catalog)
    }

    // MARK: Check

    /// The probe outcomes of one family on one host, and the stencil size the stencil probe read (its value for
    /// `stencilBits`: the attachment size when it passed, 0 when it failed, nil when unavailable or not run).
    struct ProbeResults4: Equatable {
        var outcomes: [Part: R3.ProbeOutcome] = [:]
        var stencilSize: Int?
    }

    /// Checks `entry` against the report and the family's probes (amendment A2). The six Round 3 keys are mapped as
    /// in `Round3RendererAuditTests.check`: `textureSize` reads `maxTextureSize` (0 = absent), `drawBuffers`
    /// `maxDrawBuffers`, `fragmentHighp` `fragmentHighp?.precisionBits`, and a probe-backed key is 1 when its probe
    /// passed, 0 when it failed. `stencilBits` is the stencil probe's attachment size (0 when the probe failed);
    /// `instancedDraw` and `depthTexture` are 1 or 0 from their probes. An unavailable or missing probe is unanswered.
    static func check4(_ entry: Entry, _ caps: RenderCapabilities, probes: ProbeResults4) -> R3.CheckResult {
        let reported: Int?
        switch Feature(rawValue: entry.feature) {
        case .textureSize: reported = caps.maxTextureSize > 0 ? caps.maxTextureSize : nil
        case .drawBuffers: reported = caps.maxDrawBuffers
        case .fragmentHighp: reported = caps.fragmentHighp?.precisionBits
        case .depthTarget: reported = probes.outcomes[.depth].flatMap(R3.probeValue)
        case .additiveBlend: reported = probes.outcomes[.additive].flatMap(R3.probeValue)
        case .halfFloatTarget: reported = probes.outcomes[.halfFloat].flatMap(R3.probeValue)
        case .instancedDraw: reported = probes.outcomes[.instancing].flatMap(R3.probeValue)
        case .depthTexture: reported = probes.outcomes[.depthTexture].flatMap(R3.probeValue)
        case .stencilBits:
            switch probes.outcomes[.stencil] {
            case .passed?: reported = probes.stencilSize
            case .failed?: reported = 0
            case .unavailable?, nil: reported = nil
            }
        case nil: reported = nil
        }
        guard let reported else { return .unanswered }
        return reported >= entry.minimum ? .passed : .failed(minimum: entry.minimum, reported: reported)
    }

    // MARK: Probes

    /// Probe target edge in pixels (Round 3's).
    static var size: Int { R3.size }

    /// Vertex stage for instancing: a quad of half-edge `uHalf` around the per-instance offset at location 0.
    static let instancedVertex = """
    layout(location = 0) in vec2 aOffset;
    uniform float uHalf;
    void main() {
        int i = gl_VertexID;
        int c = i < 3 ? i : (i == 3 ? 2 : (i == 4 ? 1 : 3));
        vec2 t = vec2(float(c & 1), float((c >> 1) & 1)) * 2.0 - 1.0;
        gl_Position = vec4(aOffset + t * uHalf, 0.0, 1.0);
    }
    """
    /// Fragment stage sampling a depth texture's red channel at the fragment's own texel into red.
    static let depthSample = """
    precision highp float;
    precision highp sampler2D;
    uniform sampler2D uDepth;
    out vec4 c;
    void main() {
        float d = texelFetch(uDepth, ivec2(gl_FragCoord.xy), 0).r;
        c = vec4(d, 0.0, 0.0, 1.0);
    }
    """
    /// The exact draw colour of the new probes (opaque green).
    static let green = SIMD4<Float>(0, 1, 0, 1)
    /// The draw colour as RGBA bytes.
    static let greenBytes = [0, 255, 0, 255]
    /// The clear colour (opaque black) as RGBA bytes.
    static let clearBytes = [0, 0, 0, 255]

    /// A failure naming an incomplete framebuffer's status in hex.
    static func incomplete(_ status: GLenum) -> R3.ProbeOutcome {
        .failed("framebuffer incomplete 0x\(String(status, radix: 16))")
    }

    /// Reads the bound framebuffer's colour attachment 0 (bottom-up RGBA8); empty after a GL error.
    static func readBound() -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        vcglReadPixels(0, 0, GLsizei(size), GLsizei(size), GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), &bytes)
        return vcglGetError() == GLenum(GL_NO_ERROR) ? bytes : []
    }

    /// The stencil size of the bound framebuffer's stencil attachment, as GL reports it (0 after a GL error).
    static func glStencilSize() -> Int {
        var bits: GLint = 0
        vcglGetFramebufferAttachmentParameteriv(GLenum(GL_FRAMEBUFFER), GLenum(GL_STENCIL_ATTACHMENT),
                                                GLenum(GL_FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE), &bits)
        return vcglGetError() == GLenum(GL_NO_ERROR) ? Int(bits) : 0
    }

    /// Stencil probe (raw GL): a framebuffer with an RGBA8 colour texture and a `GL_DEPTH24_STENCIL8` renderbuffer on
    /// the depth-stencil attachment. A mask quad over the centre (−0.5…0.5) writes stencil 1 with colour writes off;
    /// a full-target green quad then draws where stencil equals 1. The centre must be green, a corner the clear
    /// colour, and the reported stencil size at least 8. `stencilSize` replaces the GL query (amendment A5); a size
    /// of 0 makes the probe unavailable, with no draw. Returns the outcome and the size read. GL objects are deleted
    /// in `defer`.
    static func stencilProbe(_ resources: ResourceRegistry, _ program: ShaderProgram,
                             stencilSize: (() -> Int)? = nil) -> (outcome: R3.ProbeOutcome, size: Int) {
        var texture: GLuint = 0, renderbuffer: GLuint = 0, framebuffer: GLuint = 0
        vcglGenTextures(1, &texture)
        defer {
            vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), 0)
            vcglBindRenderbuffer(GLenum(GL_RENDERBUFFER), 0)
            if framebuffer != 0 { vcglDeleteFramebuffers(1, &framebuffer) }
            if renderbuffer != 0 { vcglDeleteRenderbuffers(1, &renderbuffer) }
            vcglDeleteTextures(1, &texture)
            vcglDisable(GLenum(GL_STENCIL_TEST))
            vcglStencilMask(0xFF)
            vcglStencilFunc(GLenum(GL_ALWAYS), 0, 0xFF)
            vcglStencilOp(GLenum(GL_KEEP), GLenum(GL_KEEP), GLenum(GL_KEEP))
            vcglColorMask(GLboolean(GL_TRUE), GLboolean(GL_TRUE), GLboolean(GL_TRUE), GLboolean(GL_TRUE))
            R3.resetState()
        }
        vcglBindTexture(GLenum(GL_TEXTURE_2D), texture)
        vcglTexImage2D(GLenum(GL_TEXTURE_2D), 0, GLint(GL_RGBA8), GLsizei(size), GLsizei(size), 0,
                       GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), nil)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MIN_FILTER), GL_NEAREST)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MAG_FILTER), GL_NEAREST)
        vcglBindTexture(GLenum(GL_TEXTURE_2D), 0)
        vcglGenRenderbuffers(1, &renderbuffer)
        vcglBindRenderbuffer(GLenum(GL_RENDERBUFFER), renderbuffer)
        vcglRenderbufferStorage(GLenum(GL_RENDERBUFFER), GLenum(GL_DEPTH24_STENCIL8), GLsizei(size), GLsizei(size))
        vcglGenFramebuffers(1, &framebuffer)
        vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), framebuffer)
        vcglFramebufferTexture2D(GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_TEXTURE_2D),
                                 texture, 0)
        vcglFramebufferRenderbuffer(GLenum(GL_FRAMEBUFFER), GLenum(GL_DEPTH_STENCIL_ATTACHMENT),
                                    GLenum(GL_RENDERBUFFER), renderbuffer)
        let status = vcglCheckFramebufferStatus(GLenum(GL_FRAMEBUFFER))
        guard status == GLenum(GL_FRAMEBUFFER_COMPLETE) else { return (incomplete(status), 0) }
        let bits = stencilSize?() ?? glStencilSize()
        guard bits > 0 else { return (.unavailable("stencil size 0 reported"), 0) }
        vcglViewport(0, 0, GLsizei(size), GLsizei(size))
        vcglDepthMask(GLboolean(GL_TRUE))
        vcglStencilMask(0xFF)
        vcglClearColor(0, 0, 0, 1)
        vcglClearDepthf(1)
        vcglClearStencil(0)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT | GL_STENCIL_BUFFER_BIT))
        guard GLState.apply(Pipeline(program: program, state: .opaque), resources: resources) else {
            return (.failed("opaque pipeline not applied"), bits)
        }
        vcglColorMask(GLboolean(GL_FALSE), GLboolean(GL_FALSE), GLboolean(GL_FALSE), GLboolean(GL_FALSE))
        vcglEnable(GLenum(GL_STENCIL_TEST))
        vcglStencilFunc(GLenum(GL_ALWAYS), 1, 0xFF)
        vcglStencilOp(GLenum(GL_KEEP), GLenum(GL_KEEP), GLenum(GL_REPLACE))
        R3.draw(program, SIMD4<Float>(-0.5, -0.5, 0.5, 0.5), z: 0, SIMD4<Float>(1, 1, 1, 1))
        vcglColorMask(GLboolean(GL_TRUE), GLboolean(GL_TRUE), GLboolean(GL_TRUE), GLboolean(GL_TRUE))
        vcglStencilMask(0)
        vcglStencilFunc(GLenum(GL_EQUAL), 1, 0xFF)
        vcglStencilOp(GLenum(GL_KEEP), GLenum(GL_KEEP), GLenum(GL_KEEP))
        R3.draw(program, R3.full, z: 0, green)
        let bytes = readBound()
        guard bytes.count == size * size * 4 else { return (.failed(R3.emptyReadBack), bits) }
        let inside = R3.pixel(bytes, size / 2, size / 2), outside = R3.pixel(bytes, 2, 2)
        guard inside == greenBytes, outside == clearBytes else {
            return (.failed("inside \(inside), outside \(outside); expected the draw and clear colours"), bits)
        }
        guard bits >= 8 else { return (.failed("stencil size \(bits) below 8"), bits) }
        return (.passed(bytes), bits)
    }

    /// Instancing probe: one `vcglDrawArraysInstanced` of 4 instances of a quad (half-edge 0.25) whose per-instance
    /// offset (attribute 0, divisor 1) places one quad in each quadrant (±0.5). The 4 quadrant centres must be the
    /// draw colour and the target centre the clear colour; with the divisor missing the quads would overlap. The
    /// vertex array and buffer are deleted in `defer`.
    static func instancingProbe(_ resources: ResourceRegistry, _ program: ShaderProgram) -> R3.ProbeOutcome {
        let target: RenderTarget
        do { target = try resources.makeRenderTarget(width: size, height: size, label: "audit instancing") } catch {
            return .failed("instancing target: \(error)")
        }
        var vertexArray: GLuint = 0, buffer: GLuint = 0
        defer {
            vcglBindVertexArray(0)
            vcglBindBuffer(GLenum(GL_ARRAY_BUFFER), 0)
            if buffer != 0 { vcglDeleteBuffers(1, &buffer) }
            if vertexArray != 0 { vcglDeleteVertexArrays(1, &vertexArray) }
            resources.release(target)
            R3.resetState()
        }
        R3.begin(target)
        guard GLState.apply(Pipeline(program: program, state: .opaque), resources: resources) else {
            return .failed("opaque pipeline not applied")
        }
        let offsets: [Float] = [-0.5, -0.5, 0.5, -0.5, -0.5, 0.5, 0.5, 0.5]
        vcglGenVertexArrays(1, &vertexArray)
        vcglBindVertexArray(vertexArray)
        vcglGenBuffers(1, &buffer)
        vcglBindBuffer(GLenum(GL_ARRAY_BUFFER), buffer)
        offsets.withUnsafeBytes { raw in
            vcglBufferData(GLenum(GL_ARRAY_BUFFER), GLsizeiptr(raw.count), raw.baseAddress, GLenum(GL_STATIC_DRAW))
        }
        vcglEnableVertexAttribArray(0)
        vcglVertexAttribPointer(0, 2, GLenum(GL_FLOAT), GLboolean(GL_FALSE), 0, nil)
        vcglVertexAttribDivisor(0, 1)
        program.set("uHalf", Float(0.25))
        program.set("uColor", green)
        vcglDrawArraysInstanced(GLenum(GL_TRIANGLES), 0, 6, 4)
        vcglBindVertexArray(0)
        let bytes = target.readPixels()
        guard bytes.count == size * size * 4 else { return .failed(R3.emptyReadBack) }
        let quarter = size / 4, threeQuarters = size * 3 / 4
        var corners: [(x: Int, y: Int)] = []
        for y in [quarter, threeQuarters] {
            for x in [quarter, threeQuarters] { corners.append((x, y)) }
        }
        for point in corners where R3.pixel(bytes, point.x, point.y) != greenBytes {
            return .failed("quadrant (\(point.x), \(point.y)) is \(R3.pixel(bytes, point.x, point.y)), expected green")
        }
        let centre = R3.pixel(bytes, size / 2, size / 2)
        guard centre == clearBytes else { return .failed("centre \(centre), expected the clear colour") }
        return .passed(bytes)
    }

    /// Depth-texture probe (raw GL): pass 1 draws a far (z +0.5) then a near (z −0.5) full-target quad with depth test
    /// LESS into a framebuffer whose depth attachment is a `GL_DEPTH_COMPONENT24` texture (NEAREST, no compare mode);
    /// pass 2 samples that texture into an `.rgba8` target's red channel. The centre's red byte must be 64 ± 2 (the
    /// near window depth 0.25). The frame bytes are pass 2's read-back. GL objects are deleted in `defer`.
    static func depthTextureProbe(_ resources: ResourceRegistry, _ colour: ShaderProgram,
                                  _ sampler: ShaderProgram) -> R3.ProbeOutcome {
        var textures = [GLuint](repeating: 0, count: 2)
        var framebuffer: GLuint = 0
        var target: RenderTarget?
        vcglGenTextures(2, &textures)
        defer {
            vcglActiveTexture(GLenum(GL_TEXTURE0))
            vcglBindTexture(GLenum(GL_TEXTURE_2D), 0)
            vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), 0)
            if framebuffer != 0 { vcglDeleteFramebuffers(1, &framebuffer) }
            vcglDeleteTextures(2, textures)
            if let target { resources.release(target) }
            R3.resetState()
        }
        let colourTexture = textures[0], depthTexture = textures[1]
        vcglBindTexture(GLenum(GL_TEXTURE_2D), colourTexture)
        vcglTexImage2D(GLenum(GL_TEXTURE_2D), 0, GLint(GL_RGBA8), GLsizei(size), GLsizei(size), 0,
                       GLenum(GL_RGBA), GLenum(GL_UNSIGNED_BYTE), nil)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MIN_FILTER), GL_NEAREST)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MAG_FILTER), GL_NEAREST)
        vcglBindTexture(GLenum(GL_TEXTURE_2D), depthTexture)
        vcglTexImage2D(GLenum(GL_TEXTURE_2D), 0, GLint(GL_DEPTH_COMPONENT24), GLsizei(size), GLsizei(size), 0,
                       GLenum(GL_DEPTH_COMPONENT), GLenum(GL_UNSIGNED_INT), nil)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MIN_FILTER), GL_NEAREST)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MAG_FILTER), GL_NEAREST)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_WRAP_S), GL_CLAMP_TO_EDGE)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_WRAP_T), GL_CLAMP_TO_EDGE)
        vcglTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_COMPARE_MODE), GL_NONE)
        vcglBindTexture(GLenum(GL_TEXTURE_2D), 0)
        vcglGenFramebuffers(1, &framebuffer)
        vcglBindFramebuffer(GLenum(GL_FRAMEBUFFER), framebuffer)
        vcglFramebufferTexture2D(GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_TEXTURE_2D),
                                 colourTexture, 0)
        vcglFramebufferTexture2D(GLenum(GL_FRAMEBUFFER), GLenum(GL_DEPTH_ATTACHMENT), GLenum(GL_TEXTURE_2D),
                                 depthTexture, 0)
        let status = vcglCheckFramebufferStatus(GLenum(GL_FRAMEBUFFER))
        guard status == GLenum(GL_FRAMEBUFFER_COMPLETE) else { return incomplete(status) }
        vcglViewport(0, 0, GLsizei(size), GLsizei(size))
        vcglDepthMask(GLboolean(GL_TRUE))
        vcglClearColor(0, 0, 0, 1)
        vcglClearDepthf(1)
        vcglClear(GLbitfield(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT))
        guard GLState.apply(Pipeline(program: colour, state: .opaque3D), resources: resources) else {
            return .failed("opaque 3D pipeline not applied")
        }
        R3.draw(colour, R3.full, z: 0.5, SIMD4<Float>(1, 0, 0, 1))
        R3.draw(colour, R3.full, z: -0.5, green)
        R3.resetState()
        let sampled: RenderTarget
        do { sampled = try resources.makeRenderTarget(width: size, height: size, label: "audit depth texture") } catch {
            return .failed("depth-texture sample target: \(error)")
        }
        target = sampled
        R3.begin(sampled)
        guard GLState.apply(Pipeline(program: sampler, state: .opaque), resources: resources) else {
            return .failed("opaque pipeline not applied")
        }
        vcglActiveTexture(GLenum(GL_TEXTURE0))
        vcglBindTexture(GLenum(GL_TEXTURE_2D), depthTexture)
        sampler.set("uDepth", Int32(0))
        sampler.set("uRect", R3.full)
        sampler.set("uZ", Float(0))
        vcglDrawArrays(GLenum(GL_TRIANGLES), 0, 6)
        vcglBindTexture(GLenum(GL_TEXTURE_2D), 0)
        let bytes = sampled.readPixels()
        guard bytes.count == size * size * 4 else { return .failed(R3.emptyReadBack) }
        let red = R3.pixel(bytes, size / 2, size / 2)[0]
        guard abs(red - 64) <= 2 else { return .failed("centre red \(red), expected 64 ± 2 (window depth 0.25)") }
        return .passed(bytes)
    }

    // MARK: Runner (amendment A3)

    /// The parts `family` needs: one per probe-backed feature among its entries, in `Part` order.
    static func partsNeeded(_ table: RequirementTable4, family: String) -> [Part] {
        var needed = Set<Part>()
        for entry in table.entries where entry.family == family {
            if let part = Feature(rawValue: entry.feature)?.part { needed.insert(part) }
        }
        return Part.allCases.filter(needed.contains)
    }

    /// Runs every family's parts in the current context (call inside a scene's setup), in table order, each with
    /// Round 3's single retry. `stencilSize` replaces the stencil probe's GL query (amendment A5).
    static func runProbes4(_ table: RequirementTable4, _ caps: RenderCapabilities, _ resources: ResourceRegistry,
                           stencilSize: (() -> Int)? = nil) throws -> [String: ProbeResults4] {
        let colour = try resources.program(vertex: R3.vertex, fragment: R3.fragment)
        let two = try resources.program(vertex: R3.vertex, fragment: R3.twoOutputs)
        let instanced = try resources.program(vertex: instancedVertex, fragment: R3.fragment)
        let sampler = try resources.program(vertex: R3.vertex, fragment: depthSample)
        defer {
            resources.release(colour)
            resources.release(two)
            resources.release(instanced)
            resources.release(sampler)
        }
        var results: [String: ProbeResults4] = [:]
        for family in table.families {
            var probes = ProbeResults4()
            for part in partsNeeded(table, family: family) {
                var bits = 0
                let outcome = R3.withRetry {
                    switch part {
                    case .depth: return R3.depthProbe(resources, colour)
                    case .additive: return R3.additiveProbe(resources, colour)
                    case .halfFloat: return R3.halfFloatProbe(caps, resources, colour)
                    case .twoDrawBuffers: return R3.twoDrawBuffersProbe(resources, two)
                    case .stencil:
                        let result = stencilProbe(resources, colour, stencilSize: stencilSize)
                        bits = result.size
                        return result.outcome
                    case .instancing: return instancingProbe(resources, instanced)
                    case .depthTexture: return depthTextureProbe(resources, colour, sampler)
                    }
                }
                probes.outcomes[part] = outcome
                if part == .stencil {
                    switch outcome {
                    case .passed: probes.stencilSize = bits
                    case .failed: probes.stencilSize = 0
                    case .unavailable: probes.stencilSize = nil
                    }
                }
            }
            results[family] = probes
        }
        return results
    }

    /// The attachment (named `<family-key>-<part>`) and the line `PROBE <family-key> <runtime> 64x64 <part>
    /// sha256=<hex>` of a passed part, built with Round 3's `familyKey`, `sha256` and `size` (amendment A1); nil for
    /// any other outcome, so a failed or unavailable part writes no frame.
    static func frame4(family: String, part: Part, runtime: String,
                       outcome: R3.ProbeOutcome) -> (attachment: XCTAttachment, line: String)? {
        guard case .passed(let bytes) = outcome else { return nil }
        let key = R3.familyKey(family)
        let attachment = XCTAttachment(data: Data(bytes), uniformTypeIdentifier: "public.data")
        attachment.name = "\(key)-\(part.rawValue)"
        attachment.lifetime = .keepAlways
        return (attachment, "PROBE \(key) \(runtime) \(size)x\(size) \(part.rawValue) sha256=\(R3.sha256(bytes))")
    }

    // MARK: Pure tests: table (T-R04F02-004)

    /// A small catalog for the in-memory tables: one Crystal solids and one Wave mathematics game.
    static let miniCatalog = ["r04-g01.icy-polyhedron": "Crystal solids", "r04-g05.echo-harmonics": "Wave mathematics"]

    /// A valid one-entry table as a JSON object, ready to be altered by a refusal case.
    static func validTable() -> [String: Any] {
        var entry: [String: Any] = [:]
        entry["family"] = "Crystal solids"
        entry["feature"] = "instancedDraw"
        entry["minimum"] = 1
        entry["games"] = ["r04-g01.icy-polyhedron"]
        entry["reason"] = "instanced crystal facets"
        entry["fallback"] = NSNull()
        var table: [String: Any] = [:]
        table["schema"] = 1
        table["round"] = 4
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
    static func decode(_ object: [String: Any]) throws -> RequirementTable4 {
        try RequirementTable4.decode(JSONSerialization.data(withJSONObject: object), catalog: miniCatalog)
    }

    func testAValidInMemoryTableDecodes() throws {
        let table = try Self.decode(Self.validTable())
        XCTAssertEqual(table.round, 4)
        XCTAssertEqual(table.entries.count, 1)
        XCTAssertEqual(table.families, Self.families)
    }

    func testInvalidTablesAreRefusedBeforeAnyHostExists() throws {
        var schema = Self.validTable()
        schema["schema"] = 2
        var duplicate = Self.validTable()
        let entries = duplicate["entries"] as? [[String: Any]] ?? []
        duplicate["entries"] = entries + entries
        var listedFamily = Self.validTable()
        listedFamily["families"] = Self.families + ["Sound shapes"]
        let key = "Crystal solids/instancedDraw"
        var cases: [(name: String, table: [String: Any], error: TableError4)] = []
        cases.append(("schema", schema, .schema(2)))
        cases.append(("listed family", listedFamily, .unknownFamily("Sound shapes")))
        cases.append(("entry family", Self.altered("family", "Sound shapes"), .unknownFamily("Sound shapes")))
        cases.append(("feature", Self.altered("feature", "geometryShader"), .unknownFeature("geometryShader")))
        cases.append(("minimum", Self.altered("minimum", -1), .negativeMinimum(key)))
        cases.append(("duplicate", duplicate, .duplicate(key)))
        cases.append(("round 3 id", Self.altered("games", ["r03-g01.harmonic-helix"]),
                      .foreignGame("r03-g01.harmonic-helix")))
        cases.append(("other family", Self.altered("games", ["r04-g05.echo-harmonics"]),
                      .foreignGame("r04-g05.echo-harmonics")))
        cases.append(("unknown id", Self.altered("games", ["r04-g99.sample"]), .foreignGame("r04-g99.sample")))
        for refusal in cases {
            XCTAssertThrowsError(try Self.decode(refusal.table), refusal.name) { error in
                XCTAssertEqual(error as? TableError4, refusal.error, refusal.name)
            }
        }
    }

    func testAFallbackOnAPassingEntryIsRefused() throws {
        var entry = Self.entry(.stencilBits, 8)
        entry.fallback = "CPU-projected shadow outline"
        XCTAssertThrowsError(try Self.refuseFallbackOnPass(entry, .passed)) { error in
            XCTAssertEqual(error as? TableError4, .fallbackOnPass("Shadow construction/stencilBits"))
        }
        XCTAssertNoThrow(try Self.refuseFallbackOnPass(entry, .failed(minimum: 8, reported: 0)))
        XCTAssertNoThrow(try Self.refuseFallbackOnPass(entry, .unanswered))
        XCTAssertNoThrow(try Self.refuseFallbackOnPass(Self.entry(.stencilBits, 8), .passed))
    }

    func testTheTrackedTableHas48EntriesAndCoversAllTwentyFiveRound4GamesUnderTheirFamilies() throws {
        let (table, catalog) = try Self.trackedTable()
        XCTAssertEqual(table.round, 4)
        XCTAssertEqual(table.families, Self.families)
        XCTAssertEqual(table.entries.count, 48)
        XCTAssertEqual(catalog.count, 25, "Round 4 ids in the catalog")
        var listed: [String: String] = [:]
        var perFeature: [String: Int] = [:]
        for entry in table.entries {
            perFeature[entry.feature, default: 0] += 1
            for game in entry.games { listed[game] = entry.family }
        }
        XCTAssertEqual(Set(listed.keys), Set(catalog.keys), "every Round 4 id is listed")
        for (game, family) in listed {
            XCTAssertEqual(catalog[game], family, game)
        }
        var expected: [String: Int] = [:]
        for feature in [Feature.depthTarget, .additiveBlend, .fragmentHighp, .textureSize] {
            expected[feature.rawValue] = 8
        }
        expected[Feature.halfFloatTarget.rawValue] = 6
        expected[Feature.drawBuffers.rawValue] = 6
        expected[Feature.stencilBits.rawValue] = 1
        expected[Feature.instancedDraw.rawValue] = 2
        expected[Feature.depthTexture.rawValue] = 1
        XCTAssertEqual(perFeature, expected, "entries per feature (spec clarification of 2026-12-23)")
        var parts = 0
        for family in table.families { parts += Self.partsNeeded(table, family: family).count }
        XCTAssertEqual(parts, 32, "probe parts per runtime")
    }

    // MARK: Pure tests: check (T-R04F02-004)

    /// An entry of `feature` at `minimum` for the check tests, under Shadow construction.
    static func entry(_ feature: Feature, _ minimum: Int) -> Entry {
        Entry(family: "Shadow construction", feature: feature.rawValue, minimum: minimum, games: [], reason: "",
              fallback: nil)
    }

    func testTheRound3KeysAreMappedAsInRound3() {
        var caps = RenderCapabilities()
        caps.maxTextureSize = 4096
        caps.maxDrawBuffers = 4
        caps.fragmentHighp = RenderCapabilities.ShaderPrecision(rangeMin: 127, rangeMax: 127, precisionBits: 23)
        var probes = ProbeResults4()
        probes.outcomes[.depth] = .passed([])
        probes.outcomes[.additive] = .failed("dim overlap")
        probes.outcomes[.halfFloat] = .unavailable("no extension")
        var cases: [(entry: Entry, expected: R3.CheckResult)] = []
        cases.append((Self.entry(.textureSize, 2048), .passed))
        cases.append((Self.entry(.textureSize, 8192), .failed(minimum: 8192, reported: 4096)))
        cases.append((Self.entry(.drawBuffers, 2), .passed))
        cases.append((Self.entry(.drawBuffers, 8), .failed(minimum: 8, reported: 4)))
        cases.append((Self.entry(.fragmentHighp, 23), .passed))
        cases.append((Self.entry(.fragmentHighp, 24), .failed(minimum: 24, reported: 23)))
        cases.append((Self.entry(.depthTarget, 1), .passed))
        cases.append((Self.entry(.additiveBlend, 1), .failed(minimum: 1, reported: 0)))
        cases.append((Self.entry(.halfFloatTarget, 1), .unanswered))
        for item in cases {
            XCTAssertEqual(Self.check4(item.entry, caps, probes: probes), item.expected, item.entry.feature)
        }
        let absent = RenderCapabilities()
        for feature in [Feature.textureSize, .drawBuffers, .fragmentHighp, .depthTarget] {
            XCTAssertEqual(Self.check4(Self.entry(feature, 1), absent, probes: ProbeResults4()), .unanswered,
                           feature.rawValue)
        }
    }

    func testTheThreeNewKeysReadTheirProbes() {
        let caps = RenderCapabilities()
        var passed = ProbeResults4()
        passed.outcomes[.stencil] = .passed([])
        passed.stencilSize = 8
        passed.outcomes[.instancing] = .passed([])
        passed.outcomes[.depthTexture] = .passed([])
        var failed = ProbeResults4()
        failed.outcomes[.stencil] = .failed("outside not clear")
        failed.stencilSize = 0
        failed.outcomes[.instancing] = .failed("quadrants overlap")
        failed.outcomes[.depthTexture] = .failed("centre red 255")
        var unavailable = ProbeResults4()
        unavailable.outcomes[.stencil] = .unavailable("stencil size 0 reported")
        unavailable.outcomes[.instancing] = .unavailable("stub")
        unavailable.outcomes[.depthTexture] = .unavailable("stub")
        var cases: [(feature: Feature, minimum: Int)] = []
        cases.append((.stencilBits, 8))
        cases.append((.instancedDraw, 1))
        cases.append((.depthTexture, 1))
        for item in cases {
            let entry = Self.entry(item.feature, item.minimum)
            let name = item.feature.rawValue
            XCTAssertEqual(Self.check4(entry, caps, probes: passed), .passed, name)
            XCTAssertEqual(Self.check4(entry, caps, probes: failed), .failed(minimum: item.minimum, reported: 0), name)
            XCTAssertEqual(Self.check4(entry, caps, probes: unavailable), .unanswered, name)
            XCTAssertEqual(Self.check4(entry, caps, probes: ProbeResults4()), .unanswered, "\(name) not run")
        }
        var wide = passed
        wide.stencilSize = 16
        XCTAssertEqual(Self.check4(Self.entry(.stencilBits, 8), caps, probes: wide), .passed)
        XCTAssertEqual(Self.check4(Self.entry(.stencilBits, 24), caps, probes: wide),
                       .failed(minimum: 24, reported: 16))
    }

    func testTheFeaturePartMapping() {
        XCTAssertEqual(Feature.allCases.count, 9)
        XCTAssertEqual(Part.allCases.count, 7)
        XCTAssertEqual(Feature.stencilBits.part, .stencil)
        XCTAssertEqual(Feature.instancedDraw.part, .instancing)
        XCTAssertEqual(Feature.depthTexture.part, .depthTexture)
        XCTAssertEqual(Feature.drawBuffers.part, .twoDrawBuffers)
        XCTAssertNil(Feature.fragmentHighp.part)
        XCTAssertNil(Feature.textureSize.part)
        for part in Part.allCases.prefix(4) {
            XCTAssertNotNil(R3.Probe(rawValue: part.rawValue), "Round 3 part names are kept: \(part.rawValue)")
        }
    }

    // MARK: Forced unavailable (T-R04F02-010, amendment A5)

    func testAStencilReaderReportingZeroIsUnavailableAndWritesNoFrame() throws {
        let host = try RenderHost(scene: ClearColorScene(red: 0, green: 0, blue: 0))
        defer { host.destroy() }
        var outcome: R3.ProbeOutcome?
        var setupError: String?
        host.replaceScene(ProbeScene(setup: { ctx in
            do {
                let colour = try ctx.resources.program(vertex: R3.vertex, fragment: R3.fragment)
                defer { ctx.resources.release(colour) }
                outcome = Self.stencilProbe(ctx.resources, colour, stencilSize: { 0 }).outcome
            } catch { setupError = "\(error)" }
        }))
        XCTAssertNil(setupError, "probe program")
        guard let outcome else { return XCTFail("the stencil probe did not run") }
        guard case .unavailable = outcome else { return XCTFail("expected unavailable, got \(outcome)") }
        XCTAssertNil(Self.frame4(family: "Shadow construction", part: .stencil, runtime: "0", outcome: outcome),
                     "an unavailable part produces no frame, attachment or PROBE line")
        var probes = ProbeResults4()
        probes.outcomes[.stencil] = outcome
        XCTAssertEqual(Self.check4(Self.entry(.stencilBits, 8), host.capabilities, probes: probes), .unanswered)
    }

    // MARK: Simulator test (T-R04F02-005, 009)

    func testEveryTableEntryIsAnsweredOnAFreshHost() throws {
        let (table, _) = try Self.trackedTable()
        let host = try RenderHost(scene: ClearColorScene(red: 0, green: 0, blue: 0))
        defer { host.destroy() }
        let caps = host.capabilities
        let runtime = UIDevice.current.systemVersion
        var results: [String: ProbeResults4] = [:]
        var setupError: String?
        host.replaceScene(ProbeScene(setup: { ctx in
            do { results = try Self.runProbes4(table, caps, ctx.resources) } catch { setupError = "\(error)" }
        }))
        XCTAssertNil(setupError, "probe programs")
        var frames = 0, expectedFrames = 0
        for family in table.families {
            let probes = results[family] ?? ProbeResults4()
            for part in Self.partsNeeded(table, family: family) {
                expectedFrames += 1
                let outcome = probes.outcomes[part] ?? .failed("not run")
                guard let frame = Self.frame4(family: family, part: part, runtime: runtime, outcome: outcome) else {
                    print("PROBE-NOT-PASSED \(R3.familyKey(family)) \(runtime) \(part.rawValue) \(outcome)")
                    XCTFail("\(family) \(part.rawValue): \(outcome)")
                    continue
                }
                add(frame.attachment)
                print(frame.line)
                frames += 1
            }
        }
        XCTAssertEqual(expectedFrames, 32, "probe parts per runtime")
        XCTAssertEqual(frames, expectedFrames, "one frame per family and probe part")
        var bad = 0
        for entry in table.entries {
            let result = Self.check4(entry, caps, probes: results[entry.family] ?? ProbeResults4())
            do { try Self.refuseFallbackOnPass(entry, result) } catch {
                XCTFail("\(entry.family) \(entry.feature) passes but names a fallback: \(error)")
            }
            switch result {
            case .passed:
                break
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
