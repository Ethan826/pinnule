-- | What a coordination's dotted line may cross (P2-T04b ruling 2), read
-- | from a drawing's primitives: a level dotted stroke crosses the slants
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
  ( dottedLines
  , slantsCrossing
  , dottedFaults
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

-- | Every level dotted stroke in the drawing.
dottedLines ∷ Drawing → Array Segment
dottedLines drawing = Array.filter isDottedLevel (segmentsIn drawing)

-- | The strokes along (3, 4) that the dotted line crosses within its ends.
slantsCrossing ∷ Drawing → Segment → Array Segment
slantsCrossing drawing dotted =
  Array.filter (crossedBy dotted) (segmentsIn drawing)

-- | Each stroke, corner and label a dotted line meets, but for the
-- | conjunct slants layout records with that line, named with the line.
dottedFaults ∷ TextMetrics → Array Crossing → Drawing → Array String
dottedFaults metrics crossings drawing =
  Array.concat (Array.mapWithIndex faultsAt segments)
  where
  segments = segmentsIn drawing
  corners = map placedJoin (Array.mapMaybe cornerOf drawing.primitives)
  texts = map (placedText metrics)
    (Array.mapMaybe labelOf drawing.primitives)
  faultsAt index dotted
    | isDottedLevel dotted = faultsOf index dotted
    | otherwise = []
  faultsOf index dotted = map (namedWith dotted)
    ( Array.catMaybes
        (Array.mapWithIndex (strokeMet index dotted) segments)
        <> Array.mapMaybe (shapeMet dotted) (corners <> texts)
    )
  strokeMet index dotted other segment
    | other == index || recorded crossings dotted segment = Nothing
    | otherwise = shapeMet dotted (placedStroke segment)

-- | Whether the stroke is one layout drew as a slant of the dotted line's
-- | own conjuncts: one of those it records with that line, by their exact
-- | ends (review rounds 2 and 3, F3 and F4). However a stroke lies, it
-- | is not exempt unless both its ends are a slant's recorded with this
-- | line; a slant recorded with another line is not.
recorded ∷ Array Crossing → Segment → Segment → Boolean
recorded crossings dotted segment = Array.any (sameEnds segment) permitted
  where
  permitted = Array.concatMap _.slants
    (Array.filter (sameEnds dotted <<< _.line) crossings)

-- | Whether two strokes have the same ends.
sameEnds ∷ Segment → Segment → Boolean
sameEnds one other = one.from == other.from && one.to == other.to

-- | The shape's name, if the dotted stroke meets it or either has no
-- | exact polygon.
shapeMet ∷ Segment → Shape → Maybe String
shapeMet dotted shape = case (placedStroke dotted).polygon, shape.polygon of
  Just line, Just polygon | not (interiorsMeet line polygon) → Nothing
  _, _ → Just shape.name

namedWith ∷ Segment → String → String
namedWith dotted name =
  "the dotted line " <> show dotted.from <> " to " <> show dotted.to
    <> " meets "
    <> name

isDottedLevel ∷ Segment → Boolean
isDottedLevel segment = strokePattern segment.stroke == Dotted
  && yOf segment.from == yOf segment.to

segmentsIn ∷ Drawing → Array Segment
segmentsIn drawing = Array.concatMap segmentsOf drawing.primitives

-- | Whether the stroke runs along (3, 4), its centre line meeting the
-- | dotted line's height within its ends, to the unit, and it starts no
-- | further below that height than its own width: 4 x on the centre line
-- | at that height lies between 4 (from - 1) and 4 (to + 1).
crossedBy ∷ Segment → Segment → Boolean
crossedBy dotted segment = along && near && within
  where
  runX = xOf segment.to - xOf segment.from
  runY = yOf segment.to - yOf segment.from
  along = runX * four == runY * three && runX > zero
  height = yOf dotted.from
  start = yOf segment.from
  near = start <= height + toBigInt (strokeWidth segment.stroke)
  crossing = four * xOf segment.from + three * (height - start)
  least = four * (xOf dotted.from - one)
  greatest = four * (xOf dotted.to + one)
  within = least <= crossing && crossing <= greatest

xOf ∷ Point → BigInt
xOf (Point point) = whole point.x

yOf ∷ Point → BigInt
yOf (Point point) = whole point.y

whole ∷ Units → BigInt
whole = toBigInt

three ∷ BigInt
three = BigInt.fromInt 3

four ∷ BigInt
four = BigInt.fromInt 4
