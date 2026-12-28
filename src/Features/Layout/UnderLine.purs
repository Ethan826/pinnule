-- | G4d: an earlier phrase passing under a later one. Pinnule sets every
-- | phrase on a line beside the one before it; the print runs the
-- | earlier phrase's slant further down and puts its object under the
-- | later one, within a stretch nearly always and across a divider about
-- | as often as not (*Key* pp. 43 to 58 and p. 109). Pinnule does that
-- | where it shortens the line.
-- |
-- | Three lines are compared by their finished widths, each with G4c's
-- | close line tried (`Features.Layout.CloseLine`): the line given, the
-- | line with phrases moved within their stretches, and the line with
-- | them moved across dividers too. A candidate hangs each phrase that
-- | may move low beneath what stands in its way
-- | (`Features.Layout.UnderLow`), solves the line, raises each phrase
-- | again on that solve's positions (`Features.Layout.UnderRaise`), then
-- | measures its parts again with the steps chosen and solves the line
-- | with the same rows as any other: that solve alone decides what is
-- | drawn, so no step chosen can cause a collision. The line moved
-- | within stretches is taken if it is strictly shorter. If crossing
-- | would move any phrase further, the line moved across dividers is
-- | tried whether or not that was taken, and drawn only where the line
-- | kept so far would otherwise be more than one and a half times as
-- | long: all its phrases cross, or none does. A candidate that fails to
-- | measure, or has no solution, leaves the line kept so far.
-- |
-- | A slot that holds a clause is never measured again, so the work
-- | cannot multiply through nested clauses.
module Features.Layout.UnderLine (Under, underLine, crossesAt) where

import Prelude

import Data.Array as Array
import Data.Either (Either, hush)
import Data.Foldable (any)
import Data.Maybe (Maybe, fromMaybe, isJust, maybe, maybe')
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Part)
import Domain.Geometry (Units, times)
import Features.Layout.CloseLine (Line, closerLine)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure
  ( Lowered
  , Measured
  , WordStart(..)
  )
import Features.Layout.LinePlacement (Solved, solvedWidth, solvedWith)
import Features.Layout.LineStretch (StretchContent, clearances)
import Features.Layout.UnderLow (Low, Place, Reach(..), lowHung)
import Features.Layout.UnderRaise (raisedSteps)

-- | What the line is solved from (`Features.Layout.CloseLine`), its
-- | parts, each as measured as usual, the line solved from them, and
-- | how a part measured again becomes content of the line.
type Under =
  { line ∷ Line
  , parts ∷ Array Part
  , measured ∷ Array Measured
  , ordinary ∷ Solved
  , contentAt ∷ Int → Measured → Either LayoutFailure StretchContent
  }

-- | The line crossing dividers is drawn only where the line kept so far
-- | is more than this many halves of it: one and a half times as long
-- | (owner's ruling, G4d ruling 2).
crossingHalves ∷ Int
crossingHalves = 3

-- | The line drawn: the one given, or a candidate that passes phrases
-- | under the next and is taken.
underLine ∷ Under → Solved → Solved
underLine under given = crossedFrom under withinStretch (narrower given)
  where
  withinStretch = lowFor under InStretch
  narrower = maybe identity shorterOf (withinStretch >>= candidate under)

-- | Whether a line kept at the first width gives way to one crossing at
-- | the second: twice the first more than three times the second.
crossesAt ∷ Units → Units → Boolean
crossesAt kept crossing = times 2 kept > times crossingHalves crossing

-- | The line moved across dividers, where crossing moves some phrase
-- | further and it is short enough; the line kept so far otherwise.
crossedFrom ∷ Under → Maybe Low → Solved → Solved
crossedFrom under withinStretch kept =
  crossedWith (lowFor under AcrossDividers)
  where
  crossedWith across
    | movesFurther withinStretch across = crossedOver across
    | otherwise = kept
  crossedOver across =
    maybe kept (crossingOver kept) (across >>= candidate under)

-- | The candidate, if it is strictly shorter than the line kept.
shorterOf ∷ Solved → Solved → Solved
shorterOf found kept
  | solvedWidth found < solvedWidth kept = found
  | otherwise = kept

-- | The crossing line, if the line kept is more than one and a half
-- | times as long.
crossingOver ∷ Solved → Solved → Solved
crossingOver kept crossing
  | crossesAt (solvedWidth kept) (solvedWidth crossing) = crossing
  | otherwise = kept

-- | Whether crossing hangs some phrase low that the stretch alone does
-- | not, or deeper.
movesFurther ∷ Maybe Low → Maybe Low → Boolean
movesFurther withinStretch across = maybe false (any deeper <<< _.pending)
  across
  where
  deeper pending = maybe true (_ < pending.depth)
    (depthAt withinStretch pending.place)

-- | The depth the phrase at the place is hung low beneath, if it is.
depthAt ∷ Maybe Low → Place → Maybe Units
depthAt low place = low >>= found
  where
  found hung = _.depth <$> Array.find (samePlace <<< _.place) hung.pending
  samePlace other = other.part == place.part && other.branch == place.branch

-- | Every phrase that may move hung low as the reach says, if none fails.
lowFor ∷ Under → Reach → Maybe Low
lowFor under reach = hush
  ( lowHung
      { style: under.line.style
      , reach
      , ready: under.line.measure.ready
      , parts: under.parts
      , measured: under.measured
      }
  )

-- | Steps 3 to 5: the line with the phrases hung low solved, each raised
-- | on its positions, and the line solved again with the steps chosen,
-- | its close line tried with them; nothing if no phrase moves or a step
-- | fails.
candidate ∷ Under → Low → Maybe Solved
candidate under low = do
  _ ← Array.head low.pending
  lowSolved ← solvedAt under low.lowered
  steps ← hush (raisedSteps style under.line.dividers lowSolved low)
  finished ← solvedAt under steps
  pure (closerLine (under.line { lowered = firstOf steps }) finished)
  where
  style = under.line.style
  firstOf steps = fromMaybe [] (Array.index steps 0)

-- | The line solved with its parts' branches hung as given, every part
-- | none of whose branches moves as it was measured; nothing if a part
-- | fails to measure or no placement meets the rows.
solvedAt ∷ Under → Array Lowered → Maybe Solved
solvedAt under steps = do
  contents ← hush (traverseWithIndex contentFor under.parts)
  solvedWith rowsOf { contents, clauses: [] }
  where
  line = under.line
  rowsOf contents = clearances line.style contents line.dividers
    <> line.rows contents
  contentFor index part
    | any isJust (loweredAt index) = measuredAgain index part
    | otherwise = asMeasured index part
  asMeasured index part = maybe' (remeasured index part) pure
    (Array.index under.ordinary.prepared.contents index)
  remeasured index part _ = measuredAgain index part
  loweredAt index = fromMaybe [] (Array.index steps index)
  measuredAgain index part =
    line.measure.part
      { start: OrdinaryStart, lowered: loweredAt index }
      index
      part >>= under.contentAt index
