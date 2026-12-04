// PrismSceneLayout — feature R03-G03-04 T-R03G0304-007 (agent C) (FR-R03G0304-002, 003, 006; clarification 1;
// research D1; contract specs/r03-g03-04-procedural-geometry-scene-compiler/contracts/scene.md). The deterministic
// layered layout of a Prism Symphony level in world units, a function of the level only.
//
// Lanes y = +1, 0, −1 for voices A, B, C at z = 0, flowing towards +x. With k_v(j) = `junctions[j].at[v]`, gap g
// (0 … J − 1) holds voice v's prisms k (1-based path position) with #{j : k_v(j) < k} = g; because k_v(j) never
// decreases this set of junctions is a prefix, and because the last junction sits at the path ends every prism falls
// in a gap below J. Gap g has width (m_g + 1) · 0.8, m_g the largest per-voice count in it; X_{−1} = 0 and
// X_g = X_{g−1} + width_g. Voice v's m prisms in gap g sit at X_{g−1} + width_g · i ÷ (m + 1), i = 1 … m, in path
// order. The start point is at x = −0.4 and the end point at X_{J−1} + 0.4. Position (v, k) spans from occurrence k
// (the start for k = 0) to occurrence k + 1 (the end for k = L); its midpoint anchors the neighbour links.
import PrismSymphonyCore
import VisualCoreMath

/// The world layout of one level (research D1): lane heights, junction columns, every prism occurrence's centre and
/// every position's lane segment.
///
/// Range: any valid `PrismSymphonyLevel`; columns strictly increase; every centre lies strictly between the start
/// and the end x of its lane. Cost: O(voices · path length · junctions) to build, O(1) per query. Deterministic: IEEE
/// 754 arithmetic in a fixed order, equal on every platform.
public struct PrismSceneLayout: Sendable, Equatable {
    /// The lane heights y of voices A, B and C: +1, 0, −1. Cost: O(1). Deterministic.
    public static let lanes: [Double] = [1, 0, -1]
    /// The spacing unit of the layout: a gap of m_g prisms is (m_g + 1) · 0.8 wide. Cost: O(1). Deterministic.
    public static let pitch: Double = 0.8
    /// How far the start and end points lie outside the first gap and the last column: 0.4 world units.
    static let margin: Double = 0.4

    /// The junction columns X_0 < X_1 < … < X_{J−1}, one per junction in level order.
    public let columns: [Double]
    /// Per voice (A, B, C), the world centre of each prism occurrence in path order (element k − 1 is the centre of
    /// the voice's k-th prism), at (x, lane, 0).
    public let centres: [[Vec3]]
    /// The x of every voice's start point: −0.4.
    public let startX: Double
    /// The x of every voice's end point: X_{J−1} + 0.4.
    public let endX: Double

    /// The layout of `level` (research D1).
    ///
    /// Range: a valid level (3 voices of 1 … 12 prisms, 1 … 6 junctions of non-decreasing positions, the last at the
    /// path ends). Cost: O(voices · path length · junctions). Deterministic.
    public init(level: PrismSymphonyLevel) {
        let voiceCount: Int = level.voices.count
        let junctionCount: Int = level.junctions.count
        // gaps[v][k − 1]: the gap of voice v's k-th prism.
        var gaps: [[Int]] = []
        var counts: [[Int]] = Array(repeating: Array(repeating: 0, count: voiceCount), count: junctionCount)
        for voice in 0..<voiceCount {
            var row: [Int] = []
            for offset in 0..<level.voices[voice].path.count {
                let k: Int = offset + 1
                var gap: Int = 0
                for junction in level.junctions where junction.at[voice] < k { gap += 1 }
                let clamped: Int = min(gap, junctionCount - 1)
                row.append(clamped)
                counts[clamped][voice] += 1
            }
            gaps.append(row)
        }
        var columns: [Double] = []
        var lefts: [Double] = []
        var widths: [Double] = []
        var previous: Double = 0
        for gap in 0..<junctionCount {
            let widest: Int = counts[gap].max() ?? 0
            let width: Double = Double(widest + 1) * PrismSceneLayout.pitch
            lefts.append(previous)
            widths.append(width)
            previous = previous + width
            columns.append(previous)
        }
        var centres: [[Vec3]] = []
        for voice in 0..<voiceCount {
            let lane: Double = voice < PrismSceneLayout.lanes.count ? PrismSceneLayout.lanes[voice] : 0
            var row: [Vec3] = []
            var seen: [Int] = Array(repeating: 0, count: junctionCount)
            for gap in gaps[voice] {
                seen[gap] += 1
                let m: Int = counts[gap][voice]
                let x: Double = lefts[gap] + widths[gap] * Double(seen[gap]) / Double(m + 1)
                row.append(Vec3(x, lane, 0))
            }
            centres.append(row)
        }
        self.columns = columns
        self.centres = centres
        self.startX = -PrismSceneLayout.margin
        self.endX = (columns.last ?? 0) + PrismSceneLayout.margin
    }

    /// The lane segment of `position` (v, k): from occurrence k (the start x for k = 0) to occurrence k + 1 (the end
    /// x for k = L, the voice's path length).
    ///
    /// Range: `position.voice` 0 … 2 and `position.k` 0 … L (a precondition, as every valid level's positions are).
    /// Cost: O(1). Deterministic.
    public func segment(_ position: VoicePosition) -> (x0: Double, x1: Double) {
        let row: [Vec3] = centres[position.voice]
        precondition(position.k >= 0 && position.k <= row.count, "position outside its voice's path")
        let x0: Double = position.k == 0 ? startX : row[position.k - 1].x
        let x1: Double = position.k == row.count ? endX : row[position.k].x
        return (x0, x1)
    }

    /// The midpoint of `position`'s lane segment, at ((x0 + x1) ÷ 2, lane, 0): the anchor of its neighbour links.
    ///
    /// Range and precondition as `segment(_:)`. Cost: O(1). Deterministic.
    public func midpoint(_ position: VoicePosition) -> Vec3 {
        let span: (x0: Double, x1: Double) = segment(position)
        return Vec3((span.x0 + span.x1) / 2, PrismSceneLayout.lanes[position.voice], 0)
    }

    /// The control points of voice `voice`'s spline (research D2): the start point, its prism centres, the end point,
    /// and between each two consecutive points a wave point at their midpoint lifted to z = +0.3 on an even span and
    /// −0.3 on an odd one (span 0 first). The prism centres are the control points of even index 2, 4, … 2L.
    ///
    /// Range: `voice` 0 … 2. Cost: O(path length). Deterministic.
    func controlPoints(voice: Int) -> [Vec3] {
        let lane: Double = PrismSceneLayout.lanes[voice]
        var anchors: [Vec3] = [Vec3(startX, lane, 0)]
        anchors += centres[voice]
        anchors.append(Vec3(endX, lane, 0))
        var points: [Vec3] = [anchors[0]]
        for span in 0..<(anchors.count - 1) {
            let a: Vec3 = anchors[span]
            let b: Vec3 = anchors[span + 1]
            let wave: Double = PrismSymphonySceneCompiler.waveLift
            let lift: Double = span % 2 == 0 ? wave : -wave
            points.append(Vec3((a.x + b.x) / 2, (a.y + b.y) / 2, lift))
            points.append(b)
        }
        return points
    }
}
