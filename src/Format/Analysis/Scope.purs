-- | What a noun's decoders need to know of where they stand (P3-T02b
-- | rulings 1 to 3, P3-T02c ruling 3): whether a relative word is
-- | admitted, as inside a relative clause, or what refuses one, as outside
-- | any, inside an appositive, down to its phrases' objects (correction
-- | 3, F4), inside an item of coordinated modifiers (owner ruling R9), or
-- | inside a conjunct of a compound part (owner ruling R11); whether a
-- | relative possessive is admitted among the modifiers being read, as
-- | among the clause's own subject's, and a relative adverb, as among its
-- | own single verb's, or what refuses each; and how to read a relative
-- | clause and a nominal, which hold each other, so that the modules
-- | reading them need not import one another (`Format.Analysis.Clause`
-- | builds the scope). A nominal is read with the refusal its scope gives,
-- | a relative possessive refused there unless its reader admits one.
-- | Each reader takes the depth of what it reads
-- | (`Format.Analysis.Modifier`). A clause rule says what a relative
-- | clause among a list of modifiers is: admitted, or refused unread with
-- | the message given.
module Format.Analysis.Scope
  ( Scope
  , Refusals
  , ClauseRule(..)
  , alike
  , apart
  , compound
  , joined
  , nominalIn
  , whoseElsewhere
  , onCompoundPredicate
  ) where

import Prelude

import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Grammar.Modifier (Nominal)
import Domain.Grammar.Relative (RelativeClause)
import Domain.Grammar.RelativeWording
  ( adverbOnCompound
  , relativeWordCompound
  , relativeWordHere
  , relativeWordJoined
  , whoseHere
  )
import Format.Json (Decoder)

-- | Where a noun's decoders stand: `relative`, the message refusing a
-- | relative pronoun, or nothing where one is admitted; `around`, the
-- | message refusing a relative possessive or adverb by what stands
-- | around the scope, or nothing where only P3-T02c's own refusals apply;
-- | `whose` and `adverb`, the message refusing a relative possessive
-- | among the modifiers read and a relative adverb among a verb's, or
-- | nothing where one is admitted.
type Scope =
  { relative ∷ Maybe String
  , around ∷ Maybe String
  , whose ∷ Maybe String
  , adverb ∷ Maybe String
  , clause ∷ Int → Decoder RelativeClause
  , nominal ∷ Refusals → Int → Decoder Nominal
  }

-- | What a nominal's scope starts from: the message refusing a relative
-- | pronoun, and the one refusing a relative possessive or adverb by what
-- | stands around it. They differ only inside an appositive: a pronoun
-- | there keeps P3-T02b's refusal, and a possessive or adverb follows the
-- | precedence of P3-T02c ruling 3 (correction 4, F2).
type Refusals = { relative ∷ Maybe String, around ∷ Maybe String }

-- | A relative clause among modifiers: admitted, or refused unread with
-- | the message given, if any.
newtype ClauseRule = ClauseRule (Maybe String)

-- | Every relative word refused with the message given, or admitted.
alike ∷ Maybe String → Refusals
alike refusal = { relative: refusal, around: refusal }

-- | The scope inside an appositive, where no relative pronoun is drawn
-- | yet, nor a relative possessive or adverb, unless one belongs in a
-- | relative clause first or is refused as joined already, which win.
apart ∷ Scope → Scope
apart scope =
  refusing relativeWordHere (maybe relativeWordHere kept scope.around) scope
  where
  kept refusal
    | refusal == relativeWordCompound = relativeWordHere
    | otherwise = refusal

-- | The scope inside an item of coordinated modifiers, where a relative
-- | word admitted around it is not drawn yet (owner ruling R9), nor one
-- | refused only as in a compound part, as R9's refusal wins inside a
-- | conjunct (owner ruling R11), nor a relative possessive or adverb,
-- | one inside an appositive included; where one is refused otherwise,
-- | the refusal stands, as validation words it
-- | (`Domain.Grammar.RelativeWording.misplacedWording`).
joined ∷ Scope → Scope
joined scope = refusing
  (maybe relativeWordJoined kept scope.relative)
  (maybe relativeWordJoined keptAround scope.around)
  scope
  where
  kept refusal
    | refusal == relativeWordCompound = relativeWordJoined
    | otherwise = refusal
  keptAround refusal
    | refusal == relativeWordHere = relativeWordJoined
    | otherwise = kept refusal

-- | The scope inside a conjunct of a compound nominal or of compound
-- | attributes, where a relative word admitted around it is not drawn yet,
-- | at any depth outside the relative clauses nested in it (owner ruling
-- | R11), nor a relative possessive; where one is refused already, the
-- | refusal stands.
compound ∷ Scope → Scope
compound scope = refusing
  (fromMaybe relativeWordCompound scope.relative)
  (fromMaybe relativeWordCompound scope.around)
  scope

-- | The scope where a relative possessive is not drawn yet: anywhere but
-- | among the clause's own subject's modifiers, unless one is refused
-- | there already by what stands around it (P3-T02c ruling 3).
whoseElsewhere ∷ Scope → Scope
whoseElsewhere scope = scope
  { whose = Just (fromMaybe whoseHere scope.around) }

-- | The scope of a compound predicate's parts and shared modifiers, where
-- | a relative adverb is not drawn yet, unless one is refused there
-- | already by what stands around it (owner, 2026-12-11).
onCompoundPredicate ∷ Scope → Scope
onCompoundPredicate scope = scope
  { adverb = Just (fromMaybe adverbOnCompound scope.around) }

-- | A nominal `depth` levels down, read in the scope.
nominalIn ∷ Scope → Int → Decoder Nominal
nominalIn scope =
  scope.nominal { relative: scope.relative, around: scope.around }

-- | The scope with a relative pronoun refused with the first message, and
-- | a relative possessive or adverb with the second.
refusing ∷ String → String → Scope → Scope
refusing pronoun modifier scope = scope
  { relative = Just pronoun
  , around = Just modifier
  , whose = Just modifier
  , adverb = Just modifier
  }
