-- | Where a relative adverb's slant may stand on its clause's line
-- | (P3-T02c ruling 5; `Features.Layout.SlotRaised` draws the slant): the
-- | least distance along the line, from the next part's own origin, at
-- | which the raised port's column, from the slant's foot up, clears what
-- | the line so far holds above the foot by an em / 16, and each of the
-- | part's shapes standing wholly above the foot, the slant's word among
-- | them, clears each shape of the line so far height by height
-- | (`Domain.Separation`). The column is upright in u, so one u stands
-- | for it at every height; the word is not, and a comparison of the
-- | line's greatest u at one height with the word's least at another
-- | stood the foot further right than either needs (correction 6, F2).
-- | The column is the design's port rule adapted, with no published
-- | source of its own.
module Features.Layout.RaisedFloor
  ( raisedFloor
  , ceilingOf
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum)
import Data.Maybe (Maybe)
import Domain.Diagram (Role(..))
import Domain.Extent (TenthPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, fromBigInt, toBigInt)
import Domain.Primitive (strokeWidth)
import Domain.Reserve (spanPast)
import Domain.Separation (leastShift)
import Domain.Shear
  ( Heading(..)
  , Ray
  , fromUnits
  , rayOn
  , shearPoint
  , toFortieths
  )
import Features.Layout.ConnectorPort (floorDivide)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | How many tenths a unit holds.
tenthsPerUnit ∷ Int
tenthsPerUnit = 10

-- | How many fortieths a unit holds (`Domain.Shear`).
fortiethsPerUnit ∷ Int
fortiethsPerUnit = 40

-- | The least distance at which the next part's raised port and the
-- | shapes above its foot clear the line so far, as the header says;
-- | none if the part holds no raised port, which stands above its own
-- | line.
raisedFloor ∷ Style → Fragment → Fragment → Maybe Units
raisedFloor style placed next = do
  _ ← Array.find (aboveLine next) next.ports
  maximum (columnFloor <> map fromBigInt wordFloors)
  where
  foot = next.anchors.marked.first
  column = columnFrom style foot
  columnFloor = Array.fromFoldable (clearOfColumn <$> maximum greatests)
  greatests = map _.greatest
    (Array.mapMaybe (spanPast column.ray) placed.shapes)
  clearOfColumn greatest = fromBigInt
    (ceilingOf (greatest - column.edge) (BigInt.fromInt fortiethsPerUnit))
  wordFloors = Array.catMaybes
    ( leastShift (BigInt.fromInt tenthsPerUnit) <$> placed.shapes
        <*> Array.filter (wholeAbove foot) next.shapes
    )

-- | The quotient rounded up.
ceilingOf ∷ BigInt → BigInt → BigInt
ceilingOf numerator denominator =
  negate (floorDivide (negate numerator) denominator)

-- | Whether every vertex of the shape stands above the point.
wholeAbove ∷ Point → Array TenthPoint → Boolean
wholeAbove (Point point) shape = Array.all above shape
  where
  above vertex = vertex.y < BigInt.fromInt tenthsPerUnit * toBigInt point.y

-- | The upward ray from the foot, as wide as the wider of the connector
-- | and the slant, and the u, in fortieths, of its column's left edge an
-- | em / 16 beyond its reach.
columnFrom ∷ Style → Point → { ray ∷ Ray, edge ∷ BigInt }
columnFrom style foot = { ray, edge: footU - reach }
  where
  stroke = strokeFor style Secondary
  ray = rayOn Upward (max (connectorWidth style) (strokeWidth stroke)) foot []
  reach = toFortieths
    (ray.reach <> fromUnits (sixteenthOfEm (settingsOf style)))
  footU = toFortieths (shearPoint foot).u

-- | Whether the port stands above the fragment's own line.
aboveLine ∷ Fragment → Point → Boolean
aboveLine fragment (Point port) = port.y < yOf fragment.anchors.left
  where
  yOf (Point point) = point.y
