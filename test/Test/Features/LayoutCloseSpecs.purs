-- | G4c's specs for a subject's last modifier beside the divider: the
-- | window's numbers, the line drawn and chosen, the check through the
-- | line's own solve, the word's clearance at every distance, how often
-- | it measures, and the fidelity check's F14 witness.
module Test.Features.LayoutCloseSpecs (layoutCloseSpecs) where

import Prelude

import Test.Features.LayoutCloseBound (layoutCloseBoundSpec)
import Test.Features.LayoutCloseBoundary (layoutCloseBoundarySpec)
import Test.Features.LayoutCloseClear (layoutCloseClearSpec)
import Test.Features.LayoutCloseCount (layoutCloseCountSpec)
import Test.Features.LayoutCloseLine (layoutCloseLineSpec)
import Test.Features.LayoutCloseSolved (layoutCloseSolvedSpec)
import Test.Features.LayoutCloseWindow (layoutCloseWindowSpec)
import Test.FidelityWitness (fidelityWitnessSpec)
import Test.Spec (Spec)

layoutCloseSpecs ∷ Spec Unit
layoutCloseSpecs = do
  layoutCloseWindowSpec
  layoutCloseLineSpec
  layoutCloseSolvedSpec
  layoutCloseClearSpec
  layoutCloseBoundSpec
  layoutCloseBoundarySpec
  layoutCloseCountSpec
  fidelityWitnessSpec
