-- | The predicate constructor is hidden, so only `mkPredicate` can build a
-- | coordination, and a single part cannot carry a shared object.
-- expect: Unknown data constructor Grammar.Predicate
module Negative.PredicateConstructor where

import Data.Maybe as Maybe
import Domain.Grammar as Grammar
import Domain.Grammar.Coordination as Coordination

forged ∷ Grammar.PredicatePart → Grammar.Nominal → Grammar.Predicate
forged part object = Grammar.Predicate
  { parts: Coordination.Single part
  , sharedObject: Maybe.Just object
  , shared: []
  }
