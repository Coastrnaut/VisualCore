#!/usr/bin/env python3
"""Read-only audit probe for R04-F04: the Round 4 geometry needs, their verdicts, and a check that every declaration
named exists in Packages/VisualCore/Sources (declaration line found by a regular expression).

Usage: python3 audit_round4_geometry.py <repository root> [--audit <document>]

Verdicts: covered (one existing builder), composition (existing builders composed), lift L1 ... L4 (served by one of the
four builders this feature added), pending (a lift of another gate that is not built yet), portrayal (shader or render
feature, not geometry).

With --audit the document is compared too: every `Name` file.swift:line in it must be the place where that declaration
stands now, and it must hold one table row per need, under the heading of its family, with the games, the declarations
and the verdict listed here, and the verdict totals. A relative document path is read from the current folder.

Exit codes: 0 when everything agrees; 1 on any miss (each is printed, table misses with their row).
"""
import argparse
import json
import pathlib
import re
import sys

SOURCES = "Packages/VisualCore/Sources"

# name -> (file relative to Sources, regex of the declaration)
DECL = {
    "PolytopeMeshes.mesh": ("VisualCoreScenes/PolytopeMeshes.swift", r"public static func mesh\(_ polytope"),
    "PolytopeMeshes.chamfered": ("VisualCoreScenes/PolytopeMeshes.swift", r"public static func chamfered\("),
    "PolytopeMeshes.edgeTubes": ("VisualCoreScenes/PolytopeMeshes.swift", r"public static func edgeTubes\("),
    "HarmonicCurves.samples": ("VisualCoreScenes/HarmonicCurves.swift", r"public static func samples\("),
    "Mesh.ribbon": ("VisualCoreScenes/CurveMeshes.swift", r"public static func ribbon\("),
    "Mesh.tube(samples:)": ("VisualCoreScenes/CurveMeshes.swift", r"public static func tube\(samples:"),
    "Mesh.merged": ("VisualCoreScenes/CurveMeshes.swift", r"public static func merged\("),
    "Mesh.tube(path:)": ("VisualCoreScenes/MeshShapes.swift", r"public static func tube\(path:"),
    "Mesh.surface": ("VisualCoreScenes/MeshShapes.swift", r"public static func surface\("),
    "Mesh.revolution": ("VisualCoreScenes/MeshShapes.swift", r"public static func revolution\("),
    "Mesh.extrusion": ("VisualCoreScenes/MeshShapes.swift", r"public static func extrusion\("),
    "Mesh.bevelledBox": ("VisualCoreScenes/MeshShapes.swift", r"public static func bevelledBox\("),
    "Mesh.strip": ("VisualCoreScenes/MeshShapes+Strip.swift", r"public static func strip\("),
    "Mesh.cube": ("VisualCoreScenes/MeshGenerators.swift", r"public static func cube\("),
    "Mesh.uvSphere": ("VisualCoreScenes/MeshGenerators.swift", r"public static func uvSphere\("),
    "Mesh.translated": ("VisualCoreScenes/MeshPlacement.swift", r"public func translated\(by"),
    "Mesh.laidFlat": ("VisualCoreScenes/MeshPlacement.swift", r"public func laidFlat\("),
    "Mesh.flatPrism": ("VisualCoreScenes/MeshPlacement.swift", r"public static func flatPrism\("),
    "Mesh.band": ("VisualCoreScenes/MeshPlacement.swift", r"public static func band\("),
    "Mesh.orthonormalFrame": ("VisualCoreScenes/MeshPlacement.swift", r"public static func orthonormalFrame\("),
    "Mesh.sphere(centre:)": ("VisualCoreScenes/MeshPlacement.swift", r"public static func sphere\(centre:"),
    "Mesh.capsule": ("VisualCoreScenes/MeshPlacement.swift", r"public static func capsule\("),
    "Mesh.sectorRing": ("VisualCoreScenes/MeshPlacement+SectorRing.swift", r"public static func sectorRing\("),
    "Mesh.withFlatNormals": ("VisualCoreScenes/MeshNormals.swift", r"public func withFlatNormals\("),
    "Mesh.subMesh": ("VisualCoreScenes/MeshSelection.swift", r"public func subMesh\("),
    "MeshOutline.annularSector": ("VisualCoreScenes/MeshOutline.swift", r"public static func annularSector\("),
    "MeshOutline.polar": ("VisualCoreScenes/MeshOutline+Polar.swift", r"public static func polar\("),
    "MeshOutline.glyphShape": ("VisualCoreScenes/MeshOutline+HueGlyph.swift", r"public static func glyphShape\("),
    "HeightField.mesh": ("VisualCoreScenes/HeightField.swift", r"public func mesh\(budget"),
    "CurveSampler.sample": ("VisualCoreScenes/CurveSampler.swift", r"public static func sample\("),
    "CurveSamples": ("VisualCoreScenes/CurveSampler.swift", r"public struct CurveSamples"),
    "CatmullRomSpline": ("VisualCoreScenes/CurveSplines.swift", r"public struct CatmullRomSpline"),
    "CurveFrames.parallelTransport": ("VisualCoreScenes/CurveFrames.swift", r"public static func parallelTransport\("),
    "LatticeLayout.cellCentre": ("VisualCoreScenes/LatticeLayout.swift", r"public static func cellCentre\("),
    "LatticeLayout.bed": ("VisualCoreScenes/LatticeLayout.swift", r"public static func bed\("),
    "InstanceOrder.backToFront": ("VisualCoreScenes/InstanceOrder.swift", r"public static func backToFront\("),
    "BatchPlanner.plan": ("VisualCoreScenes/BatchPlanner.swift", r"public static func plan\("),
    "DrawItem": ("VisualCoreScenes/BatchPlanner.swift", r"public struct DrawItem"),
    "ConvexSolid.mesh": ("VisualCoreScenes/ConvexSolid.swift", r"public func mesh\(\) -> Mesh"),
    "ConvexSolid.bounded": ("VisualCoreScenes/ConvexSolid.swift", r"public static func bounded\("),
    "ShadowProjector.project": ("VisualCoreScenes/ShadowProjection.swift", r"public static func project\(mesh:"),
    "ShadowProjector.outline": ("VisualCoreScenes/ShadowProjection.swift", r"public static func outline\(of"),
    "ProjectionPlane.point": ("VisualCoreScenes/ShadowProjection.swift", r"public func point\(of"),
    "SDFShape.glslFunction": ("VisualCoreScenes/SDFShaderSource.swift", r"public func glslFunction\("),
    "SDFShape.intersection": ("VisualCoreScenes/SDFShape.swift", r"public static func intersection\("),
    "MeshBuilder": ("VisualCoreScenes/MeshBuilder.swift", r"public struct MeshBuilder"),
    "ExactPolytope.clipped": ("VisualCoreMath/ExactPolytope.swift", r"public func clipped\(by"),
    "ExactPolytope.placed": ("VisualCoreMath/ExactPolytope+Placement.swift", r"public func placed\(rotation"),
    "PolytopeContact": ("VisualCoreMath/ExactPolytope+Contact.swift", r"public struct PolytopeContact"),
    "HalfSpace.firstExits": ("VisualCoreMath/HalfSpace+Ray.swift", r"public static func firstExits\("),
    # The four lifts of this feature (8 declarations).
    "Mesh.framed": ("VisualCoreScenes/MeshPlacement+Frame.swift", r"public func framed\(origin:"),
    "Mesh.aligned": ("VisualCoreScenes/MeshPlacement+Frame.swift", r"public func aligned\(along"),
    "PolytopeEdge": ("VisualCoreScenes/PolytopeMeshes+Edges.swift", r"public struct PolytopeEdge\b"),
    "PolytopeMeshes.points": ("VisualCoreScenes/PolytopeMeshes+Edges.swift", r"public static func points\("),
    "PolytopeMeshes.edges": ("VisualCoreScenes/PolytopeMeshes+Edges.swift", r"public static func edges\("),
    "PolytopeMeshes.edgeTubes(edges:)": ("VisualCoreScenes/PolytopeMeshes+Edges.swift",
                                         r"public static func edgeTubes\(_ polytope: ExactPolytope, edges:"),
    "Mesh.tickRibbon": ("VisualCoreScenes/CurveMeshes+Ticks.swift", r"public static func tickRibbon\("),
    "Mesh.loft": ("VisualCoreScenes/MeshShapes+Loft.swift", r"public static func loft\("),
    # Lifted by R03-G21-04; the audit's note names SpokeLayout.point, no need does.
    "Mesh.beads": ("VisualCoreScenes/MeshPlacement+Beads.swift", r"public static func beads\("),
    "BeadShape": ("VisualCoreScenes/MeshPlacement+Beads.swift", r"public enum BeadShape\b"),
    "SpokeLayout.point": ("VisualCoreScenes/SpokeLayout.swift", r"public static func point\(around"),
}

F = {"CS": "Crystal solids", "WM": "Wave mathematics", "TP": "Temporal puzzles", "CL": "Chromatic logic",
     "SC": "Shadow construction", "SP": "Spatial puzzles", "WO": "Wave optics", "AG": "Acoustic geometry"}
CS7 = "G01 G02 G03 G04 G19 G20 G25"
TP5 = "G06 G07 G08 G15 G21"
CL3 = "G09 G13 G18"
SC5 = "G10 G11 G12 G14 G17"

# (id, family, games, need (catalog words), verdict, served by)
NEEDS = [
    (1, "CS", CS7,
     "geometry 'generated bevel prisms'",
     "covered",
     ['PolytopeMeshes.chamfered', 'PolytopeMeshes.mesh']),
    (2, "CS", CS7,
     "hero 'beveled polyhedra' with flat facets",
     "covered",
     ['PolytopeMeshes.mesh']),
    (3, "CS", CS7,
     "visual recipe 'thin edge emissive' / G01 'glowing beveled edge networks'",
     "covered",
     ['PolytopeMeshes.edgeTubes']),
    (4, "CS", 'G01 G03 G04 G16',
     "a chosen edge or edge subset glows (G01 'reconfigure edges', G03 flash route, G04 joints, G16 "
      "'selected-edge glow')",
     "lift L2",
     ['PolytopeMeshes.edges', 'PolytopeEdge', 'PolytopeMeshes.edgeTubes(edges:)']),
    (5, "CS", CS7,
     "win 'adjacency topology match': the contact region drawn (a face region, or an edge or vertex region "
      'without faces)',
     "lift L2",
     ['PolytopeContact', 'PolytopeMeshes.points', 'PolytopeMeshes.mesh', 'Mesh.capsule', 'Mesh.sphere(centre:)']),
    (6, "CS", CS7,
     "win 'place, cleave or rotate pieces': placed and cleaved pieces drawn",
     "composition",
     ['ExactPolytope.placed', 'ExactPolytope.clipped', 'PolytopeMeshes.mesh']),
    (7, "CS", CS7,
     "hero 'instanced lattices'",
     "composition",
     ['LatticeLayout.cellCentre', 'DrawItem', 'BatchPlanner.plan', 'InstanceOrder.backToFront']),
    (8, "CS", CS7,
     "hero 'faceted signed-distance fields'",
     "portrayal",
     ['SDFShape.intersection', 'SDFShape.glslFunction']),
    (9, "CS", CS7,
     "geometry 'layered facet reflection and gradient interiors': nested inner shells",
     "lift L1",
     ['Mesh.framed', 'Mesh.translated']),
    (10, "CS", CS7,
     "geometry 'layered facet reflection', hero 'faux dispersion' (shading)",
     "portrayal",
     []),
    (11, "CS", 'G02',
     "'tiny voxel cells snap into new reflective-looking structures'",
     "composition",
     ['Mesh.bevelledBox', 'LatticeLayout.cellCentre', 'Mesh.translated']),
    (12, "CS", 'G03 G25',
     "'gemstone machinery' and beams that 'redirect' through it",
     "composition",
     ['ExactPolytope.clipped', 'PolytopeMeshes.mesh', 'HalfSpace.firstExits', 'Mesh.tube(path:)']),
    (13, "CS", 'G04',
     "'branching octahedron clusters' joined into a canopy",
     "composition",
     ['ExactPolytope.clipped', 'PolytopeMeshes.mesh', 'Mesh.capsule', 'Mesh.merged']),
    (14, "CS", 'G19',
     "'instanced translucent polyhedra form kaleidoscopic architecture'",
     "composition",
     ['ExactPolytope.placed', 'PolytopeMeshes.mesh', 'DrawItem', 'InstanceOrder.backToFront']),
    (15, "CS", 'G20',
     "'tubular spline geometry': transparent ropes",
     "covered",
     ['CatmullRomSpline', 'CurveSampler.sample', 'Mesh.tube(samples:)']),
    (16, "CS", 'G20',
     "'interlocking crystal loops' at arbitrary tilts",
     "lift L1",
     ['Mesh.aligned', 'Mesh.band', 'Mesh.tube(path:)']),
    (17, "CS", 'G25',
     "'stack rotating faceted platforms'",
     "composition",
     ['MeshOutline.polar', 'Mesh.flatPrism', 'Mesh.revolution', 'Mesh.withFlatNormals']),
    (18, "WM", 'G05',
     "geometry 'parallel-transport ribbons'",
     "covered",
     ['HarmonicCurves.samples', 'Mesh.ribbon', 'CurveFrames.parallelTransport']),
    (19, "WM", 'G05',
     "hero 'Fourier curve meshes'",
     "covered",
     ['HarmonicCurves.samples', 'Mesh.tube(samples:)']),
    (20, "WM", 'G05',
     "hero 'interference heightfields'",
     "covered",
     ['HeightField.mesh', 'Mesh.surface']),
    (21, "WM", 'G05',
     "'reveal resonant contours on solids', 'interference color', 'normal-based emission'",
     "portrayal",
     []),
    (22, "WM", 'G05',
     "'expose a hidden geometric object'",
     "composition",
     ['ExactPolytope.clipped', 'PolytopeMeshes.mesh', 'Mesh.revolution']),
    (23, "TP", TP5,
     "geometry 'motion trails' coded by tick (G08 past and future arcs, G21 branching past, G06 retrace, "
      'G15 stacked)',
     "lift L3",
     ['Mesh.tickRibbon', 'Mesh.ribbon', 'CurveSamples']),
    (24, "TP", TP5,
     "geometry 'ghost snapshots' (one marker per earlier tick)",
     "covered",
     ['Mesh.beads', 'BeadShape']),
    (25, "TP", TP5,
     "geometry 'reversible shader deformation'",
     "portrayal",
     []),
    (26, "TP", 'G06',
     "'translucent ghost marbles retrace glowing splines'",
     "covered",
     ['Mesh.sphere(centre:)', 'CatmullRomSpline', 'Mesh.tube(samples:)']),
    (27, "TP", 'G07',
     "'carve a stone', 'successive glowing temporal shadow maps'",
     "composition",
     ['ExactPolytope.clipped', 'PolytopeMeshes.mesh', 'ShadowProjector.project', 'Mesh.flatPrism']),
    (28, "TP", 'G08',
     "hourglass and 'falling pearls'",
     "covered",
     ['Mesh.revolution', 'Mesh.sphere(centre:)']),
    (29, "TP", 'G15',
     "'stacked orbit trails' (closed loops on tilted planes, one layer per loop)",
     "composition",
     ['CurveSamples', 'Mesh.ribbon', 'Mesh.translated']),
    (30, "CL", CL3,
     "geometry 'translucent solids'",
     "covered",
     ['PolytopeMeshes.mesh', 'Mesh.bevelledBox', 'InstanceOrder.backToFront']),
    (31, "CL", CL3,
     "geometry 'emissive edge tubes'",
     "covered",
     ['PolytopeMeshes.edgeTubes']),
    (32, "CL", CL3,
     "hero 'spline light tubes'",
     "covered",
     ['CatmullRomSpline', 'CurveSampler.sample', 'Mesh.tube(samples:)']),
    (33, "CL", CL3,
     "geometry 'GLSL color wheel' (the wheel's sectors)",
     "composition",
     ['MeshOutline.annularSector', 'Mesh.flatPrism', 'Mesh.sectorRing']),
    (34, "CL", CL3,
     "hero 'procedural glass polygons'",
     "covered",
     ['Mesh.flatPrism', 'MeshOutline.polar', 'MeshOutline.glyphShape']),
    (35, "CL", 'G09',
     "'spiraling spectral particles converge on a bright core'",
     "portrayal",
     []),
    (36, "CL", 'G13',
     "'layered cubes' forming 'volumetric patterns'",
     "composition",
     ['LatticeLayout.cellCentre', 'Mesh.bevelledBox', 'DrawItem']),
    (37, "CL", 'G18',
     "'transparent tube networks', 'branching tubes'",
     "composition",
     ['Mesh.tube(path:)', 'Mesh.sphere(centre:)', 'Mesh.merged']),
    (38, "SC", SC5,
     "hero 'procedural solids' (occluders)",
     "covered",
     ['PolytopeMeshes.mesh', 'ConvexSolid.mesh', 'Mesh.revolution']),
    (39, "SC", SC5,
     "hero 'CPU polygonal 3D shadow projections' drawn on the receiver",
     "composition",
     ['ShadowProjector.project', 'ShadowProjector.outline', 'Mesh.flatPrism']),
    (40, "SC", SC5,
     "geometry 'light shaft geometry'",
     "lift L4",
     ['Mesh.loft', 'ShadowProjector.outline', 'ProjectionPlane.point']),
    (41, "SC", SC5,
     "hero 'soft shadow approximation' (a penumbra band around the outline)",
     "lift L4",
     ['Mesh.loft', 'ShadowProjector.outline']),
    (42, "SC", 'G11 G14',
     "'orbital rings', 'concentric iridescent edges', 'orbital shadow choreography' on tilted planes",
     "lift L1",
     ['Mesh.aligned', 'Mesh.band', 'Mesh.tube(path:)']),
    (43, "SC", 'G12',
     "'slowly morphing signed-distance solid'",
     "portrayal",
     ['SDFShape.glslFunction']),
    (44, "SC", 'G14',
     "'planets and lamps'",
     "covered",
     ['Mesh.sphere(centre:)', 'Mesh.uvSphere']),
    (45, "SC", 'G17',
     "'maze geometry', sundial",
     "composition",
     ['LatticeLayout.bed', 'Mesh.bevelledBox', 'Mesh.flatPrism']),
    (46, "SP", 'G16',
     "'translucent prisms' facing arbitrary directions",
     "lift L1",
     ['Mesh.framed', 'Mesh.extrusion']),
    (47, "SP", 'G16',
     "'SDF-style surfaces'",
     "portrayal",
     ['SDFShape.glslFunction']),
    (48, "SP", 'G16',
     "'wavelength-band beams'",
     "covered",
     ['Mesh.tube(path:)', 'Mesh.capsule']),
    (49, "WO", 'G22 G24',
     "geometry 'beam cylinders'",
     "covered",
     ['Mesh.tube(path:)']),
    (50, "WO", 'G22 G24',
     "hero 'analytic beam volumes' (widening cones along a beam)",
     "lift L1",
     ['Mesh.aligned', 'Mesh.revolution']),
    (51, "WO", 'G22 G24',
     "'projected caustics', 'chromatic dispersion approximations', 'SDF optics', 'gradient materials'",
     "portrayal",
     []),
    (52, "WO", 'G22',
     "'faceted prism towers', 'faceted gems'",
     "composition",
     ['ExactPolytope.clipped', 'PolytopeMeshes.chamfered', 'PolytopeMeshes.mesh', 'Mesh.flatPrism']),
    (53, "WO", 'G24',
     "'shape virtual lenses' on an optical axis, 'glass furnace'",
     "lift L1",
     ['Mesh.aligned', 'Mesh.revolution']),
    (54, "AG", 'G23',
     "geometry 'expanding ring meshes'",
     "covered",
     ['Mesh.band', 'Mesh.sectorRing']),
    (55, "AG", 'G23',
     "geometry 'volumetric-look pulse shells'",
     "covered",
     ['Mesh.sphere(centre:)']),
    (56, "AG", 'G23',
     "geometry 'glowing distance bands'",
     "portrayal",
     []),
    (57, "AG", 'G23',
     "hero 'instanced line meshes'",
     "composition",
     ['Mesh.tube(path:)', 'Mesh.strip', 'DrawItem']),
    (58, "AG", 'G23',
     "'iridescent sheet deformations', 'tilt sound-sensitive glass'",
     "lift L1",
     ['Mesh.framed', 'Mesh.surface', 'HeightField.mesh']),
]


NEED_COUNT = 58
VERDICTS = ("covered", "composition", "lift", "pending", "portrayal")

# A citation in the document: a name in backticks, one space, then file.swift:line relative to the sources folder.
CITATION = re.compile(r"`([^`\n]+)` ([\w/+.-]+\.swift:\d+)")
PLACE = re.compile(r"[\w/+.-]*\.swift:\d+")
SHORT_PLACE = re.compile(r"(?:^|[\s(`]):\d+")


def check(root):
    """The place of every declaration of DECL, and the names whose declaration was not found."""
    missing = []
    found = {}
    for name, (rel, rx) in DECL.items():
        path = root / SOURCES / rel
        text = path.read_text(encoding="utf-8") if path.exists() else ""
        line = None
        for k, l in enumerate(text.split("\n"), 1):
            if re.search(rx, l):
                line = k
                break
        if line is None:
            missing.append(name)
        else:
            found[name] = f"{rel}:{line}"
    return found, missing


def check_row(line, heading, found, seen):
    """The misses of one need row: number, family heading, games, declarations with their places, verdict."""
    cells = [cell.strip() for cell in line.strip().strip("|").split(" | ")]
    number = int(cells[0])
    row = next((entry for entry in NEEDS if entry[0] == number), None)
    if row is None:
        return [f"row {number}: no such need"]
    if number in seen:
        return [f"row {number}: listed twice"]
    seen.add(number)
    if len(cells) != 6:
        return [f"row {number}: {len(cells)} cells, expected 6"]
    problems = []
    if F[row[1]] not in heading:
        problems.append(f"row {number}: stands under '{heading}', expected {F[row[1]]}")
    if re.findall(r"G\d\d", cells[1]) != row[2].split():
        problems.append(f"row {number}: games '{cells[1]}', expected {row[2]}")
    cited = sorted(CITATION.findall(cells[3]))
    expected = sorted((name, found.get(name, "MISSING")) for name in row[5])
    for name, place in cited:
        if (name, place) not in expected:
            wanted = dict(expected).get(name, "no citation")
            problems.append(f"row {number}: `{name}` cited at {place}, expected {wanted}")
    for name in sorted(set(row[5]) - {name for name, _ in cited}):
        problems.append(f"row {number}: `{name}` is not cited")
    if len(cited) != len({name for name, _ in cited}):
        problems.append(f"row {number}: a declaration is cited twice")
    if cells[5] != row[4]:
        problems.append(f"row {number}: verdict '{cells[5]}', expected '{row[4]}'")
    return problems


def check_document(path, found, tally):
    """Every miss of the audit document, and the number of places it cites."""
    try:
        lines = path.read_text(encoding="utf-8").split("\n")
    except (OSError, UnicodeDecodeError) as error:
        return [f"document not readable: {error}"], 0
    problems = []
    seen = set()
    totals = {}
    heading = ""
    count = 0
    for k, line in enumerate(lines, 1):
        if line.startswith("#"):
            heading = line.lstrip("# ")
        cited = CITATION.findall(line)
        places = PLACE.findall(line)
        count += len(places)
        if len(cited) != len(places) or SHORT_PLACE.search(line):
            problems.append(f"line {k}: a file:line without its `Name` or its file")
        if re.match(r"\| \d+ \|", line):
            problems += check_row(line, heading, found, seen)
            continue
        for name, place in cited:
            if found.get(name) != place:
                problems.append(f"line {k}: `{name}` cited at {place}, declared at {found.get(name, 'no known place')}")
        total = re.match(r"\| (\w+) \| (\d+) \|", line)
        if total and total.group(1) in VERDICTS:
            totals[total.group(1)] = int(total.group(2))
    for row in NEEDS:
        if row[0] not in seen:
            problems.append(f"row {row[0]}: missing")
    if totals != tally:
        problems.append(f"verdict totals {totals}, expected {tally}")
    return problems, count


def main():
    parser = argparse.ArgumentParser(description="Check the Round 4 geometry audit against the sources.")
    parser.add_argument("root", nargs="?", type=pathlib.Path, default=pathlib.Path("."), help="repository root")
    parser.add_argument("--audit", type=pathlib.Path, help="audit document whose file:line entries are compared")
    args = parser.parse_args()
    found, missing = check(args.root)
    used = sorted({n for row in NEEDS for n in row[5]})
    unknown = [n for n in used if n not in DECL]
    tally = {verdict: 0 for verdict in VERDICTS}
    for row in NEEDS:
        tally[row[4].split()[0]] += 1
    lifts = {}
    for row in NEEDS:
        if row[4].startswith("lift"):
            lifts.setdefault(row[4].split()[1], set()).update(row[2].split())
    print(json.dumps({"needs": len(NEEDS), "families": len({row[1] for row in NEEDS}),
                      "games": len({g for row in NEEDS for g in row[2].split()}), "tally": tally,
                      "declarations_named": len(used), "declarations_found": len([n for n in used if n in found]),
                      "missing": missing, "unknown": unknown,
                      "lift_callers": {k: sorted(v) for k, v in sorted(lifts.items())}}, indent=1))
    for n in used:
        print(n, found.get(n, "MISSING"))
    problems = [f"declaration not found: {n}" for n in missing] + [f"name not in DECL: {n}" for n in unknown]
    if [row[0] for row in NEEDS] != list(range(1, NEED_COUNT + 1)):
        problems.append(f"the needs are not numbered 1 to {NEED_COUNT}")
    if args.audit:
        misses, count = check_document(args.audit, found, tally)
        problems += misses
        print(f"audit document: {count} file:line entries compared")
    for problem in problems:
        print("MISS", problem)
    print(f"FAIL {len(problems)} misses" if problems else f"PASS {len(NEEDS)} needs, {len(used)} declarations")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
