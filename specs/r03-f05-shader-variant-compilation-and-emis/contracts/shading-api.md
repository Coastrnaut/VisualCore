# Contract: R03-F05

## GLSL (`vc/surface.glsl`, `highp`)

```glsl
highp float vc_rimEmission(highp vec3 normal, highp vec3 toViewer, highp float power, highp float intensity);
highp vec3  vc_thinFilm(highp float cosTheta, highp float thicknessNm, highp float filmIndex);
highp float vc_ghostFade(highp float age, highp float life, highp float curve);
```

Formulas: rim `intensity · pow(1 − clamp(dot(n̂, v̂), 0, 1), power)` (0 for a zero vector); thin film per channel
`0.5 · (1 − cos(4π · n · d · cosθt / λ))`, λ = (650, 532, 450) nm, `cosθt = sqrt(max(0, 1 − (1 − cos²θ) / n²))`; ghost
`pow(1 − clamp(age / life, 0, 1), curve)`. Inputs are clamped to the ranges of data-model.md.

## Swift (VisualCoreShaderSource)

```swift
public enum SurfaceShadingError: Error, Sendable, Equatable { case power(Double), intensity(Double), cosTheta(Double),
    thickness(Double), filmIndex(Double), age(Double), life(Double), curve(Double) }
public enum SurfaceShading {
    public static let wavelengthsNm: SIMD3<Double>   // (650, 532, 450)
    public static func rimEmission(normal: SIMD3<Double>, toViewer: SIMD3<Double>, power: Double,
                                   intensity: Double) throws(SurfaceShadingError) -> Double
    public static func thinFilm(cosTheta: Double, thicknessNm: Double,
                                filmIndex: Double) throws(SurfaceShadingError) -> SIMD3<Double>
    public static func ghostFade(age: Double, life: Double, curve: Double) throws(SurfaceShadingError) -> Double
}
```
