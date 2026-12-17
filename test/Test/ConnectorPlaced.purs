-- | A level built (`Test.ConnectorLevels`), its pending clauses placed by
-- | `placePending`, and the result checked apart from layout's code
-- | (`Test.ConnectorChecks`): the faults found, and each connector that
-- | does not run on the lattice from its anchor to its clause's port.
module Test.ConnectorPlaced
  ( Failure
  , Checked
  , placedWithAnchors
  , checkedPlacing
  , described
  , faultsOf
  , latticeFaults
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either, note)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Fragment (Pending(..))
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive (Primitive(..), Segment)
import Domain.Shear (Sheared, shearPoint)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Connector (ConnectorErrors, placePending)
import Features.Layout.Style (Style)
import JS.BigInt as BigInt
import Test.ConnectorChecks (Placed, placedFaults, splitPlaced)
import Test.ConnectorLevels (Level, SlotPlan, levelOf)

type Failure = Variant (ConnectorErrors ())

-- | The clauses placed, and the anchors in the order of their u.
type Checked = { placed ∷ Placed, anchors ∷ Array Point }

-- | The level built, its clauses placed, and the result split into its
-- | bodies and connectors.
placedWithAnchors
  ∷ Style → TextMetrics → Array SlotPlan → Either String Checked
placedWithAnchors style metrics plans =
  levelOf style metrics plans >>= checkedPlacing style

-- | The level's clauses placed, and the result split.
checkedPlacing ∷ Style → Level → Either String Checked
checkedPlacing style built = do
  drawn ← lmap described (placePending style built.anchors built.level)
  placed ← note "the primitives do not split into the level and its clauses"
    ( splitPlaced (Array.length built.level.primitives) (map clauseCount sorted)
        drawn.primitives
    )
  pure { placed, anchors: map anchorOf sorted }
  where
  sorted = Array.sortWith uOfPending built.level.pending

described ∷ Failure → String
described = show

-- | The faults the check finds, and how many connectors were drawn.
faultsOf ∷ TextMetrics → Placed → { faults ∷ Array String, connectors ∷ Int }
faultsOf metrics placed =
  { faults: placedFaults metrics placed
  , connectors: Array.length placed.connectors
  }

-- | Each connector that does not start on its anchor and end on its
-- | clause's port, the top line's right end, a whole multiple of 56 units
-- | below and 33/56 of that to the right.
latticeFaults ∷ Checked → { faults ∷ Array String, connectors ∷ Int }
latticeFaults { placed, anchors } =
  { faults: Array.catMaybes
      ( Array.zipWith ($)
          (Array.zipWith faultOf placed.connectors placed.clauses)
          anchors
      )
  , connectors: Array.length placed.connectors
  }
  where
  faultOf connector clause anchor
    | connector.from /= anchor = fault "off its anchor: " connector
    | not (onLattice connector) = fault "off the lattice: " connector
    | Just connector.to /= portOf clause = fault "off its port: " connector
    | otherwise = Nothing
  fault what connector = Just (what <> show connector)

-- | Whether the connector drops a whole multiple of 56 units, and runs 33
-- | right for every 56 down, exactly.
onLattice ∷ Segment → Boolean
onLattice { from: Point from, to: Point to } =
  drop > zero && drop `mod` four == zero && four * run == three * drop
  where
  drop = toBigInt to.y - toBigInt from.y
  run = toBigInt to.x - toBigInt from.x
  four = BigInt.fromInt 56
  three = BigInt.fromInt 33

-- | A synthetic clause's port, as placed: its top line's right end.
portOf ∷ Array Primitive → Maybe Point
portOf clause = case Array.head clause of
  Just (SegmentPrimitive top) → Just top.to
  _ → Nothing

clauseCount ∷ Pending → Int
clauseCount (Pending pending) = Array.length pending.clause.primitives

anchorOf ∷ Pending → Point
anchorOf (Pending pending) = pending.anchor

uOfPending ∷ Pending → Sheared
uOfPending pending = (shearPoint (anchorOf pending)).u
