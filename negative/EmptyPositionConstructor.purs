-- | An empty node's place has a hidden constructor, so only
-- | `mkEmptyPosition` can build one, and no index is 0 (P2-T06 review
-- | F7).
-- expect: Unknown data constructor Dependencies.EmptyPosition
module Negative.EmptyPositionConstructor where

import Domain.Dependencies as Dependencies

forged ∷ Dependencies.EmptyPosition
forged = Dependencies.EmptyPosition { after: 3, index: 0 }
