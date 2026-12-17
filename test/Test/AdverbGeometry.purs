-- | "where" and "when" drawn (P3-T02c ruling 5), in EB Garamond and with
-- | the fixed metric: D13, D14, a clause with a direct object, whose
-- | divider stands after the verb's moved words, and one with a compound
-- | subject; each with no bounds, clearance or connector fault, one
-- | connector, and each fact `Test.AdverbDrawn` reads.
module Test.AdverbGeometry (adverbGeometrySpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Role(..))
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..), mkNominal)
import Domain.Grammar.VerbModifier as VerbModifier
import Domain.Primitive (Drawing, strokeWidth)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Style
  ( Style
  , extensionOf
  , settingsOf
  , sixteenthOfEm
  , strokeFor
  )
import Test.AdverbDrawn (Rule, adverbFaults)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (checkedStyle, drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.PossessiveAdverbAnalyses (depotIsAPlace, youthIsTheTime)
import Test.RelativeBuilders
  ( analysisOf
  , clauseOf
  , clauseOn
  , nounPhrase
  , partOf
  , refusedByMistake
  , single
  )
import Test.RelativeConnectors (connectorFaultsOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | An analysis with its relative adverb and its clause's verb as drawn.
type Case = { analysis ∷ Analysis, adverb ∷ String, verb ∷ String }

adverbGeometrySpec ∷ Spec Unit
adverbGeometrySpec = describe "Features.Layout, \"where\" and \"when\" drawn" do
  it "draws each in EB Garamond: slant, words and foot, faultless"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          for_ cases \drawnCase →
            faultsOf (drawnAll style drawnCase.analysis)
              (ruleOf metrics style drawnCase)
              metrics
              (garamondSettings unit).textGap
  it "draws each with the fixed metric: slant, words and foot, faultless"
    $ deferred \_ → either fail fixedChecks (checkedStyle fixtureSettings)
  where
  fixedChecks style = for_ cases \drawnCase →
    faultsOf (drawn fixtureSettings drawnCase.analysis)
      (ruleOf referenceMetrics style drawnCase)
      referenceMetrics
      fixtureSettings.textGap

cases ∷ Array Case
cases =
  [ { analysis: depotIsAPlace, adverb: "where", verb: "are deposited" }
  , { analysis: youthIsTheTime, adverb: "when", verb: "are sown" }
  , { analysis: barnsWhereMenKeep, adverb: "where", verb: "keep" }
  , { analysis: fieldWhereFarmersRest, adverb: "where", verb: "rest" }
  , { analysis: depotJWeStayed, adverb: "j", verb: "stayed" }
  ]

-- | "A depot is a place j we stayed." (Codex re-gate mxkqa5kd-9stqx5,
-- | F2): D13's shape with a one-letter adverb, where the u of what the
-- | line holds is greatest at one height and the word's least at
-- | another; the foot stands as far left as each height allows.
depotJWeStayed ∷ Analysis
depotJWeStayed = analysisOf "A depot is a place j we stayed."
  ( clauseOf (single (Noun "depot") [ Article "A" ])
      (partOf [ "is" ] [] Nothing (Just place))
  )
  where
  place = Subjective
    ( Single
        ( NounAttribute
            (nounPhrase (Noun "place") [ Article "a", clauseOn jWeStayed ])
        )
    )
  jWeStayed = clauseOf (single (Pronoun "we") [])
    ( partOf [ "stayed" ] [ VerbModifier.RelativeAdverb "j" ] Nothing
        Nothing
    )

-- | "These are the barns where men keep stores.": a divider after the
-- | verb.
barnsWhereMenKeep ∷ Analysis
barnsWhereMenKeep = analysisOf "These are the barns where men keep stores."
  ( clauseOf (single (Pronoun "These") [])
      (partOf [ "are" ] [] Nothing (Just barns))
  )
  where
  barns = Subjective (Single (NounAttribute (nounPhrase (Noun "barns") mods)))
  mods = [ Article "the", clauseOn whereMen ]
  whereMen = clauseOf (single (Noun "men") [])
    ( partOf [ "keep" ] [ VerbModifier.RelativeAdverb "where" ]
        (Just (single (Noun "stores") []))
        Nothing
    )

-- | "Fields are places where farmers and their sons rest.": a compound
-- | subject, its upper tine above the line.
fieldWhereFarmersRest ∷ Analysis
fieldWhereFarmersRest =
  analysisOf "Fields are places where farmers and their sons rest."
    ( clauseOf (single (Noun "Fields") [])
        (partOf [ "are" ] [] Nothing (Just places))
    )
  where
  places = Subjective
    (Single (NounAttribute (nounPhrase (Noun "places") [ clauseOn rest ])))
  rest = clauseOf farmersAndSons
    (partOf [ "rest" ] [ VerbModifier.RelativeAdverb "where" ] Nothing Nothing)
  farmersAndSons = either (refusedByMistake "a nominal") identity
    ( mkNominal
        { conjuncts: Coordinated
            { first: nounPhrase (Noun "farmers") []
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and"
                , item: nounPhrase (Noun "sons") [ Article "their" ]
                }
            , correlative: Nothing
            }
        , shared: []
        }
    )

ruleOf ∷ TextMetrics → Style → Case → Rule
ruleOf metrics style drawnCase =
  { metrics
  , clearing:
      { width: max (connectorWidth style) (strokeWidth modifier)
      , margin: sixteenthOfEm settings
      }
  , stroke: modifier
  , leastSlant: extensionOf style
  , textGap: settings.textGap
  , adverb: drawnCase.adverb
  , verb: drawnCase.verb
  }
  where
  settings = settingsOf style
  modifier = strokeFor style Secondary

-- | No fault of any drawing, or why there is none to check.
faultsOf
  ∷ Either String (Array Drawing) → Rule → TextMetrics → Units → Aff Unit
faultsOf drawings rule metrics textGap = either fail checked drawings
  where
  checked found = do
    Array.length found `shouldEqual` 1
    Array.concatMap faults found `shouldEqual` []
  faults drawing = adverbFaults rule drawing
    <> boundsFaults metrics drawing
    <> clearanceFaults metrics textGap drawing
    <> connectorFaultsOf metrics drawing
