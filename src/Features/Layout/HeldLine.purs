-- | The line a fork conjunct holds while the clauses pending on it are
-- | placed (`Features.Layout.ClauseLevel`; P3-T02b ruling 5). The fork
-- | draws a conjunct's line on past its words both ways: on to where the
-- | conjuncts meet, and back from its own start to the fork's joiner or
-- | arm, left of everything the conjunct holds (`Features.Layout.
-- | ForkFrame`). So the clauses are placed under the line from the
-- | conjunct's left anchor to its right one, as P3-T02b placed them, and
-- | then under the line held further: a band past the furthest column a
-- | pending clause's shelf reaches on the right (P3-T02c, R3), and a band
-- | short of the leftmost column a pending clause's shapes reach on the
-- | left, as one whose port stands right of its subject does (a raised
-- | slant's top, for "where" and "when"; correction 5, F1). Where the
-- | further line leaves what is drawn as it was, the clause already
-- | cleared it, and the first placement stands with its own line and
-- | extent, so the fork places the conjunct as P3-T02b did (correction 6,
-- | F1); otherwise the second does, clear of the line as the fork draws
-- | it. These are the design's rules, with no published source of their
-- | own.
module Features.Layout.HeldLine (heldPlacement, heldPlacementWith) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Role)
import Domain.Extent (extentOf, merge)
import Domain.Fragment (Fragment, Pending(..))
import Domain.Geometry (Point(..), Units)
import Domain.Shear
  ( Heading(..)
  , Sheared
  , fromShearedParts
  , fromUnits
  , negateSheared
  , shearPoint
  , shearedCorner
  , toShearedParts
  )
import Features.Layout.ConnectorPort (pointAtU)
import Features.Layout.Style (Style, settingsOf, strokeFor)
import Features.Layout.StrokePolygon (levelPolygon)

-- | Where a held line runs.
type Ends = { from ∷ Point, to ∷ Point }

-- | The fragment's pending clauses placed by the function given under
-- | its line: from anchor to anchor where that placement draws what the
-- | further line's does, or fails where it does not; under the further
-- | line otherwise.
heldPlacement
  ∷ ∀ e
  . Style
  → Role
  → (Fragment → Either e Fragment)
  → Fragment
  → Either e Fragment
heldPlacement style role = heldPlacementWith style role identity

-- | G2e1 ruling 2: retain each placed clause separately while choosing
-- | its placement by the same held-line rule. The caller uses only the
-- | placed clause pieces as content of the stretch, leaving the held
-- | polygon out of its width solve.
heldPlacementWith
  ∷ ∀ e a
  . Style
  → Role
  → (a → Fragment)
  → (Fragment → Either e a)
  → Fragment
  → Either e a
heldPlacementWith style role drawn place fragment = placedUnder
  { from: fragment.anchors.left, to: fragment.anchors.right }
  { from: heldFrom band fragment, to: heldTo band fragment }
  where
  band = (settingsOf style).bandHeight
  lined ends = place (withLine style role ends fragment)
  placedUnder anchored further
    | further == anchored = lined anchored
    | otherwise = placedTwice anchored further
  placedTwice anchored further = chosen drawn (lined anchored) (lined further)

-- | The placement under the anchors' line where the further line's draws
-- | the same or fails; the further line's otherwise.
chosen ∷ ∀ e a. (a → Fragment) → Either e a → Either e a → Either e a
chosen drawn anchored further = case anchored, further of
  Right first, Right second
    | (drawn first).primitives == (drawn second).primitives → anchored
  _, Left _ → anchored
  _, _ → further

-- | The fragment holding the line's polygon between the ends given, each
-- | pending clause's ray starting on it carrying it.
withLine ∷ Style → Role → Ends → Fragment → Fragment
withLine style role ends fragment = fragment
  { shapes = Array.snoc fragment.shapes line
  , extent = merge fragment.extent
      (extentOf (settingsOf style).bandHeight line)
  , rays = map onLine fragment.rays
  }
  where
  line = levelPolygon
    { from: ends.from, to: ends.to, stroke: strokeFor style role }
  onLine ray
    | ray.heading == Downward && Array.null ray.support = carrying ray
    | otherwise = ray
  carrying ray = ray { support = [ line ] }

-- | Where the held line ends: its right anchor, or a band past the
-- | furthest column a pending clause's shelf reaches, if further right.
heldTo ∷ Units → Fragment → Point
heldTo band fragment = maybe right (further <<< pointAtU right)
  (maximum (map reached fragment.shelf))
  where
  right@(Point anchor) = fragment.anchors.right
  reached interval = interval.right <> interval.reach <> fromUnits band
  further (Point at) = if at.x > anchor.x then Point at else right

-- | Where the held line starts: its left anchor, or a band short of the
-- | leftmost column a pending clause's shapes reach once its port hangs
-- | in its anchor's column, if further left.
heldFrom ∷ Units → Fragment → Point
heldFrom band fragment = maybe left (nearer <<< pointAtU left)
  (minimum (Array.mapMaybe reached fragment.pending))
  where
  left@(Point anchor) = fragment.anchors.left
  reached pending = (_ <> negateSheared (fromUnits band))
    <$> leftmostReached pending
  nearer (Point at) = if at.x < anchor.x then Point at else left

-- | The least u the pending clause's shapes reach once its one port
-- | hangs in its anchor's column; nothing for a clause without one port,
-- | which `placePending` refuses, or without shapes.
leftmostReached ∷ Pending → Maybe Sheared
leftmostReached (Pending pending) = case pending.clause.ports of
  [ port ] → leftmostFrom port
  _ → Nothing
  where
  corners = map shearedCorner (Array.concat pending.clause.shapes)
  anchorU = (shearPoint pending.anchor).u
  leftmostFrom port = reachedFrom port <$> minimum (map _.x corners)
  reachedFrom port least = anchorU
    <> fromShearedParts (least - toShearedParts (shearPoint port).u)
