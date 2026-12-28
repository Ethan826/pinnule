-- | Coordinated modifiers in JSON v2 (P2-T04b ruling 1): under a noun's
-- | or a verb's modifiers, `{ "coordinated": { "conjuncts": [...],
-- | "joiners": [...] } }`, two or more conjuncts and one joiner per gap
-- | (`Format.Analysis.Conjuncts`). Three things are refused at their
-- | path, each with what else fails: an article as a conjunct and a
-- | coordination inside a conjunct, which no printed diagram shows; and a
-- | correlative, which the *Key* prints ("both great and small", p. 104)
-- | but layout does not draw yet.
module Format.Analysis.CoordinatedModifiers
  ( coordinatedKey
  , coordinatedModifiers
  , articleRefused
  , nestedRefused
  ) where

import Prelude

import Data.Argonaut.Core (Json)
import Data.Maybe (Maybe(..))
import Domain.Grammar.Coordination (Coordinated)
import Format.Analysis.Conjuncts
  ( Joined
  , conjunctsKey
  , joinedConjuncts
  , joinersKey
  )
import Format.Json
  ( Decoded
  , Decoder
  , Path
  , foundOf
  , knownOnly
  , mapDecoder
  , objectWith
  , refuseAt
  )

-- | The key of a coordination among a word's modifiers.
coordinatedKey ∷ String
coordinatedKey = "coordinated"

-- | The key a coordination of nominals or predicates has and one of
-- | modifiers refuses.
correlativeKey ∷ String
correlativeKey = "correlative"

articleExpected ∷ String
articleExpected = "no article: an article cannot be coordinated"

nestedExpected ∷ String
nestedExpected = "no coordination: a coordination cannot hold a coordination"

correlativeExpected ∷ String
correlativeExpected =
  "no correlative: a correlative on modifiers is not drawn yet"

-- | The fields a coordination of modifiers holds.
coordinatedFields ∷ Array String
coordinatedFields = [ conjunctsKey, joinersKey ]

-- | An article as a conjunct, refused at its path.
articleRefused ∷ ∀ a. Decoder a
articleRefused = refusing articleExpected

-- | A coordination as a conjunct, refused unread at its path.
nestedRefused ∷ ∀ a. Decoder a
nestedRefused = refusing nestedExpected

-- | The conjuncts, by the item decoder, joined by their joiners, with no
-- | correlative; a correlative and any field but the two refused.
coordinatedModifiers ∷ ∀ a. Decoder a → Decoder (Coordinated a)
coordinatedModifiers item =
  mapDecoder withoutCorrelative (objectWith judged (joinedConjuncts item))

-- | A field of the coordination: its two, a correlative refused as not
-- | drawn, any other as unknown.
judged ∷ Path → String → Json → Decoded Unit
judged path name value
  | name == correlativeKey = correlativeRefused path value
  | otherwise = knownOnly coordinatedFields path name value

-- | A correlative refused at its path, with what is found there.
correlativeRefused ∷ Path → Json → Decoded Unit
correlativeRefused path value =
  refuseAt path correlativeExpected (foundOf value)

-- | Whatever is found, refused as not `expected`.
refusing ∷ ∀ a. String → Decoder a
refusing expected = { expected, decode }
  where
  decode path json = refuseAt path expected (foundOf json)

withoutCorrelative ∷ ∀ a. Joined a → Coordinated a
withoutCorrelative joined =
  { first: joined.first, rest: joined.rest, correlative: Nothing }
