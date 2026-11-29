// CrystalQuarryShaderSourceTests — feature 533 (R02-G24-03) T-R02G2403-004 (FR-R02G2403-001, 002, 007, 010;
// clarifications Q1–Q3; research R6–R8, R15; plan.md "Shader limits"). Host checks of the GLSL ES 3.00 sources: the
// version line and one precision statement, the attribute names and locations (the `ShaderMeshRenderer` streams),
// every declared uniform listed and used in its stage, the time input only in the board vertex stage and multiplied by
// the motion (Reduce Motion), at most 16 vec4 uniform slots per program (board 7, glow 7) equal to `uniformSlots`, no
// texture sampler and no `discard`, only `for` loops with a constant integer bound (no `while`, no `do`), no reserved
// word used as a name, vertex outputs matching fragment inputs, balanced braces, ASCII-only sources, every palette hex
// of clarification Q2 written as its vec3 constant and matching `CrystalQuarryPalette` within 1/255 (parsed from the
// GLSL), the broken colour #C34CFF, every material code (0 … 29) selected by the vertex shader and decoded by the
// fragment shader, the value and broken mark round trip in uv, the slate's chunk hash, strata every 0.08·s and the
// obsidian sheen from the constant key light (−0.4, −0.6, 0.7), the bedrock hatching every 0.12·s, the fracture zigzag
// (amplitude 0.06·s, period 0.25·s, zero at the ends and midpoint) cut from straight quads, the seams dimmed to 35 %
// and dotted while buried, the gem shapes and the blaze toward #FFF1E0 by at most 0.5 keeping every gem's hue, the
// still backdrop gradient dark at the probes, the glow gain capped by the limit, no random or time-of-day source, the
// source file's own text (no MetalKit import, lines of at most 120 characters), the shader and geometry material
// tables agreeing, and, when `glslangValidator` is installed, a real front-end compile (skipped otherwise). Explicit
// types, plain loops.
import Foundation
import Testing
@testable import CrystalQuarryCore

@Suite struct CrystalQuarryShaderSourceTests {
    typealias Shaders = CrystalQuarryShaders
    typealias Palette = CrystalQuarryPalette
    typealias Material = CrystalQuarryShaderMaterial

    struct Program {
        let name: String
        let vertex: String
        let fragment: String
        let uniforms: [String]
    }

    static func programs() -> [Program] {
        [Program(name: "board", vertex: Shaders.boardVertex, fragment: Shaders.boardFragment,
                 uniforms: Shaders.boardUniforms),
         Program(name: "glow", vertex: Shaders.glowVertex, fragment: Shaders.glowFragment,
                 uniforms: Shaders.glowUniforms)]
    }

    static func sources() -> [String] {
        [Shaders.boardVertex, Shaders.boardFragment, Shaders.glowVertex, Shaders.glowFragment]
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

    /// The dot product of `a` and `b`.
    static func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { (a * b).sum() }

    /// The rgb of the palette colour named `name` (camel case), black when absent.
    static func rgb(_ name: String) -> SIMD3<Double> {
        for entry in CrystalQuarryPalette.all where entry.name == name {
            return SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)
        }
        return SIMD3<Double>(0, 0, 0)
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
        #expect(Self.layouts(Shaders.boardVertex) == expected)
        #expect(Self.layouts(Shaders.glowVertex) == expected)
        #expect(Self.layouts(Shaders.boardFragment).isEmpty)
        #expect(Self.layouts(Shaders.glowFragment).isEmpty)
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
        #expect(Shaders.boardUniforms == ["u_mvp", "u_time", "u_motion", "u_won"])
        #expect(Shaders.glowUniforms == ["u_mvp", "u_glowGain", "u_glowLimit", "u_won"])
        #expect(Self.declared("uniform", in: Shaders.boardFragment).isEmpty)
        #expect(Self.wordCount("u_time", in: Shaders.boardVertex) == 2)
        #expect(Self.wordCount("u_motion", in: Shaders.boardVertex) == 2)
        let clock: String = "float clock = mod(max(u_time, 0.0), CQ_TIME_WRAP) * clamp(u_motion, 0.0, 1.0);"
        #expect(Shaders.boardVertex.contains(clock))
        let timeless: [String] = [Shaders.boardFragment, Shaders.glowVertex, Shaders.glowFragment]
        for source in timeless {
            #expect(Self.wordCount("u_time", in: source) == 0)
            #expect(Self.wordCount("u_motion", in: source) == 0)
        }
        // Every movement reads the motion-scaled clock: the dust drift in the vertex stage, the dashes and the
        // sparkle twinkle in the fragment stage (Reduce Motion stills all of them).
        #expect(Shaders.boardVertex.contains("float loop = CQ_TAU * (value + clock * CQ_DUST_RATE);"))
        let moving: [String] = [
            "float run = fract(local / CQ_DASH_PERIOD - clock * CQ_DASH_RATE);",
            "+ clock * CQ_SPARKLE_RATE));",
        ]
        for line in moving { #expect(Shaders.boardFragment.contains(line), "\(line)") }
        #expect(Shaders.boardFragment.contains("float clock = max(v_clock, 0.0);"))
        // Every moving rate completes whole cycles in the wrap, so the wrap never jumps.
        let rates: [Double] = [Shaders.dashRate, Shaders.sparkleRate, Shaders.dustRate]
        for rate in rates {
            let cycles: Double = rate * Shaders.timeWrap
            #expect(abs(cycles - cycles.rounded()) < 1e-9, "\(rate)")
            #expect(cycles >= 1, "\(rate)")
        }
    }

    @Test func atMostSixteenVec4UniformSlotsPerProgram() {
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
        #expect(slotsByProgram == ["board": 7, "glow": 7])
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
        // The two strata layers of the slate and the two arm pairs of a sparkle.
        #expect(loops == 2)
        #expect(Shaders.boardFragment.contains("for (int i = 0; i < 2; i++) {"))
        #expect(Shaders.boardFragment.contains("for (int k = 0; k < 2; k++) {"))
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
            let fragmentOutputs: [String: String] = Self.interface("out", in: program.fragment)
            #expect(fragmentOutputs == ["color": "vec4"])
        }
    }

    @Test func everyPaletteHexIsItsVec3ConstantMatchingTheCPUPalette() throws {
        #expect(Palette.all.count == 27)
        #expect(Shaders.paletteConstants.count == Palette.all.count)
        let names: [String] = [
            "quarryLow", "quarryHigh", "floor", "floorEdge", "slate", "slateDeep", "obsidianSheen", "bedrock",
            "chunkEdge", "fracture", "seam", "emerald", "emeraldDeep", "moltenRose", "plainGem", "planeLine",
            "selectedPlane", "liftOutline", "gaugePlate", "energySpent", "energyLeft", "tick", "pip", "actionsLit",
            "actionsUnlit", "broken", "glow",
        ]
        let hexes: [String] = [
            "#141821", "#05070B", "#1B1D22", "#2A2D33", "#2B2F36", "#16181D", "#6E7A8C", "#3A3630", "#0A0B0E",
            "#FFB347", "#8FF5D2", "#2BD98B", "#0F7A4E", "#FF4F7B", "#9FB4C8", "#7F8FA6", "#E8F1FF", "#D7E3F4",
            "#1A1E26", "#4A3A2E", "#FFB347", "#E0E6EE", "#2BD98B", "#E8C26A", "#2A2E38", "#C34CFF", "#FFF1E0",
        ]
        let tolerance: Double = 1.0 / 255.0
        for (index, entry) in Palette.all.enumerated() {
            // Clarification Q2's palette, in order, by name and hex.
            #expect(entry.name == names[index], "\(entry.name)")
            #expect(entry.hex == hexes[index], "\(entry.name)")
            let name: String = Shaders.constantName(entry.name)
            #expect(Shaders.paletteConstants[index].name == name)
            let hex: SIMD3<Double> = try #require(Self.hexColour(entry.hex), "\(entry.hex)")
            let cpu: SIMD3<Double> = SIMD3<Double>(entry.colour.x, entry.colour.y, entry.colour.z)
            #expect(Self.gap(hex, cpu) <= 1e-9, "\(entry.name): CPU colour differs from \(entry.hex)")
            // Parsed from the GLSL text: the constant the board vertex shader writes is the CPU colour.
            let written: SIMD3<Double> = try #require(Self.vec3Constant(name, in: Shaders.boardVertex), "\(name)")
            #expect(Self.gap(written, hex) <= tolerance, "\(name)")
            #expect(Self.gap(written, cpu) <= 1e-6, "\(name)")
            #expect(Self.gap(Shaders.paletteConstants[index].colour, cpu) <= 1e-12, "\(name)")
            // Every other source that declares the constant writes the same value.
            for source in Self.sources() {
                if let other = Self.vec3Constant(name, in: source) { #expect(Self.gap(other, written) <= 1e-9) }
            }
        }
        #expect(Shaders.constantName("obsidianSheen") == "CQ_OBSIDIAN_SHEEN")
        #expect(Shaders.constantName("actionsUnlit") == "CQ_ACTIONS_UNLIT")
        // The broken colour is the violet magenta of research R15, apart from feature 523's #FF4FD8 and molten rose.
        let broken: SIMD3<Double> = try #require(Self.vec3Constant("CQ_BROKEN", in: Shaders.boardVertex))
        let expected: SIMD3<Double> = try #require(Self.hexColour("#C34CFF"))
        let old: SIMD3<Double> = try #require(Self.hexColour("#FF4FD8"))
        let rose: SIMD3<Double> = try #require(Self.hexColour("#FF4F7B"))
        #expect(Self.gap(broken, expected) <= tolerance)
        #expect(Self.gap(broken, old) > 0.2)
        #expect(Self.gap(broken, rose) > 0.4)
        #expect(Shaders.boardVertex.contains("base = mix(base, CQ_BROKEN, broken);"))
        // Every palette constant a source uses is declared in that source.
        for source in Self.sources() {
            for entry in Shaders.paletteConstants where Self.wordCount(entry.name, in: source) > 0 {
                #expect(Self.vec3Constant(entry.name, in: source) != nil, "\(entry.name) used undeclared")
            }
        }
    }

    @Test func everyMaterialCodeIsSelectedAndDecoded() {
        #expect(Material.allCases.count == 30)
        #expect(Shaders.maxMaterial == 29)
        let expected: [String] = [
            "backdrop", "floor", "floorEdge", "slate", "bevel", "bedrock", "chunkEdge", "fracture", "fractureGhost",
            "groove", "seam", "seamCore", "target", "targetFacet", "criticalDisc", "criticalRing", "plainGem",
            "planeLine", "selectedPlane", "liftOutline", "sparkle", "dust", "gaugePlate", "energySpent", "energyLeft",
            "tick", "pipFilled", "pipHollow", "actionsLit", "actionsUnlit",
        ]
        for (index, material) in Material.allCases.enumerated() {
            #expect(material.rawValue == index)
            #expect("\(material)" == expected[index])
            #expect(material.code == Float(index))
            let literal: String = "isCode(m, \(index).0)"
            #expect(Shaders.boardFragment.contains(literal), "fragment does not decode \(material)")
            if material != .backdrop {
                let selection: String = "base = mix(base, \(material.paletteConstant), isCode(m, \(index).000000));"
                #expect(Shaders.boardVertex.contains(selection), "vertex does not select \(material)")
            }
            var known: Bool = false
            for entry in Palette.all where entry.name == material.paletteName { known = true }
            #expect(known, "\(material) selects an unknown colour")
        }
        var valued: [String] = []
        for material in Material.allCases where material.isValued { valued.append("\(material)") }
        #expect(valued == ["slate", "bevel", "seam", "seamCore", "target", "targetFacet", "criticalDisc",
                           "criticalRing", "plainGem", "liftOutline", "sparkle", "dust", "energySpent",
                           "energyLeft"])
        #expect(Self.floatConstant("CQ_MAX_MATERIAL", in: Shaders.boardVertex) == 29)
        // The hue each element kind is checked by in the frame checks (clarification Q5).
        #expect(Material.target.paletteName == "emerald")
        #expect(Material.criticalRing.paletteName == "moltenRose")
        #expect(Material.slate.paletteName == "slate" && Material.bevel.paletteName == "slate")
        #expect(Material.fracture.paletteName == "fracture" && Material.fractureGhost.paletteName == "fracture")
    }

    @Test func theValueAndTheBrokenMarkTravelInUV() {
        #expect(Shaders.valueScale == 0.25)
        #expect(Shaders.brokenOffset == 0.5)
        let values: [Double] = [0, 0.1, 0.25, 0.3, 0.5, 0.75, 1]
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
        #expect(Shaders.encode(.seam, value: 2) == 10.25)
        #expect(Shaders.encode(.seam, value: Double.nan) == 10)
        #expect(Shaders.encode(.floor, value: 1, broken: true) == 1.5)
        // The collapse cross is the lift-outline code broken (data-model.md), drawn solid.
        #expect(Shaders.encode(.liftOutline, broken: true) == 19.5)
        #expect(Shaders.boardFragment.contains("float solid = max(step(0.5, value), broken);"))
        #expect(Shaders.boardFragment.contains("float outlineCover = lineCover * mix(dash, 1.0, solid);"))
        #expect(Shaders.decode(Double.nan).material == .backdrop)
        #expect(Shaders.decode(-3).material == .backdrop)
        #expect(Shaders.decode(99).material == .actionsUnlit)
    }

    @Test func slateStrataAndObsidianSheenFromTheConstantKeyLight() throws {
        let fragment: String = Shaders.boardFragment
        // The key light is the constant (−0.4, −0.6, 0.7), normalised (plan.md "Shader limits").
        let light: SIMD3<Double> = Self.unit(SIMD3<Double>(-0.4, -0.6, 0.7))
        #expect(Self.gap(Shaders.lightDirection, light) < 1e-12)
        let written: SIMD3<Double> = try #require(Self.vec3Constant("CQ_LIGHT", in: fragment))
        #expect(Self.gap(written, light) < 1e-6)
        let eye: SIMD3<Double> = try #require(Self.vec3Constant("CQ_EYE", in: fragment))
        #expect(Self.gap(eye, SIMD3<Double>(0, -3.2, 1.6)) < 1e-9)
        // Slate mixed toward slate deep by the chunk hash 0 … 0.3; strata every 0.08·s; the Blinn sheen.
        #expect(Shaders.chunkHashMax == 0.3)
        #expect(fragment.contains("vec3 stoneRgb = mix(v_base, CQ_SLATE_DEEP, value * (1.0 - broken));"))
        #expect(Shaders.strataPeriod == 0.08)
        let period: Double = try #require(Self.floatConstant("CQ_STRATA_PERIOD", in: fragment))
        #expect(abs(period - 0.08) < 1e-9)
        #expect(fragment.contains("float period = CQ_STRATA_PERIOD * (1.0 + 2.0 * fi);"))
        #expect(fragment.contains("stoneRgb = stoneRgb * lightShare + CQ_OBSIDIAN_SHEEN * sheen;"))
        #expect(fragment.contains("pow(max(dot(n, hv), 0.0), CQ_SHEEN_POWER)"))
        // A front face (normal −y) at the slab's centre keeps the slate dark (luminance below 0.25, the frame
        // check), and a 45° bevel between front and top catches far more sheen than the front face.
        let position: SIMD3<Double> = SIMD3<Double>(0, -0.2, 0.85)
        let view: SIMD3<Double> = Self.unit(Shaders.eye - position)
        let hv: SIMD3<Double> = Self.unit(light + view)
        let normals: [SIMD3<Double>] = [SIMD3<Double>(0, -1, 0), Self.unit(SIMD3<Double>(0, -1, 1))]
        var sheens: [Double] = []
        for n in normals {
            let key: Double = max(Self.dot(n, light), 0)
            #expect(key > 0)
            let share: Double = Shaders.ambient + Shaders.diffuse * key
            let sheen: Double = Shaders.sheenStrength * pow(max(Self.dot(n, hv), 0), Shaders.sheenPower)
            sheens.append(sheen)
            let lit: SIMD3<Double> = Self.rgb("slate") * share + Self.rgb("obsidianSheen") * sheen
            if n.z == 0 { #expect(Self.luma(lit) < 0.25, "front slate luminance \(Self.luma(lit))") }
        }
        #expect(sheens[1] > 10 * sheens[0])
        // Bedrock hatching at 45° every 0.12·s along (x + z) / s.
        #expect(abs(Shaders.hatchPeriod / 2.0.squareRoot() - 0.12) < 1e-12)
        let hatch: Double = try #require(Self.floatConstant("CQ_HATCH_PERIOD", in: fragment))
        #expect(abs(hatch - Shaders.hatchPeriod) < 1e-6)
        #expect(fragment.contains("float hatchLine = abs(fract(local / CQ_HATCH_PERIOD) - 0.5);"))
    }

    @Test func fractureZigzagIsCutFromAStraightQuad() throws {
        // Amplitude 0.06·s, period 0.25·s, zero at each unit edge's ends and midpoint (research R6).
        #expect(Shaders.zigzagAmplitude == 0.06 && Shaders.zigzagPeriod == 0.25 && Shaders.fractureHalf == 0.075)
        let zeros: [Double] = [0, 0.5, 1]
        for u in zeros { #expect(abs(Shaders.zigzagOffset(along: u)) < 1e-12, "\(u)") }
        #expect(abs(Shaders.zigzagOffset(along: 0.0625) - 0.06) < 1e-12)
        #expect(abs(Shaders.zigzagOffset(along: 0.1875) + 0.06) < 1e-12)
        #expect(Shaders.zigzagOffset(along: Double.nan) == 0)
        var peak: Double = 0
        for step in 0...400 {
            peak = max(peak, abs(Shaders.zigzagOffset(along: Double(step) / 400)))
        }
        #expect(abs(peak - 0.06) < 1e-9)
        // The drawn line stays inside the straight quad of half width 0.075·s.
        #expect(Shaders.zigzagAmplitude + Shaders.fractureLine <= Shaders.fractureHalf + 1e-12)
        let fragment: String = Shaders.boardFragment
        #expect(fragment.contains("float tri = 1.0 - 4.0 * abs(fract(local / CQ_ZIGZAG_PERIOD + 0.25) - 0.5);"))
        #expect(fragment.contains("float zigOffset = p.x * CQ_FRACTURE_HALF - CQ_ZIGZAG_AMPLITUDE * tri;"))
        let slant: Double = try #require(Self.floatConstant("CQ_ZIGZAG_SLANT", in: fragment))
        #expect(abs(slant - 1 / (1 + 0.96 * 0.96).squareRoot()) < 1e-6)
        // The predicted fractures while playing at 60 % brightness.
        #expect(Shaders.ghostBrightness == 0.6)
        #expect(fragment.contains("vec3 zigRgb = v_base * mix(1.0, CQ_GHOST_BRIGHTNESS, ghost);"))
    }

    @Test func seamsDimAndDotWhileBuriedAndEmergeThroughFractures() {
        #expect(Shaders.seamBrightness(exposure: 0, proximity: 0) == 0.35)
        #expect(abs(Shaders.seamBrightness(exposure: 1, proximity: 0) - 1) < 1e-12)
        #expect(abs(Shaders.seamBrightness(exposure: 1, proximity: 1) - 1.35) < 1e-12)
        #expect(Shaders.seamBrightness(exposure: Double.nan, proximity: 9) == 0.35 * 1.35)
        let fragment: String = Shaders.boardFragment
        let light: String = "float seamLight = mix(CQ_SEAM_BURIED, 1.0, value) * (1.0 + CQ_SEAM_EMERGE * proximity);"
        #expect(fragment.contains(light))
        #expect(fragment.contains("float ribbonCover = lineCover * mix(dots, 1.0, solid);"))
        #expect(fragment.contains("float proximity = clamp(v_aux.z, 0.0, 1.0);"))
        // A critical seam's core is molten rose; buried seams are dotted (shape, not hue only).
        #expect(Material.seamCore.paletteName == "moltenRose")
        #expect(Shaders.dashDuty > 0 && Shaders.dashDuty < 1)
    }

    @Test func gemShapesAndTheBlazeKeepEveryGemsHue() throws {
        let fragment: String = Shaders.boardFragment
        // The six-pointed star (filled when exposed, hollow when buried), the critical ring 0.24 … 0.3 of the radius.
        #expect(fragment.contains("float star = hexagram(p, CQ_STAR_INNER);"))
        #expect(fragment.contains("float starCover = mix(starBand, starFill, step(0.5, value));"))
        #expect(abs(Shaders.starInner * 2 - 1) < 1e-12)
        #expect(abs(Shaders.ringInner - 0.24 / 0.3) < 1e-12)
        #expect(fragment.contains("float criticalRing = cover(min(1.0 - r, r - CQ_RING_INNER));"))
        // The blaze mixes toward glow by at most 0.5 · u_won · exposure, never on a broken element.
        #expect(Shaders.blazeMax <= 0.5)
        let blaze: String = "float blaze = CQ_BLAZE * won * value * clamp(gem + ribbon, 0.0, 1.0) * (1.0 - broken);"
        #expect(fragment.contains(blaze))
        let emeralds: [SIMD3<Double>] = [Self.rgb("emerald"), Self.rgb("emeraldDeep")]
        for colour in emeralds {
            let c: SIMD3<Double> = Shaders.blazed(colour, won: 1, exposure: 1)
            #expect(c.y - c.x >= 0.08 && c.y - c.z >= 0.08, "emerald blazed \(c)")
        }
        let rose: SIMD3<Double> = Shaders.blazed(Self.rgb("moltenRose"), won: 1, exposure: 1)
        #expect(rose.x - rose.y >= 0.08 && rose.x - rose.z >= 0.08, "rose blazed \(rose)")
        let plain: SIMD3<Double> = Self.rgb("plainGem")
        #expect(Self.luma(plain) - Self.luma(Self.rgb("slate")) >= 0.15)
        #expect(Self.gap(Shaders.blazed(plain, won: Double.nan, exposure: 1), plain) == 0)
        // Reduce Flashing's limit caps the won light the board receives.
        #expect(Shaders.wonLight(won: true, limit: 1) == 1)
        #expect(Shaders.wonLight(won: true, limit: 0.25) == 0.25)
        #expect(Shaders.wonLight(won: true, limit: 9) == 1)
        #expect(Shaders.wonLight(won: false, limit: 1) == 0)
        #expect(Shaders.wonLight(won: true, limit: Double.nan) == 0)
    }

    @Test func backdropIsAStillGradientDarkAtTheProbes() {
        let low: SIMD3<Double> = Self.rgb("quarryLow")
        let high: SIMD3<Double> = Self.rgb("quarryHigh")
        #expect(Self.gap(Shaders.backdropColour(height: 0), low) < 1e-12)
        #expect(Self.gap(Shaders.backdropColour(height: 1), high) < 1e-12)
        #expect(Self.gap(Shaders.backdropColour(height: Double.nan), low) == 0)
        for step in 0...10 {
            let h: Double = Double(step) / 10
            #expect(Self.luma(Shaders.backdropColour(height: h)) < 40.0 / 255.0, "\(h)")
        }
        let line: String = "vec3 backdrop = mix(CQ_QUARRY_LOW, CQ_QUARRY_HIGH, clamp(local, 0.0, 1.0));"
        #expect(Shaders.boardFragment.contains(line))
    }

    @Test func glowGainIsCappedByTheLimit() {
        #expect(Shaders.glowGain(gain: 1, limit: 1.5) == 1)
        #expect(Shaders.glowGain(gain: 1.5, limit: 0.5) == 0.5)
        #expect(Shaders.glowGain(gain: 9, limit: 9) == Shaders.maxGlowGain)
        #expect(Shaders.glowGain(gain: Double.nan, limit: 1) == 0)
        #expect(Shaders.glowGain(gain: 1, limit: Double.infinity) == 0)
        #expect(Shaders.glowGain(gain: -1, limit: 1) == 0)
        let gain: String = "float gain = min(clamp(u_glowGain, 0.0, CQ_MAX_GAIN), "
            + "clamp(u_glowLimit, 0.0, CQ_MAX_GAIN));"
        #expect(Shaders.glowFragment.contains(gain))
        // No flash: the glow program has no time input.
        #expect(Self.wordCount("v_clock", in: Shaders.glowFragment) == 0)
    }

    @Test func noRandomOrTimeOfDaySource() {
        let denied: [String] = ["rand(", "random", "noise(", "date", "Date", "timeOfDay", "gl_FragCoord", "iTime"]
        for source in Self.sources() {
            for word in denied { #expect(!source.contains(word), "\(word)") }
        }
        #expect(Self.wordCount("hash", in: Shaders.boardFragment) >= 3)
        #expect(Shaders.boardFragment.contains("return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);"))
    }

    @Test func sourceFileTextStaysWithinTheRules() throws {
        let tests: URL = URL(fileURLWithPath: #filePath)
        let core: URL = tests.deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Core").appendingPathComponent("Presentation")
            .appendingPathComponent("CrystalQuarryShaders.swift")
        let text: String = try String(contentsOf: core, encoding: .utf8)
        let metal: String = "import " + "Metal" + "Kit"
        #expect(!text.contains(metal))
        let denied: [String] = ["Project" + "M", "Preset" + "Library", "Milk" + "Drop"]
        for word in denied { #expect(!text.contains(word), "\(word)") }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            #expect(line.count <= 120, "\(line)")
        }
        #expect(text.contains("T-R02G2403-004"))
    }

    /// A real front-end compile with `glslangValidator` when it is installed (macOS only; skipped otherwise).
    @Test func glslangValidatorAcceptsEverySourceWhenInstalled() throws {
        #if os(macOS)
        let candidates: [String] = ["/opt/homebrew/bin/glslangValidator", "/usr/local/bin/glslangValidator"]
        var tool: String? = nil
        for path in candidates where FileManager.default.isExecutableFile(atPath: path) { tool = path }
        guard let validator = tool else { return }
        let directory: URL = FileManager.default.temporaryDirectory
            .appendingPathComponent("cq-shaders-\(ProcessInfo.processInfo.processIdentifier)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let files: [(name: String, source: String)] = [
            (name: "board.vert", source: Shaders.boardVertex), (name: "board.frag", source: Shaders.boardFragment),
            (name: "glow.vert", source: Shaders.glowVertex), (name: "glow.frag", source: Shaders.glowFragment),
        ]
        for file in files {
            let url: URL = directory.appendingPathComponent(file.name)
            try file.source.write(to: url, atomically: true, encoding: .utf8)
            let process: Process = Process()
            process.executableURL = URL(fileURLWithPath: validator)
            process.arguments = [url.path]
            let pipe: Pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            try process.run()
            process.waitUntilExit()
            let output: String = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            #expect(process.terminationStatus == 0, "\(file.name): \(output)")
        }
        #endif
    }

    /// The shaders' material table and the geometry's (`CrystalQuarryMaterial`, feature 533 agent A) agree: the same
    /// cases with the same raw values, names and valued flags, so the stream the geometry writes is the one the shaders
    /// decode.
    @Test func theShaderAndGeometryMaterialTablesAgree() {
        #expect(CrystalQuarryShaderMaterial.allCases.count == CrystalQuarryMaterial.allCases.count)
        for material in CrystalQuarryMaterial.allCases {
            let shader: CrystalQuarryShaderMaterial? = CrystalQuarryShaderMaterial(rawValue: material.rawValue)
            #expect(shader != nil, "code \(material.rawValue)")
            if let shader {
                #expect("\(shader)" == "\(material)", "name of code \(material.rawValue)")
                #expect(shader.isValued == material.isValued, "valued flag of code \(material.rawValue)")
            }
        }
    }
}
