-- | The font table's constructor is hidden, so a table holds only what
-- | `fontTable` accepts: a positive units per em and advances that are
-- | lengths (T04 ruling 2).
-- expect: Unknown data constructor Font.FontTable
module Negative.FontTableConstructor where

import Domain.Font as Font

forged ∷ Font.FontFields → Font.FontTable
forged fields = Font.FontTable fields
