-- | A word's ID has a hidden constructor, so only `mkWordId` can build
-- | one, and no ID is 0 or below (P2-T06 review F7).
-- expect: Unknown data constructor Dependencies.WordId
module Negative.WordIdConstructor where

import Domain.Dependencies as Dependencies

forged ∷ Dependencies.WordId
forged = Dependencies.WordId 0
