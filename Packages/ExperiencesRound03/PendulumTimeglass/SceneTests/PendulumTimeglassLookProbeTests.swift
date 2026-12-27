// PendulumTimeglassLookProbeTests — feature R03-G19-05 T-R03G1905-010 (lead; drafted by agent B) (FR-R03G1905-003, 007;
// SC-R03G1905-003; research D2, D4, D10; plan §Run-checks row 14). A non-failing probe: it asserts nothing and only
// prints PROBE lines; a thrown error is printed as `PROBE error <text>`. It calls only the scene API of R03-G19-04, so
// it is installed before the look files; no film or class figure is printed. Run lengths are read from the compiler's
// own builders, not from the formulas of the later part codes, so the two can be compared. The tests run beside each
// other, so their blocks come in any order. Lines:
//   PROBE runs row=<r> shadow=<n> rod=<n> bob=<n> cube=<n> badges=<circle>,<triangle>,<square>,<diamond> sector=<n>
//         rail=<n> pointer=<n> ring=<n> contact=<n> echo-sphere=<n> echo-box=<n>                          (r = 0 … 3)
//   PROBE coded row=<r> scenes=<n> vertices=<n> mismatches=<n>    (200 scenes: start and target at their focus ticks;
//         a mismatch is a part whose runs do not add up to its vertex count)
//   PROBE echo-band row=<r> scenes=<n> vertices=<n> mismatches=<n> offset=<x>    (offset: the largest distance of
//         (0.20 − z) ÷ 0.5 from the echo's own tick, in ticks)
//   PROBE rod-radius side=<least>…<largest> vertices=<n> caps=<least>…<largest> vertices=<n>   (the undeformed rods of
//         every pendulum and position of the 100 targets, row 0; side: the rings between the ends of the axis)
//   PROBE camera stills=<n> ticks=<n> changes=<n>    (cameras that differ from tick 0's, targets, row 3)
//   PROBE still <id> tick=<t> palette=<name> pendulums=<n> locked=<n> echoes=<n> slots=<n> held=<n> on-mark=<n>
//         verdict=<text> vertices=<n>
//   PROBE still-view <id> size=<256|512> echoes-x=<lo>…<hi> echoes-y=<lo>…<hi> bob=<widths> mark=<widths>
//         pixels bob=<counts> mark=<counts>    (echoes in fractions of the frame from its top left; widths of the
//         projected boxes in pixels, one per pendulum; pixels: covered cells, occlusion ignored)
//   PROBE acceptance <rule> yes|no    (the expected values of T-R03G1905-010, rule by rule)
// Deterministic; no seed and no clock.
import Foundation
import PendulumTimeglassCore
import Testing
import VisualCoreMath
import VisualCoreScenes
@testable import PendulumTimeglassScene

/// The probe of the Pendulum Timeglass look's geometry (non-failing; see the file header).
@Suite("PendulumTimeglassLookProbeTests")
struct PendulumTimeglassLookProbeTests {
    fileprivate typealias Compiler = PendulumTimeglassSceneCompiler

    /// The model's coded vertices of the 200 scenes on rows 0 … 3 (spec §Model predictions).
    fileprivate static let codedTotals: [Int] = [407_978, 316_058, 245_634, 190_818]
    /// The five still levels with the ticks and echo counts of tasks §Fixtures.
    fileprivate static let stills: [(id: String, tick: Int, echoes: Int)] = [
        ("pt-001", 10, 11), ("pt-021", 5, 12), ("pt-041", 10, 22), ("pt-061", 5, 18), ("pt-081", 5, 24),
    ]

    /// Prints run lengths, coded totals and the echo band of detail row `row` in one piece; never fails. The rows run
    /// beside each other, so their blocks may come in any order.
    @Test(arguments: [0, 1, 2, 3]) func runsAndBands(row: Int) {
        do {
            let entries: [TimeglassCurriculumEntry] = try PendulumTimeglassCurriculum.load().entries
            let lengths: TimeglassProbeLengths = try TimeglassProbeLengths(row: row)
            var tally: TimeglassProbeTally = TimeglassProbeTally()
            for entry in entries {
                let level: PendulumTimeglassLevel = entry.level
                let cache: TimeglassSceneCache = TimeglassSceneCache(level: level)
                for schedule in [level.startSchedule, entry.target] {
                    let tick: Int = Compiler.focusTick(level, schedule)
                    let snapshot: TimeglassSceneSnapshot = try cache.snapshot(schedule: schedule, tick: tick,
                                                                              tier: row)
                    if snapshot.detailTier != row { print("PROBE error \(level.id) stepped down from \(row)") }
                    tally.add(snapshot, loop: level.loop, lengths: lengths)
                }
            }
            let totals: Bool = tally.coded == Self.codedTotals[row] && tally.scenes == 200
            let band: Bool = tally.bandMismatches == 0 && tally.offset <= 0.24 + 1e-9
            var lines: [String] = ["PROBE runs row=\(row) \(lengths.text)"]
            lines.append("PROBE coded row=\(row) scenes=\(tally.scenes) vertices=\(tally.coded) "
                + "mismatches=\(tally.mismatches)")
            lines.append("PROBE echo-band row=\(row) scenes=\(tally.scenes) vertices=\(tally.echoes) "
                + "mismatches=\(tally.bandMismatches) offset=\(Self.text(tally.offset))")
            lines.append(Self.acceptance("coded-total-row-\(row)", totals))
            lines.append(Self.acceptance("runs-fill-parts-row-\(row)", tally.mismatches == 0))
            lines.append(Self.acceptance("echo-band-is-one-tick-row-\(row)", band))
            print(lines.joined(separator: "\n"))
        } catch {
            print("PROBE error runs row=\(row) \(error)")
        }
    }

    /// Prints the undeformed rod radius over every pendulum and position of the 100 targets, and whether the camera of
    /// the five stills depends on the tick; never fails.
    @Test func rodsAndCamera() {
        do {
            let entries: [TimeglassCurriculumEntry] = try PendulumTimeglassCurriculum.load().entries
            let lengths: TimeglassProbeLengths = try TimeglassProbeLengths(row: 0)
            var side: TimeglassProbeRange = TimeglassProbeRange()
            var caps: TimeglassProbeRange = TimeglassProbeRange()
            for entry in entries {
                let level: PendulumTimeglassLevel = entry.level
                let readout: TimeglassReadout = PendulumTimeglassRun.readout(level, entry.target)
                for pendulum in 0..<level.pendulumCount {
                    var places: Set<Int> = []
                    for row in readout.ticks { places.insert(row.positions[pendulum]) }
                    for place in places.sorted() {
                        let mesh: Mesh = try Compiler.pendulumMesh(level, pendulum: pendulum, position: place,
                                                                   detail: TimeglassSceneDetail.table[0])
                        let top: Vec3 = Vec3(Compiler.lineX(level, level.pivots[pendulum]), Compiler.pivotY,
                                             Compiler.presentZ)
                        let foot: Vec3 = Vec3(Compiler.lineX(level, place), Compiler.bobY, Compiler.presentZ)
                        for index in lengths.shadow..<(lengths.shadow + lengths.capsule) {
                            let found: (distance: Double, along: Double) = Self.distance(mesh.positions[index],
                                                                                         from: top, to: foot)
                            if found.along >= -1e-9, found.along <= 1 + 1e-9 {
                                side.add(found.distance)
                            } else {
                                caps.add(found.distance)
                            }
                        }
                    }
                }
            }
            var ticks: Int = 0
            var changes: Int = 0
            for still in Self.stills {
                guard let entry = entries.first(where: { $0.level.id == still.id }) else { continue }
                let cache: TimeglassSceneCache = TimeglassSceneCache(level: entry.level)
                let first: TimeglassSceneSnapshot = try cache.snapshot(schedule: entry.target, tick: 0, tier: 3)
                for tick in 0...entry.level.horizon {
                    let shown: TimeglassSceneSnapshot = try cache.snapshot(schedule: entry.target, tick: tick, tier: 3)
                    if Compiler.camera(shown) != Compiler.camera(first) { changes += 1 }
                    ticks += 1
                }
            }
            print("PROBE rod-radius side=\(side.text) vertices=\(side.count) caps=\(caps.text) vertices=\(caps.count)")
            print("PROBE camera stills=\(Self.stills.count) ticks=\(ticks) changes=\(changes)")
            print(Self.acceptance("rod-side-rings-at-0.03", side.count > 0 && side.low >= Compiler.rodRadius - 1e-12
                && side.top <= Compiler.rodRadius + 1e-12))
            print(Self.acceptance("camera-independent-of-tick", ticks > 0 && changes == 0))
        } catch {
            print("PROBE error rods \(error)")
        }
    }

    /// Prints the counts of the five stills and where their echoes, bobs and marks lie in the picture; never fails.
    @Test func stillCounts() {
        do {
            let entries: [TimeglassCurriculumEntry] = try PendulumTimeglassCurriculum.load().entries
            let lengths: TimeglassProbeLengths = try TimeglassProbeLengths(row: 0)
            var agree: Bool = true
            for still in Self.stills {
                guard let entry = entries.first(where: { $0.level.id == still.id }) else {
                    print("PROBE error still \(still.id) is not in the curriculum")
                    agree = false
                    continue
                }
                let level: PendulumTimeglassLevel = entry.level
                let tick: Int = Compiler.focusTick(level, entry.target)
                let snapshot: TimeglassSceneSnapshot = try Compiler.compile(level, schedule: entry.target, tick: tick,
                                                                            tier: 0)
                var echoes: Int = 0
                for echo in snapshot.echoes { echoes += echo.positions.count }
                var held: Int = 0
                for slot in 0..<level.loop { held += entry.target.holds[slot].count }
                var locked: Int = 0
                var onMark: Int = 0
                for record in snapshot.pendulums {
                    locked += record.locked ? 1 : 0
                    onMark += record.onMark ? 1 : 0
                }
                let count: Int = snapshot.pendulums.count
                print("PROBE still \(still.id) tick=\(tick) palette=\(entry.palette) pendulums=\(count) "
                    + "locked=\(locked) echoes=\(echoes) slots=\(level.loop * count) held=\(held) on-mark=\(onMark) "
                    + "verdict=\(snapshot.verdict ?? "none") vertices=\(snapshot.vertexCount)")
                agree = agree && tick == still.tick && echoes == still.echoes
                for size in [256, 512] {
                    print("PROBE still-view \(still.id) size=\(size) "
                        + Self.view(snapshot, lengths: lengths, size: size))
                }
            }
            print(Self.acceptance("stills-as-in-the-fixtures", agree))
        } catch {
            print("PROBE error stills \(error)")
        }
    }

    // MARK: Helpers

    /// One acceptance line. Cost: O(1).
    fileprivate static func acceptance(_ rule: String, _ held: Bool) -> String {
        "PROBE acceptance \(rule) \(held ? "yes" : "no")"
    }

    /// A number with nine decimals. Cost: O(1).
    fileprivate static func text(_ value: Double) -> String {
        String(format: "%.9f", value)
    }

    /// The distance of `point` from the line `top` → `foot` and its place along it (0 at `top`, 1 at `foot`).
    /// Cost: O(1).
    fileprivate static func distance(_ point: Vec3, from top: Vec3, to foot: Vec3) -> (distance: Double,
                                                                                        along: Double) {
        let ax: Double = foot.x - top.x, ay: Double = foot.y - top.y, az: Double = foot.z - top.z
        let px: Double = point.x - top.x, py: Double = point.y - top.y, pz: Double = point.z - top.z
        let along: Double = (px * ax + py * ay + pz * az) / (ax * ax + ay * ay + az * az)
        let dx: Double = px - ax * along, dy: Double = py - ay * along, dz: Double = pz - az * along
        return ((dx * dx + dy * dy + dz * dz).squareRoot(), along)
    }

    /// The triangles of `mesh` whose three vertices lie in `range`, as a mesh of its own. Cost: O(indices).
    fileprivate static func piece(_ mesh: Mesh, _ range: Range<Int>) -> Mesh {
        var kept: [Int] = []
        for triangle in 0..<mesh.triangleCount {
            var inside: Bool = true
            for corner in 0..<3 { inside = inside && range.contains(Int(mesh.indices[3 * triangle + corner])) }
            if inside { kept.append(triangle) }
        }
        return mesh.subMesh(triangles: kept)
    }

    /// The fields of a `PROBE still-view` line after its size. Cost: O(vertices + covered cells).
    fileprivate static func view(_ snapshot: TimeglassSceneSnapshot, lengths: TimeglassProbeLengths,
                                 size: Int) -> String {
        let camera: Mat4 = Compiler.camera(snapshot).viewProjection(aspect: 1)
        var echoX: TimeglassProbeRange = TimeglassProbeRange()
        var echoY: TimeglassProbeRange = TimeglassProbeRange()
        var bobs: [String] = [], marks: [String] = [], bobCells: [String] = [], markCells: [String] = []
        func measure(_ mesh: Mesh, _ range: Range<Int>, _ widths: inout [String], _ cells: inout [String]) {
            var x: TimeglassProbeRange = TimeglassProbeRange()
            for index in range { x.add(camera.applyPoint(mesh.positions[index]).x * 0.5 + 0.5) }
            widths.append(String(format: "%.1f", (x.top - x.low) * Double(size)))
            cells.append(String(ProjectedCoverage.mask([piece(mesh, range)], viewProjection: camera, size: size).count))
        }
        for part in snapshot.parts {
            switch part.kind {
            case .echoes:
                for position in part.mesh.positions {
                    let ndc: Vec3 = camera.applyPoint(position)
                    echoX.add(ndc.x * 0.5 + 0.5)
                    echoY.add(0.5 - ndc.y * 0.5)
                }
            case .pendulum:
                let start: Int = lengths.shadow + lengths.capsule
                let bob: Int = snapshot.pendulums[part.index].locked ? lengths.cube : lengths.bob
                measure(part.mesh, start..<(start + bob), &bobs, &bobCells)
            case .marks:
                var start: Int = 0
                for pendulum in 0..<snapshot.pendulums.count {
                    measure(part.mesh, start..<(start + lengths.badges[pendulum]), &marks, &markCells)
                    start += lengths.badges[pendulum]
                }
            case .ground, .frame, .window, .dial, .cursor, .verdict:
                continue
            }
        }
        return "echoes-x=\(echoX.short) echoes-y=\(echoY.short) bob=\(bobs.joined(separator: ",")) "
            + "mark=\(marks.joined(separator: ",")) pixels bob=\(bobCells.joined(separator: ",")) "
            + "mark=\(markCells.joined(separator: ","))"
    }
}

/// The least and largest of the values added.
fileprivate struct TimeglassProbeRange {
    var low: Double = .infinity
    var top: Double = -.infinity
    var count: Int = 0

    /// Adds `value`.
    mutating func add(_ value: Double) {
        low = min(low, value)
        top = max(top, value)
        count += 1
    }

    var text: String { String(format: "%.15f…%.15f", low, top) }
    var short: String { String(format: "%.4f…%.4f", low, top) }
}

/// The vertex counts of every coded piece on one detail row, measured on the compiler's own pieces.
fileprivate struct TimeglassProbeLengths {
    let shadow: Int
    /// The rod's and the cursor rail's length: one capsule.
    let capsule: Int
    let bob: Int
    let cube: Int
    let badges: [Int]
    let sector: Int
    /// The moving echo's and the dial pointer's length: one sphere of the echo segments.
    let sphere: Int
    let box: Int
    let ring: Int
    let contact: Int

    /// Measures row `row`. Cost: 16 builds.
    init(row: Int) throws {
        typealias Compiler = PendulumTimeglassSceneCompiler
        var found: [String: Int] = [:]
        for piece in try Compiler.pieceMeshes(row: row) { found[piece.name] = piece.mesh.positions.count }
        let detail: TimeglassSceneDetail = TimeglassSceneDetail.table[row]
        cube = try Mesh.dialMark(at: Vec3(0, 0, 0), adjustable: false, radius: Compiler.bobRadius,
                                 cubeSize: Compiler.bobCube, cubeBevel: Compiler.bobBevel,
                                 sphereSegments: detail.sphereSegments,
                                 bevelSegments: detail.bevelSegments).positions.count
        shadow = found["shadow"] ?? 0
        capsule = found["capsule"] ?? 0
        bob = found["free-bob"] ?? 0
        var badges: [Int] = []
        for shape in 0..<4 { badges.append(found["glyph-\(shape)"] ?? 0) }
        self.badges = badges
        sector = (found["dial-8"] ?? 0) / 8
        sphere = found["echo-sphere"] ?? 0
        box = found["echo-box"] ?? 0
        ring = found["synced-ring"] ?? 0
        contact = found["contact-frame"] ?? 0
    }

    var text: String {
        var badge: [String] = []
        for count in badges { badge.append(String(count)) }
        return "shadow=\(shadow) rod=\(capsule) bob=\(bob) cube=\(cube) badges=\(badge.joined(separator: ",")) "
            + "sector=\(sector) rail=\(capsule) pointer=\(sphere) ring=\(ring) contact=\(contact) "
            + "echo-sphere=\(sphere) echo-box=\(box)"
    }
}

/// The coded vertices and the echo band of the scenes added.
fileprivate struct TimeglassProbeTally {
    var scenes: Int = 0
    var coded: Int = 0
    var mismatches: Int = 0
    var echoes: Int = 0
    var bandMismatches: Int = 0
    var offset: Double = 0

    /// Adds every part of `snapshot`. Cost: O(vertices).
    mutating func add(_ snapshot: TimeglassSceneSnapshot, loop: Int, lengths: TimeglassProbeLengths) {
        scenes += 1
        let count: Int = snapshot.pendulums.count
        for part in snapshot.parts {
            var expected: Int = 0
            switch part.kind {
            case .ground, .frame, .window:
                continue
            case .echoes:
                addEchoes(part.mesh, record: snapshot.echoes[part.index], lengths: lengths)
                continue
            case .marks:
                for pendulum in 0..<count { expected += lengths.badges[pendulum] }
            case .dial:
                expected = loop * lengths.sector + lengths.badges[part.index]
            case .pendulum:
                let bob: Int = snapshot.pendulums[part.index].locked ? lengths.cube : lengths.bob
                expected = lengths.shadow + lengths.capsule + bob + lengths.badges[part.index]
            case .cursor:
                expected = lengths.capsule + count * lengths.sphere
            case .verdict:
                guard snapshot.verdict?.hasPrefix("synced:") == true else {
                    if part.mesh.positions.count != lengths.contact { mismatches += 1 }
                    continue
                }
                expected = count * lengths.ring
            }
            coded += expected
            if expected != part.mesh.positions.count { mismatches += 1 }
        }
    }

    /// Checks the band rule on one echo stack: the shapes stand in tick order, a box where the step was held.
    private mutating func addEchoes(_ mesh: Mesh, record: TimeglassEchoRecord, lengths: TimeglassProbeLengths) {
        var start: Int = 0
        for tick in 0..<record.positions.count {
            let length: Int = tick > 0 && record.held[tick - 1] ? lengths.box : lengths.sphere
            for index in start..<min(start + length, mesh.positions.count) {
                let place: Double = (PendulumTimeglassSceneCompiler.pastZ - mesh.positions[index].z)
                    / PendulumTimeglassSceneCompiler.tickPitch
                offset = max(offset, abs(place - Double(tick)))
                if (place + 0.5).rounded(.down) != Double(tick) { bandMismatches += 1 }
                echoes += 1
            }
            start += length
        }
        if start != mesh.positions.count { bandMismatches += 1 }
    }
}
