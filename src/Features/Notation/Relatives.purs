-- | The notation rule for a relative clause (notation reference 2.19;
-- | P3-T02b ruling 4): it is not a branch of its noun's slot but a clause
-- | pending there, drawn on its own baseline below, in the modifier-line
-- | weight, its connector meeting the stretch that holds its relative
-- | word (`Domain.Diagram.Slot`). A noun's modifiers are sorted into the
-- | branches it hangs and the clauses it holds, each in the author's
-- | order. Validation refuses a relative clause anywhere else, so another
-- | place never holds one (`Features.Validate`); where the type still
-- | allows one, it is drawn as its words on a slant, so that nothing is
-- | lost unseen.
module Features.Notation.Relatives
  ( Sorted
  , sortedModifiers
  , strayClauseLabel
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), isJust)
import Data.String (joinWith)
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.Grammar.NounWords (nounModifierWords)
import Domain.Grammar.Relative (RelativeClause)

-- | A noun's modifiers sorted: the relative clauses it holds, and the
-- | rest, which hang as branches.
type Sorted =
  { clauses ∷ Array RelativeClause, others ∷ Array NounModifier }

-- | The modifiers sorted, each kind in the author's order.
sortedModifiers ∷ Array NounModifier → Sorted
sortedModifiers modifiers =
  { clauses: Array.mapMaybe clauseOf modifiers
  , others: Array.filter (not <<< isJust <<< clauseOf) modifiers
  }

-- | The words of a relative clause where validation allows none, as one
-- | label.
strayClauseLabel ∷ RelativeClause → String
strayClauseLabel relative =
  joinWith " " (nounModifierWords (RelativeClause relative))

-- | The relative clause, if the modifier is one.
clauseOf ∷ NounModifier → Maybe RelativeClause
clauseOf modifier = case modifier of
  RelativeClause relative → Just relative
  _ → Nothing
