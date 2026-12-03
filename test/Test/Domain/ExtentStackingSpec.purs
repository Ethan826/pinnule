-- | `fitBelow`'s worked cases. Its brute-force oracle
-- | (`Test.Domain.ExtentStacking`) runs only in the slow tier, at its
-- | full 2000 stacks, under the same describe (P2-T04e ruling 1).
module Test.Domain.ExtentStackingSpec (extentStackingSpec) where

import Prelude

import Data.Maybe (Maybe(..))
import Test.Domain.ExtentStacking (cell, stackedOffsets)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

extentStackingSpec ∷ Spec Unit
extentStackingSpec = describe "Domain.Extent, fitBelow" do
  it "places below the accumulated extent, not the one above alone" do
    -- A long, a short middle and a long fragment: the third must clear
    -- the first in column 1, which the second leaves open; against the
    -- second alone it would stand at 2.
    stackedOffsets
      [ [ cell 0 0, cell 0 2 ], [ cell 0 0, Nothing ], [ cell 0 0, cell 0 0 ] ]
      `shouldEqual` [ 0, 1, 3 ]
  it "keeps the ordering floor where the columns share nothing" do
    stackedOffsets [ [ cell 0 2, Nothing ], [ Nothing, cell 0 0 ] ]
      `shouldEqual` [ 0, 0 ]
