-- | The decoding result's constructor is hidden, so a failure is built only
-- | at a path (`refuseAt`, `refusal`) and results combine only through the
-- | applicative, which keeps every failure (T04 ruling 1).
-- expect: Unknown data constructor Decoded.Decoded
module Negative.DecodedConstructor where

import Data.Either (Either(..))
import Format.Json.Decoded as Decoded

forged ∷ Decoded.Decoded Int
forged = Decoded.Decoded (Right 0)
