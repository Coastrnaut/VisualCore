// ErosionPainterExperienceIdentityTests - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-005, 007, 008, 010;
// clarifications Q4, Q5). The experience's id is the catalog id; the registry's factory
// (`make(id:storage:reduceMotion:reduceFlashing:)`, which does not depend on the registration) builds a shell around
// the presenter with the accessibility settings passed through, as does the tests' factory; the controls are the ten
// declared actions in order; the registration facts hold (100 certified levels, schema 1, the tiers level-0 ...
// level-2, the palette #070A1C, #E2532D, #2EE6D6, #3A2350, #1C1030); the presenter's quality levels equal the names of
// the Core's `qualityProfile`; the presenter holds no GPU object and no snapshot before setup; Reduce Motion stills the
// scene (`motion` 0) and Reduce Flashing caps the glow; the presenter declares its two frame probes (the lower backdrop
// corners) once a frame was drawn; the feature's seed 2_523 opens level 24 with the epochs run shown; the panel's
// cursor and epoch stay inside the level's ranges; and a refused action is named in words with or without the engine's
// `action.rule.` prefix. iOS only, as the target. Feature 525 (R02-G23-05) T-R02G2305-004 (clarification Q5):
// fifteen declared actions (`level.select`, `mode.daily`, `mode.practice`, `mode.campaign`, `tutorial.dismiss` added)
// and schema 2. Feature 525 (R02-G23-05) T-R02G2305-005 (clarification Q2): the mirror's tutorial is the tutorial
// step's instruction (`core.tutorial.text` until `done`), no longer the presenter's single sentence.
// Feature 527 (R02-G23-07) T-R02G2307-006 (clarification Q5): nineteen declared actions (`replay.start`,
// `replay.step`, `replay.stop`, `settings.sound` added) and schema 3.
#if os(iOS)
import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost

/// The identity, factory and panel tests of Erosion Painter's experience.
@MainActor
@Suite(.serialized) struct ErosionPainterExperienceIdentityTests {
    /// The experience's id is the catalog id.
    @Test func theIdIsTheCatalogId() {
        #expect(ErosionPainterExperience.id?.rawValue == "r02-g23.erosion-painter")
        #expect(ErosionPainterExperienceCore.experienceID == "r02-g23.erosion-painter")
    }

    /// The registration's content facts: 100 certified levels, schema 3 (feature 527; 2 since feature 525), three
    /// tiers, the five-colour palette.
    @Test func theRegistrationFactsHold() {
        #expect(ErosionPainterExperienceCore.levelNumbers == 1...100)
        #expect(ErosionPainterExperienceCore.certifiedCandidates.count == 100)
        #expect(ErosionPainterExperienceCore.schemaVersion == 3)
        var names: [String] = []
        for level in ErosionPainterExperienceCore.qualityProfile.levels { names.append(level.name) }
        #expect(names == ["level-0", "level-1", "level-2"])
        #expect(ErosionPainterExperienceCore.qualityTiers == 3)
        #expect(ErosionPainterPalette.hex == ["#070A1C", "#E2532D", "#2EE6D6", "#3A2350", "#1C1030"])
    }

    /// The controls are the declared actions in order.
    @Test func theControlsAreTheDeclaredActions() {
        var ids: [String] = []
        for control in ErosionPainterExperienceCore.controls { ids.append(control.id) }
        #expect(ids == ErosionPainterExperienceCore.actionIDs)
        #expect(ids == ["cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear", "erosion.run",
                        "play.undo", "play.redo", "level.next", "erosion.show", "level.select", "mode.daily",
                        "mode.practice", "mode.campaign", "tutorial.dismiss", "replay.start", "replay.step",
                        "replay.stop", "settings.sound"])
    }

    /// The presenter's quality levels are as many as the Core's `qualityTiers` and equal the names of its
    /// `qualityProfile`.
    @Test func thePresentersQualityLevelsEqualTheCoresProfile() throws {
        let id: ExperienceID = try #require(ErosionPainterExperience.id)
        let shell: ExperienceShell<ErosionPainterPresenter> = ErosionPainterExperience.make(id: id)
        #expect(shell.qualityProfile.count == ErosionPainterExperienceCore.qualityTiers)
        #expect(shell.presenter.qualityLevels.count == ErosionPainterExperienceCore.qualityTiers)
        var names: [String] = []
        for level in shell.qualityProfile.levels { names.append(level.name) }
        var coreNames: [String] = []
        for level in ErosionPainterExperienceCore.qualityProfile.levels { coreNames.append(level.name) }
        var tierNames: [String] = []
        for tier in ErosionPainterTier.all { tierNames.append(tier.name) }
        #expect(names == coreNames)
        #expect(shell.presenter.qualityLevels == coreNames)
        #expect(coreNames == tierNames)
    }

    /// The registry's factory, `make(id:storage:reduceMotion:reduceFlashing:)`, builds the experience without any
    /// registration, with the Core's quality levels, and passes the settings through.
    @Test func theRegistryFactoryBuildsTheExperience() throws {
        let id: ExperienceID = try #require(ErosionPainterExperience.id)
        let name: String = "erosion-painter-identity-tests"
        let root: URL = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        let defaults: UserDefaults = try #require(UserDefaults(suiteName: name))
        defer {
            try? FileManager.default.removeItem(at: root)
            defaults.removePersistentDomain(forName: name)
        }
        let storage = ExperienceStorage(id: id, root: root, defaults: defaults)
        let experience: any Experience = ErosionPainterExperience.make(id: id, storage: storage, reduceMotion: true,
                                                                       reduceFlashing: false)
        #expect(experience.id == id)
        #expect(experience.qualityProfile.count == ErosionPainterExperienceCore.qualityTiers)
        let shell = try #require(experience as? ExperienceShell<ErosionPainterPresenter>)
        #expect(shell.presenter.reduceMotion)
        #expect(!shell.presenter.reduceFlashing)
        #expect(experience.frameProbes.isEmpty, "no probes before a frame")
    }

    /// The tests' factory builds a shell around the presenter and passes the accessibility settings through to the
    /// scene (`motion` 0, the glow capped); nothing is built or drawn before setup.
    @Test func theFactoryBuildsAShellAroundThePresenter() throws {
        let id: ExperienceID = try #require(ErosionPainterExperience.id)
        let shell: ExperienceShell<ErosionPainterPresenter> =
            ErosionPainterExperience.make(id: id, reduceMotion: true, reduceFlashing: true)
        #expect(shell.id == id)
        #expect(shell.presenter.reduceMotion)
        #expect(shell.presenter.reduceFlashing)
        #expect(shell.presenter.scene.reducedMotion)
        #expect(shell.presenter.scene.reducedFlash)
        #expect(shell.presenter.scene.motion == 0)
        #expect(shell.presenter.scene.glowLimit == ErosionPainterBoardScene.glowGainCap)
        #expect(shell.presenter.tierLog.isEmpty)
        #expect(shell.presenter.lastSnapshot == nil)
        #expect(shell.presenter.fallbackReason == nil)
        #expect(shell.presenter.scene.liveObjectCount == 0, "no GPU object before setup")
        #expect(shell.presenter.scene.boardBuilds == 0 && shell.presenter.scene.glowBuilds == 0)
        let plain: ExperienceShell<ErosionPainterPresenter> = ErosionPainterExperience.make(id: id)
        #expect(!plain.presenter.reduceMotion && !plain.presenter.reduceFlashing)
        #expect(!plain.presenter.scene.reducedMotion && !plain.presenter.scene.reducedFlash)
        #expect(plain.presenter.scene.motion == 1)
        #expect(plain.presenter.scene.glowLimit == ErosionPainterBoardScene.standardGlowLimit)
    }

    /// No frame probe before a frame; after one, the two lower backdrop corners, dark, through the shell as well.
    @Test func theProbesAreDeclaredAfterAFrame() async throws {
        let id: ExperienceID = try #require(ErosionPainterExperience.id)
        let fresh: ExperienceShell<ErosionPainterPresenter> = ErosionPainterExperience.make(id: id)
        let opening: ErosionPainterExperienceCore = try ErosionPainterExperienceCore.opening(number: 1)
        #expect(fresh.presenter.probes(opening).isEmpty, "no probe before a frame")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await ErosionPainterTest.open(session, seed: 0)
        let probes: [FrameProbe] = shell.presenter.probes(try ErosionPainterTest.core(shell))
        var names: [String] = []
        var points: [[Double]] = []
        for probe in probes {
            names.append(probe.name)
            points.append([probe.x, probe.y])
            #expect(probe.expected == FrameColorClass.dark.rawValue, "\(probe.name)")
        }
        #expect(names == ["backdrop-bottom-left", "backdrop-bottom-right"])
        #expect(points == [[0.02, 0.98], [0.98, 0.98]])
        #expect(shell.frameProbes == probes, "the shell hands out the presenter's probes")
    }

    /// The feature's seed 2_523 opens certified level 24 with the epochs run shown, and the mirror follows it: the
    /// level, the budget, the shown epoch, the ledger and the status "Ready".
    @Test func theFeatureSeedOpensLevelTwentyFour() async throws {
        #expect(ErosionPainterExperienceCore.levelNumber(forSeed: ErosionPainterTest.featureSeed) == 24)
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await ErosionPainterTest.open(session, seed: ErosionPainterTest.featureSeed)
        let core: ErosionPainterExperienceCore = try ErosionPainterTest.core(shell)
        #expect(core.levelNumber == 24)
        #expect(core.shownEpoch == core.play.report.epochs.count)
        let text: String = shell.presenter.describe(core)
        #expect(text.hasPrefix("Erosion Painter level 24. "), "\(text)")
        let mirror: ErosionPainterMirror = shell.presenter.mirror
        #expect(mirror.levelNumber == 24)
        #expect(mirror.budget == core.play.level.budget)
        #expect(mirror.actionsLeft == core.play.actionsLeft)
        #expect(mirror.shownEpoch == core.shownEpoch)
        #expect(mirror.status == "Ready")
        #expect(mirror.ledgerLabel.hasPrefix("ledger "), "\(mirror.ledgerLabel)")
        #expect(mirror.tutorialText == (core.tutorial == .done ? nil : core.tutorial.text))
        #expect(shell.presenter.lastSnapshot?.shownEpoch == core.shownEpoch)
    }

    /// The panel's selection arithmetic: the cursor is clamped to the board and the epoch to 0 ... the epochs run; the
    /// labels name the cell and the epoch in words.
    @Test func thePanelStaysInsideTheLevelsRanges() throws {
        let core: ErosionPainterExperienceCore = try ErosionPainterExperienceCore.opening(number: 1)
        let mirror = ErosionPainterMirror()
        mirror.follow(core.play, shownEpoch: core.shownEpoch)
        let level: ErosionPainterLevel = core.play.level
        let steps: [Int] = [-40, -1, 1, 40]
        for step in steps {
            mirror.moveColumn(step)
            mirror.moveRow(step)
            #expect((0..<level.width).contains(mirror.cursorColumn))
            #expect((0..<level.height).contains(mirror.cursorRow))
            #expect(level.contains(mirror.cursor))
            let epoch: Int = mirror.epoch(moved: step)
            #expect((0...core.play.report.epochs.count).contains(epoch))
        }
        mirror.column = 99
        mirror.row = -5
        #expect(mirror.cursorColumn == level.width - 1)
        #expect(mirror.cursorRow == 0)
        #expect(mirror.epochLabel == "epoch \(core.shownEpoch) of \(core.play.report.epochs.count)")
        #expect(!mirror.cellLabel.isEmpty && mirror.cellLabel != "no cell")
        #expect(mirror.cellLabel.hasPrefix("(\(level.width - 1), 0): height "), "\(mirror.cellLabel)")
        #expect(!mirror.ledgerLabel.isEmpty)
    }

    /// A refused action's code is named in words with or without the engine's `action.rule.` prefix.
    @Test func refusalsAreNamedInWords() {
        let codes: [String] = ["r02-g23.stage", "r02-g23.action", "r02-g23.budget", ErosionPainterExperienceRule.epoch,
                               ErosionPainterExperienceRule.notWhole]
        let fallback: String = ErosionPainterMirror.refusalText(code: "unknown")
        for code in codes {
            let bare: String = ErosionPainterMirror.refusalText(code: code)
            #expect(bare != fallback, "\(code) has its own words")
            #expect(ErosionPainterMirror.refusalText(code: "action.rule." + code) == bare, "\(code) with the prefix")
        }
    }
}
#endif
