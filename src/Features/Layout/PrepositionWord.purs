-- | Where a preposition stands on its slant (G4e). At its least length
-- | the slant leaves the word 1.7 tall letters from the line and 1.3
-- | from the object's line (G2b ruling 6). What the slant has beyond
-- | that length is shared equally between the two, as the print's
-- | medians are, 2.06 and 1.70 (n = 637). A preposition with an adverb
-- | of its own keeps its place, since its legs are settled from it.
module Features.Layout.PrepositionWord
  ( prepositionWord
  , wordShift
  ) where

import Prelude

import Data.Array as Array
import Domain.Diagram (PhraseBranch)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units, divideRoundingDown, fromInt, negateUnits)
import Features.Layout.Slant
  ( SlantAnchor
  , SlantWord(..)
  , prepositionEnd
  , slantWordDown
  , wordOffset
  )
import Features.Layout.Style (Style)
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
-- | past the least that carries the word.
wordShift ∷ Style → SlantAnchor → TextSize → Units → Units
wordShift style anchor size steps = max (fromInt 0)
  (divideRoundingDown (steps <> negateUnits least) 2)
  where
  least = prepositionEnd style anchor.role offset size.advance
  offset = wordOffset style anchor.role anchor.support PrepositionWord
