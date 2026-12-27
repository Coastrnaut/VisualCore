# Quickstart: validating R03-G16-07

Run from the repository root at a commit with the tasks done, each command through the run-check form in
[plan.md](plan.md) §Run-checks (row numbers below).

1. **Model (no build, no run-check; T-R03G1607-002).**
   `python3 -I -B .autonomy/private/lead-scripts/g1607/g1607_model.py` ends with `RESULT PASS`.
2. **Rules and texts (rows 5–9).** Progress, tutorial and feedback suites pass. By eye, in the printed
   `PROBE cv-sentence` lines: cv-001 one turn past its answer says "Chamber 1 shows hue 7 (square, two marks), wants
   hue 6 (square, one mark)."
3. **Marks and first view (rows 10–11).** The clue suite passes; `PROBE first-view 200/200`.
4. **Nothing earlier moved (rows 12–16, 20).** Nine progress suites, the scene suites, three pins, shared sources.
5. **iOS 27.2 (rows 25–29).** Export the commit, build once, run the guide and earlier suites. Expected: marks within
   2/255 of the twin, `PROBE uniform-vectors` 41, 39, 44 and 42 for classes 9 … 12, six stills written.
6. **Look at the stills in greyscale.** All are iOS 27.2, tier 0, beat 0, after the glow. The square ones have 1,024 ×
   1,024 px, the portrait 390 × 844 px. The close still looks from yaw 0.6, pitch 1.2, distance 1.2 r; the celebration
   still has factor 1.25 and Reduce Flashing. Marks are on in every still but the portrait.

   | Still | Must show |
   |---|---|
   | `cv-001-past-clues` | room 1: square with stripes; beacon: square, solid |
   | `cv-042-leak-clues` | room 3 lit; its star crosshatched |
   | `cv-081-start-clues` | marks on every lit floor of depth 1; deeper marks may be unreadable (R1) |
   | `cv-081-close-clues` | the depth-3 marks, readable |
   | `cv-001-celebration-reduced` | the marks still visible in the brighter glow |
   | `cv-081-portrait` | the whole vault inside the frame |

   Seen on 2026-12-26 (iOS 27.2 simulator, colour and greyscale; not device evidence):

   - `cv-001-past-clues`: room 1 shows striped squares, the outer vault solid triangles; both stay clear in grey.
   - `cv-001-celebration-reduced`: the triangles stay visible inside the bright pool and the held square beacon.
   - `cv-042-leak-clues`: room 3 is lit with crosshatched squares on its floor, its star carries the crosshatch, and
     the dark room shows no mark.
   - `cv-081-start-clues`: both depth-1 floors show their marks (dots left, stripes right); deeper marks cannot be told
     apart, as R1 says.
   - `cv-081-close-clues`: the depth-3 marks can be read: stripes in the upper room, dots in the two lower ones, the
     diamond outline at the room's middle. Their cells are only just above the 12 pixels of plan §Mark size at this
     size; the model gives 32 pixels on an upright phone. Lowest contrast 1.46 (room 1) and 1.52 (room 7).
   - `cv-081-portrait`: the whole vault lies inside the frame with a margin on both sides.

7. **Closing (rows 30–37).** CI mirror, documents, script tests, steering validator, catalog last.

Not covered here: VoiceOver, Switch Control, largest text on a device and system audits (device testing); iOS 26.5
(X-R03-G16).
