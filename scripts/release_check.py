#!/usr/bin/env python3
"""VisualCore release check (feature 010 T-F908; FR-F908, SC-F908; contract
specs/010-stabilization-release/contracts/release-contract.md).

Runs every release gate in order and writes one log per step directly to a file (no pipes) plus a JSON summary:

  python3 scripts/release_check.py                 # everything
  python3 scripts/release_check.py --list          # steps and exact commands
  python3 scripts/release_check.py --only docs licenses
  python3 scripts/release_check.py --skip reference-baseline --json out.json

Steps cover: docs, compliance, dependency rules, public API, documented API (every consumer), licenses, script
tests, host Swift tests (VisualCore, GardenKit), rendering/effects/automation simulator tests on iOS 27.2 and 26.5,
Showcase / InteractiveDemo / SecondConsumer / ProjectMReference tests on both runtimes, the reference baseline
and the read-only check, the Release symbol check (zero automation symbols) and the ProjectM-independence
audit of the shipping Showcase. Simulators and generic iOS only;
physical devices are never used here (constitution V). Exit 0 only when every selected step passed.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import subprocess
import sys
import time
from dataclasses import dataclass, field
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PY = sys.executable or "python3"
RUNTIMES = ["27.2", "26.5"]
STEP_TIMEOUT = 3600


@dataclass
class Step:
    name: str
    argv: list[str]
    cwd: Path = ROOT
    timeout: int = STEP_TIMEOUT
    needs_simulator: str | None = None   # runtime whose UDID replaces "{udid}" in argv


@dataclass
class Result:
    name: str
    status: str            # pass | fail | timeout | error
    exit_code: int | None
    seconds: float
    log: str
    command: list[str] = field(default_factory=list)


def simulator_udid(runtime: str) -> str:
    data = json.loads(subprocess.run(["xcrun", "simctl", "list", "-j", "devices", "available"],
                                     capture_output=True, text=True, check=True).stdout)
    for key, devices in sorted(data["devices"].items()):
        m = re.search(r"SimRuntime\.iOS-(\d+)-(\d+)$", key)
        if m and f"{m.group(1)}.{m.group(2)}" == runtime:
            for d in devices:
                if d.get("isAvailable") and d["name"].startswith("iPhone"):
                    return d["udid"]
    raise RuntimeError(f"no available iPhone simulator for iOS {runtime}")


def tag(runtime: str) -> str:
    return "ios" + runtime.split(".")[0]


def xcode_test(project: str, scheme: str, runtime: str, derived: str, stamp: str, name: str) -> Step:
    return Step(name, ["xcodebuild", "test", "-project", project, "-scheme", scheme,
                       "-destination", "platform=iOS Simulator,id={udid}",
                       "-derivedDataPath", f"Build/DerivedData/{derived}",
                       "-resultBundlePath", f".autonomy/xcresults/release-{name}-{stamp}.xcresult",
                       "-test-timeouts-enabled", "YES", "-default-test-execution-time-allowance", "180",
                       "CODE_SIGNING_ALLOWED=NO"], needs_simulator=runtime)


# Feature 191 (UA-F05). Experience sources: the debug experience and the sample core today; every experience
# module is added here when it is integrated.
STORAGE_RULE_SOURCES = ["Apps/VisualCore/App/DebugSupport/DebugExperience.swift",
                        "Packages/VisualCore/Sources/VisualCoreTestSupport/SampleExperienceCore.swift",
                        # The adapters of the adopted experiences (feature 193, UA-F07).
                        "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/Adapter", "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtPresenter.swift", "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtControls.swift",
                        "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtLibrary.swift", "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtExperience.swift",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/Adapter",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/FluidArtPresenter.swift",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/FluidArtControls.swift",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/FluidArtExperience.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/Adapter",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalPresenter.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalControls.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalBookmarks.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalExperience.swift",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/Adapter",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/ParticlePresenter.swift",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/ParticleControls.swift",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/ParticleExperience.swift"]
# The shipped sources that read stored data.
STORED_DATA_SOURCES = ["Packages/VisualCore/Sources/VisualCoreExperience/SavedStateStore.swift",
                       "Packages/VisualCore/Sources/VisualCoreExperience/ExperienceStorage.swift",
                       "Packages/VisualCore/Sources/VisualCoreExperience/ExperienceSnapshot.swift",
                       "Packages/VisualCore/Sources/VisualCoreExperience/ShellModel.swift",
                       "Packages/VisualCore/Sources/VisualCoreExperience/SnapshotMigrationCheck.swift",
                       "Packages/VisualCore/Sources/VisualCoreExperience/ContainerInventory.swift",
                       "Apps/VisualCore/App/PreferencesStore.swift", "Apps/VisualCore/App/AppModel.swift",
                       "Apps/VisualCore/App/ExperienceDataStore.swift",
                       "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/Adapter", "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtPresenter.swift", "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtControls.swift",
                        "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtLibrary.swift", "Packages/ExperiencesCreative/GenerativeArtStudio/Experience/GenerativeArtExperience.swift",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/Adapter",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/FluidArtPresenter.swift",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/FluidArtControls.swift",
                       "Packages/ExperiencesCreative/FluidArtPlayground/Experience/FluidArtExperience.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/Adapter",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalPresenter.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalControls.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalBookmarks.swift",
                       "Packages/ExperiencesCreative/FractalExplorer/Experience/FractalExperience.swift",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/Adapter",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/ParticlePresenter.swift",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/ParticleControls.swift",
                       "Packages/ExperiencesCreative/ParticleUniverse/Experience/ParticleExperience.swift"]


def steps(stamp: str) -> list[Step]:
    s = [
        Step("docs", [PY, "scripts/validate_docs.py"]),
        Step("compliance", [PY, "scripts/check_compliance.py"]),
        # Feature 192 (UA-F06): budgets are proposals with their confirming device measurement; simulator numbers
        # carry the notice.
        Step("performance-docs", [PY, "scripts/check_performance_docs.py"]),
        # Feature 191 (UA-F05): experience sources reach storage only through their handle, and no shipped path
        # that reads stored data uses a deliberate crash.
        Step("storage-rule", [PY, "scripts/check_app_isolation.py", "--no-direct-storage", *STORAGE_RULE_SOURCES]),
        Step("stored-data-rule", [PY, "scripts/check_app_isolation.py", "--no-crash-on-stored-data",
                                  *STORED_DATA_SOURCES]),
        Step("dependencies", [PY, "scripts/check_dependencies.py"]),
        # Feature 196 (UA-F10, FR-U10-010/011, FR-U10-020 to 022): one shippable app; packages match the catalog.
        Step("app-targets", [PY, "scripts/check_app_targets.py"]),
        Step("experience-packages", [PY, "scripts/check_experience_packages.py"]),
        # Feature 310 (R02-G01-10): the device rows of Aurora Loom against its manifest, the ledger and its device tasks.
        Step("device-rows", [PY, "scripts/check_device_rows.py", "--experience", "r02-g01.aurora-loom"]),
        # Feature 320 (R02-G02-10): the device rows of Lissajous Labyrinth.
        Step("device-rows-r02-g02", [PY, "scripts/check_device_rows.py", "--experience", "r02-g02.lissajous-labyrinth"]),
        # Feature 330 (R02-G03-10): the device rows of Wave Knot Keeper.
        Step("device-rows-r02-g03", [PY, "scripts/check_device_rows.py", "--experience", "r02-g03.wave-knot-keeper"]),
        # Feature 340 (R02-G04-10): Hue Compass's device rows, checked like the earlier round-two games'.
        Step("device-rows-r02-g04", [PY, "scripts/check_device_rows.py", "--experience", "r02-g04.hue-compass"]),
        # Feature 350 (R02-G05-10): Colorfall Canyons's device rows, checked like the earlier round-two games'.
        Step("device-rows-r02-g05", [PY, "scripts/check_device_rows.py", "--experience", "r02-g05.colorfall-canyons"]),
        # Feature 360 (R02-G06-10): Chrono Constellator's device rows, checked like the earlier round-two games'.
        Step("device-rows-r02-g06", [PY, "scripts/check_device_rows.py", "--experience", "r02-g06.chrono-constellator"]),
        # Feature 370 (R02-G07-10): Amethyst Escape's device rows, checked like the earlier round-two games'.
        Step("device-rows-r02-g07", [PY, "scripts/check_device_rows.py", "--experience", "r02-g07.amethyst-escape"]),
        # Feature 380 (R02-G08-10): Faceted Forge's device rows, checked like the earlier round-two games'.
        Step("device-rows-r02-g08", [PY, "scripts/check_device_rows.py", "--experience", "r02-g08.faceted-forge"]),
        # Feature 390 (R02-G09-10): Nocturne Garden's device-row definition (no device is contacted).
        Step("device-rows-r02-g09", [PY, "scripts/check_device_rows.py", "--experience", "r02-g09.nocturne-garden"]),
        # Feature 400 (R02-G10-10): Backwards Aurora's device-row definition (no device is contacted).
        Step("device-rows-r02-g10", [PY, "scripts/check_device_rows.py", "--experience", "r02-g10.backwards-aurora"]),
        Step("device-rows-r02-g11", [PY, "scripts/check_device_rows.py", "--experience", "r02-g11.echo-cartographer"]),
        # Feature 420 (R02-G12-10): Harmonic Bridges's device-row definition (no device is contacted).
        Step("device-rows-r02-g12", [PY, "scripts/check_device_rows.py", "--experience", "r02-g12.harmonic-bridges"]),
        Step("device-rows-r02-g13", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g13.acoustic-constellator"]),
        # Feature 440 (R02-G14-10): Moonlit Mechanism's device-row definition (no device is contacted).
        Step("device-rows-r02-g14", [PY, "scripts/check_device_rows.py", "--experience", "r02-g14.moonlit-mechanism"]),
        # Feature 450 (R02-G15-10): Voxel Origami's device-row definition (no device is contacted).
        Step("device-rows-r02-g15", [PY, "scripts/check_device_rows.py", "--experience", "r02-g15.voxel-origami"]),
        # Feature 460 (R02-G16-10): Starlit Cartouche's device-row definition (no device is contacted).
        Step("device-rows-r02-g16", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g16.starlit-cartouche"]),
        # Feature 470 (R02-G17-10): Celestial Eclipse Lab's device-row definition (no device is contacted).
        Step("device-rows-r02-g17", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g17.celestial-eclipse-lab"]),
        # Feature 480 (R02-G18-10): Apsides Workshop's device-row definition (no device is contacted).
        Step("device-rows-r02-g18", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g18.apsides-workshop"]),
        # Feature 490 (R02-G19-10): Microscopic Aurora's device-row definition (no device is contacted).
        Step("device-rows-r02-g19", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g19.microscopic-aurora"]),
        # Feature 500 (R02-G20-10): Mushroom Weather's device-row definition (no device is contacted).
        Step("device-rows-r02-g20", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g20.mushroom-weather"]),
        # Feature 510 (R02-G21-10): Binary Gardens' device-row definition (no device is contacted).
        Step("device-rows-r02-g21", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g21.binary-gardens"]),
        # Feature 520 (R02-G22-10): Mycelium Architect's device-row definition (no device is contacted).
        Step("device-rows-r02-g22", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g22.mycelium-architect"]),
        # Feature 530 (R02-G23-10): Erosion Painter's device-row definition (no device is contacted).
        Step("device-rows-r02-g23", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g23.erosion-painter"]),
        # Feature 540 (R02-G24-10): Crystal Quarry's device-row definition (no device is contacted).
        Step("device-rows-r02-g24", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g24.crystal-quarry"]),
        # Feature 550 (R02-G25-10): Starlight Surveyors' device-row definition (no device is contacted).
        Step("device-rows-r02-g25", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r02-g25.starlight-surveyors"]),
        # R03-G01-10: Harmonic Helix's package manifest (sha256 of its sources, curriculum digest, shader pins) and
        # device-row definition (no device is contacted).
        Step("package-manifest-r03-g01", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g01.harmonic-helix"]),
        Step("device-rows-r03-g01", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g01.harmonic-helix"]),
        # R03-G02-10: Ripple Clockwork's package manifest and device-row definition (no device is contacted).
        Step("package-manifest-r03-g02", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g02.ripple-clockwork"]),
        Step("device-rows-r03-g02", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g02.ripple-clockwork"]),
        Step("package-manifest-r03-g03", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g03.prism-symphony"]),
        Step("device-rows-r03-g03", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g03.prism-symphony"]),
        Step("package-manifest-r03-g04", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g04.harmonic-archipelago"]),
        Step("device-rows-r03-g04", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g04.harmonic-archipelago"]),
        Step("package-manifest-r03-g05", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g05.color-alchemy-spires"]),
        Step("device-rows-r03-g05", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g05.color-alchemy-spires"]),
        Step("package-manifest-r03-g06", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g06.gradient-locksmith"]),
        Step("device-rows-r03-g06", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g06.gradient-locksmith"]),
        Step("package-manifest-r03-g07", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g07.bessel-fountain"]),
        Step("device-rows-r03-g07", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g07.bessel-fountain"]),
        Step("package-manifest-r03-g08", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g08.phase-prism"]),
        Step("device-rows-r03-g08", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g08.phase-prism"]),
        Step("package-manifest-r03-g09", [PY, "scripts/check_package_manifest.py", "--experience",
                                          "r03-g09.polar-waveglass"]),
        Step("device-rows-r03-g09", [PY, "scripts/check_device_rows.py", "--experience",
                                     "r03-g09.polar-waveglass"]),
        Step("public-api", [PY, "scripts/check_public_api.py"]),
        Step("documented-api-showcase", [PY, "scripts/check_documented_api.py", "--sources", "Showcase/App"]),
        Step("documented-api-interactive-demo", [PY, "scripts/check_documented_api.py", "--sources", "Harnesses/InteractiveDemo"]),
        Step("documented-api-second-consumer", [PY, "scripts/check_documented_api.py", "--sources", "Harnesses/SecondConsumer"]),
        Step("licenses", [PY, "scripts/check_licenses.py"]),
        # Feature UA-F11 (FR-U11-013, FR-U11-063, FR-U11-070): permissions, distinctiveness and metadata inputs.
        Step("usage-descriptions", [PY, "scripts/check_usage_descriptions.py"]),
        Step("distinctiveness", [PY, "scripts/check_distinctiveness.py", "--check"]),
        Step("metadata-inputs", [PY, "scripts/metadata_inputs.py", "--check"]),
        # Every app's Phase 00 VisualCore contract (feature 011): all citations resolve, gaps owned, decision recorded.
        Step("app-contracts", [PY, "-c", "import pathlib,subprocess,sys;apps=sorted(p.parent.name for p in "
                               "pathlib.Path('docs/apps').glob('*/visualcore-contract.json'));"
                               "sys.exit(max([subprocess.run([sys.executable,'scripts/check_app_contract.py','--app',a]).returncode "
                               "for a in apps] or [0]))"]),
        Step("script-tests", [PY, "scripts/test_scripts.py"]),
        # Feature UA-F09 T-U09-026 (FR-U09-032, FR-U09-050 to FR-U09-055): the evidence validator's own cases, and the
        # audits of the shipped sources (markers, raster files, reducer bypass, content counts, direct GL, network).
        Step("evidence-self-test", [PY, "scripts/check_evidence.py", "--self-test"]),
        Step("verify-audits", [PY, "scripts/verify_experiences.py", "--audits"]),
        Step("host-visualcore", ["swift", "test", "--package-path", "Packages/VisualCore"]),
        Step("host-gardenkit", ["swift", "test", "--package-path", "Harnesses/SecondConsumer/GardenKit"]),
        Step("xcodegen", [PY, "-c", "import subprocess,sys;[subprocess.run(['xcodegen','generate','--spec',p],check=True) "
                                    "for p in sys.argv[1:]]", "project.yml", "Harnesses/InteractiveDemo/InteractiveDemo.yml",
                          "Harnesses/SecondConsumer/SecondConsumer.yml", "Harnesses/ProjectMReference/ProjectMReference.yml"]),
        # Feature UA-F04 T-U04-029 (FR-U04-002): the unified app builds unsigned for the generic simulator.
        Step("visualcore-app-build", ["xcodebuild", "build", "-project", "VisualCore.xcodeproj", "-scheme", "VisualCore",
                                      "-destination", "generic/platform=iOS Simulator",
                                      "-derivedDataPath", "Build/DerivedData/release-VisualCore-sim",
                                      "CODE_SIGNING_ALLOWED=NO"]),
    ]
    for rt in RUNTIMES:
        t = tag(rt)
        s.append(Step(f"rendering-sim-{t}", [PY, "scripts/xcodebuild_package.py", "--package", "Packages/VisualCoreRendering",
                                             "--scheme", "VisualCoreRendering-Package", "--destination", f"sim-{rt}",
                                             "--action", "test", "--result-name", f"release-rendering-{t}-{stamp}"]))
        # Feature 193 (UA-F07): the adopted creative experiences' Core, adapter and experience tests.
        s.append(Step(f"experiences-creative-sim-{t}", [PY, "scripts/xcodebuild_package.py", "--package",
                                                        "Packages/ExperiencesCreative", "--scheme", "ExperiencesCreative-Package",
                                                        "--destination", f"sim-{rt}", "--action", "test",
                                                        "--result-name", f"release-experiences-creative-{t}-{stamp}"]))
        s.append(xcode_test("VisualCore.xcodeproj", "Showcase", rt, "release-Showcase", stamp, f"showcase-{t}"))
        s.append(xcode_test("Harnesses/InteractiveDemo/InteractiveDemo.xcodeproj", "InteractiveDemo", rt,
                            "release-InteractiveDemo", stamp, f"interactive-demo-{t}"))
        s.append(xcode_test("Harnesses/SecondConsumer/SecondConsumer.xcodeproj", "SecondConsumer", rt,
                            "release-SecondConsumer", stamp, f"second-consumer-{t}"))
        s.append(xcode_test("Harnesses/ProjectMReference/ProjectMReference.xcodeproj", "ProjectMReference", rt,
                            "release-ProjectMReference", stamp, f"projectm-reference-{t}"))
    for step in ["engine-xcframework", "build-projectm-ios-sim", "test-anglerendering-ios27", "test-anglerendering-ios26"]:
        s.append(Step(f"reference-{step}", [PY, "scripts/run_reference_baseline.py", "--step", step]))
    s.append(Step("reference-clean", [PY, "scripts/check_reference_clean.py"]))
    release_app = "Build/DerivedData/release-Showcase-Release/Build/Products/Release-iphoneos/Showcase.app"
    s.append(Step("showcase-release-build", ["xcodebuild", "build", "-project", "VisualCore.xcodeproj", "-scheme", "Showcase",
                                             "-configuration", "Release", "-destination", "generic/platform=iOS",
                                             "-derivedDataPath", "Build/DerivedData/release-Showcase-Release",
                                             "CODE_SIGNING_ALLOWED=NO"]))
    s.append(Step("release-symbols", [PY, "scripts/check_release_symbols.py", "--app", release_app]))
    # FR-F904: explicit ProjectM-independence audit of the shipping Showcase (spec, packages, imports, binary).
    s.append(Step("projectm-independence", [PY, "scripts/audit_showcase_dependencies.py", "--root", ".", "--app", release_app]))
    s += app_domain_steps()
    for rt in RUNTIMES:
        s += app_test_steps(rt, stamp)
    s += app_release_steps()
    s += experience_release_steps()
    s += unified_app_steps(stamp)
    return s


def kebab(name: str) -> str:
    """`FluidArtPlayground` → `fluid-art-playground`."""
    return re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "-", name).lower()


def app_dirs(root: Path = ROOT) -> list[Path]:
    """Every app under Apps/ that has an App/ source folder."""
    return sorted(p for p in root.glob("Apps/*") if (p / "App").is_dir())


def app_domain_steps(root: Path = ROOT) -> list[Step]:
    """Per app (feature 019 T-A02-115): the documented-API and isolation (no EGL, offline) checks over its sources, and
    host tests of every GPU-free
    domain package `Apps/<App>/<Name>Core` (packages are named `<App>Core` so SwiftPM identities never collide)."""
    out: list[Step] = []
    for app in app_dirs(root):
        rel = str(app.relative_to(root))
        out.append(Step(f"documented-api-{kebab(app.name)}", [PY, "scripts/check_documented_api.py", "--sources", rel]))
        out.append(Step(f"isolation-{kebab(app.name)}", [PY, "scripts/check_app_isolation.py", "--app", rel,
                                                        "--require-sources"]))
        for manifest in sorted(app.glob("*/Package.swift")):
            pkg = manifest.parent.name
            name = kebab(pkg) if pkg.startswith(app.name) else f"{kebab(app.name)}-{kebab(pkg)}"
            out.append(Step(f"host-{name}", ["swift", "test", "--package-path", str(manifest.parent.relative_to(root))]))
    return out


# Feature 196 (UA-F10, FR-U10-040 to 042): interface chunks of the one app, built once and run without building, with
# two simulator clones; the accessibility audit classes wait for the device campaign (owner ruling of 2026-11-13).
UI_CHUNKS = {
    "a": ["RoutesUITests"],
    "b": ["SettingsUITests", "LaunchUITests", "AcknowledgementsUITests"],
    "d": ["LauncherUITests", "FirstRunUITests"],
    "e": ["PersistenceUITests"],
    "f": ["PersistenceDamageUITests"],
    "g2": ["GASControlsUITests", "GASExportUITests", "GASGalleryUITests"],
    "g3": ["GASLibraryUITests", "GASRecoveryUITests"],
    "h2": ["FAPPlaygroundUITests", "FAPControlsUITests", "FAPAdjustUITests", "FAPPaletteCaptureUITests"],
    "i2": ["FEExplorerUITests", "FEBookmarkUITests", "FECaptureTourUITests"],
    "j2": ["PUSandboxUITests"],
    "j3": ["PUEmitterUITests", "PUForceUITests", "PUTrailUITests"],
    "j4": ["PUSceneLibraryUITests"],   # feature 036 A04-P04: its own chunk keeps j3 under the time limit
    "k2": ["IGControlsUITests", "IGLibraryExportUITests"],   # feature 045 A05-P06 (T-A05-610)
    "m2": ["MLScenesUITests", "MLPresetsUITests"],   # feature 052 A06-P06 (T-A06-609)
    "o2": ["AOJourneyUITests", "AOPresetsUITests"],   # feature 059 A07-P06 (T-A07-609)
    "p2": ["OSScopeUITests", "OSPresetsUITests"],   # feature 066 A08-P06 (T-A08-609)
    "q2": ["DAAquariumUITests", "DALibraryUITests"],   # feature 073 A09-P06 (T-A09-608)
    "r2": ["NAArcadeUITests", "NASettingsUITests"],   # feature 078 A10-P04 (T-A10-404); feature 080 A10-P06 (T-A10-608)
    "s2": ["PPWorldUITests", "PPExperimentUITests"],   # feature 087 A11-P06 (T-A11-608)
    "t2": ["TWWorldUITests", "TWEditUITests"],   # feature 094 A12-P06 (T-A12-609)
    "u2": ["LMLevelUITests", "LMHelpUITests"],   # feature 101 A13-P06 (T-A13-608)
    "v2": ["SSEViewUITests", "SSETourUITests"],   # feature 108 A14-P06 (T-A14-609)
    "w2": ["MEExploreUITests", "MELibraryUITests"],   # feature 115 A15-P06 (T-A15-609)
    "x2": ["SLExploreUITests", "SLLibraryUITests"],   # feature 122 A16-P06 (T-A16-608)
    "y2": ["IAExploreUITests", "IASearchUITests"],   # feature 129 A17-P06 (T-A17-608)
    "z2": ["ACPowerUITests", "ACThemeUITests"],   # features 135 and 136 A18-P05, A18-P06 (T-A18-505, T-A18-608)
    "a3": ["LWExportUITests", "LWClaimsUITests", "LWHistoryUITests"],   # features 142 and 143 A19-P05, A19-P06 (T-A19-505, T-A19-608)
    "b3": ["ZGGardenUITests", "ZGLibraryUITests", "ZGReleaseUITests"],   # features 149 and 150 A20-P05, A20-P06 (T-A20-507, T-A20-608)
    "c3": ["AUSkyUITests", "AUSoundUITests", "AUReleaseUITests"],   # features 156 and 157 A21-P05, A21-P06 (T-A21-508, T-A21-608)
    "d3": ["SSEditorUITests", "SSLibraryUITests", "SSRecoveryUITests", "SSReleaseUITests"],   # features 161-164 A22-P03 to P06 (T-A22-311, 412, 508, 608)
    "e3": ["VPLCanvasUITests", "VPLRecoveryUITests", "VPLReleaseUITests"],   # features 170, 171 (T-A23-505, 506, 608)
    "f3": ["GBLRunUITests", "GBLReleaseUITests"],   # feature 177 A24-P05 (T-A24-507), feature 178 A24-P06 (T-A24-608)
    "h3": ["ECReleaseUITests"],   # feature 185 A25-P06 (T-A25-608)
    "i3": ["ALPlayUITests", "ALReplayUITests"],   # feature 309 R02-G01-09 (T-R02G0109-004)
    "k3": ["LLPlayUITests", "LLReplayUITests"],   # feature 319 R02-G02-09 (T-R02G0209-004); "j3" is Particle Universe
    "l3": ["WKPlayUITests", "WKReplayUITests"],   # feature 329 R02-G03-09 (T-R02G0309-004)
    "m3": ["HCPlayUITests", "HCReplayUITests"],   # feature 339 R02-G04-09 (T-R02G0409-004)
    "n3": ["CCPlayUITests", "CCReplayUITests"],   # feature 349 R02-G05-09 (T-R02G0509-004)
    "o3": ["CRPlayUITests", "CRReplayUITests"],   # feature 359 R02-G06-09 (T-R02G0609-004)
    "p3": ["AEPlayUITests", "AEReplayUITests"],   # feature 369 R02-G07-09 (T-R02G0709-004)
    "q3": ["FFPlayUITests", "FFReplayUITests"],   # feature 379 R02-G08-09 (T-R02G0809-004)
    "r3": ["NGPlayUITests", "NGReplayUITests"],   # feature 389 R02-G09-09 (T-R02G0909-004)
    "s3": ["BAPlayUITests", "BAReplayUITests"],   # feature 399 R02-G10-09 (T-R02G1009-004)
    "t3": ["ECGPlayUITests", "ECGReplayUITests"],   # feature 409 R02-G11-09 (T-R02G1109-004)
    "u3": ["HBPlayUITests", "HBReplayUITests"],   # feature 419 R02-G12-09 (T-R02G1209-004)
    "v3": ["ACNPlayUITests", "ACNReplayUITests"],   # feature 429 R02-G13-09 (T-R02G1309-004)
    "w3": ["MMPlayUITests", "MMReplayUITests"],   # feature 439 R02-G14-09 (T-R02G1409-004)
    "x3": ["VOPlayUITests", "VOReplayUITests"],   # feature 449 R02-G15-09 (T-R02G1509-004)
    "y3": ["SCPlayUITests", "SCReplayUITests"],   # feature 459 R02-G16-09 (T-R02G1609-004)
    "z3": ["CELPlayUITests", "CELReplayUITests"],   # feature 469 R02-G17-09 (T-R02G1709-004)
    "a4": ["AWPlayUITests", "AWReplayUITests"],   # feature 479 R02-G18-09 (T-R02G1809-004)
    "b4": ["MAPlayUITests", "MAReplayUITests"],   # feature 489 R02-G19-09 (T-R02G1909-004)
    "c4": ["MWPlayUITests", "MWReplayUITests"],   # feature 499 R02-G20-09 (T-R02G2009-004)
    "d4": ["BGPlayUITests", "BGReplayUITests"],   # feature 509 R02-G21-09 (T-R02G2109-004)
    "e4": ["MYCPlayUITests", "MYCReplayUITests"],   # feature 519 R02-G22-09 (T-R02G2209-004)
    "f4": ["EROPlayUITests", "EROReplayUITests"],   # feature 529 R02-G23-09 (T-R02G2309-004)
    "g4": ["CQPlayUITests", "CQReplayUITests"],   # feature 539 R02-G24-09 (T-R02G2409-004)
    "h4": ["STSPlayUITests", "STSReplayUITests"],   # feature 549 R02-G25-09 (T-R02G2509-004)
    "i4": ["PaywallUITests"],   # feature 194 UA-F08 (T-U08-018): the paywall states and the purchase gates
    "k4": ["HarmonicHelixUITests"],   # R03-G01-10 (T-R03G0110-014): the premium candidate solves hh-001
    "l4": ["RippleClockworkUITests"],   # R03-G02-10 (T-R03G0210-015): the premium candidate solves rc-001
    "m4": ["PrismSymphonyUITests"],     # R03-G03-10 (T-R03G0310-015): the premium candidate solves ps-001
    "n4": ["HarmonicArchipelagoUITests"],  # R03-G04-10 (T-R03G0410-017): the premium candidate solves ha-001
    "n5": ["ColorAlchemySpiresUITests"],   # R03-G05-10 (T-R03G0510-017): the premium candidate solves cas-001
    "n6": ["GradientLocksmithUITests"],    # R03-G06-10 (T-R03G0610-017): the premium candidate solves gl-001
    "n7": ["BesselFountainUITests"],       # R03-G07-10 (T-R03G0710-015): the premium candidate solves bf-001
    "n8": ["PhasePrismUITests"],           # R03-G08-10 (T-R03G0810-027): the premium candidate solves pp-001
    "n9": ["PolarWaveglassUITests"],       # R03-G09-10 (T-R03G0910-034): the premium candidate solves pw-001
}
# Chunks that run on one simulator (feature 066 A08-P06): the oscilloscope draws every frame on the main thread, and
# two parallel clones competing for the host's CPU kept XCTest's idle wait from settling (single tests took 60–89 s in
# parallel, 23–41 s serially, with the same total time).
SERIAL_CHUNKS = {"p2", "q2", "r2", "s2", "t2", "u2", "v2", "w2", "x2", "y2", "z2", "a3", "b3", "c3", "d3", "e3", "f3", "h3", "i3", "k3", "l3", "m3", "n3", "o3", "p3", "q3", "r3", "s3", "t3", "u3", "v3", "w3", "x3", "y3", "z3", "a4", "b4", "c4", "d4", "e4", "f4", "g4", "h4", "i4", "k4", "l4", "m4", "n4", "n5", "n6", "n7", "n8", "n9"}
UNIFIED_LIMIT = 590       # seconds, below the ten-minute limit of one foreground command
RELEASE_FORBIDDEN = ["DebugLaunch", "DebugExperience", "DebugInventory", "ScenarioLaunch", "ScenarioHostView",
                     # Feature 194 (UA-F08, FR-U08-016): the entitlement fixture and the fake store exist only in
                     # builds for testing or automation.
                     "uitestEntitlement", "uitestPurchaseOutcome", "FakeStoreClient", "EntitlementFixture",
                     "VISUALCORE_AUTORUN_ENTITLEMENT",
                     "vcDamageStat", "vcCandidates", "vc_ci_angle_standin",
                     # Feature 309 (R02-G01-09): test-only symbols of Aurora Loom that exist only under
                     # DEBUG || VISUALCORE_AUTOMATION.
                     "AuroraLoomGolden", "acceptanceScenarios",
                     # Feature 318 (R02-G02-08): Lissajous Labyrinth's golden frames, test builds only.
                     "LissajousLabyrinthGolden",
                     # Feature 328 (R02-G03-08): Wave Knot Keeper's golden frames, test builds only.
                     "WaveKnotKeeperGolden",
                     # Feature 338 (R02-G04-08): Hue Compass's golden frames, test builds only.
                     "HueCompassGolden",
                     # Feature 348 (R02-G05-08): Colorfall Canyons's golden frames, test builds only.
                     "ColorfallCanyonsGolden",
                     # Feature 358 (R02-G06-08): Chrono Constellator's golden frames, test builds only.
                     "ChronoConstellatorGolden",
                     # Feature 368 (R02-G07-08): Amethyst Escape's golden frames, test builds only.
                     "AmethystEscapeGolden",
                     # Feature 378 (R02-G08-08): Faceted Forge's golden frames, test builds only.
                     "FacetedForgeGolden",
                     # Feature 388 (R02-G09-08): Nocturne Garden's golden frames, test builds only.
                     "NocturneGardenGolden",
                     # Feature 398 (R02-G10-08): Backwards Aurora's golden frames, test builds only.
                     "BackwardsAuroraGolden",
                     # Feature 408 (R02-G11-08): Echo Cartographer's golden frames, test builds only.
                     "EchoCartographerGolden",
                     # Feature 418 (R02-G12-08): Harmonic Bridges's golden frames, test builds only.
                     "HarmonicBridgesGolden",
                     # Feature 428 (R02-G13-08): Acoustic Constellator's golden frames, test builds only.
                     "AcousticConstellatorGolden",
                     # Feature 438 (R02-G14-08): Moonlit Mechanism's golden frames, test builds only.
                     "MoonlitMechanismGolden",
                     # Feature 448 (R02-G15-08): Voxel Origami's golden frames, test builds only.
                     "VoxelOrigamiGolden",
                     # Feature 458 (R02-G16-08): Starlit Cartouche's golden frames, test builds only.
                     "StarlitCartoucheGolden",
                     # Feature 468 (R02-G17-08): Celestial Eclipse Lab's golden frames, test builds only.
                     "CelestialEclipseLabGolden",
                     # Feature 478 (R02-G18-08): Apsides Workshop's golden frames, test builds only.
                     "ApsidesWorkshopGolden",
                     # Feature 488 (R02-G19-08): Microscopic Aurora's golden frames, test builds only.
                     "MicroscopicAuroraGolden",
                     # Feature 498 (R02-G20-08): Mushroom Weather's golden frames, test builds only.
                     "MushroomWeatherGolden",
                     # Feature 508 (R02-G21-08): Binary Gardens' golden frames, test builds only.
                     "BinaryGardensGolden",
                     # Feature 518 (R02-G22-08): Mycelium Architect's golden frames, test builds only.
                     "MyceliumArchitectGolden",
                     # Feature 528 (R02-G23-08): Erosion Painter's golden frames, test builds only.
                     "ErosionPainterGolden",
                     # Feature 538 (R02-G24-08): Crystal Quarry's golden frames, test builds only.
                     "CrystalQuarryGolden",
                     # Feature 548 (R02-G25-08): Starlight Surveyors' golden frames, test builds only.
                     "StarlightSurveyorsGolden"]


def registered_ids(root: Path = ROOT) -> list[str]:
    """The registered experience ids of `Catalog/registrations.json`; empty when the file is missing or damaged."""
    try:
        data = json.loads((root / "Catalog" / "registrations.json").read_text())
        return sorted(data.get("registrations", {}))
    except (OSError, ValueError, AttributeError):
        return []


def experience_release_steps(root: Path = ROOT) -> list[Step]:
    """Per experience with docs/apps/<slug>/release.json naming an `experience` (feature 038 T-A04-617): the release
    document check and, when the config has `copyCheck` ({text, swift, optional allow}), the copy-claim check. Step names use the
    experience's code (`a04` of `a04.particle-universe`)."""
    out: list[Step] = []
    for config in sorted(root.glob("docs/apps/*/release.json")):
        try:
            data = json.loads(config.read_text())
            code = data["experience"].split(".")[0]
        except (ValueError, KeyError, AttributeError):
            continue
        rel = str(config.relative_to(root))
        out.append(Step(f"experience-release-{code}", [PY, "scripts/check_experience_release.py", "--config", rel]))
        copy = data.get("copyCheck")
        if isinstance(copy, dict):
            out.append(Step(f"copy-claims-{code}", [PY, "scripts/check_copy_claims.py", "--config",
                                                    "Configs/copy-claims-denylist.json", "--text", *copy.get("text", []),
                                                    "--swift", *copy.get("swift", []),
                                                    *(["--allow", *copy["allow"]] if copy.get("allow") else [])]))
    return out


def unified_app_steps(stamp: str, root: Path = ROOT) -> list[Step]:
    """The one app's steps (feature UA-F10): build once for testing, unit tests, interface chunks, verification per
    registered experience and runtime, Release build with its symbol and privacy checks, and the measurement file
    check. Each step stops itself below ten minutes."""
    app = [PY, "scripts/xcodebuild_app.py", "--scheme", "VisualCore", "--runtime", "27.2", "--kind", "phone"]
    out = [Step("app-build-for-testing-ios27", app + ["--action", "build-for-testing", "--log-name",
                                                      f"release-app-bft-ios27-{stamp}"], timeout=UNIFIED_LIMIT),
           Step("app-unit-ios27", app + ["--action", "test-without-building", "--only-testing", "VisualCoreTests",
                                         "--sources", "Apps/VisualCore/Tests/Unit", "--log-name", f"release-app-unit-ios27-{stamp}"], timeout=UNIFIED_LIMIT)]
    for chunk, classes in UI_CHUNKS.items():
        parallel = [] if chunk in SERIAL_CHUNKS else ["--parallel", "2"]
        out.append(Step(f"app-ui-ios27-{chunk}", app + ["--action", "test-without-building", *parallel,
                                                        "--only-testing", *[f"VisualCoreUITests/{c}" for c in classes],
                                                        "--log-name", f"release-app-ui-ios27-{chunk}-{stamp}"],
                        timeout=UNIFIED_LIMIT))
    for exp in registered_ids(root):
        for runtime in ("27", "26"):
            out.append(Step(f"verify-{exp}-ios{runtime}", [PY, "scripts/verify_experiences.py", "--only", exp,
                                                         "--runtime", runtime], timeout=UNIFIED_LIMIT))
    derived = "Build/DerivedData/release-VisualCore-Release-sim"
    built = f"{derived}/Build/Products/Release-iphonesimulator/VisualCore.app"
    out += [Step("app-release-build", ["xcodebuild", "build", "-project", "VisualCore.xcodeproj", "-scheme", "VisualCore",
                                       "-configuration", "Release", "-destination", "generic/platform=iOS Simulator",
                                       "-derivedDataPath", derived, "CODE_SIGNING_ALLOWED=NO"], timeout=UNIFIED_LIMIT),
            Step("app-release-symbols", [PY, "scripts/check_release_symbols.py", "--app", built, "--forbid",
                                         *RELEASE_FORBIDDEN], timeout=UNIFIED_LIMIT),
            # Feature UA-F11 (FR-U11-003, 021, 025, 031, 041, 082): the compliance scans of the built Release app;
            # their reports name the revision and the scanned executable's digest.
            Step("app-privacy-manifest", [PY, "scripts/check_privacy_manifest.py", "--app", built, "--json",
                                          f".autonomy/logs/ua-f11/privacy-{stamp}.json"], timeout=UNIFIED_LIMIT),
            Step("app-no-tracking", [PY, "scripts/check_no_tracking.py", "--app", built, "--json",
                                     f".autonomy/logs/ua-f11/tracking-{stamp}.json"], timeout=UNIFIED_LIMIT),
            Step("app-licenses", [PY, "scripts/check_licenses.py", "--app", built], timeout=UNIFIED_LIMIT),
            Step("app-usage-descriptions", [PY, "scripts/check_usage_descriptions.py", "--app", built],
                 timeout=UNIFIED_LIMIT),
            Step("app-projectm-audit", [PY, "scripts/audit_showcase_dependencies.py", "--target", "VisualCore",
                                        "--sources", "Apps/VisualCore", "--app", built], timeout=UNIFIED_LIMIT),
            Step("measure-build-check", [PY, "scripts/measure_build.py", "--check"], timeout=UNIFIED_LIMIT)]
    return out


def app_test_steps(runtime: str, stamp: str, root: Path = ROOT) -> list[Step]:
    """Per app with a same-named scheme in project.yml (feature 019 T-A02-115): unit and UI tests on `runtime`."""
    spec = (root / "project.yml").read_text() if (root / "project.yml").is_file() else ""
    schemes = set(re.findall(r"^  ([A-Za-z0-9]+):\n    build:", spec, flags=re.M))
    # The one app runs in the chunked steps of unified_app_steps (UA-F10); the whole-scheme run could exceed ten minutes.
    return [xcode_test("VisualCore.xcodeproj", app.name, runtime, app.name, stamp, f"app-{kebab(app.name)}-{tag(runtime)}")
            for app in app_dirs(root) if app.name in schemes and app.name != "VisualCore"]


def app_release_steps(root: Path = ROOT) -> list[Step]:
    """Per app with docs/apps/<slug>/release.json (feature 017 T-A01-602): an unsigned generic-iOS Release build, then
    the shipping-symbol, privacy-manifest and release-readiness checks on the built app."""
    out: list[Step] = []
    spec = (root / "project.yml").read_text() if (root / "project.yml").is_file() else ""
    schemes = set(re.findall(r"^  ([A-Za-z0-9]+):\n    build:", spec, flags=re.M))
    for config in sorted(root.glob("docs/apps/*/release.json")):
        slug = config.parent.name
        try:
            data = json.loads(config.read_text())
            scheme = data["scheme"]
        except (ValueError, KeyError):
            continue
        if spec and scheme not in schemes:
            continue   # a retired standalone app (feature 193, research R9): its scheme is gone with its targets
        derived = f"Build/DerivedData/release-{scheme}-Release"
        app = f"{derived}/Build/Products/Release-iphoneos/{scheme}.app"
        out.append(Step(f"app-release-{slug}", [PY, "-c",
            "import subprocess,sys;a=sys.argv[1:];"
            "steps=[['xcodebuild','build','-project','VisualCore.xcodeproj','-scheme',a[0],'-configuration','Release',"
            "'-destination','generic/platform=iOS','-derivedDataPath',a[1],'CODE_SIGNING_ALLOWED=NO'],"
            "[sys.executable,'scripts/check_release_symbols.py','--app',a[2]],"
            "[sys.executable,'scripts/check_privacy_manifest.py','--app',a[2]],"
            "[sys.executable,'scripts/check_app_release.py','--app',a[2],'--config',a[3]]];"
            "sys.exit(next((r for r in (subprocess.run(c).returncode for c in steps) if r),0))",
            scheme, derived, app, str(config.relative_to(root))]))
    return out


def missing_projects(argv: list[str], cwd: Path) -> list[tuple[Path, Path]]:
    """(project, XcodeGen spec) for every `.xcodeproj` named in `argv` that does not exist yet. Generated projects are
    gitignored, so a fresh clone has none (setup.md §8, Mac Studio 2026-11-11). The spec is `<dir>/<name>.yml`, or
    `<dir>/project.yml` for VisualCore.xcodeproj."""
    out: list[tuple[Path, Path]] = []
    for arg in argv:
        if not arg.endswith(".xcodeproj"):
            continue
        project = (cwd / arg) if not Path(arg).is_absolute() else Path(arg)
        if project.exists():
            continue
        for spec in (project.with_suffix(".yml"), project.parent / "project.yml"):
            if spec.is_file():
                if (project, spec) not in out:
                    out.append((project, spec))
                break
    return out


def run_step(step: Step, log_dir: Path, udids: dict[str, str]) -> Result:
    log = log_dir / f"{step.name}.log"
    argv = list(step.argv)
    start = time.time()
    with open(log, "w") as out:
        try:
            if step.needs_simulator:
                if step.needs_simulator not in udids:
                    udids[step.needs_simulator] = simulator_udid(step.needs_simulator)
                argv = [a.replace("{udid}", udids[step.needs_simulator]) for a in argv]
            code = 0
            for project, spec in missing_projects(argv, step.cwd):
                out.write(f"Project missing ({project.name}); generating it first:\n$ xcodegen generate --spec {spec}\n")
                out.flush()
                code = subprocess.run(["xcodegen", "generate", "--spec", str(spec)], cwd=spec.parent, stdout=out,
                                      stderr=subprocess.STDOUT, timeout=step.timeout).returncode
                if code != 0:
                    break
            if code == 0:
                out.write("$ " + " ".join(argv) + "\n")
                out.flush()
                code = subprocess.run(argv, cwd=step.cwd, stdout=out, stderr=subprocess.STDOUT, timeout=step.timeout).returncode
            status = "pass" if code == 0 else "fail"
        except subprocess.TimeoutExpired:
            code, status = None, "timeout"
            out.write(f"\nTIMEOUT after {step.timeout}s\n")
        except (OSError, RuntimeError) as e:
            code, status = None, "error"
            out.write(f"\nERROR: {e}\n")
    return Result(step.name, status, code, round(time.time() - start, 1), str(log), argv)


def select(all_steps: list[Step], only: list[str] | None, skip: list[str] | None) -> list[Step]:
    names = {s.name for s in all_steps}
    for n in (only or []) + (skip or []):
        if n not in names:
            raise SystemExit(f"unknown step: {n} (see --list)")
    chosen = [s for s in all_steps if not only or s.name in only]
    return [s for s in chosen if s.name not in (skip or [])]


def summarize(results: list[Result]) -> dict:
    passed = sum(r.status == "pass" for r in results)
    return {"schema": 1, "result": "pass" if results and passed == len(results) else "fail",
            "passed": passed, "total": len(results), "steps": [r.__dict__ for r in results]}


def main(argv: list[str] | None = None, step_factory=steps) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--only", nargs="+")
    ap.add_argument("--skip", nargs="+")
    ap.add_argument("--json", type=Path, help="summary path (default: the run's log directory)")
    ap.add_argument("--log-dir", type=Path)
    a = ap.parse_args(argv)
    stamp = dt.datetime.now().strftime("%Y%m%dT%H%M%S")
    chosen = select(step_factory(stamp), a.only, a.skip)
    if a.list:
        for s in chosen:
            print(f"{s.name}: {' '.join(s.argv)}")
        return 0
    log_dir = a.log_dir or ROOT / ".autonomy" / "logs" / f"release-check-{stamp}"
    log_dir.mkdir(parents=True, exist_ok=True)
    udids: dict[str, str] = {}
    results = []
    for s in chosen:
        print(f"[{len(results) + 1}/{len(chosen)}] {s.name} …", flush=True)
        r = run_step(s, log_dir, udids)
        results.append(r)
        print(f"    {r.status.upper()} ({r.seconds}s) {r.log}", flush=True)
    summary = summarize(results)
    path = a.json or log_dir / "summary.json"
    path.write_text(json.dumps(summary, indent=2) + "\n")
    print(f"\n{'step':42} {'status':8} seconds")
    for r in results:
        print(f"{r.name:42} {r.status:8} {r.seconds}")
    print(f"\n{summary['result'].upper()}: {summary['passed']}/{summary['total']} steps passed; summary {path}")
    return 0 if summary["result"] == "pass" else 1


if __name__ == "__main__":
    sys.exit(main())
