-- | The `conjuncts` form of a nominal or a predicate in JSON v2 (P2-T04
-- | ruling 1): two or more conjuncts, one joiner per gap, each
-- | `{ "conjunction": "and" }` or `{ "understood": "and" }`, an optional
-- | correlative and an optional list of shared modifiers, which, if
-- | written, holds one or more. Each failure names its path. The smart
-- | constructors' refusals (`Domain.Grammar.Coordination`) are reported at
-- | the path they name.
module Format.Analysis.Coordination
  ( Coordination
  , conjunctsKey
  , coordinationKeys
  , isCoordination
  , coordinationFields
  , ownObjectsBesideShared
  , compoundDecoded
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonArray, caseJsonObject, isNull)
import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.FoldableWithIndex (traverseWithIndex_)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant, case_, on)
import Domain.Grammar.Coordination
  ( Coordinated
  , CompoundErrors
  , CompoundFailure(..)
  , Joiner(..)
  , compoundFailurePath
  )
import Foreign.Object (Object)
import Foreign.Object as Object
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Fields
  , andThen
  , arrayOf
  , atField
  , field
  , keyedOf
  , mapDecoder
  , optionalField
  , pathText
  , refusal
  , refuseAt
  , string
  )
import Type.Proxy (Proxy(..))

-- | A coordination's items, joined, and its shared modifiers.
type Coordination a s = { coordinated ∷ Coordinated a, shared ∷ Array s }

-- | A coordination's fields as decoded, before they are joined.
type Found a s =
  { conjuncts ∷ Array a
  , joiners ∷ Array Joiner
  , correlative ∷ Maybe String
  , shared ∷ Array s
  }

-- | The key that makes a nominal or a predicate coordinated.
conjunctsKey ∷ String
conjunctsKey = "conjuncts"

-- | The keys of a coordination of either kind.
coordinationKeys ∷ Array String
coordinationKeys = [ conjunctsKey, "joiners", "correlative", "shared" ]

twoExpected ∷ String
twoExpected = "two conjuncts or more"

sharedExpected ∷ String
sharedExpected = "one shared modifier or more"

-- | `{ "conjunction": word }` or `{ "understood": word }`.
joiner ∷ Decoder Joiner
joiner = keyedOf
  ( NonEmptyArray.cons' (Tuple "conjunction" (mapDecoder Conjunction string))
      [ Tuple "understood" (mapDecoder Understood string) ]
  )
  []

-- | Whether the object is written in the `conjuncts` form.
isCoordination ∷ Fields → Boolean
isCoordination fields = Object.member conjunctsKey fields.object

-- | The coordination's fields: the conjuncts by the item decoder, the
-- | joiners, the counts of both, the correlative and the shared modifiers
-- | by theirs, with every failure kept. The counts are read from the JSON
-- | arrays themselves, so they are refused whatever the items hold (review
-- | round 1, F3).
coordinationFields
  ∷ ∀ a s
  . Decoder a
  → Decoder s
  → Fields
  → Decoded (Coordination a s)
coordinationFields item sharedItem fields = andThen (joinedAt fields) ado
  conjuncts ← field conjunctsKey (arrayOf item) fields
  _ ← maybe (pure unit) (conjunctsCounted fields) conjunctCount
  joiners ← field "joiners" (arrayOf joiner) fields
  _ ← maybe (pure unit) identity
    (joinersCounted fields <$> conjunctCount <*> joinerCount)
  correlative ← optionalField "correlative" string fields
  shared ← sharedField sharedItem fields
  in { conjuncts, joiners, correlative, shared }
  where
  conjunctCount = Array.length <$> itemsOf conjunctsKey fields
  joinerCount = Array.length <$> itemsOf "joiners" fields

-- | Each part's own object refused, at its path, when the predicate has a
-- | shared object; read from the JSON itself, so refused whatever else in
-- | the predicate fails (review round 1, F3). A field written null holds
-- | nothing.
ownObjectsBesideShared ∷ Fields → Decoded Unit
ownObjectsBesideShared fields =
  if holds "sharedObject" fields.object then ownObjectsRefused fields
  else pure unit

-- | The value a smart constructor built, or each of its refusals at the
-- | path it names from the object's own.
compoundDecoded
  ∷ ∀ a. Fields → Either (Variant (CompoundErrors ())) a → Decoded a
compoundDecoded fields = either refused pure
  where
  refused = on (Proxy ∷ Proxy "compoundFailure") refusedAll case_
  refusedAll failures =
    NonEmptyArray.foldl1 keepBoth (map (refusal <<< failureAt fields) failures)
  keepBoth earlier later = earlier <* later

-- | Each part's own object refused, at its path.
ownObjectsRefused ∷ Fields → Decoded Unit
ownObjectsRefused fields = traverseWithIndex_ (ownRefused fields)
  (fromMaybe [] (itemsOf conjunctsKey fields))

-- | A part's own object refused, at its path, if it has one.
ownRefused ∷ Fields → Int → Json → Decoded Unit
ownRefused fields index json =
  when (caseJsonObject false (holds "directObject") json)
    (refusal (failureAt fields (SharedObjectBesideOwn index)))

-- | Whether the object holds the field, written and not null.
holds ∷ String → Object Json → Boolean
holds name object = maybe false (not <<< isNull) (Object.lookup name object)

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
-- | at `joiners`.
joinersCounted ∷ Fields → Int → Int → Decoded Unit
joinersCounted fields count found = when (count >= 1 && found /= gaps)
  ( refuseAt (atField "joiners" fields.path)
      (counting gaps "joiner" <> ", one per gap")
      (counting found "joiner")
  )
  where
  gaps = count - 1

-- | The failure a smart constructor's refusal is reported as.
failureAt ∷ Fields → CompoundFailure → DecodeFailure
failureAt fields failure =
  { path: joinedPath (pathText fields.path) (compoundFailurePath failure)
  , expected: expectedFor failure
  , found: foundFor failure
  }

-- | The items joined by their joiners, one per gap. The counts, checked
-- | from the JSON before this runs, leave no other case; it is refused at
-- | `conjuncts` so that the decoder stays total.
joinedAt ∷ ∀ a s. Fields → Found a s → Decoded (Coordination a s)
joinedAt fields found = maybe unjoined pure (coordinationOf found)
  where
  unjoined = refuseAt (atField conjunctsKey fields.path) twoExpected
    (counting (Array.length found.conjuncts) "conjunct")

-- | The first item and each later one with its joiner, when there is one
-- | joiner per gap.
coordinationOf ∷ ∀ a s. Found a s → Maybe (Coordination a s)
coordinationOf found = do
  { head: first, tail } ← Array.uncons found.conjuncts
  rest ← NonEmptyArray.fromArray (Array.zipWith gap found.joiners tail)
  if Array.length found.joiners == Array.length tail then
    Just (built first rest)
  else Nothing
  where
  gap between item = { joiner: between, item }
  built first rest =
    { coordinated: { first, rest, correlative: found.correlative }
    , shared: found.shared
    }

-- | The shared modifiers: none if left out or null, and one or more if
-- | written.
sharedField ∷ ∀ s. Decoder s → Fields → Decoded (Array s)
sharedField item fields = fromMaybe [] <$> andThen nonEmpty
  (optionalField "shared" (arrayOf item) fields)
  where
  nonEmpty found = case found of
    Just [] → refuseAt (atField "shared" fields.path) sharedExpected
      "an empty array"
    _ → pure found

expectedFor ∷ CompoundFailure → String
expectedFor failure = case failure of
  SharedOnSingle → "shared modifiers only on two conjuncts or more"
  SharedObjectOnSingle → "a shared object only on two parts or more"
  SharedObjectBesideOwn _ → "no object of its own beside the shared object"

foundFor ∷ CompoundFailure → String
foundFor failure = case failure of
  SharedOnSingle → "an array"
  SharedObjectOnSingle → "an object"
  SharedObjectBesideOwn _ → "an object"

-- | A count and its noun: "1 joiner", "0 joiners".
counting ∷ Int → String → String
counting count noun = show count <> " " <> noun <> plural
  where
  plural = if count == 1 then "" else "s"

joinedPath ∷ String → String → String
joinedPath base relative
  | base == "" = relative
  | otherwise = base <> "." <> relative
