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
-- | is asserted on its own. A conjunction layout records on the line
-- | must clear it by its letters above the base alone, measured by its
-- | ink, as a word's descenders cross its line (`Test.RecordedLabels`);
-- | so must the word on the line's last slant, by its box above its base.
module Test.CoordinationChecks
  ( dashedLines
  , slantsCrossing
  , dashedFaults
  , coordinatedFaults
  , drawingFaults
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Fragment (Crossing)
import Domain.Geometry (Point(..), Units, toBigInt)
import Domain.Primitive
  ( Drawing
  , Label
  , Pattern(..)
  , Segment
  , strokePattern
  , strokeWidth
  )
import Domain.TextMetrics (TextMetrics)
import Features.Layout (Crossed)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes
  ( Shape
  , bodyOf
  , joinsOf
  , labelOf
  , placedJoin
  , placedStroke
  , placedText
  , segmentsOf
  )
import Test.DrawingChecks (boundsFaultsWith, clearanceFaultsWith)
import Test.Overlap (interiorsMeet)
import Test.RecordedLabels
  ( Answered
  , answeredIn
  , inkBody
  , lastWordsIn
  , linesIn
  , recordedMetrics
  )

-- | Every level dashed stroke in the drawing.
dashedLines ∷ Drawing → Array Segment
dashedLines drawing = Array.filter isDashedLevel (segmentsIn drawing)

-- | The strokes along (33, 56) that the dashed line crosses within its ends.
slantsCrossing ∷ Drawing → Segment → Array Segment
slantsCrossing drawing dashed =
  Array.filter (crossedBy dashed) (segmentsIn drawing)

-- | Each stroke, corner and label a dashed line meets, but for the
-- | conjunct slants layout records with that line, named with the line,
-- | in a drawing laid out with the text gap given.
dashedFaults
  ∷ TextMetrics → Units → Array Crossing → Drawing → Array String
dashedFaults = faultsOfLines isDashedLevel

-- | The same for the dashed lines layout records alone.
recordedLineFaults
  ∷ TextMetrics → Units → Array Crossing → Drawing → Array String
recordedLineFaults metrics textGap crossings =
  faultsOfLines isRecorded metrics textGap crossings
  where
  isRecorded segment = isDashedLevel segment
    && Array.any (sameEnds segment <<< _.line) crossings

-- | Each stroke, corner and label a line the test picks meets, but for
-- | the conjunct slants layout records with that line.
faultsOfLines
  ∷ (Segment → Boolean)
  → TextMetrics
  → Units
  → Array Crossing
  → Drawing
  → Array String
faultsOfLines picked metrics textGap crossings drawing =
  Array.concat (Array.mapWithIndex faultsAt segments)
  where
  segments = segmentsIn drawing
  corners = map placedJoin (Array.concatMap joinsOf drawing.primitives)
  labels = Array.mapMaybe labelOf drawing.primitives
  owners = Array.zip (answeredIn crossings segments labels)
    (lastWordsIn metrics (toBigInt textGap) crossings segments labels)
  textsBy index = Array.zipWith (textBy metrics index) owners labels
  faultsAt index dashed
    | picked dashed = faultsOf index dashed
    | otherwise = []
  faultsOf index dashed = map (namedWith dashed)
    ( Array.catMaybes
        (Array.mapWithIndex (strokeMet index dashed) segments)
        <> Array.mapMaybe (shapeMet dashed) (corners <> textsBy index)
    )
  strokeMet index dashed other segment
    | other == index || recorded crossings segments index segment = Nothing
    | otherwise = shapeMet dashed (placedStroke segment)

-- | Bounds, clearance and dashed-line faults of a drawing of joined
-- | modifiers alone laid out with the text gap given, each oracle told
-- | the crossings layout recorded: every level dashed stroke in it is a
-- | joined group's.
coordinatedFaults ∷ TextMetrics → Units → Crossed → Array String
coordinatedFaults metrics textGap checked =
  boundsFaultsWith checked.crossings metrics checked.drawing
    <> clearanceFaultsWith checked.crossings metrics textGap checked.drawing
    <> dashedFaults metrics textGap checked.crossings checked.drawing

-- | The same for any drawing, whose relative clauses' connectors and
-- | forks' joiners are dashed too: the dashed lines layout records alone
-- | are checked as joined groups' lines.
drawingFaults ∷ TextMetrics → Units → Crossed → Array String
drawingFaults metrics textGap checked =
  boundsFaultsWith checked.crossings metrics checked.drawing
    <> clearanceFaultsWith checked.crossings metrics textGap checked.drawing
    <> recordedLineFaults metrics textGap checked.crossings checked.drawing

-- | A label's shape as the dashed line at the place given among the
-- | strokes must clear it: a recorded conjunction's letters above its
-- | base, by its ink, if that stroke answers its record's line, and its
-- | ink box otherwise; the word on the line's last slant, its box above
-- | its base (owner's ruling R10), on the stroke that answers that line
-- | alone; any other label's box. A copy of a recorded line answers no
-- | record (owner's notes on F2, 2026-12-27).
textBy
  ∷ TextMetrics
  → Int
  → Tuple (Maybe Answered) (Maybe Answered)
  → Label
  → Shape
textBy metrics index (Tuple owner lastOn) label
  | onLine index owner = inkBody metrics label
  | onLine index lastOn = fullBody metrics label
  | otherwise = placedText (recordedMetrics metrics owner label) label

-- | Whether the stroke at the place given answers the line recorded, if
-- | any.
onLine ∷ Int → Maybe Answered → Boolean
onLine index line = (line >>= _.at) == Just index

-- | A label's full box above its base.
fullBody ∷ TextMetrics → Label → Shape
fullBody metrics label = (placedText metrics label)
  { polygon = bodyOf metrics label }

-- | Whether the stroke is one layout drew as a slant of the dashed line's
-- | own conjuncts: one of those it records with that line, by their exact
-- | ends (review rounds 2 and 3, F3 and F4). However a stroke lies, it
-- | is not exempt unless both its ends are a slant's recorded with this
-- | line; a slant recorded with another line is not, and none is for a
-- | copy of a recorded line, which answers no record.
recorded ∷ Array Crossing → Array Segment → Int → Segment → Boolean
recorded crossings segments index segment =
  Array.any (sameEnds segment) permitted
  where
  permitted = Array.concat
    (Array.zipWith slantsAt crossings (linesIn crossings segments))
  slantsAt crossing line
    | line.at == Just index = crossing.slants
    | otherwise = []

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
