// ClockRippleSheet — feature R03-G02-05 T-R03G0205-015 (agent B) (FR-R03G0205-003, 010; SC-R03G0205-003;
// clarifications 1, 2; spec §Ripple formula; data-model.md §ClockRippleSheet; research D3; contract
// specs/r03-g02-05-glsl-lighting-and-post-processing-v/contracts/look.md). The spectral ripple sheet below the
// clockwork: the interference of the level's effective gears at a control setting and tick, built on the CPU.
//
// With g effective gears of ratio mᵢ and phase φᵢ (1/65,536 of a turn), reach R
// (`RippleClockworkSceneCompiler.reach`), λᵢ = 0.8 R ÷ (1 + 0.25 i) and ρ the distance in the plane from the sheet's
// centre (the x and y of `ClockSceneFraming.bounds(snapshot).centre`):
//   h(ρ, t) = (rippleAmplitude · R ÷ g) · Σᵢ sin(2π (ρ ÷ λᵢ − mᵢ t ÷ 512 + φᵢ ÷ 65,536)),
// so |h| ≤ rippleAmplitude · R for any gear count. The sheet is a `Mesh.surface` grid of `rippleGrid` cells per side
// spanning ±1.3 R in x and y, vertex (x, y) at z = planeZ + h, with planeZ = (lowest z of the path part's vertices)
// − 0.25 R − rippleAmplitude · R, so every crest stays at least 0.25 R below the path. The tick is reduced mod 512
// (mᵢ is whole, so the sheet has the cycle's period). uv.x of a vertex comes from the shared height ramp
// (`MeshHeightRamp.ramped`, axis +z, plane planeZ, scale rippleAmplitude · R; feature R03-G07-05 T-R03G0705-005):
// (s + 1) ÷ 2 with s = clamp((z − planeZ) ÷ (rippleAmplitude · R), −1, 1), 0.5 for a zero amplitude; uv.y keeps
// the grid's v. The shortest wave (i = 7, λ ≈ 0.29 R) spans at least 3.5 cells on the coarsest grid
// (32 cells over 2.6 R).
//
// Pure: built on the caller's thread; the drawing uploads the mesh on the render thread. Nothing here reads time,
// randomness, GPU state or UIKit.
import Foundation
import RippleClockworkCore
import VisualCoreMath
import VisualCoreScenes

/// The ripple sheet of one level at a control setting, tick and look (see the file header for the formula).
///
/// Range: `mesh` has (rippleGrid + 1)² vertices; every vertex lies at most `amplitude` from `planeZ`, below the
/// path's lowest point by at least 0.25 R. Cost: holding a sheet costs its mesh. Deterministic: equal inputs give
/// bit-equal sheets on every platform.
public struct ClockRippleSheet: Sendable, Equatable {
    /// The half side of the sheet in reaches: 1.3 (the sheet spans 2.6 R).
    public static let extentFactor: Double = 1.3
    /// The clearance below the path's lowest point in reaches, before the amplitude: 0.25.
    public static let clearanceFactor: Double = 0.25
    /// The longest wavelength in reaches: 0.8 (wave i has 0.8 R ÷ (1 + 0.25 i)).
    public static let wavelengthFactor: Double = 0.8
    /// The wavelength divisor step per wave index: 0.25.
    public static let wavelengthStep: Double = 0.25
    /// Phase units in a full turn: 65,536 (the kernel's phase unit).
    static let phaseUnits: Double = 65_536

    /// One wave of the sum: its wavelength (world units), whole ratio and phase (1/65,536 of a turn).
    struct Wave: Sendable, Equatable {
        /// The wavelength λᵢ in world units.
        let wavelength: Double
        /// The effective gear's ratio mᵢ.
        let ratio: Int
        /// The effective gear's phase φᵢ, 1/65,536 of a turn.
        let phase: Int
    }

    /// The sheet mesh in world coordinates (identity model matrix): a grid surface facing +z, uv.x from the shared
    /// height ramp (`MeshHeightRamp.ramped`), (s + 1) ÷ 2.
    public let mesh: Mesh
    /// The z of the rest plane: the path's lowest z − 0.25 R − rippleAmplitude · R.
    public let planeZ: Double
    /// The x of the sheet's centre (the bounds centre of the snapshot).
    public let centreX: Double
    /// The y of the sheet's centre (the bounds centre of the snapshot).
    public let centreY: Double
    /// The reach R in world units.
    public let reach: Double
    /// The height bound rippleAmplitude · R in world units.
    public let amplitude: Double
    /// The grid's cells per side (the look's `rippleGrid`).
    public let grid: Int
    /// The tick the sheet shows, 0 … 511 (the requested tick reduced mod 512).
    public let tick: Int
    /// The waves, one per effective gear in level order.
    let waves: [Wave]

    /// The ripple sheet of `level` at `settings`, `tick` and `look`, below the path of `snapshot` (the scene of the
    /// same level and setting).
    ///
    /// Range: `settings` valid for the level (one step per dial, one index per selector, each in range); `tick` ≥ 0
    /// (reduced mod 512). Cost: (grid + 1)² · g sines (at most 9,409 · 8) plus one `Mesh.surface` build and the
    /// snapshot's bounds pass. Deterministic.
    /// - Throws: `.sheet` for a refused setting or tick, a snapshot without a path part, or a mesh error.
    public static func build(level: RippleClockworkLevel, settings: ClockSettings, tick: Int, look: ClockLook,
                             snapshot: ClockSceneSnapshot) throws(ClockLookError) -> ClockRippleSheet {
        try build(level: level, settings: settings, tick: tick, look: look, snapshot: snapshot,
                  reach: RippleClockworkSceneCompiler.reach(level))
    }

    /// The sheet with an explicit `reach` (the refusal test passes a non-finite one).
    ///
    /// Range, cost and determinism as the public overload.
    /// - Throws: as the public overload, and `.sheet` for a reach that is not finite and positive.
    static func build(level: RippleClockworkLevel, settings: ClockSettings, tick: Int, look: ClockLook,
                      snapshot: ClockSceneSnapshot, reach: Double) throws(ClockLookError) -> ClockRippleSheet {
        do throws(RippleClockworkSceneError) {
            try RippleClockworkSceneCompiler.validate(level, settings: settings, tick: tick, tier: look.tier)
        } catch {
            throw .sheet(describe(error))
        }
        guard reach.isFinite, reach > 0 else { throw .sheet("reach \(reach) is not finite and positive") }
        guard let path = snapshot.parts.first(where: { (part: ClockScenePart) -> Bool in part.kind == .path }),
              let lowest = path.mesh.positions.map({ (p: Vec3) -> Double in p.z }).min() else {
            throw .sheet("the snapshot has no path part")
        }
        let gears: [ClockGear] = RippleClockworkField.effectiveGears(level, settings)
        var waves: [Wave] = []
        for index in 0..<gears.count {
            let wavelength: Double = wavelengthFactor * reach / (1 + wavelengthStep * Double(index))
            waves.append(Wave(wavelength: wavelength, ratio: gears[index].ratio, phase: gears[index].phase))
        }
        let centre: Vec3 = ClockSceneFraming.bounds(snapshot).centre
        let amplitude: Double = look.rippleAmplitude * reach
        let planeZ: Double = lowest - clearanceFactor * reach - amplitude
        let reduced: Int = tick % RippleClockworkLevel.cycle
        let half: Double = extentFactor * reach
        let grid: Int = look.rippleGrid
        var mesh: Mesh
        do throws(MeshError) {
            mesh = try Mesh.surface(columns: grid, rows: grid, closedU: false,
                                    closedV: false) { (u: Double, v: Double) -> Vec3 in
                let x: Double = centre.x + (2 * u - 1) * half
                let y: Double = centre.y + (2 * v - 1) * half
                let h: Double = height(x: x, y: y, centreX: centre.x, centreY: centre.y, waves: waves,
                                       amplitude: amplitude, tick: reduced)
                return Vec3(x, y, planeZ + h)
            }
        } catch {
            throw .sheet(error.summary)
        }
        mesh = MeshHeightRamp.ramped(mesh, axis: Vec3(0, 0, 1), plane: planeZ, scale: amplitude)
        return ClockRippleSheet(mesh: mesh, planeZ: planeZ, centreX: centre.x, centreY: centre.y, reach: reach,
                                amplitude: amplitude, grid: grid, tick: reduced, waves: waves)
    }

    /// The ripple height h(ρ, t) above `planeZ` at world (`x`, `y`) at the sheet's tick (spec §Ripple formula).
    ///
    /// Range: any finite x, y (the formula extends past the sheet); |result| ≤ `amplitude`. Cost: g sines.
    /// Deterministic: the vertex z of the mesh is exactly `planeZ + height(x:y:)` at its x and y.
    public func height(x: Double, y: Double) -> Double {
        Self.height(x: x, y: y, centreX: centreX, centreY: centreY, waves: waves, amplitude: amplitude, tick: tick)
    }

    /// The formula of the file header for explicit inputs; `tick` already reduced.
    ///
    /// Cost: `waves.count` sines. Deterministic.
    static func height(x: Double, y: Double, centreX: Double, centreY: Double, waves: [Wave], amplitude: Double,
                       tick: Int) -> Double {
        guard !waves.isEmpty else { return 0 }
        let dx: Double = x - centreX
        let dy: Double = y - centreY
        let rho: Double = (dx * dx + dy * dy).squareRoot()
        let cycle: Double = Double(RippleClockworkLevel.cycle)
        var sum: Double = 0
        for wave in waves {
            let turns: Double = rho / wave.wavelength - Double(wave.ratio) * Double(tick) / cycle
                + Double(wave.phase) / phaseUnits
            sum += sin(2 * Double.pi * turns)
        }
        return amplitude / Double(waves.count) * sum
    }

    /// One line describing a refused scene input. Cost: O(1). Deterministic.
    static func describe(_ error: RippleClockworkSceneError) -> String {
        switch error {
        case let .settings(text):
            return "settings: \(text)"
        case let .tier(tier):
            return "tier \(tier) is outside 0 … 3"
        case let .tick(tick):
            return "tick \(tick) is negative"
        case let .budget(tier, vertices):
            return "tier \(tier) budget exceeded with \(vertices) vertices"
        case let .mesh(part, reason):
            return "\(part): \(reason)"
        }
    }
}
