-- | The reviewed G2d minimum-width integer program. Its rows are the
-- | distances between content origins and dividers; every band and
-- | reservation contributes to the largest bound on its pair.
module Domain.Optimization.LineWidths
  ( module Coordinates
  , module Seed
  , shortest
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (sum)
import Data.Maybe (Maybe)
import Data.Traversable (traverse)
import Domain.Optimization.Integer (lexicographic)
import Domain.Optimization.LineCoordinates
  ( Stretch(..)
  , Location(..)
  , Clearance
  ) as Coordinates
import Domain.Optimization.LineCoordinates
  ( Stretch
  , Clearance
  , coordinates
  , ownRows
  , clearanceRow
  , objectiveVectors
  , evaluate
  )
import Domain.Optimization.LineSeed (Placement) as Seed
import Domain.Optimization.LineSeed (Placement, seedFor)
import JS.BigInt (BigInt)

shortest ∷ Array Stretch → Array Clearance → Maybe (Array Placement)
shortest stretches clearances = do
  seed ← seedFor stretches clearances
  rows ← traverse (clearanceRow positions) clearances
  pure (placed (minimized rows seed))
  where
  positions = coordinates stretches
  minimized rows seed
    -- If every stretch simultaneously attains its own width and stub,
    -- the sum of those lower bounds certifies the incumbent (G2d R4).
    | seed.minimal = seed.values
    | otherwise = optimized rows seed.values
  optimized rows values =
    lexicographic limit values
      (ownRows stretches positions <> rows)
      (objectiveVectors stretches positions)
    where
    limit = sum (map (evaluate values) positions.widths)
  placed values = Array.zipWith placement
    (map (evaluate values) positions.widths)
    (map (evaluate values) positions.offsets)

placement ∷ BigInt → BigInt → Placement
placement width offset = { width, offset }
