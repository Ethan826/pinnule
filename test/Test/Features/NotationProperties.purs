module Test.Features.NotationProperties (notationProperties) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram
  ( Branch(..)
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Slot
  )
import Domain.Grammar (NounPhrase, Sentence)
import Test.PlainClause (PlainClause, plainOf)
import Domain.Grammar.Head (headLabel)
import Domain.Grammar.NounWords (nounModifierWord)
import Domain.Grammar.VerbModifier (verbModifierWord)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.GrammarGenerators (genAnalysis, treeWords)
import Test.QuickCheck ((===))
import Test.Sampled (SampledGroup, defaultSizes, property)

-- | What the property compares for each alternative: its words, sorted so
-- | that equal arrays mean equal multisets; each slot's words and branch
-- | words, in order; and its dividers, in order.
type Summary =
  { words ∷ Array String
  , slots ∷ Array SlotSummary
  , dividers ∷ Array Divider
  }

-- | A slot's words on the baseline and the words on its slants, in order.
type SlotSummary = { onLine ∷ Array String, slanted ∷ Array String }

-- | Notation's property, with its sample sizes (P2-T04e ruling 4).
notationProperties ∷ SampledGroup
notationProperties =
  { path: [ "Features.Notation, generated" ]
  , checks:
      [ property defaultSizes
          "draws each word once, in its slot and order, with dividers"
          (drawsFaithfully <$> genAnalysis)
      ]
  }
  where
  drawsFaithfully analysis = drawnSummaries analysis
    === Right (expectedSummary <$> analysis.alternatives)
  drawnSummaries analysis = map (map diagramSummary)
    (diagrams <$> validated analysis)

diagramSummary ∷ Diagram → Summary
diagramSummary (ClauseDiagram baseline) =
  { words: Array.sort (Array.concatMap allWords slots)
  , slots: map slotSummary slots
  , dividers: map _.divider baseline.rest
  }
  where
  slots = Array.mapMaybe plainSlot
    (Array.cons baseline.first (map _.slot baseline.rest))
  allWords slot = (slotSummary slot).onLine <> (slotSummary slot).slanted
  plainSlot part = case part of
    Plain slot → Just slot
    Forked _ → Nothing

slotSummary ∷ Slot → SlotSummary
slotSummary slot =
  { onLine: NonEmptyArray.toArray slot.words
  , slanted: map branchWord slot.branches
  }
  where
  branchWord branch = case branch of
    Slant slant → slant.word
    Phrase phrase → phrase.preposition
    Coordination coordination → branchWord coordination.first

-- | The alternative's words; the subject's slot, the verb's slot with the
-- | predicate's modifiers, and the object's slot when there is one, each
-- | in the analysis's order; and `SubjectPredicate` then `DirectObject`
-- | exactly when it has a direct object.
expectedSummary ∷ Sentence → Summary
expectedSummary sentence = maybe noSummary (plainSummary sentence)
  (plainOf sentence)
  where
  noSummary = { words: [], slots: [], dividers: [] }

plainSummary ∷ Sentence → PlainClause → Summary
plainSummary sentence clause =
  { words: Array.sort (treeWords sentence)
  , slots: [ phraseSummary clause.subject, verbSummary ]
      <> maybe [] (Array.singleton <<< phraseSummary) object
  , dividers: [ SubjectPredicate Primary ]
      <> maybe [] (const [ DirectObject Primary ]) object
  }
  where
  object = clause.predicate.directObject
  verbSummary =
    { onLine: NonEmptyArray.toArray clause.predicate.verb.words
    , slanted: map verbModifierWord clause.predicate.verb.modifiers
    }

phraseSummary ∷ NounPhrase → SlotSummary
phraseSummary phrase =
  { onLine: [ headLabel phrase.head ]
  , slanted: map nounModifierWord phrase.modifiers
  }
