// GlowSettingEncodingTests — feature R03-G05-05 T-R03G0505-037 (agent K): `GlowSetting.encodingFields(_:)` gives the
// five lit games' glow fields (threshold, knee, intensity as `%.17g`, radius and quality in decimal) or "none", and
// `GlowSettingError.prefixed(_:)` gives the games' look refusal field "glow." + field with the same value, NaN
// included. Literal expectations use exactly representable values. No clock, no random source.
import Foundation
import Testing
import VisualCoreEffectsGraph

@Suite struct GlowSettingEncodingTests {
    @Test func glowGivesFiveFields() throws {
        let glow: GlowSetting = try GlowSetting(threshold: 0.75, knee: 0.5, intensity: 1.25, radius: 8, quality: 1,
                                                softStartAbove: 0.25)
        #expect(GlowSetting.encodingFields(glow) == ["0.75", "0.5", "1.25", "8", "1"])
    }

    @Test func noGlowIsTheWordNone() {
        #expect(GlowSetting.encodingFields(nil) == ["none"])
        #expect(GlowSetting.noneField == "none")
    }

    /// A tier-1 glow of the games (0.55, 0.5, 0.9, 6, 0): each double is the copies' `%.17g` text.
    @Test func fieldsEqualTheCopiesText() throws {
        let glow: GlowSetting = try GlowSetting(threshold: 0.55, knee: 0.5, intensity: 0.9, radius: 6, quality: 0,
                                                softStartAbove: 0.25)
        var copied: [String] = []
        for value in [glow.threshold, glow.knee, glow.intensity] {
            copied.append(String(format: "%.17g", value))
        }
        copied += [String(glow.radius), String(glow.quality)]
        #expect(GlowSetting.encodingFields(glow) == copied)
    }

    @Test func refusalIsPrefixedWithGlow() {
        let refusal: (field: String, value: Double) = GlowSettingError.range(field: "intensity", value: 1.6).prefixed()
        #expect(refusal.field == "glow.intensity")
        #expect(refusal.value == 1.6)
        #expect(GlowSettingError.lookPrefix == "glow.")
        let custom: (field: String, value: Double) = GlowSettingError.range(field: "knee", value: 2).prefixed("x.")
        #expect(custom.field == "x.knee")
        #expect(custom.value == 2)
        let nan: (field: String, value: Double) = GlowSettingError.range(field: "threshold", value: .nan).prefixed()
        #expect(nan.field == "glow.threshold")
        #expect(nan.value.isNaN)
    }

    /// A real refusal of the shared setting (soft start at the cap) maps to "glow.softStart" with the soft start.
    @Test func softStartRefusalMaps() {
        var mapped: (field: String, value: Double)?
        do throws(GlowSettingError) {
            _ = try GlowSetting(threshold: 0.5, knee: 0.5, intensity: 1, radius: 8, quality: 0, softStartAbove: 0.25)
        } catch {
            mapped = error.prefixed()
        }
        #expect(mapped?.field == "glow.softStart")
        #expect(mapped?.value == 0.25)
    }
}
