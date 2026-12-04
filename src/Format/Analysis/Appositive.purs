-- | An appositive in JSON v2 (P2-T05 ruling 4, P2-T05b ruling 5): a noun
-- | phrase, its head and its modifiers, or, in the `conjuncts` form, two
-- | or more noun phrases with one joiner per gap and the modifiers they
-- | share. What no source draws is refused at its path as not drawn yet,
-- | each with what else fails: an appositive on either form, or on a
-- | conjunct of the compound one, and a correlative in the compound one.
-- | Its noun's modifiers are read by the decoder the caller gives
-- | (`Format.Analysis.Nominal`), `depth` levels down.
module Format.Analysis.Appositive (appositiveAt) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonObject)
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , NounModifier
  )
import Foreign.Object as Object
import Format.Analysis.Conjuncts
  ( conjunctsKey
  , joinedConjuncts
  , joinersKey
  )
import Format.Analysis.Coordination (sharedField)
import Format.Analysis.Head (headDecoder)
import Format.Analysis.Modifier (listField)
import Format.Json
  ( Decoded
  , Decoder
  , Fields
  , Path
  , field
  , foundOf
  , knownOnly
  , mapDecoder
  , objectWith
  , refuseAt
  )

appositiveKey ∷ String
appositiveKey = "appositive"

correlativeKey ∷ String
correlativeKey = "correlative"

-- | The fields of an appositive's noun phrase.
phraseFields ∷ Array String
phraseFields = [ "head", "modifiers" ]

-- | The fields of a compound appositive.
compoundFields ∷ Array String
compoundFields = [ conjunctsKey, joinersKey, "shared" ]

nestedAppositive ∷ String
nestedAppositive =
  "no appositive: an appositive on an appositive is not drawn yet"

onConjunct ∷ String
onConjunct = "no appositive: an appositive on a conjunct of a compound "
  <> "appositive is not drawn yet"

correlativeRefused ∷ String
correlativeRefused = "no correlative: a correlative in a compound "
  <> "appositive is not drawn yet"

-- | An appositive whose modifiers lie `depth` levels down, read by the
-- | decoder given: the `conjuncts` form, if it has that key, or a noun
-- | phrase.
appositiveAt ∷ (Int → Decoder NounModifier) → Int → Decoder Appositive
appositiveAt modifierAt depth = { expected: "an object", decode }
  where
  decode path json = (formOf json).decode path json
  formOf json
    | caseJsonObject false (Object.member conjunctsKey) json =
        compoundAt modifierAt depth
    | otherwise = mapDecoder SimpleAppositive
        (phraseAt nestedAppositive modifierAt depth)

-- | A compound appositive: its conjuncts, each a noun phrase on which an
-- | appositive is refused, its joiners and its shared modifiers.
compoundAt ∷ (Int → Decoder NounModifier) → Int → Decoder Appositive
compoundAt modifierAt depth = objectWith judgedCompound fieldsOf
  where
  conjunct = phraseAt onConjunct modifierAt depth
  fieldsOf fields = ado
    joined ← joinedConjuncts conjunct fields
    shared ← sharedField (modifierAt depth) fields
    in CompoundAppositive { first: joined.first, rest: joined.rest, shared }

-- | A field of a compound appositive: an appositive or a correlative
-- | refused as not drawn, any field not its own as unknown.
judgedCompound ∷ Path → String → Json → Decoded Unit
judgedCompound path name value
  | name == appositiveKey = refuseAt path nestedAppositive (foundOf value)
  | name == correlativeKey = refuseAt path correlativeRefused (foundOf value)
  | otherwise = knownOnly compoundFields path name value

-- | A noun phrase with no appositive of its own, which is refused at its
-- | path as the message says.
phraseAt
  ∷ String → (Int → Decoder NounModifier) → Int → Decoder AppositivePhrase
phraseAt refusal modifierAt depth = objectWith judged fieldsOf
  where
  judged path name value
    | name == appositiveKey = refuseAt path refusal (foundOf value)
    | otherwise = knownOnly phraseFields path name value
  fieldsOf fields = phraseOf modifierAt depth fields

-- | A noun phrase's head and modifiers.
phraseOf
  ∷ (Int → Decoder NounModifier) → Int → Fields → Decoded AppositivePhrase
phraseOf modifierAt depth fields = ado
  head ← field "head" headDecoder fields
  modifiers ← listField "modifiers" (modifierAt depth) fields
  in { head, modifiers }
