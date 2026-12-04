-- | Bounds and clearance over generated analyses with names, possessives
-- | and appositives (P2-T05), each written out as JSON v2 and decoded
-- | back to the analysis it was written from, then validated, turned into
-- | diagrams and laid out, with the fixed metric and the fixtures'
-- | settings and with EB Garamond and the reference settings. Every
-- | sample pairs a random analysis with a boundary one, and every
-- | boundary analysis is checked to hold each construct: a name, a
-- | possessive with possessives nested two levels below it, and an
-- | appositive on the subject, on a phrase's object and on the object.
module Test.Features.LayoutNamesGenerated (layoutNamesGenerated) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..), fromMaybe, isJust)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Units)
import Domain.Grammar
  ( Analysis
  , PredicatePart
  , Sentence(..)
  , predicateParts
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  )
import Domain.Grammar.Possessive (Possessive, PossessiveModifier(..))
import Domain.Grammar.Possessive as Possession
import Domain.Grammar.VerbModifier as VerbModifier
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.NameAnalysisGenerators
  ( deepestPossessive
  , genBoundaryNames
  , genNames
  )
import Test.QuickCheck (Result, quickCheckGen', (===))
import Test.QuickCheck.Gen (Gen, randomSample')
import Test.Sampled (SampledGroup, Sizes, defaultSizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | The generated properties, with their sample sizes (P2-T04e ruling 4).
layoutNamesGenerated ∷ SampledGroup
layoutNamesGenerated =
  { path: [ "Features.Layout, generated names and appositives" ]
  , checks:
      [ sampled reachSizes
          "every boundary analysis holds each construct at its limit"
          reachesBoundary
      , property defaultSizes "bounds and clearance hold with the fixed metric"
          (fixedHolds <$> genPair)
      , sampled defaultSizes "bounds and clearance hold in EB Garamond"
          garamondProperty
      ]
  }
  where
  reachesBoundary size = do
    sample ← liftEffect (randomSample' size genBoundaryNames)
    map constructsOf sample `shouldEqual` Array.replicate size everyOne
  everyOne =
    { name: true, possessiveDepth: deepestPossessive, appositives: 3 }
  garamondProperty runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect (quickCheckGen' runs (garamondHolds metrics style <$> genPair))

-- | How many boundary analyses the reach is judged on.
reachSizes ∷ Sizes
reachSizes = { small: 5, full: 50 }

genPair ∷ Gen (Tuple Analysis Analysis)
genPair = Tuple <$> genBoundaryNames <*> genNames

-- | Whether the subject is a name, how many possessive levels lie below
-- | its first possessive, and how many noun phrases hold an appositive.
constructsOf
  ∷ Analysis → { name ∷ Boolean, possessiveDepth ∷ Int, appositives ∷ Int }
constructsOf analysis = case NonEmptyArray.head analysis.alternatives of
  SimpleSentence clause → constructsIn (phrasesOf clause)
  where
  phrasesOf clause = subjectPhrases clause.subject
    <> Array.concatMap partPhrases (partsOf clause.predicate)
  partsOf predicate = case predicateParts predicate of
    Single part → [ part ]
    Coordinated _ → []

constructsIn
  ∷ Array NounPhrase
  → { name ∷ Boolean, possessiveDepth ∷ Int, appositives ∷ Int }
constructsIn phrases =
  { name: Array.any isName (Array.take 1 phrases)
  , possessiveDepth: fromMaybe 0
      (maximum (Array.concatMap possessiveDepths phrases))
  , appositives: Array.length (Array.filter hasAppositive phrases)
  }
  where
  isName phrase = case phrase.head of
    Name _ → true
    _ → false
  hasAppositive phrase = isJust phrase.appositive
  possessiveDepths phrase = Array.mapMaybe depthOf phrase.modifiers
  depthOf modifier = case modifier of
    Possessive possessive → Just (levelsBelow possessive)
    _ → Nothing

-- | How many levels of possessives lie below the possessive.
levelsBelow ∷ Possessive → Int
levelsBelow (Possession.Possessive possessive) =
  fromMaybe 0 (maximum (Array.mapMaybe deeper possessive.modifiers))
  where
  deeper modifier = case modifier of
    NestedPossessive nested → Just (oneBelow nested)
    _ → Nothing
  oneBelow nested = 1 + levelsBelow nested

-- | The subject's noun phrases.
subjectPhrases ∷ Nominal → Array NounPhrase
subjectPhrases nominal = case nominalConjuncts nominal of
  Single phrase → [ phrase ]
  Coordinated _ → []

-- | A part's phrases' objects and its direct object.
partPhrases ∷ PredicatePart → Array NounPhrase
partPhrases part = Array.concatMap phraseObject part.verb.modifiers
  <> Array.concatMap subjectPhrases (Array.fromFoldable part.directObject)
  where
  phraseObject modifier = case modifier of
    VerbModifier.Prepositional (PrepPhrase phrase) →
      subjectPhrases phrase.object
    _ → []

fixedHolds ∷ Tuple Analysis Analysis → Result
fixedHolds (Tuple boundary random) = faultsOrReasons
  (traverse (throughFormat >=> drawn fixtureSettings) [ boundary, random ])
  (faultsOf referenceMetrics fixtureSettings.textGap)

garamondHolds ∷ TextMetrics → Style → Tuple Analysis Analysis → Result
garamondHolds metrics style (Tuple boundary random) = faultsOrReasons
  (traverse (throughFormat >=> drawnAll style) [ boundary, random ])
  (faultsOf metrics (garamondSettings unit).textGap)

-- | The analysis written as JSON v2 and decoded, or why decoding did not
-- | give back the analysis it was written from.
throughFormat ∷ Analysis → Either String Analysis
throughFormat analysis = case decodedAnalysis (encodedAnalysis analysis) of
  Right decoded | decoded == analysis → Right decoded
  outcome → Left (changedBy outcome)
  where
  changedBy outcome = "format v2 changed the analysis: " <> show outcome

-- | No faults in any drawing, and no reason nothing was drawn.
faultsOrReasons
  ∷ Either String (Array (Array Drawing)) → (Drawing → Array String) → Result
faultsOrReasons outcome faults = either failed found outcome
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap faults (Array.concat drawings) === []

-- | Bounds and clearance faults, under the metrics and the text gap.
faultsOf ∷ TextMetrics → Units → Drawing → Array String
faultsOf metrics textGap drawing = boundsFaults metrics drawing
  <> clearanceFaults metrics textGap drawing
