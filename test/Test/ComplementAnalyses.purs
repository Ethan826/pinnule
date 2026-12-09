-- | The Phase 3 corpus rows of P3-T01 (`docs/corpus/phase-3.md`, D01 to
-- | D07) built by hand, as each reference file must decode, and the
-- | builders for complements the tests use.
module Test.ComplementAnalyses
  ( complementedOf
  , partWith
  , adjectiveOf
  , nounOf
  , attributesOf
  , oneClause
  , slangIsVulgar
  , lifeOfTheSentence
  , fascinatingAndTreacherous
  , brightAndHot
  , tastesAndSmells
  , victoriaQueen
  , bluntAndCallous
  , reallyInsane
  ) where

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, fromRight')
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Grammar
  ( Analysis
  , ComplementedPart
  , Nominal
  , NounPhrase
  , Predicate
  , Sentence(..)
  , Verb
  , mkComplementedPredicate
  )
import Domain.Grammar.Complement
  ( Attribute(..)
  , Complement(..)
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase
  , NounModifier(..)
  , PrepPhrase(..)
  , singleNominal
  )
import Domain.Grammar.PredicateFailure (PredicateErrors)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Partial.Unsafe (unsafeCrashWith)
import Test.Analyses (adverbPhrase, phrase)
import Test.Compounds (conjunction, coordinatedOf)

-- | The predicate, which the test knows to be valid.
complementedOf
  ∷ Compound ComplementedPart
  → Maybe Nominal
  → Maybe (Compound Attribute)
  → Array VerbModifier
  → Predicate
complementedOf parts sharedObject sharedComplement shared =
  built
    (mkComplementedPredicate { parts, sharedObject, sharedComplement, shared })

partWith ∷ Verb → Maybe Nominal → Maybe Complement → ComplementedPart
partWith verb directObject complement = { verb, directObject, complement }

adjectiveOf ∷ String → Array AdverbPhrase → Attribute
adjectiveOf word modifiers =
  AdjectiveAttribute (AdjectivePhrase { word, modifiers })

nounOf ∷ NounPhrase → Attribute
nounOf = NounAttribute

-- | Attributes joined by "and", each gap the same.
attributesOf ∷ Attribute → Attribute → Compound Attribute
attributesOf first second = coordinatedOf Nothing first
  (NonEmptyArray.singleton (conjunction "and" second))

-- | A one-clause analysis of the sentence.
oneClause ∷ String → NounPhrase → Predicate → Analysis
oneClause sentence subject predicate =
  { sentence
  , alternatives: NonEmptyArray.singleton
      (SimpleSentence { subject: singleNominal subject, predicate })
  }

-- | D01, HL 29.1: "Slang is vulgar."
slangIsVulgar ∷ Analysis
slangIsVulgar = oneClause "Slang is vulgar." (phrase "Slang" [])
  ( onePart (verbOf "is" []) Nothing
      (subjective (Single (adjectiveOf "vulgar" [])))
  )

-- | D02, HL 29.7: "The verb is the life of the sentence."
lifeOfTheSentence ∷ Analysis
lifeOfTheSentence = oneClause "The verb is the life of the sentence."
  (phrase "verb" [ Article "The" ])
  (onePart (verbOf "is" []) Nothing (subjective (Single (nounOf life))))
  where
  life = phrase "life" [ Article "the", Prepositional ofTheSentence ]
  ofTheSentence = PrepPhrase
    { preposition: { word: "of", modifiers: [] }
    , object: singleNominal (phrase "sentence" [ Article "the" ])
    , phraseModifiers: []
    }

-- | D03, HL 29.2: "The sea is fascinating and treacherous."
fascinatingAndTreacherous ∷ Analysis
fascinatingAndTreacherous =
  oneClause "The sea is fascinating and treacherous."
    (phrase "sea" [ Article "The" ])
    ( onePart (verbOf "is" []) Nothing
        ( subjective
            ( attributesOf (adjectiveOf "fascinating" [])
                (adjectiveOf "treacherous" [])
            )
        )
    )

-- | D04, HL 30.2: "The sun shines bright and hot at midday."
brightAndHot ∷ Analysis
brightAndHot = oneClause "The sun shines bright and hot at midday."
  (phrase "sun" [ Article "The" ])
  ( onePart (verbOf "shines" [ atMidday ]) Nothing
      ( subjective
          (attributesOf (adjectiveOf "bright" []) (adjectiveOf "hot" []))
      )
  )
  where
  atMidday = VerbModifier.Prepositional
    ( PrepPhrase
        { preposition: { word: "at", modifiers: [] }
        , object: singleNominal (phrase "midday" [])
        , phraseModifiers: []
        }
    )

-- | D05, HL 30.11: "The apple tastes and smells delicious."
tastesAndSmells ∷ Analysis
tastesAndSmells = oneClause "The apple tastes and smells delicious."
  (phrase "apple" [ Article "The" ])
  (complementedOf parts Nothing (Just (Single (adjectiveOf "delicious" []))) [])
  where
  parts = coordinatedOf Nothing (bare "tastes")
    (NonEmptyArray.singleton (conjunction "and" (bare "smells")))
  bare word = partWith (verbOf word []) Nothing Nothing

-- | D06, HL 31.1: "They made Victoria queen."
victoriaQueen ∷ Analysis
victoriaQueen = oneClause "They made Victoria queen." they
  ( onePart (verbOf "made" []) (Just (singleNominal (phrase "Victoria" [])))
      (Just (Objective (Single (nounOf (phrase "queen" [])))))
  )
  where
  they = { head: Head.Pronoun "They", modifiers: [], appositive: Nothing }

-- | D07, HL 31.10: "Custom renders the feelings blunt and callous."
bluntAndCallous ∷ Analysis
bluntAndCallous = oneClause "Custom renders the feelings blunt and callous."
  (phrase "Custom" [])
  ( onePart (verbOf "renders" [])
      (Just (singleNominal (phrase "feelings" [ Article "the" ])))
      ( Just
          ( Objective
              (attributesOf (adjectiveOf "blunt" []) (adjectiveOf "callous" []))
          )
      )
  )

-- | Not from the corpus: "Critics thought Hamlet not really insane.", an
-- | adjective complement with an adverb that has an adverb of its own.
reallyInsane ∷ Analysis
reallyInsane = oneClause "Critics thought Hamlet not really insane."
  (phrase "Critics" [])
  ( onePart (verbOf "thought" [])
      (Just (singleNominal (phrase "Hamlet" [])))
      ( Just
          ( Objective
              ( Single
                  ( adjectiveOf "insane"
                      [ adverbPhrase "really" [ adverbPhrase "not" [] ] ]
                  )
              )
          )
      )
  )

-- | A predicate of one part.
onePart ∷ Verb → Maybe Nominal → Maybe Complement → Predicate
onePart verb directObject complement = complementedOf
  (Single (partWith verb directObject complement))
  Nothing
  Nothing
  []

subjective ∷ Compound Attribute → Maybe Complement
subjective attributes = Just (Subjective attributes)

verbOf ∷ String → Array VerbModifier → Verb
verbOf word modifiers = { words: NonEmptyArray.singleton word, modifiers }

-- | The value built; a refusal is a mistake in the test.
built ∷ ∀ a. Either (Variant (PredicateErrors ())) a → a
built = fromRight' refusedByMistake
  where
  refusedByMistake _ = unsafeCrashWith "a test built an invalid predicate"
