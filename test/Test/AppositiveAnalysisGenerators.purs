-- | Generated analyses with compound appositives (P2-T05b): one for each
-- | combination of a host (a subject, a direct object, the object of a
-- | preposition), a count of conjuncts from two to five, and shared
-- | modifiers or none, each conjunct a noun of random length, each joiner
-- | a written "and" or "or" or an understood "and", and the shared
-- | modifiers an article, an adjective and a phrase. Each comes with what
-- | its drawing must show: the conjuncts' words and the joiners' labels.
module Test.AppositiveAnalysisGenerators
  ( Host(..)
  , Generated
  , combinations
  , genEveryCombination
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String (joinWith)
import Data.Traversable (traverse)
import Domain.Grammar
  ( Analysis
  , Clause
  , NounPhrase
  , Sentence(..)
  , predicateWords
  , simplePredicate
  )
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (AppositivePhrase, NounModifier)
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.VerbModifier (VerbModifier)
import Test.Analyses (adjective, phrase)
import Test.AppositiveAnalyses (compoundOf, withCompound)
import Test.Compounds (single)
import Test.LayoutGenerators (genLongWord)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)
import Test.QuickCheck.Gen (Gen, elements)

-- | Where the compound appositive stands.
data Host = OnSubject | OnObject | OnPhraseObject

derive instance Eq Host

instance Show Host where
  show host = case host of
    OnSubject → "OnSubject"
    OnObject → "OnObject"
    OnPhraseObject → "OnPhraseObject"

-- | A combination, its analysis, and the labels its drawing must hold.
type Generated =
  { host ∷ Host
  , count ∷ Int
  , shared ∷ Boolean
  , analysis ∷ Analysis
  , conjuncts ∷ Array String
  , joiners ∷ Array String
  }

-- | Every combination of host, conjunct count and shared modifiers.
combinations ∷ Array { host ∷ Host, count ∷ Int, shared ∷ Boolean }
combinations = do
  host ← [ OnSubject, OnObject, OnPhraseObject ]
  count ← [ 2, 3, 4, 5 ]
  shared ← [ false, true ]
  pure { host, count, shared }

-- | One generated analysis for each combination, in order.
genEveryCombination ∷ Gen (Array Generated)
genEveryCombination = traverse genFor combinations

genFor ∷ { host ∷ Host, count ∷ Int, shared ∷ Boolean } → Gen Generated
genFor combination = do
  first ← genLongWord
  rest ← traverse (const genGap) (Array.replicate (combination.count - 1) unit)
  shared ← if combination.shared then genShared else pure []
  host ← genLongWord
  pure (generatedOf combination first rest shared host)

-- | A later conjunct's word and the joiner before it.
genGap ∷ Gen { joiner ∷ Joiner, word ∷ String }
genGap = gapOf <$> genJoiner <*> genLongWord
  where
  gapOf joiner word = { joiner, word }

genJoiner ∷ Gen Joiner
genJoiner = elements
  ( NonEmptyArray.cons' (Conjunction "and")
      [ Conjunction "or", Understood "and" ]
  )

-- | An article, an adjective and a phrase, shared.
genShared ∷ Gen (Array NounModifier)
genShared = sharedOf <$> genLongWord <*> genLongWord
  where
  sharedOf describing object =
    [ Modifier.Article "the"
    , adjective describing
    , onNoun (prepPhrase "of" (phrase object []))
    ]

generatedOf
  ∷ { host ∷ Host, count ∷ Int, shared ∷ Boolean }
  → String
  → Array { joiner ∷ Joiner, word ∷ String }
  → Array NounModifier
  → String
  → Generated
generatedOf combination first rest shared hostWord =
  { host: combination.host
  , count: combination.count
  , shared: combination.shared
  , analysis: analysisFor combination.host apposed
  , conjuncts: Array.cons first (map _.word rest)
  , joiners: map (labelOf <<< _.joiner) rest
  }
  where
  apposed = withCompound appositive (phrase hostWord [])
  appositive = compoundOf (bare first) gaps shared
  gaps = fromMaybe fallback (NonEmptyArray.fromArray (map gapOf rest))
  fallback = NonEmptyArray.singleton
    (gapOf { joiner: Conjunction "and", word: first })
  gapOf gap = { joiner: gap.joiner, item: bare gap.word }

-- | The analysis with the noun phrase given where the host says, its
-- | sentence the tree's written words in order.
analysisFor ∷ Host → NounPhrase → Analysis
analysisFor host apposed =
  { sentence: joinWith " " written <> "."
  , alternatives: NonEmptyArray.singleton (SimpleSentence clause)
  }
  where
  clause = clauseFor host apposed
  written = nominalWords clause.subject <> predicateWords clause.predicate

clauseFor ∷ Host → NounPhrase → Clause
clauseFor host apposed = case host of
  OnSubject → clauseOf apposed Nothing []
  OnObject → clauseOf other (Just apposed) []
  OnPhraseObject → clauseOf other Nothing (inPhrase apposed)
  where
  other = phrase "s" []

-- | The noun phrase as the object of "in", on the verb.
inPhrase ∷ NounPhrase → Array VerbModifier
inPhrase apposed = [ onVerb (prepPhrase "in" apposed) ]

-- | A clause of the subject, the verb "v" with the modifiers given, and
-- | the object, if any.
clauseOf ∷ NounPhrase → Maybe NounPhrase → Array VerbModifier → Clause
clauseOf subject object modifiers =
  { subject: single subject
  , predicate: simplePredicate
      { verb: { words: NonEmptyArray.singleton "v", modifiers }
      , directObject: map single object
      }
  }

bare ∷ String → AppositivePhrase
bare word = { head: Head.Noun word, modifiers: [] }

-- | A joiner's label as a fork writes it (owner decision 8).
labelOf ∷ Joiner → String
labelOf joiner = case joiner of
  Conjunction word → word
  Understood word → "(" <> word <> ")"
