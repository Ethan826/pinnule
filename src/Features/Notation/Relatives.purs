-- | The notation rule for a relative clause (notation reference 2.19;
-- | P3-T02b ruling 4): it is not a branch of its noun's slot but a clause
-- | pending there, drawn on its own baseline below, in the modifier-line
-- | weight, its connector meeting the stretch that holds its relative
-- | word (`Domain.Diagram.Slot`). A noun's modifiers are sorted into the
-- | branches it hangs and the clauses it holds, each in the author's
-- | order. Validation refuses a relative clause anywhere else, so another
-- | place never holds one (`Features.Validate`); where the type still
-- | allows one, it is drawn as its words on a slant, so that nothing is
-- | lost unseen. A relative possessive hangs as the first of its noun's
-- | slants, its middle reached by the port's leg (P3-T02c ruling 4, R4);
-- | a relative adverb is no branch of its verb but the port's raised
-- | slant (ruling 5). Validation
-- | admits each only on its clause's own subject or verb; elsewhere the
-- | type allows, each is a slant like any other.
module Features.Notation.Relatives
  ( Sorted
  , sortedModifiers
  , strayClauseLabel
  , nounPort
  , whoseFirst
  , verbPort
  , hungFromVerb
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), isJust, maybe)
import Data.String (joinWith)
import Domain.Diagram (Port(..))
import Domain.Grammar.Head (Head, isRelative)
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.Grammar.NounWords (nounModifierWords)
import Domain.Grammar.Relative (RelativeClause)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier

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

-- | Where a noun's slot holds its clause's port: at its end, if its head
-- | is the relative word; by its first slant's middle, if a relative
-- | possessive modifies it; nowhere otherwise.
nounPort ∷ Head → Array NounModifier → Port
nounPort head modifiers
  | isRelative head = LineEnd
  | Array.any isWhose modifiers = SlantMiddle
  | otherwise = NoPort

-- | The modifiers with the relative possessives first, each kind in the
-- | author's order.
whoseFirst ∷ Array NounModifier → Array NounModifier
whoseFirst modifiers = Array.filter isWhose modifiers
  <> Array.filter (not <<< isWhose) modifiers

-- | Where a verb's slot holds its clause's port: at the top of the slant
-- | of its first relative adverb, if it has one; nowhere otherwise.
verbPort ∷ Array VerbModifier → Port
verbPort modifiers = maybe NoPort RaisedSlant
  (Array.findMap adverbOf modifiers)

-- | The verb's modifiers that hang under it: all but its relative
-- | adverbs.
hungFromVerb ∷ Array VerbModifier → Array VerbModifier
hungFromVerb = Array.filter (not <<< isJust <<< adverbOf)

-- | The relative clause, if the modifier is one.
clauseOf ∷ NounModifier → Maybe RelativeClause
clauseOf modifier = case modifier of
  RelativeClause relative → Just relative
  _ → Nothing

isWhose ∷ NounModifier → Boolean
isWhose modifier = case modifier of
  RelativePossessive _ → true
  _ → false

-- | The relative adverb's word, if the modifier is one.
adverbOf ∷ VerbModifier → Maybe String
adverbOf modifier = case modifier of
  VerbModifier.RelativeAdverb word → Just word
  _ → Nothing
