// RippleClockworkLookTests — feature R03-G02-05 T-R03G0205-010, 014, 016 and 020 (agent C) (FR-R03G0205-001 … 003,
// 006, 007, 009, 012; SC-R03G0205-003, 005, 007; spec US1 … US5; data-model.md; contracts/look.md). Checked: the
// colour roles' linear values (equal to `RippleClockworkGeometryDrawing.color(_:)`); the CPU shading twin over a
// 32 × 32 grid of normal and view angles in the key light's plane (finite, 0 … 1; ring, matte and sheet linear
// luminance ≤ 0.25 on every tier; tier-0 sRGB-encoded peaks particle ≥ 0.9, path ≥ 0.7, node 0.6 … 0.7 per
// clarification 4; a back-facing light keeps an ambient term > 0; zero vectors give no NaN); the ripple sheet against
// an independent evaluation of the spec formula at 25 vertices of rc-001, rc-021, rc-041, rc-061 and rc-081 (target
// setting, tier 0) at ticks 0, 37 and 300 within 1e-9, t and t + 512 equal, and over the 800-scene sweep (100 levels ×
// start and target × tiers 0 … 3, tick 0) every vertex below the lowest path point, (grid + 1)² vertices, ±1.3 R
// extent and ≥ 3.5 cells per shortest wavelength; a non-finite reach refused; every glowing tier's graph validates at
// 1,290 × 2,796 and 2,048 × 2,732 within the default quota, Reduce Flashing halves the intensity and appends the flash
// limit, tier 3 has no graph, a soft start ≤ 0.25 is refused; the look digest pinned (`PROBE look-digest <hex>`; fails
// while the constant is "RECORD"), `tier(4)` and invalid settings refused with their exact errors and "r3-g02.look".
// Explicit types, plain loops, no randomness, no time assertion, no rendering.
//
// Luminance conventions (clarification 4, data-model.md §ClockShading): the caps (0.25) are applied in linear light
// before the encode, so they are measured on the decoded colour; the emitter peaks are targets of the sRGB-encoded
// colour (what the 8-bit scene target holds), so they are measured as Rec. 709 luminance of the encoded channels.
//
// API assumptions beyond contracts/look.md (the lead aligns names with agent B's draft; every call of an assumed
// initializer or seam goes through one helper below):
// - `ClockLook(tier:keyLight:keyIntensity:ambientSky:ambientGround:specularPower:specularIntensity:rimPower:
//   rimIntensity:pathCore:particleCore:nodeCore:iridescence:filmThicknessNm:filmIndex:rippleGrid:rippleAmplitude:glow:)
//   throws(ClockLookError)`: checks the tier first (`.tier`), builds its `light: LitLight` (a `LitShadingError` is
//   wrapped as `.light`), then the ranges in declaration order (`.range(field:value:)`, a non-finite value included).
// - `ClockGlow(threshold:knee:intensity:radius: Int, quality: Int) throws(ClockLookError)`; fields "glow.<name>"; the
//   cap rule reports `.range(field: "glow.softStart", value: threshold · (1 − knee))` (the Harmonic Helix convention).
// - `LitLight` exposes `keyLight` (normalised), `keyIntensity`, `ambientSky`, `ambientGround`, `specularPower`,
//   `specularIntensity`; `ClockLookError.reasonCode` is a `String` property.
// - `ClockShading.shade(_:role:normal:toViewer:look:sheet:)` takes the role as linear `SIMD3<Double>` and
//   `sheet: Double?` (the spectrum parameter s in −1 … 1; nil for every class but `.sheet`).
// - `ClockRippleSheet.height(x:y:)` is the ripple displacement h (vertex z = `planeZ` + h); `planeZ` is z₀.
// - Internal seam `ClockRippleSheet.build(gears:reach:centre:lowestPathZ:tick:look:) throws(ClockLookError)`, to which
//   the public `build(level:settings:tick:look:snapshot:)` delegates; it lets the test inject a non-finite reach (a
//   valid level's reach is always finite). Its refusal is accepted as `.sheet(_)` (tasks.md) or as
//   `.range(field: "reach", value:)` with a non-finite value (data-model.md).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreScenes
import VisualCoreShaderSource
import VisualCoreDiagnostics
import VisualCoreEffectsGraph
import RippleClockworkCore
@testable import RippleClockworkScene

@Suite struct RippleClockworkLookTests {
    typealias LookError = ClockLookError
    typealias Level = RippleClockworkLevel
    typealias Compiler = RippleClockworkSceneCompiler
    typealias Snapshot = ClockSceneSnapshot

    /// The look reason code of every refusal.
    static let reasonCode: String = "r3-g02.look"
    /// The pinned digest of `ClockLookTable.standard` (T-R03G0205-021 pins it after two agreeing host runs).
    static let pinnedLookDigest: String = "9322dbc87b2bb60e22634c48af293593173c73fa7c47115227d651a84a75c65e"
    /// Grid cells per axis of the twin sweep.
    static let gridSize: Int = 32
    /// Every part class.
    static let classes: [ClockPartClass] = [.path, .particle, .node, .ring, .matte, .sheet]
    /// The classes capped at linear luminance 0.25.
    static let cappedClasses: [ClockPartClass] = [.ring, .matte, .sheet]
    /// The spectrum parameters the sheet class is evaluated at.
    static let sheetSamples: [Double] = [-1, -0.5, 0, 0.5, 1]
    /// The luminance cap of rings, volumes and the sheet.
    static let partCap: Double = 0.25
    /// The catalog indices of the still levels rc-001, rc-021, rc-041, rc-061 and rc-081.
    static let stillIndices: [Int] = [0, 20, 40, 60, 80]
    /// The ticks of the formula check.
    static let sheetTicks: [Int] = [0, 37, 300]
    /// The height tolerance of SC-R03G0205-003, world units.
    static let heightTolerance: Double = 1e-9
    /// Sampled vertices per sheet in the formula check.
    static let sampledVertices: Int = 25
    /// Ticks in one clock cycle.
    static let cycle: Int = RippleClockworkLevel.cycle
    /// Phase units in one turn.
    static let phaseUnits: Double = 65_536
    /// The sheet's half extent in reaches.
    static let halfExtent: Double = 1.3
    /// The plane's clearance below the path in reaches.
    static let clearance: Double = 0.25
    /// The smallest allowed grid cells per shortest wavelength.
    static let minimumCellsPerWave: Double = 3.5
    /// The ripple grids of tiers 0 … 3 (data-model.md).
    static let tierGrids: [Int] = [64, 48, 40, 32]

    // MARK: Helpers — colour

    /// The colour role a part class is drawn with (the sheet's role is replaced by its spectrum; path is passed).
    static func role(of partClass: ClockPartClass) -> ClockColorRole {
        switch partClass {
        case .path, .sheet: return .path
        case .particle: return .particle
        case .node: return .node
        case .ring: return .gear
        case .matte: return .volume
        }
    }

    /// The twin's colour of one class (the only call of `ClockShading.shade`).
    static func shade(_ partClass: ClockPartClass, normal: SIMD3<Double>, toViewer: SIMD3<Double>, look: ClockLook,
                      sheet: Double? = nil) -> SIMD3<Double> {
        let s: Double = partClass == .sheet ? (sheet ?? 0) : 0
        return ClockShading.shade(partClass, role: role(of: partClass).linear, normal: normal, toViewer: toViewer,
                                  look: look, sheet: s)
    }

    /// The exact piecewise sRGB decode of one channel.
    static func decode(_ x: Double) -> Double {
        x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
    }

    /// Rec. 709 luminance of an sRGB-encoded colour, decoded first (linear light).
    static func decodedLuminance(_ encoded: SIMD3<Double>) -> Double {
        0.2126 * decode(encoded.x) + 0.7152 * decode(encoded.y) + 0.0722 * decode(encoded.z)
    }

    /// Rec. 709 luminance of the sRGB-encoded channels themselves (clarification 4's peak measure).
    static func encodedLuminance(_ encoded: SIMD3<Double>) -> Double {
        0.2126 * encoded.x + 0.7152 * encoded.y + 0.0722 * encoded.z
    }

    /// True when every channel is finite and within 0 … 1.
    static func inUnitRange(_ c: SIMD3<Double>) -> Bool {
        c.x.isFinite && c.y.isFinite && c.z.isFinite && c.x >= 0 && c.x <= 1 && c.y >= 0 && c.y <= 1
            && c.z >= 0 && c.z <= 1
    }

    /// The unit vector of `v`.
    static func normalized(_ v: SIMD3<Double>) -> SIMD3<Double> {
        let length: Double = (v.x * v.x + v.y * v.y + v.z * v.z).squareRoot()
        return v / length
    }

    /// A unit vector perpendicular to `l`, so that `l` and it span the light's plane.
    static func perpendicular(to l: SIMD3<Double>) -> SIMD3<Double> {
        let up: SIMD3<Double> = SIMD3<Double>(0, 1, 0)
        let cross: SIMD3<Double> = SIMD3<Double>(l.y * up.z - l.z * up.y, l.z * up.x - l.x * up.z,
                                                 l.x * up.y - l.y * up.x)
        return normalized(cross)
    }

    /// The direction at angle `angle` from `l` towards `p`.
    static func inPlane(_ l: SIMD3<Double>, _ p: SIMD3<Double>, angle: Double) -> SIMD3<Double> {
        l * cos(angle) + p * sin(angle)
    }

    /// The angle of grid index `i`: π/2 · i / 31.
    static func gridAngle(_ i: Int) -> Double {
        Double.pi / 2 * Double(i) / Double(gridSize - 1)
    }

    /// The look of `tier` from the standard table.
    static func look(_ tier: Int) throws -> ClockLook {
        try ClockLookTable.standard.tier(tier)
    }

    // MARK: Helpers — refusals

    /// The tier-0 glow of data-model.md with optional changes (the only call of the `ClockGlow` initializer).
    static func makeGlow(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0, radius: Int = 8,
                         quality: Int = 0) throws(LookError) -> ClockGlow {
        try ClockGlow(threshold: threshold, knee: knee, intensity: intensity, radius: radius, quality: quality)
    }

    /// The tier-0 look of data-model.md with fields changed (the only call of the `ClockLook` initializer).
    static func makeLook(tier: Int = 0, keyIntensity: Double = 0.8, rimPower: Double = 3.0, rippleGrid: Int = 64,
                         rippleAmplitude: Double = 0.05, glow: ClockGlow?) throws(LookError) -> ClockLook {
        try ClockLook(tier: tier, keyLight: normalized(SIMD3<Double>(-0.4, -0.5, 0.77)), keyIntensity: keyIntensity,
                      ambientSky: SIMD3<Double>(0.10, 0.12, 0.18), ambientGround: SIMD3<Double>(0.03, 0.03, 0.05),
                      specularPower: 48, specularIntensity: 0.35, rimPower: rimPower, rimIntensity: 0.8,
                      pathCore: 1.0, particleCore: 2.0, nodeCore: 0.5, iridescence: true, filmThicknessNm: 420,
                      filmIndex: 1.45, rippleGrid: rippleGrid, rippleAmplitude: rippleAmplitude, glow: glow)
    }

    /// The refusal of `makeLook` with the given changes, or nil when it succeeds.
    static func lookRefusal(tier: Int = 0, keyIntensity: Double = 0.8, rimPower: Double = 3.0, rippleGrid: Int = 64,
                            rippleAmplitude: Double = 0.05) -> LookError? {
        do {
            let glow: ClockGlow = try makeGlow()
            _ = try makeLook(tier: tier, keyIntensity: keyIntensity, rimPower: rimPower, rippleGrid: rippleGrid,
                             rippleAmplitude: rippleAmplitude, glow: glow)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `makeGlow` with the given changes, or nil when it succeeds.
    static func glowRefusal(threshold: Double = 0.55, knee: Double = 0.5, intensity: Double = 1.0,
                            radius: Int = 8) -> LookError? {
        do {
            _ = try makeGlow(threshold: threshold, knee: knee, intensity: intensity, radius: radius)
            return nil
        } catch {
            return error
        }
    }

    /// The refusal of `ClockLookTable.standard.tier(_:)`, or nil when it succeeds.
    static func tierRefusal(_ tier: Int) -> LookError? {
        do {
            _ = try ClockLookTable.standard.tier(tier)
            return nil
        } catch {
            return error
        }
    }

    // MARK: Helpers — catalog and sheet

    /// The bundled curriculum, loaded once per process.
    static let loaded: Result<ClockCurriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled curriculum.
    static func loadCatalog() -> Result<ClockCurriculum, ClockCurriculumError> {
        do {
            return .success(try ClockCurriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled curriculum, or its load error.
    static func catalog() throws -> ClockCurriculum {
        try loaded.get()
    }

    /// The lowest z of the path part's vertices, or nil without a path part.
    static func lowestPathZ(_ snapshot: Snapshot) -> Double? {
        guard let path = snapshot.parts.first(where: { (part: ClockScenePart) -> Bool in part.kind == .path }) else {
            return nil
        }
        var lowest: Double = .infinity
        for p in path.mesh.positions { lowest = min(lowest, p.z) }
        return lowest
    }

    /// The spec's ripple height h(ρ, t), computed independently: (A · R ÷ g) · Σᵢ sin(2π (ρ ÷ λᵢ − mᵢ t ÷ 512 +
    /// φᵢ ÷ 65,536)) with λᵢ = 0.8 R ÷ (1 + 0.25 i), ρ the planar distance from `centre`, t reduced mod 512.
    static func rippleHeight(x: Double, y: Double, centre: Vec3, reach: Double, gears: [ClockGear], tick: Int,
                             amplitude: Double) -> Double {
        let dx: Double = x - centre.x
        let dy: Double = y - centre.y
        let rho: Double = (dx * dx + dy * dy).squareRoot()
        let t: Double = Double(((tick % cycle) + cycle) % cycle)
        var sum: Double = 0
        for i in 0..<gears.count {
            let lambda: Double = 0.8 * reach / (1 + 0.25 * Double(i))
            let turns: Double = rho / lambda - Double(gears[i].ratio) * t / Double(cycle)
                + Double(gears[i].phase) / phaseUnits
            sum += sin(2 * Double.pi * turns)
        }
        return amplitude * reach / Double(gears.count) * sum
    }

    /// The shortest wavelength of a level with `gearCount` effective gears: 0.8 R ÷ (1 + 0.25 (g − 1)).
    static func shortestWavelength(reach: Double, gearCount: Int) -> Double {
        0.8 * reach / (1 + 0.25 * Double(max(gearCount, 1) - 1))
    }

    /// The x and y extremes of a mesh's positions.
    static func extent(_ mesh: Mesh) -> (minX: Double, maxX: Double, minY: Double, maxY: Double, maxZ: Double) {
        var minX: Double = .infinity
        var maxX: Double = -.infinity
        var minY: Double = .infinity
        var maxY: Double = -.infinity
        var maxZ: Double = -.infinity
        for p in mesh.positions {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
            maxZ = max(maxZ, p.z)
        }
        return (minX: minX, maxX: maxX, minY: minY, maxY: maxY, maxZ: maxZ)
    }

    // MARK: Colour roles

    @Test func colorRolesHaveTheirLinearValues() {
        // Equal to RippleClockworkGeometryDrawing.color(_:) (R03-G02-04); the parity tests compare the two on iOS.
        #expect(ClockColorRole.path.linear == SIMD3<Double>(0.20, 0.85, 1.00))
        #expect(ClockColorRole.gear.linear == SIMD3<Double>(1.00, 0.80, 0.25))
        #expect(ClockColorRole.node.linear == SIMD3<Double>(0.30, 1.00, 0.55))
        #expect(ClockColorRole.volume.linear == SIMD3<Double>(0.60, 0.12, 0.12))
        #expect(ClockColorRole.particle.linear == SIMD3<Double>(0.95, 0.95, 0.95))
    }

    // MARK: T-R03G0205-010 — the shading twin

    @Test func zeroVectorsGiveFiniteOutput() throws {
        let zero: SIMD3<Double> = SIMD3<Double>(0, 0, 0)
        let unit: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let pairs: [(SIMD3<Double>, SIMD3<Double>)] = [(zero, unit), (unit, zero), (zero, zero)]
        for tier in 0...3 {
            let look: ClockLook = try Self.look(tier)
            for partClass in Self.classes {
                for (normal, viewer) in pairs {
                    for s in Self.sheetSamples {
                        let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look,
                                                          sheet: s)
                        #expect(Self.inUnitRange(c), "tier \(tier) \(partClass) n=\(normal) v=\(viewer): \(c)")
                    }
                }
            }
        }
    }

    @Test func cappedClassesStayAtOrBelowTheCapOnEveryTier() throws {
        let n: Int = Self.gridSize
        for tier in 0...3 {
            let look: ClockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.classes {
                let samples: [Double] = partClass == .sheet ? Self.sheetSamples : [0]
                var outOfRange: Int = 0
                var highest: Double = 0
                for x in 0..<n {
                    let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(x))
                    for y in 0..<n {
                        let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(y))
                        for s in samples {
                            let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer,
                                                              look: look, sheet: s)
                            if !Self.inUnitRange(c) {
                                outOfRange += 1
                                continue
                            }
                            highest = max(highest, Self.decodedLuminance(c))
                        }
                    }
                }
                #expect(outOfRange == 0, "tier \(tier) \(partClass): every output lies in 0 … 1")
                if Self.cappedClasses.contains(partClass) {
                    #expect(highest <= Self.partCap + 1e-9,
                            "tier \(tier) \(partClass): linear luminance \(highest) ≤ 0.25")
                }
            }
        }
    }

    @Test func emitterPeaksMeetClarificationFour() throws {
        let n: Int = Self.gridSize
        let look: ClockLook = try Self.look(0)
        let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
        let p: SIMD3<Double> = Self.perpendicular(to: l)
        let emitters: [ClockPartClass] = [.particle, .path, .node]
        var peaks: [Double] = []
        for partClass in emitters {
            var peak: Double = 0
            for x in 0..<n {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(x))
                for y in 0..<n {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(y))
                    let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look)
                    peak = max(peak, Self.encodedLuminance(c))
                }
            }
            print("PROBE look-peak \(partClass) \(peak)")
            peaks.append(peak)
        }
        #expect(peaks[0] >= 0.9, "particle peak \(peaks[0]) ≥ 0.9 (sRGB-encoded)")
        #expect(peaks[1] >= 0.7, "path peak \(peaks[1]) ≥ 0.7 (sRGB-encoded)")
        #expect(peaks[2] >= 0.6 && peaks[2] <= 0.7, "node peak \(peaks[2]) in 0.6 … 0.7 (sRGB-encoded)")
        #expect(peaks[2] > 0.275, "the node peak reaches the knee's soft start")
    }

    @Test func backFacingLightKeepsTheAmbientTerm() throws {
        for tier in 0...3 {
            let look: ClockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let normal: SIMD3<Double> = -l
            let viewer: SIMD3<Double> = Self.perpendicular(to: l)
            for partClass in Self.classes {
                for s in Self.sheetSamples {
                    let c: SIMD3<Double> = Self.shade(partClass, normal: normal, toViewer: viewer, look: look,
                                                      sheet: s)
                    #expect(Self.inUnitRange(c), "tier \(tier) \(partClass): \(c)")
                    #expect(Self.decodedLuminance(c) > 0, "tier \(tier) \(partClass): the ambient term remains")
                }
            }
        }
    }

    // MARK: T-R03G0205-014 — the ripple sheet

    @Test func sheetHeightsEqualTheFormulaOnTheStillLevels() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        let look: ClockLook = try Self.look(0)
        let amplitude: Double = look.rippleAmplitude
        let grid: Int = look.rippleGrid
        var worst: Double = 0
        for index in Self.stillIndices {
            let entry: ClockCurriculumEntry = curriculum.entries[index]
            let level: Level = entry.level
            let reach: Double = Compiler.reach(level)
            let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, entry.target)
            for tick in Self.sheetTicks {
                let snapshot: Snapshot = try Compiler.compile(level, settings: entry.target, tick: tick, tier: 0)
                let sheet: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: entry.target,
                                                                         tick: tick, look: look, snapshot: snapshot)
                let label: String = "\(level.id) tick \(tick)"
                let centre: Vec3 = ClockSceneFraming.bounds(snapshot).centre
                let lowest: Double = try #require(Self.lowestPathZ(snapshot), "\(label): a path part")
                let planeZ: Double = lowest - Self.clearance * reach - amplitude * reach
                #expect(abs(sheet.planeZ - planeZ) <= Self.heightTolerance, "\(label): plane z \(sheet.planeZ)")
                let positions: [Vec3] = sheet.mesh.positions
                #expect(positions.count == (grid + 1) * (grid + 1), "\(label): (grid + 1)² vertices")
                #expect(sheet.mesh.uvs.count == positions.count, "\(label): one uv per vertex")
                let box = Self.extent(sheet.mesh)
                let span: Double = 2 * Self.halfExtent * reach
                let spanTolerance: Double = 1e-9 * (1 + reach)
                #expect(abs((box.maxX - box.minX) - span) <= spanTolerance, "\(label): x spans 2.6 R")
                #expect(abs((box.maxY - box.minY) - span) <= spanTolerance, "\(label): y spans 2.6 R")
                #expect(abs((box.maxX + box.minX) * 0.5 - centre.x) <= spanTolerance, "\(label): centred in x")
                #expect(abs((box.maxY + box.minY) * 0.5 - centre.y) <= spanTolerance, "\(label): centred in y")
                let cell: Double = span / Double(grid)
                for k in 0..<Self.sampledVertices {
                    let v: Int = k * (positions.count - 1) / (Self.sampledVertices - 1)
                    let p: Vec3 = positions[v]
                    let gx: Double = (p.x - box.minX) / cell
                    let gy: Double = (p.y - box.minY) / cell
                    #expect(abs(gx - gx.rounded()) <= 1e-6 && abs(gy - gy.rounded()) <= 1e-6,
                            "\(label) vertex \(v): on the grid lattice")
                    let h: Double = Self.rippleHeight(x: p.x, y: p.y, centre: centre, reach: reach, gears: gears,
                                                      tick: tick, amplitude: amplitude)
                    let zError: Double = abs(p.z - (planeZ + h))
                    let hError: Double = abs(sheet.height(x: p.x, y: p.y) - h)
                    worst = max(worst, max(zError, hError))
                    #expect(zError <= Self.heightTolerance, "\(label) vertex \(v): z error \(zError)")
                    #expect(hError <= Self.heightTolerance, "\(label) vertex \(v): height(x:y:) error \(hError)")
                    let s: Double = h / (amplitude * reach)
                    #expect(abs(sheet.mesh.uvs[v].x - (s + 1) / 2) <= 1e-9, "\(label) vertex \(v): uv.x")
                }
            }
        }
        print("PROBE sheet-formula-max-error \(worst)")
    }

    @Test func sheetRepeatsEveryCycleAndMovesWithTheTick() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        let look: ClockLook = try Self.look(0)
        for index in Self.stillIndices {
            let entry: ClockCurriculumEntry = curriculum.entries[index]
            let level: Level = entry.level
            for tick in Self.sheetTicks {
                let a: Snapshot = try Compiler.compile(level, settings: entry.target, tick: tick, tier: 0)
                let b: Snapshot = try Compiler.compile(level, settings: entry.target, tick: tick + Self.cycle,
                                                       tier: 0)
                let first: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: entry.target,
                                                                         tick: tick, look: look, snapshot: a)
                let second: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: entry.target,
                                                                          tick: tick + Self.cycle, look: look,
                                                                          snapshot: b)
                #expect(first.mesh == second.mesh, "\(level.id) tick \(tick): t and t + 512 give equal meshes")
                #expect(first.planeZ == second.planeZ, "\(level.id) tick \(tick): equal planes")
            }
            let still: Snapshot = try Compiler.compile(level, settings: entry.target, tick: 0, tier: 0)
            let zero: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: entry.target, tick: 0,
                                                                    look: look, snapshot: still)
            let one: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: entry.target, tick: 1,
                                                                   look: look, snapshot: still)
            #expect(zero.mesh.positions != one.mesh.positions, "\(level.id): the crests move with the tick")
        }
    }

    @Test func everyTierHasEnoughCellsPerShortestWavelength() throws {
        for tier in 0...3 {
            let look: ClockLook = try Self.look(tier)
            #expect(look.rippleGrid == Self.tierGrids[tier], "tier \(tier): ripple grid")
            // Worst case eight gears: λ₇ = 0.8 R ÷ 2.75 over cells of 2.6 R ÷ grid (R cancels).
            let cellsPerWave: Double = (0.8 / 2.75) / (2 * Self.halfExtent / Double(look.rippleGrid))
            print("PROBE sheet-cells-per-wave tier \(tier) \(cellsPerWave)")
            #expect(cellsPerWave >= Self.minimumCellsPerWave, "tier \(tier): \(cellsPerWave) ≥ 3.5")
        }
    }

    @Test func nonFiniteReachIsRefused() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        let entry: ClockCurriculumEntry = curriculum.entries[0]
        let look: ClockLook = try Self.look(0)
        var cache: ClockSceneCache = ClockSceneCache(level: entry.level)
        let snapshot: Snapshot = try cache.snapshot(settings: entry.target, tick: 0, tier: 0)
        let reaches: [Double] = [.nan, .infinity, -.infinity]
        for reach in reaches {
            var refusal: LookError? = nil
            do throws(ClockLookError) {
                _ = try ClockRippleSheet.build(level: entry.level, settings: entry.target, tick: 0, look: look,
                                               snapshot: snapshot, reach: reach)
            } catch {
                refusal = error
            }
            var accepted: Bool = false
            switch refusal {
            case .sheet?:
                accepted = true
            case .range(let field, let value)?:
                accepted = field == "reach" && !value.isFinite
            default:
                accepted = false
            }
            #expect(accepted, "reach \(reach): refused, got \(String(describing: refusal))")
            #expect(refusal?.reasonCode == Self.reasonCode, "reach \(reach): reason code")
        }
    }

    /// What one sheet of the sweep showed, without its mesh.
    struct SheetRecord: Sendable {
        /// "<id> <start|target> tier <k>".
        let label: String
        /// The compile or build error, or nil.
        let failure: String?
        /// The sheet's vertex count and the expected (grid + 1)².
        let vertices: Int
        let expectedVertices: Int
        /// The highest sheet vertex z and the lowest path z.
        let highestZ: Double
        let lowestPathZ: Double
        /// The relative error of the sheet's x and y spans against 2.6 R.
        let spanError: Double
        /// Grid cells per shortest wavelength of the level's gear count.
        let cellsPerWave: Double
    }

    /// The sweep's results, written by index from the worker threads under a lock.
    final class RecordBox: @unchecked Sendable {
        private let lock: NSLock = NSLock()
        private var slots: [SheetRecord?]
        init(count: Int) { slots = [SheetRecord?](repeating: nil, count: count) }
        func set(_ index: Int, _ record: SheetRecord) {
            lock.lock()
            slots[index] = record
            lock.unlock()
        }
        func all() -> [SheetRecord] {
            lock.lock()
            defer { lock.unlock() }
            var result: [SheetRecord] = []
            for slot in slots { if let record = slot { result.append(record) } }
            return result
        }
    }

    /// The record of one (level, setting, tier) at tick 0.
    static func sheetRecord(_ level: Level, settings: ClockSettings, look: ClockLook, label: String,
                            cache: inout ClockSceneCache) -> SheetRecord {
        let expected: Int = (look.rippleGrid + 1) * (look.rippleGrid + 1)
        let snapshot: Snapshot
        let sheet: ClockRippleSheet
        do {
            snapshot = try cache.snapshot(settings: settings, tick: 0, tier: look.tier)
        } catch {
            return SheetRecord(label: label, failure: "compile \(error)", vertices: 0, expectedVertices: expected,
                               highestZ: 0, lowestPathZ: 0, spanError: 0, cellsPerWave: 0)
        }
        do {
            sheet = try ClockRippleSheet.build(level: level, settings: settings, tick: 0, look: look,
                                               snapshot: snapshot)
        } catch {
            return SheetRecord(label: label, failure: "sheet \(error)", vertices: 0, expectedVertices: expected,
                               highestZ: 0, lowestPathZ: 0, spanError: 0, cellsPerWave: 0)
        }
        let reach: Double = Compiler.reach(level)
        let box = extent(sheet.mesh)
        let span: Double = 2 * halfExtent * reach
        let spanError: Double = max(abs((box.maxX - box.minX) - span), abs((box.maxY - box.minY) - span)) / span
        let cell: Double = (box.maxX - box.minX) / Double(look.rippleGrid)
        let gearCount: Int = RippleClockworkField.effectiveGears(level, settings).count
        let cellsPerWave: Double = shortestWavelength(reach: reach, gearCount: gearCount) / cell
        return SheetRecord(label: label, failure: nil, vertices: sheet.mesh.positions.count,
                           expectedVertices: expected, highestZ: box.maxZ,
                           lowestPathZ: lowestPathZ(snapshot) ?? -.infinity, spanError: spanError,
                           cellsPerWave: cellsPerWave)
    }

    /// The 800 sheets (catalog order; start then target; tiers 0 … 3), one job per level over the cores, each job
    /// with one `ClockSceneCache` for its 8 scenes. Empty when the catalog or the look table does not load.
    static func buildSweep() -> [SheetRecord] {
        guard let curriculum = try? loaded.get() else { return [] }
        var looks: [ClockLook] = []
        for tier in 0...3 {
            guard let look = try? ClockLookTable.standard.tier(tier) else { return [] }
            looks.append(look)
        }
        let tierLooks: [ClockLook] = looks
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [ClockCurriculumEntry] = curriculum.entries
        let box: RecordBox = RecordBox(count: entries.count * 8)
        DispatchQueue.concurrentPerform(iterations: entries.count) { (index: Int) in
            let level: Level = entries[index].level
            var cache: ClockSceneCache = ClockSceneCache(level: level)
            let settings: [(String, ClockSettings)] = [("start", level.startSettings),
                                                       ("target", entries[index].target)]
            for (offset, setting) in settings.enumerated() {
                for tier in 0...3 {
                    let label: String = "\(level.id) \(setting.0) tier \(tier)"
                    box.set(index * 8 + offset * 4 + tier,
                            sheetRecord(level, settings: setting.1, look: tierLooks[tier], label: label,
                                        cache: &cache))
                }
            }
        }
        let records: [SheetRecord] = box.all()
        let elapsed: Duration = clock.now - started
        let seconds: Double = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) * 1e-18
        print("PROBE sheet-sweep-seconds \(seconds) sheets \(records.count)")
        return records
    }

    @Test func sweepSheetsLieBelowThePathWithTheirGrids() throws {
        let curriculum: ClockCurriculum = try Self.catalog()
        let records: [SheetRecord] = Self.buildSweep()
        #expect(curriculum.entries.count == 100)
        #expect(records.count == 800, "100 levels × 2 settings × 4 tiers")
        var failures: [String] = []
        var above: [String] = []
        var counts: [String] = []
        var spans: [String] = []
        var sparse: [String] = []
        var lowestMargin: Double = .infinity
        for record in records {
            if let failure = record.failure {
                failures.append("\(record.label): \(failure)")
                continue
            }
            if !(record.highestZ < record.lowestPathZ) {
                above.append("\(record.label): \(record.highestZ) ≥ \(record.lowestPathZ)")
            }
            lowestMargin = min(lowestMargin, record.lowestPathZ - record.highestZ)
            if record.vertices != record.expectedVertices {
                counts.append("\(record.label): \(record.vertices) ≠ \(record.expectedVertices)")
            }
            if record.spanError > 1e-9 {
                spans.append("\(record.label): \(record.spanError)")
            }
            if record.cellsPerWave < Self.minimumCellsPerWave {
                sparse.append("\(record.label): \(record.cellsPerWave)")
            }
        }
        print("PROBE sheet-sweep-margin \(lowestMargin)")
        #expect(failures.isEmpty, "builds: \(failures.prefix(5))")
        #expect(above.isEmpty, "sheet below the path: \(above.prefix(5))")
        #expect(counts.isEmpty, "(grid + 1)² vertices: \(counts.prefix(5))")
        #expect(spans.isEmpty, "±1.3 R extent: \(spans.prefix(5))")
        #expect(sparse.isEmpty, "≥ 3.5 cells per shortest wavelength: \(sparse.prefix(5))")
    }

    // MARK: T-R03G0205-016 — glow

    @Test func glowGraphsValidateOnEveryGlowingTier() throws {
        let intensities: [Double] = [1.0, 0.9, 0.8]
        let radii: [Double] = [8, 6, 4]
        let qualities: [Double] = [0, 0, 1]
        let sizes: [(width: Int, height: Int)] = [(width: 1_290, height: 2_796), (width: 2_048, height: 2_732)]
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                try ClockLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                try ClockLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            for size in sizes {
                _ = try EffectGraphValidator.validate(graph, width: size.width, height: size.height,
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
                _ = try EffectGraphValidator.validate(reduced, width: size.width, height: size.height,
                                                      quotaBytes: EffectGraphValidator.defaultQuota)
            }
            #expect(graph.passes.count == 1, "tier \(tier): one pass")
            let pass: EffectPassDescription = try #require(graph.passes.first)
            #expect(pass.type == "emissive")
            #expect(pass.id == "glow")
            #expect(Array(pass.inputs.values) == ["scene"], "tier \(tier): the pass reads the scene")
            #expect(pass.output == "out")
            #expect(graph.output == pass.output)
            #expect(pass.params["threshold"] == [0.55])
            #expect(pass.params["knee"] == [0.5])
            #expect(pass.params["intensity"] == [intensities[tier]])
            #expect(pass.params["radius"] == [radii[tier]])
            #expect((pass.params["quality"] ?? [0]) == [qualities[tier]])
            #expect((pass.params["exposure"] ?? [0]) == [0], "tier \(tier): exposure 0")
            #expect((pass.params["tonemap"] ?? [0]) == [0], "tier \(tier): tone map 0")
        }
    }

    @Test func reduceFlashingHalvesTheGlowAndAppendsTheFlashLimit() throws {
        for tier in 0...2 {
            let graph: EffectGraphDescription = try #require(
                try ClockLookTable.standard.glowGraph(tier: tier, reduceFlashing: false))
            let reduced: EffectGraphDescription = try #require(
                try ClockLookTable.standard.glowGraph(tier: tier, reduceFlashing: true))
            let glow: EffectPassDescription = try #require(reduced.passes.first)
            #expect(glow.type == "emissive", "tier \(tier): the glow comes first")
            let full: Double = try #require(graph.passes.first?.params["intensity"]?.first)
            let half: Double = try #require(glow.params["intensity"]?.first)
            #expect(half == full * 0.5, "tier \(tier): Reduce Flashing halves the intensity")
            let limit: EffectPassDescription = try #require(reduced.passes.last)
            #expect(reduced.passes.count == 2, "tier \(tier): the glow and the flash limit")
            #expect(limit.type == "flashLimit", "tier \(tier): the flash limit is the final pass")
            #expect(Array(limit.inputs.values) == [glow.output], "tier \(tier): the limit reads the glow")
            #expect(reduced.output == limit.output, "tier \(tier): the limit's output is the graph's")
        }
    }

    @Test func tierThreeHasNoGlow() throws {
        let look: ClockLook = try Self.look(3)
        #expect(look.glow == nil)
        #expect(look.iridescence == false)
        #expect(try ClockLookTable.standard.glowGraph(tier: 3, reduceFlashing: false) == nil)
        #expect(try ClockLookTable.standard.glowGraph(tier: 3, reduceFlashing: true) == nil)
    }

    @Test func kneeCapRuleRefusesASoftStartAtOrBelowTheCap() {
        let atCap: LookError? = Self.glowRefusal(threshold: 0.5, knee: 0.5)
        #expect(atCap == .range(field: "glow.softStart", value: 0.25), "threshold · (1 − knee) = 0.25 is refused")
        #expect(atCap?.reasonCode == Self.reasonCode)
        let below: LookError? = Self.glowRefusal(threshold: 1.0, knee: 0.9)
        #expect(below != nil, "threshold · (1 − knee) = 0.1 is refused")
        #expect(below?.reasonCode == Self.reasonCode)
        #expect(Self.glowRefusal(threshold: 0.55, knee: 0.5) == nil, "the tier values pass (0.275 > 0.25)")
    }

    // MARK: T-R03G0205-020 — digest and refusals

    @Test func lookDigestIsPinned() {
        let digest: String = ClockLookTable.standard.digest
        print("PROBE look-digest \(digest)")
        #expect(digest == ClockLookTable.standard.digest, "two reads agree")
        #expect(digest.count == 64)
        let hex: Set<Character> = Set("0123456789abcdef")
        #expect(digest.allSatisfy { (c: Character) -> Bool in hex.contains(c) }, "lowercase hex")
        if Self.pinnedLookDigest == "RECORD" {
            Issue.record("look digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedLookDigest)
        }
    }

    @Test func standardTableHoldsTheDataModelValues() throws {
        let key: SIMD3<Double> = Self.normalized(SIMD3<Double>(-0.4, -0.5, 0.77))
        let intensities: [Double] = [1.0, 0.9, 0.8]
        let radii: [Int] = [8, 6, 4]
        let qualities: [Int] = [0, 0, 1]
        for tier in 0...3 {
            let look: ClockLook = try Self.look(tier)
            #expect(look.tier == tier)
            let error: SIMD3<Double> = look.light.keyLight - key
            #expect(abs(error.x) + abs(error.y) + abs(error.z) <= 1e-12, "tier \(tier): key light")
            #expect(look.light.keyIntensity == 0.8)
            #expect(look.light.ambientSky == SIMD3<Double>(0.10, 0.12, 0.18))
            #expect(look.light.ambientGround == SIMD3<Double>(0.03, 0.03, 0.05))
            #expect(look.light.specularPower == 48)
            #expect(look.light.specularIntensity == 0.35)
            #expect(look.rimPower == 3.0)
            #expect(look.rimIntensity == 0.8)
            let cores: [Double] = [look.pathCore, look.particleCore, look.nodeCore]
            #expect(cores.allSatisfy { (c: Double) -> Bool in c >= 0 && c <= 4 }, "tier \(tier): cores 0 … 4")
            #expect(look.iridescence == (tier < 3))
            #expect(look.filmThicknessNm == 420)
            #expect(look.filmIndex == 1.45)
            #expect(look.rippleGrid == Self.tierGrids[tier])
            #expect(look.rippleAmplitude == 0.05)
            if tier < 3 {
                let glow: ClockGlow = try #require(look.glow, "tier \(tier): a glow")
                #expect(glow.threshold == 0.55)
                #expect(glow.knee == 0.5)
                #expect(glow.intensity == intensities[tier])
                #expect(glow.radius == radii[tier])
                #expect(glow.quality == qualities[tier])
            } else {
                #expect(look.glow == nil)
            }
        }
        #expect(Self.lookRefusal() == nil, "the helper's tier-0 values are valid")
    }

    @Test func invalidSettingsAreRefusedWithTheirExactErrors() {
        let tierFour: LookError? = Self.tierRefusal(4)
        #expect(tierFour == .tier(4), "tier(4) is refused")
        #expect(tierFour?.reasonCode == Self.reasonCode)
        #expect(Self.tierRefusal(-1) == .tier(-1), "tier(-1) is refused")

        let nanKey: LookError? = Self.lookRefusal(keyIntensity: .nan)
        var isNaNKey: Bool = false
        if case .light(.keyIntensity(let value))? = nanKey { isNaNKey = value.isNaN }
        #expect(isNaNKey, "NaN key intensity: got \(String(describing: nanKey))")
        #expect(nanKey?.reasonCode == Self.reasonCode)

        let highKey: LookError? = Self.lookRefusal(keyIntensity: 4.1)
        #expect(highKey == .light(.keyIntensity(4.1)), "key intensity 4.1")

        let rim: LookError? = Self.lookRefusal(rimPower: 17)
        #expect(rim == .range(field: "rimPower", value: 17))
        #expect(rim?.reasonCode == Self.reasonCode)

        let nanRim: LookError? = Self.lookRefusal(rimPower: .nan)
        var isNaNRim: Bool = false
        if case .range(let field, let value)? = nanRim { isNaNRim = field == "rimPower" && value.isNaN }
        #expect(isNaNRim, "NaN rim power: got \(String(describing: nanRim))")

        let glowCap: LookError? = Self.glowRefusal(intensity: 1.6)
        #expect(glowCap == .range(field: "glow.intensity", value: 1.6))
        #expect(glowCap?.reasonCode == Self.reasonCode)

        let knee: LookError? = Self.glowRefusal(threshold: 0.5, knee: 0.5)
        #expect(knee == .range(field: "glow.softStart", value: 0.25), "knee cap breach")
        #expect(knee?.reasonCode == Self.reasonCode)

        let grid: LookError? = Self.lookRefusal(rippleGrid: 31)
        #expect(grid == .range(field: "rippleGrid", value: 31))
        #expect(grid?.reasonCode == Self.reasonCode)
        #expect(Self.lookRefusal(rippleGrid: 97) == .range(field: "rippleGrid", value: 97))

        let amplitude: LookError? = Self.lookRefusal(rippleAmplitude: 0.11)
        #expect(amplitude == .range(field: "rippleAmplitude", value: 0.11))
        #expect(amplitude?.reasonCode == Self.reasonCode)

        let lookTier: LookError? = Self.lookRefusal(tier: 4)
        #expect(lookTier == .tier(4), "ClockLook tier 4 is refused")
    }

    // MARK: - T-R03G0205-031

    @Test func governorLevelsAreTableTiers() throws {
        let table: ClockLookTable = ClockLookTable.standard
        var governor: FrameTimeGovernor = try table.governor()
        #expect(governor.levelCount == table.tiers.count)
        var changedAt: [Int] = []
        for frame in 1 ... 40 {
            let before: Int = governor.level
            let after: Int = governor.step(delta: 0.02)
            if after != before { changedAt.append(frame) }
            #expect((try? table.tier(after)) != nil, "level \(after) is a tier")
        }
        #expect(changedAt == [30])
        #expect(governor.level == 1)
        var slow: FrameTimeGovernor = try table.governor(level: 3)
        for _ in 0 ..< 200 { slow.step(delta: 0.02) }
        #expect(slow.level == 3)
        #expect(throws: FrameTimeGovernorError.level(4)) { _ = try table.governor(level: 4) }
    }

    // MARK: - R03-G02-06 T-R03G0206-007: the gear-ring highlight (research D7)

    /// The hue of a colour in degrees 0 … 360 (0 for a grey).
    static func hueDegrees(_ c: SIMD3<Double>) -> Double {
        let high: Double = max(c.x, max(c.y, c.z))
        let low: Double = min(c.x, min(c.y, c.z))
        let chroma: Double = high - low
        if chroma <= 1e-12 { return 0 }
        var h: Double
        if high == c.x {
            h = (c.y - c.z) / chroma
        } else if high == c.y {
            h = (c.z - c.x) / chroma + 2
        } else {
            h = (c.x - c.y) / chroma + 4
        }
        h *= 60
        return h < 0 ? h + 360 : h
    }

    @Test func ringHighlightRaisesTheRingWithinItsHueAndCap() throws {
        let n: Int = Self.gridSize
        let role: SIMD3<Double> = ClockColorRole.gear.linear
        #expect(ClockLook.highlightLuminanceCap == 0.40)
        for tier in 0...3 {
            let look: ClockLook = try Self.look(tier)
            let l: SIMD3<Double> = Self.normalized(look.light.keyLight)
            let p: SIMD3<Double> = Self.perpendicular(to: l)
            var plainSum: Double = 0
            var litSum: Double = 0
            var plainMean: SIMD3<Double> = .zero
            var litMean: SIMD3<Double> = .zero
            var highest: Double = 0
            var unchanged: Int = 0
            for x in 0..<n {
                let normal: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(x))
                for y in 0..<n {
                    let viewer: SIMD3<Double> = Self.inPlane(l, p, angle: Self.gridAngle(y))
                    let plain: SIMD3<Double> = ClockShading.shade(.ring, role: role, normal: normal,
                                                                  toViewer: viewer, look: look)
                    let zero: SIMD3<Double> = ClockShading.shade(.ring, role: role, normal: normal,
                                                                 toViewer: viewer, look: look, highlight: 0)
                    if zero != plain { unchanged += 1 }
                    let lit: SIMD3<Double> = ClockShading.shade(.ring, role: role, normal: normal,
                                                                toViewer: viewer, look: look, highlight: 0.5)
                    #expect(Self.inUnitRange(lit))
                    plainSum += Self.encodedLuminance(plain)
                    litSum += Self.encodedLuminance(lit)
                    highest = max(highest, Self.decodedLuminance(lit))
                    plainMean += plain
                    litMean += lit
                }
            }
            let count: Double = Double(n * n)
            let rise: Double = (litSum - plainSum) / count
            // SC-007 is a mean-colour measure (as the stills): the hue of the mean highlighted colour against the
            // gear role's hue (FR-006; single pixels swing with the thin film and the white specular, research D7
            // amendment 1); the shift from the unselected ring is printed for the record.
            var worstHue: Double = abs(Self.hueDegrees(litMean / count) - Self.hueDegrees(plainMean / count))
            if worstHue > 180 { worstHue = 360 - worstHue }
            var roleHue: Double = abs(Self.hueDegrees(litMean / count) - Self.hueDegrees(role))
            if roleHue > 180 { roleHue = 360 - roleHue }
            var plainRoleHue: Double = abs(Self.hueDegrees(plainMean / count) - Self.hueDegrees(role))
            if plainRoleHue > 180 { plainRoleHue = 360 - plainRoleHue }
            print("PROBE ring-highlight tier=\(tier) rise=\(rise) hue=\(worstHue) role-hue=\(roleHue) "
                  + "plain-role-hue=\(plainRoleHue) peak=\(highest)")
            #expect(unchanged == 0, "tier \(tier): highlight 0 is bit-equal to the R03-G02-05 output")
            #expect(rise >= 0.05, "tier \(tier): mean encoded luminance rises by \(rise) ≥ 0.05")
            #expect(highest <= ClockLook.highlightLuminanceCap + 1e-9, "tier \(tier): peak \(highest) ≤ 0.40")
            #expect(roleHue <= 15, "tier \(tier): mean hue within 15° of the gear role (\(roleHue))")
        }
    }
}
