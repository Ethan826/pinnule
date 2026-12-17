module Test.Domain.Primitive (primitiveSpec) where

import Prelude

import Data.Foldable (traverse_)
import Data.Maybe (Maybe(..), isJust)
import Domain.Geometry (boxHeight, boxOf, fromInt)
import Domain.Primitive
  ( Pattern(..)
  , directionX
  , directionY
  , mkDirection
  , mkStroke
  , rightward
  , strokePattern
  , strokeWidth
  , slantDirection
  )
import Test.Domain.PrimitiveProperties
  ( boundsOf
  , directionProperties
  , pairOf
  , segmentProperties
  )
import Test.Generators (at)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Tier.FastSampled (smallChecks)

primitiveSpec ∷ Spec Unit
primitiveSpec = describe "Domain.Primitive" do
  strokeSpec
  directionSpec
  segmentSpec

strokeSpec ∷ Spec Unit
strokeSpec = describe "mkStroke" do
  it "refuses a width of zero or less" do
    isJust (mkStroke (fromInt 0) Solid) `shouldEqual` false
    isJust (mkStroke (fromInt (-1)) Solid) `shouldEqual` false
  it "accepts a width of one unit and keeps what it was given" do
    ( strokeWidth <$> mkStroke (fromInt 1)
        (Dashed { on: fromInt 650, off: fromInt 303 })
    ) `shouldEqual`
      Just (fromInt 1)
    ( strokePattern <$> mkStroke (fromInt 1)
        (Dashed { on: fromInt 650, off: fromInt 303 })
    ) `shouldEqual`
      Just (Dashed { on: fromInt 650, off: fromInt 303 })

directionSpec ∷ Spec Unit
directionSpec = describe "mkDirection" do
  it "has rightward (1, 0) and the slope (33, 56) as constants" do
    [ directionX rightward, directionY rightward ] `shouldEqual` [ 1, 0 ]
    [ directionX slantDirection
    , directionY slantDirection
    ] `shouldEqual` [ 33, 56 ]
  it "refuses the zero vector" do
    isJust (mkDirection 0 0) `shouldEqual` false
  smallChecks directionProperties
  it "accepts a pair with one zero component" do
    (directionX <$> mkDirection 0 (-3)) `shouldEqual` Just 0
    (directionY <$> mkDirection 0 (-3)) `shouldEqual` Just (-3)
  describe "accepts the unit vector along each axis" do
    traverse_ acceptsPair axes
  describe "accepts the largest and smallest components, on and off the axes"
    do
      traverse_ acceptsPair extremes

-- | One test that `mkDirection` accepts the pair and keeps it.
acceptsPair ∷ Array Int → Spec Unit
acceptsPair pair = it (show pair) do
  keptPair `shouldEqual` Just pair
  where
  keptPair = pairOf <$> directionOfPair
  directionOfPair = case pair of
    [ dx, dy ] → mkDirection dx dy
    _ → Nothing

-- | The unit vector along each axis, in each sense.
axes ∷ Array (Array Int)
axes = [ [ 1, 0 ], [ -1, 0 ], [ 0, 1 ], [ 0, -1 ] ]

-- | `top` and `bottom` on each axis and in every off-axis combination.
extremes ∷ Array (Array Int)
extremes =
  [ [ top, 0 ]
  , [ bottom, 0 ]
  , [ 0, top ]
  , [ 0, bottom ]
  , [ top, top ]
  , [ top, bottom ]
  , [ bottom, top ]
  , [ bottom, bottom ]
  ]

segmentSpec ∷ Spec Unit
segmentSpec = describe "segmentBounds" do
  it "grows a right-to-left segment by half an odd width, rounded up" do
    boundsOf 151 (at 1000 500) (at 0 0)
      `shouldEqual` Just (boxOf (at (-76) (-76)) (at 1076 576))
  it "grows a bottom-to-top segment by half an even width" do
    boundsOf 150 (at 0 500) (at 0 0)
      `shouldEqual` Just (boxOf (at (-75) (-75)) (at 75 575))
  it "gives a lone horizontal segment the height of its stroke" do
    (boxHeight <$> boundsOf 2 (at 0 0) (at 1000 0))
      `shouldEqual` Just (fromInt 2)
  smallChecks segmentProperties
