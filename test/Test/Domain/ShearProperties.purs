-- | The translation laws of sheared coordinates and of a fragment's
-- | ports, rays, shelf and pending clauses (P3-T02a ruling 2), checked
-- | with exact equality: u = x - 33y/56, with 275210 × 56 = 15411760 parts
-- | per unit and 275210 × 33 = 9081930 per unit of fall, so a move
-- | (dx, dy) moves u by 15411760 dx - 9081930 dy, and y by 15411760 dy. The
-- | checks compute here, apart from `Domain.Shear`.
module Test.Domain.ShearProperties (shearProperties) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Domain.Fragment
  ( Fragment
  , Pending(..)
  , lower
  , lowerByBands
  , movedWith
  , overlayAll
  , shift
  )
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , fromInt
  , toBigInt
  )
import Domain.Shear (Ray, ShelfInterval, toShearedParts)
import Effect.Class (liftEffect)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.ConnectorFixtures (genConnected, genSheared)
import Test.Generators (genOffset, genUnits)
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (Gen, chooseInt)
import Test.QuickCheck.Laws.Data.Monoid (checkMonoidGen)
import Test.QuickCheck.Laws.Data.Semigroup (checkSemigroupGen)
import Test.Sampled (SampledGroup, defaultSizes, laws, property)

-- | A ray's start and a shelf interval as whole sheared parts.
type Moved = { u ∷ BigInt, y ∷ BigInt }

shearProperties ∷ SampledGroup
shearProperties =
  { path: [ "Domain.Shear and Domain.Fragment, moving the reserved" ]
  , checks:
      [ laws "sheared lengths have a lawful Semigroup and Monoid" do
          liftEffect (checkSemigroupGen genSheared)
          liftEffect (checkMonoidGen genSheared)
      , property defaultSizes "a moved fragment's ports move by the offset"
          (portsMove <$> genConnected <*> genOffset)
      , property defaultSizes
          ( "moves ray starts by 15411760 dx - 9081930 dy in u"
              <> " and 15411760 dy in y"
          )
          (raysMove <$> genConnected <*> genOffset)
      , property defaultSizes
          "a moved fragment's shelf moves by 15411760 dx - 9081930 dy"
          (shelfMoves <$> genConnected <*> genOffset)
      , property defaultSizes
          "a moved fragment's pending anchors move, their clauses stay"
          (pendingMoves <$> genConnected <*> genOffset)
      , property defaultSizes
          "lowering by dy shifts the shelf and the rays by -33 dy / 56 in u"
          (loweredShifts <$> genConnected <*> genUnits)
      , property defaultSizes
          "lowering by whole bands shifts the shelf by the move, not bands"
          (bandsShift <$> genConnected <*> genOffset <*> genBands)
      , property defaultSizes "shifting along x moves u by 15411760 dx alone"
          (shifted <$> genConnected <*> genUnits)
      , property defaultSizes "moving twice is moving once by the sum"
          (movedTwice <$> genConnected <*> genOffset <*> genOffset)
      , property defaultSizes "overlaying keeps every member of each, in order"
          (overlaid <$> genConnected <*> genConnected)
      ]
  }

genBands ∷ Gen Int
genBands = chooseInt (-8) 8

portsMove ∷ Fragment → Offset → Result
portsMove fragment offset = (moved offset fragment).ports
  === map (_ `displace` offset) fragment.ports

raysMove ∷ Fragment → Offset → Result
raysMove fragment offset = map rayStart (moved offset fragment).rays
  === map (movedBy offset <<< rayStart) fragment.rays

shelfMoves ∷ Fragment → Offset → Result
shelfMoves fragment offset = map shelfEnds (moved offset fragment).shelf
  === map (shelfMovedBy offset) fragment.shelf

pendingMoves ∷ Fragment → Offset → Result
pendingMoves fragment offset = (moved offset fragment).pending
  === map movedAnchor fragment.pending
  where
  movedAnchor (Pending pending) = Pending
    pending { anchor = displace pending.anchor offset }

loweredShifts ∷ Fragment → Units → Result
loweredShifts fragment fall =
  { rays: map rayStart lowered.rays, shelf: map shelfEnds lowered.shelf }
    ===
      { rays: map (movedBy down <<< rayStart) fragment.rays
      , shelf: map (shelfMovedBy down) fragment.shelf
      }
  where
  down = Offset { x: fromInt 0, y: fall }
  lowered = lower (fromInt 100) fall fragment

bandsShift ∷ Fragment → Offset → Int → Result
bandsShift fragment offset bands = map shelfEnds lowered.shelf
  === map (shelfMovedBy offset) fragment.shelf
  where
  lowered = lowerByBands (BigInt.fromInt bands) offset fragment

shifted ∷ Fragment → Units → Result
shifted fragment along = map shelfEnds (shift along fragment).shelf
  === map (shelfMovedBy (Offset { x: along, y: fromInt 0 })) fragment.shelf

movedTwice ∷ Fragment → Offset → Offset → Result
movedTwice fragment first second =
  reservedOf (moved second (moved first fragment))
    === reservedOf (moved (first <> second) fragment)

overlaid ∷ Fragment → Fragment → Result
overlaid first second = reservedOf both
  ===
    { ports: first.ports <> second.ports
    , rays: map rayStart (first.rays <> second.rays)
    , shelf: map shelfEnds (first.shelf <> second.shelf)
    , pending: first.pending <> second.pending
    }
  where
  both = overlayAll first.anchors (NonEmptyArray.cons' first [ second ])

reservedOf
  ∷ Fragment
  → { ports ∷ Array Point
    , rays ∷ Array Moved
    , shelf ∷ Array Moved
    , pending ∷ Array Pending
    }
reservedOf fragment =
  { ports: fragment.ports
  , rays: map rayStart fragment.rays
  , shelf: map shelfEnds fragment.shelf
  , pending: fragment.pending
  }

moved ∷ Offset → Fragment → Fragment
moved offset fragment = movedWith offset fragment.extent fragment

rayStart ∷ Ray → Moved
rayStart ray =
  { u: toShearedParts ray.start.u, y: toShearedParts ray.start.y }

-- | A shelf interval's ends, as u and y are kept in `Moved`: its left
-- | end and its right.
shelfEnds ∷ ShelfInterval → Moved
shelfEnds interval =
  { u: toShearedParts interval.left, y: toShearedParts interval.right }

-- | Move u by 15411760 dx - 9081930 dy, and y by 15411760 dy.
movedBy ∷ Offset → Moved → Moved
movedBy (Offset offset) start =
  { u: start.u + shearedUnit * toBigInt offset.x - shearedFall * toBigInt
      offset.y
  , y: start.y + shearedUnit * toBigInt offset.y
  }

-- | Both ends of a shelf interval moved by 15411760 dx - 9081930 dy.
shelfMovedBy ∷ Offset → ShelfInterval → Moved
shelfMovedBy (Offset offset) interval =
  { u: toShearedParts interval.left + change
  , y: toShearedParts interval.right + change
  }
  where
  change = shearedUnit * toBigInt offset.x - shearedFall * toBigInt offset.y

shearedUnit ∷ BigInt
shearedUnit = BigInt.fromInt 15411760

shearedFall ∷ BigInt
shearedFall = BigInt.fromInt 9081930
