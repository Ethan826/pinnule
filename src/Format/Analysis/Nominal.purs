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
  , unlessCoordinated
  , coordinationKeys
  , conjunctsKey
  ) where

import Prelude

import Data.Argonaut.Core (Json)
import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Tuple (Tuple(..))
import Domain.Grammar (NounPhrase)
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier
  , PrepPhrase(..)
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Foreign.Object as Object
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
  , Fields
  , Path
  , field
  , keyedOf
  , knownOnly
  , mapDecoder
  , objectOf
  , objectWith
  , string
  )

-- | The key that makes a nominal or a predicate coordinated (P2-T04).
conjunctsKey ∷ String
conjunctsKey = "conjuncts"

-- | The other keys of a coordination (P2-T04).
coordinationKeys ∷ Array String
coordinationKeys = [ "joiners", "correlative", "shared" ]

-- | The fields of a phrase.
phraseFields ∷ Array String
phraseFields = [ "preposition", "object", "modifiers" ]

-- | A subject's or a direct object's noun phrase, at the top of the count.
nominal ∷ Decoder NounPhrase
nominal = nominalAt 0

-- | A verb's modifier, at the top of the count.
verbModifier ∷ Decoder VerbModifier
verbModifier = keyedOf
  ( NonEmptyArray.cons'
      (Tuple "adverb" (mapDecoder VerbModifier.Adverb adverb))
      [ Tuple "phrase" (mapDecoder VerbModifier.Prepositional (phraseAt 0)) ]
  )
  (laterKeys [ "coordinated" ])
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

-- | The object built, unless it holds `conjuncts`: a coordination, which
-- | is refused there as not supported yet.
unlessCoordinated ∷ ∀ a. (Fields → Decoded a) → Fields → Decoded a
unlessCoordinated build fields
  | Object.member conjunctsKey fields.object = coordination fields
  | otherwise = build fields

-- | The `conjuncts` field refused as not supported yet.
coordination ∷ ∀ a. Fields → Decoded a
coordination = field conjunctsKey unsupported

-- | A noun phrase whose modifiers lie `depth` levels down; a coordinated
-- | nominal is a later tranche's.
nominalAt ∷ Int → Decoder NounPhrase
nominalAt depth = objectWith (judged known later) (unlessCoordinated phraseOf)
  where
  known = [ "head", "modifiers", conjunctsKey ]
  later = [ "appositive" ] <> coordinationKeys
  phraseOf fields = ado
    head ← field "head" headDecoder fields
    modifiers ← listField "modifiers" (nounModifierAt depth) fields
    in { head, modifiers }

-- | A noun's modifier `depth` levels down, by its category, or, deeper
-- | than the limit, refused unread. It, `phraseAt` and `nominalAt` call
-- | one another; each takes its arguments, so the recursion is between
-- | functions, which purs allows.
nounModifierAt ∷ Int → Decoder NounModifier
nounModifierAt depth = keyed { decode = decode }
  where
  decode path json = tooDeepAt depth keyed path json
  keyed = keyedOf
    ( NonEmptyArray.cons' (Tuple "article" article)
        [ Tuple "adjective" adjective
        , Tuple "noun" attributiveNoun
        , Tuple "phrase" phrase
        ]
    )
    (laterKeys [ "possessive", "coordinated" ])
  article = mapDecoder Modifier.Article oneWord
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
