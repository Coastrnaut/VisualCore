// RadialBackdropFrameTests — feature R03-G06-05 T-R03G0605-033 (convergence round 1). RadialBackdropFrame: under the
// identity view-projection the origin maps to the frame centre and (1, 1, 0) to (width, height); a point with clip
// w ≤ 0 gives the frame centre; the half diagonal of 3 × 4 is 2.5. Pure CPU, no GL object; explicit types.
import Testing
import VisualCoreMath
import VisualCoreRendering

/// The framebuffer centre and half diagonal of the radial backdrop.
@Suite struct RadialBackdropFrameTests {
    @Test func identityMapsOriginToTheFrameCentre() {
        let centre: SIMD2<Float> = RadialBackdropFrame.centre(Vec3(0, 0, 0), viewProjection: Mat4.identity,
                                                              width: 200, height: 100)
        #expect(centre == SIMD2<Float>(100, 50))
    }

    @Test func identityMapsTheUpperCornerToWidthAndHeight() {
        let corner: SIMD2<Float> = RadialBackdropFrame.centre(Vec3(1, 1, 0), viewProjection: Mat4.identity,
                                                              width: 200, height: 100)
        #expect(corner == SIMD2<Float>(200, 100))
    }

    @Test func pointAtOrBehindTheEyeGivesTheFrameCentre() {
        // Columns of a projection whose clip w is −z: (0, 0, 1) gives w = −1 and the origin gives w = 0.
        let projection: Mat4 = Mat4(Vec4(1, 0, 0, 0), Vec4(0, 1, 0, 0), Vec4(0, 0, 1, -1), Vec4(0, 0, 0, 0))
        let points: [Vec3] = [Vec3(0.3, -0.2, 1), Vec3(0, 0, 0)]
        for point in points {
            let centre: SIMD2<Float> = RadialBackdropFrame.centre(point, viewProjection: projection,
                                                                  width: 64, height: 32)
            #expect(centre == SIMD2<Float>(32, 16), "point \(point)")
        }
    }

    @Test func halfDiagonalOfThreeByFour() {
        #expect(RadialBackdropFrame.halfDiagonal(width: 3, height: 4) == 2.5)
    }
}
