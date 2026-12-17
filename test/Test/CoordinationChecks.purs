-- | What a coordination's dashed line may cross (P2-T04b ruling 2), read
-- | from a drawing's primitives: a level dashed stroke crosses the slants
-- | it runs between, the coordination's own conjunct slants, which only
-- | layout knows; so they are those layout records with that very line as
-- | it draws it (`Features.Layout.layoutCrossings`), the line and each
-- | slant matched by their exact ends, never by their shape (review
-- | rounds 2 and 3, F3 and F4). Another coordination's slants are no
-- | exception: the line may meet nothing else, no other stroke, diagonal
-- | or not, however it lies, no corner and no label. The oracle
-- | (`Test.DrawingChecks`) does not compare strokes with strokes, so this
-- | is asserted on its own.
module Test.CoordinationChecks
  ( dashedLines
  , slantsCrossing
  , dashedFaults
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Fragment (Crossing)
import Domain.Geometry (Point(..), Units, toBigInt)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Segment
  , strokePattern
  , strokeWidth
  )
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes
  ( Shape
  , cornerOf
  , labelOf
  , placedJoin
  , placedStroke
  , placedText
  , segmentsOf
  )
import Test.Overlap (interiorsMeet)

-- | Every level dashed stroke in the drawing.
dashedLines ∷ Drawing → Array Segment
dashedLines drawing = Array.filter isDashedLevel (segmentsIn drawing)

-- | The strokes along (33, 56) that the dashed line crosses within its ends.
slantsCrossing ∷ Drawing → Segment → Array Segment
slantsCrossing drawing dashed =
  Array.filter (crossedBy dashed) (segmentsIn drawing)

-- | Each stroke, corner and label a dashed line meets, but for the
-- | conjunct slants layout records with that line, named with the line.
dashedFaults ∷ TextMetrics → Array Crossing → Drawing → Array String
dashedFaults metrics crossings drawing =
  Array.concat (Array.mapWithIndex faultsAt segments)
  where
  segments = segmentsIn drawing
  corners = map placedJoin (Array.mapMaybe cornerOf drawing.primitives)
  texts = map (placedText metrics)
    (Array.mapMaybe labelOf drawing.primitives)
  faultsAt index dashed
    | isDashedLevel dashed = faultsOf index dashed
    | otherwise = []
  faultsOf index dashed = map (namedWith dashed)
    ( Array.catMaybes
        (Array.mapWithIndex (strokeMet index dashed) segments)
        <> Array.mapMaybe (shapeMet dashed) (corners <> texts)
    )
  strokeMet index dashed other segment
    | other == index || recorded crossings dashed segment = Nothing
    | otherwise = shapeMet dashed (placedStroke segment)

-- | Whether the stroke is one layout drew as a slant of the dashed line's
-- | own conjuncts: one of those it records with that line, by their exact
-- | ends (review rounds 2 and 3, F3 and F4). However a stroke lies, it
-- | is not exempt unless both its ends are a slant's recorded with this
-- | line; a slant recorded with another line is not.
recorded ∷ Array Crossing → Segment → Segment → Boolean
recorded crossings dashed segment = Array.any (sameEnds segment) permitted
  where
  permitted = Array.concatMap _.slants
    (Array.filter (sameEnds dashed <<< _.line) crossings)

-- | Whether two strokes have the same ends.
sameEnds ∷ Segment → Segment → Boolean
sameEnds one other = one.from == other.from && one.to == other.to

-- | The shape's name, if the dashed stroke meets it or either has no
-- | exact polygon.
shapeMet ∷ Segment → Shape → Maybe String
shapeMet dashed shape = case (placedStroke dashed).polygon, shape.polygon of
  Just line, Just polygon | not (interiorsMeet line polygon) → Nothing
  _, _ → Just shape.name

namedWith ∷ Segment → String → String
namedWith dashed name =
  "the dashed line " <> show dashed.from <> " to " <> show dashed.to
    <> " meets "
    <> name

isDashedLevel ∷ Segment → Boolean
isDashedLevel segment = strokePattern segment.stroke /= Solid
  && yOf segment.from == yOf segment.to

segmentsIn ∷ Drawing → Array Segment
segmentsIn drawing = Array.concatMap segmentsOf drawing.primitives

-- | Whether the stroke runs along (33, 56), its center line meeting the
-- | dashed line's height within its ends, to the unit, and it starts no
-- | further below that height than its own width: 4 x on the center line
-- | at that height lies between 4 (from - 1) and 4 (to + 1).
crossedBy ∷ Segment → Segment → Boolean
crossedBy dashed segment = along && near && within
  where
  runX = xOf segment.to - xOf segment.from
  runY = yOf segment.to - yOf segment.from
  along = runX * fall == runY * runPart && runX > zero
  height = yOf dashed.from
  start = yOf segment.from
  near = start <= height + toBigInt (strokeWidth segment.stroke)
  crossing = fall * xOf segment.from + runPart * (height - start)
  least = fall * (xOf dashed.from - one)
  greatest = fall * (xOf dashed.to + one)
  within = least <= crossing && crossing <= greatest

xOf ∷ Point → BigInt
xOf (Point point) = whole point.x

yOf ∷ Point → BigInt
yOf (Point point) = whole point.y

whole ∷ Units → BigInt
whole = toBigInt

runPart ∷ BigInt
runPart = BigInt.fromInt 33

fall ∷ BigInt
fall = BigInt.fromInt 56
