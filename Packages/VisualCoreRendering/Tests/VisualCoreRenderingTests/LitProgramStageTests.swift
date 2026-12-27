// LitProgramStageTests — feature R04-F05 T-R04F05-010 (agent D) (FR-R04F05-002, FR-R04F05-003; SC-R04F05-001;
// contract specs/r04-f05-shader-variant-compilation-and-emis/contracts/shaders.md §P1; research D2, D3). iOS simulator
// tests of `LitProgramSource.table(stages:backdrop:)`:
//   - three classes with two vertex stages and defines on one of them compile and link; no stage gives an empty table;
//   - without defines every text equals `LitProgramSource.expandIncludes`, byte for byte: the form of the merge loop
//     that five recorded games run;
//   - a still class built with `table(programs:…)` and with `table(stages:)` is one program: one compile, one hit;
//   - a switch of a `VariantCombination` changes the vertex and the fragment text;
//   - refusals: a repeated class (also the backdrop's), 65 classes before a duplicate among them, an unknown include
//     in either stage with its class, stage, file and line; and the limit is the size of the program cache.
// Explicit types, plain loops, no clock.
#if os(iOS)
import Foundation
import Testing
import VisualCoreShaderSource
@testable import VisualCoreRendering

@Suite("LitProgramStageTests", .serialized) @MainActor
struct LitProgramStageTests {
    /// A moving vertex stage with an include; `STAGE_LIFT` moves it further.
    static let movingVertex: String = """
    precision highp float;
    #include "vc/wave.glsl"
    layout(location = 0) in vec3 a_position;
    uniform mat4 u_mvp;
    #ifdef STAGE_LIFT
    const float lift = 2.0;
    #else
    const float lift = 1.0;
    #endif
    void main() { gl_Position = u_mvp * vec4(a_position + vec3(0.0, lift, 0.0), 1.0); }

    """

    /// A fragment with an include; `STAGE_LIFT` changes its colour.
    static let fragment: String = """
    precision highp float;
    #include "vc/fit.glsl"
    out vec4 color;
    void main() {
    #ifdef STAGE_LIFT
        color = vec4(0.0, 0.0, 1.0, 1.0);
    #else
        color = vec4(0.0, 1.0, 0.0, 1.0);
    #endif
    }

    """

    /// A stage of class `program`: the lit vertex stage for class 0, else the moving one.
    static func stage(_ program: Int, defines: DefineSet = .empty) -> LitProgramStage {
        LitProgramStage(program: program, vertex: program == 0 ? LitProgramUniforms.vertex : movingVertex,
                        vertexName: "stage-\(program).vert", fragment: fragment, fragmentName: "stage-\(program).frag",
                        defines: defines)
    }

    /// A backdrop program of class `program` with the stages of the lit games.
    static func backdrop(_ program: Int) -> LitBackdropProgram {
        LitBackdropProgram(program: program, vertex: RadialBackdropFrame.vertexSource, vertexName: "back.vert",
                           fragment: RadialBackdropFrame.fragmentSource(
                               prefix: "precision highp float;\n#include \"vc/radial.glsl\"\n", colour: "vec3(q)"),
                           fragmentName: "back.frag")
    }

    /// The error `table(stages:backdrop:)` throws, or nil when it returns.
    static func refusal(_ stages: [LitProgramStage], backdrop: LitBackdropProgram? = nil) -> LitProgramTableError? {
        do {
            _ = try LitProgramSource.table(stages: stages, backdrop: backdrop)
            return nil
        } catch {
            return error
        }
    }

    /// Runs `body` once in the setup of a scene with a current context and checks that nothing leaked.
    static func withRegistry(_ body: @escaping (ResourceRegistry) throws -> Void) throws {
        var ran: Bool = false
        var failure: String?
        let scene: ProbeScene = ProbeScene(setup: { (context: RenderContext) in
            ran = true
            do { try body(context.resources) } catch { failure = "\(error)" }
        })
        let host: RenderHost = try RenderHost(scene: scene)
        host.destroy()
        #expect(ran, "the setup ran")
        #expect(failure == nil, "\(failure ?? "")")
        #expect(host.resources.stats.leaked == 0, "leaked GPU objects")
    }

    /// The program of `source`, compiled as `ShaderMeshRenderer` compiles it.
    static func compile(_ source: LitProgramSource, _ registry: ResourceRegistry) throws -> ShaderProgram {
        try registry.program(vertex: source.vertex, fragment: source.fragment, vertexName: source.vertexName,
                             fragmentName: source.fragmentName)
    }

    @Test func threeClassesCompileAndLink() throws {
        let lifted: DefineSet = try DefineSet(["STAGE_LIFT": "1"])
        let table: [Int: LitProgramSource] = try LitProgramSource.table(
            stages: [Self.stage(0), Self.stage(1), Self.stage(2, defines: lifted)])
        #expect(table.keys.sorted() == [0, 1, 2])
        try Self.withRegistry { (registry: ResourceRegistry) in
            let before: Int = registry.compileCount
            var programs: [ShaderProgram] = []
            for program in 0..<3 {
                let source: LitProgramSource = try #require(table[program], "class \(program)")
                #expect(source.vertexName == "stage-\(program).vert" && source.fragmentName == "stage-\(program).frag")
                programs.append(try Self.compile(source, registry))
            }
            #expect(registry.compileCount - before == 3, "three programs, none shared")
            for (index, program) in programs.enumerated() {
                #expect(!program.released && program.warnings.isEmpty, "class \(index): \(program.warnings)")
                #expect(program.uniforms[LitProgramUniforms.mvpUniform] != nil, "class \(index) reads the camera")
            }
        }
        let empty: [Int: LitProgramSource] = try LitProgramSource.table(stages: [])
        #expect(empty.isEmpty, "no stage gives an empty table")
    }

    @Test func textsEqualTheMergeLoop() throws {
        let stages: [LitProgramStage] = [Self.stage(0), Self.stage(1), Self.stage(7)]
        let table: [Int: LitProgramSource] = try LitProgramSource.table(stages: stages)
        #expect(table.count == 3)
        var equal: Int = 0
        for stage in stages {
            let source: LitProgramSource = try #require(table[stage.program], "class \(stage.program)")
            let vertex: String = try LitProgramSource.expandIncludes(stage.vertex, named: stage.vertexName)
            let fragment: String = try LitProgramSource.expandIncludes(stage.fragment, named: stage.fragmentName)
            #expect(Array(source.vertex.utf8) == Array(vertex.utf8), "class \(stage.program): vertex")
            #expect(Array(source.fragment.utf8) == Array(fragment.utf8), "class \(stage.program): fragment")
            #expect(!source.vertex.contains("#include") && !source.fragment.contains("#include"))
            if source.vertex == vertex, source.fragment == fragment { equal += 1 }
        }
        #expect(equal == 3, "\(equal) of 3 pairs")

        // The backdrop is expanded in the same way.
        let back: LitBackdropProgram = Self.backdrop(9)
        let withBack: [Int: LitProgramSource] = try LitProgramSource.table(stages: stages, backdrop: back)
        #expect(withBack.count == 4)
        let source: LitProgramSource = try #require(withBack[9])
        #expect(source.vertex == (try LitProgramSource.expandIncludes(back.vertex, named: back.vertexName)))
        #expect(source.fragment == (try LitProgramSource.expandIncludes(back.fragment, named: back.fragmentName)))
        #expect(source.vertexName == "back.vert" && source.fragmentName == "back.frag")
    }

    @Test func stillClassSharesTheCache() throws {
        let stage: LitProgramStage = Self.stage(0)
        let old: [Int: LitProgramSource] = LitProgramSource.table(
            programs: [0], vertex: stage.vertex, vertexName: stage.vertexName,
            fragment: { (_: Int) -> String in stage.fragment },
            fragmentName: { (_: Int) -> String in stage.fragmentName })
        let new: [Int: LitProgramSource] = try LitProgramSource.table(stages: [stage])
        let oldSource: LitProgramSource = try #require(old[0])
        let newSource: LitProgramSource = try #require(new[0])
        #expect(oldSource.vertex != newSource.vertex, "only the new table expands the vertex text")
        try Self.withRegistry { (registry: ResourceRegistry) in
            let compiles: Int = registry.compileCount
            let hits: Int = registry.cacheHits
            let first: ShaderProgram = try Self.compile(oldSource, registry)
            let second: ShaderProgram = try Self.compile(newSource, registry)
            #expect(first === second, "one program for both forms")
            #expect(registry.compileCount - compiles == 1, "one compile")
            #expect(registry.cacheHits - hits == 1, "one cache hit")
        }
    }

    @Test func definesReachBothStages() throws {
        let variants: ShaderVariantSet = try ShaderVariantSet([try VariantSwitch(name: "STAGE_LIFT",
                                                                                 values: ["1", "2"])])
        try #require(variants.combinations.count == 2)
        let plain: [Int: LitProgramSource] = try LitProgramSource.table(stages: [Self.stage(1)])
        var sources: [LitProgramSource] = [try #require(plain[1])]
        for combination in variants.combinations {
            let table: [Int: LitProgramSource] = try LitProgramSource.table(
                stages: [Self.stage(1, defines: combination.defines)])
            let source: LitProgramSource = try #require(table[1])
            let line: String = "#define " + combination.key.replacingOccurrences(of: "=", with: " ") + "\n"
            #expect(source.vertex.contains(line), "\(combination.key): vertex")
            #expect(source.fragment.contains(line), "\(combination.key): fragment")
            sources.append(source)
        }
        for i in 0..<sources.count {
            for j in 0..<i {
                #expect(sources[i].vertex != sources[j].vertex, "vertex texts \(i) and \(j) differ")
                #expect(sources[i].fragment != sources[j].fragment, "fragment texts \(i) and \(j) differ")
            }
        }
    }

    @Test func duplicateClassIsRefused() {
        #expect(Self.refusal([Self.stage(3), Self.stage(1), Self.stage(3)]) == .duplicateClass(3))
        #expect(Self.refusal([Self.stage(0), Self.stage(6)], backdrop: Self.backdrop(6)) == .duplicateClass(6))
        #expect(Self.refusal([Self.stage(5), Self.stage(5)], backdrop: Self.backdrop(5)) == .duplicateClass(5))
        // The first repeated class is named, and a duplicate is found before a stage that does not expand.
        let broken: LitProgramStage = LitProgramStage(program: 0, vertex: "#include \"vc/none.glsl\"\n",
                                                      vertexName: "broken.vert", fragment: Self.fragment,
                                                      fragmentName: "broken.frag")
        #expect(Self.refusal([broken, Self.stage(2), Self.stage(1), Self.stage(1), Self.stage(2)])
                == .duplicateClass(1))
        #expect(Self.refusal([Self.stage(0), Self.stage(1)], backdrop: Self.backdrop(6)) == nil)
    }

    @Test func moreThan64ClassesAreRefused() {
        var stages: [LitProgramStage] = []
        for program in 0..<64 { stages.append(Self.stage(program)) }
        #expect(Self.refusal(stages) == nil, "64 classes are accepted")
        #expect(Self.refusal(stages, backdrop: Self.backdrop(64)) == .tooManyClasses(65), "the backdrop counts")
        #expect(Self.refusal(Array(stages.prefix(63)), backdrop: Self.backdrop(64)) == nil)
        stages.append(Self.stage(0))
        #expect(Self.refusal(stages) == .tooManyClasses(65), "the count is named before the duplicate")
    }

    @Test func unknownIncludeNamesItsPlace() {
        let bad: String = "precision highp float;\n\n#include \"vc/none.glsl\"\nvoid main() {}\n"
        let vertexStage: LitProgramStage = LitProgramStage(program: 4, vertex: bad, vertexName: "bad.vert",
                                                           fragment: Self.fragment, fragmentName: "good.frag")
        let fragmentStage: LitProgramStage = LitProgramStage(program: 5, vertex: Self.movingVertex,
                                                             vertexName: "good.vert", fragment: bad,
                                                             fragmentName: "bad.frag")
        let bothStages: LitProgramStage = LitProgramStage(program: 8, vertex: bad, vertexName: "bad.vert",
                                                          fragment: bad, fragmentName: "bad.frag")
        let inVertex: ShaderSourceError = .unknownInclude("vc/none.glsl", file: "bad.vert", line: 3)
        let inFragment: ShaderSourceError = .unknownInclude("vc/none.glsl", file: "bad.frag", line: 3)
        #expect(Self.refusal([Self.stage(0), vertexStage])
                == .expansion(programClass: 4, stage: .vertex, error: inVertex))
        #expect(Self.refusal([Self.stage(0), fragmentStage, vertexStage])
                == .expansion(programClass: 5, stage: .fragment, error: inFragment), "stages in order")
        #expect(Self.refusal([bothStages])
                == .expansion(programClass: 8, stage: .vertex, error: inVertex), "vertex before fragment")
        let back: LitBackdropProgram = LitBackdropProgram(program: 6, vertex: RadialBackdropFrame.vertexSource,
                                                          vertexName: "back.vert", fragment: bad,
                                                          fragmentName: "bad.frag")
        #expect(Self.refusal([Self.stage(0)], backdrop: back)
                == .expansion(programClass: 6, stage: .fragment, error: inFragment), "the backdrop comes last")
    }

    @Test func limitEqualsTheCacheSize() {
        #expect(LitProgramSource.classLimit == 64)
        #expect(LitProgramSource.classLimit == ResourceRegistry.maxCachedPrograms)
    }
}
#endif
