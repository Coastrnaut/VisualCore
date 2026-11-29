// CrystalQuarryExperienceIdentityTests — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-005, 007, 008, 010;
// clarifications Q4, Q5). The experience's id is the catalog id; the registry's factory
// (`make(id:storage:reduceMotion:reduceFlashing:)`, which does not depend on the registration) builds a shell around
// the presenter with the accessibility settings passed through, as does the tests' factory; the controls are the ten
// declared actions in order; the registration facts hold (100 certified levels, schema 1, the tiers level-0 ...
// level-2, the palette #05070B, #2B2F36, #2BD98B, #FF4F7B, #141821); the presenter's quality levels equal the names of
// the Core's `qualityProfile`; the presenter holds no GPU object and no snapshot before setup; Reduce Motion stills the
// scene (`motion` 0) and Reduce Flashing caps the glow; the presenter declares its two frame probes (the upper
// backdrop corners) once a frame was drawn; the feature's seed 2_533 opens level 34; the panel's cursor and plane stay
// inside the level's ranges; and a refused action is named in words with or without the engine's `action.rule.`
// prefix. iOS only, as the target. Feature 535 (R02-G24-05) T-R02G2405-004 (clarification Q5): fifteen declared
// actions (`level.select`, `mode.daily`, `mode.practice`, `mode.campaign`, `tutorial.dismiss` added) and schema 2.
// Feature 537 (R02-G24-07) T-R02G2407-003 (clarification Q5): nineteen declared actions (`replay.start`, `replay.step`,
// `replay.stop`, `settings.sound` added) and schema 3. Feature 537 (R02-G24-07) T-R02G2407-006: the replay refusal
// codes (`r02-g24.no-replay`, `r02-g24.replay-end`, `r02-g24.replay`) are named in words too.
#if os(iOS)
import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost

/// The identity, factory and panel tests of Crystal Quarry's experience.
@MainActor
@Suite(.serialized) struct CrystalQuarryExperienceIdentityTests {
    /// The experience's id is the catalog id.
    @Test func theIdIsTheCatalogId() {
        #expect(CrystalQuarryExperience.id?.rawValue == "r02-g24.crystal-quarry")
        #expect(CrystalQuarryExperienceCore.experienceID == "r02-g24.crystal-quarry")
    }

    /// The registration's content facts: 100 certified levels, schema 3 (feature 537), three tiers, the five-colour
    /// palette.
    @Test func theRegistrationFactsHold() {
        #expect(CrystalQuarryExperienceCore.levelNumbers == 1...100)
        #expect(CrystalQuarryExperienceCore.certifiedCandidates.count == 100)
        #expect(CrystalQuarryExperienceCore.schemaVersion == 3)
        var names: [String] = []
        for level in CrystalQuarryExperienceCore.qualityProfile.levels { names.append(level.name) }
        #expect(names == ["level-0", "level-1", "level-2"])
        #expect(CrystalQuarryExperienceCore.qualityTiers == 3)
        #expect(CrystalQuarryPalette.hex == ["#05070B", "#2B2F36", "#2BD98B", "#FF4F7B", "#141821"])
    }

    /// The controls are the declared actions in order.
    @Test func theControlsAreTheDeclaredActions() {
        var ids: [String] = []
        for control in CrystalQuarryExperienceCore.controls { ids.append(control.id) }
        #expect(ids == CrystalQuarryExperienceCore.actionIDs)
        #expect(ids == ["plane.select", "plane.rotate", "cell.split", "plan.unsplit", "cell.lift", "cell.unlift",
                        "quarry.commit", "play.undo", "play.redo", "level.next", "level.select", "mode.daily",
                        "mode.practice", "mode.campaign", "tutorial.dismiss", "replay.start", "replay.step",
                        "replay.stop", "settings.sound"])
    }

    /// The presenter's quality levels are as many as the Core's `qualityTiers` and equal the names of its
    /// `qualityProfile`.
    @Test func thePresentersQualityLevelsEqualTheCoresProfile() throws {
        let id: ExperienceID = try #require(CrystalQuarryExperience.id)
        let shell: ExperienceShell<CrystalQuarryPresenter> = CrystalQuarryExperience.make(id: id)
        #expect(shell.qualityProfile.count == CrystalQuarryExperienceCore.qualityTiers)
        #expect(shell.presenter.qualityLevels.count == CrystalQuarryExperienceCore.qualityTiers)
        var names: [String] = []
        for level in shell.qualityProfile.levels { names.append(level.name) }
        var coreNames: [String] = []
        for level in CrystalQuarryExperienceCore.qualityProfile.levels { coreNames.append(level.name) }
        var tierNames: [String] = []
        for tier in CrystalQuarryTier.all { tierNames.append(tier.name) }
        #expect(names == coreNames)
        #expect(shell.presenter.qualityLevels == coreNames)
        #expect(coreNames == tierNames)
    }

    /// The registry's factory builds the experience without any registration, with the Core's quality levels, and
    /// passes the settings through.
    @Test func theRegistryFactoryBuildsTheExperience() throws {
        let id: ExperienceID = try #require(CrystalQuarryExperience.id)
        let name: String = "crystal-quarry-identity-tests"
        let root: URL = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        let defaults: UserDefaults = try #require(UserDefaults(suiteName: name))
        defer {
            try? FileManager.default.removeItem(at: root)
            defaults.removePersistentDomain(forName: name)
        }
        let storage = ExperienceStorage(id: id, root: root, defaults: defaults)
        let experience: any Experience = CrystalQuarryExperience.make(id: id, storage: storage, reduceMotion: true,
                                                                      reduceFlashing: false)
        #expect(experience.id == id)
        #expect(experience.qualityProfile.count == CrystalQuarryExperienceCore.qualityTiers)
        let shell = try #require(experience as? ExperienceShell<CrystalQuarryPresenter>)
        #expect(shell.presenter.reduceMotion)
        #expect(!shell.presenter.reduceFlashing)
        #expect(experience.frameProbes.isEmpty, "no probes before a frame")
    }

    /// The tests' factory passes the accessibility settings through to the scene; nothing is built or drawn before
    /// setup.
    @Test func theFactoryBuildsAShellAroundThePresenter() throws {
        let id: ExperienceID = try #require(CrystalQuarryExperience.id)
        let shell: ExperienceShell<CrystalQuarryPresenter> =
            CrystalQuarryExperience.make(id: id, reduceMotion: true, reduceFlashing: true)
        #expect(shell.id == id)
        #expect(shell.presenter.reduceMotion && shell.presenter.reduceFlashing)
        #expect(shell.presenter.scene.reducedMotion && shell.presenter.scene.reducedFlash)
        #expect(shell.presenter.scene.motion == 0)
        #expect(shell.presenter.scene.glowLimit == CrystalQuarryBoardScene.glowGainCap)
        #expect(shell.presenter.tierLog.isEmpty)
        #expect(shell.presenter.lastSnapshot == nil)
        #expect(shell.presenter.liftStart == nil)
        #expect(shell.presenter.fallbackReason == nil)
        #expect(shell.presenter.scene.liveObjectCount == 0, "no GPU object before setup")
        #expect(shell.presenter.scene.boardBuilds == 0 && shell.presenter.scene.glowBuilds == 0)
        let plain: ExperienceShell<CrystalQuarryPresenter> = CrystalQuarryExperience.make(id: id)
        #expect(!plain.presenter.reduceMotion && !plain.presenter.reduceFlashing)
        #expect(plain.presenter.scene.motion == 1)
        #expect(plain.presenter.scene.glowLimit == CrystalQuarryBoardScene.standardGlowLimit)
    }

    /// No frame probe before a frame; after one, the two upper backdrop corners, dark, through the shell as well.
    @Test func theProbesAreDeclaredAfterAFrame() async throws {
        let id: ExperienceID = try #require(CrystalQuarryExperience.id)
        let fresh: ExperienceShell<CrystalQuarryPresenter> = CrystalQuarryExperience.make(id: id)
        let opening: CrystalQuarryExperienceCore = try CrystalQuarryExperienceCore.opening(number: 1)
        #expect(fresh.presenter.probes(opening).isEmpty, "no probe before a frame")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: 0)
        let probes: [FrameProbe] = shell.presenter.probes(try CrystalQuarryTest.core(shell))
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

    /// The feature's seed 2_533 opens certified level 34, and the mirror follows it: the level, the budget, the plan
    /// in words and the status "Ready".
    @Test func theFeatureSeedOpensLevelThirtyFour() async throws {
        #expect(CrystalQuarryExperienceCore.levelNumber(forSeed: CrystalQuarryTest.featureSeed) == 34)
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await CrystalQuarryTest.open(session, seed: CrystalQuarryTest.featureSeed)
        let core: CrystalQuarryExperienceCore = try CrystalQuarryTest.core(shell)
        #expect(core.levelNumber == 34)
        let text: String = shell.presenter.describe(core)
        #expect(text.hasPrefix("Crystal Quarry level 34. "), "\(text)")
        let mirror: CrystalQuarryMirror = shell.presenter.mirror
        #expect(mirror.levelNumber == 34)
        #expect(mirror.budget == core.play.level.budget)
        #expect(mirror.actionsLeft == core.play.actionsLeft)
        #expect(mirror.status == "Ready")
        #expect(!mirror.planLabel.isEmpty)
        #expect(mirror.tutorialText == (core.tutorial == .done ? nil : core.tutorial.text))
        #expect(shell.presenter.lastSnapshot?.levelNumber == 34)
    }

    /// The panel's selection arithmetic: the cursor is clamped to the lattice and the plane index to the level's
    /// planes; the labels name the cell and the plane in words.
    @Test func thePanelStaysInsideTheLevelsRanges() throws {
        let core: CrystalQuarryExperienceCore = try CrystalQuarryExperienceCore.opening(number: 1)
        let mirror = CrystalQuarryMirror()
        mirror.follow(core.play)
        let level: CrystalQuarryLevel = core.play.level
        for step in [-40, -1, 1, 40] {
            mirror.moveColumn(step)
            mirror.moveRow(step)
            #expect((0..<level.width).contains(mirror.cursorColumn))
            #expect((0..<level.height).contains(mirror.cursorRow))
            #expect(level.contains(mirror.cursor))
            #expect((0..<level.planes.count).contains(mirror.plane(moved: step)))
        }
        mirror.column = 99
        mirror.row = -5
        #expect(mirror.cursorColumn == level.width - 1)
        #expect(mirror.cursorRow == 0)
        #expect(mirror.cellLabel.hasPrefix("(\(level.width - 1), 0): chunk "), "\(mirror.cellLabel)")
        #expect(mirror.planeLabel.hasPrefix("plane \(mirror.planeIndex + 1) of \(level.planes.count), "),
                "\(mirror.planeLabel)")
        #expect(mirror.planLabel == "no splits and no lifts planned", "\(mirror.planLabel)")
    }

    /// A refused action's code is named in words with or without the engine's `action.rule.` prefix (the replay codes
    /// since feature 537).
    @Test func refusalsAreNamedInWords() {
        let codes: [String] = ["r02-g24.stage", "r02-g24.action", "r02-g24.budget", CrystalQuarryExperienceRule.plane,
                               CrystalQuarryExperienceRule.notWhole, CrystalQuarryExperienceRule.noReplay,
                               CrystalQuarryExperienceRule.replayEnd, CrystalQuarryExperienceRule.replay]
        let fallback: String = CrystalQuarryMirror.refusalText(code: "unknown")
        for code in codes {
            let bare: String = CrystalQuarryMirror.refusalText(code: code)
            #expect(bare != fallback, "\(code) has its own words")
            #expect(CrystalQuarryMirror.refusalText(code: "action.rule." + code) == bare, "\(code) with the prefix")
        }
    }
}
#endif
