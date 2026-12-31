-- | What a phrase's junction search starts from and keeps as it goes
-- | (`Features.Layout.Phrase`): the junction's input, and the object
-- | (review round 4, F2), measured once with its line at the step the
-- | search tries first (`Features.Layout.Junction`, `firstTried`) and
-- | moved down the slant to each other step it tries, lowered with its
-- | extents built anew from its shapes in the bands they then occupy
-- | (P2-T03 ruling 5, `Domain.Fragment`, `lower`).
-- |
-- | That measuring is `Rough`: a phrase nested in the object is measured
-- | the same way, once. A slot's fits are taken in bands fixed to the
-- | page, so an object moved down may stand a few units from where it
-- | would be measured; drawing `Exact`ly, the phrase measures its object
-- | once more, in place at the step the search found, and each phrase
-- | nested in it in place at the step its own rough search found, which
-- | the rough object records (`Domain.Fragment`, `junctions`), going on
-- | down from there only where a margin fails as drawn. Every phrase is
-- | so measured once roughly and once exactly, whatever its depth
-- | (`Features.Layout.Precision`). A compound object is measured once at
-- | the phrase's precision and moved to each step (review round 1, F1;
-- | `Features.Layout.ObjectMeasure`).
module Features.Layout.PhraseObject
  ( Settled
  , MeasuredObject
  , junctionOf
  , objectAt
  , objectWordsSize
  , stepsBelowLine
  , stepsBeneath
  , phraseName
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Maybe (maybe)
import Data.String (joinWith)
import Domain.Diagram (Part(..), PhraseBranch)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , divideRoundingUp
  , fromInt
  , halfRoundedUp
  , negateUnits
  , times
  )
import Domain.Primitive (strokeWidth)
import Features.Layout.AdverbPlacing (figureLeftSteps)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Hanging (Hanging, Hung)
import Features.Layout.Junction (JunctionInput)
import Features.Layout.Leg (legStepsBelow)
import Features.Layout.PhraseLine (stepsPast)
import Features.Layout.Slot (SlotParts, movedSlot, slotText)
import Features.Layout.Style
  ( Style
  , fontOf
  , heaviestStroke
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  )
import Features.Layout.TextBox (TextSize)

-- | What the junction's step is decided from: where the phrase hangs,
-- | the phrase, its preposition's size and the preposition's adverbs.
type Settled r =
  { hanging ∷ Hanging
  , phrase ∷ PhraseBranch
  , size ∷ TextSize
  , ofPreposition ∷ Hung
  | r
  }

-- | The object, measured with the junction `steps` down the slant.
type MeasuredObject = { steps ∷ Units, parts ∷ SlotParts }

-- | What decides the junction's step; it lies past the slant extension
-- | below the last leg of the preposition's adverbs, and below all they
-- | hang when the whole phrase has an adverb (R2 a). The G4a figure's
-- | upright starts above the junction, which retains the G2c tail.
junctionOf ∷ ∀ r. Style → Settled r → TextSize → JunctionInput
junctionOf style settled objectSize =
  { attachment: hanging.attachment
  , role: hanging.role
  , support: hanging.support
  , preposition: settled.size
  , object: objectSize
  , moves: Array.null settled.phrase.dependents
  , floor: max pastAdverbs (if modified then belowPreposition else none)
  }
  where
  hanging = settled.hanging
  none = fromInt 0
  modified = not (Array.null settled.phrase.phraseDependents)
  pastAdverbs = maybe none (stepsPast style) settled.ofPreposition.lastSteps
  belowPreposition = maybe none belowAdverbs settled.ofPreposition.bottom
  top = yOf hanging.attachment
  belowAdverbs bottom =
    legStepsBelow style hanging.support hanging.role top bottom
      <> figureLeftSteps style

-- | The object with the junction `steps` down the slant: as measured at
-- | its own step, otherwise moved there.
objectAt ∷ Style → MeasuredObject → Units → SlotParts
objectAt style object steps =
  if steps == object.steps then object.parts
  else movedSlot style (stepsDown distance) object.parts
  where
  distance = steps <> negateUnits object.steps

-- | The size of the words the object writes on the horizontal: a slot's,
-- | or none for a fork, which writes nothing there but opens from it
-- | (P2-T04 ruling 4).
objectWordsSize ∷ Style → Part → Either LayoutFailure TextSize
objectWordsSize style object = case object of
  Plain slot → wordsSize slot
  Forked _ → pure noWords
  where
  none = fromInt 0
  noWords = { advance: none, ascent: none, descent: none }
  wordsSize slot = measured (sizeOf style (slotText slot))

-- | The least step at which a compound object rising the height given
-- | above its horizontal lies an em / 16 below the line the phrase hangs
-- | from, which may run on past it, and below the descenders of the words
-- | on it: beyond the larger of half the heaviest stroke the style has,
-- | whatever role that line is drawn in, and the descent below the line
-- | (P2-T04 ruling 4; owner ruling R2 (a)).
stepsBelowLine ∷ Style → Units → Units
stepsBelowLine style rise = divideRoundingUp
  (rise <> sixteenthOfEm (settingsOf style) <> max heaviest descenders)
  modifierDimensions.fall
  where
  heaviest = halfRoundedUp (strokeWidth (heaviestStroke style))
  descenders = (fontOf style).descent <> negateUnits (settingsOf style).textGap

-- | The least step at which the object of a phrase attached at the point,
-- | rising the height given above its horizontal, and at least as far as
-- | its words do, the text gap and the ascent, lies an em / 16 below the
-- | depth given: fall × k ≥ depth + em / 16 + rise - the attachment's height
-- | (P2-T04b ruling 4).
stepsBeneath ∷ Style → Point → Units → Units → Units
stepsBeneath style attachment rise depth = divideRoundingUp
  ( depth <> sixteenthOfEm settings <> max rise words
      <> negateUnits (yOf attachment)
  )
  modifierDimensions.fall
  where
  settings = settingsOf style
  words = settings.textGap <> (fontOf style).ascent

-- | The phrase as the user wrote it: its preposition and its object's
-- | words.
phraseName ∷ PhraseBranch → String
phraseName phrase = phrase.preposition <> " " <> partText phrase.object

-- | The words of a part as the user wrote them: a slot's, or each
-- | conjunct's first words after the label before it.
partText ∷ Part → String
partText part = case part of
  Plain slot → slotText slot
  Forked fork → joinWith " " (forkWords fork)
  where
  forkWords fork = Array.cons (slotText fork.first.first)
    (map gapText (NonEmptyArray.toArray fork.rest))
  gapText gap = gap.joiner <> " " <> slotText gap.conjunct.first

-- | `steps` steps along the slant.
stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }

yOf ∷ Point → Units
yOf (Point point) = point.y
