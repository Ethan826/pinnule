-- | A phrase's slant beside a g whose ink runs wide of its advance
-- | (P2-T04d ruling 5), moved to the nearer clear side (G4c ruling 2):
-- | left, where the horizontal grows on the left, and right, where it
-- | ends ceil(0.64 × 1120) = 717 units past the moved slant (G2c ruling
-- | 2). The fixed metric at 1600 and the reference settings, as in
-- | `Test.Features.LayoutDescendersLine`.
module Test.Features.LayoutDescendersWide (layoutDescendersWideSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Test.Deferred (deferred)
import Test.DescendersLayout
  ( drawnWith
  , faultsOf
  , horizontalOf
  , ink
  , objectSlants
  , phraseWith
  , whole
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldNotEqual)

layoutDescendersWideSpec ∷ Spec Unit
layoutDescendersWideSpec =
  describe "Features.Layout, a phrase's slant beside wide ink" do
    it "moves a phrase's slant to the nearer side of wide ink"
      $ deferred \_ → do
          -- g's ink runs 1000 before its origin to 2000 past it: from
          -- "xg"'s start, -40 to 2960, and 132 below the horizontal. "m"
          -- clears it at 2960 + 133 = 3093, 2133 from the word's center
          -- at 960, or at -40 - 238 = -278, 1238 from it, so it moves
          -- left (G4c ruling 2), and the horizontal grows on the left.
          faultsOf wide xg `shouldEqual` Right []
          map (objectSlants "xg") (drawnWith wide xg)
            `shouldEqual` Right (Just [ whole (-278) ])
          map (map _.end <<< horizontalOf) (drawnWith [] xg)
            `shouldNotEqual` map (map _.end <<< horizontalOf)
              (drawnWith wide xg)
    it "grows a phrase's horizontal past a slant moved right of wide ink"
      $ deferred \_ → do
          -- g's ink runs 1000 before its origin to 1000 past it: from
          -- "xg"'s start, -40 to 1960. "m" clears it at 1960 + 133 = 2093,
          -- 1133 from the word's center at 960, nearer than -278, 1238
          -- from it, so it moves right, past the end of "xg" and its
          -- padding: the horizontal ends ceil(0.64 × 1120) = 717 units
          -- past it.
          faultsOf rightward xg `shouldEqual` Right []
          map (objectSlants "xg") (drawnWith rightward xg)
            `shouldEqual` Right (Just [ whole 2093 ])
          map (map grownBy <<< horizontalOf) (drawnWith rightward xg)
            `shouldEqual` Right (Just (Just (whole 717)))
  where
  wide = [ ink "g" (-1000) 2000 ]
  rightward = [ ink "g" (-1000) 1000 ]
  xg = phraseWith "xg" [ "m" ] []
  grownBy line = map (line.end - _) (Array.last line.slants)
