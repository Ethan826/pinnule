-- | A slot's appositive as layout and the label list read it (notation
-- | reference 2.17, P2-T05 ruling 4, session ruling R1): its words after
-- | an opening parenthesis and a space as one label, "( disciple" in "(
-- | the beloved disciple )" read as "( disciple )" with "the" and
-- | "beloved" hanging below, and the closing parenthesis as a label of
-- | its own, so that the appositive's modifiers always hang between the
-- | two; and every branch the slot holds, its noun's then a simple
-- | appositive's. A compound appositive is a fork (P2-T05b), whose
-- | branches its own measuring counts.
module Domain.Diagram.Appositive
  ( openingLabel
  , closingLabel
  , slotBranches
  , compoundOf
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Domain.Diagram (Apposition(..), Branch, Fork, Slot)

-- | The closing parenthesis.
closingLabel ∷ String
closingLabel = ")"

-- | "(", a space, then the words joined by single spaces.
openingLabel ∷ NonEmptyArray String → String
openingLabel words = "( " <> joinWith " " (NonEmptyArray.toArray words)

-- | The slot's branches, then its simple appositive's, if it has one:
-- | the slot's own array, not a copy, when it has none, since the depth
-- | scans read it many times (P2-T05 review F7).
slotBranches ∷ Slot → Array Branch
slotBranches slot = case slot.appositive of
  Just (SimpleApposition appositive) → slot.branches <> appositive.branches
  _ → slot.branches

-- | The slot's compound appositive, if it has one.
compoundOf ∷ Slot → Maybe Fork
compoundOf slot = case slot.appositive of
  Just (CompoundApposition fork) → Just fork
  _ → Nothing
