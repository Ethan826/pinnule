-- | A noun phrase, a noun's modifiers and a prepositional phrase in JSON
-- | v2 (P2-T01 rulings 1 to 4, P2-T03 ruling 1). They decode one another
-- | (a phrase's object is a noun phrase, whose modifiers may be phrases),
-- | so they share one module and one count of depth: a noun phrase's
-- | modifiers lie one level below the phrase whose object it is, and a
-- | word's adverbs, a preposition's and a phrase's one level below what
-- | they modify. Deeper than `deepestNesting` a modifier is refused
-- | unread, at its path (P2-T02 R5); nothing inside an object resets the
-- | count.
module Format.Analysis.Nominal
  ( nominal
  , verbModifier
  , judged
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonObject)
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Tuple (Tuple(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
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
import Format.Analysis.Conjuncts (conjunctsKey)
import Format.Analysis.Coordination
  ( compoundDecoded
  , coordinationFields
  , coordinationKeys
  )
import Format.Analysis.CoordinatedModifiers
  ( articleRefused
  , coordinatedKey
  , coordinatedModifiers
  , nestedRefused
  )
import Format.Analysis.Later (laterAt, laterKeys, unsupported)
import Format.Analysis.Modifier
  ( adverbModifier
  , listField
  , modifiedWord
  , oneWord
  , tooDeepAt
  )
import Format.Json
  ( Decoded
  , Decoder
  , Path
  , andThen
  , field
  , keyedOf
  , knownOnly
  , mapDecoder
  , objectOf
  , objectWith
  , string
  )

-- | The fields of a phrase.
phraseFields ∷ Array String
phraseFields = [ "preposition", "object", "modifiers" ]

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
    [ Tuple "article" articleRefused, Tuple coordinatedKey nestedRefused ]

-- | What a verb's modifier is, apart from a coordination of them.
verbConjunctChoices ∷ NonEmptyArray (Tuple String (Decoder VerbModifier))
verbConjunctChoices = NonEmptyArray.cons'
  (Tuple "adverb" (mapDecoder VerbModifier.Adverb adverb))
  [ Tuple "phrase" (mapDecoder VerbModifier.Prepositional (phraseAt 0)) ]
  where
  adverb = modifiedWord AdverbPhrase 0

headDecoder ∷ Decoder Head
headDecoder = keyedOf
  ( NonEmptyArray.cons' (Tuple "noun" (mapDecoder Head.Noun string))
      [ Tuple "pronoun" (mapDecoder Head.Pronoun string) ]
  )
  [ Tuple "name" unsupported ]

-- | A field passes if known, is refused as not supported yet if a later
-- | tranche's, and as unknown otherwise.
judged ∷ Array String → Array String → Path → String → Json → Decoded Unit
judged known later path name value
  | Array.elem name later = laterAt path value
  | otherwise = knownOnly known path name value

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
    ( coordinationFields (nounPhraseAt depth) (nounModifierAt depth)
        fields
    )
  built fields { coordinated: conjuncts, shared } = compoundDecoded fields
    (mkNominal { conjuncts: Coordinated conjuncts, shared })

-- | A noun phrase whose modifiers lie `depth` levels down: a conjunct,
-- | never itself compound.
nounPhraseAt ∷ Int → Decoder NounPhrase
nounPhraseAt depth = objectWith (judged known later) phraseOf
  where
  known = [ "head", "modifiers" ]
  later = [ "appositive" ]
  phraseOf fields = ado
    head ← field "head" headDecoder fields
    modifiers ← listField "modifiers" (nounModifierAt depth) fields
    in { head, modifiers }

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
        (NonEmptyArray.cons (Tuple "article" article) conjunctChoices)
        (Tuple coordinatedKey (mapDecoder Modifier.Coordinate coordinated))
    )
    (laterKeys [ "possessive" ])
  article = mapDecoder Modifier.Article oneWord
  conjunctChoices = nounConjunctChoices depth
  coordinated = coordinatedModifiers
    ( keyedOf conjunctChoices
        ( [ Tuple "article" articleRefused
          , Tuple coordinatedKey nestedRefused
          ]
            <> laterKeys [ "possessive" ]
        )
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
