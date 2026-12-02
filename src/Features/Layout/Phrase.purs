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
-- | has adverbs (R2 a), which hang from the junction
-- | (`Features.Layout.PhraseAdverbs`). Each candidate junction is checked
-- | against the phrase as drawn with its junction there (review round 3,
-- | F1), its object measured once and moved to each candidate, and, when
-- | the phrase is drawn exactly, measured once more in place at the step
-- | found (`Features.Layout.PhraseObject`, review round 4, F2); a compound
-- | object, measured once for all of these (`Features.Layout.ObjectMeasure`,
-- | P2-T04 review round 1, F1).
module Features.Layout.Phrase
  ( Measures
  , hungPhrase
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Part, PhraseBranch, Role)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point, Units, fromInt)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.Hanging
  ( HangBranch
  , Hanging
  , Principal
  , dependentsFrom
  , principalOf
  )
import Features.Layout.Junction
  ( JunctionInput
  , Measured
  , firstTried
  , junctionParts
  , junctionPartsAt
  )
import Features.Layout.ObjectMeasure (ObjectMeasure, objectMeasure)
import Features.Layout.PhraseAdverbs (phraseAdverbs)
import Features.Layout.PhraseObject
  ( MeasuredObject
  , Settled
  , junctionOf
  , objectAt
  , objectWordsSize
  , phraseName
  , stepsBelowLine
  )
import Features.Layout.PhraseParts (Parts, drawn, lineDrawn, lineEnds)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, sizeOf)
import Features.Layout.TextBox (TextSize)

-- | How the phrase's parts are measured, passed in by the caller, which
-- | knows every kind of branch and the slot (`Features.Layout.Branch`):
-- | any branch hung where it is told, a slot whose line starts at the
-- | point given, its branches hung in the role and at the precision
-- | given, and the precision the phrase is drawn at.
type Measures =
  { hang ∷ HangBranch
  , slotAt ∷ Precision → Role → Point → Part → Either LayoutFailure SlotParts
  , precision ∷ Precision
  }

-- | The parts that are the same whatever the junction's step, the object
-- | as measured once.
type Fixed = Settled (object ∷ MeasuredObject)

-- | What the junction's search works with: its input, the object
-- | measured at a precision with the junction at a step, and the phrase
-- | measured at each step with an object so measured.
type Search =
  { input ∷ JunctionInput
  , objectAt ∷ Precision → Units → Either LayoutFailure MeasuredObject
  , measuredWith ∷ MeasuredObject → Measured LayoutFailure Parts
  }

-- | The step given for a phrase, and those for the phrases in its object.
type Split = { head ∷ Units, tail ∷ Array Units }

-- | The phrase, in the role it hangs in, or the first failure in tree
-- | order to lay it out.
hungPhrase
  ∷ Measures → Style → Hanging → PhraseBranch → Either LayoutFailure Fragment
hungPhrase measures style hanging phrase = do
  size ← measured (sizeOf style phrase.preposition)
  objectSize ← objectWordsSize style phrase.object
  let principal = principalOf style hanging size
  ofPreposition ← dependentsFrom measures.hang style principal
    phrase.dependents
  object ← objectMeasure style measurePart measures.precision
    hanging.attachment
    phrase.object
  let
    settled = { hanging, phrase, size, ofPreposition }
    found = searchOf measures style principal settled
      { objectSize, object }
    search = belowLine style object.rise found
  drawn style <$> placed style measures.precision search
  where
  measurePart within = measures.slotAt within hanging.role

-- | The search with its least step deep enough that a compound object's
-- | top lies an em / 16 beyond half the heaviest stroke the style has
-- | below the line the phrase hangs from, which may run on past it (P2-T04
-- | ruling 4, owner ruling R2 (a)).
belowLine ∷ Style → Units → Search → Search
belowLine style rise search =
  if rise <= fromInt 0 then search else withFloor deeper search
  where
  deeper = max search.input.floor (stepsBelowLine style rise)

-- | The search with the least step given.
withFloor ∷ Units → Search → Search
withFloor floor search = search { input = search.input { floor = floor } }

-- | The parts at the precision given: found by the rough search, or
-- | measured in place at the step given for the phrase, its object
-- | measured at the steps given for the phrases in it, or else at the
-- | steps the rough search finds.
placed ∷ Style → Precision → Search → Either LayoutFailure Parts
placed style precision search = case precision of
  Rough → roughlyFound style search
  Exact steps → exactWith style search steps

-- | The parts measured in place at the steps given, or at those the
-- | rough search finds when none is given; a case, not `maybe`, so that
-- | the search runs only when it is needed.
exactWith ∷ Style → Search → Array Units → Either LayoutFailure Parts
exactWith style search steps = case Array.uncons steps of
  Nothing → foundThenExact style search
  Just split → exactAtHead style search split

-- | The parts the search finds with the object measured roughly at the
-- | step it tries first and moved to each other.
roughlyFound ∷ Style → Search → Either LayoutFailure Parts
roughlyFound style search = do
  rough ← search.objectAt Rough (firstTried style search.input)
  junctionParts style search.input (search.measuredWith rough)

-- | The parts measured in place at the step the rough search finds, the
-- | phrases in the object at the steps it found for them.
foundThenExact ∷ Style → Search → Either LayoutFailure Parts
foundThenExact style search = roughlyFound style search >>= exactly
  where
  exactly found =
    exactFrom style search found.steps found.object.fragment.junctions

-- | The parts measured in place at the first step given, the phrases in
-- | the object at the rest.
exactAtHead ∷ Style → Search → Split → Either LayoutFailure Parts
exactAtHead style search steps = exactFrom style search steps.head steps.tail

-- | The search for the phrase hung as settled.
searchOf
  ∷ Measures
  → Style
  → Principal
  → Settled ()
  → { objectSize ∷ TextSize, object ∷ ObjectMeasure }
  → Search
searchOf measures style principal settled found =
  { input: junctionOf style settled found.objectSize
  , objectAt: found.object.objectAt
  , measuredWith
  }
  where
  hanging = settled.hanging
  measuredWith object =
    { measuredAt: measuredAt measures style principal (fixedWith object)
    , drawnOf: lineDrawn style
    }
  fixedWith object =
    { hanging
    , phrase: settled.phrase
    , size: settled.size
    , ofPreposition: settled.ofPreposition
    , object
    }

-- | The parts with the object measured in place at the step given, the
-- | phrases in it at the steps given, if every margin holds there as
-- | drawn, otherwise at the first step after it at which they do.
exactFrom
  ∷ Style → Search → Units → Array Units → Either LayoutFailure Parts
exactFrom style search steps inner =
  search.objectAt (Exact inner) steps >>= partsFrom
  where
  partsFrom object =
    junctionPartsAt style search.input (search.measuredWith object) steps

-- | The parts with the junction `steps` down the slant: the object moved
-- | there, the phrase's adverbs hung from it.
measuredAt
  ∷ Measures
  → Style
  → Principal
  → Fixed
  → Units
  → Either LayoutFailure Parts
measuredAt measures style principal fixed steps =
  partsWith <$> phraseAdverbs measures.hang style principal junction
    fixed.phrase.phraseDependents
  where
  object = objectAt style fixed.object steps
  partsWith ofPhrase =
    { hanging: fixed.hanging
    , phrase: fixed.phrase
    , size: fixed.size
    , steps
    , ofPreposition: fixed.ofPreposition
    , ofPhrase
    , object
    }
  lineFor hung = lineEnds style (partsWith hung)
  junction = { steps, lineFor, phrase: phraseName fixed.phrase }
