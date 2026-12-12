-- | A clause in JSON v2, the sentence's or a relative clause's, its
-- | subject and its predicate (P2-T01, P2-T04, P3-T01, P3-T02b). A
-- | relative clause's levels lie one below the modifier that holds it,
-- | and inside it a relative word is admitted (`Format.Analysis.Scope`);
-- | its relative words are counted as its decoders read them, every
-- | failure beside the count's kept (`Format.Analysis.Relative`), and the
-- | smart constructor checks it again (`Domain.Grammar.Relative`), each
-- | of its refusals reported at the path it names.
module Format.Analysis.Clause (sentenceClause) where

import Prelude

import Data.Argonaut.Core (caseJsonObject)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, case_, on)
import Domain.Grammar
  ( Clause
  , ComplementedPart
  , Predicate
  , Verb
  , mkComplementedPredicate
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , RelativeFailure(..)
  , mkRelativeClause
  , relativeFailurePath
  )
import Domain.Grammar.RelativeWording
  ( adverbOnCompound
  , belongsInClause
  , clauseHere
  , hasOneRelative
  , needsOneRelative
  , relativeWordHere
  , relativeWordCompound
  , relativeWordJoined
  , understoodHere
  , whoseHere
  , writeWhose
  )
import Foreign.Object as Object
import Format.Analysis.Complement
  ( attribute
  , complementOf
  , complementsBesideShared
  , partComplementKeys
  , predicateDecoded
  )
import Format.Analysis.Conjuncts (conjunctsKey, joinedConjuncts)
import Format.Analysis.Coordination
  ( coordinationKeys
  , joinedPath
  , ownObjectsBesideShared
  , sharedField
  )
import Format.Analysis.Modifier (listField)
import Format.Analysis.Nominal (nominalAt)
import Format.Analysis.NounModifier (verbModifierAt)
import Format.Analysis.Relative (counted)
import Format.Analysis.Scope
  ( Refusals
  , Scope
  , alike
  , onCompoundPredicate
  , whoseElsewhere
  )
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Fields
  , Path
  , andThen
  , field
  , nonEmptyArrayOf
  , objectOf
  , optionalField
  , pathText
  , refusal
  , settled
  , string
  )
import Type.Proxy (Proxy(..))

-- | The fields of a predicate part.
partKeys ∷ Array String
partKeys = [ "verb", "directObject" ] <> partComplementKeys

-- | The sentence's own clause, at the top of the count, where no
-- | relative word is admitted.
sentenceClause ∷ Decoder Clause
sentenceClause = clauseAt (scopeOf (alike (Just belongsInClause))) 0

-- | How a noun's decoders read where a relative word is refused with the
-- | messages given, or admitted, as inside a relative clause.
scopeOf ∷ Refusals → Scope
scopeOf refusals = whoseElsewhere
  { relative: refusals.relative
  , around: refusals.around
  , whose: refusals.around
  , adverb: refusals.around
  , clause: relativeClauseAt
  , nominal: nominalWith
  }
  where
  nominalWith refused depth = nominalAt (scopeOf refused) depth

-- | A clause whose parts' levels count from `depth`: its own subject's
-- | modifiers admit a relative possessive, and its own verb's a relative
-- | adverb, where the scope admits a relative word (P3-T02c ruling 3).
clauseAt ∷ Scope → Int → Decoder Clause
clauseAt scope depth = objectOf [ "subject", "predicate" ] fieldsOf
  where
  ownSubject = scope { whose = scope.around }
  ownVerb = scope { adverb = scope.around }
  fieldsOf fields = ado
    subject ← field "subject" (nominalAt ownSubject depth) fields
    predicate ← field "predicate" (predicateAt ownVerb depth) fields
    in { subject, predicate }

-- | A relative clause held by a modifier `depth` levels down: its clause,
-- | one level further down, inside a relative clause, and its count of
-- | the relative words its decoders noted, every failure of both kept;
-- | then the smart constructor's check.
relativeClauseAt ∷ Int → Decoder RelativeClause
relativeClauseAt depth = { expected: "an object", decode }
  where
  decode path json = andThen (checked path)
    ( settled (counted path json)
        ((clauseAt (scopeOf (alike Nothing)) (depth + 1)).decode path json)
    )
  checked path clause = either (refusedAt path) pure (mkRelativeClause clause)

-- | Each of the smart constructor's refusals, at the path it names.
refusedAt ∷ ∀ a. Path → Variant (RelativeErrors ()) → Decoded a
refusedAt path = case_ # on (Proxy ∷ Proxy "relativeFailure") refusedAll
  where
  refusedAll failures = NonEmptyArray.foldl1 (<*)
    (map (refusal <<< failureAt path) failures)

-- | A refusal of the smart constructor as decoding reports it.
failureAt ∷ Path → RelativeFailure → DecodeFailure
failureAt path failure =
  { path: joinedPath (pathText path) (relativeFailurePath failure)
  , expected: expectedFor failure
  , found: "an object"
  }
  where
  expectedFor found = case found of
    NoRelativeWord → needsOneRelative
    SecondRelativeWord _ → hasOneRelative
    RelativeWordHere _ → relativeWordHere
    RelativeWordJoined _ → relativeWordJoined
    RelativeWordCompound _ → relativeWordCompound
    RelativeClauseHere _ → clauseHere
    UnderstoodHere _ → understoodHere
    WhoseHere _ → whoseHere
    AdverbOnCompound _ → adverbOnCompound
    WhoseAsPossessive _ → writeWhose

-- | A verb with its object and complement, or, in the `conjuncts` form, a
-- | coordination of such parts with the object, the complement and the
-- | modifiers they share (P2-T04 ruling 1, P3-T01 ruling 1). Each form
-- | refuses the other's keys as unknown.
predicateAt ∷ Scope → Int → Decoder Predicate
predicateAt scope depth = { expected: "an object", decode }
  where
  decode path json = (formOf json).decode path json
  formOf json
    | caseJsonObject false (Object.member conjunctsKey) json =
        coordinatedPredicate (onCompoundPredicate scope) depth
    | otherwise = singlePredicate scope depth

-- | One part, checked as a predicate is (P3-T01 ruling 2).
singlePredicate ∷ Scope → Int → Decoder Predicate
singlePredicate scope depth = objectOf partKeys single
  where
  single fields = andThen (builtSingle fields) (partFields scope depth fields)
  builtSingle fields found = predicateDecoded fields
    ( mkComplementedPredicate
        { parts: Single found
        , sharedObject: Nothing
        , sharedComplement: Nothing
        , shared: []
        }
    )

-- | Parts coordinated, with the object, the complement and the modifiers
-- | they share, read in tree order (`Domain.Grammar.RelativeWords`): the
-- | parts, the shared object and complement, then the shared modifiers,
-- | so the relative words a clause counts are noted in that order and
-- | its second is the one validation names (correction 4, F2).
coordinatedPredicate ∷ Scope → Int → Decoder Predicate
coordinatedPredicate scope depth = objectOf
  (coordinationKeys <> [ "sharedObject", "sharedComplement" ])
  coordinationOf
  where
  coordinationOf fields = andThen (built fields) ado
    joined ← joinedConjuncts part fields
    correlative ← optionalField "correlative" string fields
    sharedObject ← optionalField "sharedObject" (nominalAt scope depth) fields
    sharedComplement ← optionalField "sharedComplement"
      (attribute scope depth)
      fields
    shared ← sharedField (verbModifierAt scope depth) fields
    _ ← ownObjectsBesideShared fields
    _ ← complementsBesideShared fields
    in
      { coordinated: { first: joined.first, rest: joined.rest, correlative }
      , sharedObject
      , sharedComplement
      , shared
      }
  part = objectOf partKeys (partFields scope depth)
  built fields found = predicateDecoded fields
    ( mkComplementedPredicate
        { parts: Coordinated found.coordinated
        , sharedObject: found.sharedObject
        , sharedComplement: found.sharedComplement
        , shared: found.shared
        }
    )

-- | A part's fields read: its verb, its object and its complement.
partFields ∷ Scope → Int → Fields → Decoded ComplementedPart
partFields scope depth fields = ado
  verb ← field "verb" (verbAt scope depth) fields
  directObject ← optionalField "directObject" (nominalAt scope depth) fields
  complement ← complementOf scope depth fields
  in { verb, directObject, complement }

verbAt ∷ Scope → Int → Decoder Verb
verbAt scope depth = objectOf [ "words", "modifiers" ] fieldsOf
  where
  fieldsOf fields = ado
    words ← field "words" (nonEmptyArrayOf "at least one word" string) fields
    modifiers ← listField "modifiers" (verbModifierAt scope depth) fields
    in { words, modifiers }
