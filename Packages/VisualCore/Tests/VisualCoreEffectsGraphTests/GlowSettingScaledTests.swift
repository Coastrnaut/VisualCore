// GlowSettingScaledTests — R03-G10-05 T-R03G1005-002 (research D0): the glow scaled by a variety factor keeps every
// field but the intensity, caps the intensity at `GlowSetting.intensityCap` and returns the setting unchanged for a
// factor that is not finite or not positive, or when the rebuilt setting would be refused.
import Testing
@testable import VisualCoreEffectsGraph

private func base(intensity: Double = 1.0) throws -> GlowSetting {
    try GlowSetting(threshold: 0.55, knee: 0.5, intensity: intensity, radius: 8, quality: 0, softStartAbove: 0.25)
}

@Test func scaledByOneIsEqual() throws {
    let glow: GlowSetting = try base()
    #expect(glow.scaled(by: 1, softStartAbove: 0.25) == glow)
}

@Test func scaledKeepsEveryOtherField() throws {
    let glow: GlowSetting = try base()
    let scaled: GlowSetting = glow.scaled(by: 1.2, softStartAbove: 0.25)
    #expect(abs(scaled.intensity - 1.2) < 1e-12)
    #expect(scaled.threshold == glow.threshold && scaled.knee == glow.knee)
    #expect(scaled.radius == glow.radius && scaled.quality == glow.quality)
    let down: GlowSetting = glow.scaled(by: 0.8, softStartAbove: 0.25)
    #expect(abs(down.intensity - 0.8) < 1e-12)
}

@Test func scaledIsCapped() throws {
    let glow: GlowSetting = try base()
    #expect(glow.scaled(by: 2, softStartAbove: 0.25).intensity == GlowSetting.intensityCap)
}

@Test func badFactorsReturnTheSettingUnchanged() throws {
    let glow: GlowSetting = try base()
    for factor in [0.0, -1.0, Double.nan, Double.infinity, -Double.infinity] {
        #expect(glow.scaled(by: factor, softStartAbove: 0.25) == glow)
    }
}

@Test func refusedRebuildReturnsTheSettingUnchanged() throws {
    let glow: GlowSetting = try base()
    // Soft start 0.275 is not above 0.30, so the rebuild is refused and the setting comes back as it was.
    #expect(glow.scaled(by: 1.2, softStartAbove: 0.30) == glow)
    #expect(glow.scaled(by: 1.2, softStartAbove: .nan) == glow)
}
