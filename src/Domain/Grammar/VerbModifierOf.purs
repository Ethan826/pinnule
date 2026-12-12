-- | What modifies a verb, whatever a prepositional phrase is: an adverb,
-- | with the adverbs that modify it, a prepositional phrase (notation
-- | reference, sections 2.6 to 2.8), or several of these joined by
-- | conjunctions (2.13). A phrase's object may hold a relative clause,
-- | whose predicate holds verb modifiers again (P3-T02b ruling 1), so the
-- | phrase is a parameter here and `Domain.Grammar.Tree` closes the loop:
-- | `VerbModifier` is `VerbModifierOf PrepPhrase`. The constructors keep
-- | the names a noun's modifiers (`Domain.Grammar.Tree.NounModifier`)
-- | also use, which one module could not hold twice.
module Domain.Grammar.VerbModifierOf (VerbModifierOf(..)) where

import Prelude

import Domain.Grammar.Adverb (AdverbPhrase)
import Domain.Grammar.Coordination (Coordinated)

-- | A modifier of a verb.
data VerbModifierOf phrase
  -- | An adverb, a word that says how, when or where, with the adverbs
  -- | that modify it: "quietly" with "very" in "The leaves fall very
  -- | quietly." It hangs on a slant under the verb (notation reference,
  -- | sections 2.6 and 2.7).
  = Adverb AdverbPhrase
  -- | A prepositional phrase that says how, when or where: "upon the
  -- | rapidity of vibration" in "The pitch of the musical note depends
  -- | upon the rapidity of vibration." It hangs on a slant carrying the
  -- | preposition under the verb, its object on a horizontal (section
  -- | 2.8).
  | Prepositional phrase
  -- | Modifiers joined by conjunctions: "deliberately and presumptuously"
  -- | in "Some men sin deliberately and presumptuously." Each hangs on its
  -- | own slant, side by side, a dotted line crossing them with each
  -- | gap's conjunction above it (section 2.13, P2-T04b). The format
  -- | admits adverbs and phrases as its items, and no correlative.
  | Coordinate (Coordinated (VerbModifierOf phrase))
  -- | A relative adverb, any word the analyst writes: "where" in "A depot
  -- | is a place where stores are deposited." It stands on a slant above
  -- | its clause's line, its foot on the verb's line, and its clause's
  -- | connector continues the slant to the antecedent (2.19, P3-T02c
  -- | ruling 5).
  | RelativeAdverb String

derive instance Eq phrase ⇒ Eq (VerbModifierOf phrase)

instance Show phrase ⇒ Show (VerbModifierOf phrase) where
  show modifier = case modifier of
    Adverb adverb → shownWith "Adverb" (show adverb)
    Prepositional phrase → shownWith "Prepositional" (show phrase)
    Coordinate coordinated → shownWith "Coordinate" (show coordinated)
    RelativeAdverb word → shownWith "RelativeAdverb" (show word)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
