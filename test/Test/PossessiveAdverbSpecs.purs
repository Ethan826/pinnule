-- | The specs of "whose", "where" and "when" in the fast tier (P3-T02c):
-- | the grammar's invariant built in code, decoding with its refusals,
-- | and the refusals at the command line.
module Test.PossessiveAdverbSpecs (possessiveAdverbSpecs) where

import Prelude

import Test.AdverbConjunct (adverbConjunctSpec)
import Test.AdverbGeometry (adverbGeometrySpec)
import Test.AdverbTine (adverbTineSpec)
import Test.ConnectorJoints (connectorJointsSpec)
import Test.Domain.RelativePossessiveAdverb (relativePossessiveAdverbSpec)
import Test.Domain.Separation (separationSpec)
import Test.DrawingChecksLeg (drawingChecksLegSpec)
import Test.Features.ComparePossessiveAdverbs
  ( comparePossessiveAdverbsSpec
  )
import Test.Format.AnalysisPossessiveAdverbs
  ( analysisPossessiveAdverbsSpec
  )
import Test.KeptDrawings (keptDrawingsSpec)
import Test.PossessiveAdverbDrops (possessiveAdverbDropsSpec)
import Test.PossessiveAdverbPrecedence (possessiveAdverbPrecedenceSpec)
import Test.PossessiveAdverbWitness (possessiveAdverbWitnessSpec)
import Test.PossessiveConjunct (possessiveConjunctSpec)
import Test.PossessiveContact (possessiveContactSpec)
import Test.PossessiveGeometry (possessiveGeometrySpec)
import Test.PossessiveInk (possessiveInkSpec)
import Test.Program.CommandPossessiveAdverbs
  ( commandPossessiveAdverbsSpec
  )
import Test.Spec (Spec)

possessiveAdverbSpecs ∷ Spec Unit
possessiveAdverbSpecs = do
  relativePossessiveAdverbSpec
  analysisPossessiveAdverbsSpec
  possessiveAdverbPrecedenceSpec
  possessiveAdverbWitnessSpec
  commandPossessiveAdverbsSpec
  comparePossessiveAdverbsSpec
  drawingChecksLegSpec
  possessiveGeometrySpec
  possessiveInkSpec
  possessiveContactSpec
  possessiveConjunctSpec
  separationSpec
  adverbGeometrySpec
  adverbTineSpec
  adverbConjunctSpec
  keptDrawingsSpec
  connectorJointsSpec
  possessiveAdverbDropsSpec
