-- | The drawing sweep of the Phase 3 corpus (`Test.CorpusPhaseThree`):
-- | each row drawn in a metric, found faultless with its expected
-- | connectors, gives back the pair it completed, and the pairs every
-- | sweep must complete are written out, so that a sweep skipping a row
-- | or a metric fails (P3-T02c's tests table; correction 5, F3).
module Test.CorpusSweep
  ( Reference
  , Swept
  , fixedRows
  , sweptPairs
  , swept
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.RelativeConnectors (connectorFaultsOf, connectorsOf)
import Test.Spec.Assertions (fail, shouldEqual)

type Reference = { id ∷ String, analysis ∷ Analysis }

-- | A row drawn in a metric, named.
type Swept = { id ∷ String, metric ∷ String }

-- | P3-T02c's rows, drawn with the fixed metric as well.
fixedRows ∷ Array String
fixedRows = [ "D12", "D13", "D14" ]

-- | Each row and metric the sweep must complete, in its order.
sweptPairs ∷ Array Swept
sweptPairs =
  map (sweptAs "EB Garamond")
    [ "D01"
    , "D02"
    , "D03"
    , "D04"
    , "D05"
    , "D06"
    , "D07"
    , "D08"
    , "D09"
    , "D10"
    , "D11"
    , "D12"
    , "D13"
    , "D14"
    , "D15"
    , "D16"
    , "DS03"
    , "DS04"
    , "DS05"
    , "DS06"
    , "DS07"
    ]
    <> map (sweptAs "fixed") [ "D12", "D13", "D14" ]
  where
  sweptAs metric id = { id, metric }

-- | The reference drawn by the drawer given and found faultless in the
-- | metric named, and the pair it completed.
swept
  ∷ String
  → TextMetrics
  → Units
  → (Analysis → Either String (Array Drawing))
  → Reference
  → Aff Swept
swept metric metrics textGap draw reference = do
  either (failedFor reference) (faultless metrics textGap reference)
    (draw reference.analysis)
  pure { id: reference.id, metric }

-- | Every drawing of the reference has no bounds or clearance fault, and
-- | no connector crossing anything (`Test.RelativeConnectors`); it draws
-- | one connector for each relative clause (P3-T02b).
faultless
  ∷ TextMetrics → Units → Reference → Array Drawing → Aff Unit
faultless metrics textGap reference drawings =
  { id: reference.id
  , faults: Array.concatMap faultsOf drawings
  , connectors: Array.length (Array.concatMap connectorsOf drawings)
  }
    `shouldEqual`
      { id: reference.id, faults: [], connectors: connectorCount reference.id }
  where
  faultsOf drawing = boundsFaults metrics drawing
    <> clearanceFaults metrics textGap drawing
    <> connectorFaultsOf metrics drawing

-- | How many relative clauses the row's analysis holds.
connectorCount ∷ String → Int
connectorCount id
  | Array.elem id [ "DS06", "DS07" ] = 2
  | Array.elem id [ "D01", "D02", "D03", "D04", "D05", "D06", "D07" ] = 0
  | otherwise = 1

failedFor ∷ Reference → String → Aff Unit
failedFor reference reason = fail (reference.id <> ": " <> reason)
