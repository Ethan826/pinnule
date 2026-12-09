-- | A noun phrase, a noun's modifiers and a prepositional phrase in JSON
-- | v2 (P2-T01 rulings 1 to 4, P2-T03 ruling 1). They decode one another
-- | (a phrase's object is a noun phrase, whose modifiers may be phrases),
-- | so they share one module and one count of depth: a noun phrase's
-- | modifiers lie one level below the phrase whose object it is, and a
-- | word's adverbs, a preposition's and a phrase's one level below what
-- | they modify. Deeper than `deepestNesting` a modifier is refused
-- | unread, at its path (P2-T02 R5); nothing inside an object resets the
-- | count. A possessive's levels and an appositive's count as well, a
-- | compound appositive's as a simple one's (P2-T05 ruling 3,
-- | `Format.Analysis.Possessive`, `Format.Analysis.Appositive`; P2-T05b
-- | ruling 5).
module Format.Analysis.Nominal
  ( conjunctAt
  , nominal
  , nounPhraseAt
  , verbModifier
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonObject, isNull)
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , Appositive
  , Nominal
  , NounModifier
  , NounPhrase
  , PrepPhrase(..)
  , mkNominal
  , singleNominal
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Foreign.Object as Object
import Format.Analysis.Appositive (appositiveAt)
import Format.Analysis.Conjuncts (conjunctsKey)
import Format.Analysis.Coordination
  ( compoundDecoded
  , compoundOnConjunct
  , coordinationFields
  , coordinationKeys
  )
import Format.Analysis.CoordinatedModifiers
  ( articleRefused
  , coordinatedKey
  , coordinatedModifiers
  , nestedRefused
  )
import Format.Analysis.Head (headDecoder)
import Format.Analysis.Modifier
  ( adverbModifier
  , listField
  , modifiedWord
  , oneWord
  , tooDeepAt
  )
import Format.Analysis.Possessive (possessiveAt, possessiveRefused)
import Format.Json
  ( Decoded
  , Decoder
  , Fields
  , andThen
  , atField
  , field
  , foundOf
  , keyedOf
  , mapDecoder
  , nullOr
  , objectOf
  , refuseAt
  )

-- | The fields of a phrase.
phraseFields ∷ Array String
phraseFields = [ "preposition", "object", "modifiers" ]

appositiveKey ∷ String
appositiveKey = "appositive"

possessiveKey ∷ String
possessiveKey = "possessive"

-- | A subject's or a direct object's nominal, at the top of the count.
nominal ∷ Decoder Nominal
nominal = nominalAt 0

-- | A verb's modifier, at the top of the count: an adverb, a phrase, or
-- | adverbs and phrases coordinated (P2-T04b ruling 1).
verbModifier ∷ Decoder VerbModifier
verbModifier = keyedOf
  ( NonEmptyArray.snoc verbConjunctChoices
      (Tuple coordinatedKey (mapDecoder VerbModifier.Coordinate coordinated))
  )
  []
  where
  coordinated = coordinatedModifiers verbConjunct
  verbConjunct = keyedOf verbConjunctChoices
    [ Tuple "article" articleRefused
    , Tuple coordinatedKey nestedRefused
    , Tuple possessiveKey possessiveRefused
    ]

-- | What a verb's modifier is, apart from a coordination of them.
verbConjunctChoices ∷ NonEmptyArray (Tuple String (Decoder VerbModifier))
verbConjunctChoices = NonEmptyArray.cons'
  (Tuple "adverb" (mapDecoder VerbModifier.Adverb adverb))
  [ Tuple "phrase" (mapDecoder VerbModifier.Prepositional (phraseAt 0)) ]
  where
  adverb = modifiedWord AdverbPhrase 0

-- | A noun phrase whose modifiers lie `depth` levels down: a conjunct,
-- | never itself compound, and its appositive, if any, whose modifiers
-- | lie one level further down (P2-T05 ruling 3).
nounPhraseAt ∷ Int → Decoder NounPhrase
nounPhraseAt depth = nounPhraseWith appositiveField depth

-- | A conjunct of a fork, `depth` levels down: a noun phrase on which a
-- | compound appositive is refused unread at its path as not drawn yet
-- | (P2-T05b ruling 5), whatever else in the coordination fails (review
-- | F5); `mkNominal` refuses it as well, for analyses built in code.
conjunctAt ∷ Int → Decoder NounPhrase
conjunctAt depth = nounPhraseWith conjunctAppositiveField depth

-- | A nominal whose modifiers lie `depth` levels down: a noun phrase, or,
-- | in the `conjuncts` form, a coordination of noun phrases with the
-- | modifiers they share (P2-T04 ruling 1). Each form refuses the other's
-- | keys as unknown, so a stray `head` beside `conjuncts` is reported with
-- | whatever else fails (P2-T01 follow-up F2).
nominalAt ∷ Int → Decoder Nominal
nominalAt depth = { expected: "an object", decode }
  where
  decode path json = (formOf json).decode path json
  formOf json
    | caseJsonObject false isCoordinationObject json = coordinated
    | otherwise = mapDecoder singleNominal (nounPhraseAt depth)
  isCoordinationObject object = Object.member conjunctsKey object
  coordinated = objectOf coordinationKeys coordinationOf
  coordinationOf fields = andThen (built fields)
    ( coordinationFields (conjunctAt depth) (nounModifierAt depth)
        fields
    )
  built fields { coordinated: conjuncts, shared } = compoundDecoded fields
    (mkNominal { conjuncts: Coordinated conjuncts, shared })

-- | A noun phrase `depth` levels down, its appositive read as given.
nounPhraseWith
  ∷ (Int → Fields → Decoded (Maybe Appositive)) → Int → Decoder NounPhrase
nounPhraseWith appositiveOf depth =
  objectOf [ "head", "modifiers", appositiveKey ] phraseOf
  where
  phraseOf fields = ado
    head ← field "head" headDecoder fields
    modifiers ← listField "modifiers" (nounModifierAt depth) fields
    appositive ← appositiveOf (depth + 1) fields
    in { head, modifiers, appositive }

-- | A conjunct's appositive field: in the `conjuncts` form, refused at
-- | its path; otherwise read as any noun phrase's.
conjunctAppositiveField ∷ Int → Fields → Decoded (Maybe Appositive)
conjunctAppositiveField depth fields =
  maybe (appositiveField depth fields) refused
    (Object.lookup appositiveKey fields.object >>= compoundForm)
  where
  refused json = refuseAt (atField appositiveKey fields.path)
    compoundOnConjunct
    (foundOf json)

-- | The JSON, if it is an object in the `conjuncts` form.
compoundForm ∷ Json → Maybe Json
compoundForm json
  | caseJsonObject false (Object.member conjunctsKey) json = Just json
  | otherwise = Nothing

-- | A noun phrase's appositive field, `depth` levels down, which may be
-- | left out or written null: deeper than the limit, refused unread at
-- | its own path with the limit's wording (P2-T05 review F2), which the
-- | optional field's wording does not replace.
appositiveField ∷ Int → Fields → Decoded (Maybe Appositive)
appositiveField depth fields = maybe (pure Nothing) present
  (Object.lookup appositiveKey fields.object)
  where
  path = atField appositiveKey fields.path
  present json
    | isNull json = pure Nothing
    | otherwise = limited json
  limited = tooDeepAt depth
    (nullOr (appositiveAt nounModifierAt depth))
    path

-- | A noun's modifier `depth` levels down, by its category, or, deeper
-- | than the limit, refused unread: an article, an adjective, an
-- | attributive noun, a phrase, or the last three coordinated, which
-- | stand at the same depth (P2-T04b ruling 1). It, `phraseAt` and
-- | `nominalAt` call one another; each takes its arguments, so the
-- | recursion is between functions, which purs allows.
nounModifierAt ∷ Int → Decoder NounModifier
nounModifierAt depth = keyed { decode = decode }
  where
  decode path json = tooDeepAt depth keyed path json
  keyed = keyedOf
    ( NonEmptyArray.snoc
        ( NonEmptyArray.snoc
            (NonEmptyArray.cons (Tuple "article" article) conjunctChoices)
            (Tuple coordinatedKey (mapDecoder Modifier.Coordinate coordinated))
        )
        (Tuple possessiveKey possessive)
    )
    []
  article = mapDecoder Modifier.Article oneWord
  possessive = mapDecoder Modifier.Possessive (possessiveAt depth)
  conjunctChoices = nounConjunctChoices depth
  coordinated = coordinatedModifiers
    ( keyedOf conjunctChoices
        [ Tuple "article" articleRefused
        , Tuple coordinatedKey nestedRefused
        , Tuple possessiveKey possessiveRefused
        ]
    )

-- | What a noun's modifier `depth` levels down may be as a conjunct: an
-- | adjective, an attributive noun or a phrase.
nounConjunctChoices
  ∷ Int → NonEmptyArray (Tuple String (Decoder NounModifier))
nounConjunctChoices depth = NonEmptyArray.cons' (Tuple "adjective" adjective)
  [ Tuple "noun" attributiveNoun, Tuple "phrase" phrase ]
  where
  adjective = mapDecoder Modifier.Adjective (modifiedWord AdjectivePhrase depth)
  attributiveNoun = mapDecoder Modifier.AttributiveNoun oneWord
  phrase = mapDecoder Modifier.Prepositional (phraseAt depth)

-- | A phrase `depth` levels down: its preposition, which may carry
-- | adverbs, its object and the adverbs of the whole phrase, each one
-- | level further down.
phraseAt ∷ Int → Decoder PrepPhrase
phraseAt depth = objectOf phraseFields fieldsOf
  where
  fieldsOf fields = ado
    preposition ← field "preposition" (modifiedWord identity depth) fields
    object ← field "object" (nominalAt (depth + 1)) fields
    phraseModifiers ← listField "modifiers" (adverbModifier (depth + 1))
      fields
    in PrepPhrase { preposition, object, phraseModifiers }
