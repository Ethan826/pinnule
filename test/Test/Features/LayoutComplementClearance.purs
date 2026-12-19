-- | The complement divider's polygon is part of its extent (P3-T01 ruling
-- | 3), so what stands before it clears its leaning stroke by an em/16
-- | (G2d ruling 3). "Soup is undoubtedly cold." is drawn with the
-- | reference settings and checked by the bounds and clearance oracle.
-- |
-- | The divider stands on the line and rises above it; the verb's slant
-- | hangs below it, so the two never meet, and what the divider is fitted
-- | against includes the slanted text box, which shares the foot's
-- | band even though the actual strokes do not meet. G2d binds that
-- | band before R15's additional half-tall-letter clearance from the
-- | verb's level word. Read both fits from the drawing.
module Test.Features.LayoutComplementClearance
  ( layoutComplementClearanceSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..), maybe)
import Domain.Extent (extentOf, fit)
import Domain.Geometry (Point(..), Units, fromInt, negateUnits, toBigInt)
import Domain.Grammar (Analysis)
import Domain.Grammar.Complement (Complement(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Primitive (Drawing, Primitive(..), Segment)
import Effect.Aff (Aff)
import Features.Layout.Settings (Settings, settingsAt)
import JS.BigInt (BigInt)
import Test.Analyses (adverb, phrase)
import Test.ComplementAnalyses
  ( adjectiveOf
  , complementedOf
  , lifeOfTheSentence
  , oneClause
  , partWith
  )
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.DrawingShapes (labelOf, placedText, placedStroke)
import Test.LayoutFixtures (drawn)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutComplementClearanceSpec ∷ Spec Unit
layoutComplementClearanceSpec =
  describe "Features.Layout, the complement divider's room" do
    it "draws a long adverb before a complement with no fault"
      $ withDrawing \drawing →
          faultsOf drawing `shouldEqual` []
    it "holds the verb's slant below the line and the divider above it"
      $ withDrawing \drawing → do
          map sideOf (Array.filter leaning (segmentsOf drawing))
            `shouldEqual` [ { above: true, below: false } ]
          map sideOf (Array.filter hanging (segmentsOf drawing))
            `shouldEqual` [ { above: false, below: true } ]
    it "leaves the divider an em/16 clear of the slant and half T of the word"
      $ withDrawing \drawing → do
          crossingsAt drawing gap `shouldEqual` []
          fitted "is" 560 drawing `shouldEqual` Just (fromInt 0)
          fitted "undoubtedly" gap drawing `shouldEqual` Just (fromInt (-301))
          fitted "undoubtedly" (gap + 301) drawing `shouldEqual` Just
            (fromInt 0)
          fitted "undoubtedly" (gap + 302) drawing `shouldEqual` Just
            (fromInt 1)
    it "keeps D02's is half a tall letter clear of the leaning stroke"
      $ deferred \_ →
          either fail checkD02 (drawn (squeezed unit) lifeOfTheSentence)
  where
  -- The 18 steps of (48, 55) run 864 left; the stroke reaches another
  -- 75 × 55/73, rounded outward to 57. The right-side gap from the
  -- word to the divider needs 864 + 57 + 100 = 1021. At band 0,
  -- the adverb's top edge rises to y = 972 − 1280 × 33 / 65,
  -- then runs right to x = 7890 + 1280 × 56 / 65 +
  -- (400 − (972 − 1280 × 33 / 65)) × 33 / 56, rounding up to 9040.
  -- The divider's leftmost x in this band rounds down to 9140,
  -- binding at 100 before R15. The word-to-divider distance was 1180,
  -- giving 259 clearance. Half T is 560, so the new binding clearance
  -- moves the divider 301 relative to both word and modifier. The
  -- adverb now has 401 clearance, exactly 301 above the em/16 margin.
  gap = 100
  sideOf segment =
    { above: yOf segment.to < zero, below: yOf segment.to > zero }
  checkD02 drawings = maybe (fail "no D02 drawing") checkPadding
    (Array.head drawings)
  checkPadding drawing = do
    -- The fixed metric's tall letter is 1120. The word and the leaning
    -- stroke share the top bands, so their extent gap must be 560.
    fitted "is" 560 drawing `shouldEqual` Just (fromInt 0)
    fitted "is" 561 drawing `shouldEqual` Just (fromInt 1)

-- | The contour oracle uses the drawn label and stroke polygons, with
-- | exactly the bands and margin named by the test.
fitted ∷ String → Int → Drawing → Maybe Units
fitted text gap drawing = do
  label ← Array.find ((_ == text) <<< _.text)
    (Array.mapMaybe labelOf drawing.primitives)
  divider ← Array.find leaning (segmentsOf drawing)
  labelShape ← (placedText referenceMetrics label).polygon
  dividerShape ← (placedStroke divider).polygon
  fit (fromInt gap) (extentOf band labelShape) (extentOf band dividerShape)
  where
  band = (squeezed unit).bandHeight

-- | The reference settings, with an em/16 margin of 100.
squeezed ∷ Unit → Settings
squeezed _ = settingsAt (fromInt 1600)

-- | "Soup is undoubtedly cold.", drawn with the squeezed settings.
withDrawing ∷ (Drawing → Aff Unit) → Aff Unit
withDrawing use = deferred \_ →
  either fail useFirst (drawn (squeezed unit) undoubtedlyCold)
  where
  useFirst drawings = maybe (fail "no drawing") use (Array.head drawings)

undoubtedlyCold ∷ Analysis
undoubtedlyCold = oneClause "Soup is undoubtedly cold." (phrase "Soup" [])
  ( complementedOf
      ( Single
          ( partWith
              { words: NonEmptyArray.singleton "is"
              , modifiers: [ adverb "undoubtedly" ]
              }
              Nothing
              (Just (Subjective (Single (adjectiveOf "cold" []))))
          )
      )
      Nothing
      Nothing
      []
  )

-- | Every bounds and clearance fault of the drawing.
faultsOf ∷ Drawing → Array String
faultsOf drawing = boundsFaults referenceMetrics drawing
  <> clearanceFaults referenceMetrics (squeezed unit).textGap drawing

-- | The oracle's faults once the divider is moved left by the units given.
crossingsAt ∷ Drawing → Int → Array String
crossingsAt drawing distance =
  clearanceFaults referenceMetrics (squeezed unit).textGap
    (dividerMoved distance drawing)

-- | The drawing with each leaning divider moved left by the distance.
dividerMoved ∷ Int → Drawing → Drawing
dividerMoved distance drawing =
  drawing { primitives = map moved drawing.primitives }
  where
  moved primitive = case primitive of
    SegmentPrimitive segment | leaning segment →
      SegmentPrimitive (leftBy segment)
    _ → primitive
  leftBy segment = segment
    { from = shifted segment.from, to = shifted segment.to }
  shifted (Point point) =
    Point point { x = point.x <> negateUnits (fromInt distance) }

-- | The drawing's strokes.
segmentsOf ∷ Drawing → Array Segment
segmentsOf drawing = Array.mapMaybe segmentOf drawing.primitives
  where
  segmentOf primitive = case primitive of
    SegmentPrimitive segment → Just segment
    _ → Nothing

-- | A stroke standing on y = 0 and running up and to the left.
leaning ∷ Segment → Boolean
leaning segment = yOf segment.from == zero
  && xOf segment.to < xOf segment.from
  && yOf segment.to < yOf segment.from

-- | A stroke hung from y = 0 and running down and to the right.
hanging ∷ Segment → Boolean
hanging segment = yOf segment.from == zero
  && xOf segment.to > xOf segment.from
  && yOf segment.to > yOf segment.from

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
