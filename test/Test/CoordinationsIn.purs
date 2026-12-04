-- | The coordinations of an analysis's diagrams, for the specs that check
-- | how layout hangs each one.
module Test.CoordinationsIn
  ( allCoordinations
  , onlyCoordination
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch(..)
  , CoordinationBranch
  , Diagram(..)
  , Part(..)
  )
import Domain.Grammar (Analysis)
import Features.Notation (diagrams)
import Test.Analyses (validated)

-- | The coordination of the analysis, if it has exactly one.
onlyCoordination ∷ Analysis → Either String CoordinationBranch
onlyCoordination analysis = note "not one coordination"
  (onlyOne =<< coordinationsOf analysis)

-- | The coordinations of the analysis's diagrams, if it is valid.
coordinationsOf ∷ Analysis → Maybe (Array CoordinationBranch)
coordinationsOf analysis = either (const Nothing) Just
  (allCoordinations analysis)

-- | Every coordination among the branches of the slots of the analysis's
-- | diagrams, or why the analysis is not valid.
allCoordinations ∷ Analysis → Either String (Array CoordinationBranch)
allCoordinations analysis = do
  valid ← lmap show (validated analysis)
  pure (Array.concatMap coordinationsIn (allOf valid))
  where
  allOf valid = NonEmptyArray.toArray (diagrams valid)

onlyOne ∷ ∀ a. Array a → Maybe a
onlyOne items = case items of
  [ item ] → Just item
  _ → Nothing

-- | The coordinations among the branches of the diagram's slots.
coordinationsIn ∷ Diagram → Array CoordinationBranch
coordinationsIn (ClauseDiagram baseline) = Array.mapMaybe coordinationOf
  (Array.concatMap branchesOf (Array.cons baseline.first parts))
  where
  parts = map _.slot baseline.rest
  branchesOf part = case part of
    Plain slot → slot.branches
    Forked _ → []
  coordinationOf branch = case branch of
    Coordination coordination → Just coordination
    _ → Nothing
