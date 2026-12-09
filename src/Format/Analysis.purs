-- | An analysis decoded from JSON v2 (P2-T01 rulings 1 to 5). The format
-- | mirrors the grammar tree (`Domain.Grammar`) with the code's field
-- | names, and a word's category is its key: `{ "adjective": "cold" }`. A
-- | category is accepted only where the grammar allows it; an adjective
-- | or an adverb may carry adverbs of its own (`Format.Analysis.Modifier`,
-- | P2-T02 ruling 1), and a noun or a verb prepositional phrases, nested
-- | (`Format.Analysis.Nominal`, P2-T03 ruling 1). A nominal and a
-- | predicate may be coordinated (`Format.Analysis.Coordination`, P2-T04
-- | ruling 1), and so may a noun's or a verb's modifiers
-- | (`Format.Analysis.CoordinatedModifiers`, P2-T04b ruling 1). A noun
-- | phrase's head may be a name, its modifiers possessives, and it may
-- | carry an appositive (`Format.Analysis.Head`,
-- | `Format.Analysis.Possessive`, P2-T05 rulings 1, 3 and 4). A field
-- | that holds nothing may be left out, written empty or written null; any
-- | field the format does not know is refused, and a key the format
-- | reserves for a later tranche is refused as not supported yet. A
-- | document without a `format` is format 1, which is no longer read; one
-- | whose `format` is anything else but 2 is not known.
-- | The decoded analysis still goes through `Features.Validate`.
module Format.Analysis
  ( AnalysisErrors
  , decodeAnalysis
  , analysisOf
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonNumber, caseJsonObject)
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Int (toNumber)
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant, inj)
import Domain.Grammar
  ( Analysis
  , Clause
  , ComplementedPart
  , Predicate
  , Sentence(..)
  , Verb
  , mkComplementedPredicate
  )
import Domain.Grammar.Coordination (Compound(..))
import Foreign.Object as Object
import Format.Analysis.Complement
  ( attribute
  , complementOf
  , complementsBesideShared
  , partComplementKeys
  , predicateDecoded
  )
import Format.Analysis.Conjuncts (conjunctsKey)
import Format.Analysis.Coordination
  ( coordinationFields
  , coordinationKeys
  , ownObjectsBesideShared
  )
import Format.Analysis.Modifier (listField)
import Format.Analysis.Nominal (nominal, verbModifier)
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Fields
  , andThen
  , decodeJson
  , field
  , foundOf
  , mapDecoder
  , nonEmptyArrayOf
  , objectOf
  , optionalField
  , parsedText
  , refined
  , string
  , wholeNumber
  )
import Type.Proxy (Proxy(..))

-- | A document that does not decode, with every failure; or one of
-- | format 1, or of another format but 2 with its value as found, which
-- | fails once, at its root (P2-T01 ruling 5; round 2, F2).
type AnalysisErrors r =
  ( undecodableAnalysis ∷ NonEmptyArray DecodeFailure
  , retiredFormat ∷ Unit
  , unknownFormat ∷ String
  | r
  )

-- | The version of the format this module reads.
formatVersion ∷ Int
formatVersion = 2

-- | The version of a document that names none.
retiredVersion ∷ Number
retiredVersion = 1.0

analysis ∷ Decoder Analysis
analysis = objectOf [ "format", "sentence", "alternatives" ] fieldsOf
  where
  fieldsOf fields = ado
    _ ← field "format" version fields
    sentence ← field "sentence" string fields
    alternatives ← field "alternatives" sentences fields
    in { sentence, alternatives }
  sentences = nonEmptyArrayOf "at least one alternative"
    (mapDecoder SimpleSentence clause)

-- | The number 2, and nothing else.
version ∷ Decoder Unit
version = refined (show formatVersion) isCurrent wholeNumber
  where
  isCurrent number
    | number == formatVersion = Just unit
    | otherwise = Nothing

clause ∷ Decoder Clause
clause = objectOf [ "subject", "predicate" ] fieldsOf
  where
  fieldsOf fields = ado
    subject ← field "subject" nominal fields
    predicate ← field "predicate" predicateDecoder fields
    in { subject, predicate }

-- | A verb with its object and complement, or, in the `conjuncts` form, a
-- | coordination of such parts with the object, the complement and the
-- | modifiers they share (P2-T04 ruling 1, P3-T01 ruling 1). Each form
-- | refuses the other's keys as unknown.
predicateDecoder ∷ Decoder Predicate
predicateDecoder = { expected: "an object", decode }
  where
  decode path json = (formOf json).decode path json
  formOf json
    | caseJsonObject false (Object.member conjunctsKey) json =
        coordinatedPredicate
    | otherwise = singlePredicate

-- | One part, checked as a predicate is (P3-T01 ruling 2).
singlePredicate ∷ Decoder Predicate
singlePredicate = objectOf partKeys single
  where
  single fields = andThen (builtSingle fields) (partFields fields)
  builtSingle fields found = predicateDecoded fields
    ( mkComplementedPredicate
        { parts: Single found
        , sharedObject: Nothing
        , sharedComplement: Nothing
        , shared: []
        }
    )

-- | Parts coordinated, with the object, the complement and the modifiers
-- | they share.
coordinatedPredicate ∷ Decoder Predicate
coordinatedPredicate = objectOf
  (coordinationKeys <> [ "sharedObject", "sharedComplement" ])
  coordinationOf
  where
  coordinationOf fields = andThen (built fields) ado
    coordination ← coordinationFields part verbModifier fields
    sharedObject ← optionalField "sharedObject" nominal fields
    sharedComplement ← optionalField "sharedComplement" attribute fields
    _ ← ownObjectsBesideShared fields
    _ ← complementsBesideShared fields
    in { coordination, sharedObject, sharedComplement }
  built fields found = predicateDecoded fields
    ( mkComplementedPredicate
        { parts: Coordinated found.coordination.coordinated
        , sharedObject: found.sharedObject
        , sharedComplement: found.sharedComplement
        , shared: found.coordination.shared
        }
    )

-- | The fields of a predicate part.
partKeys ∷ Array String
partKeys = [ "verb", "directObject" ] <> partComplementKeys

-- | One part of a predicate: a verb, its object and its complement, if
-- | any.
part ∷ Decoder ComplementedPart
part = objectOf partKeys partFields

verbDecoder ∷ Decoder Verb
verbDecoder = objectOf [ "words", "modifiers" ] fieldsOf
  where
  fieldsOf fields = ado
    words ← field "words" (nonEmptyArrayOf "at least one word" string) fields
    modifiers ← listField "modifiers" verbModifier fields
    in { words, modifiers }

-- | The analysis, or every failure in the text; a document of any format
-- | but 2 fails once, at its root, whatever else is wrong with it.
decodeAnalysis ∷ ∀ r. String → Either (Variant (AnalysisErrors r)) Analysis
decodeAnalysis text = lmap refuse (parsedText text) >>= analysisOf

-- | The analysis, or every failure in JSON already parsed, as
-- | `decodeAnalysis` gives them; for a caller that parses the text itself
-- | and keeps the parser's own message (P2-T08 ruling 1; review 2, F3).
analysisOf ∷ ∀ r. Json → Either (Variant (AnalysisErrors r)) Analysis
analysisOf json =
  maybe (lmap refuse (decodeJson analysis json)) Left (versionFailure json)

refuse
  ∷ ∀ r. NonEmptyArray DecodeFailure → Variant (AnalysisErrors r)
refuse failures = inj (Proxy ∷ Proxy "undecodableAnalysis") failures

-- | The one failure of an object whose `format` is not 2: retired when it
-- | is left out or 1 (P2-T01 ruling 5), not known, with its value as
-- | found, otherwise (round 2, F2). Nothing for 2, or for a document that
-- | is not an object.
versionFailure ∷ ∀ r. Json → Maybe (Variant (AnalysisErrors r))
versionFailure = caseJsonObject Nothing (failureOf <<< Object.lookup "format")
  where
  failureOf = maybe (Just retiredFormat) writtenFailure
  writtenFailure written
    | isNumber retiredVersion written = Just retiredFormat
    | isNumber (toNumber formatVersion) written = Nothing
    | otherwise = Just (unknownFormat written)
  isNumber number = caseJsonNumber false (_ == number)
  retiredFormat = inj (Proxy ∷ Proxy "retiredFormat") unit
  unknownFormat = inj (Proxy ∷ Proxy "unknownFormat") <<< foundOf

-- | A part's fields read: its verb, its object and its complement.
partFields ∷ Fields → Decoded ComplementedPart
partFields fields = ado
  verb ← field "verb" verbDecoder fields
  directObject ← optionalField "directObject" nominal fields
  complement ← complementOf fields
  in { verb, directObject, complement }
