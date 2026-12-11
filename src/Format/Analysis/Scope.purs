-- | What a noun's decoders need to know of where they stand (P3-T02b
-- | rulings 1 to 3): whether a relative word is admitted, as inside a
-- | relative clause, or what refuses one, as outside any, inside an
-- | appositive, down to its phrases' objects (correction 3, F4), inside
-- | an item of coordinated modifiers (owner ruling R9), or inside a
-- | conjunct of a compound part (owner ruling R11); and how
-- | to read a relative clause and a nominal, which hold each other, so
-- | that the modules reading them need not import one another
-- | (`Format.Analysis.Clause` builds the scope). A nominal is read with
-- | the refusal its scope gives. Each reader takes the depth of what it
-- | reads (`Format.Analysis.Modifier`). A clause rule says what a
-- | relative clause among a list of modifiers is: admitted, or refused
-- | unread with the message given.
module Format.Analysis.Scope
  ( Scope
  , ClauseRule(..)
  , apart
  , compound
  , joined
  , nominalIn
  ) where

import Prelude

import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Grammar.Modifier (Nominal)
import Domain.Grammar.Relative (RelativeClause)
import Domain.Grammar.RelativeWording
  ( relativeWordCompound
  , relativeWordHere
  , relativeWordJoined
  )
import Format.Json (Decoder)

-- | Where a noun's decoders stand: `relative`, the message refusing a
-- | relative word, or nothing where one is admitted.
type Scope =
  { relative ∷ Maybe String
  , clause ∷ Int → Decoder RelativeClause
  , nominal ∷ Maybe String → Int → Decoder Nominal
  }

-- | A relative clause among modifiers: admitted, or refused unread with
-- | the message given, if any.
newtype ClauseRule = ClauseRule (Maybe String)

-- | The scope inside an appositive, where no relative word is drawn yet.
apart ∷ Scope → Scope
apart scope = scope { relative = Just relativeWordHere }

-- | The scope inside an item of coordinated modifiers, where a relative
-- | word admitted around it is not drawn yet (owner ruling R9), nor one
-- | refused only as in a compound part, as R9's refusal wins inside a
-- | conjunct (owner ruling R11); where one is refused otherwise, the
-- | refusal stands, as validation words it
-- | (`Domain.Grammar.RelativeWording.misplacedWording`).
joined ∷ Scope → Scope
joined scope = scope
  { relative = Just (maybe relativeWordJoined kept scope.relative) }
  where
  kept refusal
    | refusal == relativeWordCompound = relativeWordJoined
    | otherwise = refusal

-- | The scope inside a conjunct of a compound nominal or of compound
-- | attributes, where a relative word admitted around it is not drawn yet,
-- | at any depth outside the relative clauses nested in it (owner ruling
-- | R11); where one is refused already, the refusal stands.
compound ∷ Scope → Scope
compound scope = scope
  { relative = Just (fromMaybe relativeWordCompound scope.relative) }

-- | A nominal `depth` levels down, read in the scope.
nominalIn ∷ Scope → Int → Decoder Nominal
nominalIn scope = scope.nominal scope.relative
