// ColorVaultsSceneProbeTests — feature R03-G16-04 T-R03G1604-008 (lead; drafted by agent B) (FR-R03G1604-010;
// research D4; checklist CHK002, CHK017, CHK018). A non-failing probe: it asserts nothing and only prints PROBE lines;
// a thrown error is printed as `PROBE error <text>`.
//
// Phase 1 (before the scene compiler exists): the pieces of research D2 and the rules maximum of spec §Model
// predictions, built from the shared VisualCoreScenes builders only (`MeshOutline.annularSector`, `polar`,
// `Mesh.flatPrism`, `sectorRing`, `dialMark`, `sphere`, `capsule`, `tube`, `CubicBezierChain`, `merged`), with an
// inline copy of the research D1 layout and a literal rules-maximum level. Lines, per detail row r = 0 … 3:
//   PROBE piece row <r> tile <v> <t> gate-turn <v> <t> gate-pinned <v> <t> floor <v> <t> tube <v> <t> bar <v> <t>
//         beacon-circle3 <v> <t> star <v> <t>
//   PROBE rules-max row <r> vertices <v> parts 15
// Every rules-maximum part is validated closed; a part that is not prints `PROBE error rules-max row <r> <part>
// <first line>`.
//
// REMOVE AT T-R03G1604-021: the fileprivate helpers below (`ProbeDetail`, `ProbeRoom`, `probeRooms`,
// `probeRulesMaximumLevel` and the piece and part builders) are a phase-1 copy of the compiler's layout and part
// rules; phase 2 reads the compiled scenes instead. Their names are not on the frozen name list.
import ColorVaultsCore
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes

/// One detail row of research D4 (phase-1 copy; remove at T-021). Cost: O(1).
fileprivate struct ProbeDetail {
    /// Arc steps per tile.
    let arc: Int
    /// Sphere segments.
    let sphere: Int
    /// Capsule segments.
    let capsule: Int
    /// Bevel segments.
    let bevel: Int
    /// Tube sides.
    let sides: Int
    /// Path samples Q.
    let samples: Int
}

/// The four detail rows of research D4 (phase-1 copy; remove at T-021).
fileprivate let probeRows: [ProbeDetail] = [
    ProbeDetail(arc: 4, sphere: 6, capsule: 4, bevel: 3, sides: 10, samples: 16),
    ProbeDetail(arc: 3, sphere: 5, capsule: 3, bevel: 2, sides: 8, samples: 12),
    ProbeDetail(arc: 2, sphere: 4, capsule: 3, bevel: 2, sides: 6, samples: 8),
    ProbeDetail(arc: 1, sphere: 3, capsule: 2, bevel: 1, sides: 4, samples: 6),
]

/// One room of the research D1 layout (phase-1 copy; remove at T-021). Cost: O(1).
fileprivate struct ProbeRoom {
    /// Centre x.
    let x: Double
    /// Centre z.
    let z: Double
    /// Circumradius.
    let r: Double
    /// Floor bottom y.
    let bottom: Double
    /// Floor top y.
    let top: Double
}

/// The research D1 layout of `parents` (phase-1 copy; remove at T-021): chamber 0 at the origin, radius 4.0; child j
/// of c at 0.5 R toward φ = π/2 + 2π j ÷ c, radius 0.38 R; floors 0.14 d … 0.14 d + 0.10. Cost: O(n²).
fileprivate func probeRooms(_ parents: [Int]) -> [ProbeRoom] {
    let n: Int = parents.count
    var xs: [Double] = Array(repeating: 0, count: n)
    var zs: [Double] = Array(repeating: 0, count: n)
    var rs: [Double] = Array(repeating: 4.0, count: n)
    var ds: [Int] = Array(repeating: 0, count: n)
    for k in 0..<n {
        var kids: [Int] = []
        for child in 1..<n where parents[child] == k { kids.append(child) }
        for (j, child) in kids.enumerated() {
            let phi: Double = Double.pi / 2 + 2 * Double.pi * Double(j) / Double(kids.count)
            let offset: Double = 0.5 * rs[k]
            xs[child] = xs[k] + offset * cos(phi)
            zs[child] = zs[k] - offset * sin(phi)
            rs[child] = 0.38 * rs[k]
            ds[child] = ds[k] + 1
        }
    }
    var rooms: [ProbeRoom] = []
    for k in 0..<n {
        let bottom: Double = 0.14 * Double(ds[k])
        rooms.append(ProbeRoom(x: xs[k], z: zs[k], r: rs[k], bottom: bottom, top: bottom + 0.10))
    }
    return rooms
}

/// The rules maximum of spec §Model predictions (phase-1 literal; remove at T-021): 12 chambers (0 holds 1, 2, 3;
/// 1 holds 4, 5, 6; 2 holds 7, 8, 9; 3 holds 10, 11; 21 walls), source hue 2, every shift 0 and every filter clear, so
/// every inner chamber is lit with hue 2 and all 21 walls clash; gates 2 … 11 pinned (10), gate 1 turnable; every
/// inner chamber targets hue 2 (circle, three marks). Throws the level's `ColorVaultsError`.
fileprivate func probeRulesMaximumLevel() throws(ColorVaultsError) -> ColorVaultsLevel {
    try ColorVaultsLevel(id: "r03-g16-probe-rules-max", parents: [-1, 0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3], source: 2,
                         shifts: Array(repeating: 0, count: 12), filterStarts: Array(repeating: 0, count: 12),
                         filterWidths: Array(repeating: 0, count: 12), pinned: [2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
                         targets: [-1] + Array(repeating: 2, count: 11), budget: 12)
}

/// The hexagonal floor prism of `room` (research D2). Throws `MeshError`.
fileprivate func probeFloor(_ room: ProbeRoom) throws(MeshError) -> Mesh {
    let outline: [Vec2] = try MeshOutline.polar(radii: Array(repeating: room.r, count: 6), samples: 1,
                                                from: Double.pi / 2)
    return try Mesh.flatPrism(outline: outline, depth: 0.10, centre: Vec3(room.x, room.bottom + 0.05, room.z))
}

/// One tile of a gate wheel: tile 0 (north) of `room`, 0.06 r tall (research D2). Throws `MeshError`.
fileprivate func probeTile(_ room: ProbeRoom, detail: ProbeDetail) throws(MeshError) -> Mesh {
    let half: Double = 0.8 * (2 * Double.pi / 12) / 2
    let outline: [Vec2] = try MeshOutline.annularSector(inner: 1.04 * room.r, outer: 1.12 * room.r,
                                                        from: Double.pi / 2 - half, to: Double.pi / 2 + half,
                                                        steps: detail.arc)
    let height: Double = 0.06 * room.r
    return try Mesh.flatPrism(outline: outline, depth: height,
                              centre: Vec3(room.x, room.bottom + height / 2, room.z))
}

/// Gate wheel of `room` with filter `start`/`width`, pointer on `hue`, a sphere when `turns` else a cube
/// (research D2). Throws `MeshError`.
fileprivate func probeGate(_ room: ProbeRoom, start: Int, width: Int, hue: Int, turns: Bool,
                           detail: ProbeDetail) throws(MeshError) -> Mesh {
    let r: Double = room.r
    var heights: [Double] = []
    for i in 0..<12 {
        let onArc: Bool = HueStep(wrapping: i).isOnArc(from: HueStep(wrapping: start), width: width)
        heights.append(onArc ? 0.18 * r : 0.06 * r)
    }
    let ring: Mesh = try Mesh.sectorRing(around: Vec3(room.x, room.bottom, room.z), inner: 1.04 * r,
                                         outer: 1.12 * r, heights: heights, share: 0.8, firstSpoke: 0,
                                         steps: detail.arc)
    let phi: Double = Double.pi / 2 - 2 * Double.pi * Double(hue) / 12
    let centre: Vec3 = Vec3(room.x + 1.08 * r * cos(phi), room.bottom + heights[hue] + 0.07 * r,
                            room.z - 1.08 * r * sin(phi))
    let pointer: Mesh = try Mesh.dialMark(at: centre, adjustable: turns, radius: 0.06 * r, cubeSize: 0.12 * r,
                                          cubeBevel: 0.03 * r, sphereSegments: detail.sphere,
                                          bevelSegments: detail.bevel)
    return try Mesh.merged([ring, pointer])
}

/// The light tube from `parent` into `room` (research D2). Throws `MeshError`.
fileprivate func probeTube(from parent: ProbeRoom, to room: ProbeRoom, detail: ProbeDetail) throws(MeshError) -> Mesh {
    let dx: Double = room.x - parent.x
    let dz: Double = room.z - parent.z
    let distance: Double = (dx * dx + dz * dz).squareRoot()
    let p0: Vec3 = Vec3(parent.x + 0.04 * parent.r * dx / distance, parent.top + 0.02,
                        parent.z + 0.04 * parent.r * dz / distance)
    let p3: Vec3 = Vec3(room.x, room.top + 0.02, room.z)
    let lift: Vec3 = Vec3(0, 0.25 + 0.5 * distance, 0)
    let chain: CubicBezierChain = try CubicBezierChain(points: [p0, p0 + lift, p3 + lift, p3], closed: false)
    var path: [Vec3] = []
    for q in 0...detail.samples {
        path.append(chain.position(segment: 0, t: Double(q) / Double(detail.samples)))
    }
    return try Mesh.tube(path: path, radius: 0.06 * room.r, sides: detail.sides, caps: true, closed: false)
}

/// The clash bar between `a` and `b`, number `index` (research D2). Throws `MeshError`.
fileprivate func probeBar(_ a: ProbeRoom, _ b: ProbeRoom, index: Int, detail: ProbeDetail) throws(MeshError) -> Mesh {
    let y: Double = max(a.top, b.top) + 0.30 + 0.01 * Double(index)
    return try Mesh.capsule(from: Vec3(a.x, y, a.z), to: Vec3(b.x, y, b.z), radius: 0.03, segments: detail.capsule)
}

/// The beacon of stored target `target` over `room`: glyph or dark-star prism plus its marks (research D2). Throws
/// `MeshError`.
fileprivate func probeBeacon(_ room: ProbeRoom, target: Int, detail: ProbeDetail) throws(MeshError) -> Mesh {
    let r: Double = room.r
    var outline: [Vec2]
    var marks: Int = 0
    if target == 12 {
        var radii: [Double] = []
        for _ in 0..<4 {
            radii.append(0.30 * r)
            radii.append(0.12 * r)
        }
        outline = try MeshOutline.polar(radii: radii, samples: 1, from: Double.pi / 2)
    } else {
        let glyph: HueGlyph = HueStep(wrapping: target).glyph
        marks = glyph.marks
        let counts: [Int] = [12, 3, 4, 4]
        let starts: [Double] = [Double.pi / 2, Double.pi / 2, Double.pi / 4, Double.pi / 2]
        outline = try MeshOutline.polar(radii: Array(repeating: 0.30 * r, count: counts[glyph.shape]), samples: 1,
                                        from: starts[glyph.shape])
    }
    var meshes: [Mesh] = [try Mesh.flatPrism(outline: outline, depth: 0.05 * r,
                                             centre: Vec3(room.x, room.top + 0.40 * r, room.z))]
    let markY: Double = room.top + 0.40 * r + 0.05 * r / 2 + 0.01 * r + 0.05 * r
    for m in 0..<marks {
        let x: Double = room.x + (Double(m) - Double(marks - 1) / 2) * 0.14 * r
        meshes.append(try Mesh.sphere(centre: Vec3(x, markY, room.z), radius: 0.05 * r, segments: detail.sphere))
    }
    return try Mesh.merged(meshes)
}

/// "<vertices> <triangles>" of `mesh`. Cost: O(1).
fileprivate func probeCounts(_ mesh: Mesh) -> String {
    "\(mesh.positions.count) \(mesh.indices.count / 3)"
}

/// The phase-1 probe (non-failing; see the file header).
@Suite("ColorVaultsSceneProbeTests")
struct ColorVaultsSceneProbeTests {
    /// Prints the pieces and the rules maximum per detail row; never fails.
    @Test func phaseOnePiecesAndRulesMaximum() {
        let parent: ProbeRoom = ProbeRoom(x: 0, z: 0, r: 4.0, bottom: 0, top: 0.10)
        let room: ProbeRoom = ProbeRoom(x: 0, z: -2.0, r: 1.52, bottom: 0.14, top: 0.24)
        for (row, detail) in probeRows.enumerated() {
            do throws(MeshError) {
                let tile: Mesh = try probeTile(room, detail: detail)
                let turn: Mesh = try probeGate(room, start: 0, width: 0, hue: 0, turns: true, detail: detail)
                let pinned: Mesh = try probeGate(room, start: 0, width: 0, hue: 0, turns: false, detail: detail)
                let floor: Mesh = try probeFloor(room)
                let tube: Mesh = try probeTube(from: parent, to: room, detail: detail)
                let bar: Mesh = try probeBar(parent, room, index: 0, detail: detail)
                let beacon: Mesh = try probeBeacon(room, target: 2, detail: detail)
                let star: Mesh = try probeBeacon(room, target: 12, detail: detail)
                print("PROBE piece row \(row) tile \(probeCounts(tile)) gate-turn \(probeCounts(turn)) gate-pinned "
                      + "\(probeCounts(pinned)) floor \(probeCounts(floor)) tube \(probeCounts(tube)) bar "
                      + "\(probeCounts(bar)) beacon-circle3 \(probeCounts(beacon)) star \(probeCounts(star))")
            } catch {
                print("PROBE error piece row \(row) \(error.summary)")
            }
        }
        let level: ColorVaultsLevel
        do throws(ColorVaultsError) {
            level = try probeRulesMaximumLevel()
        } catch {
            print("PROBE error rules-max level \(error.reasonCode) \(error.detail)")
            return
        }
        let setting: VaultSetting = level.startSetting
        let rooms: [ProbeRoom] = probeRooms(level.parents)
        let hues: [HueStep] = ColorVaultsField.hues(level, setting)
        let lit: [Bool] = ColorVaultsField.lit(level, setting)
        let clashes: [[Int]] = ColorVaultsField.readout(level, setting).clashes
        for (row, detail) in probeRows.enumerated() {
            var parts: [(name: String, mesh: Mesh)] = []
            do throws(MeshError) {
                var floors: [Mesh] = []
                for room in rooms { floors.append(try probeFloor(room)) }
                parts.append(("vault 0", try Mesh.merged(floors)))
                for gate in 1..<level.chamberCount {
                    parts.append(("gate \(gate)", try probeGate(rooms[gate], start: level.filterStarts[gate],
                                                                width: level.filterWidths[gate],
                                                                hue: hues[gate].rawValue,
                                                                turns: !level.pinned.contains(gate),
                                                                detail: detail)))
                }
                var tubes: [Mesh] = []
                for chamber in 1..<level.chamberCount where lit[chamber] {
                    tubes.append(try probeTube(from: rooms[level.parents[chamber]], to: rooms[chamber],
                                               detail: detail))
                }
                parts.append(("lights 0", try Mesh.merged(tubes)))
                var beacons: [Mesh] = []
                for chamber in 1..<level.chamberCount where level.targets[chamber] != ColorVaultsLevel.noTarget {
                    beacons.append(try probeBeacon(rooms[chamber], target: level.targets[chamber], detail: detail))
                }
                parts.append(("targets 0", try Mesh.merged(beacons)))
                var bars: [Mesh] = []
                for (index, wall) in clashes.enumerated() {
                    bars.append(try probeBar(rooms[wall[0]], rooms[wall[1]], index: index, detail: detail))
                }
                parts.append(("clashes 0", try Mesh.merged(bars)))
            } catch {
                print("PROBE error rules-max row \(row) \(error.summary)")
                continue
            }
            var vertices: Int = 0
            for part in parts {
                vertices += part.mesh.positions.count
                let report: MeshReport = part.mesh.validate(requireClosed: true)
                if !report.isValid { print("PROBE error rules-max row \(row) \(part.name) \(report.firstLine)") }
            }
            print("PROBE rules-max row \(row) vertices \(vertices) parts \(parts.count)")
        }
    }
}
