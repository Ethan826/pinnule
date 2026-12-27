-- | The close bound and the check of the close line (G4c procedure steps
-- | 4 and 5). Positions are the divider's center from the first part's
-- | origin, whole units along the line.
-- |
-- | The bound is the least position, the last attachment and 0.95 tall
-- | letters or more, at which every shape of the slot keeps an em / 16
-- | from the divider's stroke: each pair of shapes forbids an open
-- | interval of positions (`Features.Layout.Descenders`), and the least
-- | clear one is taken. It replaces Kennedy's fit of the occupied bands
-- | for that pair alone; the rays and shelves keep their parts beside it.
-- | The solve may still stand the divider further on, back inside a
-- | forbidden interval or past 1.2 tall letters, so the check refuses
-- | both, and a line no shorter than the ordinary one.
module Features.Layout.CloseWindow
  ( Window
  , Outcome
  , windowOf
  , closeFit
  , accepted
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Extent (noExtent)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units)
import Domain.Optimization.LineWidths (Location(..))
import Domain.Reserve (fitClear)
import Features.Layout.Descenders (Forbidden, forbiddenShifts, leastClear)
import Features.Layout.DividerStart (closeDistances)
import Features.Layout.LineMeasure (Measured)
import Features.Layout.LineStretch (FitPart, ordinaryFit)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | The last attachment's position, the intervals the slot's shapes
-- | forbid the divider, the bound, and the farthest position allowed.
type Window =
  { attachment ∷ Units
  , forbidden ∷ Array Forbidden
  , least ∷ Units
  , most ∷ Units
  }

-- | Where the solve stood the divider, the close line's width, and the
-- | ordinary line's.
type Outcome = { position ∷ Units, width ∷ Units, ordinary ∷ Units }

-- | The window of the slot, measured at its origin, beside the divider
-- | standing at x = 0; none if the slot has no attachment.
windowOf ∷ Style → Measured → Fragment → Maybe Window
windowOf style part divider = windowAt <$> Array.last attachments
  where
  attachments = map xOf part.fragment.anchors.attachments
  distances = closeDistances style
  margin = sixteenthOfEm (settingsOf style)
  forbidden = Array.catMaybes do
    stroke ← divider.shapes
    shape ← part.fragment.shapes
    pure (forbiddenShifts margin stroke shape)
  windowAt attachment =
    { attachment
    , forbidden
    , least: leastClear (attachment <> distances.least) forbidden
    , most: attachment <> distances.most
    }

-- | The first part and the first divider need the bound and their rays'
-- | and shelves' parts; every other pair, Kennedy's fit with them.
closeFit ∷ Style → Window → FitPart
closeFit style window first last placed next = case first, last of
  Content 0, Boundary 1 → max (Just window.least) reserved
  _, _ → ordinaryFit style first last placed next
  where
  reserved = fitClear (sixteenthOfEm (settingsOf style))
    (placed { extent = noExtent })
    next

-- | Whether the close line is taken: the divider in no forbidden
-- | interval and no farther than the window allows, and the line
-- | strictly shorter than the ordinary one.
accepted ∷ Window → Outcome → Boolean
accepted window outcome = outcome.position <= window.most
  && not (Array.any holds window.forbidden)
  && outcome.width < outcome.ordinary
  where
  holds interval = interval.after < outcome.position
    && outcome.position < interval.before

xOf ∷ Point → Units
xOf (Point point) = point.x
