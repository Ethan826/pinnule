-- | Complements in JSON v2 (P3-T01 rulings 1 and 2). An attribute is a
-- | noun phrase, written as a direct object is, `{ "head": … }`; an
-- | adjective, `{ "adjective": "vulgar" }` or the word object with its
-- | adverbs (P2-T02 ruling 1); or a compound of these in the `conjuncts`
-- | form, with P2-T04's joiners and an optional correlative. Its levels
-- | count from the top, as a subject's do (`Format.Analysis.Nominal`). A
-- | phrase as an attribute is refused by name, at its path. A part's two
-- | complement fields are read into one complement, both at once refused
-- | at the subjective one; the smart constructor's refusals
-- | (`Domain.Grammar.PredicateFailure`) are reported at the path each
-- | names.
module Format.Analysis.Complement
  ( partComplementKeys
  , attribute
  , complementOf
  , complementsBesideShared
  , predicateDecoded
  ) where

import Prelude

import Data.Argonaut.Core (caseJsonObject)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.Foldable (any, traverse_)
import Data.FoldableWithIndex (traverseWithIndex_)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant, case_, on)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), CompoundFailure)
import Domain.Grammar.Modifier (AdjectivePhrase(..), NounPhrase)
import Domain.Grammar.PredicateFailure
  ( PredicateErrors
  , PredicateFailure(..)
  , predicateFailurePath
  )
import Foreign.Object as Object
import Format.Analysis.Conjuncts
  ( conjunctsKey
  , itemsOf
  , joinedConjuncts
  , joinersKey
  )
import Format.Analysis.Coordination (failureAt, holds, joinedPath)
import Format.Analysis.Later (refusedAs)
import Format.Analysis.Modifier (modifiedWord)
import Format.Analysis.Nominal (conjunctAt, nounPhraseAt)
import Format.Analysis.Scope (Scope)
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Fields
  , andThen
  , atField
  , keyedOf
  , mapDecoder
  , objectOf
  , optionalField
  , pathText
  , refusal
  , refuseAt
  , string
  )
import Type.Proxy (Proxy(..))

subjectiveKey ∷ String
subjectiveKey = "subjectiveComplement"

objectiveKey ∷ String
objectiveKey = "objectiveComplement"

sharedComplementKey ∷ String
sharedComplementKey = "sharedComplement"

-- | The complement fields of a predicate part.
partComplementKeys ∷ Array String
partComplementKeys = [ subjectiveKey, objectiveKey ]

-- | What a phrase as an attribute is refused as (owner ruling on the
-- | corpus's open item 1, 2026-12-06).
phraseRefused ∷ String
phraseRefused = "a phrase as complement is not drawn yet"

takesNoObject ∷ String
takesNoObject = "a subjective complement takes no object"

-- | An attribute, or a compound of attributes in the `conjuncts` form,
-- | its levels counted from the clause's (`depth`), whose noun phrases are
-- | read as a compound object's conjuncts are: a compound appositive on
-- | one is refused at its path (P2-T05b ruling 5).
attribute ∷ Scope → Int → Decoder (Compound Attribute)
attribute scope depth = { expected: "an object", decode }
  where
  decode path json = (formOf json).decode path json
  formOf json
    | caseJsonObject false (Object.member conjunctsKey) json = coordinated
    | otherwise = mapDecoder Single single
  single = attributeItem depth (nounPhraseAt scope depth)
  conjunct = attributeItem depth (conjunctAt scope depth)
  coordinated = objectOf [ conjunctsKey, joinersKey, "correlative" ]
    coordinationOf
  coordinationOf fields = ado
    joined ← joinedConjuncts conjunct fields
    correlative ← optionalField "correlative" string fields
    in Coordinated { first: joined.first, rest: joined.rest, correlative }

-- | The part's complement, from its two fields: none, either one, and
-- | both refused at the subjective one, once, after the fields' own
-- | failures, when both are written and not null, whether or not each
-- | decodes (P3-T01b's Codex gate, F1).
complementOf ∷ Scope → Int → Fields → Decoded (Maybe Complement)
complementOf scope depth fields =
  if holdsBoth then read *> bothRefused else andThen chosen read
  where
  read = ado
    subjective ← optionalField subjectiveKey (attribute scope depth) fields
    objective ← optionalField objectiveKey (attribute scope depth) fields
    in { subjective, objective }
  holdsBoth = holds subjectiveKey fields.object
    && holds objectiveKey fields.object
  bothRefused = refuseAt (atField subjectiveKey fields.path) takesNoObject
    "an object"
  chosen { subjective, objective } = case subjective, objective of
    Just _, Just _ → bothRefused
    Just attributes, Nothing → chosenAs Subjective attributes
    Nothing, Just attributes → chosenAs Objective attributes
    Nothing, Nothing → pure Nothing
  chosenAs kind attributes = pure (Just (kind attributes))

-- | Each part's complement and the shared complement refused beside a
-- | shared object, read from the JSON itself when some part's own object
-- | is refused there too: that refusal (`ownObjectsBesideShared`) keeps
-- | the smart constructor from running, which would otherwise report
-- | these, so every failure is still reported (P2-T04 ruling 2;
-- | correction 2, F3; P3-T01b ruling 4). A field written null holds
-- | nothing.
complementsBesideShared ∷ Fields → Decoded Unit
complementsBesideShared fields = when ownObjectRefused
  (traverseWithIndex_ partRefused items *> sharedRefused)
  where
  ownObjectRefused = holds "sharedObject" fields.object
    && any (holdsIn "directObject") items
  items = fromMaybe [] (itemsOf conjunctsKey fields)
  holdsIn name = caseJsonObject false (holds name)
  partRefused index json =
    traverse_ refusedAs (partBesideSharedObject index (heldBy json))
  heldBy json name = holdsIn name json
  sharedRefused = when (holds sharedComplementKey fields.object)
    (refusedAs SharedComplementBesideSharedObject)
  refusedAs failure = refusal (complementFailureAt fields failure)

-- | The value a smart constructor built, or each of its refusals at the
-- | path it names from the predicate's own.
predicateDecoded
  ∷ ∀ a. Fields → Either (Variant (PredicateErrors ())) a → Decoded a
predicateDecoded fields = either refused pure
  where
  refused = on (Proxy ∷ Proxy "predicateFailure") refusedAll case_
  refusedAll failures = NonEmptyArray.foldl1 keepBoth
    (map (refusal <<< predicateFailureAt fields) failures)
  keepBoth earlier later = earlier <* later

-- | The failure a predicate's refusal is reported as.
predicateFailureAt ∷ Fields → PredicateFailure → DecodeFailure
predicateFailureAt fields failure = case failure of
  CompoundRefused refused → failureAt fields refused
  AttributeRefused _ refused → attributeFailureAt fields failure refused
  _ → complementFailureAt fields failure

-- | An attribute's refusal, in a compound's wording (P2-T05b ruling 5),
-- | at its path inside the complement.
attributeFailureAt
  ∷ Fields → PredicateFailure → CompoundFailure → DecodeFailure
attributeFailureAt fields failure refused =
  (failureAt fields refused) { path = failurePath fields failure }

-- | A complement's refusal, at its path from the predicate's own.
complementFailureAt ∷ Fields → PredicateFailure → DecodeFailure
complementFailureAt fields failure =
  { path: failurePath fields failure
  , expected: expectedFor fields failure
  , found: "an object"
  }

-- | The refusal's path from the root, through the predicate's own.
failurePath ∷ Fields → PredicateFailure → String
failurePath fields failure =
  joinedPath (pathText fields.path) (predicateFailurePath failure)

-- | What the refusal expected: a compound's in its own wording
-- | (`Format.Analysis.Coordination`), a complement's in ruling 2's.
expectedFor ∷ Fields → PredicateFailure → String
expectedFor fields failure = case failure of
  CompoundRefused refused → compoundExpected fields refused
  ObjectiveWithoutObject _ → "an objective complement needs a direct object"
  SubjectiveBesideObject _ → takesNoObject
  SubjectiveBesideShared _ → ownBesideShared
  ObjectiveBesideShared _ → ownBesideShared
  ObjectBesideSharedComplement _ → takesNoObject
  ObjectiveOnSharedObject _ →
    "an objective complement on a shared object is not drawn yet"
  SharedComplementOnSingle → "a shared complement only on two parts or more"
  SharedComplementBesideSharedObject →
    "no shared complement beside the shared object"
  AttributeRefused _ refused → compoundExpected fields refused
  where
  ownBesideShared = "no complement of its own beside the shared complement"

-- | What a compound's refusal expected, in its own wording.
compoundExpected ∷ Fields → CompoundFailure → String
compoundExpected fields refused = (failureAt fields refused).expected

-- | One attribute `depth` levels down: a noun phrase, by the reader
-- | given, an adjective, or a phrase, refused.
attributeItem ∷ Int → Decoder NounPhrase → Decoder Attribute
attributeItem depth nounPhrase = { expected: "an object", decode }
  where
  decode path json = (formOf json).decode path json
  formOf json
    | caseJsonObject false (Object.member "head") json = nounAttribute
    | otherwise = keyed
  nounAttribute = mapDecoder NounAttribute nounPhrase
  keyed = keyedOf (NonEmptyArray.singleton (Tuple "adjective" adjective))
    [ Tuple "phrase" (refusedAs phraseRefused) ]
  adjective = mapDecoder AdjectiveAttribute
    (modifiedWord AdjectivePhrase depth)

-- | What the smart constructor refuses of a part's complements beside a
-- | shared object, given which of the part's fields it holds: an
-- | objective complement, and a subjective one, unless the part holds
-- | both, which `complementOf` already refuses at the subjective one.
partBesideSharedObject ∷ Int → (String → Boolean) → Array PredicateFailure
partBesideSharedObject index holdsField = subjective <> objective
  where
  at = Just index
  subjective
    | subjectiveAlone holdsField = [ SubjectiveBesideObject at ]
    | otherwise = []
  objective
    | holdsField objectiveKey = [ ObjectiveOnSharedObject index ]
    | otherwise = []

-- | Whether a part holds a subjective complement and no objective one.
subjectiveAlone ∷ (String → Boolean) → Boolean
subjectiveAlone holdsField =
  holdsField subjectiveKey && not (holdsField objectiveKey)
