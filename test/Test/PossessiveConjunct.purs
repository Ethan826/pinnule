-- | "whose" in a clause on a fork's conjunct (P3-T02c ruling 6, R3): the
-- | clause hangs below the conjunct's line as the fork draws it, on to
-- | where the conjuncts meet, every word clear, in both metrics. In EB
-- | Garamond the line, held only as far as the conjunct's words while the
-- | clause was placed, crossed "dog" and "barks".
module Test.PossessiveConjunct (possessiveConjunctSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Maybe (Maybe(..))
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Grammar.Head (Head(..))
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.PossessiveAdverbAnalyses (whoseOn)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , compoundOf
  , nounPhrase
  , partOf
  , single
  )
import Test.RelativeConnectors (connectorFaultsOf, connectorsOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

possessiveConjunctSpec ∷ Spec Unit
possessiveConjunctSpec =
  describe "Features.Layout, \"whose\" on a fork's conjunct" do
    it "hangs the clause clear of the conjunct, with the fixed metric"
      $ deferred \_ → faultsOf (drawn fixtureSettings manWhoseDog)
          referenceMetrics
          fixtureSettings.textGap
    it "hangs the clause clear of the conjunct, in EB Garamond"
      $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
          faultsOf (drawnAll style manWhoseDog) metrics
            (garamondSettings unit).textGap

-- | "man whose dog barks and cat left.": "whose" in a clause on the first
-- | conjunct of a compound subject.
manWhoseDog ∷ Analysis
manWhoseDog = analysisOf "man whose dog barks and cat left."
  ( clauseOf
      (compoundOf (nounPhrase (Noun "man") [ clauseOn whoseDog ]) "and" "cat")
      (partOf [ "left" ] [] Nothing Nothing)
  )
  where
  whoseDog = clauseOf (single (Noun "dog") [ whoseOn "whose" ])
    (partOf [ "barks" ] [] Nothing Nothing)

-- | One drawing, with one connector and no fault.
faultsOf ∷ Either String (Array Drawing) → TextMetrics → Units → Aff Unit
faultsOf drawings metrics textGap = either fail checked drawings
  where
  checked found = do
    map (Array.length <<< connectorsOf) found `shouldEqual` [ 1 ]
    Array.concatMap faults found `shouldEqual` []
  faults drawing = boundsFaults metrics drawing
    <> clearanceFaults metrics textGap drawing
    <> connectorFaultsOf metrics drawing
