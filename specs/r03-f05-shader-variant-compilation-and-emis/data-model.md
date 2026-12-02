# Data model: R03-F05

- **Rim input**: normal, toViewer (`SIMD3<Double>`, any length), power 0.5…16, intensity 0…16 → scalar 0…intensity.
- **Thin-film input**: cosTheta 0…1, thicknessNm 100…1,000, filmIndex 1.2…2.0 → linear RGB, each channel 0…1.
- **Ghost input**: age ≥ 0, life > 0, curve 0.5…4 → 0…1.
- **SurfaceShadingError**: `power(Double)`, `intensity(Double)`, `cosTheta(Double)`, `thickness(Double)`,
  `filmIndex(Double)`, `age(Double)`, `life(Double)`, `curve(Double)`.
- **Variant set**: `VC_RIM`, `VC_IRIDESCENCE`, `VC_GHOST` ∈ {"0", "1"}, 8 combinations.
