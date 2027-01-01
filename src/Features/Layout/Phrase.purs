-- | A prepositional phrase measured as one fragment hanging where it is
-- | told (notation reference 2.7 and 2.8, P2-T03 rulings 3 and 5, owner
-- | rulings R1, R2 and R6). The preposition reads along a slant like any
-- | modifier's word; the adverbs of the preposition alone hang from that
-- | slant as a modifier's own modifiers do (`Features.Layout.Hanging`).
-- | The object stands on a horizontal that leaves the slant at the
-- | junction (`Features.Layout.Junction`) and runs right: the same slot
-- | fragment a baseline holds, measured with its line at the junction, so
-- | its branches, phrases among them, nest as they do anywhere, all drawn
-- | in the role of the phrase (`Features.Layout.PhraseParts`).
-- |
-- | The junction lies past the slant extension below the last leg of the
-- | preposition's adverbs, and below all they hang when the whole phrase
-- | has an adverb (R2 a), whose figure hangs below the junction
-- | (`Features.Layout.PhraseAdverbs`). Each candidate junction is checked
-- | against the phrase as drawn with its junction there (review round 3,
-- | F1), its object measured once and moved to each candidate, and, when
-- | the phrase is drawn exactly, measured once more in place at the step
-- | found (`Features.Layout.PhraseSearch`, review round 4, F2); a compound
-- | object, measured once for all of these (`Features.Layout.ObjectMeasure`,
-- | P2-T04 review round 1, F1).
-- |
-- | What is the same at every step, the preposition, its adverbs and a
-- | compound object, is settled once (`preparedPhrase`), so that a
-- | coordination trying step after step of the junction measures only the
-- | object again, and that at most once for each band shift
-- | (`Features.Layout.ObjectCache`, P2-T04b owner ruling R2).
module Features.Layout.Phrase
  ( Measures
  , hungPhrase
  , preparedPhrase
  , readyPhrase
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (Maybe(..), isJust, isNothing)
import Domain.Diagram (Part(..), PhraseBranch, Role)
import Domain.Diagram.Appositive (compoundOf)
import Domain.Extent (CornerPoint, Extent)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Hanging
  ( HangBranch
  , Hanging
  , dependentsFrom
  , principalOf
  )
import Features.Layout.Lowering (Lowerable, Lowering)
import Features.Layout.LineDescenders (boxesOnLine)
import Features.Layout.LineMeasure (Ready)
import Features.Layout.ObjectCache
  ( Kept
  , keptObject
  , keptShifted
  , noObjects
  )
import Features.Layout.ObjectMeasure (ObjectMeasure, objectMeasure)
import Features.Layout.ObjectCenter (centerableSlot)
import Features.Layout.PhraseAdverbs (phraseAdverbs)
import Features.Layout.PhraseBound (objectWithin)
import Features.Layout.PhraseFound (Search)
import Features.Layout.PhraseObject
  ( MeasuredObject
  , Settled
  , junctionOf
  , objectAt
  , objectWordsSize
  )
import Features.Layout.PhraseParts
  ( Parts
  , drawn
  , lineDrawn
  )
import Features.Layout.PhraseRigid (rigidWith)
import Features.Layout.PhraseSearch (searchedParts)
import Features.Layout.Precision (Precision)
import Features.Layout.PrepositionPlace (placedWord)
import Features.Layout.Slant (SlantWord(..))
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, sizeOf)
import Features.Layout.TextBox (TextSize)

-- | How the phrase's parts are measured, passed in by the caller, which
-- | knows every kind of branch and the slot (`Features.Layout.Branch`):
-- | any branch hung where it is told, a slot whose line starts at the
-- | point given, its branches hung in the role and at the precision
-- | given, the precision the phrase is drawn at, and how far down a
-- | coordination asks it to hang its object, if it does (P2-T04b ruling
-- | 4, owner ruling R1).
type Measures =
  { hang ∷ HangBranch
  , slotAt ∷ Precision → Role → Point → Part → Either LayoutFailure SlotParts
  , precision ∷ Precision
  , below ∷ Maybe Lowering
  , portWidth ∷ Units
  }

-- | The parts that are the same whatever the junction's step, the object
-- | as measured once.
type Fixed = Settled (object ∷ MeasuredObject)

-- | Whether the phrase has no adverb of its own, and what its
-- | preposition's word occupies with its junction at a step.
type Known =
  { plain ∷ Boolean, centered ∷ Boolean, word ∷ Units → Extent }

-- | The phrase, in the role it hangs in, or the first failure in tree
-- | order to lay it out.
hungPhrase
  ∷ Measures → Style → Hanging → PhraseBranch → Either LayoutFailure Fragment
hungPhrase measures style hanging phrase =
  preparedPhrase measures style hanging phrase >>= hungOnce
  where
  hungOnce lowerable = _.value <$> lowerable.hang measures.below noObjects

-- | The phrase settled where it hangs, ready to be hung lowered as asked,
-- | again and again, its objects kept from one hanging to the next; or
-- | the first failure in tree order to settle it.
preparedPhrase
  ∷ Measures → Style → Hanging → PhraseBranch → Either LayoutFailure Lowerable
preparedPhrase measures style hanging phrase = _.lowerable <$> readyPhrase
  measures
  style
  hanging
  phrase

-- | The phrase settled as `preparedPhrase` settles it, with the shapes of
-- | its object and horizontal hung at its own step (G4d).
readyPhrase
  ∷ Measures → Style → Hanging → PhraseBranch → Either LayoutFailure Ready
readyPhrase measures style hanging phrase = do
  size ← measured (sizeOf style phrase.preposition)
  objectSize ← objectWordsSize style phrase.object
  let principal = principalOf style PrepositionWord hanging size
  ofPreposition ← dependentsFrom measures.hang style principal
    phrase.dependents
  object ← objectMeasure style measurePart measures.precision
    hanging.attachment
    phrase.object
  let
    settled = { hanging, phrase, size, ofPreposition }
    search = searchOf measures style settled
      { objectSize, object }
    known = knownOf style hanging phrase size
  pure
    { lowerable: lowerableWith style measures.precision object.rise search
        known
    , rigid: rigidWith style measures.precision object.rise search
    }
  where
  measurePart within = measures.slotAt within hanging.role

-- | What is known of the phrase wherever its junction is: whether it has
-- | no adverb of its own, and what its preposition's word occupies with
-- | the junction at a step, as drawn there (G4e).
knownOf ∷ Style → Hanging → PhraseBranch → TextSize → Known
knownOf style hanging phrase size =
  { plain: Array.null phrase.phraseDependents
  , centered: isJust (centerableSlot phrase)
  , word: wordAt
  }
  where
  wordAt steps = (placedWord style { hanging, phrase, size } steps).extent

-- | The phrase hung from its search, lowered as asked, with the objects
-- | measured so far; and what it surely draws hung from a step, if that
-- | can be known (`Features.Layout.PhraseBound`).
lowerableWith ∷ Style → Precision → Maybe Units → Search → Known → Lowerable
lowerableWith style precision rise search known = { hang: hungFrom, within }
  where
  within = objectWithin style precision rise known search
  hungFrom below objects =
    searchedParts style precision rise below search objects >>= keptDrawn

  keptDrawn ∷ Kept Parts → Either LayoutFailure (Kept Fragment)
  keptDrawn kept = { value: _, objects: kept.objects }
    <$> drawn style kept.value

-- | The search for the phrase hung as settled, its objects kept and
-- | reused by band shift.
searchOf
  ∷ Measures
  → Style
  → Settled ()
  → { objectSize ∷ TextSize, object ∷ ObjectMeasure }
  → Search
searchOf measures style settled found =
  { input: junctionOf style settled found.objectSize
  , objectAt: keptObject style found.object.objectAt
  , shiftedAt: keptShifted style found.object.objectAt
  , measuredWith
  }
  where
  hanging = settled.hanging
  measuredWith object =
    { measuredAt: measuredAt measures style (fixedWith object)
    , drawnOf: lineDrawn style
    }
  fixedWith object =
    { hanging
    , phrase: settled.phrase
    , size: settled.size
    , ofPreposition: settled.ofPreposition
    , object
    }

-- | The parts with the junction `steps` down the slant: the object moved
-- | there, the phrase's adverbs hung from it.
measuredAt
  ∷ Measures
  → Style
  → Fixed
  → Units
  → Either LayoutFailure Parts
measuredAt measures style fixed steps = do
  descenders ← objectDescenders style fixed object
  phraseAdverbs measures.hang style
    (partsFor fixed steps object descenders measures.portWidth)
  where
  object = objectAt style fixed.object steps

partsFor
  ∷ Fixed → Units → SlotParts → Array (Array CornerPoint) → Units → Parts
partsFor fixed steps object descenders portWidth =
  { hanging: fixed.hanging
  , phrase: fixed.phrase
  , size: fixed.size
  , steps
  , ofPreposition: fixed.ofPreposition
  , ofPhrase: Nothing
  , object
  , descenders
  , portWidth
  }

objectDescenders
  ∷ Style → Fixed → SlotParts → Either LayoutFailure (Array (Array CornerPoint))
objectDescenders style fixed object = case fixed.phrase.object of
  Plain slot | isNothing (compoundOf slot) → boxes
  _ → pure []
  where
  Point at = object.fragment.anchors.left
  boxes = boxesOnLine style fixed.hanging.role at.y object.words.primitives
