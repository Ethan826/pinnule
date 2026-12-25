-- | Mixed labels share an even gap. Ink depth can move an outer label
-- | toward the middle line to clear its arm.
module Test.Features.LayoutClosingLabels (closingLabelsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Diagram (Diagram(..), Divider(..), Part(..), Role(..), Sides(..))
import Domain.Primitive (Drawing)
import Features.Layout.Style (Style, StyleErrors, mkStyle)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.ForkReading (joinersOf, labelNamed, xOf, yOf)
import Test.LayoutDiagrams (isLevel, isSlanted, segmentsOf, slotOf)
import Test.LayoutFixtures (drawnDiagram, fixtureSettings, laidOut)
import Test.Features.LayoutClosingAngle (closingAngleSpec)
import Test.Metrics (descendingMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingLabelsSpec ∷ Spec Unit
closingLabelsSpec = describe "G2e1 mixed closing labels" do
  it "uses even gaps and slides the long label to the exact clearance"
    $ deferred \_ →
        map labelFacts (draw unit) `shouldEqual` Right (Just expected)
  closingAngleSpec
  it "centers three correlative spans and draws exactly the frame extensions"
    $ deferred \_ → do
        map correlativeSpans
          (drawnDiagram fixtureSettings (diagram Closing (Just "Both")))
          `shouldEqual` Right (Just true)
  it "draws all three ordinary spans flush, with no frame extensions"
    $ deferred \_ → do
        map ordinarySpans
          (drawnDiagram fixtureSettings (diagram Closing Nothing))
          `shouldEqual` Right (Just true)
  it "centers both-sided spans between the opening side and closing corners"
    $ deferred \_ → do
        map bothSpans
          (drawnDiagram fixtureSettings (diagram OpeningAndClosing Nothing))
          `shouldEqual` Right (Just true)
  where
  -- The long label needs 6811 at the gentle slope, so two gaps
  -- exceed 7.4 × 1120. With the steep arms its far edge of 1558
  -- needs ceil((112 × 1558 + 65 × 275) / 66) = 2915 below the
  -- corner. Its room is 4800 + 2915 + 175, rounded up to 7896
  -- on the 56-unit lattice. The short label clears at the center.
  expected =
    { firstGap: big 7896
    , lastGap: big 7896
    , firstInset: big 138
    , lastInset: big 438
    , firstDepth: big 2988
    , lastDepth: big 2915
    , firstClear: true
    , lastClear: true
    }

draw ∷ Unit → Either String Drawing
draw _ = do
  style ← lmap show
    (mkStyle metrics fixtureSettings ∷ Either (Variant (StyleErrors ())) Style)
  laidOut style (diagram Closing Nothing)
  where
  metrics = descendingMetrics [ Tuple ")" { left: 0, right: 960, depth: 300 } ]

diagram ∷ Sides → Maybe String → Diagram
diagram sides correlative = ClauseDiagram
  { role: Primary
  , first: Forked fork
  , rest:
      [ { divider: SubjectPredicate Primary, slot: Plain (slotOf "run" []) } ]
  }
  where
  fork =
    { role: Primary
    , joinerRole: Connector
    , sides
    , first: conjunct "elephants"
    , rest: NonEmptyArray.cons' { joiner: "or", conjunct: conjunct "cats" }
        [ { joiner: "(and)", conjunct: conjunct "giraffes" } ]
    , correlative
    , shared: []
    }
  conjunct text = { first: slotOf text [], rest: [] }

type Facts =
  { firstGap ∷ BigInt
  , lastGap ∷ BigInt
  , firstInset ∷ BigInt
  , lastInset ∷ BigInt
  , firstDepth ∷ BigInt
  , lastDepth ∷ BigInt
  , firstClear ∷ Boolean
  , lastClear ∷ Boolean
  }

labelFacts ∷ Drawing → Maybe Facts
labelFacts drawing = do
  joiner ← Array.head (joinersOf drawing)
  first ← labelNamed "or" drawing
  last ← labelNamed "(and)" drawing
  middle ← labelNamed "cats" drawing
  let middleY = yOf middle.start + big 400
  let top = yOf joiner.from
  let bottom = yOf joiner.to
  let x = xOf joiner.from
  pure
    { firstGap: middleY - top
    , lastGap: bottom - middleY
    , firstInset: xOf first.start - x
    , lastInset: xOf last.start - x
    , firstDepth: yOf first.start - top
    , lastDepth: bottom - yOf last.start - big 4800
    , firstClear: clear (yOf first.start - top) (xOf first.start + big 1120 - x)
    , lastClear: clear (bottom - yOf last.start - big 4800)
        (xOf last.start + big 1120 - x)
    }
  where
  -- Twice the perpendicular distance scaled by 65 is 66d − 112x.
  -- Twice the margin is two hairs plus the 75-unit arm stroke.
  clear depth far = big 66 * depth - big 112 * far >= big 17875

big ∷ Int → BigInt
big = BigInt.fromInt

-- | The common span is 8640 (elephants) plus two insets of 560.
-- | The correlative's inner line reaches the joiner another 138 beyond
-- | the span. The rooms are 4190 and 5150, so the frame takes steep
-- | arms. The 9340-unit depth rounds to 9408 on the even lattice, for
-- | gaps of 4190 and 5218. The outer lines end 33/56 of their height
-- | from the apex.
correlativeSpans ∷ Drawing → Maybe Boolean
correlativeSpans drawing = do
  joiner ← Array.head (joinersOf drawing)
  lines ← spans drawing
  apex ← Array.find (closingArm joiner) (segmentsOf drawing)
  let end = xOf joiner.from - big 138
  let start = end - big 9760
  pure
    ( Array.all (centered start end) lines
        && Array.all
          (extension apex.to start end)
          lines
        && correlativeGaps lines
    )
  where
  correlativeGaps lines = map _.height lines == map big [ -4704, -514, 4704 ]
  closingArm joiner segment = isSlanted segment
    && yOf segment.from == yOf joiner.from
    && xOf segment.to > xOf segment.from
  extension apex start end line = line.left == start &&
    if line.word == "cats" then line.right == joiner
    else endsAtArm apex line
    where
    joiner = end + big 138
  endsAtArm apex line = line.right == xOf apex - steepRun (yOf apex) line
  steepRun apex line = big 33 * max distance (negate distance) / big 56
    where
    distance = line.height - apex

-- | In a both-sided fork, the common start is 138 after its opening
-- | joiner. The closing arms and every line end at S + 9760. The
-- | outer lines start at the opening apex plus their arm's run,
-- | three quarters of the vertical distance from the apex.
bothSpans ∷ Drawing → Maybe Boolean
bothSpans drawing = do
  joiner ← Array.head (joinersOf drawing)
  lines ← spans drawing
  apex ← Array.find (openingArm joiner) (segmentsOf drawing)
  let start = xOf joiner.from + big 138
  let end = start + big 9760
  pure
    ( Array.all (centered start end) lines && Array.all
        (extension apex.from start end)
        lines
    )
  where
  openingArm joiner segment = isSlanted segment
    && yOf segment.to == yOf joiner.from
    && xOf segment.to > xOf segment.from
  extension apex start end line = line.right == end &&
    if line.word == "cats" then line.left == joiner
    else startsAtArm apex line
    where
    joiner = start - big 138
  startsAtArm apex line = line.left == xOf apex + armRun (yOf apex) line

type Span =
  { word ∷ String
  , left ∷ BigInt
  , right ∷ BigInt
  , wordStart ∷ BigInt
  , advance ∷ BigInt
  , height ∷ BigInt
  }

armRun ∷ BigInt → Span → BigInt
armRun apex line = big 3 * max distance (negate distance) / big 4
  where
  distance = line.height - apex

ordinarySpans ∷ Drawing → Maybe Boolean
ordinarySpans drawing = do
  joiner ← Array.head (joinersOf drawing)
  lines ← spans drawing
  let end = xOf joiner.from
  let start = end - big 9760
  pure
    (Array.all (centered start end) lines && Array.all (flush start end) lines)
  where
  flush start end line = line.left == start && line.right == end

spans ∷ Drawing → Maybe (Array Span)
spans drawing = traverse spanFor
  [ Tuple "elephants" 8640, Tuple "cats" 3840, Tuple "giraffes" 7680 ]
  where
  spanFor (Tuple word advance) = do
    label ← labelNamed word drawing
    line ← Array.find (under label.start) (segmentsOf drawing)
    pure
      { word
      , left: xOf line.from
      , right: xOf line.to
      , wordStart: xOf label.start
      , advance: big advance
      , height: yOf line.from
      }
  under start segment = isLevel segment
    && yOf segment.from == yOf start + big 400
    && xOf segment.from <= xOf start
    && xOf segment.to >= xOf start

centered ∷ BigInt → BigInt → Span → Boolean
centered start end line = max error (negate error) <= one
  where
  error = big 2 * line.wordStart + line.advance - start - end
