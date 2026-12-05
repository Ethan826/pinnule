-- | A HEAD has a hidden constructor, so only `mkHead`, `rootHead` and
-- | `wordHead` can build one, and no HEAD is below 0 (P2-T06 review F7).
-- expect: Unknown data constructor Dependencies.Head
module Negative.HeadConstructor where

import Domain.Dependencies as Dependencies

forged ∷ Dependencies.Head
forged = Dependencies.Head (-1)
