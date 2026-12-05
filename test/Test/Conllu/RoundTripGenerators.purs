-- | Analyses for the round trip (P2-T06b ruling 4): clauses whose every
-- | coordination the bridge can read back, of every kind ruling 1 names,
-- | with shared and own modifiers before and after, correlatives,
-- | understood joiners, and auxiliaries on a predicate's parts (review 1
-- | F7). Left out is what the bridge cannot represent: a shared article,
-- | an understood joiner whose word is not the list's written one ("and"
-- | when it writes none), an adverb on a preposition, a compound
-- | appositive on a conjunct, a coordination nested in a conjunct or in a
-- | whole-phrase coordination's object, and what P2-T06 refuses. A noun
-- | phrase's modifiers before it come first in its list, as the printer
-- | writes them (`Test.Conllu.Printer`).
module Test.Conllu.RoundTripGenerators (genClause) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Grammar
  ( Clause
  , Predicate
  , PredicatePart
  , mkPredicate
  , simplePredicate
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , Appositive(..)
  , AppositivePhrase
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , mkNominal
  , singleNominal
  )
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Conllu.RoundTripParts
  ( adjectives
  , adverbs
  , auxiliaries
  , articles
  , attributives
  , genCoordinated
  , intensifiers
  , nouns
  , optional
  , phraseAdverbs
  , prepositions
  , upTo
  , verbs
  , whenGen
  )
import Test.QuickCheck.Gen (Gen, elements, frequency)

-- | Whether a noun phrase may hold phrases and an appositive, or is a
-- | phrase's object, which holds neither.
data Reach = Rich | Plain

derive instance Eq Reach

genClause ∷ Gen Clause
genClause = do
  subject ← genNominal Rich
  predicate ← genPredicate
  pure { subject, predicate }

genPredicate ∷ Gen Predicate
genPredicate = frequency
  ( NonEmptyArray.cons' (Tuple 1.0 (simplePredicate <$> genPart true))
      [ Tuple 2.0 genCompoundPredicate ]
  )

genCompoundPredicate ∷ Gen Predicate
genCompoundPredicate = do
  sharesObject ← elements (NonEmptyArray.cons' true [ false ])
  parts ← genCoordinated (genPart (not sharesObject)) true
  sharedObject ← whenGen sharesObject (genNominal Rich)
  before ← upTo 1 genVerbPremodifier
  after ← upTo 1 (VerbModifier.Prepositional <$> (genPhrase unit))
  pure $ either (const (simplePredicate parts.first)) identity
    ( mkPredicate
        { parts: Coordinated parts, sharedObject, shared: before <> after }
    )

genPart ∷ Boolean → Gen PredicatePart
genPart allowsObject = do
  helpers ← upTo 2 (elements auxiliaries)
  word ← elements verbs
  directObject ←
    if allowsObject then optional (genNominal Rich)
    else pure Nothing
  modifiers ← upTo 2 genVerbModifier
  pure
    { verb: { words: NonEmptyArray.snoc' helpers word, modifiers }
    , directObject
    }

genVerbPremodifier ∷ Gen VerbModifier.VerbModifier
genVerbPremodifier = frequency
  ( NonEmptyArray.cons' (Tuple 2.0 (VerbModifier.Adverb <$> genAdverb))
      [ Tuple 1.0 (VerbModifier.Coordinate <$> genCoordinated adverb false) ]
  )
  where
  adverb = VerbModifier.Adverb <$> genAdverb

genVerbModifier ∷ Gen VerbModifier.VerbModifier
genVerbModifier = frequency
  ( NonEmptyArray.cons' (Tuple 2.0 genVerbPremodifier)
      [ Tuple 2.0 (VerbModifier.Prepositional <$> (genPhrase unit))
      , Tuple 1.0 (VerbModifier.Coordinate <$> genCoordinated phrase false)
      ]
  )
  where
  phrase = VerbModifier.Prepositional <$> (genPlainPhrase unit)

-- | A nominal: one noun phrase, or a compound with what it shares.
genNominal ∷ Reach → Gen Nominal
genNominal reach = frequency
  ( NonEmptyArray.cons'
      (Tuple 1.0 (singleNominal <$> genNounPhrase reach true))
      [ Tuple 1.0 (genCompound reach) ]
  )

genCompound ∷ Reach → Gen Nominal
genCompound reach = do
  conjuncts ← genCoordinated (genNounPhrase reach false) true
  before ← upTo 1 genPremodifier
  after ← if reach == Rich then upTo 1 (genPostmodifier unit) else pure []
  pure $ either (const (singleNominal conjuncts.first)) identity
    (mkNominal { conjuncts: Coordinated conjuncts, shared: before <> after })

-- | A noun phrase; a compound appositive only where it is allowed.
genNounPhrase ∷ Reach → Boolean → Gen NounPhrase
genNounPhrase reach compoundAllowed = do
  head ← Noun <$> elements nouns
  article ← optional (Article <$> elements articles)
  before ← upTo 1 genPremodifier
  after ← if reach == Rich then upTo 1 (genPostmodifier unit) else pure []
  appositive ←
    if reach == Rich then genAppositive compoundAllowed
    else pure Nothing
  pure
    { head
    , modifiers: Array.fromFoldable article <> before <> after
    , appositive
    }

genAppositive ∷ Boolean → Gen (Maybe Appositive)
genAppositive compoundAllowed = frequency
  ( NonEmptyArray.cons' (Tuple 3.0 (pure Nothing))
      ( [ Tuple 1.0 (Just <<< SimpleAppositive <$> genAppositivePhrase) ]
          <> if compoundAllowed then [ Tuple 1.0 compound ] else []
      )
  )
  where
  compound = do
    coordinated ← genCoordinated genAppositivePhrase false
    before ← upTo 1 genPremodifier
    after ← upTo 1 (Prepositional <$> (genPlainPhrase unit))
    pure $ Just $ CompoundAppositive
      { first: coordinated.first
      , rest: coordinated.rest
      , shared: before <> after
      }

genAppositivePhrase ∷ Gen AppositivePhrase
genAppositivePhrase = do
  head ← Noun <$> elements nouns
  article ← optional (Article <$> elements articles)
  before ← upTo 1 genPremodifier
  pure { head, modifiers: Array.fromFoldable article <> before }

-- | A noun's modifier before it: an adjective or an attributive noun, or
-- | a coordination of either.
genPremodifier ∷ Gen NounModifier
genPremodifier = frequency
  ( NonEmptyArray.cons' (Tuple 2.0 genAdjective)
      [ Tuple 1.0 genAttributive
      , Tuple 1.0 (Coordinate <$> genCoordinated genAdjective false)
      , Tuple 1.0 (Coordinate <$> genCoordinated genAttributive false)
      ]
  )

-- | A noun's modifier after it: a phrase, or a coordination of phrases.
genPostmodifier ∷ Unit → Gen NounModifier
genPostmodifier _ = frequency
  ( NonEmptyArray.cons' (Tuple 2.0 (Prepositional <$> (genPhrase unit)))
      [ Tuple 1.0 (Coordinate <$> genCoordinated phrase false) ]
  )
  where
  phrase = Prepositional <$> (genPlainPhrase unit)

genAdjective ∷ Gen NounModifier
genAdjective = do
  word ← elements adjectives
  modifiers ← upTo 1 genAdverb
  pure (Adjective (AdjectivePhrase { word, modifiers }))

genAttributive ∷ Gen NounModifier
genAttributive = AttributiveNoun <$> elements attributives

genAdverb ∷ Gen AdverbPhrase
genAdverb = do
  word ← elements adverbs
  modifiers ← upTo 1 (plain <$> elements intensifiers)
  pure (AdverbPhrase { word, modifiers })
  where
  plain word = AdverbPhrase { word, modifiers: [] }

-- | A phrase whose object is a noun phrase or, its preposition lifted, a
-- | compound; perhaps with an adverb of the whole phrase.
genPhrase ∷ Unit → Gen PrepPhrase
genPhrase _ = frequency
  ( NonEmptyArray.cons' (Tuple 2.0 (genPlainPhrase unit))
      [ Tuple 1.0 (phraseWith (genCompound Plain)) ]
  )

-- | A phrase whose object is one noun phrase.
genPlainPhrase ∷ Unit → Gen PrepPhrase
genPlainPhrase _ =
  phraseWith (singleNominal <$> genNounPhrase Plain false)

phraseWith ∷ Gen Nominal → Gen PrepPhrase
phraseWith genObject = do
  word ← elements prepositions
  object ← genObject
  phraseModifiers ← upTo 1 (plainAdverb <$> elements phraseAdverbs)
  pure
    ( PrepPhrase
        { preposition: { word, modifiers: [] }, object, phraseModifiers }
    )
  where
  plainAdverb word = AdverbPhrase { word, modifiers: [] }
