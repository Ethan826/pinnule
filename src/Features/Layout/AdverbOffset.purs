-- | How far the first adverb of a whole phrase hangs off the
-- | preposition's slant (notation reference 2.8, HL p. 33, owner rulings
-- | R1, R2 and R6, review round 2, F3): the least whole number m ≥ 0 of
-- | normal steps away from the slants, at which its word,
-- | which reads on its slant's upper-right side, clears every shape drawn
-- | near it by an em / 16 plus its angle allowance, as the preposition's
-- | word clears its line (`Features.Layout.Junction`), hung as
-- | `Features.Layout.AdverbPlacing` hangs it.
-- |
-- | The shapes are those drawn with the adverb at m and the adverbs after
-- | it in place (`Features.Layout.PhraseAdverbs`): the preposition's
-- | slant to where it ends, the mitered corner when it turns at the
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
-- | preposition's stroke by the text gap, ascent, half the stroke width,
-- | an em / 16 and the label's angle allowance (review round 3, F2).
-- |
-- | The search goes a step at a time from that least to a last step
-- | (review round 4, F1): the least m at which the word's box lies its
-- | margin below every shape but the connector and a slant that runs on.
-- | Each step moves the word down and farther from the preposition's
-- | slant, so each gap grows and stays clear from its least step. The
-- | connector, from the junction to the word's own slant at right angles
-- | to it, reaches further toward the word as m grows, while the word's
-- | gaps from it along x, along y and down the slants stay as they are
-- | or shrink. So if the word does not clear everything at the last
-- | step, the connector is what it fails, and it fails at every step
-- | after: no offset can hang the adverb, and layout says so, naming the
-- | phrase and the adverb (`Features.Layout.Failure`).
-- |
-- | The adverb's slants, every upper slant of a coordination among them,
-- | must also keep an em / 16 from the descenders of the object's words,
-- | taken where the object is drawn with the adverb at m (P2-T04d rulings
-- | 3 to 5, `Features.Layout.AdverbDescenders`); m is the least step at
-- | which both hold. The last step is moved past the least m from which
-- | no box can forbid one, since only the connector can fail beyond.
-- | The adverb's shelf intervals must also lie apart from those of the
-- | preposition's own adverbs (`Features.Layout.AdverbShelf`, review 4,
-- | F4); the search passes over each run of steps at which they meet, and
-- | the last step is moved past the m from which they never do.
-- | When the object stands still whatever hangs, the boxes do too, and
-- | the search passes over each run of steps they forbid in one move
-- | rather than a step at a time (`Features.Layout.AdverbDescenders`,
-- | `skippedRuns`): no step it passes over could hold.
module Features.Layout.AdverbOffset
  ( offsetSteps
  , acrossOffsetSteps
  ) where

import Prelude

import Domain.Slope (modifierDimensions, cornerPartsPerUnit)

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (maximum, minimum)
import Data.Maybe (maybe)
import Domain.Diagram (Role)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Point
  , Units
  , divideRoundingUp
  , fromBigInt
  , fromInt
  , times
  , toBigInt
  )
import Domain.Primitive (strokeWidth)
import Features.Layout.AdverbShelf (shelfBound, shelfClear, shelfRuns)
import Features.Layout.AdverbDescenders
  ( adverbSlants
  , descendersClearAt
  , pastBoxes
  , skippedRuns
  , stepsToCover
  )
import Features.Layout.Descenders (Forbidden, leastClear)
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
import Features.Layout.Slant (SlantAnchor, SlantWord(..), wordPolygonAt)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  , textGapFor
  )
import Features.Layout.TextBox (TextSize, angleAllowance)

-- | The last step the search may take, the adverb's slants hanging from
-- | the horizontal with it at m = 0, in corner parts, and the runs of steps the
-- | search may skip whole, which the descenders forbid.
type Bounds =
  { last ∷ Units
  , slants ∷ Array (Array CornerPoint)
  , skipped ∷ Array Forbidden
  }

-- | The least m at which the word clears it all and the slant the object's
-- | descenders, or the failure to hang it when there is none.
offsetSteps ∷ Placing → Either LayoutFailure Units
offsetSteps placing = do
  atJunction ← hungAt placing (fromInt 0)
  boxes ← placing.boxesFor atJunction
  last ← lastStep placing least
  let
    slants = adverbSlants placing atJunction
    bounds =
      { last: max (pastBoxes placing slants boxes last)
          (shelfBound placing atJunction)
      , slants
      , skipped: skippedRuns placing slants boxes
          <> shelfRuns placing atJunction
      }
  firstFrom placing bounds (leastClear least bounds.skipped)
  where
  least = lowerBound placing

-- | The least m at which an adverb's word lies an em / 16 plus its angle
-- | allowance across from the preposition's stroke running on beside it:
-- | Twice the step length keeps half the stroke width exact.
acrossOffsetSteps ∷ Style → Role → TextSize → Units
acrossOffsetSteps style role size = divideRoundingUp
  ( times 2 (textGapFor style role <> (fontOf style).ascent <> margin)
      <> strokeWidth (strokeFor style role)
  )
  (2 * modifierDimensions.length)
  where
  margin = sixteenthOfEm (settingsOf style) <> angleAllowance size

-- | The least m from `steps` to `last` at which the word clears what is
-- | drawn near it and m lies in no forbidden interval, or the failure to
-- | hang it past `last`; a loop, each step a call in tail position, that
-- | passes over each run the bounds let it skip.
firstFrom ∷ Placing → Bounds → Units → Either LayoutFailure Units
firstFrom placing bounds steps = case checkedAt placing bounds steps of
  Left failure → Left failure
  Right true → Right steps
  Right false → firstFrom placing bounds (nextStep bounds steps)

-- | Whether the word clears all at `steps` and the slant the descenders,
-- | or, past `last`, the failure to hang it, naming it and its phrase.
checkedAt ∷ Placing → Bounds → Units → Either LayoutFailure Boolean
checkedAt placing bounds steps
  | steps > bounds.last = Left (unplaceable placing.names)
  | otherwise = clearHungAt placing bounds steps

-- | Whether the adverb, hung `steps` steps off, keeps its slants clear of
-- | the object's descenders and its word clear of all drawn near it.
clearHungAt ∷ Placing → Bounds → Units → Either LayoutFailure Boolean
clearHungAt placing bounds steps = do
  fragments ← hungAt placing steps
  inkClear ← descendersClearAt placing bounds.slants steps fragments
  if inkClear then clearAt placing steps fragments else Right false

-- | The least step after `steps` in no run the bounds let the search
-- | skip.
nextStep ∷ Bounds → Units → Units
nextStep bounds steps = leastClear (steps <> fromInt 1) bounds.skipped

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
  word = adverbWord placing placing.junction
  margin = toBigInt (marginOf placing) * cornerPartsPerUnit
  levelShapes line = standingShapes placing line
    <> if placing.continued then [] else [ slantShapeOf placing line ]
  stepsBelow shapes = ado
    bottom ← maximum (map _.y (Array.concat shapes))
    wordTop ← minimum (map _.y word)
    in fromBigInt (stepsToCover (bottom + margin - wordTop))

-- | Whether the word, its slant `steps` steps off, hung as the fragments
-- | given, clears every shape drawn near it by an em / 16 plus its angle
-- | allowance, and its shelf the preposition's adverbs'.
clearAt ∷ Placing → Units → Array Fragment → Either LayoutFailure Boolean
clearAt placing steps fragments =
  if shelfClear placing fragments then wordClear else Right false
  where
  wordClear = clearOfAll <$> placing.lineFor fragments
  top = topAt placing.junction steps
  word = adverbWord placing top
  clearOfAll line = Array.all clearOf (nearShapes placing top line)
  clearOf shape = clearBeyond (marginOf placing) shape word

-- | The adverb's box at the corner where it starts.
adverbWord ∷ Placing → Point → Array CornerPoint
adverbWord placing attachment =
  wordPolygonAt placing.style ModifierWord anchor placing.size
  where
  anchor ∷ SlantAnchor
  anchor =
    { attachment, role: placing.principal.hanging.role, support: UnderLeg }
