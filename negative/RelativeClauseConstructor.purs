-- | The relative clause's constructor is hidden, so only
-- | `mkRelativeClause` can build one, and a clause without exactly one
-- | relative word of its own cannot be a relative clause (P3-T02b ruling
-- | 1).
-- expect: Unknown data constructor Relative.CheckedRelativeClause
module Negative.RelativeClauseConstructor where

import Domain.Grammar as Grammar
import Domain.Grammar.Relative as Relative

forged ∷ Grammar.Clause → Relative.RelativeClause
forged clause = Relative.CheckedRelativeClause clause
