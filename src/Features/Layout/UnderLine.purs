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
-- | seven fourths as long (G4e; 3/2 before): all its phrases cross, or
-- | none does. A
-- | candidate that fails to measure, or has no solution, leaves the line
-- | kept so far. By the shortcuts (`Features.Layout.LineMeasure`, `Way`),
-- | the attempt across dividers reuses the phrases the attempt within
-- | stretches made ready, with their objects, and the parts it measured.
-- |
-- | Three layers is the limit for a subject's phrase (owner, ruling R35;
-- | `Features.Layout.UnderLayers`): the attempt across dividers is not
-- | made, the plain way or by the shortcuts, on a line where a phrase
-- | before the subject divider that may move has more than two phrases
-- | after it. The print passes it under with two (*Key* p. 44 s. 4 and
-- | 14, p. 57 s. 15) and keeps it level with three (p. 45 s. 12); so C15
-- | now stands as the print has it. It is a count over the diagram, made
-- | before anything is hung or solved for the attempt.
-- |
-- | By the shortcuts too, the attempt across dividers is skipped, before
-- | any phrase is hung low for it, where a bound from below on its
-- | finished width (`Features.Layout.UnderBound`) already fails 7:4
-- | against the line kept so far (ruling R30). The bound is never more
-- | than that width, close line and all, for the reason given there, so
-- | if 4 x kept is no more than 7 x the bound, it is no more than 7 x
-- | the crossing line's width either, and that line would be refused:
-- | the skip refuses only what 7:4 would, and changes no drawing. Both
-- | the skip and the final choice ask `crossesAt`, the one comparison
-- | (`Features.Layout.UnderRatio`).
-- | It is no filter on the low solve (ruling R6). Plainly, the attempt
-- | is always made, as the tests compare.
-- |
-- | A slot that holds a clause is never measured again, so the work
-- | cannot multiply through nested clauses.
module Features.Layout.UnderLine
  ( module Solve
  , module Ratio
  , Widths
  , underLine
  , crossingWidths
  , refusedByBound
  , chosenBy
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either, hush)
import Data.Foldable (any)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Geometry (Units)
import Features.Layout.CloseLine (closerLine)
import Features.Layout.LineMeasure (Way(..))
import Features.Layout.LinePlacement (Solved, solvedWidth)
import Features.Layout.UnderBound (crossingBound)
import Features.Layout.UnderLayers (layersRefuse)
import Features.Layout.UnderLow
  ( Low
  , Pending
  , Place
  , Reach(..)
  , lowHung
  )
import Features.Layout.UnderRaise (raisedSteps)
import Features.Layout.UnderRatio (crossesAt, skipsAt, takesCrossingAt) as Ratio
import Features.Layout.UnderRatio (skipsAt, takesCrossingAt)
import Features.Layout.UnderSolve (Under) as Solve
import Features.Layout.UnderSolve
  ( Remeasured
  , Tried
  , Under
  , shortcut
  , solvedAt
  , untried
  )

-- | What the tests read of a line: the width of the line kept before
-- | crossing is tried, the bound on the crossing line's finished width,
-- | and that width, whether or not crossing would be taken, if each is
-- | found.
type Widths = { kept ∷ Units, bound ∷ Maybe Units, crossing ∷ Maybe Units }

-- | What the attempt within stretches gives: the phrases hung low for
-- | it, the parts it measured again, and the line kept after it.
type StretchTried =
  { low ∷ Maybe Low, remeasured ∷ Remeasured, kept ∷ Solved }

-- | The line drawn: the one given, or a candidate that passes phrases
-- | under the next and is taken.
underLine ∷ Under → Solved → Solved
underLine under given = crossedFrom under within.low within.remeasured
  within.kept
  where
  within = withinStretches under given

-- | The widths the tests read for the line, its close line tried as it
-- | is drawn (`Features.Layout.Line`).
crossingWidths ∷ Under → Widths
crossingWidths under =
  { kept: solvedWidth within.kept
  , bound: crossingBound under
  , crossing: solvedWidth <$>
      (lowFor under AcrossDividers [] >>= _.solved <<< candidate under [])
  }
  where
  within = withinStretches under (closerLine under.line under.ordinary)

-- | The skip, on widths: whether, the way given, the bound on the
-- | crossing line's width, if found, refuses it against the line kept at
-- | the width given. The bound is asked for only by the shortcuts, so
-- | that plainly it is never solved.
refusedByBound ∷ Way → Units → (Unit → Maybe Units) → Boolean
refusedByBound way kept bound =
  way == Shortcuts && maybe false (skipsAt kept) (bound unit)

-- | The final choice, on lines of any kind measured by the function
-- | given: the crossing line, if the line kept is more than seven fourths
-- | as long.
chosenBy ∷ ∀ line. (line → Units) → line → line → line
chosenBy widthOf kept crossing
  | takesCrossingAt (widthOf kept) (widthOf crossing) = crossing
  | otherwise = kept

-- | The attempt within stretches, and the line it leaves kept: its
-- | candidate if strictly shorter than the line given.
withinStretches ∷ Under → Solved → StretchTried
withinStretches under given =
  { low, remeasured: tried.remeasured, kept: narrower given }
  where
  low = lowFor under InStretch []
  tried = maybe (untried []) (candidate under []) low
  narrower = maybe identity shorterOf tried.solved

-- | The line kept so far, at once where a subject's phrase would stand
-- | in more than three layers, or the bound on the crossing line's width
-- | already fails 7:4; otherwise the line crossing is tried.
crossedFrom ∷ Under → Maybe Low → Remeasured → Solved → Solved
crossedFrom under withinStretch remeasured kept
  | layersRefuse under.parts (map _.divider under.line.dividers) = kept
  | boundRefuses under kept = kept
  | otherwise = crossingTried under withinStretch remeasured kept

-- | The line moved across dividers, where crossing moves some phrase
-- | further and it is short enough; the line kept so far otherwise.
crossingTried ∷ Under → Maybe Low → Remeasured → Solved → Solved
crossingTried under withinStretch remeasured kept =
  crossedWith (lowFor under AcrossDividers (shortcut under earlier))
  where
  earlier = maybe [] _.pending withinStretch
  crossedWith across
    | movesFurther withinStretch across = crossedOver across
    | otherwise = kept
  crossedOver across = maybe kept (crossingOver kept)
    (across >>= _.solved <<< candidate under remeasured)

-- | Whether, by the shortcuts, the bound on the crossing line's finished
-- | width already fails 7:4 against the line kept, so that the crossing
-- | line would be refused; never plainly.
boundRefuses ∷ Under → Solved → Boolean
boundRefuses under kept = refusedByBound under.line.measure.way
  (solvedWidth kept)
  (\_ → crossingBound under)

-- | The candidate, if it is strictly shorter than the line kept.
shorterOf ∷ Solved → Solved → Solved
shorterOf found kept
  | solvedWidth found < solvedWidth kept = found
  | otherwise = kept

-- | The crossing line, if the line kept is more than seven fourths as
-- | long.
crossingOver ∷ Solved → Solved → Solved
crossingOver = chosenBy solvedWidth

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
