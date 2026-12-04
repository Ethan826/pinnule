-- | Where a branch hanging from a line may attach so that its slants keep
-- | an em / 16 from the descender boxes of the words on that line
-- | (P2-T04d rulings 3 and 5).
-- |
-- | The margin is measured as `Features.Layout.Clearance` measures it:
-- | two shapes are clear when their projections onto the level, upright,
-- | along-(3, 4) or across-(3, 4) axis lie the margin apart, equality
-- | included. Moving a slant along the line by p moves each projection by
-- | p times the axis's x part, so along one axis the positions at which
-- | the two are not apart form an open interval of p, or every p, or
-- | none, and the positions at which they are apart along no axis form
-- | the intersection of those: one open interval, bounded since the level
-- | axis always moves. A box therefore forbids an open interval of
-- | positions, its ends rounded outward to whole units, and a branch takes
-- | the least whole position at or above its floor in none of them.
-- |
-- | The same holds for a move by whole steps of any fixed vector, as a
-- | phrase's first adverb is set off from the junction along (-4, 3)
-- | (`Features.Layout.AdverbOffset`).
-- |
-- | The search sorts the forbidden intervals by their lower ends and
-- | passes over them once, stepping past each that holds the position so
-- | far. It has no published source beyond interval arithmetic: an
-- | interval the pass leaves behind starts at or below the position and
-- | ends before it, and every later one starts no lower, so one that holds
-- | a later position is met after it.
module Features.Layout.Descenders
  ( Forbidden
  , Clearance
  , leastClear
  , clearShift
  , forbiddenShifts
  , forbiddenAlong
  , module Features.Layout.LineShapes
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl, maximum, minimum)
import Data.Maybe (Maybe(..))
import Domain.Extent (TenthPoint)
import Domain.Geometry (Units, fromBigInt, toBigInt)
import Domain.Primitive (Primitive)
import Features.Layout.LineShapes (boxPolygon, hangingSlants)
import Features.Layout.StrokePolygon (slantPolygon)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | The whole positions strictly between `after` and `before`.
type Forbidden = { after ∷ Units, before ∷ Units }

-- | What the slants hanging from a line must clear: the line's height,
-- | the margin, and the descender boxes of the words on it, in tenths.
type Clearance =
  { height ∷ Units, margin ∷ Units, boxes ∷ Array (Array TenthPoint) }

-- | An axis the margin is measured along, and its length.
type Axis = { x ∷ BigInt, y ∷ BigInt, length ∷ BigInt }

-- | The least and greatest projection of a polygon onto an axis.
type Span = { least ∷ BigInt, greatest ∷ BigInt }

-- | The whole positions strictly between two ends, either of which may be
-- | absent: unbounded on that side.
type Open = { after ∷ Maybe BigInt, before ∷ Maybe BigInt }

-- | A move, in whole units along x and y.
type Step = { x ∷ Int, y ∷ Int }

-- | Every position.
everywhere ∷ Open
everywhere = { after: Nothing, before: Nothing }

-- | One unit along the line.
level ∷ Step
level = { x: 1, y: 0 }

-- | Level, upright, along (3, 4) and across it, along (-4, 3).
axes ∷ Array Axis
axes =
  [ { x: one, y: zero, length: one }
  , { x: zero, y: one, length: one }
  , { x: BigInt.fromInt 3, y: BigInt.fromInt 4, length: BigInt.fromInt 5 }
  , { x: BigInt.fromInt (-4), y: BigInt.fromInt 3, length: BigInt.fromInt 5 }
  ]

tenthsPerUnit ∷ BigInt
tenthsPerUnit = BigInt.fromInt 10

-- | The least whole position at or above the floor in no forbidden
-- | interval.
leastClear ∷ Units → Array Forbidden → Units
leastClear floor forbidden =
  foldl stepPast floor (Array.sortWith _.after forbidden)
  where
  stepPast position interval
    | interval.after < position && position < interval.before =
        interval.before
    | otherwise = position

-- | The whole distances along the line by which moving the first polygon
-- | would bring it nearer the second than the margin, if any: the open
-- | interval in which no axis parts them, its ends rounded outward.
forbiddenShifts
  ∷ Units → Array TenthPoint → Array TenthPoint → Maybe Forbidden
forbiddenShifts = forbiddenAlong level

-- | The whole numbers of steps, each by the vector given in units, by
-- | which moving the first polygon would bring it nearer the second than
-- | the margin, if any: as `forbiddenShifts`, which steps along the line.
forbiddenAlong
  ∷ Step → Units → Array TenthPoint → Array TenthPoint → Maybe Forbidden
forbiddenAlong step margin moving fixed =
  foldl narrowed (Just everywhere) axes >>= bounded
  where
  narrowed so axis = do
    interval ← so
    near ← nearAlong step margin moving fixed axis
    intersect interval near
  bounded interval = ado
    after ← interval.after
    before ← interval.before
    in { after: fromBigInt after, before: fromBigInt before }

-- | The least whole distance at or above the floor by which the
-- | primitives can be moved along the line so that no slant among them
-- | hanging from the line at the height given comes within the margin of
-- | any of the boxes.
clearShift ∷ Clearance → Array Primitive → Units → Units
clearShift clearance primitives floor
  | Array.null clearance.boxes = floor
  | otherwise = leastClear floor (forbiddenBy clearance primitives)

-- | The intervals each hanging slant and box forbid. A function, so that
-- | a line with no descenders never looks for its slants.
forbiddenBy ∷ Clearance → Array Primitive → Array Forbidden
forbiddenBy clearance primitives = Array.catMaybes do
  slant ← map slantPolygon (hangingSlants clearance.height primitives)
  box ← clearance.boxes
  pure (forbiddenShifts clearance.margin slant box)

-- | Where moving the polygon along the line leaves it nearer the fixed
-- | one than the margin along the axis: every position, none, or the
-- | whole positions of an open interval, bounded on either side or both.
nearAlong
  ∷ Step → Units → Array TenthPoint → Array TenthPoint → Axis → Maybe Open
nearAlong step margin moving fixed axis = do
  first ← spanOf axis moving
  second ← spanOf axis fixed
  nearSpans (marginOn axis margin) (projectedStep step axis) first second

-- | How far one step moves a projection onto the axis, in tenths.
projectedStep ∷ Step → Axis → BigInt
projectedStep step axis = tenthsPerUnit
  * (axis.x * BigInt.fromInt step.x + axis.y * BigInt.fromInt step.y)

-- | The margin along the axis, in its projections' measure.
marginOn ∷ Axis → Units → BigInt
marginOn axis margin = toBigInt margin * tenthsPerUnit * axis.length

-- | With the moving span s and the fixed span f, p steps shift s by k p,
-- | k the projected step; the two are near while
-- | f.least - s.greatest - m < k p < f.greatest + m - s.least.
nearSpans ∷ BigInt → BigInt → Span → Span → Maybe Open
nearSpans margin step moving fixed = nearBetween step
  (fixed.least - moving.greatest - margin)
  (fixed.greatest + margin - moving.least)

-- | The whole p with low < k p < high, for the step k given.
nearBetween ∷ BigInt → BigInt → BigInt → Maybe Open
nearBetween step low high
  | step == zero = nearWherever low high
  | step > zero = Just (openOver low high step)
  | otherwise = Just (openNegated low high step)

-- | The whole p with low < k p < high, for a negative k: those with
-- | -high < -k p < -low.
openNegated ∷ BigInt → BigInt → BigInt → Open
openNegated low high step = openOver (negate high) (negate low) (negate step)

-- | Along an axis no move changes: near at every position when
-- | low < 0 < high, otherwise at none.
nearWherever ∷ BigInt → BigInt → Maybe Open
nearWherever low high
  | low < zero && high > zero = Just everywhere
  | otherwise = Nothing

-- | The whole p with low < k p < high, for a positive k: after
-- | floor(low / k) and before ceil(high / k).
openOver ∷ BigInt → BigInt → BigInt → Open
openOver low high step =
  { after: Just (low / step), before: Just (negate (negate high / step)) }

-- | Two open intervals' common part, `Nothing` when it holds no whole
-- | position.
intersect ∷ Open → Open → Maybe Open
intersect a b = if holdsSome both then Just both else Nothing
  where
  both = { after: larger a.after b.after, before: smaller a.before b.before }

-- | Whether a whole position lies strictly between the interval's ends.
holdsSome ∷ Open → Boolean
holdsSome interval = case interval.after, interval.before of
  Just after, Just before → before - after > one
  _, _ → true

larger ∷ Maybe BigInt → Maybe BigInt → Maybe BigInt
larger a b = case a, b of
  Just first, Just second → Just (max first second)
  Nothing, _ → b
  _, Nothing → a

smaller ∷ Maybe BigInt → Maybe BigInt → Maybe BigInt
smaller a b = case a, b of
  Just first, Just second → Just (min first second)
  Nothing, _ → b
  _, Nothing → a

spanOf ∷ Axis → Array TenthPoint → Maybe Span
spanOf axis polygon = ado
  least ← minimum projections
  greatest ← maximum projections
  in { least, greatest }
  where
  projections = map project polygon
  project vertex = axis.x * vertex.x + axis.y * vertex.y
