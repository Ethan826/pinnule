-- | Bounds and clearance over generated compound appositives (P2-T05b):
-- | every combination of host (a subject, a direct object, the object of
-- | a preposition), two to five conjuncts, and shared modifiers or none
-- | (`Test.AppositiveAnalysisGenerators`), each written out as JSON v2 and
-- | decoded back to the analysis it was written from, then drawn with the
-- | fixed metric and the fixtures' settings and with EB Garamond and the
-- | reference settings. Each drawing has no bounds or clearance fault,
-- | curves included, and holds its conjuncts' words, its joiners' labels
-- | and exactly two curves; and the combinations are read back from the
-- | analyses themselves, so a generator that dropped one is caught.
module Test.Features.LayoutAppositivesGenerated
  ( layoutAppositivesGenerated
  ) where

import Prelude

import Control.Alt ((<|>))
import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Grammar
  ( Analysis
  , Clause
  , NounPhrase
  , PredicatePart
  , Sentence(..)
  , predicateParts
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Modifier
  ( Appositive(..)
  , CompoundAppositive
  , Nominal
  , PrepPhrase(..)
  , nominalConjuncts
  )
import Domain.Geometry (Units)
import Domain.Grammar.VerbModifier as VerbModifier
import Domain.Primitive (Drawing, Primitive(..), directionX)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.AppositiveAnalysisGenerators
  ( Generated
  , Host(..)
  , combinations
  , genEveryCombination
  )
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (box, drawn, fixtureSettings, level)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck.Gen (randomSample')
import Test.Sampled (SampledGroup, Sizes, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | How many times every combination is generated afresh.
sizes ∷ Sizes
sizes = { small: 1, full: 5 }

layoutAppositivesGenerated ∷ SampledGroup
layoutAppositivesGenerated =
  { path: [ "Features.Layout, generated compound appositives" ]
  , checks:
      [ sampled sizes "emits every host, count and sharing, read back"
          emitsEvery
      , sampled sizes "draws each whole and faultless with the fixed metric"
          (drawsEach fixedDrawings)
      , sampled sizes "draws each whole and faultless in EB Garamond"
          garamondEach
      , sampled sizes "counts a dropped joiner whose text another shares"
          \_ → shortfalls oneAnd [ "a", "and", "b", "and", "c" ]
            `shouldEqual` [ "1 labels \"and\", wanted 2" ]
      , sampled sizes "does not use a level word to count a fork joiner"
          \_ → shortfalls (forkLabels oneAnd) [ "and" ]
            `shouldEqual` [ "0 labels \"and\", wanted 1" ]
      ]
  }
  where
  emitsEvery runs = do
    samples ← liftEffect (randomSample' runs genEveryCombination)
    map (map (readBack <<< _.analysis)) samples
      `shouldEqual` Array.replicate runs (map Just combinations)
  garamondEach runs = withGaramond (garamondSettings unit) \metrics style →
    drawsEach (garamondDrawings metrics style) runs

-- | Every combination, generated `runs` times, drawn with no problem.
drawsEach ∷ (Generated → Array String) → Int → Aff Unit
drawsEach problemsOf runs = do
  samples ← liftEffect (randomSample' runs genEveryCombination)
  for_ samples \generated →
    Array.concatMap problemsOf generated `shouldEqual` []

fixedDrawings ∷ Generated → Array String
fixedDrawings generated = problemsIn generated
  (faultsOf referenceMetrics fixtureSettings.textGap)
  (throughFormat generated.analysis >>= drawn fixtureSettings)

garamondDrawings ∷ TextMetrics → Style → Generated → Array String
garamondDrawings metrics style generated = problemsIn generated
  (faultsOf metrics (garamondSettings unit).textGap)
  (throughFormat generated.analysis >>= drawnAll style)

-- | Each drawing's faults, each label it lacks, and a count of curves
-- | other than two, named with the combination; or why nothing was
-- | drawn.
problemsIn
  ∷ Generated
  → (Drawing → Array String)
  → Either String (Array Drawing)
  → Array String
problemsIn generated faults outcome = either pure (Array.concatMap ofDrawing)
  outcome
  where
  named problem = show generated.host <> " " <> show generated.count
    <> " "
    <> show generated.shared
    <> ": "
    <> problem
  ofDrawing drawing = map named
    ( faults drawing
        <> shortfalls drawing (generated.conjuncts <> generated.joiners)
        <> shortfalls (forkLabels drawing) generated.joiners
        <> curvesOtherThanTwo drawing
    )

-- | Vertical labels are fork conjunctions. A noun may also spell "x".
forkLabels ∷ Drawing → Drawing
forkLabels drawing = drawing
  { primitives = Array.filter isForkLabel drawing.primitives }
  where
  isForkLabel primitive = case primitive of
    LabelPrimitive label → isVertical label
    _ → false
  isVertical label = directionX label.direction == 0

-- | Each wanted text the drawing writes as a label fewer times than it
-- | is wanted, so that a dropped conjunct or joiner is caught even when
-- | another writes the same text.
shortfalls ∷ Drawing → Array String → Array String
shortfalls drawing wanted = Array.mapMaybe shortOf (Array.nub wanted)
  where
  shortOf text
    | labelCount drawing text < timesIn text = Just (shortBy text)
    | otherwise = Nothing
  timesIn text = Array.length (Array.filter (_ == text) wanted)
  shortBy text = show (labelCount drawing text) <> " labels "
    <> show text
    <> ", wanted "
    <> show (timesIn text)

-- | A drawing of three conjuncts that has lost one of its two "and"s.
oneAnd ∷ Drawing
oneAnd =
  { bounds: box (-20000) (-20000) 20000 20000
  , primitives:
      [ level "a" 0 0, level "and" 0 1000, level "b" 0 2000, level "c" 0 3000 ]
  }

-- | How many times the drawing writes the text as a label.
labelCount ∷ Drawing → String → Int
labelCount drawing text = Array.length
  (Array.filter isLabel drawing.primitives)
  where
  isLabel primitive = case primitive of
    LabelPrimitive label → label.text == text
    _ → false

curvesOtherThanTwo ∷ Drawing → Array String
curvesOtherThanTwo drawing = Array.filter (_ /= "2 curves")
  [ show (Array.length (Array.filter isCurve drawing.primitives))
      <> " curves"
  ]
  where
  isCurve primitive = case primitive of
    CurvePrimitive _ → true
    _ → false

-- | The analysis written as JSON v2 and decoded, or why decoding did not
-- | give back the analysis it was written from.
throughFormat ∷ Analysis → Either String Analysis
throughFormat analysis = case decodedAnalysis (encodedAnalysis analysis) of
  Right decoded | decoded == analysis → Right decoded
  outcome → Left (changedBy outcome)
  where
  changedBy outcome = "format v2 changed the analysis: " <> show outcome

faultsOf ∷ TextMetrics → Units → Drawing → Array String
faultsOf metrics textGap drawing = boundsFaults metrics drawing
  <> clearanceFaults metrics textGap drawing

type Read = { host ∷ Host, count ∷ Int, shared ∷ Boolean }

-- | Where the analysis's compound appositive stands, how many conjuncts it
-- | has and whether they share modifiers, read from the analysis alone.
readBack ∷ Analysis → Maybe Read
readBack analysis = case NonEmptyArray.head analysis.alternatives of
  SimpleSentence clause → clauseRead clause

clauseRead ∷ Clause → Maybe Read
clauseRead clause = case predicateParts clause.predicate of
  Single part → partRead clause part
  Coordinated _ → Nothing

-- | On the subject, the part's object or a phrase's object on its verb.
partRead ∷ Clause → PredicatePart → Maybe Read
partRead clause part = onNominal OnSubject clause.subject
  <|> (part.directObject >>= onNominal OnObject)
  <|> Array.head (Array.mapMaybe onPhrase part.verb.modifiers)
  where
  onPhrase modifier = case modifier of
    VerbModifier.Prepositional (PrepPhrase phrase) →
      onNominal OnPhraseObject phrase.object
    _ → Nothing

-- | The compound appositive on the nominal's one noun phrase, as read
-- | back, if it has one.
onNominal ∷ Host → Nominal → Maybe Read
onNominal host nominal = case nominalConjuncts nominal of
  Single phrase → phraseRead host phrase
  Coordinated _ → Nothing

phraseRead ∷ Host → NounPhrase → Maybe Read
phraseRead host phrase = case phrase.appositive of
  Just (CompoundAppositive compound) → Just (readOf host compound)
  _ → Nothing

readOf
  ∷ Host → CompoundAppositive → { host ∷ Host, count ∷ Int, shared ∷ Boolean }
readOf host compound =
  { host
  , count: 1 + NonEmptyArray.length compound.rest
  , shared: not (Array.null compound.shared)
  }
