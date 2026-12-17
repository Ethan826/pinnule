-- | The bookkeeping of pending clauses for `Features.Layout.Connector`
-- | (P3-T02a ruling 5): finding a clause's one port, refusing two
-- | clauses in one column (R2-9), adding a clause pending with its ray
-- | and its shelf interval, and taking away what a connector consumes:
-- | the clause pending at an anchor, the anchor's ray down and its shelf
-- | interval, and the port's ray up.
module Features.Layout.ConnectorPending
  ( portOf
  , twoOn
  , oneEachColumn
  , pendingAdded
  , portRayRemoved
  , supportAt
  , pendingRemoved
  , anchoredAt
  , inColumnOf
  , anchoredAmong
  , uOfPending
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Variant (Variant)
import Domain.Fragment (Fragment, Pending(..))
import Domain.Geometry (Point, Units)
import Domain.Shear
  ( Heading(..)
  , Ray
  , Sheared
  , ShelfInterval
  , Stroke
  , connectorReach
  , fromShearedParts
  , rayOn
  , shearPoint
  , shearedCorner
  , toShearedParts
  )
import Features.Layout.ConnectorFailure
  ( ConnectorErrors
  , ConnectorFailure(..)
  , connectorFailure
  )

-- | The clause's one port, or the refusal naming its anchor.
portOf
  ∷ ∀ r. Point → Fragment → Either (Variant (ConnectorErrors r)) Point
portOf anchor clause = case clause.ports of
  [ port ] → Right port
  _ → Left (notOnePort anchor)

-- | The refusal of a second clause on the anchor, or in its column.
twoOn ∷ ∀ r a. Point → Either (Variant (ConnectorErrors r)) a
twoOn anchor = Left (connectorFailure (TwoClausesOnOneAnchor anchor))

-- | Nothing, or the refusal naming the later of two clauses, in order of
-- | their anchor's u, whose anchors share a column.
oneEachColumn
  ∷ ∀ r. Array Pending → Either (Variant (ConnectorErrors r)) Unit
oneEachColumn sorted = maybe (Right unit) twoOn
  (Array.head (Array.catMaybes (Array.zipWith sameColumn sorted later)))
  where
  later = Array.drop 1 sorted
  sameColumn before after
    | uOfPending before == uOfPending after = Just (anchorOf after)
    | otherwise = Nothing

-- | The level with the clause pending at the anchor, for a connector of
-- | the width given: the anchor's ray down, carrying the lines it sits
-- | on, and its shelf interval.
pendingAdded
  ∷ Units
  → { anchor ∷ Point, lines ∷ Array Stroke }
  → Point
  → Fragment
  → Fragment
  → Fragment
pendingAdded width { anchor, lines } port clause level = level
  { pending = Array.snoc level.pending (Pending { anchor, clause })
  , rays = Array.snoc level.rays (rayOn Downward width anchor lines)
  , shelf = Array.snoc level.shelf (shelfFor width anchor port clause)
  }

-- | The strokes the ray running the way given from the point starts on,
-- | as the ray carries them (review 4, F1): the line a connector's end
-- | sits on. None when no such ray is kept.
supportAt ∷ Heading → Point → Fragment → Array Stroke
supportAt heading point fragment =
  Array.concatMap _.support
    (Array.filter (startsAt heading point) fragment.rays)

-- | The clause without its port's ray, which the connector consumes.
portRayRemoved ∷ Point → Fragment → Fragment
portRayRemoved port clause = clause
  { rays = Array.filter (not <<< startsAt Upward port) clause.rays }

-- | The level without the clause pending at the anchor, its ray and its
-- | own shelf interval: the one interval starting at the anchor's u
-- | (review 2, N1). `oneEachColumn` over every clause pending at the
-- | level has made that interval the clause's alone, so a clause kept
-- | at another u keeps its interval and its ray.
pendingRemoved ∷ Point → Fragment → Fragment
pendingRemoved anchor level = level
  { pending = Array.filter (not <<< anchoredAt anchor) level.pending
  , rays = Array.filter (not <<< startsAt Downward anchor) level.rays
  , shelf = maybe level.shelf withoutAt (Array.findIndex leftAt level.shelf)
  }
  where
  leftAt interval = interval.left == (shearPoint anchor).u
  withoutAt index = fromMaybe level.shelf (Array.deleteAt index level.shelf)

anchoredAt ∷ Point → Pending → Boolean
anchoredAt anchor pending = anchorOf pending == anchor

-- | Whether the clause pending hangs in the anchor's column: its anchor
-- | has the same u, on the anchor or not.
inColumnOf ∷ Point → Pending → Boolean
inColumnOf anchor pending = uOfPending pending == (shearPoint anchor).u

anchoredAmong ∷ Array Point → Pending → Boolean
anchoredAmong anchors pending = Array.elem (anchorOf pending) anchors

uOfPending ∷ Pending → Sheared
uOfPending pending = (shearPoint (anchorOf pending)).u

-- | From the anchor's u to the right edge the clause will have once its
-- | port hangs in the anchor's column, with its connector's reach.
shelfFor ∷ Units → Point → Point → Fragment → ShelfInterval
shelfFor width anchor port clause =
  { left: anchorU
  , right: anchorU <> fromShearedParts (rightmost - portU)
  , reach: connectorReach width
  }
  where
  anchorU = (shearPoint anchor).u
  portU = toShearedParts (shearPoint port).u
  corners = map shearedCorner (Array.concat clause.shapes)
  rightmost = fromMaybe portU (maximum (map _.x corners))

notOnePort ∷ ∀ r. Point → Variant (ConnectorErrors r)
notOnePort anchor = connectorFailure (NotOnePort anchor)

startsAt ∷ Heading → Point → Ray → Boolean
startsAt heading point ray = ray.heading == heading
  && ray.start == shearPoint point

anchorOf ∷ Pending → Point
anchorOf (Pending pending) = pending.anchor
