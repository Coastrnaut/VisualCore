// TimeLockLabyrinthLookProbeTests — feature R03-G20-05 T-R03G2005-005 (drafted by agent C) (FR-R03G2005-008;
// SC-R03G2005-003; research D2, D4, D5; plan §Run-checks row 21). A non-failing probe: it asserts nothing and only
// prints PROBE lines; a thrown error is printed as `PROBE error <text>`. It calls only the scene API of R03-G20-04, so
// it is installed before the look; it holds no figure of the look. Run lengths are read from meshes of the compiler's
// own builders, not from the formulas of the later part codes, so the two can be compared. Lines:
//   PROBE runs row=<r> tile=<n> goal=<n> rail=<n> badges=<circle>,<triangle>,<square> post=<n> lintel=<n> pane=<n>
//         sector=<n> hub-free=<n> hub-locked=<n> body=<n> tags=<n>,<n>,<n> cursor-rail=<n> pointer=<n>
//         echo-sphere=<n> echo-box=<n>                                                              (r = 0 … 3)
//   PROBE coded row=<r> scenes=<n> vertices=<n> mismatches=<n>    (start and target of 100 levels at the focus ticks;
//         a mismatch is a part whose runs do not add up to its vertex count)
//   PROBE echo-band row=<r> scenes=<n> vertices=<n> mismatches=<n> offset=<x>    (offset: the largest distance of
//         (y − 1.60) ÷ 0.25 from the echo's own tick, in ticks)
//   PROBE bound row=<r> route=<n> corridors=<n> doors=<n> dials=<n> sentinels=<n> cursor=<n> coded=<n>
//   PROBE door-spans gates=<n> along-x=<n> along-z=<n> odd=<n>    (odd: extents other than 0.84 by 0.12)
//   PROBE camera sets=<n> ticks=<n> changes=<n>    (cameras that differ from tick 0's of the same patterns, row 3)
//   PROBE still <id> tick=<t> palette=<name> gates=<n> closed=<n> sentinels=<n> future=<n> verdict=<text>
//         vertices=<n>
//   PROBE still-size <id> size=<256|512> <kind>=<width>x<height> …    (projected box of the first part of a kind, px)
//   PROBE acceptance <rule> <yes|no>
//
// Explicit types, plain loops, no random source, no clock, no rendering.
import Foundation
import Testing
import TimeLockLabyrinthCore
import VisualCoreMath
import VisualCoreScenes
@testable import TimeLockLabyrinthScene

/// The probe of the Time-Lock Labyrinth look's geometry (non-failing; see the file header).
@Suite("TimeLockLabyrinthLookProbeTests")
struct TimeLockLabyrinthLookProbeTests {
    fileprivate typealias Compiler = TimeLockLabyrinthSceneCompiler

    /// The model's coded and echo vertices of the 200 focus scenes on row 0 (research D2).
    fileprivate static let codedTotal: Int = 1_056_648
    fileprivate static let echoTotal: Int = 368_391
    /// The model's coded vertices at the rules maxima on rows 0 … 3 (data-model.md §Part codes).
    fileprivate static let boundTotals: [Int] = [17_688, 11_130, 10_362, 5_926]
    /// The five still levels with their focus ticks (tasks.md §Fixtures).
    fileprivate static let stills: [(id: String, tick: Int)] = [
        ("tl-001", 5), ("tl-021", 9), ("tl-041", 11), ("tl-061", 15), ("tl-081", 24),
    ]

    /// Prints every line of the file header; never fails.
    @Test func probe() {
        let entries: [LabyrinthCurriculumEntry]
        do {
            entries = try TimeLockLabyrinthCurriculum.load().entries
        } catch {
            print("PROBE error curriculum \(error)")
            return
        }
        for row in 0..<4 {
            Self.attempt("row \(row)") { try Self.printRow(row, entries) }
            Self.attempt("bound \(row)") { try Self.printBound(row) }
        }
        Self.attempt("door-spans") { try Self.printDoorSpans(entries) }
        Self.attempt("camera") { try Self.printCamera(entries) }
        Self.attempt("stills") { try Self.printStills(entries) }
    }

    // MARK: Parts of the probe

    /// Runs `body` and prints what it throws.
    fileprivate static func attempt(_ name: String, _ body: () throws -> Void) {
        do {
            try body()
        } catch {
            print("PROBE error \(name) \(error)")
        }
    }

    /// Prints the run lengths, the coded total and the echo band of detail row `row`; one job per level.
    fileprivate static func printRow(_ row: Int, _ entries: [LabyrinthCurriculumEntry]) throws {
        let lengths: LabyrinthProbeLengths = try LabyrinthProbeLengths(row: row)
        let parts: [LabyrinthProbeTally] = TimeLockLabyrinthSceneTests.parallel(
            "probe-row-\(row)", count: entries.count) { (index: Int) -> [LabyrinthProbeTally] in
            let level: TimeLockLabyrinthLevel = entries[index].level
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
            var tally: LabyrinthProbeTally = LabyrinthProbeTally()
            attempt("row \(row) \(level.id)") {
                for patterns in [level.startPatterns, entries[index].target] {
                    let tick: Int = Compiler.focusTick(level, patterns)
                    let shown: LabyrinthSceneSnapshot = try cache.snapshot(patterns: patterns, tick: tick, tier: row)
                    if shown.detailTier != row { print("PROBE error \(level.id) stepped down from \(row)") }
                    tally.add(shown, level: level, lengths: lengths)
                }
            }
            return [tally]
        }
        var tally: LabyrinthProbeTally = LabyrinthProbeTally()
        for part in parts { tally.merge(part) }
        print("PROBE runs row=\(row) \(lengths.text)")
        print("PROBE coded row=\(row) scenes=\(tally.scenes) vertices=\(tally.coded) mismatches=\(tally.mismatches)")
        print("PROBE echo-band row=\(row) scenes=\(tally.scenes) vertices=\(tally.echoes) "
            + "mismatches=\(tally.bandMismatches) offset=\(String(format: "%.9f", tally.offset))")
        acceptance("runs-fill-parts-row-\(row)", tally.mismatches == 0)
        acceptance("echo-band-is-one-tick-row-\(row)", tally.bandMismatches == 0 && tally.offset < 0.5)
        if row == 0 {
            acceptance("coded-total-row-0", tally.scenes == 200 && tally.coded == codedTotal)
            acceptance("echo-total-row-0", tally.scenes == 200 && tally.echoes == echoTotal)
        }
    }

    /// Prints the coded vertices of the rules maxima on row `row`.
    fileprivate static func printBound(_ row: Int) throws {
        #if DEBUG || VISUALCORE_AUTOMATION
        var counts: [LabyrinthPartKind: Int] = [:]
        for part in try Compiler.rulesBoundParts(row: row) {
            counts[part.kind, default: 0] += part.mesh.positions.count
        }
        let kinds: [(name: String, kind: LabyrinthPartKind)] = [
            ("route", .route), ("corridors", .corridors), ("doors", .door), ("dials", .dial),
            ("sentinels", .sentinel), ("cursor", .cursor),
        ]
        var line: String = "PROBE bound row=\(row)"
        var sum: Int = 0
        for entry in kinds {
            let count: Int = counts[entry.kind] ?? 0
            sum += count
            line += " \(entry.name)=\(count)"
        }
        print(line + " coded=\(sum)")
        acceptance("bound-total-row-\(row)", sum == boundTotals[row])
        #else
        print("PROBE error bound \(row) needs a debug or automation build")
        #endif
    }

    /// Prints along which axis every door of the 100 levels spans, from the extents of its mesh.
    fileprivate static func printDoorSpans(_ entries: [LabyrinthCurriculumEntry]) throws {
        let detail: LabyrinthSceneDetail = LabyrinthSceneDetail.table[3]
        var alongX: Int = 0
        var alongZ: Int = 0
        var odd: Int = 0
        for entry in entries {
            for gate in 0..<entry.level.gateCount {
                let mesh: Mesh = try Compiler.doorMesh(entry.level, gate: gate, open: true, detail: detail)
                var x: LabyrinthProbeRange = LabyrinthProbeRange()
                var z: LabyrinthProbeRange = LabyrinthProbeRange()
                for position in mesh.positions {
                    x.add(position.x)
                    z.add(position.z)
                }
                if x.width > z.width { alongX += 1 } else { alongZ += 1 }
                let long: Double = max(x.width, z.width)
                let short: Double = min(x.width, z.width)
                if abs(long - 0.84) > 1e-9 || abs(short - 0.12) > 1e-9 { odd += 1 }
            }
        }
        print("PROBE door-spans gates=\(alongX + alongZ) along-x=\(alongX) along-z=\(alongZ) odd=\(odd)")
        acceptance("doors-span-one-axis", alongX + alongZ == 225 && odd == 0)
    }

    /// Prints how often the camera of a pattern set depends on the tick (start and target of 100 levels, row 3).
    fileprivate static func printCamera(_ entries: [LabyrinthCurriculumEntry]) throws {
        let rows: [SIMD3<Int>] = TimeLockLabyrinthSceneTests.parallel(
            "probe-camera", count: entries.count) { (index: Int) -> [SIMD3<Int>] in
            let level: TimeLockLabyrinthLevel = entries[index].level
            let cache: LabyrinthSceneCache = LabyrinthSceneCache(level: level)
            var row: SIMD3<Int> = .zero
            attempt("camera \(level.id)") {
                for patterns in [level.startPatterns, entries[index].target] {
                    row.x += 1
                    let first: OrbitCamera = Compiler.camera(try cache.snapshot(patterns: patterns, tick: 0, tier: 3))
                    for tick in 0...level.horizon {
                        let shown: LabyrinthSceneSnapshot = try cache.snapshot(patterns: patterns, tick: tick, tier: 3)
                        if Compiler.camera(shown) != first { row.z += 1 }
                        row.y += 1
                    }
                }
            }
            return [row]
        }
        var sum: SIMD3<Int> = .zero
        for row in rows { sum = sum &+ row }
        let sets: Int = sum.x
        let ticks: Int = sum.y
        let changes: Int = sum.z
        print("PROBE camera sets=\(sets) ticks=\(ticks) changes=\(changes)")
        acceptance("camera-independent-of-tick", sets == 200 && changes == 0)
    }

    /// Prints the counts of the five stills and the projected sizes of their parts.
    fileprivate static func printStills(_ entries: [LabyrinthCurriculumEntry]) throws {
        var agree: Bool = true
        for still in stills {
            guard let entry = entries.first(where: { $0.level.id == still.id }) else {
                print("PROBE error still \(still.id) is not in the curriculum")
                agree = false
                continue
            }
            let level: TimeLockLabyrinthLevel = entry.level
            let tick: Int = Compiler.focusTick(level, entry.target)
            let snapshot: LabyrinthSceneSnapshot = try Compiler.compile(level, patterns: entry.target, tick: tick,
                                                                        tier: 0)
            var closed: Int = 0
            for gate in 0..<level.gateCount where !entry.target.isOpen(gate, atTick: tick, loop: level.loop) {
                closed += 1
            }
            print("PROBE still \(still.id) tick=\(tick) palette=\(entry.palette) gates=\(level.gateCount) "
                + "closed=\(closed) sentinels=\(level.sentinelCount) future=\(level.horizon - tick) "
                + "verdict=\(snapshot.verdict ?? "none") vertices=\(snapshot.vertexCount)")
            agree = agree && tick == still.tick
            for size in [256, 512] {
                print("PROBE still-size \(still.id) size=\(size)" + sizes(snapshot, size: size))
            }
        }
        acceptance("stills-at-their-focus-ticks", agree)
    }

    // MARK: Helpers

    /// Prints one acceptance line.
    fileprivate static func acceptance(_ rule: String, _ held: Bool) {
        print("PROBE acceptance \(rule) \(held ? "yes" : "no")")
    }

    /// " <kind>=<width>x<height>" of the first part of every kind: its projected box at `size` × `size` px.
    fileprivate static func sizes(_ snapshot: LabyrinthSceneSnapshot, size: Int) -> String {
        let camera: Mat4 = Compiler.camera(snapshot).viewProjection(aspect: 1)
        var text: String = ""
        var seen: Set<LabyrinthPartKind> = []
        for part in snapshot.parts where !seen.contains(part.kind) {
            seen.insert(part.kind)
            var x: LabyrinthProbeRange = LabyrinthProbeRange()
            var y: LabyrinthProbeRange = LabyrinthProbeRange()
            for position in part.mesh.positions {
                let ndc: Vec3 = camera.applyPoint(position)
                x.add(ndc.x)
                y.add(ndc.y)
            }
            let half: Double = Double(size) / 2
            text += " \(part.kind.rawValue)=" + String(format: "%.1fx%.1f", x.width * half, y.width * half)
        }
        return text
    }
}

/// The least and largest of the values added.
fileprivate struct LabyrinthProbeRange {
    var low: Double = .infinity
    var top: Double = -.infinity

    /// Largest minus least.
    var width: Double { top - low }

    /// Adds `value`.
    mutating func add(_ value: Double) {
        low = min(low, value)
        top = max(top, value)
    }
}

/// The vertex counts of every piece on one detail row, measured on meshes of the compiler's own builders.
fileprivate struct LabyrinthProbeLengths: Sendable {
    let tile: Int
    let goal: Int
    let rail: Int
    /// The badge, and the tag, of sentinels 0 … 2.
    let badges: [Int]
    /// A post, the lintel or the pane: one bevelled box.
    let box: Int
    let sector: Int
    let hubFree: Int
    let hubLocked: Int
    let body: Int
    let tags: [Int]
    let cursorRail: Int
    /// A pointer, a free hub's or a moving echo's sphere.
    let sphere: Int
    let echoBox: Int

    /// Measures row `row`. Cost: about 16 builds.
    init(row: Int) throws {
        typealias Compiler = TimeLockLabyrinthSceneCompiler
        let detail: LabyrinthSceneDetail = LabyrinthSceneDetail.table[row]
        let origin: Vec3 = Vec3(0, 0, 0)
        func count(_ shape: BeadShape) throws -> Int {
            try Mesh.beads(at: [origin], shapes: [shape]).positions.count
        }
        tile = try count(try Compiler.glyphBead(Compiler.tileShape, radius: Compiler.tileRadius,
                                                depth: Compiler.tileDepth))
        goal = try Compiler.exitRing(detail: detail).positions.count
        let corners: [Vec2] = [Vec2(-1, -0.06), Vec2(1, -0.06), Vec2(1, 0.06), Vec2(-1, 0.06)]
        rail = try count(.badge(outline: corners, depth: Compiler.railDepth))
        var badges: [Int] = []
        var tags: [Int] = []
        for sentinel in 0..<3 {
            badges.append(try count(try Compiler.glyphBead(sentinel, radius: Compiler.badgeRadius,
                                                           depth: Compiler.badgeDepth)))
            tags.append(try count(try Compiler.glyphBead(sentinel, radius: Compiler.tagRadius,
                                                         depth: Compiler.tagDepth)))
        }
        self.badges = badges
        self.tags = tags
        let post: Vec3 = Vec3(Compiler.postWidth, Compiler.postHeight, Compiler.postWidth)
        box = try Compiler.doorBox(size: post, centre: origin, detail: detail).positions.count
        sector = try Compiler.dialSectors(around: origin, pattern: [1, 0], detail: detail).positions.count / 2
        func hub(_ adjustable: Bool) throws -> Int {
            try Mesh.dialMark(at: origin, adjustable: adjustable, radius: Compiler.hubRadius,
                              cubeSize: Compiler.hubCube, cubeBevel: Compiler.hubBevel,
                              sphereSegments: detail.echoSegments, bevelSegments: detail.bevelSegments).positions.count
        }
        hubFree = try hub(true)
        hubLocked = try hub(false)
        body = try count(.cube(edge: Compiler.sentinelCube, bevel: Compiler.sentinelBevel,
                               segments: detail.bevelSegments))
        cursorRail = try Mesh.capsule(from: Vec3(-1, 0, 0), to: Vec3(1, 0, 0), radius: Compiler.cursorRadius,
                                      segments: detail.capsuleSegments).positions.count
        sphere = try Mesh.sphere(centre: origin, radius: Compiler.pointerRadius,
                                 segments: detail.echoSegments).positions.count
        echoBox = try count(Compiler.echoBead(waited: true, detail: detail))
    }

    /// Integers joined by ",".
    static func joined(_ values: [Int]) -> String {
        var parts: [String] = []
        for value in values { parts.append(String(value)) }
        return parts.joined(separator: ",")
    }

    /// The fields of a `PROBE runs` line after its row.
    var text: String {
        "tile=\(tile) goal=\(goal) rail=\(rail) badges=\(Self.joined(badges)) post=\(box) lintel=\(box) pane=\(box) "
            + "sector=\(sector) hub-free=\(hubFree) hub-locked=\(hubLocked) body=\(body) tags=\(Self.joined(tags)) "
            + "cursor-rail=\(cursorRail) pointer=\(sphere) echo-sphere=\(sphere) echo-box=\(echoBox)"
    }
}

/// The coded vertices and the echo band of the scenes added.
fileprivate struct LabyrinthProbeTally: Sendable {
    var scenes: Int = 0
    var coded: Int = 0
    var mismatches: Int = 0
    var echoes: Int = 0
    var bandMismatches: Int = 0
    var offset: Double = 0

    /// Adds the sums of `other`.
    mutating func merge(_ other: LabyrinthProbeTally) {
        scenes += other.scenes
        coded += other.coded
        mismatches += other.mismatches
        echoes += other.echoes
        bandMismatches += other.bandMismatches
        offset = max(offset, other.offset)
    }

    /// Adds every part of `snapshot`. Cost: O(vertices).
    mutating func add(_ snapshot: LabyrinthSceneSnapshot, level: TimeLockLabyrinthLevel,
                      lengths: LabyrinthProbeLengths) {
        scenes += 1
        for part in snapshot.parts {
            var expected: Int = 0
            switch part.kind {
            case .ground, .traveler, .verdict:
                continue
            case .path:
                addEchoes(part.mesh, waited: [false] + snapshot.path.waited, moved: lengths.sphere,
                          held: lengths.echoBox)
                continue
            case .sweep:
                let count: Int = lengths.badges[part.index]
                addEchoes(part.mesh, waited: Array(repeating: false, count: level.horizon + 1), moved: count,
                          held: count)
                continue
            case .route:
                expected = level.route.count * lengths.tile + lengths.goal
            case .corridors:
                for sentinel in 0..<level.sentinelCount { expected += lengths.rail + lengths.badges[sentinel] }
            case .door:
                let open: Bool = snapshot.patterns.isOpen(part.index, atTick: snapshot.tick, loop: level.loop)
                expected = (open ? 3 : 4) * lengths.box
            case .dial:
                let locked: Bool = level.locked.contains(part.index)
                expected = level.loop * lengths.sector + (locked ? lengths.hubLocked : lengths.hubFree)
            case .sentinel:
                expected = lengths.body + lengths.tags[part.index]
            case .cursor:
                expected = lengths.cursorRail + level.gateCount * lengths.sphere
            }
            coded += expected
            if expected != part.mesh.positions.count { mismatches += 1 }
        }
    }

    /// Checks the band rule on one echo stack, whose shapes stand in tick order: `held` vertices where the traveler
    /// waited into the tick, `moved` elsewhere.
    private mutating func addEchoes(_ mesh: Mesh, waited: [Bool], moved: Int, held: Int) {
        let base: Double = TimeLockLabyrinthSceneCompiler.timeBase
        let pitch: Double = TimeLockLabyrinthSceneCompiler.tickPitch
        var start: Int = 0
        for tick in 0..<waited.count {
            let end: Int = start + (waited[tick] ? held : moved)
            for index in start..<max(start, min(end, mesh.positions.count)) {
                let place: Double = (mesh.positions[index].y - base) / pitch
                offset = max(offset, abs(place - Double(tick)))
                if (place + 0.5).rounded(.down) != Double(tick) { bandMismatches += 1 }
                echoes += 1
            }
            start = end
        }
        if start != mesh.positions.count { bandMismatches += 1 }
    }
}
