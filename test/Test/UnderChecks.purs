-- | What G4d's specs read from a drawing, from its primitives and the
-- | fixed metric alone, apart from layout's code: how many steps down its
-- | slant a phrase's junction lies, and whether a phrase's object and
-- | horizontal fit before the next phrase's slant and word, where drawn
-- | and one step higher, by Kennedy's band fit worked from the drawing's
-- | own polygons.
module Test.UnderChecks
  ( clearAndHigher
  , stepsOfIn
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl)
import Data.Maybe (Maybe)
import Domain.Extent (Extent, extentOf, merge, noExtent)
import Domain.Geometry (Offset, Units, fromBigInt, fromInt)
import Domain.Primitive (Drawing, Label, Segment)
import Features.Layout.Style (settingsAt)
import JS.BigInt as BigInt
import Test.DrawingChecks (clearanceFaults)
import Test.LayoutLegChecks (labelNamed, ownSlant)
import Test.Metrics (referenceMetrics)
import Test.Overlap (Polygon, strokeRectangle)
import Test.PhraseChecks
  ( gapsBetween
  , horizontalOf
  , movedLabel
  , movedSegment
  , stepsAlong
  , textPolygon
  , yOf
  )

-- | How many steps down its slant the junction of "in" lies: its
-- | horizontal's height below the slant's start, over the step's fall.
stepsOfIn ∷ Drawing → Maybe Units
stepsOfIn drawing = do
  label ← labelNamed "in" drawing
  own ← ownSlant textGap drawing label
  horizontal ← horizontalOf textGap drawing label
  pure (fromBigInt ((yOf horizontal.from - yOf own.from) / fall))
  where
  textGap = (settingsAt (fromInt 1600)).textGap
  fall = BigInt.fromInt 56

-- | The drawing's clearance faults, and whether the object of "in"
-- | ("atmosphere") and its horizontal, where drawn and moved one step up
-- | the slant, fit an em / 16 before the slant and word of "on" in every
-- | band both occupy: the fit G4d's raise asks for.
clearAndHigher
  ∷ Drawing
  → { faults ∷ Array String
    , fits ∷ Maybe { drawn ∷ Boolean, higher ∷ Boolean }
    }
clearAndHigher drawing =
  { faults: clearanceFaults referenceMetrics textGap drawing
  , fits: do
      first ← labelNamed "in" drawing
      object ← labelNamed "atmosphere" drawing
      horizontal ← horizontalOf textGap drawing first
      second ← labelNamed "on" drawing
      secondSlant ← ownSlant textGap drawing second
      stroke ← strokeRectangle secondSlant
      word ← textPolygon referenceMetrics second
      let standing = extentOfAll [ stroke, word ]
      drawn ← fitsAt standing (stepsAlong 0) horizontal object
      higher ← fitsAt standing (stepsAlong (-1)) horizontal object
      pure { drawn, higher }
  }
  where
  textGap = (settingsAt (fromInt 1600)).textGap

-- | Whether the horizontal and the object's words, moved by the offset,
-- | end an em / 16 before the extent given in every band both occupy.
fitsAt ∷ Extent → Offset → Segment → Label → Maybe Boolean
fitsAt standing offset horizontal object = do
  line ← strokeRectangle (movedSegment offset horizontal)
  words ← textPolygon referenceMetrics (movedLabel offset object)
  pure
    (Array.all (_ >= hair) (gapsBetween (extentOfAll [ line, words ]) standing))
  where
  hair = BigInt.fromInt 100

-- | The polygons' extents merged, in the reference settings' bands.
extentOfAll ∷ Array Polygon → Extent
extentOfAll polygons = foldl merge noExtent (map (extentOf band) polygons)
  where
  band = (settingsAt (fromInt 1600)).bandHeight
