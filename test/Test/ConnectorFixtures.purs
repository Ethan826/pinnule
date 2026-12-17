-- | Fragments that carry what connectors need, for the tests of P3-T02a
-- | (ruling 6): no construct makes them yet, so the tests build them
-- | here, as values.
module Test.ConnectorFixtures
  ( genSheared
  , genConnected
  , bare
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Domain.Extent (noExtent)
import Domain.Fragment (Fragment, Pending(..), unconnected)
import Domain.Geometry (Units, boxOf, fromInt, toBigInt)
import Domain.Shear
  ( Heading(..)
  , Ray
  , Sheared
  , ShelfInterval
  , connectorReach
  , fromShearedParts
  , rayFrom
  )
import Test.Generators (at, genPoint, genUnits)
import Test.QuickCheck.Gen (Gen, arrayOf, chooseInt, elements, resize)

-- | Fortieths reaching well past 2^53, as `genUnits` does.
genSheared ∷ Gen Sheared
genSheared = fromShearedParts <<< toBigInt <$> genUnits

-- | A fragment drawing nothing at the origin, with a few ports, rays,
-- | shelf intervals and pending clauses, anywhere.
genConnected ∷ Gen Fragment
genConnected = connected <$> few genPoint <*> few genRay <*> few genShelf
  <*> few genPoint
  where
  connected ports rays shelf anchors = bare
    { ports = ports
    , rays = rays
    , shelf = shelf
    , pending = map pendingAt anchors
    }
  pendingAt anchor = Pending { anchor, clause: bare }

-- | A fragment that draws nothing, at the origin.
bare ∷ Fragment
bare = unconnected
  { bounds: boxOf origin origin
  , anchors:
      { left: origin
      , right: origin
      , attachments: []
      , marked: { first: origin, last: origin }
      }
  , primitives: []
  , shapes: []
  , extent: noExtent
  , junctions: []
  , crossings: []
  }
  where
  origin = at 0 0

genRay ∷ Gen Ray
genRay = rayFrom <$> genHeading <*> genWidth <*> genPoint

genHeading ∷ Gen Heading
genHeading = elements (NonEmptyArray.cons' Downward [ Upward ])

genWidth ∷ Gen Units
genWidth = fromInt <$> chooseInt 1 400

genShelf ∷ Gen ShelfInterval
genShelf = intervalOf <$> genSheared <*> genSheared <*> genWidth
  where
  intervalOf a b width =
    { left: min a b, right: max a b, reach: connectorReach width }

few ∷ ∀ a. Gen a → Gen (Array a)
few generator = resize fewest (arrayOf generator)

fewest ∷ Int
fewest = 4
