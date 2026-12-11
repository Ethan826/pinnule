-- | The relative clauses' specs in the fast tier (P3-T02b): inputs once
-- | refused, pinned; the drawn geometry of the rows; the sentence's level
-- | before it places anything (the shelf alone, the fork conjunct); the
-- | grammar's invariant and the understood head, validation, decoding
-- | with its refusals and depth limit, and the bridge's refusal of
-- | `acl:relcl`.
module Test.RelativeSpecs (relativeSpecs) where

import Prelude

import Test.Domain.Relative (relativeDomainSpec)
import Test.Domain.RelativeCompound (relativeCompoundSpec)
import Test.Domain.RelativeJoined (relativeJoinedSpec)
import Test.Features.FromDependenciesRelcl (fromDependenciesRelclSpec)
import Test.Features.ValidateRelatives (validateRelativesSpec)
import Test.Features.ValidateUnderstoodWord (validateUnderstoodWordSpec)
import Test.Domain.RelativeUnderstood (relativeUnderstoodSpec)
import Test.Format.AnalysisRelativeCompound (analysisRelativeCompoundSpec)
import Test.Format.AnalysisRelativeDepth (analysisRelativeDepthSpec)
import Test.Format.AnalysisRelativeDepthVerb (analysisRelativeDepthVerbSpec)
import Test.Format.AnalysisRelativeJoined (analysisRelativeJoinedSpec)
import Test.Format.AnalysisRelativeWalk (analysisRelativeWalkSpec)
import Test.Format.AnalysisRelatives (analysisRelativesSpec)
import Test.Program.CommandRelatives (commandRelativesSpec)
import Test.RelativeGeometry (relativeGeometrySpec)
import Test.RelativeRegression (relativeRegressionSpec)
import Test.RelativeShelfOnly (relativeShelfOnlySpec)
import Test.RelativeTwoPhrases (relativeTwoPhrasesSpec)
import Test.Spec (Spec)

relativeSpecs ∷ Spec Unit
relativeSpecs = do
  relativeRegressionSpec
  relativeTwoPhrasesSpec
  relativeGeometrySpec
  relativeShelfOnlySpec
  relativeDomainSpec
  relativeUnderstoodSpec
  validateRelativesSpec
  validateUnderstoodWordSpec
  analysisRelativesSpec
  analysisRelativeDepthSpec
  analysisRelativeDepthVerbSpec
  analysisRelativeWalkSpec
  analysisRelativeJoinedSpec
  relativeJoinedSpec
  analysisRelativeCompoundSpec
  relativeCompoundSpec
  fromDependenciesRelclSpec
  commandRelativesSpec
