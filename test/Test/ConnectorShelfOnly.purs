-- | Clauses hung with the shelf as their only guard (review 3, F8): what
-- | the shelf alone promises, apart from the rays that also guard
-- | `placePending`. The level is laid by layout's own code
-- | (`Test.ConnectorLevels`, `Features.Layout.Line`), whose horizontal
-- | fit holds the shelf rule; then each clause, in order of its anchor's
-- | u, is hung at its fixed u offset at the least drop on the 56-unit
-- | lattice at which it clears the bodies hung so far
-- | (`Domain.ReserveDrop`, given no rays), with its connector from its
-- | anchor to its port. No ray is consulted, so the shelf is all that
-- | keeps a clause out of the next anchor's column, and a faulty shelf
-- | rule shows as a crossing the independent check
-- | (`Test.ConnectorChecks`) sees, where `placePending` would refuse.
module Test.ConnectorShelfOnly
  ( hungByShelf
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, note)
import Data.Foldable (foldM)
import Domain.Diagram (Role(..))
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment, Pending(..), lower, shift)
import Domain.Geometry
  ( Offset(..)
  , Units
  , displace
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , offsetBetween
  , times
  )
import Domain.ReserveDrop (dropRange)
import Domain.Shear (Sheared, shearPoint, unitsAtLeast)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import Features.Layout.StrokePolygon (slantPolygon)
import Test.ConnectorChecks (Placed)
import Test.ConnectorLevels (Level)

-- | The bodies hung so far, and the drawing so far.
type Hanging = { shapes ∷ Array (Array CornerPoint), placed ∷ Placed }

-- | A step of (33, 56) drops 56 units.
fallStep ∷ Int
fallStep = 56

-- | Every clause of the level hung, with the shelf as its only guard.
hungByShelf ∷ Style → Level → Either String Placed
hungByShelf style built = _.placed <$> foldM (hungNext style) start sorted
  where
  sorted = Array.sortWith uOf built.level.pending
  uOf (Pending pending) = (shearPoint pending.anchor).u
  start =
    { shapes: built.level.shapes
    , placed: { level: built.level.primitives, clauses: [], connectors: [] }
    }

-- | The next clause hung below the bodies hung so far, and its connector.
hungNext ∷ Style → Hanging → Pending → Either String Hanging
hungNext style state (Pending pending) = do
  port ← note "a clause with no port" (Array.head pending.clause.ports)
  let
    atAnchor =
      ( movedBy style (offsetBetween port pending.anchor)
          pending.clause
      ) { rays = [] }
  range ← note "no drop clears the bodies"
    ( dropRange (droppingOf style)
        { shapes: state.shapes, rays: [], shelf: [] }
        atAnchor
    )
  let
    fall = onLattice range.least
    clause = movedBy style (down fall) atAnchor
    connector =
      { from: pending.anchor
      , to: displace pending.anchor (down fall)
      , stroke: strokeFor style Connector
      }
  pure
    { shapes: state.shapes <> clause.shapes <> [ slantPolygon connector ]
    , placed: state.placed
        { clauses = Array.snoc state.placed.clauses clause.primitives
        , connectors = Array.snoc state.placed.connectors connector
        }
    }

-- | The least drop on the lattice at or past the least the range allows,
-- | and at least one step.
onLattice ∷ Sheared → Units
onLattice least = times fallStep
  (divideRoundingUp (max (fromInt fallStep) (unitsAtLeast least)) fallStep)

-- | A drop down the slant: 33/56 of it right, all of it down.
down ∷ Units → Offset
down fall = Offset
  { x: times 33 (divideRoundingDown fall fallStep), y: fall }

movedBy ∷ Style → Offset → Fragment → Fragment
movedBy style (Offset offset) clause =
  lower (settingsOf style).bandHeight offset.y (shift offset.x clause)

droppingOf ∷ Style → { gap ∷ Units, column ∷ Units }
droppingOf style =
  { gap: sixteenthOfEm settings, column: settings.bandHeight }
  where
  settings = settingsOf style
