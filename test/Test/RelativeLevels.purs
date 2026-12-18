-- | Facts of a relative clause's level as drawn, from the primitives
-- | alone (P3-T02b's table). The least drop is `Test.RelativeDrops`'s
-- | check, and each clause is found as `Test.RelativeRuns` finds it.
-- |
-- | - DS04 (owner ruling R3): the subject divider's foot, at its stroke's
-- |   left edge, stands in u at least the reach and the slot gap after
-- |   the anchor's, and less than a unit more: the line's fit
-- |   (`Domain.Reserve`) put it there.
-- | - DS05: the anchor lies on a conjunct's line, not the sentence's, and
-- |   the lower conjunct's word stands below the clause's divider's foot.
-- | - DS07: the inner connector is drawn inside the outer clause's run.
-- | - The shelf: the right anchor's u lies at least the reach and an
-- |   em / 16 after the left clause's greatest u.
module Test.RelativeLevels
  ( dividerClearance
  , hungAtConjunct
  , innerDrawnFirst
  , shelfClearance
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Diagram (Role(..))
import Domain.Geometry (Point, divideRoundingUp, toBigInt)
import Domain.Primitive (Drawing, Primitive(..), Segment, strokeWidth)
import Domain.Shear (connectorReach, toShearedParts)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Style
  ( Style
  , halfStroke
  , hundredths
  , markLength
  , settingsOf
  , sixteenthOfEm
  , tallLetterOf
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes (segmentsOf)
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeDrawn (anchorLine, labelNamed, x, y)
import Test.RelativeDrops (polygonsOf)
import Test.RelativeRuns (Relatives, runsOf)

-- | The divider right of the anchor stands, at its foot's left edge, in
-- | u the reach and the slot gap after it, and less than a unit more.
dividerClearance ∷ TextMetrics → Style → Drawing → Array String
dividerClearance _ style drawing = withOne clearOf drawing
  where
  clearOf connector = maybe [ "no divider after the anchor" ]
    (clearance connector.from)
    (dividerAfter connector.from)
  shearedUnit = BigInt.fromInt 15411760
  reach = toShearedParts (connectorReach (connectorWidth style))
  gap = shearedUnit * toBigInt (settingsOf style).slotGap
  clearance anchor divider
    | footU divider < uOf anchor + reach + gap = [ "the divider meets the ray" ]
    | footU divider - shearedUnit >= uOf anchor + reach + gap =
        [ "the divider stands a unit or more further than it needs" ]
    | otherwise = []
  footU divider = uOf (lower divider)
    - BigInt.fromInt 7705880 * toBigInt (strokeWidth divider.stroke)
  dividerAfter anchor = Array.head
    (Array.sortWith (x <<< _.from) (Array.filter (rightOf anchor) segments))
  segments = Array.concatMap segmentsOf drawing.primitives
  rightOf anchor segment = x segment.from == x segment.to
    && x segment.from > x anchor
    && spans (y anchor) segment
  spans height segment = min (y segment.from) (y segment.to) < height
    && height < max (y segment.from) (y segment.to)
  lower segment
    | y segment.from > y segment.to = segment.from
    | otherwise = segment.to

-- | The anchor on a conjunct's line, and "woman" below the clause.
hungAtConjunct ∷ TextMetrics → Style → Drawing → Array String
hungAtConjunct _ style drawing = withOne faultsOf drawing
  where
  faultsOf connector = onConjunct connector <> below connector
  onConjunct connector = case anchorLine drawing connector of
    Just line | y line.from /= BigInt.fromInt 0 → []
    _ → [ "the anchor is not on a conjunct's line" ]
  below connector = case labelNamed "woman" drawing of
    Just woman
      | y woman.start > y connector.to + dividerDrop → []
    _ → [ "the lower conjunct does not stand below the clause" ]
  dividerDrop = toBigInt (halfStroke style Secondary <> height)
  height = divideRoundingUp
    (markLength (tallLetterOf style) (settingsOf style).subjectDividerDrop)
    hundredths

-- | The inner connector drawn inside the outer clause's run.
innerDrawnFirst ∷ TextMetrics → Style → Drawing → Array String
innerDrawnFirst _ _ drawing = withTwo pairFaults drawing
  where
  pairFaults first second
    | first == second = [ "one connector drawn twice" ]
    | otherwise = nestedPair first second
  nestedPair first second = nested (outerOf first second)
    (innerOf first second)
  outerOf first second
    | y first.from < y second.from = first
    | otherwise = second
  innerOf first second
    | y first.from < y second.from = second
    | otherwise = first
  nested outer inner
    | y inner.from /= y outer.to = [ "the inner anchor is off the clause" ]
    | inside outer inner = []
    | otherwise = [ "the inner clause is drawn outside the outer's run" ]
  inside outer inner = fromMaybe false do
    start ← Array.findIndex (lineAt (y outer.to)) drawing.primitives
    end ← indexOf outer
    at ← indexOf inner
    pure (start < at && at < end)
  indexOf segment = Array.findIndex (_ == SegmentPrimitive segment)
    drawing.primitives

-- | The right anchor's u at least the reach and an em / 16 after the
-- | left clause's greatest u.
shelfClearance
  ∷ TextMetrics → Style → Relatives → Drawing → Array String
shelfClearance metrics style relatives drawing = either pure
  (pairFaults <<< Array.sortWith (uOf <<< _.connector.from))
  (runsOf drawing relatives.clauses)
  where
  pairFaults runs = case runs of
    [ left, right ] → leftOfRight left right
    _ → notTwo runs
  leftOfRight left right = maybe [ "the left clause draws nothing" ]
    (clearOf right.connector.from)
    (greatestU left)
  notTwo runs = [ show (Array.length runs) <> " clauses, not 2" ]
  shearedUnit = BigInt.fromInt 15411760
  needed = toShearedParts (connectorReach (connectorWidth style))
    + shearedUnit * toBigInt (sixteenthOfEm (settingsOf style))
  greatestU run = maximum
    (map uOfVertex (Array.concat (polygonsOf metrics (primitivesOf run))))
  primitivesOf run = Array.slice run.start run.end drawing.primitives
  uOfVertex vertex = BigInt.fromInt 4 * vertex.x - BigInt.fromInt 3 * vertex.y
  clearOf anchor greatest
    | uOf anchor >= greatest + needed = []
    | otherwise = [ "the right anchor's column meets the left clause" ]

-- | A point's u: 275210 × 56 parts of x minus 275210 × 33 parts of y.
uOf ∷ Point → BigInt
uOf point = BigInt.fromInt 15411760 * x point - BigInt.fromInt 9081930 * y point

-- | The rule on the drawing's one connector, or how many it has.
withOne ∷ (Segment → Array String) → Drawing → Array String
withOne rule drawing = case connectorsOf drawing of
  [ connector ] → rule connector
  found → countFault 1 found

-- | The rule on the drawing's two connectors, or how many it has.
withTwo ∷ (Segment → Segment → Array String) → Drawing → Array String
withTwo rule drawing = case connectorsOf drawing of
  [ first, second ] → rule first second
  found → countFault 2 found

countFault ∷ Int → Array Segment → Array String
countFault wanted found =
  [ show (Array.length found) <> " connectors, not " <> show wanted ]

-- | Whether the primitive is a level segment at the height.
lineAt ∷ BigInt → Primitive → Boolean
lineAt height primitive = case primitive of
  SegmentPrimitive segment → levelAt height segment
  _ → false

levelAt ∷ BigInt → Segment → Boolean
levelAt height segment = y segment.from == height && y segment.to == height
