-- | Where a preposition stands on its slant (G4e). At its least length
-- | the slant leaves the word 1.7 tall letters from the line and 1.3
-- | from the object's line (G2b ruling 6). What the slant has beyond
-- | that length is shared equally between the two, as the print's
-- | medians are, 2.06 and 1.70 (n = 637). A preposition with an adverb
-- | of its own keeps its place, since its legs are settled from it.
module Features.Layout.PrepositionWord
  ( prepositionWord
  , clearStep
  ) where

import Prelude

import Data.Array as Array
import Domain.Diagram (PhraseBranch)
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , maxCorner
  , negateUnits
  )
import Domain.Primitive (strokeWidth)
import Domain.Slope (modifierDimensions)
import Features.Layout.Slant
  ( SlantAnchor
  , SlantWord(..)
  , prepositionEnd
  , slantWordDown
  , wordBoxAt
  , wordOffset
  )
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  , textGapFor
  )
import Features.Layout.TextBox (TextSize)

-- | The phrase's preposition with its junction the steps given down.
prepositionWord
  ∷ Style → SlantAnchor → PhraseBranch → TextSize → Units → Fragment
prepositionWord style anchor phrase size steps =
  slantWordDown style anchor down phrase.preposition size
  where
  down
    | Array.null phrase.dependents = wordShift style anchor size steps
    | otherwise = fromInt 0

-- | How many steps down the word moves: half the steps the junction lies
-- | past the least with room for the word, but no further than leaves it
-- | as clear of the object's line and words as at `clearStep`, so that
-- | moving it never asks for a deeper junction.
wordShift ∷ Style → SlantAnchor → TextSize → Units → Units
wordShift style anchor size steps = max (fromInt 0) (min half room)
  where
  half = divideRoundingDown (steps <> negateUnits least) 2
  room = steps <> negateUnits (clearStep style anchor size)
  least = prepositionEnd style anchor.role offset size.advance
  offset = wordOffset style anchor.role anchor.support PrepositionWord

-- | The step at which the preposition's box, where it stands at the least
-- | step, lies an em / 16 above both the line's top and the words' top.
clearStep ∷ Style → SlantAnchor → TextSize → Units
clearStep style anchor size = divideRoundingUp depth modifierDimensions.fall
  where
  settings = settingsOf style
  boxBottom = yOf (maxCorner (wordBoxAt style PrepositionWord anchor size))
  depth = boxBottom <> negateUnits (yOf anchor.attachment)
    <> sixteenthOfEm settings
    <> textGapFor style anchor.role
    <> (fontOf style).ascent
    <> strokeWidth (strokeFor style anchor.role)

yOf ∷ Point → Units
yOf (Point point) = point.y
