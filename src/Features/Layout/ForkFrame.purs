-- | A fork's frame (P2-T04 ruling 4, G2e1 rulings 4, 7 to 9). Closing
-- | conjuncts have a common solved span. The joiner and outer corners
-- | stand at its end, and the closing apex lies halfway down the stack.
-- | A correlative closing fork keeps the extended frame of HL p. 39.
-- | An opening side keeps its joiner before its edge and its arms
-- | pushed clear of the label boxes. Lines are reserved as strips
-- | before stacking.
module Features.Layout.ForkFrame
  ( Span
  , Edges
  , Strip
  , Line
  , Frame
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
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Domain.Diagram (Sides(..), closes, opens)
import Domain.Geometry (Units, fromInt, negateUnits)
import Features.Layout.ForkLabels
  ( Box
  , Label
  , Link
  , PlacedLabel
  , Spacing
  , apexBound
  , armRun
  , correlativeLabel
  , gapLabel
  , labelBox
  , linkBox
  , linkOf
  , roomFor
  , closingRoom
  )
import Features.Layout.ForkStack (apexDepth, lineHeights)

-- | A conjunct across: where its own line ends, the least and greatest x
-- | it occupies, and the stretches of its line it leaves undrawn.
type Span =
  { end ∷ Units, low ∷ Units, high ∷ Units, gaps ∷ Array Strip }

-- | The conjuncts' common edges and the joiner's x.
type Edges = { low ∷ Units, high ∷ Units, joiner ∷ Units }

-- | A stretch of a line, from one x to a greater.
type Strip = { from ∷ Units, to ∷ Units }

-- | A conjunct's line: its height, its ends, the stretches between them
-- | left undrawn, and whether it is outer, the first or the last, and so
-- | has arms.
type Line =
  { y ∷ Units
  , from ∷ Units
  , to ∷ Units
  , gaps ∷ Array Strip
  , outer ∷ Boolean
  }

-- | Everything a fork places besides its conjuncts.
type Frame =
  { lines ∷ Array Line
  , joiner ∷ { x ∷ Units, top ∷ Units, bottom ∷ Units }
  , opening ∷ Maybe Units
  , closing ∷ Maybe Units
  , labels ∷ Array PlacedLabel
  , link ∷ Maybe Link
  }

-- | The common edges. A closing joiner meets the span's end, apart
-- | from a correlative's extended frame (G2e1 rulings 4 and 8).
edgesOf ∷ Spacing → Sides → Boolean → NonEmptyArray Span → Edges
edgesOf spacing sides correlative spans = { low, high, joiner }
  where
  low =
    if closes sides then fromInt 0
    else NonEmptyArray.foldl1 min (map lowOf spans)
  high =
    if closes sides then end else NonEmptyArray.foldl1 max (map highOf spans)
  end = NonEmptyArray.foldl1 max (map _.end spans)
  lowOf span = min (fromInt 0) span.low
  highOf span = max span.end span.high
  apart = spacing.hair <> spacing.halfJoiner
  beforeLow = low <> negateUnits apart
  joiner
    | opens sides = beforeLow
    | correlative = high <> apart
    | otherwise = high

-- | The conjunct's line reserved to the fork's edges before stacking.
stripOf ∷ Sides → Edges → Span → Strip
stripOf sides edges span = case sides of
  Opening → { from: edges.joiner, to: span.end }
  Closing → { from: fromInt 0, to: edges.joiner }
  OpeningAndClosing → { from: edges.joiner, to: edges.high }

-- | The least depth of each gap, including the two closing arm floors
-- | or the opening and correlative frames' label rooms (G2e1 ruling 6).
gapRooms ∷ Spacing → Sides → Array Label → Maybe Label → Array Units
gapRooms spacing sides joiners correlative = mapWithIndex roomAt joiners
  where
  roomAt index label
    | sides == Closing && not (isJust correlative) && outerGap index =
        closingRoom spacing label
    | otherwise = roomFor spacing (advanceAt index label)
  outerGap index = index == 0 || index == Array.length joiners - 1
  advanceAt index label
    | index == 0 = maybe label.size.advance (widerOf label) correlative
    | otherwise = label.size.advance
  widerOf label other = max label.size.advance other.size.advance

-- | The frame, from the conjuncts' offsets below the first.
frameOf
  ∷ Spacing
  → Sides
  → Edges
  → NonEmptyArray Span
  → Array Units
  → { joiners ∷ Array Label, correlative ∷ Maybe Label }
  → Frame
frameOf spacing sides edges spans offsets written =
  { lines: linesOf sides edges spans heights apexes
  , joiner: { x: edges.joiner, top: firstLine, bottom: lastLine }
  , opening: apexes.opening
  , closing: apexes.closing
  , labels: labels.all
  , link: labels.link
  }
  where
  depth = fromMaybe (fromInt 0) (Array.last offsets)
  up = apexDepth offsets
  heights = lineHeights offsets
  firstLine = negateUnits up
  lastLine = depth <> negateUnits up
  labels = placedLabels spacing (opens sides) edges.joiner heights written
  apexes = apexesOf spacing sides (isJust written.correlative) edges up
    (depth <> negateUnits up)
    (boxesOf spacing labels)

-- | The boxes the apex keeps clear of: each label's, and the stroke of
-- | the correlative's line (P2-T04 review round 2, F2).
boxesOf
  ∷ Spacing → { all ∷ Array PlacedLabel, link ∷ Maybe Link } → Array Box
boxesOf spacing labels = map labelBox labels.all
  <> Array.fromFoldable (linkBox spacing <$> labels.link)

-- | The gaps' labels, the correlative and its line.
placedLabels
  ∷ Spacing
  → Boolean
  → Units
  → Array Units
  → { joiners ∷ Array Label, correlative ∷ Maybe Label }
  → { all ∷ Array PlacedLabel, link ∷ Maybe Link }
placedLabels spacing opening joiner heights written =
  { all: gaps <> Array.fromFoldable correlative
  , link: linkOf spacing <$> correlative <*> Array.head gaps
  }
  where
  gaps = Array.catMaybes (mapWithIndex gapAt written.joiners)
  gapAt index label = placedIn index label <$> Array.index heights index
    <*> Array.index heights (index + 1)
  placedIn _ label above below =
    gapLabel spacing opening joiner above below label
  correlative = do
    first ← Array.head gaps
    label ← written.correlative
    above ← Array.index heights 0
    below ← Array.index heights 1
    pure (correlativeLabel spacing opening first above below label)

-- | Opening and correlative apexes clear their label boxes. An ordinary
-- | closing apex stands one arm's run after the common span.
apexesOf
  ∷ Spacing
  → Sides
  → Boolean
  → Edges
  → Units
  → Units
  → Array Box
  → { opening ∷ Maybe Units, closing ∷ Maybe Units }
apexesOf spacing sides correlative edges up down boxes = case sides of
  Opening → { opening: Just labeled, closing: Nothing }
  Closing → { opening: Nothing, closing: closing }
  OpeningAndClosing → { opening: Just labeled, closing: beyondEdge }
  where
  labeled = apexBound spacing (opens sides) edges.joiner up down boxes
  beyondEdge = Just (edges.high <> armRun (max up down))
  closing = if correlative then Just labeled else beyondEdge

-- | Each conjunct's line: an outer one from its arm, an inner one from
-- | the joiner or the far edge, as the sides give.
linesOf
  ∷ Sides
  → Edges
  → NonEmptyArray Span
  → Array Units
  → { opening ∷ Maybe Units, closing ∷ Maybe Units }
  → Array Line
linesOf sides edges spans heights apexes =
  Array.zipWith lineAt (NonEmptyArray.toArray (mapWithIndex indexed spans))
    heights
  where
  lastIndex = NonEmptyArray.length spans - 1
  indexed index span = { index, span }
  lineAt { index, span } y = lineOf sides edges apexes
    { y, outer: index == 0 || index == lastIndex, span }

-- | One line's ends.
lineOf
  ∷ Sides
  → Edges
  → { opening ∷ Maybe Units, closing ∷ Maybe Units }
  → { y ∷ Units, outer ∷ Boolean, span ∷ Span }
  → Line
lineOf sides edges apexes line =
  { y: line.y, from, to, gaps: line.span.gaps, outer: line.outer }
  where
  run = armRun (if line.y < fromInt 0 then negateUnits line.y else line.y)
  innerFrom = if opens sides then edges.joiner else fromInt 0
  innerTo = innerEnd sides edges line.span
  outerFrom = maybe innerFrom (_ <> run) apexes.opening
  outerTo = maybe innerTo (_ <> negateUnits run) apexes.closing
  from = if line.outer then outerFrom else innerFrom
  to = if line.outer && extendedClosing then outerTo else innerTo
  extendedClosing = sides == Closing && edges.joiner > edges.high

-- | Where an inner line ends: its own end on an opening fork, the joiner
-- | on a closing one, the far edge on one with both sides.
innerEnd ∷ Sides → Edges → Span → Units
innerEnd sides edges span = case sides of
  Opening → span.end
  Closing → edges.joiner
  OpeningAndClosing → edges.high
