-- | A fork's frame. The dash meets the outer corners on the opening
-- | side, or on the closing side of a fork that only closes. A closing
-- | correlative keeps the extended span of HL p. 39. Kept opening
-- | frames stand their dash before the occupied edge.
module Features.Layout.ForkFrame
  ( module ForkLines
  , Frame
  , Written
  , edgesOf
  , stripOf
  , gapRooms
  , frameOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.FunctorWithIndex (mapWithIndex)
import Data.Maybe (Maybe(..), fromMaybe, isJust, isNothing, maybe)
import Domain.Diagram (Sides(..), closes, opens)
import Domain.Geometry (Point(..), Units, fromInt, negateUnits)
import Domain.Primitive (Direction, Stroke, strokeWidth)
import Domain.Slope (Slope)
import Features.Layout.ForkApex (apexBound, armRun)
import Features.Layout.ForkArm (StackedFork, stackDetails)
import Features.Layout.ForkLabels
  ( ArmClearance(..)
  , Box
  , Label
  , Link
  , PlacedLabel
  , Spacing
  , correlativeLabel
  , directedGapLabel
  , labelBox
  , linkBox
  , linkOf
  , roomFor
  , armDepth
  , armedRoomAt
  )
import Features.Layout.ForkLines (Edges, Line, Span, Strip) as ForkLines
import Features.Layout.ForkLines (Edges, Line, Span, Strip, linesOf)
import Features.Layout.ForkStack (apexDepth, lineHeights)

type Frame =
  { slope ∷ Slope
  , lightArm ∷ Maybe Stroke
  , lines ∷ Array Line
  , joiner ∷ { x ∷ Units, top ∷ Units, bottom ∷ Units }
  , opening ∷ Maybe Units
  , closing ∷ Maybe Units
  , labels ∷ Array PlacedLabel
  , link ∷ Maybe Link
  }

type Written =
  { joiners ∷ Array Label, correlative ∷ Maybe Label, direction ∷ Direction }

-- | The edges of the conjuncts' span and the x of the dashed line.
edgesOf
  ∷ Spacing
  → Sides
  → { printed ∷ Boolean, correlative ∷ Boolean }
  → NonEmptyArray Span
  → Edges
edgesOf spacing sides frame spans = { low, high, joiner }
  where
  low =
    if closes sides || frame.printed then mempty
    else NonEmptyArray.foldl1 min (map lowOf spans)
  high =
    if closes sides then end else NonEmptyArray.foldl1 max (map highOf spans)
  end = NonEmptyArray.foldl1 max (map _.end spans)
  lowOf span = min (fromInt 0) span.low
  highOf span = max span.end span.high
  apart = spacing.hair <> spacing.halfJoiner
  joiner
    | opens sides = openingEdgeOf frame.printed low apart
    | frame.correlative = high <> apart
    | otherwise = high

-- | The conjunct's line reserved to the fork's edges before stacking.
stripOf ∷ Sides → Edges → Span → Strip
stripOf sides edges span = case sides of
  Opening → { from: edges.joiner, to: span.end }
  Closing → { from: fromInt 0, to: edges.joiner }
  OpeningAndClosing → { from: edges.joiner, to: edges.high }

-- | The least depth of each gap, including its adjacent light arms.
gapRooms
  ∷ ∀ rest
  . Slope
  → Spacing
  → Maybe Stroke
  → { joiners ∷ Array Label, correlative ∷ Maybe Label | rest }
  → Array Units
gapRooms slope spacing lightArm { joiners, correlative } =
  mapWithIndex roomAt joiners
  where
  roomAt index label
    | isJust lightArm && isNothing correlative =
        armedRoomAt (clearanceAt index) slope arms label
    | otherwise = roomFor spacing (advanceAt index label)
  arms = withArmWidth spacing lightArm
  clearanceAt index
    | Array.length joiners == 1 = BetweenArms
    | index == 0 || index == Array.length joiners - 1 = BesideArm
    | otherwise = BetweenLines
  advanceAt index label
    | index == 0 = maybe label.size.advance (widerOf label) correlative
    | otherwise = label.size.advance
  widerOf label other = max label.size.advance other.size.advance

-- | The frame, from the conjuncts' offsets below the first.
frameOf
  ∷ StackedFork
  → Maybe Stroke
  → Spacing
  → Sides
  → Edges
  → NonEmptyArray Span
  → Written
  → Frame
frameOf stack lightArm spacing sides edges spans written =
  { slope
  , lightArm
  , lines: linesOf slope (isJust lightArm) sides edges spans heights apexes
  , joiner: { x: edges.joiner, top: negateUnits up, bottom: lastLine }
  , opening: apexes.opening
  , closing: apexes.closing
  , labels: labels.all
  , link: labels.link
  }
  where
  { slope, offsets } = stackDetails stack
  up = apexDepth slope offsets
  heights = lineHeights slope offsets
  lastLine = fromMaybe mempty (Array.last heights)
  labels = placedLabels slope arms (opens sides) slide edges.joiner heights
    written
  arms = withArmWidth spacing lightArm
  slide = isJust lightArm && isNothing written.correlative
    && Array.length written.joiners > 1
  apexes = apexesOf slope arms sides (isJust lightArm)
    (isJust written.correlative)
    edges
    up
    lastLine
    (boxesOf spacing labels)

-- | The arm clearance uses the width of the stroke actually drawn.
withArmWidth ∷ Spacing → Maybe Stroke → Spacing
withArmWidth spacing arm =
  spacing { lineWidth = maybe spacing.lineWidth strokeWidth arm }

-- | The boxes the apex keeps clear of: each label's, and the stroke of
-- | the correlative's line (P2-T04 review round 2, F2).
boxesOf
  ∷ Spacing → { all ∷ Array PlacedLabel, link ∷ Maybe Link } → Array Box
boxesOf spacing labels = map labelBox labels.all
  <> Array.fromFoldable (linkBox spacing <$> labels.link)

placedLabels
  ∷ Slope
  → Spacing
  → Boolean
  → Boolean
  → Units
  → Array Units
  → Written
  → { all ∷ Array PlacedLabel, link ∷ Maybe Link }
placedLabels slope spacing opening slide joiner heights written =
  { all: gaps <> Array.fromFoldable correlative
  , link: linkOf spacing <$> correlative <*> Array.head gaps
  }
  where
  gaps = Array.catMaybes (mapWithIndex gapAt written.joiners)
  gapAt index label = placedIn index label <$> Array.index heights index
    <*> Array.index heights (index + 1)
  placedIn index label above below = if slide then slid else centered
    where
    centered = directedGapLabel written.direction spacing opening joiner
      above
      below
      label
    slid = slidLabel slope spacing
      { index, last: Array.length written.joiners - 1, above, below }
      label
      centered
  correlative = do
    first ← Array.head gaps
    label ← written.correlative
    above ← Array.index heights 0
    below ← Array.index heights 1
    pure (correlativeLabel spacing opening first above below label)

slidLabel
  ∷ Slope
  → Spacing
  → { index ∷ Int, last ∷ Int, above ∷ Units, below ∷ Units }
  → Label
  → PlacedLabel
  → PlacedLabel
slidLabel slope spacing gap label centered =
  centered { start = Point (start { y = start.y <> y <> negateUnits top }) }
  where
  Point start = centered.start
  Point least = (labelBox centered).least
  top = least.y
  depth = armDepth slope spacing label
  y
    | gap.index == 0 = fromUpper
    | gap.index == gap.last = fromLower
    | otherwise = top
  fromUpper = max top (gap.above <> depth)
  fromLower = min top
    (gap.below <> negateUnits (label.size.advance <> depth))

-- | The apex on each side stands one run beyond its corner. The kept
-- | opening and correlative frames use the label boxes to set the apex.
apexesOf
  ∷ Slope
  → Spacing
  → Sides
  → Boolean
  → Boolean
  → Edges
  → Units
  → Units
  → Array Box
  → { opening ∷ Maybe Units, closing ∷ Maybe Units }
apexesOf slope spacing sides printed correlative edges up down boxes =
  case sides of
    Opening → { opening, closing: Nothing }
    Closing → { opening: Nothing, closing: closing }
    OpeningAndClosing → { opening, closing: beyondEdge }
  where
  labeled = apexBound slope spacing (opens sides) edges.joiner up down boxes
  run = armRun slope (max up down)
  opening = Just (if printed then beforeDash else labeled)
  beforeDash = edges.joiner <> negateUnits run
  beyondEdge = Just (edges.high <> run)
  closing = if correlative then Just labeled else beyondEdge

openingEdgeOf ∷ Boolean → Units → Units → Units
openingEdgeOf true _ _ = mempty
openingEdgeOf false low apart = low <> negateUnits apart
