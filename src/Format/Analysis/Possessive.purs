-- | A possessive in JSON v2 (P2-T05 ruling 3): under a noun's modifiers,
-- | `{ "possessive": { "head": ..., "modifiers": [...] } }`. Its head is a
-- | noun, a pronoun or a name, as a noun phrase's is; its modifiers are
-- | articles, adjectives, attributive nouns and possessives, each one
-- | level below it, refused unread beyond the depth limit
-- | (`Format.Analysis.Modifier`). What Reed and Kellogg do not draw on a
-- | possessive is refused at its path, each with what else fails: a
-- | phrase or a coordination among its modifiers, an appositive on it,
-- | and a compound possessor, which is refused whole.
module Format.Analysis.Possessive
  ( possessiveAt
  , possessiveRefused
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonObject)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Tuple (Tuple(..))
import Domain.Grammar.Modifier (AdjectivePhrase(..))
import Domain.Grammar.Possessive (Possessive(..), PossessiveModifier(..))
import Foreign.Object as Object
import Format.Analysis.Conjuncts (conjunctsKey)
import Format.Analysis.Head (headDecoder)
import Format.Analysis.Later (refusedAs)
import Format.Analysis.Modifier
  ( listField
  , modifiedWord
  , oneWord
  , tooDeepAt
  )
import Format.Json
  ( Decoded
  , Decoder
  , Path
  , field
  , foundOf
  , keyedOf
  , knownOnly
  , mapDecoder
  , objectWith
  , refuseAt
  )

phraseExpected ∷ String
phraseExpected = "no phrase: a phrase in a possessive is not drawn yet"

coordinationExpected ∷ String
coordinationExpected =
  "no coordination: a coordination in a possessive is not drawn yet"

appositiveExpected ∷ String
appositiveExpected =
  "no appositive: an appositive on a possessive is not drawn yet"

compoundExpected ∷ String
compoundExpected = "one possessor: a compound possessor is not drawn yet"

coordinatedExpected ∷ String
coordinatedExpected =
  "no possessive: a coordinated possessive is not drawn yet"

-- | The fields of a possessive.
possessiveFields ∷ Array String
possessiveFields = [ "head", "modifiers" ]

-- | A possessive as a conjunct of coordinated modifiers, refused at its
-- | path.
possessiveRefused ∷ ∀ a. Decoder a
possessiveRefused = refusedAs coordinatedExpected

-- | A possessive `depth` levels down: its head and its modifiers, each
-- | one level further down; a compound possessor refused whole.
possessiveAt ∷ Int → Decoder Possessive
possessiveAt depth = { expected: "an object", decode }
  where
  decode path json
    | caseJsonObject false (Object.member conjunctsKey) json =
        refuseAt path compoundExpected (foundOf json)
    | otherwise = single.decode path json
  single = objectWith judged fieldsOf
  fieldsOf fields = ado
    head ← field "head" headDecoder fields
    modifiers ← listField "modifiers" (possessiveModifierAt (depth + 1))
      fields
    in Possessive { head, modifiers }

-- | A field of a possessive: its two, an appositive refused as not drawn,
-- | any other as unknown.
judged ∷ Path → String → Json → Decoded Unit
judged path name value
  | name == "appositive" = appositiveRefused path value
  | otherwise = knownOnly possessiveFields path name value

-- | An appositive on a possessive, refused at its path.
appositiveRefused ∷ Path → Json → Decoded Unit
appositiveRefused path value = refuseAt path appositiveExpected (foundOf value)

-- | A possessive's modifier `depth` levels down, by its category, or,
-- | deeper than the limit, refused unread. It and `possessiveAt` call
-- | each other; both take their arguments, so the recursion is between
-- | functions, which purs allows.
possessiveModifierAt ∷ Int → Decoder PossessiveModifier
possessiveModifierAt depth = keyed { decode = decode }
  where
  decode path json = tooDeepAt depth keyed path json
  keyed = keyedOf
    ( NonEmptyArray.cons'
        (Tuple "article" (mapDecoder PossessiveArticle oneWord))
        [ Tuple "adjective" adjective
        , Tuple "noun" (mapDecoder PossessiveNoun oneWord)
        , Tuple "possessive" (mapDecoder NestedPossessive (possessiveAt depth))
        ]
    )
    [ Tuple "phrase" (refusedAs phraseExpected)
    , Tuple "coordinated" (refusedAs coordinationExpected)
    ]
  adjective = mapDecoder PossessiveAdjective
    (modifiedWord AdjectivePhrase depth)
