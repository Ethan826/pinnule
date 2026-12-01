-- | An analysis decoded from JSON (T04 ruling 1). The format mirrors the
-- | grammar tree (`Domain.Grammar`) with the code's field names; a
-- | category is a lowercase string. Every field is required, `modifiers`
-- | may be empty and `directObject` is a noun phrase or null. The decoded
-- | analysis still goes through `Features.Validate`.
module Format.Analysis
  ( AnalysisErrors
  , decodeAnalysis
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant, inj)
import Domain.Grammar
  ( Analysis
  , Clause
  , NounPhrase
  , Predicate
  , Sentence(..)
  )
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (Modifier)
import Domain.Grammar.Modifier as Modifier
import Format.Json
  ( DecodeFailure
  , Decoder
  , arrayOf
  , decodeText
  , field
  , mapDecoder
  , nonEmptyArrayOf
  , nullOr
  , objectOf
  , oneOf
  , string
  )
import Type.Proxy (Proxy(..))

type AnalysisErrors r =
  (undecodableAnalysis ∷ NonEmptyArray DecodeFailure | r)

-- | The categories a head may name, and the words that name them.
headCategories ∷ NonEmptyArray (Tuple String (String → Head))
headCategories = NonEmptyArray.cons' (Tuple "noun" Head.Noun)
  [ Tuple "pronoun" Head.Pronoun ]

-- | The categories a modifier may name.
modifierCategories ∷ NonEmptyArray (Tuple String (String → Modifier))
modifierCategories = NonEmptyArray.cons' (Tuple "article" Modifier.Article)
  [ Tuple "adjective" Modifier.Adjective
  , Tuple "noun" Modifier.Noun
  , Tuple "adverb" Modifier.Adverb
  ]

analysis ∷ Decoder Analysis
analysis = objectOf [ "sentence", "alternatives" ] fieldsOf
  where
  fieldsOf fields = ado
    sentence ← field "sentence" string fields
    alternatives ← field "alternatives" sentences fields
    in { sentence, alternatives }
  sentences = nonEmptyArrayOf "at least one alternative"
    (mapDecoder SimpleSentence clause)

clause ∷ Decoder Clause
clause = objectOf [ "subject", "predicate" ] fieldsOf
  where
  fieldsOf fields = ado
    subject ← field "subject" nounPhrase fields
    predicate ← field "predicate" predicateDecoder fields
    in { subject, predicate }

predicateDecoder ∷ Decoder Predicate
predicateDecoder = objectOf [ "verb", "modifiers", "directObject" ] fieldsOf
  where
  fieldsOf fields = ado
    verb ← field "verb" (nonEmptyArrayOf "at least one word" string) fields
    modifiers ← field "modifiers" (arrayOf modifier) fields
    directObject ← field "directObject" (nullOr nounPhrase) fields
    in { verb, modifiers, directObject }

nounPhrase ∷ Decoder NounPhrase
nounPhrase = objectOf [ "head", "modifiers" ] fieldsOf
  where
  fieldsOf fields = ado
    head ← field "head" (word headCategories) fields
    modifiers ← field "modifiers" (arrayOf modifier) fields
    in { head, modifiers }

modifier ∷ Decoder Modifier
modifier = word modifierCategories

-- | The analysis, or every failure in the text.
decodeAnalysis ∷ ∀ r. String → Either (Variant (AnalysisErrors r)) Analysis
decodeAnalysis text = either refuse Right (decodeText analysis text)
  where
  refuse failures = Left (inj (Proxy ∷ Proxy "undecodableAnalysis") failures)

-- | A word and its category, as the constructor the category names.
word ∷ ∀ a. NonEmptyArray (Tuple String (String → a)) → Decoder a
word categories = objectOf [ "word", "category" ] fieldsOf
  where
  fieldsOf fields = ado
    written ← field "word" string fields
    category ← field "category" (oneOf categories) fields
    in category written
