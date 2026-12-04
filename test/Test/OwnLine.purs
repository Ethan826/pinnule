-- | Which strokes may cross a label's descender zone (T04b ruling 3),
-- | found from the drawing's geometry and the style's text gap alone,
-- | apart from layout's code:
-- |
-- | - the label's own line: a stroke parallel to the label, running its
-- |   whole advance, whose center line lies exactly the text gap below
-- |   the baseline, on its descender side. Off a slant the gap is
-- |   rounded up to whole fifths, 5 × ceil(gap / 5), so that the label's
-- |   start is a whole point (T04b ruling 2). Nearness alone does not
-- |   make a line the own line, and when more than one stroke fits (a
-- |   copy of the line, or a stroke of another width on its center
-- |   line), none is taken for it;
-- | - each slant hanging from it: a stroke along a positive multiple of
-- |   (3, 4), not collinear with the own line, that starts on the own
-- |   line's center line, within its ends.
-- |
-- | Apart from both it names the strokes that carry a hanging slant on
-- | along (3, 4) from where it stops: each stroke starting at the lower
-- | end of a hanging slant, or of such a stroke, and running down along
-- | (3, 4). They are no exemption: they are checked against the whole
-- | box, and as parts of the slant against the descenders too (P2-T04d
-- | ruling 3, every segment of a slant).
-- |
-- | These may cross the zone below the baseline and never the body above
-- | it; the caller checks them against the body, and each hanging slant
-- | also against the descenders of a level label (P2-T04d ruling 6), so
-- | the two are given apart. Strokes are named
-- | by their position in the drawing, not compared by value. Every other
-- | stroke (a divider, a second parallel line, every stroke at the gap
-- | when several are, a stroke running along the own line, a slant
-- | starting elsewhere) is checked against the whole box. All arithmetic
-- | is exact, on `BigInt`.
module Test.OwnLine (Crossers, zoneCrossers) where

import Prelude

import Control.Alternative (guard)
import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Label
  , Segment
  , directionX
  , directionY
  , rightward
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type Vector = { x ∷ BigInt, y ∷ BigInt }

-- | What the oracle knows of a label: the label, its advance and the
-- | style's text gap, in units.
type Placed = { label ∷ Label, advance ∷ BigInt, textGap ∷ BigInt }

-- | The position of the label's own line, if one stroke carries it, the
-- | positions of the slants hanging from it, and the positions of the
-- | strokes that carry those slants on below where they stop, as a
-- | coordination of modifiers draws each below its dotted line.
type Crossers =
  { carrier ∷ Maybe Int, hanging ∷ Array Int, continuing ∷ Array Int }

-- | The positions, among the segments, of the strokes that may cross the
-- | placed label's zone, apart: its own line, the one stroke that carries
-- | it, and the slants hanging from it, which may cross the zone only
-- | where no glyph descends (P2-T04d ruling 6). None when no stroke
-- | carries it, or when more than one does, since then the own line is
-- | ambiguous.
zoneCrossers ∷ Placed → Array Segment → Crossers
zoneCrossers placed segments = maybe noCrossers withHanging soleCarrier
  where
  carriers = Array.catMaybes (Array.mapWithIndex carrierAt segments)
  carrierAt position segment = guard (carries placed segment) $> position
  soleCarrier = case carriers of
    [ ownAt ] → Just ownAt
    _ → Nothing
  withHanging ownAt = slantsOf ownAt (hangingFrom ownAt)
  slantsOf ownAt hanging =
    { carrier: Just ownAt
    , hanging
    , continuing: continuingFrom segments hanging [] hanging
    }
  hangingFrom ownAt = maybe [] (positionsHangingFrom segments)
    (Array.index segments ownAt)

-- | No stroke carries the label, so none hangs from its line.
noCrossers ∷ Crossers
noCrossers = { carrier: Nothing, hanging: [], continuing: [] }

-- | The positions of the strokes that run on along (3, 4) from the lower
-- | end of a stroke in the frontier, then on from those, given the
-- | hanging slants, those found so far and the frontier last found. Each
-- | round goes deeper, so the search ends; a loop in tail position.
continuingFrom ∷ Array Segment → Array Int → Array Int → Array Int → Array Int
continuingFrom segments hanging found frontier =
  if Array.null next then found
  else continuingFrom segments hanging grown next
  where
  grown = found <> next
  ends = map _.to (Array.mapMaybe (Array.index segments) frontier)
  seen position = Array.elem position hanging || Array.elem position found
  next = Array.catMaybes (Array.mapWithIndex runsOn segments)
  runsOn position segment =
    guard (not (seen position) && runsOnFrom ends segment) $> position

-- | Whether the stroke runs down along (3, 4) from one of the points.
runsOnFrom ∷ Array Point → Segment → Boolean
runsOnFrom ends segment = Array.elem segment.from ends && slantDown
  where
  run = offsetFrom segment.from segment.to
  slantDown = run.x * four == run.y * three && run.x > zero

-- | The positions of the segments hanging from the own line.
positionsHangingFrom ∷ Array Segment → Segment → Array Int
positionsHangingFrom segments own =
  Array.catMaybes (Array.mapWithIndex positionIfHanging segments)
  where
  positionIfHanging position segment =
    guard (hangsFrom own segment) $> position

-- | Whether the stroke is parallel to the label, its center line exactly
-- | the gap below the baseline, and it runs from before the label's
-- | start to past its end. A dot product with the label's direction d is
-- | a distance times d's length, so the center line's depth g satisfies
-- | depth² = g² × (d · d), and the label's end lies at advance × |d|;
-- | both are compared exactly through their squares.
carries ∷ Placed → Segment → Boolean
carries placed segment = parallel && atGap && spans
  where
  direction = along placed.label
  lengthSquared = dot direction direction
  from = offsetFrom placed.label.start segment.from
  to = offsetFrom placed.label.start segment.to
  run = offsetFrom segment.from segment.to
  parallel = cross run direction == zero && run /= origin
  depth = dot from (across placed.label)
  gap = gapFor placed
  atGap = depth > zero && depth * depth == gap * gap * lengthSquared
  first = min (dot from direction) (dot to direction)
  last = max (dot from direction) (dot to direction)
  spans = first <= zero && last >= zero
    && last * last >= placed.advance * placed.advance * lengthSquared

-- | The gap a label stands off its own line: the text gap on a level
-- | line, rounded up to whole fifths off a slant: 5 × ceil(gap / 5),
-- | that is 5 × floor((gap + 4) / 5) for the positive gap `mkStyle`
-- | ensures.
gapFor ∷ Placed → BigInt
gapFor placed
  | placed.label.direction == rightward = placed.textGap
  | otherwise = toWholeFifths placed.textGap

toWholeFifths ∷ BigInt → BigInt
toWholeFifths length = five * ((length + four) / five)

-- | Whether the stroke runs down along (3, 4), across the own line rather
-- | than along it, from a point on the own line's center line, between
-- | its ends.
hangsFrom ∷ Segment → Segment → Boolean
hangsFrom own segment = slantDown && branches && onLine && within
  where
  run = offsetFrom segment.from segment.to
  ownRun = offsetFrom own.from own.to
  start = offsetFrom own.from segment.from
  slantDown = run.x * four == run.y * three && run.x > zero
  branches = cross run ownRun /= zero
  onLine = cross start ownRun == zero
  within = dot start ownRun >= zero && dot start ownRun <= dot ownRun ownRun

-- | The label's direction as a vector.
along ∷ Label → Vector
along label =
  { x: BigInt.fromInt (directionX label.direction)
  , y: BigInt.fromInt (directionY label.direction)
  }

-- | The direction turned toward the descender side, as the text box's
-- | corners take it: (-y, x).
across ∷ Label → Vector
across label = { x: negate (along label).y, y: (along label).x }

offsetFrom ∷ Point → Point → Vector
offsetFrom (Point from) (Point to) =
  { x: toBigInt to.x - toBigInt from.x, y: toBigInt to.y - toBigInt from.y }

dot ∷ Vector → Vector → BigInt
dot a b = a.x * b.x + a.y * b.y

cross ∷ Vector → Vector → BigInt
cross a b = a.x * b.y - a.y * b.x

origin ∷ Vector
origin = { x: zero, y: zero }

three ∷ BigInt
three = BigInt.fromInt 3

four ∷ BigInt
four = BigInt.fromInt 4

five ∷ BigInt
five = BigInt.fromInt 5
