// RegressionBodies.swift — feature R03-G04-09 T-R03G0409-005 (agent C) (research D9, lifts L6, L8, L9): the shared
// bodies of the round-three games' regression tests, which Prism Symphony, Ripple Clockwork and Harmonic Helix each
// held a copy of: the golden-manifest check (names every frame, compare or write, alterations named), the shader
// source pin check, the memory-test frame around `FootprintCycles.run`, and the session-transcript tail (compare or
// write, the per-checkpoint probe line). Additive extensions only: no existing signature or behaviour changes.
// Test-only (rule R5). No Testing import: a body returns the issue texts (or hands them to `record`) and the caller
// records them. Every printed PROBE line and every issue text is byte-equal to the games' copies; where the games
// differ, a parameter chooses. Lines are printed through `log` (default `print`), so tests can read them. No clock, no
// random source; files are written only where a name says write and only under the write switch.
// Feature R03-G06-09 T-R03G0609-003 (agent G) (research D9, lift N1) adds `FootprintCycles.recordMessages`, the
// memory frame Color Alchemy Spires, Harmonic Archipelago, Prism Symphony, Ripple Clockwork and Harmonic Helix each
// held a copy of.
import Foundation

// MARK: - L6: the golden manifest

extension GoldenManifest {
    /// The note recorded after the manifest was written under `VC_WRITE_GOLDENS=1`, byte-equal to the games':
    /// "golden manifest regenerated (VC_WRITE_GOLDENS=1); commit it and rerun without the switch". Cost: O(1).
    public static var regeneratedNote: String {
        "golden manifest regenerated (\(RegressionFixtures.writeGoldensKey)=1); commit it and rerun without the switch"
    }

    /// The suffix appended to a shader source by `alterationProblems` to prove an edit is named.
    public static let shaderEdit: String = "\n// edited\n"

    /// The shared body of the games' `goldenManifestNamesEveryFrame`. When `writing`, logs "PROBE golden-manifest
    /// check skipped (VC_WRITE_GOLDENS=1 writes it)" and returns nothing (`manifest` is not called). Otherwise calls
    /// `manifest` once: an unusable manifest gives `RegressionFixtures.manifestIssue` alone; a usable one gives
    /// "golden manifest: <problem>" per `problems(_:wanted:)` entry, then logs "PROBE golden-manifest keys=<n>
    /// wanted=<w>". The caller records every returned text. Deterministic; cost O(k log k) plus the load.
    public static func namingProblems(wanted: Set<String>,
                                      writing: Bool = RegressionFixtures.writingGoldens,
                                      manifest: () -> Result<[String: Any], GoldenManifestError>,
                                      log: (String) -> Void = { print($0) }) -> [String] {
        if writing {
            log("PROBE golden-manifest check skipped (\(RegressionFixtures.writeGoldensKey)=1 writes it)")
            return []
        }
        let raw: [String: Any]
        switch manifest() {
        case .failure(let error):
            return [RegressionFixtures.manifestIssue(error)]
        case .success(let value):
            raw = value
        }
        var issues: [String] = []
        for problem in problems(raw, wanted: wanted) {
            issues.append("golden manifest: " + problem)
        }
        log("PROBE golden-manifest keys=\(raw.count) wanted=\(wanted.count)")
        return issues
    }

    /// The shared tail of the games' `goldenFramesMatchTheirPins`, after the render's own problems are recorded.
    /// Comparing (`writing` false): `mismatches(frames:digests:pins:)`. Writing (`writing` true): writes
    /// `text(digests)` atomically to `fixture` (the source fixture, `RegressionFixtures.sourceURL(testFile:
    /// #filePath, name: RegressionFixtures.goldenManifestName)`), logs "PROBE golden-manifest written frames=<n>
    /// path=<fixture.path>" and returns `[regeneratedNote]`, the purposeful failure of all three games; `pins` is
    /// ignored then. The caller records every returned text. Throws the write's error. Deterministic for equal
    /// inputs; cost O(f + k log k) plus one file write when writing.
    public static func checkOrWrite(digests: [String: String], frames: [(key: String, tier: Int)],
                                    pins: [String: String], fixture: URL,
                                    writing: Bool = RegressionFixtures.writingGoldens,
                                    log: (String) -> Void = { print($0) }) throws -> [String] {
        guard writing else {
            return mismatches(frames: frames, digests: digests, pins: pins)
        }
        try Data(text(digests).utf8).write(to: fixture, options: .atomic)
        log("PROBE golden-manifest written frames=\(digests.count) path=\(fixture.path)")
        return [regeneratedNote]
    }

    /// The pins `goldenAlterationsAreNamed` alters, as Prism and Ripple choose them: `committed` when it holds a
    /// well-formed digest for every wanted key, otherwise (before the manifest is generated, or under the write
    /// switch, where the caller passes `[:]`) a stand-in per wanted key, `ShaderSourcePins.digest("golden-stand-in-"
    /// + key)`, after logging "PROBE golden-alterations stand-in digests (the manifest does not name every frame
    /// yet)". Helix passes its committed pins straight to `alterationProblems` instead. Deterministic; cost O(k).
    public static func alterationPins(committed: [String: String], wanted: Set<String>,
                                      log: (String) -> Void = { print($0) }) -> [String: String] {
        var complete: Bool = true
        for key in wanted where !isDigest(committed[key] ?? "") { complete = false }
        if complete { return committed }
        log("PROBE golden-alterations stand-in digests (the manifest does not name every frame yet)")
        var pins: [String: String] = [:]
        for key in wanted { pins[key] = ShaderSourcePins.digest("golden-stand-in-" + key) }
        return pins
    }

    /// The shared body of the games' `goldenAlterationsAreNamed`; returns one text per failed expectation (empty
    /// when every alteration is named). On `pins`, which must name every frame of `frames` (wanted = their keys):
    /// the unaltered pins have no problem and no mismatch; removing the first frame's key gives exactly "missing key
    /// <k>"; adding `extraKey` gives exactly "extra key <extraKey>"; a malformed `heroKey` value gives one
    /// "malformed key <heroKey>…" problem; the reversed hero digest gives one mismatch "<heroKey> tier <t>: …".
    /// Then `shader` with `shaderEdit` appended: against `shaderPins` it must give one "shader <name>: …" mismatch
    /// (and none unedited) — unless `recordTask` is non-nil and every shader pin is still "RECORD", when that part
    /// logs "PROBE golden-alterations shader pinned part skipped: the shader pins are RECORD (<recordTask>)" (Prism,
    /// Ripple; Helix passes nil and always checks its table); and always against an in-memory pin of `shader`. Logs
    /// "PROBE golden-alterations missing extra malformed frame shader: named" last. Deterministic; cost O(k log k)
    /// plus two to four digests of `shader`.
    public static func alterationProblems(frames: [(key: String, tier: Int)], pins: [String: String],
                                          extraKey: String, heroKey: String = "hero",
                                          shader: (name: String, text: String), shaderPins: [String: String],
                                          recordTask: String?,
                                          log: (String) -> Void = { print($0) }) -> [String] {
        var failures: [String] = []
        var wanted: Set<String> = []
        for frame in frames { wanted.insert(frame.key) }
        var raw: [String: Any] = [:]
        for (key, value) in pins { raw[key] = value }

        let unaltered: [String] = problems(raw, wanted: wanted)
        if !unaltered.isEmpty { failures.append("the unaltered pins have problems: \(unaltered)") }
        let unalteredMismatches: [String] = mismatches(frames: frames, digests: pins, pins: pins)
        if !unalteredMismatches.isEmpty {
            failures.append("the unaltered pins have mismatches: \(unalteredMismatches)")
        }

        if let firstKey: String = frames.first?.key {
            var missing: [String: Any] = raw
            missing[firstKey] = nil
            let found: [String] = problems(missing, wanted: wanted)
            if found != ["missing key \(firstKey)"] { failures.append("missing \(firstKey): \(found)") }
        } else {
            failures.append("no frames to alter")
        }
        var extra: [String: Any] = raw
        extra[extraKey] = pins[heroKey] ?? ""
        let extraFound: [String] = problems(extra, wanted: wanted)
        if extraFound != ["extra key \(extraKey)"] { failures.append("extra \(extraKey): \(extraFound)") }
        var malformed: [String: Any] = raw
        malformed[heroKey] = "not-a-digest"
        let malformedFound: [String] = problems(malformed, wanted: wanted)
        if !(malformedFound.count == 1 && (malformedFound.first ?? "").hasPrefix("malformed key \(heroKey)")) {
            failures.append("malformed \(heroKey): \(malformedFound)")
        }

        // An altered hero digest names the hero frame and nothing else.
        var heroTier: Int = 0
        for frame in frames where frame.key == heroKey { heroTier = frame.tier }
        var drawn: [String: String] = pins
        drawn[heroKey] = String((pins[heroKey] ?? "").reversed())
        let heroFound: [String] = mismatches(frames: frames, digests: drawn, pins: pins)
        if !(heroFound.count == 1 && (heroFound.first ?? "").hasPrefix("\(heroKey) tier \(heroTier):")) {
            failures.append("altered \(heroKey): \(heroFound)")
        }

        // A shader edit names the shader: against the pinned table, and against an in-memory pin.
        let name: String = shader.name
        let edited: [(name: String, text: String)] = [(name, shader.text + shaderEdit)]
        var unrecorded: Bool = true
        for value in shaderPins.values where value != ShaderSourcePins.record { unrecorded = false }
        if let recordTask, unrecorded {
            log("PROBE golden-alterations shader pinned part skipped: the shader pins are RECORD (\(recordTask))")
        } else {
            failures.append(contentsOf: shaderNamed(shader, edited: edited, pins: shaderPins, table: "pinned"))
        }
        let memoryPins: [String: String] = [name: ShaderSourcePins.digest(shader.text)]
        failures.append(contentsOf: shaderNamed(shader, edited: edited, pins: memoryPins, table: "in-memory"))
        log("PROBE golden-alterations missing extra malformed frame shader: named")
        return failures
    }

    /// The failures of one shader-edit check: unedited must match `pins`, edited must give one "shader <name>:"
    /// mismatch. Cost: two digests of the source.
    private static func shaderNamed(_ shader: (name: String, text: String), edited: [(name: String, text: String)],
                                    pins: [String: String], table: String) -> [String] {
        var failures: [String] = []
        let unedited: [String] = ShaderSourcePins.mismatches([shader], pins: pins)
        if !unedited.isEmpty { failures.append("unedited shader \(shader.name), \(table) pins: \(unedited)") }
        let found: [String] = ShaderSourcePins.mismatches(edited, pins: pins)
        if !(found.count == 1 && (found.first ?? "").hasPrefix("shader \(shader.name):")) {
            failures.append("edited shader \(shader.name), \(table) pins: \(found)")
        }
        return failures
    }
}

extension ShaderSourcePins {
    /// The probe label Ripple and Helix print for an unrecorded pin ("PROBE shader-digest <name> <hex>").
    public static let digestProbe: String = "shader-digest"
    /// The probe label Prism prints for an unrecorded pin ("PROBE shader-pin <name> <hex>").
    public static let pinProbe: String = "shader-pin"

    /// The shared body of the games' `shaderSourcesMatchTheirPins` pin loop: for each `unrecorded(_:pins:)` source,
    /// logs "PROBE <probe> <name> <hex>" and returns "shader <name> not pinned yet; record this value: <hex>"; then
    /// every `mismatches(_:pins:)` text, in source order. Pass `pinProbe` for Prism, `digestProbe` (default) for
    /// Ripple and Helix. The caller records every returned text (the probes are all logged before the first issue is
    /// recorded; the texts and their order are the games'). Deterministic; cost O(total source length).
    public static func check(_ sources: [(name: String, text: String)], pins: [String: String],
                             probe: String = digestProbe, log: (String) -> Void = { print($0) }) -> [String] {
        var issues: [String] = []
        for item in unrecorded(sources, pins: pins) {
            log("PROBE \(probe) \(item.name) \(item.digest)")
            issues.append("shader \(item.name) not pinned yet; record this value: \(item.digest)")
        }
        issues.append(contentsOf: mismatches(sources, pins: pins))
        return issues
    }
}

// MARK: - L8: the memory-test frame

extension FootprintCycles {
    /// What `recordRun` does when a footprint could not be read and the cycles stopped early.
    public enum EarlyStop: Sendable, Equatable {
        /// Return the cycles' messages and stop: no summary line, no count check (Ripple, Helix).
        case recordAndReturn
        /// Go on as after a full run: the messages, the summary line, the count note "<n> readings: <describe>",
        /// then the not-isolated line (Prism).
        case summarize
    }

    /// The regression script a game's memory note names: "scripts/<name with - as _>_regression.py". Cost: O(n).
    public static func regressionScript(name: String) -> String {
        "scripts/" + name.replacingOccurrences(of: "-", with: "_") + "_regression.py"
    }

    /// The line logged when the footprint bound is not applied: "<name> memory: footprint bound not applied (not
    /// isolated; run <regressionScript(name:)> --only memory)". Cost: O(n).
    public static func notIsolatedLine(name: String) -> String {
        "\(name) memory: footprint bound not applied (not isolated; run \(regressionScript(name: name)) --only memory)"
    }

    /// The shared frame of the games' memory tests around `run(cycles:bound:isolated:footprint:body:)`: isolated
    /// when `environment[isolatedKey]` is exactly "1" (for example "PRISM_SYMPHONY_MEMORY_ISOLATED"); after the run,
    /// logs "<name> memory: <describe(readings)>" and, when not isolated, `notIsolatedLine(name:)`. Returns the
    /// texts the caller records, as the games choose them: Prism (`.summarize`) every run message, then
    /// "<n> readings: <describe>" when fewer than `cycles` readings were taken; Ripple and Helix
    /// (`.recordAndReturn`) the run messages alone after an early stop, nothing when not isolated (their bodies
    /// record their own messages and return none), else the run messages (the drift notes). Runs on the caller's
    /// actor (`isolation`); the GPU cycle stays the caller's `body`. Rethrows the body's error. Cost: `cycles`
    /// bodies plus O(cycles²) text.
    public static func recordRun(cycles: Int, bound: Int, isolatedKey: String, name: String,
                                 earlyStop: EarlyStop = .recordAndReturn,
                                 environment: [String: String] = ProcessInfo.processInfo.environment,
                                 isolation: isolated (any Actor)? = #isolation,
                                 log: (String) -> Void = { print($0) },
                                 footprint: () -> Int?,
                                 body: (Int) async throws -> [String]) async rethrows
        -> (messages: [String], readings: [Int]) {
        let isIsolated: Bool = environment[isolatedKey] == "1"
        let result: (messages: [String], readings: [Int]) = try await run(
            cycles: cycles, bound: bound, isolated: isIsolated, isolation: isolation, footprint: footprint, body: body)
        let readings: [Int] = result.readings
        switch earlyStop {
        case .recordAndReturn:
            guard readings.count == cycles else { return (result.messages, readings) }
            log("\(name) memory: \(describe(readings))")
            guard isIsolated else {
                log(notIsolatedLine(name: name))
                return ([], readings)
            }
            return (result.messages, readings)
        case .summarize:
            var messages: [String] = result.messages
            log("\(name) memory: \(describe(readings))")
            if readings.count != cycles {
                messages.append("\(readings.count) readings: \(describe(readings))")
            }
            if !isIsolated { log(notIsolatedLine(name: name)) }
            return (messages, readings)
        }
    }

    /// The memory frame of the round-three games' memory tests (R03-G06-09 N1): the messages of
    /// `recordRun(cycles:bound:isolatedKey:name:earlyStop:environment:isolation:log:footprint:body:)` with the
    /// isolated key `isolatedKey(game: name)`, the readings dropped. Replaces the `frame(_:_:)` copies of Color Alchemy
    /// Spires, Harmonic Archipelago, Prism Symphony (`.summarize`), Ripple Clockwork and Harmonic Helix (the default
    /// `.recordAndReturn`); every logged line and returned message is `recordRun`'s. The game passes its footprint read
    /// (for example `{ ProcessMemory.footprint() }`, which VisualCoreTestSupport cannot reach, rule R5). Runs on the
    /// caller's actor (`isolation`). Rethrows the body's error. Cost: as `recordRun`.
    public static func recordMessages(name: String, cycles: Int, bound: Int,
                                      earlyStop: EarlyStop = .recordAndReturn,
                                      environment: [String: String] = ProcessInfo.processInfo.environment,
                                      isolation: isolated (any Actor)? = #isolation,
                                      log: (String) -> Void = { print($0) },
                                      footprint: () -> Int?,
                                      body: (Int) async throws -> [String]) async rethrows -> [String] {
        try await recordRun(cycles: cycles, bound: bound, isolatedKey: isolatedKey(game: name), name: name,
                            earlyStop: earlyStop, environment: environment, isolation: isolation, log: log,
                            footprint: footprint, body: body).messages
    }
}

// MARK: - L9: the session transcript

extension SessionCheckpoint {
    /// The line the games print for each checkpoint: "PROBE session <name> core=<first 12 of core> frame=<first 12
    /// of frame> code=<code> a11y=\"<accessibility>\"" (`code` is the host's last action code). Cost: O(n).
    public func probe(code: String) -> String {
        "PROBE session \(name) core=\(core.prefix(12)) frame=\(frame.prefix(12)) code=\(code) a11y=\"\(accessibility)\""
    }
}

extension SessionTranscript {
    /// How the written transcript is named in "PROBE session-transcript written=<…> checkpoints=<n>".
    public enum WrittenName: Sendable, Equatable {
        /// The file name alone (Prism, Ripple).
        case fileName
        /// The full path (Helix).
        case path
    }

    /// What happens when the pinned transcript cannot be loaded.
    public enum LoadFailure: Sendable, Equatable {
        /// Record "<error>" (any load error) and return without throwing (Prism).
        case recordAndReturn
        /// A missing fixture records "Fixtures/session-transcript.json is not in the test bundle" and throws
        /// `CocoaError(.fileNoSuchFile)`; any other error is rethrown (Ripple, Helix).
        case recordMissingAndThrow
    }

    /// The note Prism and Ripple record after writing: "session-transcript.json was written (VC_WRITE_GOLDENS=1);
    /// run again without it to compare". Cost: O(1).
    public static var writtenNote: String {
        "\(RegressionFixtures.sessionTranscriptName).json was written (\(RegressionFixtures.writeGoldensKey)=1); "
            + "run again without it to compare"
    }

    /// The shared tail of the games' session tests. Writing (`writing` true): writes `SessionTranscript(checkpoints:
    /// session)` to `fixture` with `RegressionFixtures.write`, logs "PROBE session-transcript written=<name>
    /// checkpoints=<n>" (`writtenName`), then records `writtenNote` when `failAfterWriting` (Prism, Ripple; Helix
    /// passes false); `pinned` is not called. Comparing: calls `pinned` once (the games pass
    /// `{ try RegressionFixtures.pinnedTranscript(bundle: Bundle.module) }`), handles a load error per `loadFailure`,
    /// then records every `differences(session, pinned:names:)` text. Every issue goes to `record` in the games'
    /// order (the caller passes `{ Issue.record(Comment(rawValue: $0)) }`). Throws the write's error, and the load
    /// error per `loadFailure`. Deterministic for equal inputs; cost O(c) plus one file read or write.
    public static func checkOrWrite(_ session: [SessionCheckpoint], names: [String], fixture: URL,
                                    writing: Bool = RegressionFixtures.writingGoldens,
                                    writtenName: WrittenName, failAfterWriting: Bool, loadFailure: LoadFailure,
                                    pinned: () throws -> SessionTranscript,
                                    record: (String) -> Void,
                                    log: (String) -> Void = { print($0) }) throws {
        if writing {
            try RegressionFixtures.write(SessionTranscript(checkpoints: session), to: fixture)
            let written: String = writtenName == .fileName ? fixture.lastPathComponent : fixture.path
            log("PROBE session-transcript written=\(written) checkpoints=\(session.count)")
            if failAfterWriting { record(writtenNote) }
            return
        }
        let transcript: SessionTranscript
        do {
            transcript = try pinned()
        } catch {
            switch loadFailure {
            case .recordAndReturn:
                record("\(error)")
                return
            case .recordMissingAndThrow:
                if let missing = error as? RegressionFixtureError {
                    record(missing.description)
                    throw CocoaError(.fileNoSuchFile)
                }
                throw error
            }
        }
        for difference in differences(session, pinned: transcript, names: names) {
            record(difference)
        }
    }
}
