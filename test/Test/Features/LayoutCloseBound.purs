-- | The close bound at its boundary (G4c procedure step 4, R15), checked
-- | by the polygon oracle written apart from layout (`Test.Overlap`,
-- | `Test.OverlapMargin`) with geometry of the test's own: a slot built
-- | for the window, whose one box reaches 1001 along the line from its
-- | attachment at 0, 200 above the line to 300 below it. The divider's
-- | stroke, 150 wide, keeps an em / 16 (100) from it only from 1001 + 100
-- | + 75 = 1176, past the window's least distance of 1064, so the
-- | forbidden interval and not that floor sets the bound. No drawn line
-- | was found to do this: in the crowded subjects tried, with and without
-- | descenders on the subject, the floor or the subject word's own
-- | padding set the divider.
module Test.Features.LayoutCloseBound (layoutCloseBoundSpec) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Diagram (Role(..))
import Domain.Geometry (fromInt, toBigInt)
import Features.Layout.CloseWindow (windowOf)
import Features.Layout.Style (Style, tallLetterOf)
import JS.BigInt (BigInt)
import Test.Deferred (deferred)
import Test.Features.LayoutCloseBoundary
  ( big
  , dividerOf
  , dividerStroke
  , fixedStyle
  , hairOf
  , scaled
  )
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Overlap (partsPerUnit)
import Test.OverlapMargin (apartBy)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCloseBoundSpec ∷ Spec Unit
layoutCloseBoundSpec =
  describe "Features.Layout, the close bound at its boundary" do
    it "bounds the divider where a box, not the floor, first keeps a hair"
      $ deferred \_ →
          map boundBeside (fixedStyle unit) `shouldEqual` Right
            (Just { pastFloor: true, apart: true, oneNearer: false })

-- | The window's bound beside the built slot: past the floor of 0.95
-- | tall letters, rounded up; apart from the slot by a hair there; and
-- | not apart one unit nearer.
boundBeside
  ∷ Style
  → Maybe { pastFloor ∷ Boolean, apart ∷ Boolean, oneNearer ∷ Boolean }
boundBeside style = do
  window ← windowOf style measured (dividerOf style Primary)
  let
    least = window.least
    tall = toBigInt (tallLetterOf style)
    floor = toBigInt window.attachment + (big 95 * tall + big 99) / big 100
  apart ← boxApart least
  oneNearer ← boxApart (least <> fromInt (-1))
  pure { pastFloor: toBigInt least > floor, apart, oneNearer }
  where
  measured =
    { fragment: boxFragment style 0 (-200) 1001 300
    , gaps: []
    , words: Nothing
    , branches: []
    }
  box = map inParts
    [ { x: 0, y: -200 }
    , { x: 1001, y: -200 }
    , { x: 1001, y: 300 }
    , { x: 0, y: 300 }
    ]
  boxApart position = do
    stroke ← dividerStroke style Primary position
    pure (apartBy (hairOf style) box stroke)

inParts ∷ { x ∷ Int, y ∷ Int } → { x ∷ BigInt, y ∷ BigInt }
inParts v = scaled partsPerUnit { x: big v.x, y: big v.y }
