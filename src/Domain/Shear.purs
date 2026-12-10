-- | Sheared coordinates for connectors (the design's "Connectors in
-- | sheared coordinates", P3-T02a ruling 1): u = x - 3y/4, y downward.
-- | Every connector runs along (3, 4), so every connector is upright in
-- | u, and a clause hung on one keeps its u whatever its drop. The map
-- | (x, y) to (x - 3y/4, y) is an affine shear, invertible, so it keeps
-- | which shapes meet and which do not (any linear-algebra text; the
-- | design's provenance table: faithful).
-- |
-- | Lengths here are whole fortieths of a unit. Layout's shapes have
-- | their corners in tenths (`Domain.Extent`), and 3/4 of a tenth is
-- | 3/40, so fortieths are the coarsest scale that holds the u of every
-- | corner exactly; a point in whole units has its u in quarters, which
-- | fortieths hold too.
-- |
-- | A ray is a half-line reserved for a connector, upright in u, without
-- | end: downward from an anchor, upward from a port (the design's
-- | "Rays, the shelf, and where pending clauses stop", R2-5). A shelf
-- | interval is the stretch of u a pending clause will take, from its
-- | anchor to its right edge once hung (F-A, R2-3). Both move with their
-- | fragment: a move (dx, dy) moves u by dx - 3dy/4.
-- |
-- | A ray carries the strokes it starts on, its support: the line its
-- | anchor or port sits on, each as the exact polygon drawn, moved with
-- | the ray (review 4, F1). Only those strokes, by what they are, may
-- | touch it there (`Domain.Contact.supports`); a stroke or label merely
-- | standing where one would is not among them.
module Domain.Shear
  ( Sheared
  , ShearedPoint
  , Heading(..)
  , Ray
  , Stroke
  , ShelfInterval
  , fromUnits
  , fromFortieths
  , toFortieths
  , unitsAtLeast
  , negateSheared
  , shearPoint
  , shearTenths
  , shearedCorner
  , shearOffset
  , movedPoint
  , rayFrom
  , rayOn
  , moveRay
  , moveShelf
  , connectorReach
  ) where

import Prelude

import Domain.Geometry (Offset(..), Point(..), Units, fromBigInt, toBigInt)
import Domain.Translation (translateTenths)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | A length or a coordinate in whole fortieths of a unit. Lengths add;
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
-- | strokes it starts on, each its polygon in tenths, as drawn.
type Ray =
  { start ∷ ShearedPoint
  , heading ∷ Heading
  , reach ∷ Sheared
  , support ∷ Array Stroke
  }

-- | A stroke's polygon, its corners in tenths of a unit.
type Stroke = Array { x ∷ BigInt, y ∷ BigInt }

-- | The stretch of u a pending clause will take, its anchor's u first,
-- | and how far each side of that u its connector reaches.
type ShelfInterval = { left ∷ Sheared, right ∷ Sheared, reach ∷ Sheared }

fortiethsPerUnit ∷ BigInt
fortiethsPerUnit = BigInt.fromInt 40

fortiethsPerTenth ∷ BigInt
fortiethsPerTenth = BigInt.fromInt 4

-- | 3/4 of a unit, in fortieths.
shearPerUnit ∷ BigInt
shearPerUnit = BigInt.fromInt 30

-- | 3/4 of a tenth, in fortieths.
shearPerTenth ∷ BigInt
shearPerTenth = BigInt.fromInt 3

-- | Half a stroke along (3, 4) is 5/8 of its width across u, and 5/8 of a
-- | unit is 25 fortieths.
reachPerUnit ∷ BigInt
reachPerUnit = BigInt.fromInt 25

fromUnits ∷ Units → Sheared
fromUnits units = Sheared (fortiethsPerUnit * toBigInt units)

fromFortieths ∷ BigInt → Sheared
fromFortieths = Sheared

-- | The whole number of fortieths, for exact arithmetic and printing.
toFortieths ∷ Sheared → BigInt
toFortieths (Sheared count) = count

-- | The least whole number of units at or above the length.
unitsAtLeast ∷ Sheared → Units
unitsAtLeast (Sheared count) = fromBigInt
  (negate (negate count / fortiethsPerUnit))

negateSheared ∷ Sheared → Sheared
negateSheared (Sheared count) = Sheared (negate count)

-- | A point in whole units, sheared.
shearPoint ∷ Point → ShearedPoint
shearPoint (Point point) = shearWhole point

-- | A point in tenths of a unit, sheared.
shearTenths ∷ { x ∷ BigInt, y ∷ BigInt } → ShearedPoint
shearTenths point =
  { u: Sheared (fortiethsPerTenth * point.x - shearPerTenth * point.y)
  , y: Sheared (fortiethsPerTenth * point.y)
  }

-- | A corner in tenths, sheared, as whole fortieths: u as x, y as y, for
-- | clipping (`Domain.Clip`) and columns (`Domain.Extent.columnsOf`,
-- | which takes them as tenths of a quarter of a unit).
shearedCorner ∷ { x ∷ BigInt, y ∷ BigInt } → { x ∷ BigInt, y ∷ BigInt }
shearedCorner point = { x: toFortieths sheared.u, y: toFortieths sheared.y }
  where
  sheared = shearTenths point

-- | A move, sheared: (dx - 3dy/4, dy).
shearOffset ∷ Offset → ShearedPoint
shearOffset (Offset offset) = shearWhole offset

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
  , support = map (translateTenths offset) <$> ray.support
  }

-- | The shelf interval moved with its fragment: along u by dx - 3dy/4.
moveShelf ∷ Offset → ShelfInterval → ShelfInterval
moveShelf offset interval = interval
  { left = interval.left <> change, right = interval.right <> change }
  where
  change = (shearOffset offset).u

-- | How far each side of its line a connector of the width given reaches
-- | across u: half its width over sin of its angle to the level, 4/5.
connectorReach ∷ Units → Sheared
connectorReach width = Sheared (reachPerUnit * toBigInt width)

shearWhole ∷ { x ∷ Units, y ∷ Units } → ShearedPoint
shearWhole point =
  { u: Sheared (fortiethsPerUnit * toBigInt point.x - shearPerUnit * y)
  , y: Sheared (fortiethsPerUnit * y)
  }
  where
  y = toBigInt point.y
