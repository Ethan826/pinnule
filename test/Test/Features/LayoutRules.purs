module Test.Features.LayoutRules (layoutRulesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (any)
import Data.Maybe (fromMaybe, maybe)
import Domain.Diagram (Diagram)
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , mkStroke
  , rightward
  , strokeWidth
  )
import Features.Layout.Style (Settings)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Analyses (clearThinking, loveConquers)
import Test.Deferred (deferred)
import Test.LayoutDiagrams
  ( clause
  , farthestSlantedReach
  , isLevel
  , isSlanted
  , isSlantedLabel
  , isUpright
  , labelsOf
  , placementOf
  , segmentsOf
  , slotOf
  , uprights
  )
import Test.LayoutFixtures
  ( box
  , drawn
  , drawnDiagram
  , fixtureSettings
  , level
  , line
  , withStrokes
  )
import Test.Overlap
  ( inParts
  , interiorsMeet
  , strokeRectangle
  , textQuadrilateral
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutRulesSpec ∷ Spec Unit
layoutRulesSpec = describe "Features.Layout, rules" do
  it "the subject divider crosses the baseline; the object one rises"
    $ deferred \_ → do
        -- From the hand-worked "Clear thinking" drawing: the subject
        -- divider at 7680 + 1120 = 8800 runs 1400 above and below;
        -- the object divider at 8800 + 4800 + 1120 = 14720 rises 1400
        -- from the line.
        (map uprights <$> drawn fixtureSettings clearThinking)
          `shouldEqual` (pure <$> withStrokes dividers)
  it "draws baselines and dividers at 150 and slants at 75" $ deferred \_ →
    (map widths <$> drawn fixtureSettings clearThinking)
      `shouldEqual` pure
        [ { level: map fromInt [ 150 ]
          , upright: map fromInt [ 150, 150 ]
          , slanted: map fromInt [ 75, 75 ]
          }
        ]
  it "takes the Primary stroke from the style, and fits dividers to it"
    $ deferred \_ → do
        -- Primary at 100: the divider occupies x - 50 to x + 50. The
        -- 560 word padding on each side exceeds 100 + 50, so Love's
        -- stretch is 3840 + 1120 = 4960, conquers starts at 5520 and
        -- its stretch adds 7680 + 1120 = 8800, total 13760. Bounds:
        -- x from -50 to 13810, y from
        -- -1680 to 1425. The divider rises and drops 1325 + 50 = 1375.
        drawn narrowPrimary loveConquers `shouldEqual` narrowLove
  it "preserves the edge gap when Primary changes" $ deferred \_ → do
    -- The fixture gap measures 400 from the heavy center. At width 100
    -- that is 350 from its edge, or 388 from a light center. The two
    -- labels solve 56x - 33y = 65 × 388 at the same projected start.
    (map slantNormalGaps <$> drawn narrowPrimary clearThinking)
      `shouldEqual` pure [ [ BigInt.fromInt 388, BigInt.fromInt 388 ] ]
  it "keeps a long modifier's text clear of the next slot" $ deferred \_ →
    (longModifierReach <$> drawnDiagram fixtureSettings longModifier)
      `shouldEqual` pure
        { meetsDivider: false, meetsWords: false, runsPast: true }
  where
  dividers { heavy } =
    [ line heavy 8800 (-1400) 8800 1400, line heavy 14720 0 14720 (-1400) ]

narrowPrimary ∷ Settings
narrowPrimary = fixtureSettings
  { lines { primary { width = fromInt 100 } } }

-- | "Love conquers." with a Primary of 100, worked by hand above.
narrowLove ∷ Either String (Array Drawing)
narrowLove = maybe (Left "a 100 stroke was refused") Right narrow
  where
  narrow = drawingWith <$> mkStroke (fromInt 100) Solid
  drawingWith thin =
    [ { bounds: box (-50) (-1680) 13810 1425
      , primitives:
          [ line thin 0 0 13760 0
          , level "Love" 560 (-400)
          , line thin 4960 (-1375) 4960 1375
          , level "conquers" 5520 (-400)
          ]
      }
    ]

-- | The exact normal distance from each slant center to its label.
slantNormalGaps ∷ Drawing → Array BigInt
slantNormalGaps drawing = Array.zipWith gap slants slantedLabels
  where
  slants = Array.filter isSlanted (segmentsOf drawing)
  slantedLabels = Array.filter isSlantedLabel (labelsOf drawing)
  gap slant label = distance slant.from label.start
  distance (Point a) (Point b) =
    ( BigInt.fromInt 56 * difference b.x a.x
        - BigInt.fromInt 33 * difference b.y a.y
    ) / BigInt.fromInt 65
  difference end start = toBigInt end - toBigInt start

widths
  ∷ Drawing
  → { level ∷ Array Units, upright ∷ Array Units, slanted ∷ Array Units }
widths drawing =
  { level: widthsOf isLevel
  , upright: widthsOf isUpright
  , slanted: widthsOf isSlanted
  }
  where
  widthsOf keep = map widthOf (Array.filter keep (segmentsOf drawing))
  widthOf segment = strokeWidth segment.stroke

-- | "The extraordinarily magnificent dog barks." as a diagram: three
-- | slants under "dog", the longest 15 code points, beside the short
-- | "barks".
longModifier ∷ Diagram
longModifier = clause
  (slotOf "dog" [ "The", "extraordinarily", "magnificent" ])
  (slotOf "barks" [])
  []

-- | Whether any slanted label's exact text box meets the divider's
-- | stroke or the next slot's words' box, and whether the farthest label
-- | runs on past the divider (under the next slot's line, as R3 allows),
-- | so that the first two are not decided by distance alone.
longModifierReach
  ∷ Drawing
  → { meetsDivider ∷ Boolean, meetsWords ∷ Boolean, runsPast ∷ Boolean }
longModifierReach drawing =
  { meetsDivider: any (meetsAny dividerStrokes) slantedBoxes
  , meetsWords: any (meetsAny nextWords) slantedBoxes
  , runsPast: reach > dividerX
  }
  where
  dividers = Array.filter isUpright (segmentsOf drawing)
  dividerStrokes = Array.mapMaybe strokeRectangle dividers
  dividerX = maxOr zero (map (_.x <<< inParts <<< _.from) dividers)
  boxOf label = placementOf label >>= textQuadrilateral
  slantedBoxes = Array.mapMaybe boxOf
    (Array.filter isSlantedLabel (labelsOf drawing))
  nextWords = Array.mapMaybe boxOf
    (Array.drop 1 (Array.filter isLevelLabel (labelsOf drawing)))
  isLevelLabel label = label.direction == rightward
  meetsAny polygons polygon = any (interiorsMeet polygon) polygons
  reach = fromMaybe zero (farthestSlantedReach drawing)

maxOr ∷ BigInt → Array BigInt → BigInt
maxOr fallback values = Array.foldl max fallback values
