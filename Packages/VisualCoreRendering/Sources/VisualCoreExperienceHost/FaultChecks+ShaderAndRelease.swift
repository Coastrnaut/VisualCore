// FaultChecks+ShaderAndRelease — feature R03-G05-10 T-R03G0510-031, T-R03G0510-032 (convergence round 1;
// FR-R03G0510-012; research R2). Two more fault bodies the round-three games repeated word for word: F013/F038, the
// shader-variant fallback and its retry on a new context (Ripple Clockwork, Prism Symphony, Harmonic Archipelago,
// Color Alchemy Spires), and F019/F044, the two-finger release (all five round-three games). A game keeps building
// its own lit drawing and its own one-pointer gesture; the checks are shared. Issues go to the kit's `record`; no
// test framework is imported. No sleep, no clock, no random source.
import Foundation
import VisualCoreExperience
import VisualCoreRendering
import VisualCoreMath
import VisualCoreScenes
// Test support: compiled only in debug and automation builds (FrameChecks is), never in Release.
#if DEBUG || VISUALCORE_AUTOMATION

extension FaultChecks {
    // MARK: - F013/F038 shader variant compile failure

    /// F013/F038: a lit drawing whose program setup is refused (`failSetup(drawing, true)`) reports a typed reason,
    /// keeps no lit part and still draws its unlit fallback, non-blank, with no host error; with the refusal lifted,
    /// a recreated context is a new attempt at the lit path: no reason, lit parts back, a non-blank frame; closing
    /// the host leaves no lit part and no leaked GL object. The drawing is the game's own, built at the game's input
    /// level; `gpuParts` reads its live lit parts. Prints "PROBE fault-shader reason=<reason>" once.
    ///
    /// Cost: two small frames and one context. Deterministic.
    public static func shaderFallbackAndRetry<P, Drawing: RenderScene & LitFallbackReporting>(
        _ kit: ExperienceShellKit<P>, drawing: Drawing, gpuParts: (Drawing) -> Int,
        failSetup: (Drawing, Bool) -> Void) throws {
        failSetup(drawing, true)
        let host: RenderHost = try RenderHost(scene: drawing)
        let failed: StillImage = try kit.still(host)
        kit.expect(drawing.fallbackReason != nil, "a refused program reports a typed reason")
        kit.expect(gpuParts(drawing) == 0, "no lit part survives the failure")
        kit.expect(kit.nonBlank(failed), "the unlit fallback draws the scene")
        kit.expect(host.lastError == nil, "the host keeps drawing: \(String(describing: host.lastError))")
        print("PROBE fault-shader reason=\(drawing.fallbackReason ?? "nil")")

        // Retry: a new context is a new attempt at the lit path.
        failSetup(drawing, false)
        host.recreateContext()
        let retried: StillImage = try kit.still(host)
        kit.expect(drawing.fallbackReason == nil, "retry: \(drawing.fallbackReason ?? "")")
        kit.expect(gpuParts(drawing) > 0, "retry built the lit parts")
        kit.expect(kit.nonBlank(retried), "the retried frame is blank")
        host.destroy()
        kit.expect(gpuParts(drawing) == 0, "\(gpuParts(drawing)) lit parts after close")
        kit.expect(host.resources.stats.leaked == 0, "leaked GL objects")
    }

    // MARK: - F019/F044 two-finger release

    /// The pointer events of F019/F044: the first event of `gesture` (pointer 1), pointer 2 beginning at `second`
    /// at `secondBegan`, the rest of `gesture` but its last event, then both pointers ending on the last event's
    /// timestamp (pointer 1 at the last event's location). `gesture` has at least two events. Cost: O(n).
    public static func twoFingerEvents(_ gesture: [PointerEvent], second: Vec2,
                                       secondBegan: Double) -> [PointerEvent] {
        guard let first = gesture.first, let last = gesture.last, gesture.count >= 2 else { return gesture }
        var events: [PointerEvent] = [first, PointerEvent(id: 2, phase: .began, location: second,
                                                          timestamp: secondBegan)]
        for index in 1..<(gesture.count - 1) { events.append(gesture[index]) }
        events.append(PointerEvent(id: 1, phase: .ended, location: last.location, timestamp: last.timestamp))
        events.append(PointerEvent(id: 2, phase: .ended, location: second, timestamp: last.timestamp))
        return events
    }

    /// F019/F044: a one-pointer `gesture` (pointer 1) with pointer 2 resting at `second` (began at `secondBegan`),
    /// both ending on the same timestamp, is accepted exactly as the game's pure interaction counts it (`pure`) and
    /// at most once; the two ends repeated add nothing (`repeatedText` names the game's unit) and keep the digest.
    /// `pointer` feeds events to the shell and returns the accepted actions. Opens and closes its own shell.
    ///
    /// Cost: one small frame and the gesture's events twice. Deterministic.
    public static func twoFingerRelease<P>(_ kit: ExperienceShellKit<P>, gesture: [PointerEvent], second: Vec2,
                                           secondBegan: Double, pure: ([PointerEvent]) -> Int,
                                           pointer: (ExperienceShell<P>, [PointerEvent]) -> Int,
                                           repeatedText: String = "repeated ends added an action") async throws {
        guard gesture.count >= 2, let last = gesture.last else {
            throw ExperienceShellKitFailure("F019: a gesture of at least two events")
        }
        let shell: ExperienceShell<P> = try await kit.open()
        let host: RenderHost = try kit.offscreenHost(shell)
        _ = try kit.still(host)

        let events: [PointerEvent] = twoFingerEvents(gesture, second: second, secondBegan: secondBegan)
        let expected: Int = pure(events)
        let accepted: Int = pointer(shell, events)
        kit.expect(accepted == expected && accepted <= 1, "two-finger release: \(accepted) accepted, pure \(expected)")

        let digest: String = try kit.digest(shell)
        let repeated: [PointerEvent] = [
            PointerEvent(id: 1, phase: .ended, location: last.location, timestamp: last.timestamp),
            PointerEvent(id: 2, phase: .ended, location: second, timestamp: last.timestamp)]
        kit.expect(pointer(shell, repeated) == 0, repeatedText)
        kit.expect(try kit.digest(shell) == digest, "repeated ends changed the digest")
        try kit.close(shell, host, label: "F019")
    }
}
#endif
