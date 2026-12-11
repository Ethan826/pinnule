-- | What completes a verb besides its object (notation reference 2.4 and
-- | 2.5; P3-T01 ruling 1): a subjective complement, an attribute of the
-- | subject after a verb that links the subject to it, and an objective
-- | complement, an attribute of the direct object after it (decision
-- | 0002). An attribute is a noun phrase or an adjective with its adverbs,
-- | or two or more of these joined by conjunctions. The types are
-- | `Domain.Grammar.Tree`'s, and their words `Domain.Grammar.TreeWords`'
-- | (P3-T02b ruling 1).
module Domain.Grammar.Complement
  ( complementAttribute
  , module Exports
  ) where

import Domain.Grammar.Coordination (Compound)
import Domain.Grammar.Tree (Attribute, Complement(..))
import Domain.Grammar.Tree (Attribute(..), Complement(..)) as Exports
import Domain.Grammar.TreeWords (attributeWords, complementWords) as Exports

-- | The attribute or attributes, whichever kind of complement holds them.
complementAttribute ∷ Complement → Compound Attribute
complementAttribute complement = case complement of
  Subjective attributes → attributes
  Objective attributes → attributes
