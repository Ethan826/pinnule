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
import Data.Traversable (sequence)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Point, fromInt)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), mkStroke)
import Effect.Aff (Aff)
import Test.DrawingChecks (clearanceFaults)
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
    it "reports C05's committed slant under the p of pitch" do
      -- test/fixtures/p2-t03-corpus/C05.svg, before P2-T04d: the
      -- baseline, "pitch" at (400, -175), and the slant hanging at 400.
      -- p's box runs from 400 + 30 to 400 + 533 and 456 below the
      -- baseline, and the slant starts under it.
      faults ← pitchFaults
      faults `shouldEqual`
        [ near (stroke 400 0 3463 4084 75) "p" "pitch" ]
    it "lets a hanging slant stand exactly the margin from a descender" do
      -- a's box runs from 0 to 960, from the baseline at -175 down to
      -- 145. The slant's stroke, 75 wide, has its leftmost corner 4/10 ×
      -- 75 = 30 left of its start: from 1090 that is 1060, exactly 100,
      -- an em / 16, past 960. No other axis parts them sooner.
      fixedFaults [ ownLine, hanging 1090 ] `shouldEqual` pure []
    it "reports a hanging slant one unit nearer than the margin" do
      fixedFaults [ ownLine, hanging 1089 ]
        `shouldEqual` pure [ near (hanging 1089) "a" "ab" ]
    it "still lets the own line cross the descender zone" do
      fixedFaults [ ownLine ] `shouldEqual` pure []
    it "reports a hanging slant's continuation near a descender" do
      -- b's box runs from 960 + 1000 to 960 + 1500 and 5000 below the
      -- baseline. The slant hanging at 0 stops at 400, clear of it; its
      -- continuation on from there along (3, 4) crosses it, 2613 to
      -- 3280 down.
      deepFaults [ ownLine, hanging 0, continuation ]
        `shouldEqual` pure [ near continuation "b" "ab" ]
  where
  ownLine = stroke (-1000) 0 5000 0 150
  hanging x = stroke x 0 (x + 300) 400 75
  continuation = stroke 300 400 3300 4400 75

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
  strokes = [ stroke 0 0 15596 0 150, stroke 400 0 3463 4084 75 ]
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
