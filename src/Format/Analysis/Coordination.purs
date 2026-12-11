-- | The `conjuncts` form of a nominal or a predicate in JSON v2 (P2-T04
-- | ruling 1): its conjuncts and joiners (`Format.Analysis.Conjuncts`),
-- | an optional correlative and an optional list of shared modifiers,
-- | which, if written, holds one or more. Each failure names its path.
-- | The smart constructors' refusals (`Domain.Grammar.Coordination`) are
-- | reported at the path they name.
module Format.Analysis.Coordination
  ( Coordination
  , coordinationKeys
  , isCoordination
  , coordinationFields
  , ownObjectsBesideShared
  , compoundDecoded
  , failureAt
  , holds
  , joinedPath
  , compoundOnConjunct
  , sharedField
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonObject, isNull)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.FoldableWithIndex (traverseWithIndex_)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Variant (Variant, case_, on)
import Domain.Grammar.Coordination
  ( Coordinated
  , CompoundErrors
  , CompoundFailure(..)
  , compoundFailurePath
  )
import Foreign.Object (Object)
import Foreign.Object as Object
import Format.Analysis.Conjuncts
  ( conjunctsKey
  , itemsOf
  , joinedConjuncts
  , joinersKey
  )
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Fields
  , andThen
  , arrayOf
  , atField
  , optionalField
  , pathText
  , refusal
  , refuseAt
  , string
  )
import Type.Proxy (Proxy(..))

-- | A coordination's items, joined, and its shared modifiers.
type Coordination a s = { coordinated ∷ Coordinated a, shared ∷ Array s }

-- | The keys of a coordination of either kind.
coordinationKeys ∷ Array String
coordinationKeys = [ conjunctsKey, joinersKey, "correlative", "shared" ]

sharedExpected ∷ String
sharedExpected = "one shared modifier or more"

-- | What a compound appositive on a conjunct is refused as (P2-T05b
-- | ruling 5).
compoundOnConjunct ∷ String
compoundOnConjunct = "a simple appositive: a compound appositive on a "
  <> "conjunct is not drawn yet"

-- | Whether the object is written in the `conjuncts` form.
isCoordination ∷ Fields → Boolean
isCoordination fields = Object.member conjunctsKey fields.object

-- | The coordination's fields: the conjuncts by the item decoder, the
-- | joiners, the counts of both, the correlative and the shared modifiers
-- | by theirs, with every failure kept.
coordinationFields
  ∷ ∀ a s
  . Decoder a
  → Decoder s
  → Fields
  → Decoded (Coordination a s)
coordinationFields item sharedItem fields = ado
  joined ← joinedConjuncts item fields
  correlative ← optionalField "correlative" string fields
  shared ← sharedField sharedItem fields
  in
    { coordinated: { first: joined.first, rest: joined.rest, correlative }
    , shared
    }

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

-- | The failure a compound's refusal is reported as, at its path from the
-- | object's own.
failureAt ∷ Fields → CompoundFailure → DecodeFailure
failureAt fields failure =
  { path: joinedPath (pathText fields.path) (compoundFailurePath failure)
  , expected: expectedFor failure
  , found: foundFor failure
  }

-- | A path relative to the object's own, written from the root; the
-- | object's own path alone if the relative one is empty.
joinedPath ∷ String → String → String
joinedPath base relative
  | base == "" = relative
  | relative == "" = base
  | otherwise = base <> "." <> relative

-- | Whether the object holds the field, written and not null.
holds ∷ String → Object Json → Boolean
holds name object = maybe false (not <<< isNull) (Object.lookup name object)

-- | Each part's own object refused, at its path.
ownObjectsRefused ∷ Fields → Decoded Unit
ownObjectsRefused fields = traverseWithIndex_ (ownRefused fields)
  (fromMaybe [] (itemsOf conjunctsKey fields))

-- | A part's own object refused, at its path, if it has one.
ownRefused ∷ Fields → Int → Json → Decoded Unit
ownRefused fields index json =
  when (caseJsonObject false (holds "directObject") json)
    (refusal (failureAt fields (SharedObjectBesideOwn index)))

expectedFor ∷ CompoundFailure → String
expectedFor failure = case failure of
  SharedOnSingle → "shared modifiers only on two conjuncts or more"
  SharedObjectOnSingle → "a shared object only on two parts or more"
  SharedObjectBesideOwn _ → "no object of its own beside the shared object"
  CompoundAppositiveOnConjunct _ → compoundOnConjunct

foundFor ∷ CompoundFailure → String
foundFor failure = case failure of
  SharedOnSingle → "an array"
  SharedObjectOnSingle → "an object"
  SharedObjectBesideOwn _ → "an object"
  CompoundAppositiveOnConjunct _ → "an object"
