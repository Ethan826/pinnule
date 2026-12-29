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
-- | with the same rows as any other (`Features.Layout.UnderSolve`): that
-- | solve alone decides what is drawn, so no step chosen can cause a
-- | collision. The line moved within stretches is taken if it is
-- | strictly shorter. If crossing would move any phrase further, the line
-- | moved across dividers is tried whether or not that was taken, and
-- | drawn only where the line kept so far would otherwise be more than
-- | one and a half times as long: all its phrases cross, or none does. A
-- | candidate that fails to measure, or has no solution, leaves the line
-- | kept so far. By the shortcuts (`Features.Layout.LineMeasure`, `Way`),
-- | the attempt across dividers reuses the phrases the attempt within
-- | stretches made ready, with their objects, and the parts it measured.
-- |
-- | A slot that holds a clause is never measured again, so the work
-- | cannot multiply through nested clauses.
module Features.Layout.UnderLine
  ( module Solve
  , underLine
  , crossesAt
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either, hush)
import Data.Foldable (any)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Geometry (Units, times)
import Features.Layout.CloseLine (closerLine)
import Features.Layout.LinePlacement (Solved, solvedWidth)
import Features.Layout.UnderLow
  ( Low
  , Pending
  , Place
  , Reach(..)
  , lowHung
  )
import Features.Layout.UnderRaise (raisedSteps)
import Features.Layout.UnderSolve (Under) as Solve
import Features.Layout.UnderSolve
  ( Remeasured
  , Tried
  , Under
  , shortcut
  , solvedAt
  , untried
  )

-- | The line crossing dividers is drawn only where the line kept so far
-- | is more than this many halves of it: one and a half times as long
-- | (owner's ruling, G4d ruling 2).
crossingHalves ∷ Int
crossingHalves = 3

-- | The line drawn: the one given, or a candidate that passes phrases
-- | under the next and is taken.
underLine ∷ Under → Solved → Solved
underLine under given =
  crossedFrom under withinStretch tried.remeasured (narrower given)
  where
  withinStretch = lowFor under InStretch []
  tried = maybe (untried []) (candidate under []) withinStretch
  narrower = maybe identity shorterOf tried.solved

-- | Whether a line kept at the first width gives way to one crossing at
-- | the second: twice the first more than three times the second.
crossesAt ∷ Units → Units → Boolean
crossesAt kept crossing = times 2 kept > times crossingHalves crossing

-- | The line moved across dividers, where crossing moves some phrase
-- | further and it is short enough; the line kept so far otherwise.
crossedFrom ∷ Under → Maybe Low → Remeasured → Solved → Solved
crossedFrom under withinStretch remeasured kept =
  crossedWith (lowFor under AcrossDividers (shortcut under earlier))
  where
  earlier = maybe [] _.pending withinStretch
  crossedWith across
    | movesFurther withinStretch across = crossedOver across
    | otherwise = kept
  crossedOver across = maybe kept (crossingOver kept)
    (across >>= _.solved <<< candidate under remeasured)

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

-- | Every phrase that may move hung low as the reach says, those an
-- | earlier attempt made ready reused, if none fails.
lowFor ∷ Under → Reach → Array Pending → Maybe Low
lowFor under reach earlier = hush
  ( lowHung
      { style: under.line.style
      , reach
      , ready: under.line.measure.ready
      , parts: under.parts
      , measured: under.measured
      , earlier
      }
  )

-- | Steps 3 to 5: the line with the phrases hung low solved, each raised
-- | on its positions, and the line solved again with the steps chosen,
-- | its close line tried with them; nothing if no phrase moves or a step
-- | fails. With the parts measured again so far, for the next attempt.
candidate ∷ Under → Remeasured → Low → Tried
candidate under remeasured low = case Array.head low.pending of
  Nothing → untried remeasured
  Just _ → raisedFrom (solvedAt under remeasured low.lowered)
  where
  style = under.line.style
  raisedFrom lowTried = maybe (untried lowTried.remeasured)
    (raisedOn lowTried.remeasured)
    lowTried.solved
  raisedOn kept lowSolved = either (const (untried kept)) (finished kept)
    ( raisedSteps style under.line.measure.way under.line.dividers
        lowSolved
        low
    )
  finished kept steps = closed steps (solvedAt under kept steps)
  closed steps found = found
    { solved = closerLine (under.line { lowered = firstOf steps })
        <$> found.solved
    }
  firstOf steps = fromMaybe [] (Array.index steps 0)
