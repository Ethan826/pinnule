-- | What modifies a verb: an adverb, with the adverbs that modify it, a
-- | prepositional phrase (notation reference, sections 2.6 to 2.8), or
-- | several of these joined by conjunctions (2.13). The type is
-- | `Domain.Grammar.VerbModifierOf` closed over the prepositional phrase
-- | (`Domain.Grammar.Tree`), and its words are computed with a clause's
-- | (`Domain.Grammar.TreeWords`); this module gathers them, as before
-- | relative clauses (P3-T02b ruling 1).
module Domain.Grammar.VerbModifier (module Exports) where

import Domain.Grammar.Tree (VerbModifier) as Exports
import Domain.Grammar.TreeWords (verbModifierWord, verbModifierWords) as Exports
import Domain.Grammar.VerbModifierOf (VerbModifierOf(..)) as Exports
