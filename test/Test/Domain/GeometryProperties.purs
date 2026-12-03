-- | The generated properties of `Domain.Geometry`, with their sample
-- | sizes (P2-T04e ruling 4): the laws, exact arithmetic past 2^53, and
-- | the union of boxes.
module Test.Domain.GeometryProperties
  ( unitsProperties
  , pointProperties
  , boxProperties
  , doublePrecisionLimit
  ) where

import Prelude

import Data.Array as Array
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point(..)
  , boxHeight
  , boxWidth
  , displace
  , maxCorner
  , minCorner
  , negateUnits
  , offsetBetween
  , toBigInt
  )
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import JS.BigInt (BigInt, fromTLInt)
import Test.Generators (genBox, genOffset, genPoint, genUnits)
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (randomSample')
import Test.QuickCheck.Laws.Data.Monoid (checkMonoidGen)
import Test.QuickCheck.Laws.Data.Semigroup (checkSemigroupGen)
import Test.Sampled
  ( SampledGroup
  , Sizes
  , defaultSizes
  , laws
  , property
  , sampled
  )
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

-- | How many values the reach of the generator is judged on, in both
-- | tiers: a smaller sample could miss the values it must reach.
reachSizes ∷ Sizes
reachSizes = { small: 400, full: 400 }

unitsProperties ∷ SampledGroup
unitsProperties =
  { path: [ "Domain.Geometry", "Units" ]
  , checks:
      [ sampled reachSizes
          "the generator reaches past 2^53 in both directions"
          reachesPastPrecision
      , laws "has a lawful Semigroup and Monoid" do
          liftEffect (checkSemigroupGen genUnits)
          liftEffect (checkMonoidGen genUnits)
      , property defaultSizes "negates exactly" (cancels <$> genUnits)
      ]
  }
  where
  cancels units = units <> negateUnits units === mempty

pointProperties ∷ SampledGroup
pointProperties =
  { path: [ "Domain.Geometry", "Point and Offset" ]
  , checks:
      [ laws "offsets have a lawful Monoid" do
          liftEffect (checkSemigroupGen genOffset)
          liftEffect (checkMonoidGen genOffset)
      , property defaultSizes
          "displacing by the offset between two points reaches the second"
          (reaches <$> genPoint <*> genPoint)
      , property defaultSizes "the offset from a point to itself is empty"
          (selfOffset <$> genPoint)
      , property defaultSizes "displacing twice is displacing by the sum"
          (displacedTwice <$> genPoint <*> genOffset <*> genOffset)
      ]
  }
  where
  reaches p q = displace p (offsetBetween p q) === q
  selfOffset p = offsetBetween p p === mempty
  displacedTwice p u v = displace (displace p u) v === displace p (u <> v)

boxProperties ∷ SampledGroup
boxProperties =
  { path: [ "Domain.Geometry", "Box" ]
  , checks:
      [ laws "has an associative Semigroup"
          (liftEffect (checkSemigroupGen genBox))
      , property defaultSizes "is commutative"
          (commutative <$> genBox <*> genBox)
      , property defaultSizes "is idempotent" (idempotent <$> genBox)
      , property defaultSizes "holds both boxes"
          (holds <$> genBox <*> genBox)
      , property defaultSizes
          "reaches its greatest corner from its least by its width and height"
          (spans <$> genBox)
      ]
  }
  where
  spans box = displace (minCorner box) (sizeOf box) === maxCorner box
  sizeOf box = Offset { x: boxWidth box, y: boxHeight box }
  commutative a b = a <> b === b <> a
  idempotent a = a <> a === a

-- | 2^53 + 1, written as a literal so that the range check does not rest
-- | on the `Units` arithmetic it checks.
doublePrecisionLimit ∷ BigInt
doublePrecisionLimit = fromTLInt (Proxy ∷ Proxy 9007199254740993)

reachesPastPrecision ∷ Int → Aff Unit
reachesPastPrecision size = do
  sample ← liftEffect (randomSample' size genUnits)
  Array.any abovePrecision (map toBigInt sample) `shouldEqual` true
  Array.any belowNegativePrecision (map toBigInt sample) `shouldEqual` true
  where
  abovePrecision count = count > doublePrecisionLimit
  belowNegativePrecision count = count < negate doublePrecisionLimit

holds ∷ Box → Box → Result
holds a b = Array.all inside corners === true
  where
  joined = a <> b
  corners = [ minCorner a, maxCorner a, minCorner b, maxCorner b ]
  inside = within (minCorner joined) (maxCorner joined)

-- | Whether a point lies within the corners, compared coordinate by
-- | coordinate rather than through the union under test.
within ∷ Point → Point → Point → Boolean
within (Point low) (Point high) (Point point) =
  low.x <= point.x && point.x <= high.x
    && low.y <= point.y
    && point.y <= high.y
