-- | The affine shear for connectors (P3-T02a ruling 1) maps
-- | (x, y) to (x - y × run / fall, y). Every connector is upright
-- | in u, and a clause hung on one keeps its u whatever its drop.
-- | The map is invertible, so it preserves which shapes meet.
-- |
-- | Lengths use the corner scale times the connector's fall, which
-- | lets the shear of every corner be represented exactly.
-- |
-- | A ray is a half-line reserved for a connector, upright in u, without
-- | end: downward from an anchor, upward from a port (the design's
-- | "Rays, the shelf, and where pending clauses stop", R2-5). A shelf
-- | interval is the stretch of u a pending clause will take, from its
-- | anchor to its right edge once hung (F-A, R2-3). Both move with their
-- | fragment: a move (dx, dy) moves u by dx - dy × run / fall.
-- |
-- | A ray carries the strokes it starts on, its support: the line its
-- | anchor or port sits on, each as the exact polygon drawn, moved with
-- | the ray (review 4, F1). Only those strokes, by what they are, may
-- | touch it there (`Domain.Contact.supports`); a stroke or label merely
-- | standing where one would is not among them.
module Domain.Shear
  ( Sheared
  , shearPointWith
  , shearCornerWith
  , connectorReachWith
  , fromShearedParts
  , toShearedParts
  , ShearedPoint
  , Heading(..)
  , Ray
  , Stroke
  , ShelfInterval
  , fromUnits
  , fromUnitsWith
  , unitsAtLeast
  , negateSheared
  , shearPoint
  , shearCorner
  , shearedCorner
  , shearedCornerWith
  , shearedPartsPerUnit
  , shearPerUnit
  , shearOffset
  , movedPoint
  , rayFrom
  , rayOn
  , moveRay
  , moveShelf
  , connectorReach
  ) where

import Prelude

import Domain.Extent (CornerPoint)
import Domain.Slope
  ( SlopeTable
  , connector
  , cornerScale
  , cornerScaleFor
  , dimensions
  , shearedScaleFor
  , slopes
  )

import Domain.Geometry (Offset(..), Point(..), Units, fromBigInt, toBigInt)
import Domain.Translation (translateCornerPoint)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | A length or a coordinate in whole sheared parts of a unit. Lengths add;
-- | they do not multiply.
newtype Sheared = Sheared BigInt

derive newtype instance Eq Sheared
derive newtype instance Ord Sheared

instance Show Sheared where
  show (Sheared count) = "(Sheared " <> BigInt.toString count <> ")"

instance Semigroup Sheared where
  append (Sheared a) (Sheared b) = Sheared (a + b)

instance Monoid Sheared where
  mempty = Sheared zero

-- | A point, or a move, in sheared coordinates.
type ShearedPoint = { u ∷ Sheared, y ∷ Sheared }

-- | Which way a ray runs from its start: down from an anchor, up from a
-- | port.
data Heading = Downward | Upward

derive instance Eq Heading

instance Show Heading where
  show heading = case heading of
    Downward → "Downward"
    Upward → "Upward"

-- | A reserved half-line: where it starts, which way it runs, how far
-- | each side of it in u the connector drawn along it reaches, and the
-- | strokes it starts on, each its polygon in corner parts, as drawn.
type Ray =
  { start ∷ ShearedPoint
  , heading ∷ Heading
  , reach ∷ Sheared
  , support ∷ Array Stroke
  }

-- | A stroke's polygon, its corners in corner parts of a unit.
type Stroke = Array { x ∷ BigInt, y ∷ BigInt }

-- | The stretch of u a pending clause will take, its anchor's u first,
-- | and how far each side of that u its connector reaches.
type ShelfInterval = { left ∷ Sheared, right ∷ Sheared, reach ∷ Sheared }

-- | Sheared parts per whole unit and the change in u per unit upward.
shearedPartsPerUnit ∷ BigInt
shearedPartsPerUnit = BigInt.fromInt (shearedScaleFor slopes)

shearPerUnit ∷ BigInt
shearPerUnit = BigInt.fromInt (cornerScale * (dimensions connector).run)

fromUnits ∷ Units → Sheared
fromUnits = fromUnitsWith slopes

fromUnitsWith ∷ SlopeTable → Units → Sheared
fromUnitsWith table = scaled
  where
  scale = BigInt.fromInt (shearedScaleFor table)
  scaled units = Sheared (scale * toBigInt units)

fromShearedParts ∷ BigInt → Sheared
fromShearedParts = Sheared

-- | The whole number of sheared parts, for exact arithmetic and printing.
toShearedParts ∷ Sheared → BigInt
toShearedParts (Sheared count) = count

-- | The least whole number of units at or above the length.
unitsAtLeast ∷ Sheared → Units
unitsAtLeast (Sheared count) = fromBigInt
  (negate (negate count / shearedPartsPerUnit))

negateSheared ∷ Sheared → Sheared
negateSheared (Sheared count) = Sheared (negate count)

-- | A point in whole units, sheared.
shearPoint ∷ Point → ShearedPoint
shearPoint = shearPointWith slopes

shearPointWith ∷ SlopeTable → Point → ShearedPoint
shearPointWith table = shearAt
  where
  shearAt (Point point) = shearWhole scale advance point
  scale = BigInt.fromInt (shearedScaleFor table)
  advance = BigInt.fromInt
    (cornerScaleFor table * (dimensions table.shared).run)

-- | A point in corner parts, sheared.
shearCorner ∷ CornerPoint → ShearedPoint
shearCorner = shearCornerWith slopes

shearCornerWith ∷ SlopeTable → CornerPoint → ShearedPoint
shearCornerWith table = shearBy (BigInt.fromInt fall) (BigInt.fromInt run)
  where
  { run, fall } = dimensions table.shared

-- | A corner in sheared parts, u as x and y as y, for clipping.
shearedCorner ∷ CornerPoint → CornerPoint
shearedCorner = shearedCornerWith slopes

shearedCornerWith ∷ SlopeTable → CornerPoint → CornerPoint
shearedCornerWith table = partsOf <<< shearCornerWith table
  where
  partsOf point = { x: toShearedParts point.u, y: toShearedParts point.y }

-- | A move, sheared by the connector's direction.
shearOffset ∷ Offset → ShearedPoint
shearOffset (Offset offset) = shearWhole shearedPartsPerUnit shearPerUnit offset

-- | A sheared point moved by a sheared move.
movedPoint ∷ ShearedPoint → ShearedPoint → ShearedPoint
movedPoint move point = { u: point.u <> move.u, y: point.y <> move.y }

-- | The ray from a point, for a connector of the width given, starting
-- | on no stroke.
rayFrom ∷ Heading → Units → Point → Ray
rayFrom heading width point = rayOn heading width point []

-- | The ray from a point, for a connector of the width given, starting
-- | on the strokes given.
rayOn ∷ Heading → Units → Point → Array Stroke → Ray
rayOn heading width point support =
  { start: shearPoint point, heading, reach: connectorReach width, support }

-- | The ray moved with its fragment, its support with it.
moveRay ∷ Offset → Ray → Ray
moveRay offset ray = ray
  { start = movedPoint (shearOffset offset) ray.start
  , support = map (translateCornerPoint offset) <$> ray.support
  }

-- | The shelf interval moved with its fragment, along the u-axis.
moveShelf ∷ Offset → ShelfInterval → ShelfInterval
moveShelf offset interval = interval
  { left = interval.left <> change, right = interval.right <> change }
  where
  change = (shearOffset offset).u

-- | A unit normal projects across u as length / fall, so the reach
-- | is half the stroke width times that ratio.
connectorReach ∷ Units → Sheared
connectorReach = connectorReachWith slopes

connectorReachWith ∷ SlopeTable → Units → Sheared
connectorReachWith table = reachOf
  where
  halfScale = cornerScaleFor table / 2
  reach = BigInt.fromInt (halfScale * (dimensions table.shared).length)
  reachOf width = Sheared (reach * toBigInt width)

shearWhole ∷ BigInt → BigInt → { x ∷ Units, y ∷ Units } → ShearedPoint
shearWhole scale advance = shearBy scale advance <<< mapCoordinates
  where
  mapCoordinates point = { x: toBigInt point.x, y: toBigInt point.y }

shearBy ∷ BigInt → BigInt → CornerPoint → ShearedPoint
shearBy scale advance point =
  { u: Sheared (scale * point.x - advance * point.y)
  , y: Sheared (scale * point.y)
  }
