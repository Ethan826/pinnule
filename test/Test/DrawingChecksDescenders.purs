-- | The clearance oracle on the descenders of a level label (P2-T04d
-- | ruling 6): a slant hanging from the label's own line keeps an em / 16
-- | from each glyph's descender box, by `Test.Overlap`'s measure; the own
-- | line itself still crosses the zone. Each case builds its drawing by
-- | hand.
module Test.DrawingChecksDescenders (drawingChecksDescendersSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe, maybe)
import Data.Traversable (sequence, traverse)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Point, Units, fromInt)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), Segment, mkStroke)
import Effect.Aff (Aff)
import Features.Layout.Descenders (clearShift)
import Features.Layout.LineShapes (boxPolygon, hangingSlants)
import Test.DrawingChecks (clearanceFaults)
import Test.Deferred (deferred)
import Test.Fonts (ebGaramondMetrics)
import Test.Generators (at)
import Test.LayoutFixtures (box, level)
import Test.Metrics (descendingMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Stroke = { from ∷ Point, to ∷ Point, width ∷ Int }

drawingChecksDescendersSpec ∷ Spec Unit
drawingChecksDescendersSpec =
  describe "Test.DrawingChecks, the descenders of a level label" do
    it "reports a modifier slant hung under the p of pitch" do
      -- This reproduces the misplaced attachment C05 had before P2-T04d:
      -- baseline, "pitch" at (400, -175), and the slant hanging at 400.
      -- p's box runs from 400 + 30 to 400 + 533 and 456 below the
      -- baseline, and the slant starts under it.
      faults ← pitchFaults
      faults `shouldEqual`
        [ near (stroke 400 0 3766 5712 75) "p" "pitch" ]
    it "lets a hanging slant stand exactly the margin from a descender" do
      -- a's box runs from 0 to 960, from the baseline at -175 down to
      -- 145. A 130-unit stroke reaches 56 units left of its start.
      -- From 1116 that is 1060, exactly 100,
      -- an em / 16, past 960. No other axis parts them sooner.
      fixedFaults [ ownLine, hanging 1116 ] `shouldEqual` pure []
    it "reports a hanging slant one unit nearer than the margin" do
      fixedFaults [ ownLine, hanging 1115 ]
        `shouldEqual` pure [ near (hanging 1115) "a" "ab" ]
    it "still lets the own line cross the descender zone" do
      fixedFaults [ ownLine ] `shouldEqual` pure []
    it "checks the steep arm at the word's edge as an ordinary stroke" $
      deferred \_ →
        fixedFaults (forkStrokes [ hanging 1116 ]) `shouldEqual`
          pure [ crossing upperArm "ab" ]
    it "finds only the true slant at the lines and apex of a steep fork" $
      deferred \_ →
        slantStarts (forkStrokes [ hanging 1116 ]) `shouldEqual`
          pure [ [ at 1116 0 ], [], [] ]
    it "excludes tucked arms at their starts, tine heights and apex" $
      deferred \_ →
        map (startsAtHeights [ -56, 0, 560, 1120, 1176 ]) tuckedFork
          `shouldEqual` pure [ [], [], [], [], [] ]
    it "excludes mitered arms and still finds the hanging slant" $
      deferred \_ →
        map (startsAtHeights [ 0, 560, 1120 ]) (miteredFork (hanging 1116))
          `shouldEqual` pure [ [ at 1116 0 ], [], [] ]
    it "moves the true slant a unit for a descender beside the steep arm" $
      deferred \_ →
        slantShift (forkStrokes [ hanging 1115 ]) `shouldEqual`
          pure (fromInt 1)
    it "reports a hanging slant's continuation near a descender" do
      -- b's box runs from 960 + 1000 to 960 + 1500 and 5000 below the
      -- baseline. The slant hanging at 0 stops at 560, clear of it; its
      -- continuation on from there along (33, 56) crosses it further down.
      deepFaults [ ownLine, hanging 0, continuation ]
        `shouldEqual` pure [ near continuation "b" "ab" ]
  where
  ownLine = stroke (-1000) 0 5000 0 150
  hanging x = stroke x 0 (x + 330) 560 130
  continuation = stroke 330 560 3300 5600 130

-- | The upper line ends at the word's advance (1920). The upper arm
-- | overlaps the empty descender zone by its butt cap. Its reflected
-- | partner ends at the same apex, at y = 560.
forkStrokes ∷ Array Stroke → Array Stroke
forkStrokes slants =
  [ stroke (-1000) 0 1920 0 150
  , upperArm
  , stroke 1920 1120 2250 560 75
  , stroke (-1000) 1120 1920 1120 150
  , stroke 2250 560 5500 560 150
  ] <> slants

upperArm ∷ Stroke
upperArm = stroke 1920 0 2250 560 75

slantStarts ∷ Array Stroke → Maybe (Array (Array Point))
slantStarts strokes = startsAtHeights [ 0, 560, 1120 ]
  <$> traverse primitiveOf strokes

startsAtHeights ∷ Array Int → Array Primitive → Array (Array Point)
startsAtHeights heights primitives = map startsAt heights
  where
  startsAt height = map startOf
    (hangingSlants (fromInt height) primitives)

  startOf ∷ Segment → Point
  startOf = _.from

-- | At 75 units of width, the steep cap needs one 33 by 56 step.
tuckedFork ∷ Maybe (Array Primitive)
tuckedFork = traverse primitiveOf
  [ stroke (-1000) 0 1920 0 150
  , stroke 1887 (-56) 2250 560 75
  , stroke 1887 1176 2250 560 75
  , stroke (-1000) 1120 1920 1120 150
  , stroke 2250 560 5500 560 150
  ]

miteredFork ∷ Stroke → Maybe (Array Primitive)
miteredFork slant = do
  light ← mkStroke (fromInt 75) Solid
  modifier ← primitiveOf slant
  pure [ turn light 0, turn light 1120, modifier ]
  where
  turn light height = CornerPrimitive
    { from: at (-1000) height
    , corner: at 1920 height
    , to: at 2250 560
    , stroke: light
    }

-- | The slant's left edge at x = 1115 is x = 1059. One unit right
-- | leaves the 100-unit margin from the descender ending at 960.
slantShift ∷ Array Stroke → Maybe Units
slantShift strokes = shiftOf <$> sequence (map primitiveOf strokes)
  where
  shiftOf primitives = clearShift clearance primitives mempty
  clearance =
    { height: mempty
    , margin: fromInt 100
    , boxes:
        [ boxPolygon (at 0 (-175))
            { left: mempty
            , right: fromInt 960
            , depth: fromInt 320
            , character: "a"
            }
        ]
    }

crossing ∷ Stroke → String → String
crossing mark text =
  "stroke " <> show mark.from <> " " <> show mark.to <> " crosses label " <>
    show text

-- | The faults of the strokes and the label "ab" at (0, -175), in the
-- | fixed metric where b descends from 1000 to 1500 and 5000 down.
deepFaults ∷ Array Stroke → Maybe (Array String)
deepFaults strokes =
  clearanceFaults metrics (fromInt 175) <$> drawingOf strokes
    (level "ab" 0 (-175))
  where
  metrics = descendingMetrics
    [ Tuple "b" { left: 1000, right: 1500, depth: 5000 } ]

-- | The fault for a stroke within the margin of a glyph's descender.
near ∷ Stroke → String → String → String
near { from, to } character text = "stroke " <> show from <> " " <> show to
  <> " comes within 100 of the descender of "
  <> show character
  <> " in label "
  <> show text

stroke ∷ Int → Int → Int → Int → Int → Stroke
stroke fromX fromY toX toY width =
  { from: at fromX fromY, to: at toX toY, width }

-- | The faults of C05's pitch, its line and its slant, in EB Garamond.
pitchFaults ∷ Aff (Array String)
pitchFaults = do
  measuring ← ebGaramondMetrics
  either failed (pure <<< faultsIn) measuring
  where
  failed reason = fail reason $> []
  strokes = [ stroke 0 0 15596 0 150, stroke 400 0 3766 5712 75 ]
  faultsIn metrics = maybe [ "a stroke width refused" ]
    (clearanceFaults metrics (fromInt 175))
    (drawingOf strokes (level "pitch" 400 (-175)))

-- | The faults of the strokes and the label "ab" at (0, -175), in the
-- | fixed metric where a descends from 0 to 960 and 320 down.
fixedFaults ∷ Array Stroke → Maybe (Array String)
fixedFaults strokes =
  clearanceFaults metrics (fromInt 175) <$> drawingOf strokes
    (level "ab" 0 (-175))
  where
  metrics = descendingMetrics
    [ Tuple "a" { left: 0, right: 960, depth: 320 } ]

drawingOf ∷ Array Stroke → Primitive → Maybe Drawing
drawingOf strokes label = drawingWith <$> sequence (map primitiveOf strokes)
  where
  drawingWith segments =
    { bounds: box (-20000) (-20000) 20000 20000
    , primitives: Array.snoc segments label
    }

primitiveOf ∷ Stroke → Maybe Primitive
primitiveOf { from, to, width } =
  segmentWith <$> mkStroke (fromInt width) Solid
  where
  segmentWith solid = SegmentPrimitive { from, to, stroke: solid }
