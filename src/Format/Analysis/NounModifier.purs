-- | A noun's modifier, a verb's modifier and a prepositional phrase in
-- | JSON v2 (P2-T01 rulings 1 to 4, P2-T03 ruling 1, P2-T04b ruling 1,
-- | P3-T02b ruling 2), each `depth` levels down (`Format.Analysis.Modifier`
-- | counts them), refused unread deeper than the limit. A phrase's object
-- | is a nominal, and a relative clause a clause, each read as the scope
-- | says (`Format.Analysis.Scope`), so this module and
-- | `Format.Analysis.Nominal` need not import each other. A relative
-- | clause among a noun's modifiers is admitted or refused as the clause
-- | rule given says; as an item of coordinated modifiers it is refused
-- | (G1, ruling 3), and a relative word inside such an item is read in
-- | the joined scope, which refuses it (owner ruling R9).
module Format.Analysis.NounModifier
  ( nounModifierAt
  , verbModifierAt
  , phraseAt
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Data.Tuple (Tuple(..))
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier
  , PrepPhrase(..)
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.RelativeWording (joinedClauses)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Format.Analysis.CoordinatedModifiers
  ( articleRefused
  , coordinatedKey
  , coordinatedModifiers
  , nestedRefused
  )
import Format.Analysis.Modifier
  ( adverbModifier
  , listField
  , modifiedWord
  , oneWord
  , tooDeepAt
  )
import Format.Analysis.Possessive (possessiveAt, possessiveRefused)
import Format.Analysis.Relative
  ( refusing
  , relativeClauseKey
  , relativeKey
  , relativeModifier
  )
import Format.Analysis.Scope (ClauseRule(..), Scope, joined, nominalIn)
import Format.Json (Decoder, field, keyedOf, mapDecoder, objectOf)

-- | The fields of a phrase.
phraseFields ∷ Array String
phraseFields = [ "preposition", "object", "modifiers" ]

possessiveKey ∷ String
possessiveKey = "possessive"

-- | A noun's modifier `depth` levels down, by its category, or, deeper
-- | than the limit, refused unread: an article, an adjective, an
-- | attributive noun, a phrase, the last three coordinated, which stand
-- | at the same depth (P2-T04b ruling 1), a possessive, or a relative
-- | clause, as the rule says.
nounModifierAt ∷ Scope → ClauseRule → Int → Decoder NounModifier
nounModifierAt scope rule depth = keyed { decode = decode }
  where
  decode path json = tooDeepAt depth keyed path json
  keyed = keyedOf
    ( NonEmptyArray.cons (Tuple "article" article) conjunctChoices
        <> NonEmptyArray.cons'
          (Tuple coordinatedKey (mapDecoder Modifier.Coordinate coordinated))
          [ Tuple possessiveKey possessive
          , Tuple relativeClauseKey (clauseUnder scope rule depth)
          , Tuple relativeKey whose
          ]
    )
    []
  article = mapDecoder Modifier.Article oneWord
  possessive = mapDecoder Modifier.Possessive
    (possessiveAt scope.around depth)
  whose = relativeModifier Modifier.RelativePossessive scope.whose
  conjunctChoices = nounConjunctChoices scope depth
  coordinated = coordinatedModifiers
    ( keyedOf (nounConjunctChoices (joined scope) depth)
        [ Tuple "article" articleRefused
        , Tuple coordinatedKey nestedRefused
        , Tuple possessiveKey possessiveRefused
        , Tuple relativeClauseKey (refusing joinedClauses)
        , Tuple relativeKey
            (relativeModifier Modifier.RelativePossessive (joined scope).whose)
        ]
    )

-- | A verb's modifier `depth` levels down, or, deeper than the limit,
-- | refused unread at its own path, as a noun's is (P3-T02b correction 5,
-- | F2: a relative clause's verb modifiers lie one level below its
-- | noun's modifier): an adverb, a phrase, or adverbs and phrases
-- | coordinated (P2-T04b ruling 1), among which a relative clause is
-- | refused as joined, as among a noun's (P3-T02b ruling 3, correction 3,
-- | F5).
verbModifierAt ∷ Scope → Int → Decoder VerbModifier
verbModifierAt scope depth = keyed { decode = decode }
  where
  decode path json = tooDeepAt depth keyed path json
  keyed = keyedOf
    ( choices
        <> NonEmptyArray.cons'
          ( Tuple coordinatedKey
              (mapDecoder VerbModifier.Coordinate coordinated)
          )
          [ Tuple relativeKey adverb ]
    )
    []
  choices = verbConjunctChoices scope depth
  adverb = relativeModifier VerbModifier.RelativeAdverb scope.adverb
  coordinated = coordinatedModifiers
    ( keyedOf (verbConjunctChoices (joined scope) depth)
        [ Tuple "article" articleRefused
        , Tuple coordinatedKey nestedRefused
        , Tuple possessiveKey possessiveRefused
        , Tuple relativeClauseKey (refusing joinedClauses)
        , Tuple relativeKey
            (relativeModifier VerbModifier.RelativeAdverb (joined scope).adverb)
        ]
    )

-- | A phrase `depth` levels down: its preposition, which may carry
-- | adverbs, its object and the adverbs of the whole phrase, each one
-- | level further down.
phraseAt ∷ Scope → Int → Decoder PrepPhrase
phraseAt scope depth = objectOf phraseFields fieldsOf
  where
  fieldsOf fields = ado
    preposition ← field "preposition" (modifiedWord identity depth) fields
    object ← field "object" (nominalIn scope (depth + 1)) fields
    phraseModifiers ← listField "modifiers" (adverbModifier (depth + 1))
      fields
    in PrepPhrase { preposition, object, phraseModifiers }

-- | A relative clause among a noun's modifiers, read as the scope reads
-- | one, or refused unread with the rule's message.
clauseUnder ∷ Scope → ClauseRule → Int → Decoder NounModifier
clauseUnder scope (ClauseRule refusal) depth =
  maybe (mapDecoder Modifier.RelativeClause (scope.clause depth)) refusing
    refusal

-- | What a noun's modifier `depth` levels down may be as a conjunct: an
-- | adjective, an attributive noun or a phrase.
nounConjunctChoices
  ∷ Scope → Int → NonEmptyArray (Tuple String (Decoder NounModifier))
nounConjunctChoices scope depth = NonEmptyArray.cons'
  (Tuple "adjective" adjective)
  [ Tuple "noun" attributiveNoun, Tuple "phrase" phrase ]
  where
  adjective = mapDecoder Modifier.Adjective (modifiedWord AdjectivePhrase depth)
  attributiveNoun = mapDecoder Modifier.AttributiveNoun oneWord
  phrase = mapDecoder Modifier.Prepositional (phraseAt scope depth)

-- | What a verb's modifier `depth` levels down is, apart from a
-- | coordination of them.
verbConjunctChoices
  ∷ Scope → Int → NonEmptyArray (Tuple String (Decoder VerbModifier))
verbConjunctChoices scope depth = NonEmptyArray.cons'
  (Tuple "adverb" (mapDecoder VerbModifier.Adverb adverb))
  [ Tuple "phrase"
      (mapDecoder VerbModifier.Prepositional (phraseAt scope depth))
  ]
  where
  adverb = modifiedWord AdverbPhrase depth
