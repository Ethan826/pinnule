-- | The clearance oracle on a relative possessive's leg (P3-T02c, owner
-- | ruling R7): a level dashed leg from a clause connector's end onto a
-- | slanted label's own line may enter that label's descender band
-- | wherever no glyph has ink there,
-- | and must still keep an em / 16 from a glyph's descender box and clear
-- | every other label's box. Each case builds its drawing by hand, in the
-- | fixed metric at 1600 (an advance of 960 a character, a descent of
-- | 320) with a text gap of 175, so the band reaches 145 past the slant.
-- |
-- | The slant runs from (0, 0) to (3000, 4000); "ab" reads along it from
-- | (140, -105), the gap off it. The connector ends at (-2500, 1200),
-- | where the leg starts. The leg ends on the slant at (900, 1200), 1500
-- | along the label and 175 across, and runs left at y = 1200: t units
-- | left of its end it lies 1500 - 3t/5 along and 175 + 4t/5 across, so
-- | it leaves the band 1406 along, within b, from 960 to 1920.
module Test.DrawingChecksLeg (drawingChecksLegSpec) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe)
import Data.Traversable (sequence)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Point, fromInt)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), mkStroke)
import Test.DrawingChecks (clearanceFaults)
import Test.Generators (at)
import Test.LayoutFixtures (box, level, slanted)
import Test.Metrics (Ink, descendingMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type Stroke =
  { from ∷ Point, to ∷ Point, width ∷ Int, pattern ∷ Pattern }

drawingChecksLegSpec ∷ Spec Unit
drawingChecksLegSpec =
  describe "Test.DrawingChecks, a \"whose\" leg in its word's band (R7)" do
    it "lets the leg enter the band where no glyph has ink" do
      -- a's ink, from 0 to 300 along, lies far up the label from the
      -- leg's way through the band, 1400 to 1495 along.
      faultsWith [ inkOf "a" 0 300 ] [] `shouldEqual` pure []
    it "reports the leg through a descender at the contact" do
      -- b's ink runs from 960 + 400 to 960 + 700 along, 300 down: the
      -- leg crosses it on its way out of the band.
      faultsWith [ inkOf "b" 400 700 ] []
        `shouldEqual` pure [ near "b" ]
    it "reports the leg through another label's descender zone" do
      -- "c" stands level at (-1500, 1100), its box from x = -1500 to -540
      -- and y = -180 to 1420, clear of "ab"'s box, which reaches no
      -- further left than -116. The leg, 1288 ± 37.5, runs through c's
      -- zone below its baseline and clear of its body: only a label's
      -- own leg may enter its zone.
      faultsWith [ inkOf "a" 0 300 ] [ level "c" (-1500) 1188 ]
        `shouldEqual` pure [ legName <> " crosses label \"c\"" ]
    it "reports a solid level stroke there, which is no leg" do
      -- Only a dashed leg onto the label's own line may enter the band.
      faultsOf [ inkOf "a" 0 300 ]
        [ slant, connector, leg { pattern = Solid } ]
        []
        `shouldEqual` pure [ crossesOwn ]
    it "reports a detached dashed stroke there, joined to no connector" do
      -- Only a stroke that leaves a clause connector's end is a leg
      -- (correction 4, F3).
      faultsOf [ inkOf "a" 0 300 ] [ slant, leg ] []
        `shouldEqual` pure [ crossesOwn ]
    it "reports a dashed stroke there that leaves a solid stroke's end" do
      faultsOf [ inkOf "a" 0 300 ]
        [ slant, connector { pattern = Solid }, leg ]
        []
        `shouldEqual` pure [ crossesOwn ]
    it "reports a dashed stroke there that leaves a connector's start" do
      -- The connector turned end for end: its end is no longer the joint.
      faultsOf [ inkOf "a" 0 300 ]
        [ slant, connector { from = connector.to, to = connector.from }, leg ]
        []
        `shouldEqual` pure [ crossesOwn ]
  where
  crossesOwn = legName <> " crosses label \"ab\""
  inkOf character left right =
    Tuple character { left, right, depth: 300 } ∷ Tuple String Ink

-- | The faults of the slant, the leg, "ab" and the other labels given,
-- | with the inks given.
faultsWith ∷ Array (Tuple String Ink) → Array Primitive → Maybe (Array String)
faultsWith inks others = faultsOf inks [ slant, connector, leg ] others

faultsOf
  ∷ Array (Tuple String Ink)
  → Array Stroke
  → Array Primitive
  → Maybe (Array String)
faultsOf inks strokes others =
  clearanceFaults (descendingMetrics inks) (fromInt 167) <$> drawingOf
    strokes
    (Array.cons (slanted "ab" 112 (-66)) others)

slant ∷ Stroke
slant = { from: at 0 0, to: at 3300 5600, width: 75, pattern: Solid }

leg ∷ Stroke
leg =
  { from: at (-2500) 1288
  , to: at 759 1288
  , width: 75
  , pattern: (Dashed { on: fromInt 650, off: fromInt 303 })
  }

-- | The clause connector the leg leaves: dashed, along (33, 56), ending at
-- | the leg's left end, left of every label.
connector ∷ Stroke
connector =
  { from: at (-4150) (-1512)
  , to: at (-2500) 1288
  , width: 75
  , pattern: (Dashed { on: fromInt 650, off: fromInt 303 })
  }

legName ∷ String
legName = "stroke " <> show leg.from <> " " <> show leg.to

-- | The fault for the leg within the margin of a glyph's descender.
near ∷ String → String
near character = legName <> " comes within 100 of the descender of "
  <> show character
  <> " in label \"ab\""

drawingOf ∷ Array Stroke → Array Primitive → Maybe Drawing
drawingOf strokes labels = drawingWith <$> sequence (map primitiveOf strokes)
  where
  drawingWith segments =
    { bounds: box (-20000) (-20000) 20000 20000
    , primitives: segments <> labels
    }

primitiveOf ∷ Stroke → Maybe Primitive
primitiveOf { from, to, width, pattern } =
  segmentWith <$> mkStroke (fromInt width) pattern
  where
  segmentWith stroke = SegmentPrimitive { from, to, stroke }
