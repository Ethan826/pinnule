module Test.Domain.Geometry (geometrySpec) where

import Prelude

import Data.Array as Array
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point(..)
  , boxHeight
  , boxOf
  , boxWidth
  , displace
  , fromInt
  , grow
  , maxCorner
  , minCorner
  , negateUnits
  , offsetBetween
  , toBigInt
  )
import Effect.Class (liftEffect)
import JS.BigInt (BigInt, fromTLInt)
import Test.Generators
  ( at
  , genBox
  , genOffset
  , genPoint
  , genUnits
  , pastDoublePrecision
  )
import Test.QuickCheck (Result, quickCheckGen, (===))
import Test.QuickCheck.Gen (randomSample')
import Test.QuickCheck.Laws.Data.Monoid (checkMonoidGen)
import Test.QuickCheck.Laws.Data.Semigroup (checkSemigroupGen)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

geometrySpec ∷ Spec Unit
geometrySpec = describe "Domain.Geometry" do
  unitsSpec
  pointSpec
  boxSpec

unitsSpec ∷ Spec Unit
unitsSpec = describe "Units" do
  it "the generator reaches past 2^53 in both directions" do
    sample ← liftEffect (randomSample' 400 genUnits)
    Array.any abovePrecision (map toBigInt sample) `shouldEqual` true
    Array.any belowNegativePrecision (map toBigInt sample) `shouldEqual` true
  it "builds 2^53 + 1 units exactly" do
    toBigInt pastDoublePrecision `shouldEqual` doublePrecisionLimit
  it "has a lawful Semigroup and Monoid" do
    liftEffect (checkSemigroupGen genUnits)
    liftEffect (checkMonoidGen genUnits)
  it "negates exactly" do
    liftEffect (quickCheckGen (cancels <$> genUnits))
  it "adds exactly past 2^53" do
    (pastDoublePrecision <> negateUnits (fromInt 1) <> fromInt 1)
      `shouldEqual` pastDoublePrecision
    (pastDoublePrecision == pastDoublePrecision <> fromInt 1)
      `shouldEqual` false
  where
  cancels units = units <> negateUnits units === mempty
  abovePrecision count = count > doublePrecisionLimit
  belowNegativePrecision count = count < negate doublePrecisionLimit

-- | 2^53 + 1, written as a literal so that the range check does not rest
-- | on the `Units` arithmetic it checks.
doublePrecisionLimit ∷ BigInt
doublePrecisionLimit = fromTLInt (Proxy ∷ Proxy 9007199254740993)

pointSpec ∷ Spec Unit
pointSpec = describe "Point and Offset" do
  it "offsets have a lawful Monoid" do
    liftEffect (checkSemigroupGen genOffset)
    liftEffect (checkMonoidGen genOffset)
  it "displacing by the offset between two points reaches the second" do
    liftEffect (quickCheckGen (reaches <$> genPoint <*> genPoint))
  it "the offset from a point to itself is empty" do
    liftEffect (quickCheckGen (selfOffset <$> genPoint))
  it "displacing twice is displacing by the sum" do
    liftEffect (quickCheckGen twice)
  it "an offset points from the first point to the second" do
    offsetBetween (at 1 2) (at 4 0)
      `shouldEqual` Offset { x: fromInt 3, y: fromInt (-2) }
  where
  reaches p q = displace p (offsetBetween p q) === q
  selfOffset p = offsetBetween p p === mempty
  twice = displacedTwice <$> genPoint <*> genOffset <*> genOffset
  displacedTwice p u v = displace (displace p u) v === displace p (u <> v)

boxSpec ∷ Spec Unit
boxSpec = describe "Box" do
  it "has an associative Semigroup" do
    liftEffect (checkSemigroupGen genBox)
  it "is commutative" do
    liftEffect (quickCheckGen commutes)
  it "is idempotent" do
    liftEffect (quickCheckGen (idempotent <$> genBox))
  it "holds both boxes" do
    liftEffect (quickCheckGen holdsBoth)
  it "orders its corners whatever order they arrive in" do
    minCorner (boxOf (at 10 0) (at 0 20)) `shouldEqual` at 0 0
    maxCorner (boxOf (at 10 0) (at 0 20)) `shouldEqual` at 10 20
  it "is the smallest box holding both" do
    (boxOf (at 0 0) (at 1 1) <> boxOf (at 5 (-3)) (at 6 (-2)))
      `shouldEqual` boxOf (at 0 (-3)) (at 6 1)
  it "grows outward by a positive amount on every side" do
    grow (fromInt 3) (boxOf (at 0 0) (at 10 20))
      `shouldEqual` boxOf (at (-3) (-3)) (at 13 23)
  it "shrinks inward by a negative amount on every side" do
    grow (fromInt (-2)) (boxOf (at 0 0) (at 10 20))
      `shouldEqual` boxOf (at 2 2) (at 8 18)
  it "has the width and height of its corners' spans" do
    boxWidth (boxOf (at 10 (-5)) (at 0 20)) `shouldEqual` fromInt 10
    boxHeight (boxOf (at 10 (-5)) (at 0 20)) `shouldEqual` fromInt 25
  it "reaches its greatest corner from its least by its width and height" do
    liftEffect (quickCheckGen (spans <$> genBox))
  where
  spans box = displace (minCorner box) (sizeOf box) === maxCorner box
  sizeOf box = Offset { x: boxWidth box, y: boxHeight box }
  commutes = commutative <$> genBox <*> genBox
  commutative a b = a <> b === b <> a
  idempotent a = a <> a === a
  holdsBoth = holds <$> genBox <*> genBox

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
