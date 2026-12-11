// PrismPartCodes — feature R03-G08-05 T-R03G0805-009, 011 (agent A) (FR-R03G0805-002, 004, 005, 006; data-model.md
// §PrismPartCodes, §PrismStateUniforms; research D1, D2, D4; spec clarification 1 and §Input schema "Part codes";
// plan §Implementation decisions (probe T-002), §Analysis amendments A1, A2; contract
// specs/r03-g08-05-glsl-lighting-and-post-processing-v/contracts/look.md). What the look portrays of the crystal: the
// part code of every light, rings, cages, chamber and source vertex, and the state uniforms (per packet the facet
// intensities, per ring its full flag, per cage its lit flag, per chamber its dial, the solved flag and the palette).
// Pure CPU truth from the snapshot's records (built from `PhasePrismCrystal` by R03-G08-04); drawing never feeds back
// into the rules.
//
// Part codes (research D1, clarification 1) follow from the R03-G08-04 merge order and exact vertex counts, never from
// positions, through the shared `VertexCode` (a coded copy writes uv.x = code ÷ scale and keeps positions, normals,
// indices and uv.y). Each run length is the vertex count of one shape built with the compiler's own shared call,
// arguments and detail row (probe T-002: box 380, 212, 212, 92; capsule 74, 44, 44, 22; sphere 4s² + 1; band
// 5 (s + 1) on rows 0 … 3):
// - light p (scale 64): code f + 1 for the sphere of lit facet f = (k − 1) · lanes + l (``PrismPartCodes/facetIndex(
//   layer:lane:lanes:)``), facets with a numerator above 0 in row-major order (at most 48 facets);
// - rings 0 (scale 32): code r + 1 for the band of ring r, packet then bead order (at most 24 rings);
// - cages 0 (scale 16): code t + 1 for the four capsule bars of trap t (at most 12 traps);
// - chamber i (scale 8): code 0 body box, 1 the arm marks (arm spheres), 2 the hub sphere (adjustable) or lock box
//   (fixed), 3 the pointer capsule;
// - source p (scale 8): code 0 emitter sphere, 1 the harmonic marks (harmonic spheres), 2 the collar band (only when
//   the packet is adjustable);
// - frame 0: no copy (nil; drawn as compiled, all metal).
// A total that differs from the mesh's vertex count, an index outside the level or the snapshot's records, a refused
// mesh builder or any `VertexCodeError` is `PrismLookError.codes(part: "<kind> <index>")`;
// ``PrismPartCodes/codedParts(_:level:)`` then keeps that part with uv.x 0 on every vertex (`VertexCode.uncoded`) and
// names the first failure in its reason.
//
// State uniforms (research D2): from the snapshot's records and the palette argument only (the level has no palette;
// the drawing passes `PrismPalette(name: entry.palette)`). Arrays are sized at the rules maxima (analysis A1): 48
// intensities per packet (6 lanes × 8 layers) for 3 packets, 24 ring flags (3 packets × 8 beads), 12 cage flags,
// 24 dials. Nothing here reads time, randomness, GPU state or UIKit.
import PhasePrismCore
import VisualCoreMath
import VisualCoreScenes

/// The part codes of light, rings, cages, chamber and source meshes (see the file header for the rules).
///
/// Range: parts of a snapshot compiled from the level. Cost: O(vertices) per part plus one reference shape per kind.
/// Deterministic.
public enum PrismPartCodes {
    /// The code scale of a light part: 64 (codes 0 … 48; a power of two, so code ÷ 64 is exact in float).
    public static let lightScale: Int = 64
    /// The code scale of the rings part: 32 (codes 0 … 24; exact in float).
    public static let ringScale: Int = 32
    /// The code scale of the cages part: 16 (codes 0 … 12; exact in float).
    public static let cageScale: Int = 16
    /// The code scale of a chamber part: 8 (codes 0 … 3; exact in float).
    public static let chamberScale: Int = 8
    /// The code scale of a source part: 8 (codes 0 … 2; exact in float).
    public static let sourceScale: Int = 8

    /// The facet index of (`layer`, `lane`): (layer − 1) · lanes + lane, the row-major index of the light records and
    /// of `PrismStateUniforms.intensities`; the light code is this index + 1.
    ///
    /// Range: `layer` 1 … layers, `lane` 0 ..< lanes give 0 ..< layers · lanes (any integers are computed). Cost:
    /// O(1). Deterministic.
    public static func facetIndex(layer: Int, lane: Int, lanes: Int) -> Int {
        (layer - 1) * lanes + lane
    }

    // MARK: Runs

    /// The runs of a light part whose packet has the row-major `numerators` (the snapshot's
    /// `PrismLightRecord.numerators`) at `detail`: per facet f with a numerator above 0, in order, one run of the
    /// sphere count with code f + 1.
    ///
    /// - Parameters:
    ///   - level: The checked level.
    ///   - numerators: layers × lanes numerators, row-major.
    ///   - detail: The snapshot's detail row.
    /// - Throws: `.codes(part: "light")` for a numerator count other than layers × lanes, more facets than the scale
    ///   holds, no lit facet or a refused sphere.
    /// - Complexity: O(facets + sphere segments²). Deterministic.
    public static func lightRuns(level: PhasePrismLevel, numerators: [Int],
                                 detail: PrismSceneDetail) throws(PrismLookError) -> [VertexCodeRun] {
        let name: String = PrismPartKind.light.rawValue
        guard level.lanes > 0, numerators.count == level.layers * level.lanes,
              numerators.count < lightScale else { throw .codes(part: name) }
        guard let first = numerators.firstIndex(where: { $0 > 0 }) else { throw .codes(part: name) }
        let layer: Int = first / level.lanes + 1
        guard layer <= 16 else { throw .codes(part: name) }
        let radius: Double = PhasePrismSceneCompiler.lightRadius(numerator: numerators[first], layer: layer)
        let sphere: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: Vec3(0, 0, 0), radius: radius, segments: detail.sphereSegments)
        }
        var runs: [VertexCodeRun] = []
        for (facet, numerator) in numerators.enumerated() where numerator > 0 {
            runs.append(VertexCodeRun(count: sphere, code: facet + 1))
        }
        return runs
    }

    /// The runs of the rings part of `level` at `detail`: per target bead in packet then bead order (ring r), one run
    /// of the band count with code r + 1.
    ///
    /// - Throws: `.codes(part: "rings 0")` for no ring, more rings than the scale holds or a refused band.
    /// - Complexity: O(rings + band segments). Deterministic.
    public static func ringRuns(level: PhasePrismLevel,
                                detail: PrismSceneDetail) throws(PrismLookError) -> [VertexCodeRun] {
        let name: String = "\(PrismPartKind.rings.rawValue) 0"
        var rings: Int = 0
        for packet in level.packets {
            rings += packet.beads.count
        }
        guard rings > 0, rings < ringScale else { throw .codes(part: name) }
        let band: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.band(inner: PhasePrismSceneCompiler.ringInner, outer: PhasePrismSceneCompiler.ringOuter,
                          bottom: -PhasePrismSceneCompiler.ringHalfHeight, top: PhasePrismSceneCompiler.ringHalfHeight,
                          segments: detail.bandSegments)
        }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(rings)
        for ring in 0..<rings {
            runs.append(VertexCodeRun(count: band, code: ring + 1))
        }
        return runs
    }

    /// The runs of the cages part of `level` at `detail`: per trap t in order, one run of four capsule bars' count with
    /// code t + 1.
    ///
    /// - Throws: `.codes(part: "cages 0")` for no trap, more traps than the scale holds or a refused capsule.
    /// - Complexity: O(traps + capsule segments²). Deterministic.
    public static func cageRuns(level: PhasePrismLevel,
                                detail: PrismSceneDetail) throws(PrismLookError) -> [VertexCodeRun] {
        let name: String = "\(PrismPartKind.cages.rawValue) 0"
        guard !level.traps.isEmpty, level.traps.count < cageScale else { throw .codes(part: name) }
        let half: Double = PhasePrismSceneCompiler.barHalfLength
        let bar: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: Vec3(0, -half, 0), to: Vec3(0, half, 0), radius: PhasePrismSceneCompiler.barRadius,
                             segments: detail.capsuleSegments)
        }
        var runs: [VertexCodeRun] = []
        runs.reserveCapacity(level.traps.count)
        for trap in 0..<level.traps.count {
            runs.append(VertexCodeRun(count: 4 * bar, code: trap + 1))
        }
        return runs
    }

    /// The runs of chamber `chamber` of `level` at `detail`: the body box (code 0), the arm marks (arm spheres, code
    /// 1, absent for arm 0), the hub sphere (adjustable) or lock box (fixed) (code 2), the pointer capsule (code 3),
    /// each count from one shape built with the compiler's own call.
    ///
    /// - Throws: `.codes(part: "chamber <chamber>")` for a chamber outside the level or a refused shape.
    /// - Complexity: O(bevel segments² + sphere segments² + capsule segments²). Deterministic.
    public static func chamberRuns(level: PhasePrismLevel, chamber: Int,
                                   detail: PrismSceneDetail) throws(PrismLookError) -> [VertexCodeRun] {
        let name: String = "\(PrismPartKind.chamber.rawValue) \(chamber)"
        guard chamber >= 0, chamber < level.chambers.count else { throw .codes(part: name) }
        let info: PrismChamber = level.chambers[chamber]
        let body: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.bevelledBox(size: Vec3(PhasePrismSceneCompiler.bodyLength, PhasePrismSceneCompiler.bodyThickness,
                                            PhasePrismSceneCompiler.bodyThickness),
                                 radius: PhasePrismSceneCompiler.bodyBevel, segments: detail.bevelSegments)
        }
        var runs: [VertexCodeRun] = [VertexCodeRun(count: body, code: 0)]
        if info.arm > 0 {
            let mark: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.sphere(centre: Vec3(0, 0, 0), radius: PhasePrismSceneCompiler.armMarkRadius,
                                segments: detail.sphereSegments)
            }
            runs.append(VertexCodeRun(count: info.arm * mark, code: 1))
        }
        let hub: Int
        if info.adjustable {
            hub = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.sphere(centre: Vec3(0, 0, 0), radius: PhasePrismSceneCompiler.hubRadius,
                                segments: detail.sphereSegments)
            }
        } else {
            let size: Double = PhasePrismSceneCompiler.lockSize
            hub = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.bevelledBox(size: Vec3(size, size, size), radius: PhasePrismSceneCompiler.guideBevel,
                                     segments: detail.bevelSegments)
            }
        }
        runs.append(VertexCodeRun(count: hub, code: 2))
        let length: Double = PhasePrismSceneCompiler.pointerLength
        let pointer: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.capsule(from: Vec3(0, 0, 0), to: Vec3(0, length, 0), radius: PhasePrismSceneCompiler.pointerRadius,
                             segments: detail.capsuleSegments)
        }
        runs.append(VertexCodeRun(count: pointer, code: 3))
        return runs
    }

    /// The runs of packet `packet`'s source showing `harmonic` at `detail`: the emitter sphere (code 0), the harmonic
    /// marks (harmonic spheres, code 1, absent for harmonic 0), the collar band (code 2, only when the packet is
    /// adjustable), each count from one shape built with the compiler's own call.
    ///
    /// - Throws: `.codes(part: "source <packet>")` for a packet outside the level or a refused shape.
    /// - Complexity: O(sphere segments² + band segments). Deterministic.
    public static func sourceRuns(level: PhasePrismLevel, packet: Int, harmonic: Int,
                                  detail: PrismSceneDetail) throws(PrismLookError) -> [VertexCodeRun] {
        let name: String = "\(PrismPartKind.source.rawValue) \(packet)"
        guard packet >= 0, packet < level.packets.count else { throw .codes(part: name) }
        let emitter: Int = try vertices(name) { () throws(MeshError) -> Mesh in
            try Mesh.sphere(centre: Vec3(0, 0, 0), radius: PhasePrismSceneCompiler.emitterRadius,
                            segments: detail.sphereSegments)
        }
        var runs: [VertexCodeRun] = [VertexCodeRun(count: emitter, code: 0)]
        if harmonic > 0 {
            let mark: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.sphere(centre: Vec3(0, 0, 0), radius: PhasePrismSceneCompiler.harmonicMarkRadius,
                                segments: detail.sphereSegments)
            }
            runs.append(VertexCodeRun(count: harmonic * mark, code: 1))
        }
        if level.packets[packet].isAdjustable {
            let collar: Int = try vertices(name) { () throws(MeshError) -> Mesh in
                try Mesh.band(inner: PhasePrismSceneCompiler.collarInner, outer: PhasePrismSceneCompiler.collarOuter,
                              bottom: -PhasePrismSceneCompiler.collarHalfHeight,
                              top: PhasePrismSceneCompiler.collarHalfHeight, segments: detail.bandSegments)
            }
            runs.append(VertexCodeRun(count: collar, code: 2))
        }
        return runs
    }

    // MARK: Coded parts

    /// The drawable copy of `part` (see the file header): light, rings, cages, chamber and source coded by their runs
    /// and scales; nil for the frame (drawn from its own mesh).
    ///
    /// - Parameters:
    ///   - part: A part of `snapshot`.
    ///   - snapshot: The snapshot compiled from `level`; its detail row is `PrismSceneDetail.table[detailTier]`, a
    ///     light reads `lights[packet].numerators` and a source `lights[packet].harmonic`.
    ///   - level: The checked level.
    /// - Throws: `.codes(part: "<kind> <index>")` for an index outside the level or the records, run totals that
    ///   differ from the vertex count, a refused shape or a refused `VertexCode` call.
    /// - Complexity: O(part vertices) plus the reference shapes. Deterministic.
    public static func coded(_ part: PrismScenePart, snapshot: PrismSceneSnapshot,
                             level: PhasePrismLevel) throws(PrismLookError) -> Mesh? {
        let name: String = "\(part.kind.rawValue) \(part.index)"
        let row: Int = min(max(snapshot.detailTier, 0), PrismSceneDetail.table.count - 1)
        let detail: PrismSceneDetail = PrismSceneDetail.table[row]
        let runs: [VertexCodeRun]
        let scale: Int
        do throws(PrismLookError) {
            switch part.kind {
            case .frame:
                return nil
            case .light:
                guard part.index >= 0, part.index < snapshot.lights.count else { throw .codes(part: name) }
                runs = try lightRuns(level: level, numerators: snapshot.lights[part.index].numerators, detail: detail)
                scale = lightScale
            case .rings:
                runs = try ringRuns(level: level, detail: detail)
                scale = ringScale
            case .cages:
                runs = try cageRuns(level: level, detail: detail)
                scale = cageScale
            case .chamber:
                runs = try chamberRuns(level: level, chamber: part.index, detail: detail)
                scale = chamberScale
            case .source:
                guard part.index >= 0, part.index < snapshot.lights.count else { throw .codes(part: name) }
                runs = try sourceRuns(level: level, packet: part.index,
                                      harmonic: snapshot.lights[part.index].harmonic, detail: detail)
                scale = sourceScale
            }
        } catch {
            throw .codes(part: name)
        }
        do throws(VertexCodeError) {
            return try VertexCode.coded(part.mesh, runs: runs, scale: scale)
        } catch {
            throw .codes(part: name)
        }
    }

    /// Every part of `snapshot` ready to draw: light, rings, cages, chamber and source parts coded
    /// (``coded(_:snapshot:level:)``), the frame unchanged.
    ///
    /// A part that cannot be coded keeps its mesh with uv.x = 0 on every vertex (`VertexCode.uncoded`: code 0, the
    /// body, emitter or quiet class) and `reason` is the first failure's description (for example
    /// `codes(part: "light 0")`); nil when every part was coded. Every other part is unaffected.
    ///
    /// Range: `snapshot` compiled from `level`. Cost: O(Σ part vertices). Deterministic.
    public static func codedParts(_ snapshot: PrismSceneSnapshot,
                                  level: PhasePrismLevel) -> (parts: [PrismScenePart], reason: String?) {
        var parts: [PrismScenePart] = []
        var reason: String?
        parts.reserveCapacity(snapshot.parts.count)
        for part in snapshot.parts {
            let mesh: Mesh
            do throws(PrismLookError) {
                mesh = try coded(part, snapshot: snapshot, level: level) ?? part.mesh
            } catch {
                mesh = VertexCode.uncoded(part.mesh)
                if reason == nil {
                    reason = String(describing: error)
                }
            }
            parts.append(PrismScenePart(kind: part.kind, index: part.index, role: part.role, mesh: mesh))
        }
        return (parts, reason)
    }

    // MARK: Helpers

    /// The vertex count of the mesh `make` builds; a `MeshError` becomes `.codes(part: name)`.
    ///
    /// Cost: the build. Deterministic when `make` is.
    static func vertices(_ name: String, _ make: () throws(MeshError) -> Mesh) throws(PrismLookError) -> Int {
        do throws(MeshError) {
            return try make().positions.count
        } catch {
            throw .codes(part: name)
        }
    }
}

/// The state uniforms of a snapshot (research D2): the core's truth as recorded in the snapshot, so a setting change
/// changes these values and no rings or cages mesh (FR-R03G0805-004).
///
/// Range: `intensities` exactly 3 × 48 floats in 0 … 1, `rings` 24, `cages` 12 floats each 0 or 1, `dials` 24 floats
/// in 0 … 3; zero padding beyond the level's counts. Cost: computed once per snapshot, O(packets · facets + rings +
/// cages + chambers). Deterministic.
public struct PrismStateUniforms: Sendable, Equatable {
    /// The facet slots per packet (`float u_intensity[48]`): 48, the most facets of a level (6 lanes × 8 layers).
    public static let maxFacets: Int = 48
    /// The ring flags (`float u_rings[24]`): 24, the most target beads of a level (3 packets × 8 beads).
    public static let maxRings: Int = 24
    /// The cage flags (`float u_cages[12]`): 12, the most traps of a level.
    public static let maxCages: Int = 12
    /// The dial slots: 24, the most chambers of a level.
    public static let maxChambers: Int = 24
    /// The packet slots: 3, the most packets of a level.
    public static let maxPackets: Int = 3

    /// Per packet slot (exactly 3) per facet f (exactly 48): numerators[f] ÷ 4^layer with layer = f ÷ lanes + 1 (the
    /// exact intensity of the packet's light there); 0 for a dark facet, a facet beyond the level and an absent packet.
    public let intensities: [[Float]]
    /// Per ring in record order (packet then bead), 1 when the ring is full, else 0; 0 beyond the rings; exactly 24.
    public let rings: [Float]
    /// Per trap in record order, 1 when a packet lights it, else 0; 0 beyond the traps; exactly 12.
    public let cages: [Float]
    /// Per chamber in level order its dial 0 … 3; 0 beyond the chambers; exactly 24.
    public let dials: [Float]
    /// Whether the judgement is "solved".
    public let solved: Bool
    /// The palette the drawing shows (from the curriculum entry; the level has none).
    public let palette: PrismPalette

    /// The uniforms of `snapshot` (see the type's documentation and the file header).
    ///
    /// - Parameters:
    ///   - snapshot: A snapshot compiled from `level`.
    ///   - level: The checked level (its lane count maps a facet index to its layer).
    ///   - palette: The palette of the curriculum entry (`PrismPalette(name: entry.palette)`).
    /// - Complexity: O(packets · facets + rings + cages + chambers). Deterministic; never traps (records beyond the
    ///   rules maxima are ignored).
    public init(snapshot: PrismSceneSnapshot, level: PhasePrismLevel, palette: PrismPalette) {
        let lanes: Int = max(level.lanes, 1)
        var intensities: [[Float]] = Array(repeating: Array(repeating: 0, count: PrismStateUniforms.maxFacets),
                                           count: PrismStateUniforms.maxPackets)
        for record in snapshot.lights where record.packet >= 0 && record.packet < PrismStateUniforms.maxPackets {
            for (facet, numerator) in record.numerators.enumerated()
            where numerator > 0 && facet < PrismStateUniforms.maxFacets {
                let layer: Int = facet / lanes + 1
                guard layer <= 16 else { continue }
                let denominator: Double = Double(1 << (2 * layer))
                intensities[record.packet][facet] = Float(Double(numerator) / denominator)
            }
        }
        var rings: [Float] = Array(repeating: 0, count: PrismStateUniforms.maxRings)
        for (index, record) in snapshot.rings.enumerated() where index < PrismStateUniforms.maxRings && record.full {
            rings[index] = 1
        }
        var cages: [Float] = Array(repeating: 0, count: PrismStateUniforms.maxCages)
        for (index, record) in snapshot.cages.enumerated() where index < PrismStateUniforms.maxCages && record.lit {
            cages[index] = 1
        }
        var dials: [Float] = Array(repeating: 0, count: PrismStateUniforms.maxChambers)
        for record in snapshot.chambers where record.chamber >= 0 && record.chamber < PrismStateUniforms.maxChambers {
            dials[record.chamber] = Float(record.dial)
        }
        self.intensities = intensities
        self.rings = rings
        self.cages = cages
        self.dials = dials
        self.solved = snapshot.judgement == "solved"
        self.palette = palette
    }
}
