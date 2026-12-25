-- | How far a piece stacked straight down in real coordinates, as a
-- | fork's conjunct is (`Features.Layout.ForkStack`), must go below the
-- | pieces stacked before it to clear their rays and they its (P3-T02a
-- | ruling 3; review 1, F1 and F2). Rays are compared, never folded into
-- | the stack's columns (`Domain.Reserve`, `raysMet`).
-- |
-- | A move straight down by d moves u by -3d/4 (`Domain.Shear`), so it
-- | can clear a ray, but not always by moving further: a shape right of
-- | a ray passes through its column on its way left. So the depths are
-- | tried in turn, from the least the stacking allows, in its steps,
-- | until one clears. The search ends: once the piece lies wholly left in
-- | u of everything above, by the gap and each ray's reach, nothing of
-- | it can meet a ray above, nor a shape above one of its own, and the
-- | depth that puts it there (`boundOf`) is the last tried. Pieces with
-- | no rays, as all of Phase 2's are, are not searched at all.
-- |
-- | The steps are positive by their type (`Step`, review 3, F7): a step
-- | of nothing would try one depth forever.
-- |
-- | The search is the design's rule, adapted to a vertical move, with no
-- | published source of its own.
module Domain.ReserveBelow
  ( Piece
  , Stacked
  , Spacing
  , Step
  , positiveStep
  , unitStep
  , stepUnits
  , nothingReserved
  , droppedClear
  , droppedClearGeneral
  , evenGapClear
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..))
import Domain.Extent (CornerPoint)
import Domain.Geometry (Offset(..), Units, fromInt)
import Domain.Reserve (raysMet)
import Domain.Shear
  ( Ray
  , ShelfInterval
  , fromShearedParts
  , fromUnits
  , moveRay
  , moveShelf
  , negateSheared
  , shearedCorner
  , toShearedParts
  , unitsAtLeast
  )
import Domain.Translation (translateCornerPoint)
import JS.BigInt (BigInt)

-- | What a stacked piece draws and reserves, where it stands unmoved.
type Piece =
  { shapes ∷ Array (Array CornerPoint)
  , rays ∷ Array Ray
  , shelf ∷ Array ShelfInterval
  }

-- | A piece stacked before, and how far down it went.
type Stacked = { piece ∷ Piece, depth ∷ Units }

-- | The gap a piece keeps from the rays of those stacked before, and the
-- | step between the depths tried.
type Spacing = { gap ∷ Units, step ∷ Step }

-- | How far apart the depths tried lie: a whole number of units, at
-- | least one. Two steps together are a step.
newtype Step = Step Units

derive instance Eq Step

instance Show Step where
  show (Step units) = "(Step " <> show units <> ")"

instance Semigroup Step where
  append (Step a) (Step b) = Step (a <> b)

-- | A step of one unit.
unitStep ∷ Step
unitStep = Step (fromInt 1)

-- | A piece that reserves nothing and draws nothing.
nothingReserved ∷ Piece
nothingReserved = { shapes: [], rays: [], shelf: [] }

-- | The length as a step, if it is at least one unit.
positiveStep ∷ Units → Maybe Step
positiveStep units
  | units >= fromInt 1 = Just (Step units)
  | otherwise = Nothing

stepUnits ∷ Step → Units
stepUnits (Step units) = units

-- | The least depth from the one given, in the steps given, at which the
-- | piece, moved down by it, meets no ray of those stacked before, nor
-- | they one of its, by the gap; the depth given when none has a ray, the
-- | fast path, without a search.
droppedClear ∷ Spacing → Array Stacked → Piece → Units → Units
droppedClear spacing stacked piece from
  | reservesNothing stacked piece = from
  | otherwise = droppedClearGeneral spacing stacked piece from

-- | `droppedClear` by its general path, the search, whatever the pieces
-- | hold: with no ray anywhere it gives the depth given, as the fast path
-- | does (the tests pin it).
droppedClearGeneral ∷ Spacing → Array Stacked → Piece → Units → Units
droppedClearGeneral = searched

-- | The first gap where three pieces clear at depths 0, g and 2g.
-- | Each pair has one or two gaps of separation. Once g reaches the
-- | greatest of the three pair bounds, each lower piece is wholly left
-- | of the upper in the shear, so all three pairs clear.
evenGapClear ∷ Spacing → Piece → Piece → Piece → Units → Units
evenGapClear spacing first middle last least =
  if reservesNothing [ atZero first, atZero middle ] last then least
  else firstClear least
  where
  bound = max (boundBetween first middle)
    (max (boundBetween first last) (boundBetween middle last))
  boundBetween above below = boundOf spacing.gap [ atZero above ] below
  atZero piece = { piece, depth: mempty }
  firstClear depth
    | depth >= bound || clears depth = depth
    | otherwise = firstClear (stepOn spacing depth)
  clears depth = not (raysMet spacing.gap placed)
    where
    placed = [ first, lowered depth middle, lowered (depth <> depth) last ]

-- | Whether neither the piece nor any stacked before it has a ray.
reservesNothing ∷ Array Stacked → Piece → Boolean
reservesNothing stacked piece = Array.null piece.rays
  && Array.all (Array.null <<< _.piece.rays) stacked

-- | The search from the depth given, no further than the bound.
searched ∷ Spacing → Array Stacked → Piece → Units → Units
searched spacing stacked piece from = clearFrom spacing (map placedOf stacked)
  piece
  (max from (boundOf spacing.gap stacked piece))
  from

-- | The first depth from `depth` on, in steps, at which the piece clears
-- | the pieces placed, or the bound, at which it does; a loop, each step
-- | a call in tail position.
clearFrom ∷ Spacing → Array Piece → Piece → Units → Units → Units
clearFrom spacing placed piece bound depth
  | depth >= bound || clearAt spacing.gap placed piece depth = depth
  | otherwise = clearFrom spacing placed piece bound (stepOn spacing depth)

-- | The next depth tried.
stepOn ∷ Spacing → Units → Units
stepOn spacing depth = depth <> stepUnits spacing.step

-- | Whether the piece, moved down by the depth, meets no ray of the
-- | pieces placed, nor they one of its.
clearAt ∷ Units → Array Piece → Piece → Units → Boolean
clearAt gap placed piece depth =
  not (raysMet gap (Array.snoc placed (lowered depth piece)))

-- | A depth at which the piece lies wholly left in u of every piece
-- | placed, by the gap. Every allowed connector's run / fall exceeds
-- | one half, so a unit downward moves u at least half a unit left.
boundOf ∷ Units → Array Stacked → Piece → Units
boundOf gap stacked piece = case greatestU piece, leastU placed of
  Just greatest, Just least → leftOfAll gap greatest least
  _, _ → fromInt 0
  where
  placed = map placedOf stacked

-- | Twice the needed change in u, rounded up to whole units.
leftOfAll ∷ Units → BigInt → BigInt → Units
leftOfAll gap greatest least = unitsAtLeast (fromShearedParts (needed + needed))
  where
  needed = greatest + toShearedParts (fromUnits gap) - least

-- | The greatest u the piece reaches, shapes and rays' reach included.
greatestU ∷ Piece → Maybe BigInt
greatestU piece = maximum
  ( map (_.x <<< shearedCorner) (Array.concat piece.shapes)
      <> map rayRight piece.rays
  )
  where
  rayRight ray = toShearedParts (ray.start.u <> ray.reach)

-- | The least u any of the pieces reaches.
leastU ∷ Array Piece → Maybe BigInt
leastU pieces = minimum
  ( map (_.x <<< shearedCorner) (Array.concatMap Array.concat shapes)
      <> map rayLeft (Array.concatMap _.rays pieces)
  )
  where
  shapes = map _.shapes pieces
  rayLeft ray = toShearedParts (ray.start.u <> negateSheared ray.reach)

-- | A piece stacked before, where it went.
placedOf ∷ Stacked → Piece
placedOf stacked = lowered stacked.depth stacked.piece

-- | The piece moved straight down.
lowered ∷ Units → Piece → Piece
lowered depth piece =
  { shapes: map (translateCornerPoint offset) <$> piece.shapes
  , rays: map (moveRay offset) piece.rays
  , shelf: map (moveShelf offset) piece.shelf
  }
  where
  offset = Offset { x: fromInt 0, y: depth }
