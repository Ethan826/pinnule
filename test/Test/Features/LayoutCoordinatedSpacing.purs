-- | The spacing of coordinated modifiers is the least that meets its
-- | margins (P2-T04b ruling 3), each checked against the margin with the
-- | separating-axis measure layout keeps (`Features.Layout.Clearance`) on
-- | polygons the test builds itself (`Test.Overlap`), and one unit less
-- | shown to fail it. Worked with the fixed metric at 1600 and the
-- | fixtures' settings: an em / 16 of 100, a label box from 400 (the hang
-- | gap) to 2000 below the line (ascent 1280, descent 320), the dotted
-- | stroke 75 wide, so its center at 2000 + 100 + 38 = 2138; conjuncts
-- | hang ceil(2138 / 4) = 535 steps down; "(and)" advances 4800, and its
-- | gap is ceil((6 × 2000 + 10 × 100 + 5 × 75) / 8) = 1672, plus 4800,
-- | plus ceil((10 × 100 + 5 × 75 - 6 × 400) / 8) = -128: 6344.
module Test.Features.LayoutCoordinatedSpacing
  ( layoutCoordinatedSpacingSpec
  ) where

import Prelude

import Data.Either (Either(..), either)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Role(..))
import Domain.Geometry (Units, fromInt, times, toBigInt)
import Domain.Primitive (Pattern(..), mkStroke, rightward)
import Effect.Aff (Aff)
import Features.Layout.Clearance (clearBeyond)
import Features.Layout.CoordinationSpacing
  ( Margins
  , gapWidth
  , hangingSteps
  , labelBaseline
  , labelOffset
  , lineDepth
  , marginsOf
  )
import Features.Layout.Style (Style, heaviestStroke)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Generators (at)
import Test.LayoutFixtures (checkedStyle, fixtureSettings, referenceStyle)
import Test.Overlap (Polygon, Vertex, strokeRectangle, textQuadrilateral)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutCoordinatedSpacingSpec ∷ Spec Unit
layoutCoordinatedSpacingSpec =
  describe "Features.Layout, coordinated modifiers' spacing" do
    it "works the depths and the gap from the fixed metric" do
      withMargins \margins → do
        labelBaseline margins `shouldEqual` fromInt 1680
        lineDepth margins `shouldEqual` fromInt 2138
        hangingSteps margins `shouldEqual` fromInt 535
        gapWidth margins (fromInt 4800) `shouldEqual` fromInt 6344
        labelOffset margins (fromInt 6344) (fromInt 4800)
          `shouldEqual` fromInt 1672
    it "stands the dotted line where the label clears it, and no higher" do
      withMargins \margins → do
        labelClearsLine margins (lineDepth margins) `shouldEqual` Just true
        labelClearsLine margins (lineDepth margins <> fromInt (-1))
          `shouldEqual` Just false
    it "hangs the conjuncts at the first step at or below the dotted line" do
      withMargins \margins → do
        (times 4 (hangingSteps margins) >= lineDepth margins)
          `shouldEqual` true
        (times 4 (hangingSteps margins <> fromInt (-1)) < lineDepth margins)
          `shouldEqual` true
    it "keeps labels an em / 16 below a heavy line, hang gap 76, text gap 500"
      do
        withNarrowGaps \style → do
          let margins = marginsOf style Secondary Connector
          labelClearsHanging style margins (fromInt 0) `shouldEqual` Just true
          labelClearsHanging style margins (fromInt (-1))
            `shouldEqual` Just false
    it "makes the gap as wide as lets the label clear both slants, no less" do
      withMargins \margins → do
        let
          width = gapWidth margins (fromInt 4800)
          offset = labelOffset margins width (fromInt 4800)
          narrower = width <> fromInt (-1)
        clears margins width offset
          `shouldEqual` Just { left: true, right: true }
        clears margins narrower offset
          `shouldEqual` Just { left: true, right: false }
        clears margins narrower (offset <> fromInt (-1))
          `shouldEqual` Just { left: false, right: true }

-- | The margins of `Secondary` conjuncts and a `Connector` line, in the
-- | fixtures' style, the check run when the test runs.
withMargins ∷ (Margins → Aff Unit) → Aff Unit
withMargins check = deferred checked
  where
  checked _ = case force referenceStyle of
    Left reason → fail reason
    Right style → check (marginsOf style Secondary Connector)

-- | The fixtures' style with C12's failing settings (P2-T04b review 5,
-- | F4): a hang gap of 76, half the heavy line's 150 and one, and a text
-- | gap of 500, so that the drop a slant's word keeps is the hang gap.
withNarrowGaps ∷ (Style → Aff Unit) → Aff Unit
withNarrowGaps check = deferred checked
  where
  narrow = fixtureSettings { hangGap = fromInt 76, textGap = fromInt 500 }
  checked _ = either fail check (checkedStyle narrow)

-- | Whether "(and)"'s box, moved down by the amount given (up, if it is
-- | negative), lies an em / 16 below the heaviest line the style draws,
-- | centered at 0: the line a coordination hangs from at its heaviest.
labelClearsHanging ∷ Style → Margins → Units → Maybe Boolean
labelClearsHanging style margins moved = do
  label ← labelAt margins (fromInt 0)
  line ← strokeRectangle
    { from: at (-10000) 0, to: at 10000 0, stroke: heaviestStroke style }
  pure (clearBeyond margins.hair line (map (lowered moved) label))

-- | Whether "(and)"'s box lies an em / 16 above a dotted stroke 75 wide
-- | whose center is at the depth given.
labelClearsLine ∷ Margins → Units → Maybe Boolean
labelClearsLine margins depth = do
  label ← labelAt margins (fromInt 0)
  stroke ← mkStroke (fromInt 75) Dotted
  line ← strokeRectangle
    { from: at (-10000) 0, to: at 10000 0, stroke }
  pure (clearBeyond margins.hair label (map (lowered depth) line))

-- | Whether "(and)", starting the offset given right of a slant 75 wide
-- | through the line at 0, lies an em / 16 beyond it, and beyond a
-- | parallel slant the width given to its right.
clears
  ∷ Margins
  → Units
  → Units
  → Maybe { left ∷ Boolean, right ∷ Boolean }
clears margins width offset = do
  label ← labelAt margins offset
  stroke ← mkStroke (fromInt 75) Solid
  slant ← strokeRectangle { from: at 0 0, to: at 1605 2140, stroke }
  pure
    { left: clearBeyond margins.hair slant label
    , right: clearBeyond margins.hair label (map (shifted width) slant)
    }

-- | "(and)"'s box, its start the offset given along the line, on the
-- | labels' baseline.
labelAt ∷ Margins → Units → Maybe Polygon
labelAt margins offset = map (map placed) quadrilateral
  where
  placed vertex = shifted offset (lowered (labelBaseline margins) vertex)
  quadrilateral = textQuadrilateral
    { start: at 0 0
    , direction: rightward
    , advance: BigInt.fromInt 4800
    , above: BigInt.fromInt 1280
    , below: BigInt.fromInt 320
    }

shifted ∷ Units → Vertex → Vertex
shifted x vertex = vertex { x = vertex.x + inCornerParts x }

lowered ∷ Units → Vertex → Vertex
lowered y vertex = vertex { y = vertex.y + inCornerParts y }

inCornerParts ∷ Units → BigInt
inCornerParts units = BigInt.fromInt 10 * toBigInt units
