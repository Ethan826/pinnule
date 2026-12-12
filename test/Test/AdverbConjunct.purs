-- | "when" in a clause on an opening fork's conjunct (P3-T02c ruling 6;
-- | Codex re-gate mxkl424a-41ko8t, F1), in both metrics: the clause's
-- | three-part subject reaches left of the port, and so left of the
-- | conjunct's own start, where the fork draws the conjunct's line on
-- | from its joiner or arm. Held only right of the conjunct's start while
-- | the clause was placed, the line crossed "bells".
module Test.AdverbConjunct (adverbConjunctSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.Maybe (Maybe(..))
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (mkNominal)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.PossessiveAdverbAnalyses (adverbOn)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , nounPhrase
  , partOf
  , refusedByMistake
  , single
  )
import Test.RelativeConnectors (connectorFaultsOf, connectorsOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

adverbConjunctSpec ∷ Spec Unit
adverbConjunctSpec =
  describe "Features.Layout, \"when\" on an opening fork's conjunct" do
    it "hangs the clause clear of the conjunct's line, with the fixed metric"
      $ deferred \_ → faultsOf (drawn fixtureSettings homeAndHouse)
          referenceMetrics
          fixtureSettings.textGap
    it "hangs the clause clear of the conjunct's line, in EB Garamond"
      $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
          faultsOf (drawnAll style homeAndHouse) metrics
            (garamondSettings unit).textGap

-- | "We saw home and house when bells and drums and horns gather.": the
-- | clause on "house", the second conjunct of a compound direct object.
homeAndHouse ∷ Analysis
homeAndHouse = analysisOf
  "We saw home and house when bells and drums and horns gather."
  ( clauseOf (single (Noun "We") [])
      (partOf [ "saw" ] [] (Just objects) Nothing)
  )
  where
  objects = joined (nounPhrase (Noun "home") [])
    [ nounPhrase (Noun "house") [ clauseOn whenTheyGather ] ]
  whenTheyGather = clauseOf
    ( joined (nounPhrase (Noun "bells") [])
        [ nounPhrase (Noun "drums") [], nounPhrase (Noun "horns") [] ]
    )
    (partOf [ "gather" ] [ adverbOn "when" ] Nothing Nothing)
  joined first others = case NonEmptyArray.fromArray others of
    Just rest → compound first rest
    Nothing → refusedByMistake "a compound of one part" others
  compound first rest = either (refusedByMistake "a nominal") identity
    ( mkNominal
        { conjuncts: Coordinated
            { first
            , rest: map andThen rest
            , correlative: Nothing
            }
        , shared: []
        }
    )
  andThen item = { joiner: Conjunction "and", item }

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
