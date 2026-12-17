-- | Complements drawn (P3-T01 rulings 3 and 4), read from the drawing's
-- | primitives alone: the complement divider stands on the line at the
-- | end of the slot before it and leans back, up and to the left, along
-- | (-3, -4), rising the object divider's rise rounded down to the 4-unit
-- | lattice, so its top is a whole point; the object comes before an
-- | objective complement; a compound complement opens as a fork after the
-- | divider, and a predicate fork closes before a shared one.
module Test.Features.LayoutComplements (layoutComplementsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe, maybe)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing, Segment)
import Effect.Aff (Aff)
import Features.Layout.Settings (settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.ComplementAnalyses
  ( bluntAndCallous
  , fascinatingAndTreacherous
  , slangIsVulgar
  , tastesAndSmells
  , victoriaQueen
  )
import Test.Deferred (deferred)
import Test.ForkReading
  ( crossingUprights
  , labelNamed
  , risingSegments
  , segmentsOf
  , standingUprights
  , upperOpeningCorners
  , xOf
  , yOf
  )
import Test.LayoutFixtures (drawn)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutComplementsSpec ∷ Spec Unit
layoutComplementsSpec = describe "Features.Layout, complements" do
  it "stands D01's divider on the line, leaning back onto the lattice"
    $ withDrawing reference slangIsVulgar \drawing → do
        leaningRuns drawing `shouldEqual` [ run (-864) (-990) ]
        map yOf' (leaningDividers drawing) `shouldEqual` [ zero ]
        Array.length (standingUprights drawing) `shouldEqual` 0
  it "rounds the rise up when the nearer point is above the target"
    $ withDrawing smaller slangIsVulgar \drawing →
        leaningRuns drawing `shouldEqual` [ run (-864) (-990) ]
  it "draws D01 as Slang | is \\ vulgar" $ withDrawing reference slangIsVulgar
    \drawing →
      inOrder
        [ Array.head (map (xOf <<< _.from) (crossingUprights drawing))
        , startOf "is" drawing
        , Array.head (map (xOf <<< _.from) (leaningDividers drawing))
        , startOf "vulgar" drawing
        ]
        `shouldEqual` true
  it "draws D06 as made | Victoria \\ queen" $ withDrawing reference
    victoriaQueen
    \drawing →
      inOrder
        [ startOf "made" drawing
        , Array.head (map (xOf <<< _.from) (standingUprights drawing))
        , startOf "Victoria" drawing
        , Array.head (map (xOf <<< _.from) (leaningDividers drawing))
        , startOf "queen" drawing
        ]
        `shouldEqual` true
  it "opens D03's and D07's compound complement after the divider"
    $ deferred \_ → do
        opensAfter fascinatingAndTreacherous
        opensAfter bluntAndCallous
  it "closes D05's predicate fork before the divider and delicious"
    $ withDrawing reference tastesAndSmells \drawing →
        inOrder
          [ Array.head (map (xOf <<< _.to) (risingSegments drawing))
          , Array.head (map (xOf <<< _.from) (leaningDividers drawing))
          , startOf "delicious" drawing
          ]
          `shouldEqual` true
  where
  reference = 1600
  -- This helper keeps T = 1120 at both sizes. The target is 940.8
  -- beyond a half-width of 75 or 47. Both round to 18 steps of 55.
  smaller = 1000
  yOf' segment = yOf segment.from
  opensAfter analysis = withDrawing reference analysis \drawing →
    inOrder
      [ Array.head (map (xOf <<< _.from) (leaningDividers drawing))
      , Array.head (map (xOf <<< _.from) (upperOpeningCorners drawing))
      ]
      `shouldEqual` true

-- | The analysis drawn at the font size's settings, its first
-- | alternative.
withDrawing ∷ Int → Analysis → (Drawing → Aff Unit) → Aff Unit
withDrawing size analysis use = deferred \_ →
  either fail useFirst (drawn (settingsAt (fromInt size)) analysis)
  where
  useFirst drawings = maybe (fail "no drawing") use (Array.head drawings)

-- | Solid strokes standing on y = 0 and running up and to the left.
leaningDividers ∷ Drawing → Array Segment
leaningDividers drawing = Array.filter leaning (segmentsOf drawing)
  where
  leaning segment = yOf segment.from == zero
    && xOf segment.to < xOf segment.from
    && yOf segment.to < yOf segment.from

-- | Each leaning divider's run, from its foot to its top.
leaningRuns ∷ Drawing → Array { x ∷ BigInt, y ∷ BigInt }
leaningRuns drawing = map runOf (leaningDividers drawing)
  where
  runOf segment =
    { x: xOf segment.to - xOf segment.from
    , y: yOf segment.to - yOf segment.from
    }

run ∷ Int → Int → { x ∷ BigInt, y ∷ BigInt }
run x y = { x: BigInt.fromInt x, y: BigInt.fromInt y }

startOf ∷ String → Drawing → Maybe BigInt
startOf word drawing = map (xOf <<< _.start) (labelNamed word drawing)

-- | Whether every x was found, each less than the next.
inOrder ∷ Array (Maybe BigInt) → Boolean
inOrder found = allFound && increasing
  where
  xs = Array.catMaybes found
  allFound = Array.length xs == Array.length found
  increasing = Array.all identity (Array.zipWith (<) xs (Array.drop 1 xs))
