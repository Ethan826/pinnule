-- | The written words of a nominal, a noun phrase and a noun's modifiers,
-- | in tree order, which validation compares with the sentence's
-- | (`Features.Validate`): an understood joiner or head is not written,
-- | so it is not counted; a correlative is. A noun's modifiers may hold a
-- | relative clause, whose words are a clause's, so they are computed in
-- | `Domain.Grammar.TreeWords` (P3-T02b ruling 1) and re-exported here.
module Domain.Grammar.NounWords (module Exports) where

import Domain.Grammar.TreeWords
  ( nominalWords
  , nounModifierWord
  , nounModifierWords
  , nounPhraseWords
  , prepPhraseWords
  ) as Exports
