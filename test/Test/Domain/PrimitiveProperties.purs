-- | The generated properties of `Domain.Primitive`, with their sample
-- | sizes (P2-T04e ruling 4).
module Test.Domain.PrimitiveProperties
  ( directionProperties
  , segmentProperties
  , boundsOf
  , pairOf
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Geometry (Box, Point, fromInt)
import Domain.Primitive
  ( Direction
  , Pattern(..)
  , directionX
  , directionY
  , mkDirection
  , mkStroke
  , segmentBounds
  )
import Test.Generators (genPoint)
import Test.QuickCheck ((===))
import Test.QuickCheck.Gen (chooseInt)
import Test.Sampled (SampledGroup, defaultSizes, property)

directionProperties ∷ SampledGroup
directionProperties =
  { path: [ "Domain.Primitive", "mkDirection" ]
  , checks:
      [ property defaultSizes "accepts every other pair and keeps it"
          (keeps <$> component <*> component)
      ]
  }
  where
  component = chooseInt bottom top
  keeps dx dy = (pairOf <$> mkDirection dx dy) === expectedPair dx dy

segmentProperties ∷ SampledGroup
segmentProperties =
  { path: [ "Domain.Primitive", "segmentBounds" ]
  , checks:
      [ property defaultSizes "does not depend on the order of the ends"
          (symmetric <$> genPoint <*> genPoint)
      ]
  }
  where
  symmetric from to = boundsOf 7 from to === boundsOf 7 to from

pairOf ∷ Direction → Array Int
pairOf direction = [ directionX direction, directionY direction ]

expectedPair ∷ Int → Int → Maybe (Array Int)
expectedPair dx dy
  | dx == 0 && dy == 0 = Nothing
  | otherwise = Just (pairFrom dx dy)

pairFrom ∷ Int → Int → Array Int
pairFrom dx dy = [ dx, dy ]

boundsOf ∷ Int → Point → Point → Maybe Box
boundsOf width from to = boundsWith <$> mkStroke (fromInt width) Solid
  where
  boundsWith stroke = segmentBounds { from, to, stroke }
