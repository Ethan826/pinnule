-- | The two ways a fork draws and stacks its arms.
module Features.Layout.ForkArm
  ( ArmLayout(..)
  , StackedFork
  , stackDetails
  , stackArms
  , armStroke
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Diagram (Role(..))
import Domain.Geometry (Units, times)
import Domain.Primitive (Pattern(..), Stroke, mkStroke, strokeWidth)
import Domain.Slope (Slope, dimensions, gentleForkArm, steepForkArm)
import Features.Layout.Style (Style, strokeFor, tallLetterOf)

data ArmLayout = CornerArms Slope | ClosingArms

-- | The arm slope and the offsets fitted on its lattice.
newtype StackedFork = StackedFork { slope ∷ Slope, offsets ∷ Array Units }

-- | G3b ruling 2: the limit is exactly 37/5 tall letters.
depthFifths ∷ Int
depthFifths = 5

tallLetterFifths ∷ Int
tallLetterFifths = 37

stackDetails ∷ StackedFork → { slope ∷ Slope, offsets ∷ Array Units }
stackDetails (StackedFork stack) = stack

-- | Try the gentle angle first. The steep fit has every gentle offset
-- | as a floor, and later rounds retain the steep choice (G3b rulings 2–3).
stackArms
  ∷ Style
  → ArmLayout
  → (Slope → Array Units → Array Units)
  → Maybe StackedFork
  → StackedFork
stackArms style layout fit previous = case layout of
  CornerArms slope → fitted slope floors
  ClosingArms → closing floors
  where
  floors = fromMaybe [] (map (_.offsets <<< stackDetails) previous)
  closing minimums =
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

-- | G3b ruling 7: a closing arm is solid and as wide as a secondary line.
armStroke ∷ Style → ArmLayout → Maybe Stroke
armStroke _ (CornerArms _) = Nothing
armStroke style ClosingArms = mkStroke width Solid
  where
  width = strokeWidth (strokeFor style Secondary)

tooDeep ∷ Style → Array Units → Boolean
tooDeep style offsets =
  times depthFifths depth > times tallLetterFifths (tallLetterOf style)
  where
  depth = fromMaybe mempty (Array.last offsets)
