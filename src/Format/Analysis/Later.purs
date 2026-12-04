-- | What JSON v2 reserves for a later tranche of Phase 2 (P2-T01 ruling
-- | 4): a key, or a form of a value, that the format names but this
-- | tranche does not read, refused at its own path as not supported yet,
-- | which is not the failure of an unknown field.
module Format.Analysis.Later
  ( notSupportedYet
  , unsupported
  , laterAt
  , laterKeys
  , refusedAs
  ) where

import Prelude

import Data.Argonaut.Core (Json)
import Data.Tuple (Tuple(..))
import Format.Json (Decoded, Decoder, Path, foundOf, refuseAt)

-- | What a key reserved for a later tranche is refused as.
notSupportedYet ∷ String
notSupportedYet = "not supported yet (Phase 2)"

-- | Refuses whatever it finds as not supported yet (P2-T01 ruling 4).
unsupported ∷ ∀ a. Decoder a
unsupported = { expected: notSupportedYet, decode: laterAt }

-- | The value at the path refused as not supported yet.
laterAt ∷ ∀ a. Path → Json → Decoded a
laterAt path json = refuseAt path notSupportedYet (foundOf json)

-- | Whatever is found, refused at its path as not `expected`: what the
-- | format names and Pinnule does not draw yet (P2-T05 rulings 3 and 4).
refusedAs ∷ ∀ a. String → Decoder a
refusedAs expected = { expected, decode }
  where
  decode path json = refuseAt path expected (foundOf json)

-- | Each key refused as not supported yet.
laterKeys ∷ ∀ a. Array String → Array (Tuple String (Decoder a))
laterKeys names = later <$> names
  where
  later name = Tuple name unsupported
