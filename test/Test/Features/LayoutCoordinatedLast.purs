-- | Joined modifiers' last conjunct (G4b step 3) and the gap's least
-- | width (step 4, c), with the fixed metric and the fixtures' settings,
-- | each drawing compared with one drawn without the group:
-- |
-- | - the last conjunct's word, slant and phrase object stand, from its
-- |   attachment, exactly where they stand when it hangs alone;
-- | - with code points advancing 100, a one-letter last slant alone ends
-- |   above the dashed line's lower edge, 1755 + 38, and joined it ends
-- |   at the first lattice step at or below it, 33 × 56 = 1848; a longer
-- |   slant is unchanged; the record holds each slant as drawn. A last
-- |   phrase lengthened under a deep descent, and one that is not
-- |   (`Test.Features.LayoutCoordinatedDeep`);
-- | - an "x", whose gap needs 980 + 960 + 0 = 1940, is given the least
-- |   distance between slants, 1951, and every gap of a group the
-- |   largest room any needs; drawn, two x's stand as far apart as
-- |   their words' extents ask (Kennedy's fit), 2287, and each stands
-- |   in the middle of the room that leaves, rounded down
-- |   (`Test.Features.LayoutCoordinatedDeep`);
-- | - a last conjunct whose own word has a modifier
-- |   (`Test.Features.LayoutCoordinatedModified`);
-- | - in EB Garamond: `Test.Features.LayoutCoordinatedClose` and
-- |   `Test.Features.LayoutCoordinatedClear`.
module Test.Features.LayoutCoordinatedLast (layoutCoordinatedLastSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Diagram (Diagram, Role(..))
import Domain.Geometry (Units, fromInt)
import Effect.Aff (Aff)
import Features.Layout (Crossed)
import Features.Layout.CoordinationGaps (Gap, sharedWidth)
import Features.Layout.Style (Style)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CoordinatedLast
  ( alone
  , hungIn
  , joined
  , narrow
  , objectFrom
  , phraseOf
  , plain
  , recordedAsDrawn
  , slantTops
  , understoodGroup
  , withStyle
  )
import Test.CoordinationLayout (checkedOf)
import Test.Deferred (deferred)
import Test.Features.LayoutCoordinatedClear (layoutCoordinatedClearSpec)
import Test.Features.LayoutCoordinatedClose (layoutCoordinatedCloseSpec)
import Test.Features.LayoutCoordinatedDeep (layoutCoordinatedDeepSpec)
import Test.Features.LayoutCoordinatedModified
  ( layoutCoordinatedModifiedSpec
  )
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCoordinatedLastSpec ∷ Spec Unit
layoutCoordinatedLastSpec = describe "Features.Layout, joined modifiers' last"
  do
    it "hangs the last word as it hangs alone" $ deferred \_ →
      withStyle referenceMetrics \style → do
        compared style "presumptuously" (joined (plain "presumptuously"))
          (alone (plain "presumptuously"))
    it "hangs the last phrase and its object as they hang alone" $
      deferred \_ → withStyle referenceMetrics \style → do
        compared style "of" (joined ofParentage) (alone ofParentage)
        objectFrom style "of" "parentage" (joined ofParentage) `shouldEqual`
          objectFrom style "of" "parentage" (alone ofParentage)
    it "lengthens a short last slant to the first step past the dash" $
      deferred \_ → withStyle narrow \style → do
        let short = plain "a"
        map (aboveEdge <<< _.end.y) (hungIn style "a" (alone short))
          `shouldEqual` Just true
        map (_.end.y) (hungIn style "a" (joined short))
          `shouldEqual` Just (BigInt.fromInt 1848)
        map (_.word) (hungIn style "a" (joined short))
          `shouldEqual` map (_.word) (hungIn style "a" (alone short))
        recordedAsDrawn style "a" (joined short) `shouldEqual` Right true
    it "leaves a long last slant as it is" $ deferred \_ →
      withStyle narrow \style → do
        let long = plain "abcdefghijkl"
        map (aboveEdge <<< _.end.y) (hungIn style "abcdefghijkl" (alone long))
          `shouldEqual` Just false
        hungIn style "abcdefghijkl" (joined long) `shouldEqual`
          hungIn style "abcdefghijkl" (alone long)
        recordedAsDrawn style "abcdefghijkl" (joined long)
          `shouldEqual` Right true
    -- In a drawing Kennedy's fit keeps slanted words' boxes further apart
    -- than c, 2287 for two x's, so c decides where a gap's room is less
    -- and nothing else asks more: here, a room of 1940 for "x".
    it "gives an x's gap the least distance between slants, 1951" $
      deferred \_ → withStyle referenceMetrics \style → do
        sharedWidth style Secondary [ gapOf (fromInt 960) ]
          `shouldEqual` fromInt 1951
        sharedWidth style Secondary
          [ gapOf (fromInt 960), gapOf (fromInt 2880) ]
          `shouldEqual` fromInt 3860
    it "stands two x's slants as far apart as their words ask, 2287" $
      deferred \_ → withStyle referenceMetrics \style →
        map spacings (checkedOf style understoodGroup)
          `shouldEqual` Right [ BigInt.fromInt 2287, BigInt.fromInt 2287 ]
    layoutCoordinatedDeepSpec
    layoutCoordinatedModifiedSpec
    layoutCoordinatedCloseSpec
    layoutCoordinatedClearSpec
  where
  ofParentage = phraseOf "of" "parentage"

-- | Whether a slant ending at the depth given ends above the dashed
-- | line's lower edge, 1755 + 38.
aboveEdge ∷ BigInt → Boolean
aboveEdge depth = depth < BigInt.fromInt 1793

-- | A gap whose label advances as given and keeps the fixed metric's
-- | clearances under a heavy line, 980 on the left and 0 on the right.
gapOf ∷ Units → Gap
gapOf advance =
  { text: "x"
  , size: { advance, ascent: fromInt 1120, descent: fromInt 0 }
  , clearances: { left: fromInt 980, right: fromInt 0 }
  }

-- | The comparison of the word given in two drawings, each present.
compared ∷ Style → String → Diagram → Diagram → Aff Unit
compared style word one other = do
  map (const true) (hungIn style word one) `shouldEqual` Just true
  hungIn style word one `shouldEqual` hungIn style word other

-- | How far apart the slants leaving the line at 0 stand, left to right.
spacings ∷ Crossed → Array BigInt
spacings checked = Array.zipWith (-) (Array.drop 1 tops) tops
  where
  tops = slantTops checked
