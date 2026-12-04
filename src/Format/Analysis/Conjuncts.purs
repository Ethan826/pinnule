-- | The conjuncts and joiners of any coordination in JSON v2 (P2-T04
-- | ruling 1, P2-T04b ruling 1): two or more conjuncts, one joiner per
-- | gap, each `{ "conjunction": "and" }` or `{ "understood": "and" }`.
-- | The counts are read from the JSON arrays themselves, so they are
-- | refused whatever the items hold (P2-T04 review round 1, F3), with
-- | every other failure.
module Format.Analysis.Conjuncts
  ( Joined
  , conjunctsKey
  , joinersKey
  , joinedConjuncts
  , itemsOf
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonArray)
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Domain.Grammar.Coordination (Joiner(..))
import Foreign.Object as Object
import Format.Json
  ( Decoded
  , Decoder
  , Fields
  , andThen
  , arrayOf
  , atField
  , field
  , keyedOf
  , mapDecoder
  , refuseAt
  , string
  )

-- | The first item, and each later one with the joiner in the gap
-- | before it.
type Joined a =
  { first ∷ a, rest ∷ NonEmptyArray { joiner ∷ Joiner, item ∷ a } }

-- | The items and joiners as decoded, before they are joined.
type Found a = { conjuncts ∷ Array a, joiners ∷ Array Joiner }

-- | The key that holds a coordination's items.
conjunctsKey ∷ String
conjunctsKey = "conjuncts"

-- | The key that holds a coordination's joiners.
joinersKey ∷ String
joinersKey = "joiners"

twoExpected ∷ String
twoExpected = "two conjuncts or more"

-- | `{ "conjunction": word }` or `{ "understood": word }`.
joiner ∷ Decoder Joiner
joiner = keyedOf
  ( NonEmptyArray.cons' (Tuple "conjunction" (mapDecoder Conjunction string))
      [ Tuple "understood" (mapDecoder Understood string) ]
  )
  []

-- | The conjuncts by the item decoder, the joiners, and the counts of
-- | both, with every failure kept; then the items joined.
joinedConjuncts ∷ ∀ a. Decoder a → Fields → Decoded (Joined a)
joinedConjuncts item fields = andThen (joinedAt fields) ado
  conjuncts ← field conjunctsKey (arrayOf item) fields
  _ ← maybe (pure unit) (conjunctsCounted fields) conjunctCount
  joiners ← field joinersKey (arrayOf joiner) fields
  _ ← maybe (pure unit) identity
    (joinersCounted fields <$> conjunctCount <*> joinerCount)
  in { conjuncts, joiners }
  where
  conjunctCount = Array.length <$> itemsOf conjunctsKey fields
  joinerCount = Array.length <$> itemsOf joinersKey fields

-- | The items of the field, if it holds an array.
itemsOf ∷ String → Fields → Maybe (Array Json)
itemsOf name fields =
  Object.lookup name fields.object >>= caseJsonArray Nothing Just

-- | Fewer than two conjuncts, refused at `conjuncts`.
conjunctsCounted ∷ Fields → Int → Decoded Unit
conjunctsCounted fields count = when (count < 2)
  ( refuseAt (atField conjunctsKey fields.path) twoExpected
      (counting count "conjunct")
  )

-- | Other than one joiner per gap between the conjuncts counted, refused
-- | at `joiners`; no conjunct leaves no gap, so any joiner beside none is
-- | refused with the count (P2-T04b review round 2, F5).
joinersCounted ∷ Fields → Int → Int → Decoded Unit
joinersCounted fields count found = when (found /= gaps)
  ( refuseAt (atField joinersKey fields.path)
      (counting gaps "joiner" <> ", one per gap")
      (counting found "joiner")
  )
  where
  gaps = max 0 (count - 1)

-- | The items joined by their joiners, one per gap. The counts, checked
-- | from the JSON before this runs, leave no other case; it is refused at
-- | `conjuncts` so that the decoder stays total.
joinedAt ∷ ∀ a. Fields → Found a → Decoded (Joined a)
joinedAt fields found = maybe unjoined pure (joinedOf found)
  where
  unjoined = refuseAt (atField conjunctsKey fields.path) twoExpected
    (counting (Array.length found.conjuncts) "conjunct")

-- | The first item and each later one with its joiner, when there is one
-- | joiner per gap.
joinedOf ∷ ∀ a. Found a → Maybe (Joined a)
joinedOf found = do
  { head: first, tail } ← Array.uncons found.conjuncts
  rest ← NonEmptyArray.fromArray (Array.zipWith gap found.joiners tail)
  whenCounted (Array.length found.joiners) (Array.length tail)
    { first, rest }
  where
  gap between item = { joiner: between, item }

-- | The value, if the two counts are equal.
whenCounted ∷ ∀ a. Int → Int → a → Maybe a
whenCounted found expected value =
  if found == expected then Just value else Nothing

-- | A count and its noun: "1 joiner", "0 joiners".
counting ∷ Int → String → String
counting count noun = show count <> " " <> noun <> plural
  where
  plural = if count == 1 then "" else "s"
