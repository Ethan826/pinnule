-- | A nominal and a noun phrase in JSON v2 (P2-T01 rulings 1 to 4, P2-T03
-- | ruling 1, P2-T04 ruling 1, P3-T02b rulings 2 and 3). They and a noun's
-- | modifiers (`Format.Analysis.NounModifier`) decode one another, so they
-- | share one count of depth: a noun phrase's modifiers lie one level
-- | below the phrase whose object it is, and a word's adverbs, a
-- | preposition's and a phrase's one level below what they modify; a
-- | relative clause's lie one level below its noun's modifier. Deeper
-- | than `deepestNesting` a modifier is refused unread, at its path
-- | (P2-T02 R5); nothing inside resets the count. A possessive's levels
-- | and an appositive's count as well, a compound appositive's as a
-- | simple one's (P2-T05 ruling 3, P2-T05b ruling 5). A noun phrase's head
-- | is read as its place admits (`Format.Analysis.Head`), and its first
-- | relative clause is admitted, a second refused; a relative clause on an
-- | appositive or among a compound nominal's shared modifiers is refused
-- | (ruling 3).
module Format.Analysis.Nominal
  ( conjunctAt
  , nominalAt
  , nounPhraseAt
  ) where

import Prelude

import Data.Argonaut.Core (Json, caseJsonObject, isNull)
import Data.Maybe (Maybe(..), isJust, maybe)
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Modifier
  ( Appositive
  , Nominal
  , NounPhrase
  , mkNominal
  , singleNominal
  )
import Domain.Grammar.RelativeWording
  ( clauseOnAppositive
  , clauseOnCompound
  , twoOnOneAntecedent
  )
import Foreign.Object as Object
import Format.Analysis.Appositive (appositiveAt)
import Format.Analysis.Conjuncts (conjunctsKey)
import Format.Analysis.Coordination
  ( compoundDecoded
  , compoundOnConjunct
  , coordinationFields
  , coordinationKeys
  )
import Format.Analysis.Head (HeadPlace, headDecoder)
import Format.Analysis.Modifier (indexedListField, tooDeepAt)
import Format.Analysis.NounModifier (nounModifierAt)
import Format.Analysis.Relative (firstClauseIndex)
import Format.Analysis.Scope
  ( ClauseRule(..)
  , Scope
  , apart
  , compound
  , whoseElsewhere
  )
import Format.Json
  ( Decoded
  , Decoder
  , Fields
  , andThen
  , atField
  , field
  , foundOf
  , mapDecoder
  , nullOr
  , objectOf
  , refuseAt
  )

appositiveKey ∷ String
appositiveKey = "appositive"

-- | A nominal whose modifiers lie `depth` levels down: a noun phrase, or,
-- | in the `conjuncts` form, a coordination of noun phrases with the
-- | modifiers they share, among which a relative clause is refused
-- | (P2-T04 ruling 1, P3-T02b ruling 3). Each form refuses the other's
-- | keys as unknown, so a stray `head` beside `conjuncts` is reported with
-- | whatever else fails (P2-T01 follow-up F2).
nominalAt ∷ Scope → Int → Decoder Nominal
nominalAt scope depth = { expected: "an object", decode }
  where
  decode path json = (formOf json).decode path json
  formOf json
    | caseJsonObject false isCoordinationObject json = coordinated
    | otherwise = mapDecoder singleNominal (nounPhraseAt scope depth)
  isCoordinationObject object = Object.member conjunctsKey object
  coordinated = objectOf coordinationKeys coordinationOf
  coordinationOf fields = andThen (built fields)
    (coordinationFields (conjunctAt scope depth) shared fields)
  shared = nounModifierAt (whoseElsewhere scope)
    (ClauseRule (Just clauseOnCompound))
    depth
  built fields { coordinated: conjuncts, shared: modifiers } =
    compoundDecoded fields
      (mkNominal { conjuncts: Coordinated conjuncts, shared: modifiers })

-- | A noun phrase whose modifiers lie `depth` levels down: a conjunct,
-- | never itself compound, and its appositive, if any, whose modifiers
-- | lie one level further down (P2-T05 ruling 3).
nounPhraseAt ∷ Scope → Int → Decoder NounPhrase
nounPhraseAt = nounPhraseWith appositiveField

-- | A conjunct of a fork, `depth` levels down: a noun phrase on which a
-- | compound appositive is refused unread at its path as not drawn yet
-- | (P2-T05b ruling 5), whatever else in the coordination fails (review
-- | F5); `mkNominal` refuses it as well, for analyses built in code. A
-- | relative word anywhere in it, outside the relative clauses nested in
-- | it, is refused as in a compound part (owner ruling R11), where one is
-- | not refused otherwise already (`Format.Analysis.Scope.compound`).
conjunctAt ∷ Scope → Int → Decoder NounPhrase
conjunctAt scope = nounPhraseWith conjunctAppositiveField (compound scope)

-- | A noun phrase `depth` levels down, its appositive read as given, and
-- | a relative word heading it refused as the scope says.
nounPhraseWith
  ∷ (Scope → Int → Fields → Decoded (Maybe Appositive))
  → Scope
  → Int
  → Decoder NounPhrase
nounPhraseWith appositiveOf scope depth =
  objectOf [ "head", "modifiers", appositiveKey ] phraseOf
  where
  phraseOf fields = ado
    head ← field "head" (headDecoder (headPlaceOf fields)) fields
    modifiers ← indexedListField "modifiers" (modifierAt fields) fields
    appositive ← appositiveOf scope (depth + 1) fields
    in { head, modifiers, appositive }
  headPlaceOf fields = headPlace scope fields
  modifierAt fields index = nounModifierAt scope (ruleAt fields index) depth
  ruleAt fields index
    | firstClauseIndex fields.object == Just index = ClauseRule Nothing
    | otherwise = ClauseRule (Just twoOnOneAntecedent)

-- | What the head of a noun phrase admits where it stands: a relative
-- | word inside a relative clause, and an understood noun before one.
headPlace ∷ Scope → Fields → HeadPlace
headPlace scope fields =
  { relative: scope.relative
  , understoodNoun: isJust (firstClauseIndex fields.object)
  }

-- | A conjunct's appositive field: in the `conjuncts` form, refused at
-- | its path; otherwise read as any noun phrase's.
conjunctAppositiveField ∷ Scope → Int → Fields → Decoded (Maybe Appositive)
conjunctAppositiveField scope depth fields =
  maybe (appositiveField scope depth fields) refused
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
-- | optional field's wording does not replace. A relative clause among
-- | its modifiers is refused, and a relative word anywhere in it, its
-- | phrases' objects included (P3-T02b ruling 3, correction 3, F4).
appositiveField ∷ Scope → Int → Fields → Decoded (Maybe Appositive)
appositiveField scope depth fields = maybe (pure Nothing) present
  (Object.lookup appositiveKey fields.object)
  where
  path = atField appositiveKey fields.path
  present json
    | isNull json = pure Nothing
    | otherwise = limited json
  limited = tooDeepAt depth (nullOr (appositiveAt modifierAt depth)) path
  modifierAt =
    nounModifierAt (apart scope) (ClauseRule (Just clauseOnAppositive))
