-- | `decodeAnalysis` with its error row closed, and the outcomes the
-- | decoding tests expect.
module Test.Format.AnalysisOutcome
  ( Outcome
  , decodedAnalysis
  , refused
  , retired
  , unknown
  , failuresOf
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Variant (Variant, inj, match)
import Domain.Grammar (Analysis)
import Format.Analysis (AnalysisErrors, decodeAnalysis)
import Format.Json (DecodeFailure)
import Type.Proxy (Proxy(..))

type Outcome = Either (Variant (AnalysisErrors ())) Analysis

decodedAnalysis ∷ String → Outcome
decodedAnalysis = decodeAnalysis

refused ∷ DecodeFailure → Array DecodeFailure → Outcome
refused first rest = Left
  ( inj (Proxy ∷ Proxy "undecodableAnalysis")
      (NonEmptyArray.cons' first rest)
  )

-- | A document in a format that is no longer read.
retired ∷ Outcome
retired = Left (inj (Proxy ∷ Proxy "retiredFormat") unit)

-- | A document whose format is not known, with its value as found.
unknown ∷ String → Outcome
unknown found = Left (inj (Proxy ∷ Proxy "unknownFormat") found)

-- | The decoding failures; none for a format that is not read.
failuresOf ∷ Outcome → Array DecodeFailure
failuresOf outcome = case outcome of
  Left errors → listedFailures errors
  Right _ → []
  where
  listedFailures errors = match
    { undecodableAnalysis: NonEmptyArray.toArray
    , retiredFormat: const []
    , unknownFormat: const []
    }
    errors
