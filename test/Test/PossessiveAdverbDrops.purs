-- | The least drop on P3-T02c's rows (D12 to D14), in EB Garamond and
-- | with the fixed metric: the reader finds each clause by its verb's
-- | words, one label, and its connector by its port, a leg's left end or
-- | a raised slant's top (`Test.RelativeRuns`), and must find it; the
-- | drop rule then lets it stand where it is drawn and not a lattice step
-- | higher (`Test.RelativeDrops`).
module Test.PossessiveAdverbDrops (possessiveAdverbDropsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Foldable (for_)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Features.Layout.Style (Style)
import Test.Deferred (deferred)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (checkedStyle, drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.PossessiveAdverbAnalyses
  ( depotIsAPlace
  , unhappyIsTheMan
  , youthIsTheTime
  )
import Test.RelativeDrops (droppedLeast)
import Test.RelativeRuns (PortAt(..), runsOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type DropRow = { analysis ∷ Analysis, verb ∷ String, relative ∷ String }

rows ∷ Array DropRow
rows =
  [ { analysis: unhappyIsTheMan, verb: "does make", relative: "whose" }
  , { analysis: depotIsAPlace, verb: "are deposited", relative: "where" }
  , { analysis: youthIsTheTime, verb: "are sown", relative: "when" }
  ]

possessiveAdverbDropsSpec ∷ Spec Unit
possessiveAdverbDropsSpec =
  describe "Features.Layout, \"whose\" and \"where\" dropped the least" do
    it "finds each clause and drops it the least, in EB Garamond"
      $ deferred \_ →
          withGaramond (garamondSettings unit) \metrics style →
            for_ rows \row →
              either fail (checked metrics style row)
                (drawnAll style row.analysis)
    it "finds each clause and drops it the least, with the fixed metric"
      $ deferred \_ → either fail fixedRows (checkedStyle fixtureSettings)
  where
  fixedRows style = for_ rows \row →
    either fail (checked referenceMetrics style row)
      (drawn fixtureSettings row.analysis)

-- | The row's one drawing: its clause found, and dropped the least.
checked ∷ TextMetrics → Style → DropRow → Array Drawing → Aff Unit
checked metrics style row drawings = do
  Array.length drawings `shouldEqual` 1
  for_ drawings \drawing → do
    map Array.length (runsOf drawing [ clause ]) `shouldEqual` pure 1
    droppedLeast metrics style { clauses: [ clause ], port: AtLineEnd }
      drawing
      `shouldEqual` []
  where
  clause = { verb: row.verb, relative: row.relative }
