-- | What the coordinated-modifier specs read from a drawing with the fixed
-- | metric and the fixtures' settings (`Test.Features.LayoutCoordinated`),
-- | from its primitives alone: where C12's first slant leaves the line,
-- | where the divider stands, what C14's two phrases show, and how far a
-- | phrase's horizontal runs under the slants that leave it.
module Test.CoordinatedDrawings
  ( Phrases
  , phrasesOf
  , reachOf
  , firstConjunct
  , dividerAt
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (all, maximum, minimum)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Geometry (Point(..), Units, toBigInt)
import Domain.Primitive (Drawing, Segment)
import JS.BigInt as BigInt
import Test.CoordinationChecks (dashedLines, slantsCrossing)
import Test.DrawingShapes (labelOf, segmentsOf)
import Test.Overlap (interiorsMeet, strokeRectangle)

-- | What C14's drawing shows of its two phrases.
type Phrases =
  { uppers ∷ Int
  , gap ∷ Int
  , clear ∷ Boolean
  , belowFoot ∷ Boolean
  , belowSecond ∷ Boolean
  }

-- | C14: how many slants the dashed line joins from the line, how far
-- | apart they stand (the least gap for "and", 980 + 2880 + 0, so the
-- | first object passes under the second slant rather than pushing the
-- | slants apart); whether "land"'s horizontal clears every stroke on the
-- | right slant's line, and lies below that slant's foot and below
-- | "parentage"'s horizontal.
phrasesOf ∷ Drawing → Maybe Phrases
phrasesOf drawing = do
  dashed ← Array.head (dashedLines drawing)
  let uppers = Array.filter startsOnLine (slantsCrossing drawing dashed)
  left ← Array.head (Array.sortWith (whole <<< xOf <<< _.from) uppers)
  right ← Array.last (Array.sortWith (whole <<< xOf <<< _.from) uppers)
  land ← horizontalUnder drawing "land"
  parentage ← horizontalUnder drawing "parentage"
  let onRight = Array.filter (onLineOf right) (segmentsIn drawing)
  foot ← maximum (map (whole <<< yOf <<< _.to) onRight)
  pure
    { uppers: Array.length uppers
    , gap: whole (xOf right.from) - whole (xOf left.from)
    , clear: all (apart land) onRight
    , belowFoot: whole (yOf land.from) > foot
    , belowSecond: yOf land.from > yOf parentage.from
    }

-- | Whether the horizontal the word given stands on runs as far as the
-- | last slant that leaves it.
reachOf ∷ String → Drawing → Maybe Boolean
reachOf word drawing = do
  horizontal ← horizontalUnder drawing word
  let
    leaving segment = yOf segment.from == yOf horizontal.from
      && whole (xOf segment.to) > whole (xOf segment.from)
      && whole (yOf segment.to) > whole (yOf segment.from)
  last ← maximum (map (whole <<< xOf <<< _.from) (leavingFrom leaving))
  pure (last <= whole (xOf horizontal.to))
  where
  leavingFrom leaving = Array.filter leaving (segmentsIn drawing)

-- | The x of the first slant whose upper stretch runs 32 steps down from
-- | the line at 0 to the lattice point at or below the dashed line's
-- | center, 1755 down: (32 × 33, 32 × 56).
firstConjunct ∷ Drawing → Int
firstConjunct drawing = fromMaybe 0 (minimum (map startOf uppers))
  where
  uppers = Array.filter isUpper (segmentsIn drawing)
  isUpper segment = startsOnLine segment && runOf segment == upperRun
  upperRun = { x: 1056, y: 1792 }
  startOf segment = whole (xOf segment.from)

-- | The x of the first upright stroke that crosses the line at 0: the
-- | subject–predicate divider, which stands after the subject's stretch.
dividerAt ∷ Drawing → Maybe Int
dividerAt drawing = minimum (map (whole <<< xOf <<< _.from) crossing)
  where
  crossing = Array.filter crossesLine (segmentsIn drawing)
  crossesLine segment = xOf segment.from == xOf segment.to
    && whole (yOf segment.from) < 0
    && whole (yOf segment.to) > 0

-- | The level stroke a level label stands on, the fixtures' text gap of
-- | 363 below its baseline, running under its start.
horizontalUnder ∷ Drawing → String → Maybe Segment
horizontalUnder drawing text = do
  label ← Array.find (hasText text) labels
  Array.find (carries label) (segmentsIn drawing)
  where
  labels = Array.mapMaybe labelOf drawing.primitives
  hasText wanted label = label.text == wanted
  carries label segment = yOf segment.from == yOf segment.to
    && whole (yOf segment.from) == whole (yOf label.start) + 363
    && xOf segment.from <= xOf label.start
    && xOf label.start <= xOf segment.to

-- | Whether a stroke runs along (33, 56) on the line through the slant.
onLineOf ∷ Segment → Segment → Boolean
onLineOf slant segment = isSlant && sameLine
  where
  run = runOf segment
  isSlant = 56 * run.x == 33 * run.y && run.x > 0
  sameLine = 56 * (whole (xOf segment.from) - whole (xOf slant.from))
    == 33 * (whole (yOf segment.from) - whole (yOf slant.from))

-- | Whether two strokes' rectangles do not meet.
apart ∷ Segment → Segment → Boolean
apart a b = case strokeRectangle a, strokeRectangle b of
  Just first, Just second → not (interiorsMeet first second)
  _, _ → false

startsOnLine ∷ Segment → Boolean
startsOnLine segment = whole (yOf segment.from) == 0

runOf ∷ Segment → { x ∷ Int, y ∷ Int }
runOf segment =
  { x: whole (xOf segment.to) - whole (xOf segment.from)
  , y: whole (yOf segment.to) - whole (yOf segment.from)
  }

segmentsIn ∷ Drawing → Array Segment
segmentsIn drawing = Array.concatMap segmentsOf drawing.primitives

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y

whole ∷ Units → Int
whole units = fromMaybe 0 (BigInt.toInt (toBigInt units))
