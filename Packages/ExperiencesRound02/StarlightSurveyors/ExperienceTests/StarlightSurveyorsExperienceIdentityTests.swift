// StarlightSurveyorsExperienceIdentityTests — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-005, 007,
// 008, 010; clarifications Q4, Q5). The experience's id is the catalog id; the registry's factory
// (`make(id:storage:reduceMotion:reduceFlashing:)`, which does not depend on the registration) builds a shell around
// the presenter with the accessibility settings passed through, as does the tests' factory; the controls are the eight
// declared actions in order; the registration facts hold (100 certified levels, schema 1, the tiers level-0 ...
// level-2, the palette #03050C, #10162B, #E9E4F7, #D4A443, #0B1022); the presenter's quality levels equal the names of
// the Core's `qualityProfile`; the presenter holds no GPU object and no snapshot before setup; Reduce Motion stills the
// scene (`motion` 0) and Reduce Flashing caps the glow; the presenter declares its two frame probes (the upper backdrop
// corners) once a frame was drawn; the feature's seed 2_543 opens level 44; the panel shows Turn buttons for the
// level's turnable gimbals only and the text line in the kernel's words; and a refused action is named in words with
// or without the engine's `action.rule.` prefix. iOS only, as the target. Feature 545 (R02-G25-05) T-R02G2505-004
// (clarification Q5): thirteen declared actions (`level.select`, `mode.daily`, `mode.practice`, `mode.campaign`,
// `tutorial.dismiss` added), schema 2 and digest v2, and the tutorial line is the Core's step text. Feature 547
// (R02-G25-07) T-R02G2507-003 (clarification Q5): seventeen declared actions (`replay.start`, `replay.step`,
// `replay.stop`, `settings.sound` added), schema 3 and digest v3. Feature 547 (R02-G25-07) T-R02G2507-006: the
// replay refusal codes (`r02-g25.no-replay`, `r02-g25.replay-end`, `r02-g25.replay`) are named in words too, and the
// mirror's mode name of a replay is "replay".
#if os(iOS)
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost

/// The identity, factory and panel tests of Starlight Surveyors' experience.
@MainActor
@Suite(.serialized) struct StarlightSurveyorsExperienceIdentityTests {
    /// The experience's id is the catalog id.
    @Test func theIdIsTheCatalogId() {
        #expect(StarlightSurveyorsExperience.id?.rawValue == "r02-g25.starlight-surveyors")
        #expect(StarlightSurveyorsExperienceCore.experienceID == "r02-g25.starlight-surveyors")
    }

    /// The registration's content facts: 100 certified levels, schema 3 (feature 547), three tiers, the five-colour
    /// palette.
    @Test func theRegistrationFactsHold() {
        #expect(StarlightSurveyorsExperienceCore.levelNumbers == 1...100)
        #expect(StarlightSurveyorsExperienceCore.certifiedCandidates.count == 100)
        #expect(StarlightSurveyorsExperienceCore.schemaVersion == 3)
        #expect(StarlightSurveyorsExperienceCore.digestDomain == "r02-g25.starlight-surveyors.v3")
        var names: [String] = []
        for level in StarlightSurveyorsExperienceCore.qualityProfile.levels { names.append(level.name) }
        #expect(names == ["level-0", "level-1", "level-2"])
        #expect(StarlightSurveyorsExperienceCore.qualityTiers == 3)
        #expect(StarlightSurveyorsPalette.hex == ["#03050C", "#10162B", "#E9E4F7", "#D4A443", "#0B1022"])
    }

    /// The controls are the declared actions in order, with the declared axis and step ranges.
    @Test func theControlsAreTheDeclaredActions() {
        var ids: [String] = []
        for control in StarlightSurveyorsExperienceCore.controls { ids.append(control.id) }
        #expect(ids == StarlightSurveyorsExperienceCore.actionIDs)
        #expect(ids == ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock", "alignment.commit",
                        "play.undo", "play.redo", "level.next", "level.select", "mode.daily", "mode.practice",
                        "mode.campaign", "tutorial.dismiss", "replay.start", "replay.step", "replay.stop",
                        "settings.sound"])
        #expect(StarlightSurveyorsExperienceCore.axisRange == 0...2)
        #expect(StarlightSurveyorsExperienceCore.stepRange == -1...1)
    }

    /// The presenter's quality levels are as many as the Core's `qualityTiers` and equal the names of its
    /// `qualityProfile`.
    @Test func thePresentersQualityLevelsEqualTheCoresProfile() throws {
        let id: ExperienceID = try #require(StarlightSurveyorsExperience.id)
        let shell: ExperienceShell<StarlightSurveyorsPresenter> = StarlightSurveyorsExperience.make(id: id)
        #expect(shell.qualityProfile.count == StarlightSurveyorsExperienceCore.qualityTiers)
        #expect(shell.presenter.qualityLevels.count == StarlightSurveyorsExperienceCore.qualityTiers)
        var names: [String] = []
        for level in shell.qualityProfile.levels { names.append(level.name) }
        var coreNames: [String] = []
        for level in StarlightSurveyorsExperienceCore.qualityProfile.levels { coreNames.append(level.name) }
        var tierNames: [String] = []
        for tier in StarlightSurveyorsTier.all { tierNames.append(tier.name) }
        #expect(names == coreNames)
        #expect(shell.presenter.qualityLevels == coreNames)
        #expect(coreNames == tierNames)
    }

    /// The registry's factory builds the experience without any registration, with the Core's quality levels, and
    /// passes the settings through.
    @Test func theRegistryFactoryBuildsTheExperience() throws {
        let id: ExperienceID = try #require(StarlightSurveyorsExperience.id)
        let name: String = "starlight-surveyors-identity-tests"
        let root: URL = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        let defaults: UserDefaults = try #require(UserDefaults(suiteName: name))
        defer {
            try? FileManager.default.removeItem(at: root)
            defaults.removePersistentDomain(forName: name)
        }
        let storage = ExperienceStorage(id: id, root: root, defaults: defaults)
        let experience: any Experience = StarlightSurveyorsExperience.make(id: id, storage: storage,
                                                                           reduceMotion: true, reduceFlashing: false)
        #expect(experience.id == id)
        #expect(experience.qualityProfile.count == StarlightSurveyorsExperienceCore.qualityTiers)
        let shell = try #require(experience as? ExperienceShell<StarlightSurveyorsPresenter>)
        #expect(shell.presenter.reduceMotion)
        #expect(!shell.presenter.reduceFlashing)
        #expect(experience.frameProbes.isEmpty, "no probes before a frame")
    }

    /// The tests' factory passes the accessibility settings through to the scene; nothing is built or drawn before
    /// setup.
    @Test func theFactoryBuildsAShellAroundThePresenter() throws {
        let id: ExperienceID = try #require(StarlightSurveyorsExperience.id)
        let shell: ExperienceShell<StarlightSurveyorsPresenter> =
            StarlightSurveyorsExperience.make(id: id, reduceMotion: true, reduceFlashing: true)
        #expect(shell.id == id)
        #expect(shell.presenter.reduceMotion && shell.presenter.reduceFlashing)
        #expect(shell.presenter.scene.reducedMotion && shell.presenter.scene.reducedFlash)
        #expect(shell.presenter.scene.motion == 0)
        #expect(shell.presenter.scene.glowLimit == StarlightSurveyorsInstrumentScene.glowGainCap)
        #expect(shell.presenter.tierLog.isEmpty)
        #expect(shell.presenter.lastSnapshot == nil)
        #expect(shell.presenter.crystalStart == nil)
        #expect(shell.presenter.fallbackReason == nil)
        #expect(shell.presenter.scene.liveObjectCount == 0, "no GPU object before setup")
        let scene: StarlightSurveyorsInstrumentScene = shell.presenter.scene
        #expect(scene.instrumentBuilds == 0 && scene.spriteBuilds == 0 && scene.glowBuilds == 0)
        let plain: ExperienceShell<StarlightSurveyorsPresenter> = StarlightSurveyorsExperience.make(id: id)
        #expect(!plain.presenter.reduceMotion && !plain.presenter.reduceFlashing)
        #expect(plain.presenter.scene.motion == 1)
        #expect(plain.presenter.scene.glowLimit == StarlightSurveyorsInstrumentScene.standardGlowLimit)
    }

    /// No frame probe before a frame; after one, the two upper backdrop corners, dark, through the shell as well.
    @Test func theProbesAreDeclaredAfterAFrame() async throws {
        let id: ExperienceID = try #require(StarlightSurveyorsExperience.id)
        let fresh: ExperienceShell<StarlightSurveyorsPresenter> = StarlightSurveyorsExperience.make(id: id)
        let opening: StarlightSurveyorsExperienceCore = try StarlightSurveyorsExperienceCore.opening(number: 1)
        #expect(fresh.presenter.probes(opening).isEmpty, "no probe before a frame")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: 0)
        let probes: [FrameProbe] = shell.presenter.probes(try StarlightSurveyorsTest.core(shell))
        var names: [String] = []
        var points: [[Double]] = []
        for probe in probes {
            names.append(probe.name)
            points.append([probe.x, probe.y])
            #expect(probe.expected == FrameColorClass.dark.rawValue, "\(probe.name)")
        }
        #expect(names == ["backdrop-top-left", "backdrop-top-right"])
        #expect(points == [[0.02, 0.02], [0.98, 0.02]])
        #expect(shell.frameProbes == probes, "the shell hands out the presenter's probes")
    }

    /// The feature's seed 2_543 opens certified level 44, and the mirror follows it: the level, the budget, the text
    /// line in the kernel's words and the status "Ready".
    @Test func theFeatureSeedOpensLevelFortyFour() async throws {
        #expect(StarlightSurveyorsExperienceCore.levelNumber(forSeed: StarlightSurveyorsTest.featureSeed) == 44)
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await StarlightSurveyorsTest.open(session, seed: StarlightSurveyorsTest.featureSeed)
        let core: StarlightSurveyorsExperienceCore = try StarlightSurveyorsTest.core(shell)
        #expect(core.levelNumber == 44)
        #expect(core.play.stage == .playing, "the tutorial is dismissed")
        let text: String = shell.presenter.describe(core)
        #expect(text.hasPrefix("Starlight Surveyors level 44. "), "\(text)")
        let mirror: StarlightSurveyorsMirror = shell.presenter.mirror
        #expect(mirror.levelNumber == 44)
        #expect(mirror.budget == core.play.level.budget)
        #expect(mirror.actionsLeft == core.play.actionsLeft)
        #expect(mirror.status == "Ready")
        #expect(!mirror.textLine.isEmpty)
        #expect(mirror.textLine == StarlightSurveyorsMirror.lineText(core.play))
        // Feature 545: the tutorial line is the Core's step text (none once the step is done; level 44 has none).
        #expect(mirror.tutorialText == (core.tutorial == .done ? nil : core.tutorial.text))
        #expect(shell.presenter.lastSnapshot?.levelNumber == 44)
    }

    /// The panel's turn rows are the level's turnable gimbals only; the labels name the pose, the locks and the next
    /// checkpoint's pairs in the kernel's words.
    @Test func thePanelShowsOnlyTheTurnableGimbals() throws {
        for number in [1, 21, 41, 61, 81] {
            let core: StarlightSurveyorsExperienceCore = try StarlightSurveyorsExperienceCore.opening(number: number)
            let mirror = StarlightSurveyorsMirror()
            #expect(mirror.turnableAxes.isEmpty, "no play followed")
            mirror.follow(core.play)
            let level: StarlightSurveyorsLevel = core.play.level
            var expected: [Int] = []
            for axis in level.turnable { expected.append(axis.rawValue) }
            #expect(mirror.turnableAxes == expected.sorted(), "level \(number)")
            #expect(!mirror.turnableAxes.isEmpty && mirror.turnableAxes.count <= 3)
            for axis in mirror.turnableAxes {
                let gimbal: StarlightSurveyorsAxis = try #require(StarlightSurveyorsAxis(rawValue: axis))
                #expect(mirror.angle(axis) == core.play.pose.angle(gimbal))
                #expect(["X", "Y", "Z"].contains(StarlightSurveyorsMirror.axisName(axis)))
            }
            #expect(mirror.poseLabel == core.play.pose.words)
            #expect(mirror.lockLabel == "0 of \(level.checkpoints.count) checkpoints locked", "\(mirror.lockLabel)")
            var words: [String] = []
            for pair in core.play.report.preview?.pairs ?? [] { words.append(level.pairDescription(pair)) }
            #expect(!words.isEmpty, "level \(number): the first checkpoint is previewed")
            #expect(mirror.textLine.hasPrefix(words.joined(separator: "; ")), "\(mirror.textLine)")
        }
    }

    /// A refused action's code is named in words with or without the engine's `action.rule.` prefix (the replay codes
    /// since feature 547).
    @Test func refusalsAreNamedInWords() {
        let codes: [String] = ["r02-g25.stage", "r02-g25.action", "r02-g25.budget",
                               StarlightSurveyorsExperienceRule.step, StarlightSurveyorsExperienceRule.notWhole,
                               StarlightSurveyorsExperienceRule.noReplay, StarlightSurveyorsExperienceRule.replayEnd,
                               StarlightSurveyorsExperienceRule.replay]
        let fallback: String = StarlightSurveyorsMirror.refusalText(code: "unknown")
        for code in codes {
            let bare: String = StarlightSurveyorsMirror.refusalText(code: code)
            #expect(bare != fallback, "\(code) has its own words")
            let prefixed: String = StarlightSurveyorsMirror.refusalText(code: "action.rule." + code)
            #expect(prefixed == bare, "\(code) with the prefix")
        }
        #expect(StarlightSurveyorsExperienceRule.notWhole == "r02-g25.not-whole")
        #expect(StarlightSurveyorsExperienceRule.step == "r02-g25.step")
        #expect(StarlightSurveyorsExperienceRule.noReplay == "r02-g25.no-replay")
        #expect(StarlightSurveyorsExperienceRule.replayEnd == "r02-g25.replay-end")
        #expect(StarlightSurveyorsExperienceRule.replay == "r02-g25.replay")
        #expect(StarlightSurveyorsMirror.modeName(.replay(level: 7)) == "replay")
    }
}
#endif
