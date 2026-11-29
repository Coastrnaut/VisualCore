// StarlightSurveyorsShaderSourceTests — feature 543 (R02-G25-03) T-R02G2503-004, agent B (FR-R02G2503-002, 004,
// 006, 007, 010; clarifications Q1–Q3; research R4, R6–R8; plan.md "Shader limits"). Host checks of the GLSL ES 3.00
// sources of the instrument, sprite and glow programs: the version line and one precision statement, the attribute
// names and locations (the `ShaderMeshRenderer` streams), every declared uniform listed and used in its stage, the time
// input only in the instrument and sprite vertex stages and multiplied by the motion (Reduce Motion), exactly 8, 7 and
// 8 vec4 uniform slots (at most 16) equal to `uniformSlots`, no texture sampler and no `discard`, only `for` loops with
// a constant integer bound, no reserved word used as a name, vertex outputs matching fragment inputs, balanced braces,
// ASCII-only sources, every palette hex of clarification Q2 written as its vec3 constant and matching
// `StarlightSurveyorsPalette` within 1/255 (parsed from the GLSL), every material code (0 … 31) selected by the vertex
// shader of its mesh and decoded by that mesh's fragment shader, the value and broken mark round trip in uv, gold with
// the Blinn highlight from the constant key light (−0.4, −0.6, 0.7), the star volume (1 − (d/R)²)² with four rays and
// the ±15 % twinkle, the 16 lens dashes centred every 22.5°, the ray pulse toward the plate at 70 % and 100 %, the
// constellations' blaze toward #FFF4DC with the crystal fraction, the still backdrop gradient dark at the probes, the
// glow gain capped by the limit, no random or time-of-day source, the source file's own text, and the shader and
// geometry material tables agreeing. Explicit types, plain loops.
import Foundation
import Testing
@testable import StarlightSurveyorsCore

@Suite struct StarlightSurveyorsShaderSourceTests {
    typealias Shaders = StarlightSurveyorsShaders
    typealias Palette = StarlightSurveyorsPalette
    typealias Material = StarlightSurveyorsShaderMaterial

    struct Program {
        let name: String
        let vertex: String
        let fragment: String
        let uniforms: [String]
    }

    static func programs() -> [Program] {
        [Program(name: "instrument", vertex: Shaders.instrumentVertex, fragment: Shaders.instrumentFragment,
                 uniforms: Shaders.instrumentUniforms),
         Program(name: "sprites", vertex: Shaders.spriteVertex, fragment: Shaders.spriteFragment,
                 uniforms: Shaders.spriteUniforms),
         Program(name: "glow", vertex: Shaders.glowVertex, fragment: Shaders.glowFragment,
                 uniforms: Shaders.glowUniforms)]
    }

    static func sources() -> [String] {
        [Shaders.instrumentVertex, Shaders.instrumentFragment, Shaders.spriteVertex, Shaders.spriteFragment,
         Shaders.glowVertex, Shaders.glowFragment]
    }

    /// Trimmed non-empty lines of `source`.
    static func lines(_ source: String) -> [String] {
        var result: [String] = []
        for raw in source.split(separator: "\n", omittingEmptySubsequences: true) {
            let line: String = raw.trimmingCharacters(in: .whitespaces)
            if !line.isEmpty { result.append(line) }
        }
        return result
    }

    /// Whitespace-separated tokens of a declaration line without its trailing semicolon.
    static func tokens(_ line: String) -> [String] {
        var body: String = line
        if body.hasSuffix(";") { body.removeLast() }
        var result: [String] = []
        for token in body.split(whereSeparator: { $0 == " " || $0 == "\t" }) { result.append(String(token)) }
        return result
    }

    /// (type, name) of the declarations in `source` starting with `keyword` and a space.
    static func declarations(_ keyword: String, in source: String) -> [(type: String, name: String)] {
        var result: [(type: String, name: String)] = []
        for line in lines(source) where line.hasPrefix("\(keyword) ") {
            let parts: [String] = tokens(line)
            guard parts.count >= 3 else { continue }
            result.append((type: parts[parts.count - 2], name: parts[parts.count - 1]))
        }
        return result
    }

    /// Names of the declarations in `source` starting with `keyword` and a space.
    static func declared(_ keyword: String, in source: String) -> [String] {
        var names: [String] = []
        for declaration in declarations(keyword, in: source) { names.append(declaration.name) }
        return names
    }

    /// (name, type) of the stage interface declarations starting with `keyword` (`in` or `out`).
    static func interface(_ keyword: String, in source: String) -> [String: String] {
        var result: [String: String] = [:]
        for declaration in declarations(keyword, in: source) { result[declaration.name] = declaration.type }
        return result
    }

    /// "location name type" of the `layout(location = n) in type name;` lines of `source`, in order.
    static func layouts(_ source: String) -> [String] {
        var result: [String] = []
        for line in lines(source) where line.hasPrefix("layout(location = ") {
            let parts: [String] = tokens(line)
            result.append("\(String(parts[2].dropLast())) \(parts[parts.count - 1]) \(parts[parts.count - 2])")
        }
        return result
    }

    /// The value of `const vec3 <name> = vec3(a, b, c);` in `source`, nil when absent or malformed.
    static func vec3Constant(_ name: String, in source: String) -> SIMD3<Double>? {
        let prefix: String = "const vec3 \(name) = vec3("
        for line in lines(source) where line.hasPrefix(prefix) && line.hasSuffix(");") {
            let body: String = String(line.dropFirst(prefix.count).dropLast(2))
            var values: [Double] = []
            for part in body.split(separator: ",") {
                guard let value = Double(part.trimmingCharacters(in: .whitespaces)) else { return nil }
                values.append(value)
            }
            guard values.count == 3 else { return nil }
            return SIMD3<Double>(values[0], values[1], values[2])
        }
        return nil
    }

    /// The value of `const float <name> = x;` in `source`, nil when absent or malformed.
    static func floatConstant(_ name: String, in source: String) -> Double? {
        let prefix: String = "const float \(name) = "
        for line in lines(source) where line.hasPrefix(prefix) && line.hasSuffix(";") {
            return Double(String(line.dropFirst(prefix.count).dropLast()))
        }
        return nil
    }

    /// The identifiers of `text` (letters, digits and underscores, starting with a letter or underscore).
    static func identifiers(_ text: String) -> [String] {
        var result: [String] = []
        var current: String = ""
        for c in text {
            if c.isLetter || c == "_" || (c.isNumber && !current.isEmpty) {
                current.append(c)
            } else {
                if !current.isEmpty { result.append(current) }
                current = ""
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    /// Occurrences of `word` in `text` as a whole identifier.
    static func wordCount(_ word: String, in text: String) -> Int {
        var count: Int = 0
        for identifier in identifiers(text) where identifier == word { count += 1 }
        return count
    }

    /// The colour of a `#RRGGBB` hex string as components 0 … 1, nil when malformed.
    static func hexColour(_ hex: String) -> SIMD3<Double>? {
        guard hex.hasPrefix("#"), hex.count == 7, let value = Int(hex.dropFirst(), radix: 16) else { return nil }
        let r: Double = Double((value >> 16) & 0xFF) / 255
        let g: Double = Double((value >> 8) & 0xFF) / 255
        let b: Double = Double(value & 0xFF) / 255
        return SIMD3<Double>(r, g, b)
    }

    /// The largest component difference of `a` and `b`.
    static func gap(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        max(abs(a.x - b.x), max(abs(a.y - b.y), abs(a.z - b.z)))
    }

    /// Rec. 709 luma of `c`, 0 … 1.
    static func luma(_ c: SIMD3<Double>) -> Double { 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z }

    /// The unit vector of `v`.
    static func unit(_ v: SIMD3<Double>) -> SIMD3<Double> { v / (v * v).sum().squareRoot() }

    /// The rgb of the palette colour named `name` (camel case), black when absent.
    static func rgb(_ name: String) -> SIMD3<Double> {
        for entry in Palette.all where entry.name == name {
            return SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)
        }
        return SIMD3<Double>(0, 0, 0)
    }

    /// The fragment shader that draws `material`: the sprite fragment for a sprite code, else the instrument's.
    static func fragment(of material: Material) -> String {
        material.isSprite ? Shaders.spriteFragment : Shaders.instrumentFragment
    }

    /// The vertex shader that selects `material`'s colour.
    static func vertex(of material: Material) -> String {
        material.isSprite ? Shaders.spriteVertex : Shaders.instrumentVertex
    }

    @Test func everySourceStartsWithTheVersionLineAndStatesAPrecision() {
        #expect(Shaders.versionLine == "#version 300 es")
        for source in Self.sources() {
            let all: [String] = Self.lines(source)
            #expect(all.first == "#version 300 es")
            var precision: Int = 0
            for line in all where line.hasPrefix("precision ") && line.hasSuffix(" float;") { precision += 1 }
            #expect(precision == 1)
        }
    }

    @Test func attributesFollowTheShaderMeshRendererStreams() {
        #expect(Shaders.attributes.count == 3)
        let expected: [String] = ["0 a_position vec3", "1 a_normal vec3", "2 a_uv vec2"]
        for program in Self.programs() {
            #expect(Self.layouts(program.vertex) == expected, "\(program.name)")
            #expect(Self.layouts(program.fragment).isEmpty, "\(program.name)")
        }
        var names: [String] = []
        for attribute in Shaders.attributes { names.append("\(attribute.location) \(attribute.name)") }
        #expect(names == ["0 a_position", "1 a_normal", "2 a_uv"])
    }

    @Test func everyUniformIsDeclaredAndUsedAndTimeIsTimesMotion() {
        for program in Self.programs() {
            let vertexDeclared: [String] = Self.declared("uniform", in: program.vertex)
            let fragmentDeclared: [String] = Self.declared("uniform", in: program.fragment)
            #expect(Set(vertexDeclared).isDisjoint(with: Set(fragmentDeclared)), "\(program.name) declares twice")
            #expect(vertexDeclared + fragmentDeclared == program.uniforms, "\(program.name) declares another set")
            #expect(Shaders.uniformNames[program.name] == program.uniforms)
            let stages: [String] = [program.vertex, program.fragment]
            for stage in stages {
                for name in Self.declared("uniform", in: stage) {
                    #expect(Self.wordCount(name, in: stage) >= 2, "\(program.name): \(name) unused in its stage")
                }
            }
        }
        #expect(Shaders.instrumentUniforms == ["u_mvp", "u_time", "u_motion", "u_won", "u_crystal"])
        #expect(Shaders.spriteUniforms == ["u_mvp", "u_time", "u_motion", "u_detail"])
        #expect(Shaders.glowUniforms == ["u_mvp", "u_glowGain", "u_glowLimit", "u_won", "u_crystal"])
        #expect(Self.declared("uniform", in: Shaders.instrumentFragment).isEmpty)
        #expect(Self.declared("uniform", in: Shaders.spriteFragment).isEmpty)
        // The clock is the wrapped time times the motion in both moving vertex stages, the only time inputs.
        let clock: String = "float clock = mod(max(u_time, 0.0), SS_TIME_WRAP) * motion;"
        let movingVertices: [String] = [Shaders.instrumentVertex, Shaders.spriteVertex]
        for source in movingVertices {
            #expect(Self.wordCount("u_time", in: source) == 2)
            #expect(Self.wordCount("u_motion", in: source) == 2)
            #expect(source.contains("float motion = clamp(u_motion, 0.0, 1.0);"))
            #expect(source.contains(clock))
        }
        let timeless: [String] = [
            Shaders.instrumentFragment, Shaders.spriteFragment, Shaders.glowVertex, Shaders.glowFragment,
        ]
        for source in timeless {
            #expect(Self.wordCount("u_time", in: source) == 0)
            #expect(Self.wordCount("u_motion", in: source) == 0)
        }
        // Every movement reads the motion-scaled clock or the motion itself, so Reduce Motion stills all of them:
        // the stardust drift and the twinkle in the sprite vertex stage, the sparkle in the sprite fragment stage,
        // the ray pulse in the instrument fragment stage.
        #expect(Shaders.spriteVertex.contains("float loop = SS_TAU * (value + clock * SS_DUST_RATE);"))
        #expect(Shaders.spriteVertex.contains("v_twinkle = 1.0 + SS_TWINKLE * wave * star * detail * motion;"))
        #expect(Shaders.spriteFragment.contains("+ clock * SS_SPARKLE_RATE));"))
        let run: String = "float run = fract(local / SS_PULSE_PERIOD - clock * SS_PULSE_RATE);"
        #expect(Shaders.instrumentFragment.contains(run))
        #expect(Shaders.instrumentFragment.contains("SS_PULSE * pulse * motion * keep"))
        // Every moving rate completes whole cycles in the wrap, so the wrap never jumps.
        let rates: [Double] = [Shaders.pulseRate, Shaders.sparkleRate, Shaders.twinkleRate, Shaders.dustRate]
        for rate in rates {
            let cycles: Double = rate * Shaders.timeWrap
            #expect(abs(cycles - cycles.rounded()) < 1e-9, "\(rate)")
            #expect(cycles >= 1, "\(rate)")
        }
    }

    @Test func eightSevenAndEightVec4UniformSlots() {
        #expect(Shaders.maxUniformVec4s == 16)
        var slotsByProgram: [String: Int] = [:]
        for program in Self.programs() {
            var slots: Int = 0
            for declaration in Self.declarations("uniform", in: "\(program.vertex)\n\(program.fragment)") {
                slots += declaration.type == "mat4" ? 4 : 1
                #expect(Shaders.uniformTypes[declaration.name] == declaration.type, "\(declaration.name)")
            }
            #expect(slots <= Shaders.maxUniformVec4s, "\(program.name) uses \(slots) vec4 slots")
            slotsByProgram[program.name] = slots
        }
        #expect(slotsByProgram == ["instrument": 8, "sprites": 7, "glow": 8])
        #expect(Shaders.uniformSlots == slotsByProgram)
    }

    @Test func noSamplerNoDiscardAndEveryLoopHasAConstantBound() {
        var loops: Int = 0
        for source in Self.sources() {
            #expect(!source.contains("sampler"))
            #expect(!source.contains("texture"))
            #expect(Self.wordCount("while", in: source) == 0)
            #expect(Self.wordCount("do", in: source) == 0)
            #expect(Self.wordCount("discard", in: source) == 0)
            #expect(Self.wordCount("break", in: source) == 0)
            for line in Self.lines(source) where Self.wordCount("for", in: line) > 0 {
                loops += 1
                // `for (int v = 0; v < N; v++) {` with N an integer literal of at most 64
                let parts: [String] = Self.tokens(line)
                #expect(parts.count == 10, "\(line)")
                guard parts.count == 10 else { continue }
                let variable: String = parts[2]
                #expect(parts[0] == "for" && parts[1] == "(int" && parts[3] == "=" && parts[4] == "0;", "\(line)")
                #expect(parts[5] == variable && parts[6] == "<", "\(line)")
                let bound: Int? = Int(parts[7].hasSuffix(";") ? String(parts[7].dropLast()) : "")
                #expect(bound != nil && (bound ?? 0) >= 1 && (bound ?? 0) <= 64, "\(line)")
                #expect(parts[8] == "\(variable)++)" && parts[9] == "{", "\(line)")
                #expect(Self.wordCount(variable, in: source) >= 4, "\(line)")
            }
            // GLSL ES 3.00 reserved words never used as names.
            let reserved: [String] = [
                "flat", "smooth", "centroid", "sample", "input", "output", "filter", "fixed", "half", "patch",
                "active", "common", "partition", "long", "short", "double", "unsigned", "superp", "inline", "static",
                "public", "external", "interface", "class", "union", "enum", "typedef", "template", "this", "goto",
                "resource", "cast", "namespace", "using", "sizeof", "noperspective", "volatile", "precise",
            ]
            for word in reserved { #expect(Self.wordCount(word, in: source) == 0, "\(word)") }
        }
        // The designated star's two ray axes, the ghost marker's six dots and the sparkle's two arm pairs.
        #expect(loops == 3)
        let fragment: String = Shaders.spriteFragment
        #expect(fragment.contains("for (int i = 0; i < 2; i++) {"))
        #expect(fragment.contains("for (int k = 0; k < 6; k++) {"))
        #expect(fragment.contains("for (int j = 0; j < 2; j++) {"))
        #expect(Shaders.ghostDots == 6)
        #expect(Self.floatConstant("SS_GHOST_DOTS", in: fragment) == 6)
    }

    @Test func bracesBalancedAsciiAndInterfacesMatch() {
        for source in Self.sources() {
            var braces: Int = 0
            var parens: Int = 0
            var negative: Bool = false
            for c in source {
                if c == "{" { braces += 1 }
                if c == "}" { braces -= 1 }
                if c == "(" { parens += 1 }
                if c == ")" { parens -= 1 }
                if braces < 0 || parens < 0 { negative = true }
            }
            #expect(braces == 0 && parens == 0 && !negative)
            var ascii: Bool = true
            for scalar in source.unicodeScalars where !scalar.isASCII { ascii = false }
            #expect(ascii)
            // Every statement line ends with `;`, `{` or `}`.
            for line in Self.lines(source) where !line.hasPrefix("#") {
                let ending: Bool = line.hasSuffix(";") || line.hasSuffix("{") || line.hasSuffix("}")
                #expect(ending, "\(line)")
            }
        }
        for program in Self.programs() {
            let outputs: [String: String] = Self.interface("out", in: program.vertex)
            let inputs: [String: String] = Self.interface("in", in: program.fragment)
            #expect(outputs == inputs, "\(program.name)")
            for (name, _) in inputs {
                #expect(Self.wordCount(name, in: program.fragment) >= 2, "\(program.name): \(name) unused")
            }
            let fragmentOutputs: [String: String] = Self.interface("out", in: program.fragment)
            #expect(fragmentOutputs == ["color": "vec4"])
        }
    }

    @Test func everyPaletteHexIsItsVec3ConstantMatchingTheCPUPalette() throws {
        #expect(Palette.all.count == 26)
        #expect(Shaders.paletteConstants.count == Palette.all.count)
        let names: [String] = [
            "inkLow", "inkHigh", "stardust", "gold", "goldDeep", "goldHighlight", "plate", "plateRim", "lensRing",
            "lensHeld", "pearl", "pearlRay", "brightStar", "brightHalo", "plainStar", "constellation", "ghost",
            "gaugePlate", "tick", "pip", "zoomLit", "zoomUnlit", "actionsLit", "actionsUnlit", "broken", "glow",
        ]
        let hexes: [String] = [
            "#0B1022", "#03050C", "#9AA6D6", "#D4A443", "#7A5A1E", "#FFE3A1", "#10162B", "#2A3150", "#8FA8D0",
            "#D8F4FF", "#E9E4F7", "#F4EEFC", "#FFE7A8", "#FFC86B", "#6F7896", "#B9B2E0", "#5B6488", "#121829",
            "#E0E6EE", "#D4A443", "#FFE3A1", "#2A3048", "#E8C26A", "#2A2E38", "#C34CFF", "#FFF4DC",
        ]
        let tolerance: Double = 1.0 / 255.0
        let vertices: [String] = [Shaders.instrumentVertex, Shaders.spriteVertex]
        for (index, entry) in Palette.all.enumerated() {
            // Clarification Q2's palette, in order, by name and hex.
            #expect(entry.name == names[index], "\(entry.name)")
            #expect(entry.hex == hexes[index], "\(entry.name)")
            let name: String = Shaders.constantName(entry.name)
            #expect(Shaders.paletteConstants[index].name == name)
            let hex: SIMD3<Double> = try #require(Self.hexColour(entry.hex), "\(entry.hex)")
            let cpu: SIMD3<Double> = SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)
            #expect(Self.gap(hex, cpu) <= 1e-9, "\(entry.name): CPU colour differs from \(entry.hex)")
            // Parsed from the GLSL text: the constant both vertex shaders write is the CPU colour.
            for vertex in vertices {
                let written: SIMD3<Double> = try #require(Self.vec3Constant(name, in: vertex), "\(name)")
                #expect(Self.gap(written, hex) <= tolerance, "\(name)")
                #expect(Self.gap(written, cpu) <= 1e-6, "\(name)")
            }
            #expect(Self.gap(Shaders.paletteConstants[index].colour, cpu) <= 1e-12, "\(name)")
            // Every other source that declares the constant writes the same value.
            for source in Self.sources() {
                if let other = Self.vec3Constant(name, in: source) { #expect(Self.gap(other, cpu) <= 1e-6) }
            }
        }
        #expect(Shaders.constantName("goldHighlight") == "SS_GOLD_HIGHLIGHT")
        #expect(Shaders.constantName("actionsUnlit") == "SS_ACTIONS_UNLIT")
        // The broken colour is apart from gold, pearl and the lens blue (CHK020).
        let broken: SIMD3<Double> = try #require(Self.vec3Constant("SS_BROKEN", in: Shaders.instrumentVertex))
        let others: [String] = ["gold", "pearl", "lensRing", "lensHeld", "brightHalo"]
        for other in others { #expect(Self.gap(broken, Self.rgb(other)) > 0.2, "\(other)") }
        for vertex in vertices { #expect(vertex.contains("base = mix(base, SS_BROKEN, broken);")) }
        // Every palette constant a source uses is declared in that source.
        for source in Self.sources() {
            for entry in Shaders.paletteConstants where Self.wordCount(entry.name, in: source) > 0 {
                #expect(Self.vec3Constant(entry.name, in: source) != nil, "\(entry.name) used undeclared")
            }
        }
    }

    @Test func everyMaterialCodeIsSelectedAndDecoded() {
        #expect(Material.allCases.count == 32)
        #expect(Shaders.maxMaterial == 31)
        let expected: [String] = [
            "backdrop", "stardust", "anchor", "ring", "tooth", "tick", "pivot", "bezel", "plate", "plateRim",
            "lensRing", "lensHeld", "constellation", "constellationWon", "ghost", "plainStar", "brightStar",
            "brightHalo", "glareCross", "rayTube", "designatedStar", "edgeMarker", "trayMarker", "gapLine",
            "gaugePlate", "zoomLit", "zoomUnlit", "pipFilled", "pipHollow", "actionsLit", "actionsUnlit", "sparkle",
        ]
        for (index, material) in Material.allCases.enumerated() {
            #expect(material.rawValue == index)
            #expect("\(material)" == expected[index])
            #expect(material.code == Float(index))
            let literal: String = "isCode(m, \(index).0)"
            #expect(Self.fragment(of: material).contains(literal), "its fragment does not decode \(material)")
            if material != .backdrop {
                let selection: String = "base = mix(base, \(material.paletteConstant), isCode(m, \(index).000000));"
                #expect(Self.vertex(of: material).contains(selection), "its vertex does not select \(material)")
                let other: String = material.isSprite ? Shaders.instrumentVertex : Shaders.spriteVertex
                #expect(!other.contains(selection), "\(material) selected by the other mesh")
            }
            var known: Bool = false
            for entry in Palette.all where entry.name == material.paletteName { known = true }
            #expect(known, "\(material) selects an unknown colour")
        }
        var valued: [String] = []
        for material in Material.allCases where material.isValued { valued.append("\(material)") }
        #expect(valued == ["stardust", "ring", "tooth", "tick", "pivot", "ghost", "plainStar", "brightStar",
                           "rayTube", "designatedStar", "sparkle"])
        var sprites: [String] = []
        for material in Material.allCases where material.isSprite { sprites.append("\(material)") }
        #expect(sprites == ["stardust", "anchor", "ghost", "plainStar", "brightStar", "brightHalo", "glareCross",
                            "designatedStar", "edgeMarker", "trayMarker", "sparkle"])
        #expect(Self.floatConstant("SS_MAX_MATERIAL", in: Shaders.instrumentVertex) == 31)
        #expect(Self.floatConstant("SS_MAX_MATERIAL", in: Shaders.spriteVertex) == 31)
        // The hue each element kind is checked by in the frame checks (clarification Q2).
        #expect(Material.ring.paletteName == "gold" && Material.bezel.paletteName == "gold")
        #expect(Material.lensRing.paletteName == "lensRing" && Material.lensHeld.paletteName == "lensHeld")
        #expect(Material.rayTube.paletteName == "pearlRay" && Material.designatedStar.paletteName == "pearl")
        #expect(Material.ghost.paletteName == "ghost" && Material.gapLine.paletteName == "broken")
    }

    @Test func theValueAndTheBrokenMarkTravelInUV() {
        #expect(Shaders.valueScale == 0.25)
        #expect(Shaders.brokenOffset == 0.5)
        let values: [Double] = [0, 0.1, 0.25, 0.5, 0.6, 0.75, 1]
        for material in Material.allCases {
            for broken in [false, true] {
                for value in values {
                    let x: Double = Shaders.encode(material, value: value, broken: broken)
                    let decoded: (material: Material, value: Double, broken: Bool) = Shaders.decode(Double(Float(x)))
                    #expect(decoded.material == material, "\(material) \(value) \(broken)")
                    #expect(decoded.broken == broken, "\(material) \(value) \(broken)")
                    let want: Double = material.isValued ? value : 0
                    #expect(abs(decoded.value - want) < 1e-4, "\(material) \(value) \(broken)")
                }
            }
        }
        // A fixed gimbal is the ring, tooth, tick and pivot codes with value 0.6 (data-model.md).
        #expect(abs(Shaders.encode(.ring, value: 0.6) - 3.15) < 1e-12)
        #expect(Shaders.encode(.ring, value: 2) == 3.25)
        #expect(Shaders.encode(.ring, value: Double.nan) == 3)
        #expect(Shaders.encode(.plate, value: 1, broken: true) == 8.5)
        #expect(Shaders.instrumentFragment.contains("float dim = step(0.001, value) * gimbal;"))
        #expect(Shaders.instrumentFragment.contains("float brightness = mix(1.0, value, dim);"))
        #expect(Shaders.decode(Double.nan).material == .backdrop)
        #expect(Shaders.decode(-3).material == .backdrop)
        #expect(Shaders.decode(99).material == .sparkle)
        // A ghost marker's checkpoint number travels as n / 6 and comes back as 1 … 6 dots.
        for number in 1...6 {
            let value: Double = Shaders.ghostValue(number: number)
            let x: Double = Shaders.encode(.ghost, value: value)
            #expect(Shaders.ghostDotCount(value: Shaders.decode(Double(Float(x))).value) == number)
        }
        #expect(Shaders.ghostValue(number: 0) == Shaders.ghostValue(number: 1))
        #expect(Shaders.ghostValue(number: 9) == 1)
        #expect(Shaders.ghostDotCount(value: Double.nan) == 1)
        let dots: String = "float count = clamp(floor(value * SS_GHOST_DOTS + 0.5), 1.0, SS_GHOST_DOTS);"
        #expect(Shaders.spriteFragment.contains(dots))
    }

    @Test func goldWithABlinnHighlightFromTheConstantKeyLight() throws {
        let fragment: String = Shaders.instrumentFragment
        // The key light is the constant (−0.4, −0.6, 0.7), normalised (plan.md "Shader limits").
        let light: SIMD3<Double> = Self.unit(SIMD3<Double>(-0.4, -0.6, 0.7))
        #expect(Self.gap(Shaders.lightDirection, light) < 1e-12)
        let written: SIMD3<Double> = try #require(Self.vec3Constant("SS_LIGHT", in: fragment))
        #expect(Self.gap(written, light) < 1e-6)
        let eye: SIMD3<Double> = try #require(Self.vec3Constant("SS_EYE", in: fragment))
        #expect(Self.gap(eye, SIMD3<Double>(0, -5.6, 0.9)) < 1e-9)
        #expect(Self.gap(Shaders.eye, StarlightSurveyorsSceneGeometry.eye) < 1e-12)
        #expect(fragment.contains("vec3 goldRgb = mix(v_base, SS_GOLD_DEEP, (1.0 - facing) * keep);"))
        #expect(fragment.contains("pow(max(dot(n, hv), 0.0), SS_HIGHLIGHT_POWER)"))
        #expect(fragment.contains("goldRgb = mix(goldRgb, SS_GOLD_HIGHLIGHT, clamp(highlight, 0.0, 1.0) * keep);"))
        // Facing the light is brighter than facing away; facing away is gold deep; a fixed gimbal is at 60 %.
        let position: SIMD3<Double> = SIMD3<Double>(0, 0, 1)
        let toward: SIMD3<Double> = Shaders.goldColour(normal: light, position: position)
        let away: SIMD3<Double> = Shaders.goldColour(normal: -light, position: position)
        #expect(Self.luma(toward) - Self.luma(away) >= 0.15)
        #expect(Self.gap(away, Self.rgb("goldDeep")) < 1e-12)
        let half: SIMD3<Double> = Self.unit(light + Self.unit(Shaders.eye - position))
        let glint: SIMD3<Double> = Shaders.goldColour(normal: half, position: position)
        #expect(Self.luma(glint) > Self.luma(Self.rgb("gold")), "the highlight lifts gold toward gold highlight")
        let fixed: SIMD3<Double> = Shaders.goldColour(normal: light, position: position, brightness: 0.6)
        #expect(Self.gap(fixed, toward * 0.6) < 1e-12)
        // Gold keeps its hue (red above blue by 0.08) at every facing.
        let normals: [SIMD3<Double>] = [light, -light, half, SIMD3<Double>(0, -1, 0), SIMD3<Double>(0, 0, 1)]
        for normal in normals {
            let c: SIMD3<Double> = Shaders.goldColour(normal: normal, position: position)
            #expect(c.x - c.z >= 0.08, "gold hue lost at \(normal)")
        }
    }

    @Test func starVolumesRaysAndTwinkle() throws {
        // (1 − (d/R)²)²: 1 at the centre, 0 at the radius, 0.5625 halfway.
        #expect(Shaders.starVolume(distance: 0, radius: 0.035) == 1)
        #expect(Shaders.starVolume(distance: 0.035, radius: 0.035) == 0)
        #expect(abs(Shaders.starVolume(distance: 0.0175, radius: 0.035) - 0.5625) < 1e-12)
        #expect(Shaders.starVolume(distance: 1, radius: 0.035) == 0)
        #expect(Shaders.starVolume(distance: Double.nan, radius: 1) == 0)
        #expect(Shaders.starVolume(distance: 0, radius: 0) == 0)
        let fragment: String = Shaders.spriteFragment
        #expect(fragment.contains("float volume = clamp(1.0 - r * r, 0.0, 1.0);"))
        #expect(fragment.contains("volume = volume * volume;"))
        // Four rays along the plate's axes (two axes, both directions), flat shapes at level-2 (`u_detail` 0).
        #expect(fragment.contains("vec2 q = mix(p, p.yx, float(i));"))
        #expect(fragment.contains("float starCover = max(core, rays) * mix(1.0, max(volume, rayLight), detail);"))
        #expect(fragment.contains("float roundCover = cover(1.0 - r) * mix(1.0, volume, detail);"))
        // Twinkle ±15 % from a fixed hash, only for the three star kinds.
        #expect(Shaders.twinkle == 0.15)
        let twinkle: Double = try #require(Self.floatConstant("SS_TWINKLE", in: Shaders.spriteVertex))
        #expect(abs(twinkle - 0.15) < 1e-9)
        #expect(Shaders.spriteVertex.contains("float star = isCode(m, 15.0) + isCode(m, 16.0) + isCode(m, 20.0);"))
        #expect(Shaders.spriteVertex.contains("hash(vec2(value * 97.0, 5.0))"))
        #expect(fragment.contains("float starKind = isPlain + isBright + isDesignated;"))
        // The bright halo is 0.05 … 0.058 of the sprite, dashed like a lens ring.
        #expect(abs(Shaders.haloInner - 0.05 / 0.058) < 1e-12)
        #expect(fragment.contains("float haloCover = band * mix(dash, 1.0, broken);"))
        // The shapes are distinct (the non-colour twins): a glare cross is diagonal, a chevron turns by its value.
        #expect(fragment.contains("vec2 d = vec2(p.x + p.y, p.y - p.x) * 0.7071068;"))
        #expect(fragment.contains("float heading = SS_TAU * value;"))
    }

    @Test func lensRingsHaveSixteenDashesCentredOnTheCompassPoints() throws {
        #expect(Shaders.lensDashes == 16)
        let written: Double = try #require(Self.floatConstant("SS_LENS_DASHES", in: Shaders.instrumentFragment))
        #expect(written == 16)
        // Every dash centre (every 22.5°), so the four compass points, is lit; every midpoint between is dark.
        var lit: Int = 0
        for k in 0..<16 {
            let centre: Double = Double(k) / 16
            #expect(Shaders.lensDashLit(turn: centre), "\(k)")
            #expect(!Shaders.lensDashLit(turn: centre + 0.5 / 16), "\(k)")
            lit += 1
        }
        #expect(lit == 16)
        let compass: [Double] = [0, 0.25, 0.5, 0.75]
        for turn in compass { #expect(Shaders.lensDashLit(turn: turn)) }
        #expect(Shaders.lensDashLit(turn: Double.nan))
        let fragment: String = Shaders.instrumentFragment
        #expect(fragment.contains("float turn = fract(local * SS_LENS_DASHES + 0.5) - 0.5;"))
        // Held lenses (and a broken ring) are solid.
        #expect(fragment.contains("float lensCover = lineCover * mix(dash, 1.0, max(heldLens, broken));"))
    }

    @Test func rayTubesPulseTowardThePlateAtSeventyAndFullAfterAWin() {
        #expect(Shaders.rayLevel(won: false) == 0.7)
        #expect(Shaders.rayLevel(won: true) == 1)
        let fragment: String = Shaders.instrumentFragment
        #expect(fragment.contains("float tubeLevel = mix(mix(SS_RAY_PLAYING, 1.0, value), 1.0, broken);"))
        // The pulse's peak lies at local = P · (0.5 + clock · rate + k): it moves along the tube from the anchor
        // (local 0) toward the plate as the clock runs.
        #expect(Shaders.pulseRate > 0 && Shaders.pulsePeriod > 0)
        let speed: Double = Shaders.pulsePeriod * Shaders.pulseRate
        #expect(speed > 0 && speed < 0.2, "a slow pulse")
        #expect(fragment.contains("float pulse = 1.0 - smoothstep(0.0, SS_PULSE_WIDTH, abs(run - 0.5));"))
        // The ray stays pearl: the pulse mixes toward glow by at most the pulse strength.
        let pearl: SIMD3<Double> = Self.rgb("pearlRay") * Shaders.rayPlaying
        let glow: SIMD3<Double> = Self.rgb("glow")
        let peak: SIMD3<Double> = pearl + (glow - pearl) * Shaders.pulseStrength
        #expect(Self.luma(peak) > Self.luma(pearl))
        #expect(Shaders.pulseStrength <= 0.5)
    }

    @Test func constellationsBlazeTowardGlowWithTheCrystalFraction() {
        let fragment: String = Shaders.instrumentFragment
        #expect(Shaders.constellationDim == 0.35)
        #expect(fragment.contains("vec3 faintRgb = v_base * mix(SS_CONSTELLATION_DIM, 1.0, broken);"))
        let blaze: String = "vec3 crystalRgb = mix(v_base * facet, SS_GLOW, SS_BLAZE * won * crystal * keep);"
        #expect(fragment.contains(blaze))
        #expect(fragment.contains("vec3 heldRgb = mix(v_base, SS_GLOW, SS_BLAZE * won * crystal * keep);"))
        #expect(fragment.contains("float facet = mix(1.0, SS_FACET_SHADE, step(0.0, p.x));"))
        #expect(Shaders.blazeMax <= 0.5)
        let constellation: SIMD3<Double> = Self.rgb("constellation")
        // f = 0 leaves the colour; f = 1 at full won light reaches the blaze; the lowered limit caps it.
        #expect(Self.gap(Shaders.blazed(constellation, won: 1, crystal: 0), constellation) == 0)
        let full: SIMD3<Double> = Shaders.blazed(constellation, won: 1, crystal: 1)
        let expected: SIMD3<Double> = constellation + (Self.rgb("glow") - constellation) * Shaders.blazeMax
        #expect(Self.gap(full, expected) < 1e-12)
        #expect(Self.luma(full) > Self.luma(constellation))
        let capped: SIMD3<Double> = Shaders.blazed(constellation, won: Shaders.wonLight(won: true, limit: 0.25),
                                                   crystal: 1)
        #expect(Self.luma(capped) < Self.luma(full))
        #expect(Self.gap(Shaders.blazed(constellation, won: Double.nan, crystal: 1), constellation) == 0)
        // A held lens keeps its blue (blue above red) at the full blaze.
        let held: SIMD3<Double> = Shaders.blazed(Self.rgb("lensHeld"), won: 1, crystal: 1)
        #expect(held.z >= held.x, "lens held hue \(held)")
        // Reduce Flashing's limit caps the won light the instrument and glow programs receive.
        #expect(Shaders.wonLight(won: true, limit: 1) == 1)
        #expect(Shaders.wonLight(won: true, limit: 0.25) == 0.25)
        #expect(Shaders.wonLight(won: true, limit: 9) == 1)
        #expect(Shaders.wonLight(won: false, limit: 1) == 0)
        #expect(Shaders.wonLight(won: true, limit: Double.nan) == 0)
    }

    @Test func backdropIsAStillGradientDarkAtTheProbes() {
        let low: SIMD3<Double> = Self.rgb("inkLow")
        let high: SIMD3<Double> = Self.rgb("inkHigh")
        #expect(Self.gap(Shaders.backdropColour(height: 0), low) < 1e-12)
        #expect(Self.gap(Shaders.backdropColour(height: 1), high) < 1e-12)
        #expect(Self.gap(Shaders.backdropColour(height: Double.nan), low) == 0)
        for step in 0...10 {
            let h: Double = Double(step) / 10
            #expect(Self.luma(Shaders.backdropColour(height: h)) < 40.0 / 255.0, "\(h)")
        }
        let line: String = "vec3 backdrop = mix(SS_INK_LOW, SS_INK_HIGH, clamp(local, 0.0, 1.0));"
        #expect(Shaders.instrumentFragment.contains(line))
    }

    @Test func glowGainIsCappedByTheLimit() {
        #expect(Shaders.glowGain(gain: 1, limit: 1.5) == 1)
        #expect(Shaders.glowGain(gain: 1.5, limit: 0.5) == 0.5)
        #expect(Shaders.glowGain(gain: 9, limit: 9) == Shaders.maxGlowGain)
        #expect(Shaders.glowGain(gain: Double.nan, limit: 1) == 0)
        #expect(Shaders.glowGain(gain: 1, limit: Double.infinity) == 0)
        #expect(Shaders.glowGain(gain: -1, limit: 1) == 0)
        let gain: String = "float gain = min(clamp(u_glowGain, 0.0, SS_MAX_GAIN), "
            + "clamp(u_glowLimit, 0.0, SS_MAX_GAIN));"
        #expect(Shaders.glowFragment.contains(gain))
        #expect(Shaders.glowFragment.contains("float rise = clamp(u_won, 0.0, 1.0) * clamp(u_crystal, 0.0, 1.0);"))
        // No flash: the glow program has no time input.
        #expect(Self.wordCount("v_clock", in: Shaders.glowFragment) == 0)
        #expect(Self.wordCount("u_time", in: Shaders.glowVertex + Shaders.glowFragment) == 0)
    }

    @Test func noRandomOrTimeOfDaySource() {
        let denied: [String] = ["rand(", "random", "noise(", "date", "Date", "timeOfDay", "gl_FragCoord", "iTime"]
        for source in Self.sources() {
            for word in denied { #expect(!source.contains(word), "\(word)") }
        }
        let hash: String = "return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);"
        #expect(Shaders.spriteVertex.contains(hash))
        #expect(Shaders.spriteFragment.contains(hash))
        #expect(Self.wordCount("hash", in: Shaders.spriteFragment) >= 2)
    }

    @Test func sourceFileTextStaysWithinTheRules() throws {
        let tests: URL = URL(fileURLWithPath: #filePath)
        let core: URL = tests.deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core").appendingPathComponent("Presentation")
            .appendingPathComponent("StarlightSurveyorsShaders.swift")
        let text: String = try String(contentsOf: core, encoding: .utf8)
        let metal: String = "import " + "Metal" + "Kit"
        #expect(!text.contains(metal))
        let denied: [String] = ["Project" + "M", "project" + "m", "Preset" + "Library", "Milk" + "Drop"]
        for word in denied { #expect(!text.contains(word), "\(word)") }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            #expect(line.count <= 120, "\(line)")
        }
        #expect(text.contains("T-R02G2503-004"))
    }

    /// The shaders' material table and the geometry's (`StarlightSurveyorsMaterial`, feature 543 agent A) agree: the
    /// same cases with the same raw values, names and valued flags, so the stream the geometry writes is the one the
    /// shaders decode.
    @Test func theShaderAndGeometryMaterialTablesAgree() {
        #expect(StarlightSurveyorsShaderMaterial.allCases.count == StarlightSurveyorsMaterial.allCases.count)
        for material in StarlightSurveyorsMaterial.allCases {
            let shader: StarlightSurveyorsShaderMaterial? = StarlightSurveyorsShaderMaterial(
                rawValue: material.rawValue)
            #expect(shader != nil, "code \(material.rawValue)")
            if let shader {
                #expect("\(shader)" == "\(material)", "name of code \(material.rawValue)")
                #expect(shader.isValued == material.isValued, "valued flag of code \(material.rawValue)")
            }
        }
    }
}
