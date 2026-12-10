-- | The clearance oracle on drawings built by hand (T04b ruling 3): a
-- | label's own line, the parallel line exactly the text gap below its
-- | baseline, and the slants hanging from it, may cross only the label's
-- | descender zone; every other stroke, a stroke running along the own
-- | line included, clears the whole box, and so does every stroke at the
-- | gap when more than one is. The fixed
-- | metric at 1600: a code point advances 960, ascent 1280, descent 320,
-- | so the label "ab" advances 1920. Each case names the text gap the
-- | drawing was laid out with.
module Test.DrawingChecksSpec (drawingChecksSpec) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe)
import Data.Traversable (sequence)
import Domain.Geometry (Point, fromInt)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), mkStroke)
import Test.DrawingChecks (clearanceFaults)
import Test.Generators (at)
import Test.LayoutFixtures (box, level, slanted)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | A stroke as the test writes it: its ends and its width.
type Stroke = { from ∷ Point, to ∷ Point, width ∷ Int }

drawingChecksSpec ∷ Spec Unit
drawingChecksSpec = do
  zoneSpec
  cornerSpec

-- | A corner's mitered join (owner ruling R6) is checked as drawn: a
-- | stroke 20,000 wide turning level at the origin from a slant along
-- | (3, 4) fills the quadrilateral from the origin to the slant's outer
-- | end corner (-8000, 6000), the tip (-5000, 10000) and the
-- | horizontal's lower-left corner (0, 10000). The box of "a" from
-- | (-3000, 7720) to (-2040, 9320) lies in it, past the slant's end and
-- | left of the horizontal.
cornerSpec ∷ Spec Unit
cornerSpec = describe "Test.DrawingChecks, a corner" do
  it "reports a label in the corner's miter that both strokes miss" do
    map (clearanceFaults referenceMetrics (fromInt 175)) wideCorner
      `shouldEqual` pure
        [ "join at " <> show (at 0 0) <> " crosses label \"a\"" ]
  where
  wideCorner = cornerWith <$> mkStroke (fromInt 20000) Solid
  cornerWith wide = drawingWith
    [ CornerPrimitive
        { from: at (-30000) (-40000)
        , corner: at 0 0
        , to: at 30000 0
        , stroke: wide
        }
    , level "a" (-3000) 9000
    ]

zoneSpec ∷ Spec Unit
zoneSpec = describe "Test.DrawingChecks, the descender zone" do
  it "lets the own line cross the descender zone" do
    -- Baseline 175 above the line's center: the body ends at y = -175,
    -- the stroke reaches -75, the zone runs from -175 to 145.
    faults 175 [ ownLine ] (level "ab" 0 (-175)) `shouldEqual` pure []
  it "reports the own line through the body" do
    -- A text gap of 50: the stroke reaches 25 into the body.
    faults 50 [ ownLine ] (level "ab" 0 (-50))
      `shouldEqual` pure [ crossing ownLine ]
  it "lets a slant hanging from the own line cross the zone" do
    -- The light slant's upper corner lies 3/10 × 75 = 22.5 above the
    -- line's center, below the body; it runs down through the zone.
    faults 175 [ ownLine, hanging 75 ] (level "ab" 0 (-175))
      `shouldEqual` pure []
  it "reports a slant hanging from the own line that reaches the body" do
    -- A thin own line (width 2) with a text gap of 20; the heavy slant's
    -- upper corner (560, -45) lies 25 into the body.
    faults 20 [ thinLine, hanging 150 ] (level "ab" 0 (-20))
      `shouldEqual` pure [ crossing (hanging 150) ]
  it "reports a divider through the descender zone" do
    -- From y = -100, below the body, down through the zone.
    faults 175 [ ownLine, divider ] (level "ab" 0 (-175))
      `shouldEqual` pure [ crossing divider ]
  it "reports a slant through the zone that does not hang from the line" do
    -- It starts at y = -100, off the line's center.
    faults 175 [ ownLine, loose ] (level "ab" 0 (-175))
      `shouldEqual` pure [ crossing loose ]
  it "reports a second level line through the zone" do
    -- The line at y = 120 reaches 82.5, inside the zone, which ends at
    -- 145; the own line lies the gap of 175 below the baseline, at 0.
    faults 175 [ ownLine, lower ] (level "ab" 0 (-175))
      `shouldEqual` pure [ crossing lower ]
    faults 175 [ lower, ownLine ] (level "ab" 0 (-175))
      `shouldEqual` pure [ crossing lower ]
  it "reports a nearer line through the zone, not at the text gap" do
    -- The fixture's gap of 400: the baseline at y = -400, the zone from
    -- -400 to -80, the own line at 0 reaching only -75. A light line at
    -- y = -200 spans the label, 200 below the baseline, and crosses the
    -- zone from -237.5 to -162.5; being nearer does not make it the own
    -- line.
    faults 400 [ ownLine, nearer ] (level "ab" 0 (-400))
      `shouldEqual` pure [ crossing nearer ]
    faults 400 [ nearer, ownLine ] (level "ab" 0 (-400))
      `shouldEqual` pure [ crossing nearer ]
  it "lets a slanted label's own slant cross its zone, not its body" do
    -- The slant runs from the origin along (3, 4) for 5000. A start of
    -- 100 × (3, 4) + b × (4, -3) lies 5b off it: b = 35 puts the
    -- baseline 175 off the center, clear of the stroke's 37.5; b = 5
    -- puts it 25 off, inside the stroke.
    faults 175 [ ownSlant ] (slanted "ab" 440 295) `shouldEqual` pure []
    faults 25 [ ownSlant ] (slanted "ab" 320 385)
      `shouldEqual` pure [ crossing ownSlant ]
  it "rounds a slanted label's gap up to whole fifths" do
    -- A text gap of 171 stands a slanted word 5 × ceil(171 / 5) = 175
    -- off its slant, so the slant is its own line; a gap of 175 rounds
    -- to itself, and 176 to 180, which no stroke here lies at.
    faults 171 [ ownSlant ] (slanted "ab" 440 295) `shouldEqual` pure []
    faults 176 [ ownSlant ] (slanted "ab" 440 295)
      `shouldEqual` pure [ crossing ownSlant ]
  it "reports a stroke running along the own slant through the zone" do
    -- The label of the case above, its baseline 175 off the slant. The
    -- heavy stroke starts at 120 × (3, 4), on the slant's center line,
    -- and runs along it to 500 × (3, 4): it reaches 75 to either side,
    -- inside the zone, which runs from 175 off to 175 - 320 = -145. It
    -- runs along the own line rather than hanging from it, so it must
    -- clear the whole box.
    faults 175 [ ownSlant, alongSlant ] (slanted "ab" 440 295)
      `shouldEqual` pure [ crossing alongSlant ]
  it "reports a second copy of the own line" do
    -- Two identical strokes at the text gap: neither is taken for the
    -- own line, so each is checked against the whole box and crosses
    -- the zone.
    faults 175 [ ownLine, ownLine ] (level "ab" 0 (-175))
      `shouldEqual` pure [ crossing ownLine, crossing ownLine ]
  it "reports a heavier stroke on the own line's center line" do
    -- The fixture's gap of 400: the box ends at y = -80. The own line
    -- reaches -75, clear of it; a 200-unit stroke on the same center
    -- line reaches -100, inside the zone. Both lie at the gap and span
    -- the label, so neither is taken for the own line, and each is
    -- checked against the whole box, in either order.
    faults 400 [ ownLine, heavier ] (level "ab" 0 (-400))
      `shouldEqual` pure [ crossing heavier ]
    faults 400 [ heavier, ownLine ] (level "ab" 0 (-400))
      `shouldEqual` pure [ crossing heavier ]
  where
  ownLine = stroke (-1000) 0 5000 0 150
  thinLine = stroke (-1000) 0 5000 0 2
  lower = stroke (-1000) 120 5000 120 75
  nearer = stroke (-1000) (-200) 5000 (-200) 75
  hanging width = stroke 500 0 800 400 width
  divider = stroke 1000 (-100) 1000 1400 150
  loose = stroke 1000 (-100) 1300 300 75
  ownSlant = stroke 0 0 3000 4000 75
  alongSlant = stroke 360 480 1500 2000 150
  heavier = stroke (-900) 0 4900 0 200

stroke ∷ Int → Int → Int → Int → Int → Stroke
stroke fromX fromY toX toY width =
  { from: at fromX fromY, to: at toX toY, width }

-- | The clearance faults of the strokes and the label, laid out with the
-- | text gap, or nothing when a width is refused.
faults ∷ Int → Array Stroke → Primitive → Maybe (Array String)
faults textGap strokes label =
  clearanceFaults referenceMetrics (fromInt textGap) <$> drawing
  where
  drawing = drawingOf <$> sequence (map primitiveOf strokes)
  drawingOf segments = drawingWith (Array.snoc segments label)

primitiveOf ∷ Stroke → Maybe Primitive
primitiveOf { from, to, width } = segmentWith <$> mkStroke (fromInt width) Solid
  where
  segmentWith solid = SegmentPrimitive { from, to, stroke: solid }

drawingWith ∷ Array Primitive → Drawing
drawingWith primitives =
  { bounds: box (-10000) (-10000) 10000 10000, primitives }

-- | The fault the oracle reports for a stroke through the label "ab".
crossing ∷ Stroke → String
crossing { from, to } =
  "stroke " <> show from <> " " <> show to <> " crosses label \"ab\""
