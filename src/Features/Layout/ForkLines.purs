-- | The spans and ends of a fork's conjunct lines, from its edges and apexes.
module Features.Layout.ForkLines (Span, Edges, Strip, Line, linesOf) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.FunctorWithIndex (mapWithIndex)
import Data.Maybe (Maybe, maybe)
import Domain.Diagram (Sides(..), opens)
import Domain.Geometry (Units, fromInt, negateUnits)
import Domain.Slope (Slope)
import Features.Layout.ForkApex (armRun)

-- | A conjunct across: where its own line ends, the least and greatest x
-- | it occupies, and the stretches of its line it leaves undrawn.
type Span =
  { end ∷ Units, low ∷ Units, high ∷ Units, gaps ∷ Array Strip }

-- | The conjuncts' common edges and the joiner's x.
type Edges = { low ∷ Units, high ∷ Units, joiner ∷ Units }

-- | A stretch of a line, from one x to a greater.
type Strip = { from ∷ Units, to ∷ Units }

-- | A conjunct's line: its height, its ends, the stretches between them
-- | left undrawn, and whether it is outer, the first or the last, and so
-- | has arms.
type Line =
  { y ∷ Units
  , from ∷ Units
  , to ∷ Units
  , gaps ∷ Array Strip
  , outer ∷ Boolean
  }

-- | Each conjunct's line: an outer one from its arm, an inner one from
-- | the joiner or the far edge, as the sides give.
linesOf
  ∷ Slope
  → Boolean
  → Sides
  → Edges
  → NonEmptyArray Span
  → Array Units
  → { opening ∷ Maybe Units, closing ∷ Maybe Units }
  → Array Line
linesOf slope printed sides edges spans heights apexes =
  Array.zipWith lineAt (NonEmptyArray.toArray (mapWithIndex indexed spans))
    heights
  where
  lastIndex = NonEmptyArray.length spans - 1
  indexed index span = { index, span }
  lineAt { index, span } y = lineOf slope printed sides edges apexes
    { y, outer: index == 0 || index == lastIndex, span }

-- | One line's ends.
lineOf
  ∷ Slope
  → Boolean
  → Sides
  → Edges
  → { opening ∷ Maybe Units, closing ∷ Maybe Units }
  → { y ∷ Units, outer ∷ Boolean, span ∷ Span }
  → Line
lineOf slope printed sides edges apexes line =
  { y: line.y, from, to, gaps: line.span.gaps, outer: line.outer }
  where
  run = armRun slope (if line.y < fromInt 0 then negateUnits line.y else line.y)
  innerFrom = if opens sides then edges.joiner else fromInt 0
  innerTo = innerEnd sides edges line.span
  outerFrom = maybe innerFrom (_ <> run) apexes.opening
  outerTo = maybe innerTo (_ <> negateUnits run) apexes.closing
  from = if line.outer && not printed then outerFrom else innerFrom
  to = if line.outer && extendedClosing then outerTo else innerTo
  extendedClosing = sides == Closing && edges.joiner > edges.high

-- | Where an inner line ends: its own end on an opening fork, the joiner
-- | on a closing one, the far edge on one with both sides.
innerEnd ∷ Sides → Edges → Span → Units
innerEnd sides edges span = case sides of
  Opening → span.end
  Closing → edges.joiner
  OpeningAndClosing → edges.high
