-- | A CoNLL-U text through the bridge (P2-T06): decoded, then mapped, and
-- | how the outcome differs from the one expected. An analysis must equal
-- | the expected one, decoded from JSON v2, and validate; a refusal must
-- | have the expected code and culprit, and its message must contain the
-- | expected one; a decoder failure must name exactly the expected lines
-- | and fields, in order.
module Test.Conllu.Verdict
  ( Bridged
  , bridged
  , decoded
  , mismatches
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.String (Pattern(..), contains)
import Data.Variant (Variant, match)
import Domain.Dependencies (Dependencies)
import Domain.Grammar (Analysis)
import Features.FromDependencies
  ( DependencyErrors
  , Refusal
  , culpritText
  , refusalCode
  )
import Features.FromDependencies as FromDependencies
import Features.Validate (ValidAnalysis, ValidationErrors, validate)
import Format.Conllu (ConlluErrors, ConlluFailure, decodeConllu, fieldName)
import Test.Conllu.Expected
  ( Expected(..)
  , Located
  , RefusalExpected
  )

type Bridged = Either (Variant (ConlluErrors (DependencyErrors ()))) Analysis

bridged ∷ String → Bridged
bridged text = decodeConllu text >>= FromDependencies.analysisOf

-- | The decoder alone, its error row closed.
decoded ∷ String → Either (Variant (ConlluErrors ())) Dependencies
decoded text = decodeConllu text

-- | How the outcome differs from the expected one; nothing if it does
-- | not.
mismatches ∷ Expected → Bridged → Array String
mismatches expected outcome = case expected of
  AnalysisExpected analysis → analysisMismatches analysis outcome
  RefusalExpected refusal → refusalMismatches refusal outcome
  Undecodable located → locatedMismatches located outcome
  DecodesAs name → expectedFound "a decoding" name
  Unread reason → [ reason ]

analysisMismatches ∷ Analysis → Bridged → Array String
analysisMismatches analysis outcome = case outcome of
  Right found
    | found /= analysis → expectedFound analysis found
    | validates found → []
    | otherwise → [ "does not validate" ]
  Left failure → expectedFound "an analysis" (described failure)

refusalMismatches ∷ RefusalExpected → Bridged → Array String
refusalMismatches expected outcome =
  either (refusalFailure expected) (expectedFound expected) outcome

refusalFailure
  ∷ RefusalExpected
  → Variant (ConlluErrors (DependencyErrors ()))
  → Array String
refusalFailure expected failure = match
  { undecodableConllu: const (expectedFound expected (described failure))
  , refusedDependencies: refusalDiffers expected
  }
  failure

refusalDiffers ∷ RefusalExpected → Refusal → Array String
refusalDiffers expected refusal
  | refusalCode refusal.kind /= expected.code
      || culpritText refusal.culprit /= expected.culprit
      || not (contains (Pattern expected.says) refusal.says) =
      expectedFound expected (shownRefusal refusal)
  | otherwise = []

locatedMismatches ∷ Array Located → Bridged → Array String
locatedMismatches expected outcome =
  either (locatedFailure expected) (expectedFound expected) outcome

locatedFailure
  ∷ Array Located
  → Variant (ConlluErrors (DependencyErrors ()))
  → Array String
locatedFailure expected failure = match
  { undecodableConllu: locatedDiffers expected <<< NonEmptyArray.toArray
  , refusedDependencies: expectedFound expected <<< shownRefusal
  }
  failure

locatedDiffers ∷ Array Located → Array ConlluFailure → Array String
locatedDiffers expected failures =
  if map locatedOf failures == expected then []
  else expectedFound expected failures
  where
  locatedOf failure = { line: failure.line, field: fieldName failure.field }

-- | The one mismatch: what was expected, and what was found.
expectedFound ∷ ∀ a b. Show a ⇒ Show b ⇒ a → b → Array String
expectedFound expected found =
  [ "expected " <> show expected <> ", found " <> show found ]

described ∷ Variant (ConlluErrors (DependencyErrors ())) → String
described = match
  { undecodableConllu: show <<< NonEmptyArray.toArray
  , refusedDependencies: shownRefusal
  }

shownRefusal ∷ Refusal → String
shownRefusal refusal = refusalCode refusal.kind <> " at "
  <> culpritText refusal.culprit
  <> ": "
  <> refusal.says

-- | Whether the analysis validates, its error row closed.
validates ∷ Analysis → Boolean
validates analysis = either (const false) (const true) checked
  where
  checked ∷ Either (Variant (ValidationErrors ())) ValidAnalysis
  checked = validate analysis
