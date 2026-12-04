// PrismHueColoring — feature R03-G03-05 T-R03G0305-017, T-R03G0305-019 (agent D) (FR-R03G0305-003, 004, 010;
// data-model.md §PrismHueColoring, §PrismRingStates; research D6, D7; contract
// specs/r03-g03-05-glsl-lighting-and-post-processing-v/contracts/look.md). The CPU half of the hue truth on screen:
// the voice tubes' per-vertex hue step (carried in uv.x) and the chord rings' sounded state and colour, both read from
// `PrismSymphonyField` only.
//
// Voice layout (from `PrismSceneLayout`, R03-G03-04 research D1): voice v's k-th prism of its path (k = 1 … L, L the
// path length) sits at x_k = `centres[v][k − 1].x`, x_1 < … < x_L, between the start x (−0.4) and the end x. Position
// (v, k) is the lane segment from x_k (the start for k = 0) to x_{k+1} (the end for k = L); its hue is h(v, k) =
// `PrismSymphonyField.hues(level, settings)[v][k]`. Prism k turns the hue by δ_k = `transfers[path[k − 1]]`.
//
// Hue step at a voice-mesh vertex of world x (research D6): the cross-over of prism k covers [x_k − w_k ÷ 2,
// x_k + w_k ÷ 2] with w_k = min(crossOver, x_k − x_{k−1}, x_{k+1} − x_k) (x_0 the start x, x_{L+1} the end x), so two
// neighbouring cross-overs touch at most. Inside, f = (x − (x_k − w_k ÷ 2)) ÷ w_k and step = h(v, k − 1) + f · d_k,
// d_k the short-way count of δ = δ_k mod 12 in 0 … 11 (d = δ if δ ≤ 6, else δ − 12; a 6 turns forward, a 0 keeps the
// hue). Outside every cross-over, step = h(v, k) with k = #{prisms with x_j < x} (exact integers). The step is reduced
// into 0 … 12 and uv.x = step ÷ 12 in [0, 1); positions, normals, indices and uv.y are copied unchanged.
//
// Ring layout: chord ring j is the ring of junction j at column X_j; junction j's three positions are (v, k_v) with
// k_v = `junctions[j].at[v]` for v = A, B, C, so the hues it hears are h(v, k_v). Nothing here reads time,
// randomness, GPU state or UIKit.
import PrismSymphonyCore
import VisualCoreMath
import VisualCoreParameters
import VisualCoreScenes

/// The hue colouring of the voice tubes (research D6): a copy of each voice part's mesh whose uv.x carries the
/// fractional hue step ÷ 12 of the field at each vertex's x.
///
/// Range: any valid level and setting with a snapshot compiled from them. Cost: O(voice vertices · path length).
/// Deterministic: equal inputs give bit-equal meshes on every platform.
public enum PrismHueColoring {
    /// The voice meshes of `snapshot` with uv.x = hue step ÷ 12 (see the file header), keyed by voice index (0 … 2).
    ///
    /// - Parameters:
    ///   - level: The level the snapshot was compiled from.
    ///   - settings: The prism setting the snapshot was compiled at (the hues and transfers are read at it).
    ///   - snapshot: The compiled scene; only its voice parts are read.
    ///   - crossOver: The widest cross-over along x, world units, 0.1 … 0.6 (`PrismLook.crossOver`).
    /// - Returns: One coloured mesh per voice part of the snapshot.
    /// - Throws: `.range(field: "crossOver", value:)` for a non-finite or out-of-range width; `.coloring(reason)` for a
    ///   snapshot of another level or setting, a snapshot without a voice part, a voice index outside the level, or a
    ///   voice mesh whose uv count differs from its vertex count.
    /// - Complexity: O(voice vertices · path length) plus one level fingerprint. Deterministic.
    public static func voices(level: PrismSymphonyLevel, settings: PrismSettings, snapshot: PrismSceneSnapshot,
                              crossOver: Double) throws(PrismLookError) -> [Int: Mesh] {
        guard crossOver.isFinite, crossOver >= 0.1, crossOver <= 0.6 else {
            throw .range(field: "crossOver", value: crossOver)
        }
        guard snapshot.levelFingerprint == level.fingerprint else {
            throw .coloring("the snapshot belongs to another level")
        }
        guard snapshot.settings == settings else {
            throw .coloring("the snapshot was compiled at another prism setting")
        }
        let layout: PrismSceneLayout = PrismSceneLayout(level: level)
        let hues: [[HueStep]] = PrismSymphonyField.hues(level, settings)
        let transfers: [Int] = PrismSymphonyField.transfers(level, settings)
        var result: [Int: Mesh] = [:]
        for part in snapshot.parts where part.kind == .voice {
            let voice: Int = part.index
            guard voice >= 0, voice < level.voices.count, voice < layout.centres.count, voice < hues.count else {
                throw .coloring("voice \(voice) is not a voice of the level")
            }
            var mesh: Mesh = part.mesh
            guard mesh.uvs.count == mesh.positions.count else {
                throw .coloring("voice \(voice) has \(mesh.uvs.count) uvs for \(mesh.positions.count) vertices")
            }
            let centres: [Double] = layout.centres[voice].map(\.x)
            let rowHues: [Int] = hues[voice].map(\.rawValue)
            let rowTransfers: [Int] = level.voices[voice].path.map { prism in transfers[prism] }
            for vertex in 0..<mesh.positions.count {
                let value: Double = step(x: mesh.positions[vertex].x, centres: centres, hues: rowHues,
                                         transfers: rowTransfers, startX: layout.startX, endX: layout.endX,
                                         crossOver: crossOver)
                mesh.uvs[vertex] = Vec2(uv(step: value), mesh.uvs[vertex].y)
            }
            result[voice] = mesh
        }
        guard !result.isEmpty else { throw .coloring("the snapshot has no voice part") }
        return result
    }

    /// The hue step 0 … 12 (exclusive) of a voice at world `x` (research D6, the file header).
    ///
    /// - Parameters:
    ///   - x: The world x of the vertex (any finite value; a NaN counts as the start x).
    ///   - centres: The voice's prism centres x_1 < … < x_L in path order.
    ///   - hues: The voice's hues h(v, 0) … h(v, L) as raw steps 0 … 11 (L + 1 values).
    ///   - transfers: The transfers δ_1 … δ_L of the voice's prisms in path order (L values, any integers).
    ///   - startX: The x of the voice's start point (left neighbour of the first prism).
    ///   - endX: The x of the voice's end point (right neighbour of the last prism).
    ///   - crossOver: The widest cross-over, world units (> 0).
    /// - Returns: The step reduced into [0, 12); an exact integer outside every cross-over.
    /// - Complexity: O(L). Deterministic.
    static func step(x: Double, centres: [Double], hues: [Int], transfers: [Int], startX: Double, endX: Double,
                     crossOver: Double) -> Double {
        let position: Double = x.isNaN ? startX : x
        let count: Int = min(centres.count, transfers.count, max(hues.count - 1, 0))
        guard !hues.isEmpty else { return 0 }
        var k: Int = 1
        while k <= count {
            let centre: Double = centres[k - 1]
            let left: Double = k == 1 ? startX : centres[k - 2]
            let right: Double = k == count ? endX : centres[k]
            let width: Double = min(crossOver, centre - left, right - centre)
            let low: Double = centre - width / 2
            let high: Double = centre + width / 2
            if width > 0, position >= low, position <= high {
                let fraction: Double = min(max((position - low) / width, 0), 1)
                let turned: Double = Double(hues[k - 1]) + fraction * Double(shortWay(transfers[k - 1]))
                return reduced(turned)
            }
            k += 1
        }
        var section: Int = 0
        for k in 0..<count where centres[k] < position { section += 1 }
        return reduced(Double(hues[min(section, hues.count - 1)]))
    }

    /// The short-way step count of a transfer: δ = transfer mod 12 in 0 … 11, then δ if δ ≤ 6, else δ − 12.
    ///
    /// Range: −5 … 6. Cost: O(1). Deterministic.
    static func shortWay(_ transfer: Int) -> Int {
        let delta: Int = ((transfer % 12) + 12) % 12
        return delta <= 6 ? delta : delta - 12
    }

    /// `step` reduced into [0, 12). Cost: O(1). Deterministic.
    static func reduced(_ step: Double) -> Double {
        var value: Double = step.truncatingRemainder(dividingBy: 12)
        if value < 0 { value += 12 }
        return value >= 12 ? 0 : value
    }

    /// uv.x of a reduced step: step ÷ 12 in [0, 1). Cost: O(1). Deterministic.
    static func uv(step: Double) -> Double {
        let value: Double = step / 12
        return value >= 1 ? 0 : value
    }
}

/// The chord rings' state (research D7): per junction, whether it sounds and the linear colour its ring shows.
///
/// Range: `sounded` and `chord` have one entry per junction in level order; a sounded entry's colour is the OKLab
/// mean of the three hue-wheel colours the junction hears, an unsounded entry's is `PrismLook.unsoundedGrey`.
/// Cost: O(junctions). Deterministic: read from `PrismSymphonyField.judge` only.
public struct PrismRingStates: Sendable, Equatable {
    /// Per junction, true when its sounding-root list is non-empty.
    public let sounded: [Bool]
    /// Per junction, the ring colour in linear RGB (not clamped: an OKLab mean may lie up to a few thousandths outside
    /// 0 … 1; the shading clamps its result).
    public let chord: [SIMD3<Double>]

    /// The ring states of `level` at `settings`: from `PrismSymphonyField.judge(level, settings)`.
    ///
    /// - Parameters:
    ///   - level: The level.
    ///   - settings: The prism setting (a missing index counts as the prism's start, as in the field).
    ///   - wheel: The hue wheel of the chord colours (default `PrismLook.wheel`).
    /// - Complexity: O(judgement + junctions). Deterministic.
    public init(level: PrismSymphonyLevel, settings: PrismSettings, wheel: HueWheel = PrismLook.wheel) {
        self.init(judgement: PrismSymphonyField.judge(level, settings), level: level, wheel: wheel)
    }

    /// The ring states of an existing judgement of `level`: sounded[j] = !junctionRoots[j].isEmpty; chord[j] the
    /// linear colour of the OKLab mean (A + B + C) ÷ 3 of `wheel.linear(step: h(v, k_v))` for v = A, B, C with
    /// k_v = `junctions[j].at[v]` (not clamped); an unsounded junction holds `PrismLook.unsoundedGrey`.
    ///
    /// - Parameters:
    ///   - judgement: `PrismSymphonyField.judge(level, settings)`.
    ///   - level: The judged level (its junction positions).
    ///   - wheel: The hue wheel of the chord colours (default `PrismLook.wheel`).
    /// - Complexity: O(junctions): three OKLab conversions and one back per sounded junction. Deterministic.
    public init(judgement: PrismJudgement, level: PrismSymphonyLevel, wheel: HueWheel = PrismLook.wheel) {
        var sounded: [Bool] = []
        var chord: [SIMD3<Double>] = []
        for (index, junction) in level.junctions.enumerated() {
            let sounds: Bool = index < judgement.junctionRoots.count && !judgement.junctionRoots[index].isEmpty
            sounded.append(sounds)
            guard sounds else {
                chord.append(PrismLook.unsoundedGrey)
                continue
            }
            var sum: SIMD3<Double> = .zero
            for voice in 0..<min(junction.at.count, judgement.hues.count) {
                let row: [HueStep] = judgement.hues[voice]
                let k: Int = min(max(junction.at[voice], 0), row.count - 1)
                let colour: SIMD3<Double> = wheel.linear(step: Double(row[k].rawValue))
                sum += PerceptualColor.oklab(fromLinear: colour)
            }
            chord.append(PerceptualColor.linear(fromOklab: sum / 3))
        }
        self.sounded = sounded
        self.chord = chord
    }
}
