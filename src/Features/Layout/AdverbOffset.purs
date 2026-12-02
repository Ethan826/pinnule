-- | How far the first adverb of a whole phrase hangs off the
-- | preposition's slant (notation reference 2.8, HL p. 33, owner rulings
-- | R1, R2 and R6, review round 2, F3): the least whole number m ≥ 0 of
-- | steps of (-4, 3), at right angles to the slants, at which its word,
-- | which reads on its slant's upper-right side, clears every shape drawn
-- | near it by an em / 16 plus its angle allowance, as the preposition's
-- | word clears its line (`Features.Layout.Junction`), hung as
-- | `Features.Layout.AdverbPlacing` hangs it.
-- |
-- | The shapes are those drawn with the adverb at m and the adverbs after
-- | it in place (`Features.Layout.PhraseAdverbs`): the preposition's
-- | slant to where it ends, the mitred corner when it turns at the
-- | junction, the connector, the preposition's word, and the horizontal
-- | as far as the object, moved right by its fit to what hangs from the
-- | slant, makes it run (`Features.Layout.Phrase`). The object's words
-- | stand above the horizontal and its branches are moved clear of the
-- | adverb; the preposition's own adverbs hang above the junction (R2 a).
-- | Every candidate is checked against them all, by the same rule.
-- |
-- | Only when a second adverb of the whole phrase hangs below does the
-- | preposition's slant run on past the junction (R2 b), alongside the
-- | first adverb's word to below it, past the leg of the second; then the
-- | word lies between the two slants, and the search starts at the least
-- | m that puts it an em / 16 plus its angle allowance across from the
-- | preposition's stroke (review round 3, F2): 5 m ≥ text gap (in whole
-- | fifths) + ascent + width / 2 + em / 16 + allowance, that is 10 m ≥
-- | 2 (text gap + ascent + em / 16 + allowance) + width, the clearance
-- | P2-T02's leg keeps between parallel slants (`Features.Layout.Leg`,
-- | `legLength`) measured at right angles.
-- |
-- | The search goes a step at a time from that least to a last step
-- | (review round 4, F1): the least m at which the word's box lies its
-- | margin below every shape but the connector and a slant that runs on.
-- | A step moves the word 3 down, so each of those gaps grows with m and
-- | holds from the last step on; the word moves 5 further across from a
-- | slant that runs on, which it clears from the least step on. The
-- | connector, from the junction to the word's own slant at right angles
-- | to it, reaches further toward the word as m grows, while the word's
-- | gaps from it along x, along y and down the slants stay as they are
-- | or shrink. So if the word does not clear everything at the last
-- | step, the connector is what it fails, and it fails at every step
-- | after: no offset can hang the adverb, and layout says so, naming the
-- | phrase and the adverb (`Features.Layout.Failure`).
module Features.Layout.AdverbOffset
  ( offsetSteps
  , acrossOffsetSteps
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (maximum, minimum)
import Data.Maybe (maybe)
import Domain.Diagram (Role)
import Domain.Geometry
  ( Units
  , divideRoundingUp
  , fromBigInt
  , fromInt
  , times
  , toBigInt
  )
import Domain.Primitive (strokeWidth)
import Features.Layout.AdverbPlacing
  ( Placing
  , hungAt
  , marginOf
  , nearShapes
  , slantShapeOf
  , standingShapes
  , topAt
  )
import Features.Layout.Clearance (clearBeyond)
import Features.Layout.Failure (LayoutFailure, unplaceable)
import Features.Layout.Slant (offSlant, wordPolygonAt)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  , slopeLength
  , slopeRun
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

tenthsPerUnit ∷ BigInt
tenthsPerUnit = BigInt.fromInt 10

-- | The least m at which the word clears it all, or the failure to hang
-- | it when there is none.
offsetSteps ∷ Placing → Either LayoutFailure Units
offsetSteps placing = do
  last ← lastStep placing least
  firstFrom placing last least
  where
  least = lowerBound placing

-- | The least m at which an adverb's word lies an em / 16 plus its angle
-- | allowance across from the preposition's stroke running on beside it:
-- | 10 m ≥ 2 (text gap + ascent + em / 16 + allowance) + width.
acrossOffsetSteps ∷ Style → Role → TextSize → Units
acrossOffsetSteps style role size = divideRoundingUp
  ( times 2 (offSlant style <> (fontOf style).ascent <> margin)
      <> strokeWidth (strokeFor style role)
  )
  (2 * slopeLength)
  where
  margin = sixteenthOfEm (settingsOf style) <> angleAllowance size

-- | The least m from `steps` to `last` at which the word clears what is
-- | drawn near it, or the failure to hang it past `last`; a loop, each
-- | step a call in tail position.
firstFrom ∷ Placing → Units → Units → Either LayoutFailure Units
firstFrom placing last steps = case checkedAt placing last steps of
  Left failure → Left failure
  Right true → Right steps
  Right false → firstFrom placing last (nextStep steps)

-- | Whether the word clears all at `steps`, or, past `last`, the failure
-- | to hang it, naming it and its phrase.
checkedAt ∷ Placing → Units → Units → Either LayoutFailure Boolean
checkedAt placing last steps =
  if steps > last then Left (unplaceable placing.names)
  else clearAt placing steps

nextStep ∷ Units → Units
nextStep steps = steps <> fromInt 1

-- | None, or, when the preposition's slant runs on past the junction
-- | beside the word, the steps that put the word across from it.
lowerBound ∷ Placing → Units
lowerBound placing =
  if placing.continued then across else fromInt 0
  where
  role = placing.principal.hanging.role
  across = acrossOffsetSteps placing.style role placing.size

-- | The least m from `least` at which the word's box lies its margin
-- | below every shape drawn near it but the connector and a slant that
-- | runs on, all as drawn with the adverb at `least`: no offset changes
-- | their heights.
lastStep ∷ Placing → Units → Either LayoutFailure Units
lastStep placing least = do
  fragments ← hungAt placing least
  line ← placing.lineFor fragments
  pure (maybe least (max least) (stepsBelow (levelShapes line)))
  where
  word = wordPolygonAt placing.style placing.junction placing.size
  margin = toBigInt (marginOf placing) * tenthsPerUnit
  levelShapes line = standingShapes placing line
    <> if placing.continued then [] else [ slantShapeOf placing line ]
  stepsBelow shapes = ado
    bottom ← maximum (map _.y (Array.concat shapes))
    wordTop ← minimum (map _.y word)
    in fromBigInt (stepsToCover (bottom + margin - wordTop))

-- | The least whole number of steps, each 3 down, that cover a height
-- | in tenths; none for a height of none or less.
stepsToCover ∷ BigInt → BigInt
stepsToCover height = max zero ((height + perStep - one) / perStep)
  where
  perStep = BigInt.fromInt slopeRun * tenthsPerUnit

-- | Whether the word, its slant `steps` steps off, clears every shape
-- | drawn near it by an em / 16 plus its angle allowance.
clearAt ∷ Placing → Units → Either LayoutFailure Boolean
clearAt placing steps = do
  fragments ← hungAt placing steps
  clearOfAll <$> placing.lineFor fragments
  where
  top = topAt placing.junction steps
  word = wordPolygonAt placing.style top placing.size
  clearOfAll line = Array.all clearOf (nearShapes placing top line)
  clearOf shape = clearBeyond (marginOf placing) shape word
