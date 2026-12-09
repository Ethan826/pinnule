-- | The complement divider's polygon is part of its extent (P3-T01 ruling
-- | 3), so what stands before it clears its leaning stroke however little
-- | room the style leaves, and no more room is left than the slot gap.
-- | "Soup is undoubtedly cold.", its verb carrying a long adverb, is drawn
-- | with the slot gap squeezed to one unit, the least the style allows,
-- | and the bounds and clearance oracle (`Test.DrawingChecks`) finds no
-- | fault.
-- |
-- | The divider stands on the line and rises above it; the verb's slant
-- | hangs below it, so the two never meet, and what the divider is fitted
-- | against is the verb's word. The divider is moved left by distances
-- | taken from the settings, not found by a search: by the slot gap it at
-- | most touches the word's text box, which the oracle allows; one unit
-- | further it crosses that box, and the oracle names it. A layout that
-- | left the divider even one unit of extra room would pass the second.
module Test.Features.LayoutComplementClearance
  ( layoutComplementClearanceSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), contains)
import Domain.Geometry (Point(..), fromInt, negateUnits, toBigInt)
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
  , oneClause
  , partWith
  )
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.LayoutFixtures (drawn)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutComplementClearanceSpec ∷ Spec Unit
layoutComplementClearanceSpec =
  describe "Features.Layout, the complement divider's room" do
    it "draws a long adverb before a complement with no fault, gap 1"
      $ withDrawing \drawing →
          faultsOf drawing `shouldEqual` []
    it "holds the verb's slant below the line and the divider above it"
      $ withDrawing \drawing → do
          map sideOf (Array.filter leaning (segmentsOf drawing))
            `shouldEqual` [ { above: true, below: false } ]
          map sideOf (Array.filter hanging (segmentsOf drawing))
            `shouldEqual` [ { above: false, below: true } ]
    it "leaves the divider the slot gap before the verb's word, no more"
      $ withDrawing \drawing → do
          crossingsAt drawing gap `shouldEqual` []
          let crossings = crossingsAt drawing (gap + 1)
          Array.null crossings `shouldEqual` false
          Array.filter (not <<< crossesTheVerb) crossings `shouldEqual` []
  where
  gap = 1
  sideOf segment =
    { above: yOf segment.to < zero, below: yOf segment.to > zero }
  crossesTheVerb fault = contains (Pattern "crosses label \"is\"") fault

-- | The reference settings with the least slot gap the style allows.
squeezed ∷ Unit → Settings
squeezed _ = (settingsAt (fromInt 1600)) { slotGap = fromInt 1 }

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
