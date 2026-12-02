-- | The nominal constructor is hidden, so only `mkNominal` can build a
-- | coordination, and a single noun phrase cannot carry shared modifiers.
-- expect: Unknown data constructor Modifier.Nominal
module Negative.NominalConstructor where

import Domain.Grammar.Coordination as Coordination
import Domain.Grammar.Modifier as Modifier

forged ∷ Modifier.NounPhrase → Modifier.NounModifier → Modifier.Nominal
forged phrase modifier = Modifier.Nominal
  { conjuncts: Coordination.Single phrase, shared: [ modifier ] }
