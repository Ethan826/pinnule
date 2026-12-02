-- | The rows of the Phase 2 corpus table (`docs/corpus/phase-2.md`), read
-- | for the corpus test (`Test.Corpus`).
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
-- | of five or more cells whose first is an ID, C or S and two digits.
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

-- | C or S followed by two digits.
isId ∷ String → Boolean
isId text = Array.any matches [ "C", "S" ]
  && Array.length (split (Pattern "") text) == 3
  && Array.all isDigit (Array.drop 1 (split (Pattern "") text))
  where
  matches letter = Array.head (split (Pattern "") text) == Just letter
  isDigit character = Array.elem character
    (split (Pattern "") "0123456789")
