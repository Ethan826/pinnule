-- | An analysis decoded from JSON v2 (P2-T01 rulings 1 to 5). The format
-- | mirrors the grammar tree (`Domain.Grammar`) with the code's field
-- | names, and a word's category is its key: `{ "adjective": "cold" }`. A
-- | category is accepted only where the grammar allows it; an adjective
-- | or an adverb may carry adverbs of its own (`Format.Analysis.Modifier`,
-- | P2-T02 ruling 1). A field that
-- | holds nothing may be left out, written empty or written null; any
-- | field the format does not know is refused, and a key the format
-- | reserves for a later tranche is refused as not supported yet. A
-- | document without a `format` is format 1, which is no longer read; one
-- | whose `format` is anything else but 2 is not known.
-- | The decoded analysis still goes through `Features.Validate`.
module Format.Analysis
  ( AnalysisErrors
  , decodeAnalysis
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonNumber, caseJsonObject)
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Int (toNumber)
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant, inj)
import Domain.Grammar
  ( Analysis
  , Clause
  , NounPhrase
  , Predicate
  , Sentence(..)
  , Verb
  )
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Foreign.Object as Object
import Format.Analysis.Later (laterAt, unsupported)
import Format.Analysis.Modifier (listField, nounModifier, verbModifier)
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Fields
  , Path
  , decodeJson
  , field
  , foundOf
  , keyedOf
  , knownOnly
  , mapDecoder
  , nonEmptyArrayOf
  , objectOf
  , objectWith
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

-- | The key that makes a nominal or a predicate coordinated (P2-T04).
conjunctsKey ∷ String
conjunctsKey = "conjuncts"

-- | The other keys of a coordination (P2-T04).
coordinationKeys ∷ Array String
coordinationKeys = [ "joiners", "correlative", "shared" ]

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

-- | A noun phrase; a coordinated nominal is a later tranche's.
nominal ∷ Decoder NounPhrase
nominal = objectWith (judged known later) (unlessCoordinated phraseOf)
  where
  known = [ "head", "modifiers", conjunctsKey ]
  later = [ "appositive" ] <> coordinationKeys
  phraseOf fields = ado
    head ← field "head" headDecoder fields
    modifiers ← listField "modifiers" nounModifier fields
    in { head, modifiers }

-- | A verb and its object; a coordinated predicate is a later tranche's.
predicateDecoder ∷ Decoder Predicate
predicateDecoder = objectWith (judged known coordinationKeys)
  (unlessCoordinated partsOf)
  where
  known = [ "verb", "directObject", conjunctsKey ]
  partsOf fields = ado
    verb ← field "verb" verbDecoder fields
    directObject ← optionalField "directObject" nominal fields
    in { verb, directObject }

verbDecoder ∷ Decoder Verb
verbDecoder = objectOf [ "words", "modifiers" ] fieldsOf
  where
  fieldsOf fields = ado
    words ← field "words" (nonEmptyArrayOf "at least one word" string) fields
    modifiers ← listField "modifiers" verbModifier fields
    in { words, modifiers }

headDecoder ∷ Decoder Head
headDecoder = keyedOf
  ( NonEmptyArray.cons' (Tuple "noun" (mapDecoder Head.Noun string))
      [ Tuple "pronoun" (mapDecoder Head.Pronoun string) ]
  )
  [ Tuple "name" unsupported ]

-- | The analysis, or every failure in the text; a document of any format
-- | but 2 fails once, at its root, whatever else is wrong with it.
decodeAnalysis ∷ ∀ r. String → Either (Variant (AnalysisErrors r)) Analysis
decodeAnalysis text = either refuse versioned (parsedText text)
  where
  versioned json = maybe (either refuse Right (decodeJson analysis json))
    Left
    (versionFailure json)
  refuse failures = Left (inj (Proxy ∷ Proxy "undecodableAnalysis") failures)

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

-- | A field passes if known, is refused as not supported yet if a later
-- | tranche's, and as unknown otherwise.
judged ∷ Array String → Array String → Path → String → Json → Decoded Unit
judged known later path name value
  | Array.elem name later = laterAt path value
  | otherwise = knownOnly known path name value

-- | The object built, unless it holds `conjuncts`: a coordination, which
-- | is refused there as not supported yet.
unlessCoordinated ∷ ∀ a. (Fields → Decoded a) → Fields → Decoded a
unlessCoordinated build fields
  | Object.member conjunctsKey fields.object = coordination fields
  | otherwise = build fields

-- | The `conjuncts` field refused as not supported yet.
coordination ∷ ∀ a. Fields → Decoded a
coordination = field conjunctsKey unsupported
