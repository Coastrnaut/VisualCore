// SphereFraming+DrawOrder.swift — R03-G17-05 lift (branch A; contracts/translucent.md §Shared API; CLAUDE.md rule 13).
// The far-to-near draw order of translucent parts, by the distance of their centres from the eye. A caller of
// `LitPartDrawing.translucentClasses` (VisualCoreRendering) hands its parts over in this order, because that drawing
// sorts nothing itself. `InstanceOrder.backToFront(depths:)` orders view-space depths and refuses a non-finite one; this
// function orders by distance and never refuses.
import VisualCoreMath

extension SphereFraming {
    /// The indices of `centres` by falling distance from `eye`, equal distances by rising index: the draw order of
    /// translucent parts. A centre with a non-finite coordinate comes first (drawn under the others).
    ///
    /// Squared distances are compared, which gives the same order; a finite centre so far away that its squared
    /// distance overflows comes right after the non-finite ones. With a non-finite `eye` no distance is known and the
    /// finite centres keep their index order.
    ///
    /// - Parameters:
    ///   - centres: The centre of each part, world units; any count, 0 included.
    ///   - eye: The eye position in the same space.
    /// - Returns: A permutation of 0 ..< `centres.count`; empty for no centres.
    /// - Complexity: O(n log n), two arrays of n. Deterministic.
    public static func farToNear(_ centres: [Vec3], eye: Vec3) -> [Int] {
        var keys: [Double] = []
        keys.reserveCapacity(centres.count)
        for centre in centres {
            guard centre.isFinite else {
                keys.append(Double.infinity)
                continue
            }
            let offset: Vec3 = centre - eye
            let squared: Double = offset.dot(offset)
            keys.append(squared.isFinite ? squared : Double.greatestFiniteMagnitude)
        }
        return centres.indices.sorted { (a: Int, b: Int) -> Bool in
            keys[a] != keys[b] ? keys[a] > keys[b] : a < b
        }
    }
}
