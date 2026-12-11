-- | The rows of the corpus tables (`docs/corpus/phase-2.md`,
-- | `docs/corpus/phase-3.md`), read for the corpus tests (`Test.Corpus`,
-- | `Test.CorpusPhaseThree`).
module Test.CorpusTable
  ( TableRow
  , tableRows
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), split, trim)

-- | A row of the corpus table: its ID, its sentence and its tranche, none
-- | for a supplemental row.
type TableRow = { id ∷ String, sentence ∷ String, tranche ∷ String }

-- | The rows of the table's sentence and supplemental tables: each line
-- | of five or more cells whose first is an ID (`isId`).
tableRows ∷ String → Array TableRow
tableRows text = Array.mapMaybe rowOf (split (Pattern "\n") text)

rowOf ∷ String → Maybe TableRow
rowOf line = case map trim (split (Pattern "|") line) of
  [ "", id, _, sentence, _, tranche, "" ] | isId id →
    sentenceRow id sentence tranche
  [ "", id, sentence, _, _, "" ] | isId id → sentenceRow id sentence ""
  _ → Nothing

sentenceRow ∷ String → String → String → Maybe TableRow
sentenceRow id sentence tranche = Just { id, sentence, tranche }

-- | C, S, D or DS followed by two digits: the Phase 2 rows, the Phase 3
-- | corpus rows and its supplemental fixtures (`docs/corpus/phase-3.md`,
-- | P3-T02b).
isId ∷ String → Boolean
isId text = Array.any idWith [ "C", "S", "D", "DS" ]
  where
  characters = split (Pattern "") text
  idWith prefix =
    Array.take (prefixLength prefix) characters
      == split (Pattern "") prefix
      && Array.length characters == prefixLength prefix + 2
      && Array.all isDigit (Array.drop (prefixLength prefix) characters)
  prefixLength prefix = Array.length (split (Pattern "") prefix)
  isDigit character = Array.elem character
    (split (Pattern "") "0123456789")
