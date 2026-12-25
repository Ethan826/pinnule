-- | `diagramLabels` lists every word layout draws and nothing else
-- | (P2-T04c round 2, F4): for each Phase 2 corpus analysis, which holds
-- | slants, slants of slants, phrases, forks, a correlative, shared
-- | modifiers and an understood joiner, its words split at spaces are the
-- | drawing's labels split at spaces, as multisets.
module Test.Domain.DiagramLabels (diagramLabelsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), split)
import Domain.Diagram (Sides(..))
import Domain.Diagram.Labels (diagramLabels)
import Domain.Grammar (Analysis)
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Primitive (Primitive(..))
import Effect.Aff (Aff)
import Features.Layout.Style (Style)
import Features.Notation (diagrams)
import Features.Notation.Slants (gapWith)
import Test.Analyses (validated)
import Test.CompoundAnalyses
  ( anxiousWives
  , bothFriendAndFoe
  , cottonGrows
  , everyStalk
  , formsAndKinds
  , jamesAndJohn
  , jamesStudies
  , moonRevolves
  , onSundays
  )
import Test.CorpusAnalyses
  ( highlyEnjoyable
  , stillMoreRapidly
  , veryKindly
  , veryQuietly
  )
import Test.Deferred (deferred)
import Test.GaramondLayout (drawnWith, garamondSettings, withGaramond)
import Test.LayoutDiagrams (slotOf)
import Test.NameAnalyses
  ( aFoolsBolt
  , bodyOfNapoleon
  , charterOak
  , elizabethsFavorite
  , johnTheDisciple
  , kingJamessTranslation
  , stPaulTheApostle
  )
import Test.PhraseAnalyses
  ( diedIntoNoon
  , justBelowTheFalls
  , observatoryInEurope
  , onlyInTheAtmosphere
  , pitchOfTheNote
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

diagramLabelsSpec ∷ Spec Unit
diagramLabelsSpec = describe "Domain.Diagram.Labels" do
  it "lists the words layout draws, an understood joiner's included"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \_ style →
          for_ analyses (labeledAsDrawn style)
  it "lists the understood joiner of S01 as x" $ deferred \_ →
    either (fail <<< show) holdsUnderstood (validated anxiousWives)
  it "keeps parentheses on forks with an opening side" $ deferred \_ →
    map gapText [ Opening, OpeningAndClosing ] `shouldEqual`
      [ "(and)", "(and)" ]
  where
  gapText sides =
    (gapWith sides conjunct { joiner: Understood "and", item: "John" }).joiner
  conjunct word = { first: slotOf word [], rest: [] }
  holdsUnderstood valid =
    Array.elem "x" (allLabels valid) `shouldEqual` true
  allLabels valid =
    Array.concatMap diagramLabels (NonEmptyArray.toArray (diagrams valid))

-- | Every Phase 2 corpus analysis drawn so far.
analyses ∷ Array Analysis
analyses =
  [ veryQuietly
  , highlyEnjoyable
  , stillMoreRapidly
  , veryKindly
  , pitchOfTheNote
  , diedIntoNoon
  , onlyInTheAtmosphere
  , justBelowTheFalls
  , observatoryInEurope
  , bothFriendAndFoe
  , formsAndKinds
  , jamesAndJohn
  , moonRevolves
  , everyStalk
  , anxiousWives
  , cottonGrows
  , onSundays
  , jamesStudies
  , bodyOfNapoleon
  , elizabethsFavorite
  , stPaulTheApostle
  , johnTheDisciple
  , aFoolsBolt
  , kingJamessTranslation
  , charterOak
  ]

-- | Each diagram's listed words are its drawing's, as multisets.
labeledAsDrawn ∷ Style → Analysis → Aff Unit
labeledAsDrawn style analysis =
  either (fail <<< show) checkAll (validated analysis)
  where
  checkAll valid = for_ (NonEmptyArray.toArray (diagrams valid)) checkDiagram
  checkDiagram diagram = either fail (sameWords diagram)
    (drawnWith style diagram)
  sameWords diagram drawing =
    { sentence: analysis.sentence, words: wordsOf (diagramLabels diagram) }
      `shouldEqual`
        { sentence: analysis.sentence
        , words: wordsOf (Array.mapMaybe drawnText drawing.primitives)
        }

-- | The labels split at spaces, sorted.
wordsOf ∷ Array String → Array String
wordsOf labels = Array.sort (Array.concatMap (split (Pattern " ")) labels)

drawnText ∷ Primitive → Maybe String
drawnText primitive = case primitive of
  LabelPrimitive label → Just label.text
  _ → Nothing
