-- | A correlative's dashed line keeps clear of the fork's arms whatever
-- | its stroke (P2-T04 review round 2, F2). In EB Garamond, a style that
-- | draws the Connector role 10000 units wide, and so the line joining
-- | "Both" to "and" in "Both friend and foe live", is accepted; the
-- | clearance oracle compares strokes with labels and labels with each
-- | other, not strokes with strokes, so the line is checked here against
-- | both arms directly: every corner of its stroke lies a hair, an em /
-- | 16, beyond each arm's stroke, measured at right angles to the arm.
module Test.Features.LayoutForkLink (layoutForkLinkSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Foldable (all)
import Data.Maybe (maybe)
import Domain.Geometry (fromInt, halfRoundedUp, toBigInt)
import Domain.Primitive (Corner, Drawing, Segment, strokeWidth)
import Features.Layout.Style (MarkLength(..), Settings, sixteenthOfEm)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CompoundAnalyses (bothFriendAndFoe)
import Test.Deferred (deferred)
import Test.ForkReading (closingCorners, dashedLevels, xOf, yOf)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutForkLinkSpec ∷ Spec Unit
layoutForkLinkSpec = describe "Features.Layout, a correlative's line" do
  it "keeps a 10000-unit Connector line a hair beyond both arms"
    $ deferred \_ →
        withGaramond (heavyConnector unit) \_ style →
          either fail firstClear (drawnAll style bothFriendAndFoe)
  where
  firstClear drawings = maybe (fail "no drawing") clearOfArms
    (Array.head drawings)
  clearOfArms drawing = linkFacts drawing
    `shouldEqual` { arms: 2, links: 1, clear: true }

-- | EB Garamond's settings with the Connector role 10000 units wide, and
-- | the gaps and dividers the least the style accepts with it: each gap
-- | more than half the width, each divider's height at least half the
-- | width and the width again. Built when called.
heavyConnector ∷ Unit → Settings
heavyConnector _ = (garamondSettings unit)
  { textGap = beyondHalf
  , hangGap = beyondHalf
  , subjectDividerRise = FixedLength shown
  , subjectDividerDrop = FixedLength shown
  , objectDividerRise = FixedLength shown
  , complementDividerRise = FixedLength shown
  , lines { connector { width = fromInt connectorWidth } }
  }
  where
  beyondHalf = fromInt (connectorWidth / 2 + 1)
  shown = fromInt (connectorWidth / 2 + connectorWidth)

connectorWidth ∷ Int
connectorWidth = 10000

-- | How many arms and dashed level lines the drawing has, and whether
-- | every link clears every arm.
linkFacts ∷ Drawing → { arms ∷ Int, links ∷ Int, clear ∷ Boolean }
linkFacts drawing =
  { arms: Array.length arms
  , links: Array.length links
  , clear: all clearOfEvery links
  }
  where
  arms = closingCorners drawing
  links = dashedLevels drawing
  clearOfEvery link = all (clearOf link) arms

-- | Whether each corner of the link's stroke, its ends cut square, lies
-- | at least half the arm's width and a hair from the arm's center line,
-- | all on one side of it. Five times the distance from the line through
-- | the apex along (3, ±4) is 4 (x − ax) ∓ 3 (y − ay), an exact integer.
clearOf ∷ Segment → Corner → Boolean
clearOf link arm = all beyond distances || all (_ <= negate least) distances
  where
  half = toBigInt (halfRoundedUp (strokeWidth link.stroke))
  armHalf = toBigInt (halfRoundedUp (strokeWidth arm.stroke))
  least = five * (armHalf + hairIn (garamondSettings unit))
  beyond distance = distance >= least
  apexX = xOf arm.to
  apexY = yOf arm.to
  falling = yOf arm.corner < apexY
  across x y = four * (x - apexX)
    - (if falling then three else negate three) * (y - apexY)
  corners = do
    x ← [ xOf link.from, xOf link.to ]
    y ← [ yOf link.from - half, yOf link.from + half ]
    pure { x, y }
  distanceOf corner = across corner.x corner.y
  distances = map distanceOf corners

-- | An em / 16 in the settings given, measured when a check runs.
hairIn ∷ Settings → BigInt
hairIn settings = toBigInt (sixteenthOfEm settings)

three ∷ BigInt
three = BigInt.fromInt 3

four ∷ BigInt
four = BigInt.fromInt 4

five ∷ BigInt
five = BigInt.fromInt 5
