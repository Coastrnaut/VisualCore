# Data model: R02-G25-03

| Entity | Fields | Rules |
|---|---|---|
| `StarlightSurveyorsSceneSnapshot` | level, play state, report, sky, crystal fraction f, view (1) | immutable |
| `StarlightSurveyorsTier` | name, index, ring and tube segments, star detail, sparkle, dust, glow (2) | richest first |
| `StarlightSurveyorsPalette` | the 26 named colours of clarification Q2 (ink low … glow) | equal in Swift and GLSL |
| `StarlightSurveyorsElement` | kind (3), index, item, centre | painter's order of research R4 |
| `StarlightSurveyorsReferencePoint` | kind (4), index, centre | projected by the CPU reference (Q5) |
| `StarlightSurveyorsViewCamera` | eye, target, fovY, aspect, near, far, view, projection | fitted box of research R10 |
| `StarlightSurveyorsExperienceCore` | level number, play, crystal state, opening number, tier | controls of Q4 (5) |

1. Snapshot: the level (stars with kinds and whole-number directions, lenses, near depth, zoom list, turnable gimbals,
   checkpoints of star–lens pairs, budget); the play state (stage, pose, locked poses, actions left); the report
   (locked checkpoint reports with pose, pair reports and glare; the preview; the first failure; wins); the sky: the
   camera coordinates of every star at the current pose (`StarlightSurveyorsSky.camera` at `basis(pose)`) and, for
   plain and bright stars, the kernel-law fractions u, v when drawn (research R3); the view state: failure, budget,
   level number, crystal fraction f, time. It never holds the kernel; f is 0 … 1.
2. Tiers `level-0`, `level-1`, `level-2`: ring segments 96, 48, 24 by 12, 6, 4 around the tube; tube segments 24, 12, 6
   by 8, 6, 3; star detail (falloff, rays, twinkle) true, true, false; sparkle 48, 24, 0; dust 64, 32, 0; glowShells 2,
   1, 0. Draw calls 3, 3, 2.
3. Element kinds (painter's order, research R4): instrument — backdrop, ringOuter, ringMiddle, ringInner, tooth, tick,
   pivot, bezel, plate, lens, constellation, rayTube, gapLine, gaugePlate, zoomDial, pip, actionsBar; sprites —
   stardust, anchor, ghost, plainStar, brightStar, glareCross, designatedStar, edgeMarker, trayMarker, sparkle; glow.
4. Reference kinds: designatedStar, brightStar, plainStar, lensPoint, bezelPoint, plateCorner, pip, actionsBar,
   gaugeMargin.
5. Adapter: digest domain `r02-g25.starlight-surveyors.v1` (level number + play fingerprint; never records, crystal
   fraction, tier or time); snapshot schema 1 `{level, records}` with sorted keys; restore through
   `StarlightSurveyorsPlay.replay(level:records:)`; outcome `won` or `failed` while the play is in that stage, else nil.

Derived from the report and the level (all integers and fractions, research R3): `drawnPairs` (the preview's pairs
while playing; every locked checkpoint's pairs after a commit), `ghostPairs` (the locked checkpoints' pairs while
playing), `isHeld(lens:)` (some drawn pair with that lens has `insideLens`), `glaring` (the preview's glare while
playing, the failure's star and lens after a failed commit), `behind` (required drawn pairs not projected),
`offViewport` (projected required pairs with an edge), `skyPosition(star:)` (u, v for a plain or bright star inside
the viewport and beyond the near depth, else nil), `constellationLines(checkpoint:)` (pairs inside the viewport in
pair order, the loop closed for three or more, the diagonal of pairs 1 and 3 for four), the zoom dial (one segment per
listed zoom, lit up to the current one, the current wider), pips (one per checkpoint, filled when locked), actions bars
(one per budget unit, lit for the actions left), the failing element of a failed play (research R15).

The material table (32 codes: backdrop 0, stardust, anchor, ring, tooth, tick, pivot, bezel, plate, plate rim, lens
ring, lens held, constellation, constellation won, ghost, plain star, bright star, bright halo, glare cross, ray tube,
designated star, edge marker, tray marker, gap line, gauge plate, zoom lit, zoom unlit, pip filled, pip hollow, actions
lit, actions unlit, sparkle 31; a fixed gimbal is the ring, tooth, tick and pivot codes with value 0.6; `a_uv.x` =
code + 0.25 · value + 0.5 when broken) exists twice, in the geometry (`StarlightSurveyorsMaterial`) and in the shaders
(`StarlightSurveyorsShaderMaterial`), and a test pins the two equal, as feature 533's
`theShaderAndGeometryMaterialTablesAgree`.
