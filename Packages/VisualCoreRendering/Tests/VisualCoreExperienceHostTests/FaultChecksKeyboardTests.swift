// FaultChecksKeyboardTests — feature R03-G06-10 T-R03G0610-004 (agent C) (FR-R03G0610-012; research R2, lift S7).
// Proves `FaultChecks.key(for:in:resolve:)`, `FaultChecks.keyboardHandoff` and `KeyboardHandoff` on the kit
// presenter of `ExperienceShellKitTests` and a test key table (→ "up", Return "apply") whose commands move a pending
// step and deliver it through an `ExperiencePortForwarder` as "move [step, 0]": the passing path records nothing and
// closes the shell, a handoff that sends nothing is recorded with the games' texts (the unit and the reference
// named), a missing or unresolved key throws the games' text, the default search takes the last matching key, and a
// game's own lookup replaces it. Seed 0; one small frame per check; no sleep, no clock.
#if os(iOS)
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreRendering
import VisualCoreTestSupport

/// The commands of the test key table (test only).
enum KeyboardTestCommand: Equatable {
    case up
    case apply
    case missing
}

/// The target of the test key commands; never called (test only).
final class KeyboardTestTarget: NSObject {
    @objc func press(_ sender: UIKeyCommand) {}
}

/// A view stand-in with a pending step: "up" sets it to -1, "apply" delivers it through the forwarder (test only).
@MainActor
final class KeyboardTestView {
    /// The commands performed, in order.
    private(set) var performed: [KeyboardTestCommand] = []
    /// Whether "apply" delivers (false: the keys send nothing).
    var delivers: Bool = true
    private var pending: Int = 0
    private let forwarder: ExperiencePortForwarder<Int>

    init(forwarder: ExperiencePortForwarder<Int>) {
        self.forwarder = forwarder
    }

    func perform(_ command: KeyboardTestCommand) {
        performed.append(command)
        switch command {
        case .up: pending = -1
        case .apply: if delivers { forwarder.deliver([pending]) }
        case .missing: break
        }
    }
}

@Suite(.serialized) @MainActor struct FaultChecksKeyboardTests {
    typealias Kit = ExperienceShellKit<KitPresenter>
    typealias Shell = ExperienceShell<KitPresenter>

    /// The control the keys stand for: the marker one step left.
    static let move: Kit.Control = (control: "move", values: [-1, 0])

    /// A key command for `input`.
    static func key(_ input: String) -> UIKeyCommand {
        UIKeyCommand(input: input, modifierFlags: [], action: #selector(KeyboardTestTarget.press(_:)))
    }

    /// The test key table: → then Return.
    static let table: [UIKeyCommand] = [key(UIKeyCommand.inputRightArrow), key("\r")]

    /// → is "up", Return is "apply", any other key nil.
    static func resolve(_ key: UIKeyCommand) -> KeyboardTestCommand? {
        switch key.input {
        case UIKeyCommand.inputRightArrow: return .up
        case "\r": return .apply
        default: return nil
        }
    }

    /// A kit over `KitPresenter` whose issues go to `log`.
    func makeKit(_ log: KitIssueLog) -> Kit {
        Kit(id: SampleExperience.id, name: "SampleExperience", levelID: { _ in "sample-1" }, record: { log.add($0) },
            make: { (id: ExperienceID, reduceMotion: Bool, _: Bool) -> Shell in
                ExperienceShell(id: id, presenter: KitPresenter(reduceMotion: reduceMotion))
            })
    }

    /// A forwarder to `shell`'s port that turns a step into "move [step, 0]".
    static func forwarder(_ shell: Shell) -> ExperiencePortForwarder<Int> {
        ExperiencePortForwarder(port: shell.port, map: { (step: Int) -> ExperiencePortForwarder<Int>.Control in
            (control: "move", values: [Double(step), 0])
        })
    }

    @Test func theDefaultSearchTakesTheLastMatchingKey() {
        let first: UIKeyCommand = Self.key(UIKeyCommand.inputRightArrow)
        let second: UIKeyCommand = Self.key(UIKeyCommand.inputRightArrow)
        let keys: [UIKeyCommand] = [first, Self.key("\r"), second]
        #expect(FaultChecks.key(for: KeyboardTestCommand.up, in: keys, resolve: Self.resolve) === second)
        #expect(FaultChecks.key(for: KeyboardTestCommand.missing, in: keys, resolve: Self.resolve) == nil)
    }

    @Test func theHandoffPassesWhenTheKeysSendTheControl() async throws {
        let log: KitIssueLog = KitIssueLog()
        let kit: Kit = makeKit(log)
        var opened: Shell?
        var view: KeyboardTestView?
        var forwarder: ExperiencePortForwarder<Int>?
        try await FaultChecks.keyboardHandoff(kit, resolve: Self.resolve, focus: { (shell: Shell) in
            opened = shell
            let made: ExperiencePortForwarder<Int> = Self.forwarder(shell)
            let test: KeyboardTestView = KeyboardTestView(forwarder: made)
            forwarder = made
            view = test
            return KeyboardHandoff(forwarder: made, keys: Self.table, commands: [.up, .apply], control: Self.move,
                                   perform: { test.perform($0) })
        })
        #expect(log.texts == [])
        #expect(view?.performed == [.up, .apply], "the wanted commands in order")
        #expect(forwarder?.sent == ["move [-1.0, 0.0]"])
        #expect(opened?.state == .inactive, "the body closes the shell")
    }

    @Test func aHandoffThatSendsNothingIsRecordedWithTheGamesTexts() async throws {
        let log: KitIssueLog = KitIssueLog()
        try await FaultChecks.keyboardHandoff(makeKit(log), resolve: Self.resolve, focus: { (shell: Shell) in
            let made: ExperiencePortForwarder<Int> = Self.forwarder(shell)
            let test: KeyboardTestView = KeyboardTestView(forwarder: made)
            test.delivers = false
            return KeyboardHandoff(forwarder: made, keys: Self.table, commands: [.up, .apply], control: Self.move,
                                   perform: { test.perform($0) })
        })
        #expect(log.texts == ["sent []", "results []", "the key turn differs from move"])

        let named: KitIssueLog = KitIssueLog()
        try await FaultChecks.keyboardHandoff(makeKit(named), unit: "tune", resolve: Self.resolve,
                                              focus: { (shell: Shell) in
            KeyboardHandoff(forwarder: Self.forwarder(shell), keys: Self.table, commands: [.up],
                            control: Self.move, reference: "dial.turn [0, 1]", perform: { _ in })
        })
        #expect(named.texts == ["sent []", "results []", "the key tune differs from dial.turn [0, 1]"])
    }

    @Test func aMissingOrUnresolvedKeyThrowsTheGamesText() async throws {
        let log: KitIssueLog = KitIssueLog()
        var performed: [KeyboardTestCommand] = []
        await #expect(throws: ExperienceShellKitFailure("the key table has missing")) {
            try await FaultChecks.keyboardHandoff(makeKit(log), resolve: Self.resolve, focus: { (shell: Shell) in
                KeyboardHandoff(forwarder: Self.forwarder(shell), keys: Self.table, commands: [.up, .missing],
                                control: Self.move, perform: { performed.append($0) })
            })
        }
        #expect(performed == [.up], "the keys before the missing one were pressed")

        await #expect(throws: ExperienceShellKitFailure("the key for up resolves to no command")) {
            try await FaultChecks.keyboardHandoff(makeKit(log), resolve: Self.resolve,
                                                  lookup: { (_: KeyboardTestCommand, _: [UIKeyCommand]) in
                                                      Self.key("x")
                                                  },
                                                  focus: { (shell: Shell) in
                KeyboardHandoff(forwarder: Self.forwarder(shell), keys: Self.table, commands: [.up],
                                control: Self.move, perform: { _ in })
            })
        }
        #expect(log.texts == [])
    }

    @Test func aGamesOwnLookupReplacesTheDefaultSearch() async throws {
        let log: KitIssueLog = KitIssueLog()
        var asked: [KeyboardTestCommand] = []
        try await FaultChecks.keyboardHandoff(makeKit(log), resolve: Self.resolve,
                                              lookup: { (command: KeyboardTestCommand, keys: [UIKeyCommand]) in
                                                  asked.append(command)
                                                  return keys.first { Self.resolve($0) == command }
                                              },
                                              focus: { (shell: Shell) in
            let made: ExperiencePortForwarder<Int> = Self.forwarder(shell)
            let test: KeyboardTestView = KeyboardTestView(forwarder: made)
            return KeyboardHandoff(forwarder: made, keys: Self.table, commands: [.up, .apply], control: Self.move,
                                   perform: { test.perform($0) })
        })
        #expect(log.texts == [])
        #expect(asked == [.up, .apply])
    }
}
#endif
