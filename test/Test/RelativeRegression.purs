-- | Inputs a generated relative-clause property once failed on, pinned
-- | (P3-T02b, the owner's check 20261210-121436, S1). The slow tier's
-- | EB Garamond property, test 16 at seed 1643522806, drew a relative
-- | pronoun as a phrase's object whose port the clause's line ran on to
-- | by 56 units: drawn as a piece of its own, the run left the
-- | connector's leaning cap across the phrase's horizontal it continued,
-- | and layout refused the connector (`ConnectorCrossesBody`). The line
-- | is now lengthened as one stroke (`Features.Layout.PortRun`). The
-- | input is regenerated from the seed, its form checked, and drawn in
-- | both metrics: drawn, faultless, with its one connector, whose port is
-- | the right end of the stroke "which" stands on.
module Test.RelativeRegression (relativeRegressionSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..), plainAdjective)
import Test.Deferred (deferred)
import Test.Features.LayoutRelativesGenerated
  ( Drawer
  , faultsOfTagged
  , fixed
  , garamond
  )
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.QuickCheck (mkSeed)
import Test.QuickCheck.Gen (evalGen)
import Test.RelativeAnalysisGenerators (Tagged, genRelativeSet)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , partOf
  , phraseOn
  , single
  )
import Test.RelativePorts (portFactsOf)
import Test.RelativeRuns (PortAt(..))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

relativeRegressionSpec ∷ Spec Unit
relativeRegressionSpec =
  describe "Features.Layout, relative clauses once refused" do
    it "regenerates seed 1643522806's phrase-object input as pinned"
      $ deferred \_ → map _.analysis (seeded unit)
          `shouldEqual` [ phraseObject.analysis ]
    it "draws seed 1643522806's phrase-object input in EB Garamond"
      $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
          pinnedFaults (garamond metrics style) `shouldEqual` []
    it "draws seed 1643522806's phrase-object input, fixed metric"
      $ deferred \_ → pinnedFaults fixed `shouldEqual` []

-- | The phrase-object input of test 16 at seed 1643522806, as the
-- | relative-clause set generates it.
seeded ∷ Unit → Array Tagged
seeded _ = Array.filter isPhraseObject
  (evalGen genRelativeSet { newSeed: mkSeed 1643522806, size: 10 })
  where
  isPhraseObject input = input.form == "phrase object"

-- | Its faults drawn, and the facts of its port.
pinnedFaults ∷ Drawer → Array String
pinnedFaults drawer = faultsOfTagged drawer phraseObject
  <> either pure
    (Array.concatMap (portFactsOf drawer.metrics relatives <<< _.drawing))
    (drawer.draw phraseObject.analysis)
  where
  relatives =
    { clauses: [ { verb: "éWxW", relative: "which" } ], port: AtLineEnd }

-- | "xéW WaMxxMMxWéWMMWMxxa W WWa aaé Mxx ééW éWxW aa which.": a
-- | relative pronoun as a phrase's object, its clause on a phrase's
-- | object with two adjectives.
phraseObject ∷ Tagged
phraseObject = { form: "phrase object", analysis, connectors: 1 }
  where
  analysis = analysisOf
    "xéW WaMxxMMxWéWMMWMxxa W WWa aaé Mxx ééW éWxW aa which."
    ( clauseOf (single (Noun "xéW") [])
        ( partOf [ "WaMxxMMxWéWMMWMxxa" ]
            [ phraseOn "W"
                ( single (Noun "WWa")
                    [ adjective "aaé", adjective "Mxx", clauseOn relative ]
                )
            ]
            Nothing
            Nothing
        )
    )
  relative = clauseOf (single (Noun "ééW") [])
    ( partOf [ "éWxW" ] [ phraseOn "aa" (single (Relative "which") []) ]
        Nothing
        Nothing
    )
  adjective word = Adjective (plainAdjective word)
