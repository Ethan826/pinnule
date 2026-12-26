-- | Which strokes may cross a label's descender zone (T04b ruling 3),
-- | found from the drawing's geometry and the style's text gap alone,
-- | apart from layout's code:
-- |
-- | - the label's own line: a stroke parallel to the label, running its
-- |   whole advance, whose center line lies exactly the text gap below
-- |   the baseline, on its descender side. The gap includes the half
-- |   width of the carrier. An ambiguous match exempts no stroke.
-- | - each slant hanging from it: a stroke along a positive multiple of
-- |   (33, 56), not collinear with the own line, that starts on the own
-- |   line's center line, within its ends.
-- |   Reflected closing arms are ordinary strokes, including the slanted
-- |   part of a mitered corner.
-- |
-- | Apart from both it names the strokes that carry a hanging slant on
-- | along (33, 56) from where it stops: each stroke starting at the lower
-- | end of a hanging slant, or of such a stroke, and running down along
-- | (33, 56). They are no exemption: they are checked against the whole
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
module Test.OwnLine (Crossers, zoneCrossers, centerGap) where

import Prelude

import Control.Alternative (guard)
import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Label
  , Pattern(..)
  , Segment
  , directionX
  , directionY
  , strokePattern
  , strokeWidth
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.ForkReading (armsMeeting)

type Vector = { x ∷ BigInt, y ∷ BigInt }

-- | What the oracle knows of a label: the label, its advance and the
-- | style's text gap, in units.
type Placed = { label ∷ Label, advance ∷ BigInt, textGap ∷ BigInt }

-- | The position of the label's own line, if one stroke carries it, the
-- | positions of the slants hanging from it, and the positions of the
-- | strokes that carry those slants on below where they stop, as a
-- | coordination of modifiers draws each below its dashed line.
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

-- | The positions of the strokes that run on along (33, 56) from the lower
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
    guard
      ( not (seen position) && runsOnFrom ends segment
          && not (armsMeeting segments segment)
      ) $> position

-- | Whether the stroke runs down along (33, 56) from one of the points.
runsOnFrom ∷ Array Point → Segment → Boolean
runsOnFrom ends segment = Array.elem segment.from ends && slantDown
  where
  run = offsetFrom segment.from segment.to
  slantDown = run.x * fall == run.y * runPart && run.x > zero

-- | The positions of the segments hanging from the own line.
positionsHangingFrom ∷ Array Segment → Segment → Array Int
positionsHangingFrom segments own =
  Array.catMaybes (Array.mapWithIndex positionIfHanging segments)
  where
  positionIfHanging position segment =
    guard
      ( (hangsFrom own segment || isWholePhraseSlant segments own segment)
          && not (armsMeeting segments segment)
      )
      $> position

-- | The rising side of the whole-phrase figure joins the object's line
-- | and its adverb's slant at opposite ends (G4a). Like a hanging slant,
-- | each must clear the glyph descenders, measured separately from the
-- | empty descender zone of the level label's bounding box.
isWholePhraseSlant ∷ Array Segment → Segment → Segment → Boolean
isWholePhraseSlant segments own candidate = Array.any belongsToFigure segments
  where
  ownRun = offsetFrom own.from own.to
  belongsToFigure rising = joinsLine rising
    && Array.any (uprightTo rising) segments
    && Array.any (slantsFrom rising) segments
    && (candidate == rising || slantsFrom rising candidate)
  joinsLine rising = ownRun.y == zero && side.x > zero
    && side.x * BigInt.fromInt 21 == negate side.y * BigInt.fromInt 20
    && landing.y == zero
    && landing.x > zero
    && landing.x <= ownRun.x
    && strokePattern rising.stroke == Solid
    where
    side = offsetFrom rising.from rising.to
    landing = offsetFrom own.from rising.to
  uprightTo rising upright = upright.to == rising.from
    && uprightRun.x == zero
    && uprightRun.y > zero
    && top.x < zero
    && top.y < zero
    && strokePattern upright.stroke == Solid
    where
    uprightRun = offsetFrom upright.from upright.to
    top = offsetFrom own.from upright.from
  slantsFrom rising slant = slant.from == rising.from && slantRun.x > zero
    && slantRun.x * fall == slantRun.y * runPart
    where
    slantRun = offsetFrom slant.from slant.to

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
  gap = centerGap placed.textGap placed.label segment
  atGap = depth > zero && depth * depth == gap * gap * lengthSquared
  first = min (dot from direction) (dot to direction)
  last = max (dot from direction) (dot to direction)
  spans = first <= zero && last >= zero
    && last * last >= placed.advance * placed.advance * lengthSquared

-- | The center gap for a stroke of the observed width. The configured
-- | primary center gap includes ceil(3 × em / 64) (G2a and G2b).
centerGap ∷ BigInt → Label → Segment → BigInt
centerGap primaryGap label segment = primaryGap - primaryHalf + carrierHalf
  where
  primaryHalf = (BigInt.fromInt 3 * toBigInt label.fontSize + BigInt.fromInt 63)
    / BigInt.fromInt 64
  carrierHalf = (toBigInt (strokeWidth segment.stroke) + one)
    / BigInt.fromInt 2

-- | Whether the stroke runs down along (33, 56), across the own line rather
-- | than along it, from a point on the own line's center line, between
-- | its ends.
hangsFrom ∷ Segment → Segment → Boolean
hangsFrom own segment = slantDown && branches && onLine && within
  where
  run = offsetFrom segment.from segment.to
  ownRun = offsetFrom own.from own.to
  start = offsetFrom own.from segment.from
  slantDown = run.x * fall == run.y * runPart && run.x > zero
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

runPart ∷ BigInt
runPart = BigInt.fromInt 33

fall ∷ BigInt
fall = BigInt.fromInt 56
