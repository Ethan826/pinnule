-- | Read each nested opening fork independently, then corrupt only the
-- | inner frame to verify that the drawing oracles still reach it.
module Test.Features.LayoutOpeningNests (openingNestsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.Ord (abs)
import Data.String (Pattern(..), contains)
import Data.Traversable (traverse)
import Domain.Diagram
  ( Diagram(..)
  , Divider(..)
  , Fork
  , Part(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Geometry (Point(..), Units, fromInt)
import Domain.Primitive
  ( Drawing
  , Primitive(..)
  , Segment
  , directionY
  , strokeWidth
  )
import Effect.Aff (Aff)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.ForkReading (cornersOf, joinersOf, labelNamed, xOf, yOf)
import Test.LayoutDiagrams (isLevel, segmentsOf, slotOf)
import Test.LayoutFixtures (drawnDiagram, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.OpeningForkReading (openingArms)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

openingNestsSpec ∷ Spec Unit
openingNestsSpec = describe "kept and printed opening forks in either nesting"
  do
    for_ [ false, true ] nestSpec

nestSpec ∷ Boolean → Spec Unit
nestSpec keepInner = describe name do
  it "reads each set of arms at its own slope, with its two lines and label"
    $ deferred \_ →
        withNest keepInner \drawing →
          map (readFork drawing) [ names.inner, names.outer ] `shouldEqual`
            [ Just (expected keepInner), Just (expected (not keepInner)) ]
  it "reports a displaced inner arm and an inner label crossing its dash"
    $ deferred \_ → withNest keepInner \drawing → do
        faults drawing `shouldEqual` []
        case firstJoiner drawing of
          Nothing → fail "Missing the inner joiner"
          Just dash → do
            Array.null (faults (tiltInnerArm dash drawing)) `shouldEqual` false
            let moved = putOnDash dash drawing
            Array.any (contains (Pattern ("label " <> show names.inner.label)))
              (faults moved) `shouldEqual` true
  where
  name = if keepInner then "kept inside printed" else "printed inside kept"
  expected kept =
    { arms: 2
    , lines: 2
    , direction: if kept then 1 else -1
    , widths: Array.replicate 2 (fromInt (if kept then 150 else 75))
    , angles: true
    }

type Words = { first ∷ String, last ∷ String, label ∷ String }

names ∷ { inner ∷ Words, outer ∷ Words }
names =
  { inner: { first: "wolves", last: "foxes", label: "or" }
  , outer: { first: "sees", last: "hears", label: "and" }
  }

type Facts =
  { arms ∷ Int
  , lines ∷ Int
  , direction ∷ Int
  , widths ∷ Array Units
  , angles ∷ Boolean
  }

readFork ∷ Drawing → Words → Maybe Facts
readFork drawing words = do
  label ← labelNamed words.label drawing
  lines ← traverse (lineUnder drawing) [ words.first, words.last ]
  dash ← Array.find (joinerFor lines) (joinersOf drawing)
  let arms = armsFor dash drawing
  pure
    { arms: Array.length arms
    , lines: Array.length lines
    , direction: directionY label.direction
    , widths: map (strokeWidth <<< _.stroke) arms
    , angles: Array.all (angleFor dash) arms
    }
  where
  joinerFor lines dash =
    map (yOf <<< _.from) lines == map yOf [ dash.from, dash.to ]

-- The fixed metric's tall letter is 1120. Each light arm takes the
-- ratio for the depth of its own fork, measured from the dashed stroke.
angleFor ∷ Segment → Segment → Boolean
angleFor dash arm = horizontal * big fall == vertical * big run
  where
  horizontal = xOf arm.to - xOf arm.from
  vertical = abs (yOf arm.to - yOf arm.from)
  depth = yOf dash.to - yOf dash.from
  { run, fall } = expectedSlope (strokeWidth arm.stroke) depth
  big = BigInt.fromInt

expectedSlope ∷ Units → BigInt.BigInt → { run ∷ Int, fall ∷ Int }
expectedSlope width depth
  | width == fromInt 150 = { run: 3, fall: 4 }
  | BigInt.fromInt 5 * depth <= BigInt.fromInt (37 * 1120) =
      { run: 20, fall: 21 }
  | otherwise = { run: 33, fall: 56 }

lineUnder ∷ Drawing → String → Maybe Segment
lineUnder drawing word = do
  label ← labelNamed word drawing
  Array.find (under label.start) (segmentsOf drawing)
  where
  under point line = isLevel line
    && yOf line.from == yOf point + BigInt.fromInt 400
    && xOf line.from < xOf point
    && xOf point < xOf line.to

armsFor ∷ Segment → Drawing → Array Segment
armsFor dash drawing = Array.filter atDash (openingArms drawing)
  <> Array.mapMaybe keptArm (cornersOf drawing)
  where
  atDash arm = arm.to == dash.from || arm.to == dash.to
  keptArm turn
    | isKept turn = Just (asArm turn)
    | otherwise = Nothing
  asArm turn = { from: turn.from, to: turn.corner, stroke: turn.stroke }
  isKept turn = atHeight && run > zero && yOf turn.corner == yOf turn.to
    && BigInt.fromInt 4 * run == BigInt.fromInt 3 * fall
    where
    atHeight = yOf turn.corner == yOf dash.from || yOf turn.corner == yOf
      dash.to
    run = xOf turn.corner - xOf turn.from
    fall = abs (yOf turn.corner - yOf turn.from)

firstJoiner ∷ Drawing → Maybe Segment
firstJoiner = Array.head <<< joinersOf

tiltInnerArm ∷ Segment → Drawing → Drawing
tiltInnerArm dash drawing = drawing { primitives = map tilt drawing.primitives }
  where
  selected = Array.find ((_ == yOf dash.from) <<< yOf <<< _.to)
    (armsFor dash drawing)
  tilt primitive = case primitive of
    SegmentPrimitive arm
      | (map _.from selected == Just arm.from)
          && yOf arm.to < yOf arm.from → tiltSegment arm
    CornerPrimitive arm
      | map _.from selected == Just arm.from
          && yOf arm.corner == yOf dash.from → tiltCorner arm
    _ → primitive
  tiltSegment arm = SegmentPrimitive (arm { from = down arm.from })
  tiltCorner arm = CornerPrimitive (arm { from = down arm.from })
  down (Point point) = Point (point { y = point.y <> fromInt 1 })

putOnDash ∷ Segment → Drawing → Drawing
putOnDash dash drawing = drawing { primitives = map move drawing.primitives }
  where
  Point start = dash.from
  move primitive = case primitive of
    LabelPrimitive label | label.text == names.inner.label → moveLabel label
    _ → primitive
  moveLabel label = LabelPrimitive (label { start = onDash label.start })
  onDash (Point point) = Point (point { x = start.x })

faults ∷ Drawing → Array String
faults drawing = boundsFaults referenceMetrics drawing
  <> clearanceFaults referenceMetrics fixtureSettings.textGap drawing

withNest ∷ Boolean → (Drawing → Aff Unit) → Aff Unit
withNest keepInner use = either fail use (drawnDiagram fixtureSettings diagram)
  where
  diagram = ClauseDiagram { role: Primary, first: Forked nested, rest: [] }
  inner = forkOf keepInner names.inner
  outer = forkOf (not keepInner) names.outer
  nested = outer
    { first = outer.first
        { rest = [ { divider: DirectObject Primary, slot: Forked inner } ] }
    }

forkOf ∷ Boolean → Words → Fork
forkOf kept words =
  { role: Primary
  , joinerRole: Connector
  , sides: Opening
  , first: conjunct words.first
  , rest: NonEmptyArray.singleton
      { joiner: words.label, conjunct: conjunct words.last }
  , correlative: if kept then Just "both" else Nothing
  , shared: []
  }
  where
  conjunct word = { first: slotOf word [], rest: [] }
