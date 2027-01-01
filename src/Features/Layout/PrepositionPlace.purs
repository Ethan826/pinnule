-- | Where a preposition's word stands on its slant, given the step its
-- | junction is drawn at (G4e). In the *Key* the word stands about midway
-- | down a long slant: the medians of 637 prepositions are 2.06 tall
-- | letters from the line's edge to the word and 1.70 from the word to
-- | the object's line (`docs/research/2026-12-16-print-proportions.md`,
-- | "Prepositions, measured 2026-12-17").
-- |
-- | Two steps bound the move. The first, `carryingSteps`, is the least
-- | step with room for the word where it stood before: 1.7 tall letters
-- | before it and 1.3 after it, nominally. The second, `lowestBound`, is
-- | the step at which the word, standing there, clears the object's line
-- | and words whatever is drawn. With the junction at a step s, the word
-- | moves down by half of s less the first, rounded down, but no further
-- | than s less the second, so that it clears them as it would at that
-- | step; and never up. It splits the room past the least evenly, which
-- | leaves the 0.4 tall letters more before the word than after it that
-- | the least has, against the print's 0.36.
-- |
-- | A phrase whose preposition has adverbs of its own keeps its word
-- | where it was: their legs are settled from the word. Adverbs of the
-- | whole phrase hang from the junction, and do not hold it.
-- |
-- | The junction's search checks the word where it stood before
-- | (`Features.Layout.Junction`), so that it finds the same step for the
-- | same phrase, object and floor. What the phrase draws reads the word
-- | here: the drawing, the fit of a compound object beside the slant,
-- | the depth of an adverb of the whole phrase, and the part a
-- | coordination's scan knows without hanging it
-- | (`Features.Layout.PhraseBound`).
module Features.Layout.PrepositionPlace
  ( Placing
  , carryingSteps
  , lowestBound
  , movedSteps
  , wordSteps
  , placedWord
  , drawnWord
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
  , maxCorner
  , negateUnits
  )
import Domain.Primitive (strokeWidth)
import Domain.Slope (modifierDimensions)
import Features.Layout.Slant
  ( SlantAnchor
  , SlantWord(..)
  , prepositionEnd
  , slantWordLowered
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

-- | What places a preposition's word: where its slant hangs, the phrase,
-- | and the word's size.
type Placing r =
  { hanging ∷ SlantAnchor, phrase ∷ PhraseBranch, size ∷ TextSize | r }

-- | The least step whose object's upper edge lies far enough past the
-- | word where it stood before G4e (G2b ruling 6).
carryingSteps ∷ Style → SlantAnchor → TextSize → Units
carryingSteps style anchor size = prepositionEnd style anchor.role offset
  size.advance
  where
  offset = wordOffset style anchor.role anchor.support PrepositionWord

-- | The step at which the word's box where it stood before G4e, grown by
-- | its allowance, lies an em / 16 above both the line's top and the
-- | words' top: then both clear it along the upright axis.
lowestBound ∷ Style → SlantAnchor → TextSize → Units
lowestBound style anchor size = divideRoundingUp depth modifierDimensions.fall
  where
  box = wordBoxAt style PrepositionWord anchor size
  depth = yOf (maxCorner box) <> negateUnits (yOf anchor.attachment)
    <> sixteenthOfEm (settingsOf style)
    <> textGapFor style anchor.role
    <> (fontOf style).ascent
    <> strokeWidth (strokeFor style anchor.role)

-- | How many steps below its place before G4e the word of a preposition
-- | with no adverb of its own stands, the junction at the step given.
movedSteps ∷ Style → SlantAnchor → TextSize → Units → Units
movedSteps style anchor size steps = max mempty (min half clear)
  where
  half = divideRoundingDown (below (carryingSteps style anchor size)) 2
  clear = below (lowestBound style anchor size)
  below least = steps <> negateUnits least

-- | How many steps below its place before G4e the word stands, the
-- | junction at the step given: none where the preposition has adverbs
-- | of its own.
wordSteps ∷ ∀ r. Style → Placing r → Units → Units
wordSteps style placing steps
  | Array.null placing.phrase.dependents =
      movedSteps style placing.hanging placing.size steps
  | otherwise = mempty

-- | The word as drawn with the junction at the step given.
placedWord ∷ ∀ r. Style → Placing r → Units → Fragment
placedWord style placing steps = slantWordLowered style placing.hanging
  (wordSteps style placing steps)
  placing.phrase.preposition
  placing.size

-- | The word as drawn with the junction at the step the parts record.
drawnWord ∷ ∀ r. Style → Placing (steps ∷ Units | r) → Fragment
drawnWord style parts = placedWord style parts parts.steps

yOf ∷ Point → Units
yOf (Point point) = point.y
