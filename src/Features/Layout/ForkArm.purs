-- | The two ways a fork draws and stacks its arms.
module Features.Layout.ForkArm
  ( ArmLayout(..)
  , StackedFork
  , stackDetails
  , stackArms
  , armStroke
  , printArms
  , tuckedStart
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Diagram (Role(..))
import Domain.Geometry (Point(..), Units, divideRoundingUp, negateUnits, times)
import Domain.Primitive (Pattern(..), Stroke, mkStroke, strokeWidth)
import Domain.Slope (Slope, dimensions, gentleForkArm, steepForkArm)
import Features.Layout.Style (Style, strokeFor, tallLetterOf)

data ArmLayout = CornerArms Slope | ClauseArms Slope | PrintArms

-- | The arm slope and the offsets fitted on its lattice.
newtype StackedFork = StackedFork { slope ∷ Slope, offsets ∷ Array Units }

-- | G3b ruling 2: numerator of the 37/5 tall-letter depth limit.
tallLetterLimitNumerator ∷ Int
tallLetterLimitNumerator = 37

-- | G3b ruling 2: denominator of the 37/5 tall-letter depth limit.
tallLetterLimitDenominator ∷ Int
tallLetterLimitDenominator = 5

-- | Whether the arm has its own light stroke and a slope set by depth.
printArms ∷ ArmLayout → Boolean
printArms PrintArms = true
printArms _ = false

stackDetails ∷ StackedFork → { slope ∷ Slope, offsets ∷ Array Units }
stackDetails (StackedFork stack) = stack

-- | Try the gentle angle first. If the fork is too deep, fit it at the
-- | steep angle without raising any line. Later rounds retain that angle.
stackArms
  ∷ Style
  → ArmLayout
  → (Slope → Array Units → Array Units)
  → Maybe StackedFork
  → StackedFork
stackArms style layout fit previous = case layout of
  CornerArms slope → fitted slope floors
  ClauseArms slope → fitted slope floors
  PrintArms → byDepth floors
  where
  floors = fromMaybe [] (map (_.offsets <<< stackDetails) previous)
  byDepth minimums =
    if maybe false steep previous then
      fitted steepForkArm minimums
    else raisedIfDeep (fitted gentleForkArm minimums)
  steep stack =
    dimensions (stackDetails stack).slope == dimensions steepForkArm
  raisedIfDeep gentle =
    if tooDeep style offsets then fitted steepForkArm offsets
    else gentle
    where
    offsets = (stackDetails gentle).offsets
  fitted slope minimums = StackedFork { slope, offsets: fit slope minimums }

-- | The light arms of the printed frame have a solid secondary stroke.
-- | Cornered arms use the stroke of their conjunct lines.
armStroke ∷ Style → ArmLayout → Maybe Stroke
armStroke _ (CornerArms _) = Nothing
armStroke _ (ClauseArms _) = Nothing
armStroke style PrintArms = mkStroke width Solid
  where
  width = strokeWidth (strokeFor style Secondary)

-- | Move the square cap behind the heavy line's end face.
-- | The cap projects half the arm width times fall/length horizontally.
-- | Take the least whole number of runs covering that projection.
tuckedStart ∷ Slope → Stroke → Point → Point → Point
tuckedStart slope stroke (Point corner) (Point apex) = Point
  { x: corner.x <> back (if apex.x > corner.x then run else negate run)
  , y: corner.y <> back (if apex.y > corner.y then fall else negate fall)
  }
  where
  { run, fall, length } = dimensions slope
  steps = divideRoundingUp (times fall (strokeWidth stroke)) (2 * run * length)
  back part = negateUnits (times part steps)

tooDeep ∷ Style → Array Units → Boolean
tooDeep style offsets =
  times tallLetterLimitDenominator depth
    > times tallLetterLimitNumerator (tallLetterOf style)
  where
  depth = fromMaybe mempty (Array.last offsets)
