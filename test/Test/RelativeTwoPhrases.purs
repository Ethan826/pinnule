-- | A relative pronoun as a phrase's object with a second phrase after it
-- | on the clause's verb (P3-T02b correction 3, F1): "The man to whom I
-- | spoke with Mary left." The port's line, the horizontal "whom" stands
-- | on, must run on until the port's upward ray clears the clause, and
-- | the phrase after it, "with Mary", must stand clear of that run. Once
-- | the run was refused as crossing the later phrase. It is drawn in both
-- | metrics: drawn, faultless, with its one connector, whose port is the
-- | right end of the stroke "whom" stands on. Correction 4 (owner ruling
-- | R9): with two phrases joined after "to whom", it still draws so.
module Test.RelativeTwoPhrases
  ( relativeTwoPhrasesSpec
  , twoPhrases
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Deferred (deferred)
import Test.Features.LayoutRelativesGenerated
  ( Drawer
  , faultsOfTagged
  , fixed
  , garamond
  )
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.RelativeAnalysisGenerators (Tagged)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , nameOf
  , partOf
  , phraseOn
  , single
  )
import Test.RelativePorts (portFactsOf)
import Test.RelativeRuns (PortAt(..))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

relativeTwoPhrasesSpec ∷ Spec Unit
relativeTwoPhrasesSpec =
  describe "Features.Layout, a phrase-object relative before a phrase" do
    it "draws \"to whom\" then \"with Mary\" in EB Garamond"
      $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
          faultsOf (garamond metrics style) `shouldEqual` []
    it "draws \"to whom\" then \"with Mary\", fixed metric"
      $ deferred \_ → faultsOf fixed `shouldEqual` []
    it "draws \"to whom\" before joined phrases in EB Garamond"
      $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
          faultsBeside (garamond metrics style) `shouldEqual` []
    it "draws \"to whom\" before joined phrases, fixed metric"
      $ deferred \_ → faultsBeside fixed `shouldEqual` []

-- | Its faults drawn, and the facts of its port.
faultsOf ∷ Drawer → Array String
faultsOf drawer = taggedFaults drawer twoPhrases

-- | The same of the relative before joined phrases (correction 4, owner
-- | ruling R9: a relative in a plain phrase beside joined phrases still
-- | draws).
faultsBeside ∷ Drawer → Array String
faultsBeside drawer = taggedFaults drawer besideJoined

taggedFaults ∷ Drawer → Tagged → Array String
taggedFaults drawer tagged = faultsOfTagged drawer tagged
  <> either pure
    (Array.concatMap (portFactsOf drawer.metrics relatives <<< _.drawing))
    (drawer.draw tagged.analysis)
  where
  relatives =
    { clauses: [ { verb: "spoke", relative: "whom" } ], port: AtLineEnd }

-- | "The man to whom I spoke with Mary left.": the relative clause's verb
-- | carries "to whom", then "with Mary".
twoPhrases ∷ Tagged
twoPhrases = { form: "phrase object, then a phrase", analysis, connectors: 1 }
  where
  analysis = analysisOf "The man to whom I spoke with Mary left."
    ( clauseOf (single (Noun "man") [ Article "The", clauseOn relative ])
        (partOf [ "left" ] [] Nothing Nothing)
    )
  relative = clauseOf (single (Pronoun "I") [])
    ( partOf [ "spoke" ]
        [ phraseOn "to" (single (Relative "whom") [])
        , phraseOn "with" (single (nameOf [ "Mary" ]) [])
        ]
        Nothing
        Nothing
    )

-- | "The man to whom I spoke with Mary and with Ann left.": the relative
-- | clause's verb carries "to whom", then two phrases joined.
besideJoined ∷ Tagged
besideJoined =
  { form: "phrase object, then joined phrases", analysis, connectors: 1 }
  where
  analysis = analysisOf "The man to whom I spoke with Mary and with Ann left."
    ( clauseOf (single (Noun "man") [ Article "The", clauseOn relative ])
        (partOf [ "left" ] [] Nothing Nothing)
    )
  relative = clauseOf (single (Pronoun "I") [])
    ( partOf [ "spoke" ]
        [ phraseOn "to" (single (Relative "whom") [])
        , VerbModifier.Coordinate
            { first: withName "Mary"
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and", item: withName "Ann" }
            , correlative: Nothing
            }
        ]
        Nothing
        Nothing
    )
  withName name = phraseOn "with" (single (nameOf [ name ]) [])
