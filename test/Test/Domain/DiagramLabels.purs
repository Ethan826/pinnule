-- | `diagramLabels` lists every word layout draws and nothing else
-- | (P2-T04c round 2, F4): for each Phase 2 corpus analysis, which holds
-- | slants, slants of slants, phrases, forks, a correlative, shared
-- | modifiers and an understood joiner, its words split at spaces are the
-- | drawing's labels split at spaces, as multisets.
module Test.Domain.DiagramLabels (diagramLabelsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), split)
import Domain.Diagram.Labels (diagramLabels)
import Domain.Grammar (Analysis, Sentence(..))
import Domain.Grammar.Complement (Complement(..))
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.Primitive (Primitive(..))
import Effect.Aff (Aff)
import Features.Layout.Style (Style)
import Features.Notation (diagrams)
import Features.Notation.Slants (gapWith)
import Test.Analyses (analysisOf, phrase, validated)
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
import Test.ComplementAnalyses
  ( adjectiveOf
  , complementedOf
  , oneClause
  , partWith
  )
import Test.ComplementGallery (roadLongAndDusty)
import Test.Compounds
  ( conjunction
  , coordinatedOf
  , partOf
  , predicateOf
  , single
  , understood
  )
import Test.CoordinatedAnalyses (mentalMoralMuscular)
import Test.Deferred (deferred)
import Test.GaramondLayout (drawnWith, garamondSettings, withGaramond)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (drawn, fixtureSettings)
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
  it "uses x for an understood conjunction in a fork gap" $ deferred \_ →
    gapText unit `shouldEqual` "x"
  it "draws x on a fork that only closes" $ deferred \_ →
    joinerMarks anxiousWives `shouldEqual` Right [ [ "x" ] ]
  it "draws x on a fork that only opens" $ deferred \_ →
    joinerMarks (joinedPredicates "James reads, recites." Nothing)
      `shouldEqual` Right [ [ "x" ] ]
  it "draws x on a fork that opens and closes" $ deferred \_ →
    joinerMarks (joinedPredicates "James reads, recites poems." (Just "poems"))
      `shouldEqual` Right [ [ "x" ] ]
  it "writes the understood conjunction on joined modifiers as x"
    $ deferred \_ →
        joinerMarks mentalMoralMuscular `shouldEqual` Right [ [ "x" ] ]
  it "writes x on a compound complement, and a written \"and\" as written"
    $ deferred \_ →
        conjunctionsOf roadLongDryAndDusty `shouldEqual` Right
          [ [ "and", "x" ] ]
  it "writes the gallery's compound complement's \"and\" as written"
    $ deferred \_ →
        conjunctionsOf roadLongAndDusty `shouldEqual` Right [ [ "and" ] ]
  where
  gapText _ =
    (gapWith conjunct { joiner: Understood "and", item: "John" }).joiner
  conjunct word = { first: slotOf word [], rest: [] }
  holdsUnderstood valid =
    Array.elem "x" (allLabels valid) `shouldEqual` true
  allLabels valid =
    Array.concatMap diagramLabels (NonEmptyArray.toArray (diagrams valid))

joinerMarks ∷ Analysis → Either String (Array (Array String))
joinerMarks analysis = map (map marks) (drawn fixtureSettings analysis)
  where
  marks drawing = Array.filter understoodMark
    (Array.mapMaybe drawnText drawing.primitives)
  understoodMark text = text == "x" || text == "(and)"

-- | Every conjunction each drawing writes, understood or not, sorted.
conjunctionsOf ∷ Analysis → Either String (Array (Array String))
conjunctionsOf analysis = map (map marks) (drawn fixtureSettings analysis)
  where
  marks drawing = Array.sort
    (Array.filter conjunctionMark (Array.mapMaybe drawnText drawing.primitives))
  conjunctionMark text = Array.elem text [ "x", "(and)", "and" ]

-- | "The road was long, dry, and dusty.": a compound complement with an
-- | understood conjunction, then a written one.
roadLongDryAndDusty ∷ Analysis
roadLongDryAndDusty = oneClause "The road was long, dry, and dusty."
  (phrase "road" [ Article "The" ])
  ( complementedOf
      ( Single
          ( partWith { words: NonEmptyArray.singleton "was", modifiers: [] }
              Nothing
              (Just (Subjective attributes))
          )
      )
      Nothing
      Nothing
      []
  )
  where
  attributes = coordinatedOf Nothing (adjectiveOf "long" [])
    ( NonEmptyArray.cons' (understood "and" (adjectiveOf "dry" []))
        [ conjunction "and" (adjectiveOf "dusty" []) ]
    )

joinedPredicates ∷ String → Maybe String → Analysis
joinedPredicates sentence object = analysisOf sentence []
  (SimpleSentence { subject: noun "James", predicate })
  where
  predicate = predicateOf conjuncts (map noun object) []
  conjuncts = coordinatedOf Nothing (verb "reads")
    (NonEmptyArray.singleton (understood "and" (verb "recites")))
  verb word = partOf { words: NonEmptyArray.singleton word, modifiers: [] }
    Nothing
  noun word = single (phrase word [])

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
