-- | Hand-written analyses: the three reference sentences of Phase 1
-- | (notation reference, section 3, examples 1, 9 and 2) and builders for
-- | the variations the tests make of them.
module Test.Analyses
  ( analysisOf
  , clauseOf
  , phrase
  , verb
  , loveConquers
  , clearThinking
  , coldRain
  , fallingIs
  , clearThinkingWith
  , validated
  , invalid
  , mismatchAt
  ) where

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Grammar (Analysis, NounPhrase, Sentence(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (Modifier)
import Domain.Grammar.Modifier as Modifier
import Features.Validate
  ( ValidAnalysis
  , ValidationErrors
  , ValidationFailure(..)
  , validate
  )
import Type.Proxy (Proxy(..))

-- | `validate` with its error row closed, so results compare and print.
validated
  ∷ Analysis → Either (Variant (ValidationErrors ())) ValidAnalysis
validated = validate

-- | The result of `validate` that reports these failures, in this order.
invalid
  ∷ ValidationFailure
  → Array ValidationFailure
  → Either (Variant (ValidationErrors ())) ValidAnalysis
invalid first rest = Left
  (inj (Proxy ∷ Proxy "invalidAnalysis") (NonEmptyArray.cons' first rest))

mismatchAt ∷ Int → Array String → Array String → ValidationFailure
mismatchAt alternative missing surplus =
  WordsMismatch { alternative, missing, surplus }

analysisOf ∷ String → Array Sentence → Sentence → Analysis
analysisOf sentence others first =
  { sentence, alternatives: NonEmptyArray.cons' first others }

-- | A simple clause from its subject, verb, object and predicate modifiers.
clauseOf
  ∷ NounPhrase
  → NonEmptyArray String
  → Maybe NounPhrase
  → Array Modifier
  → Sentence
clauseOf subject verbWords directObject modifiers = SimpleSentence
  { subject
  , predicate: { verb: verbWords, directObject, modifiers }
  }

phrase ∷ String → Array Modifier → NounPhrase
phrase head modifiers = { head: Head.Noun head, modifiers }

verb ∷ String → Array String → NonEmptyArray String
verb = NonEmptyArray.cons'

-- | "Love conquers."
loveConquers ∷ Analysis
loveConquers = analysisOf "Love conquers." []
  (clauseOf (phrase "Love" []) (verb "conquers" []) Nothing [])

-- | "Clear thinking makes clear writing."
clearThinking ∷ Analysis
clearThinking = clearThinkingWith [ Modifier.Adjective "clear" ]

-- | "Clear thinking makes clear writing.", with the given modifiers on
-- | "writing".
clearThinkingWith ∷ Array Modifier → Analysis
clearThinkingWith objectModifiers =
  analysisOf "Clear thinking makes clear writing." []
    ( clauseOf (phrase "thinking" [ Modifier.Adjective "Clear" ])
        (verb "makes" [])
        (Just (phrase "writing" objectModifiers))
        []
    )

-- | "The cold November rain is falling."
coldRain ∷ Analysis
coldRain = analysisOf "The cold November rain is falling." []
  ( clauseOf
      ( phrase "rain"
          [ Modifier.Article "The"
          , Modifier.Adjective "cold"
          , Modifier.Noun "November"
          ]
      )
      (verb "is" [ "falling" ])
      Nothing
      []
  )

-- | "The cold November rain is falling.", with the verb as `falling is`
-- | and the modifiers out of source order.
fallingIs ∷ Analysis
fallingIs = analysisOf "The cold November rain is falling." []
  ( clauseOf
      ( phrase "rain"
          [ Modifier.Noun "November"
          , Modifier.Article "The"
          , Modifier.Adjective "cold"
          ]
      )
      (verb "falling" [ "is" ])
      Nothing
      []
  )
