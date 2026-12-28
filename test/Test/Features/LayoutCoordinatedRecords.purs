-- | The conjunctions and last words the oracles let cross a dashed line
-- | (G4b ruling 5, owner's ruling R10), on "The mental yet gray powers
-- | sin deliberately yet presumptuously." drawn with the fixed metric and
-- | the fixtures' settings, its font descending 600 below the base and its
-- | "y" and "g" inked 700 down. The dashed lines stand 200 + 100 + 1120 +
-- | 363 = 1783 down, past 75 + 1680, so that "yet"'s ink box and full box
-- | both cross its line and its letters above the base do not;
-- | "presumptuously"'s full box crosses the end of its line on its slant,
-- | and its letters above the base lie past that slant. Each check is
-- | made against the drawing as laid out and against one planted fault at
-- | a time. A slant planted hanging from a recorded line must keep a hair,
-- | 100, from "yet"'s "y", as every slant hanging from a word's line
-- | must from its descenders (P2-T04d ruling 6). A word's descender box
-- | that reaches "yet"'s ink box below the word's own box is reported
-- | (ruling R22). An exact copy of a dashed line answers no record, so
-- | "yet" meets it with its whole ink box.
module Test.Features.LayoutCoordinatedRecords
  ( layoutCoordinatedRecordsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String (Pattern(..), contains)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Fragment (Crossing)
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Label)
import Domain.TextMetrics (TextMetrics, mkLength, noLength)
import Effect.Aff (Aff)
import Features.Layout (Crossed)
import Features.Layout.Style (Style, StyleErrors, mkStyle)
import JS.BigInt as BigInt
import Test.CoordinationChecks (coordinatedFaults, dashedFaults)
import Test.CoordinationLayout (checkedAll)
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaultsWith)
import Test.DrawingShapes (labelOf, placedStroke)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (descendingMetrics)
import Test.RecordedAnalyses (plainGroups, yetGroups)
import Test.RecordedPlants
  ( aUnit
  , dashCopied
  , descenderOver
  , handedOver
  , moved
  , plantedIn
  , ranOn
  , recordedOnSecond
  , replacedIn
  , slantBeside
  , still
  , strokeAcross
  , unlabeled
  , unslanted
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutCoordinatedRecordsSpec ∷ Spec Unit
layoutCoordinatedRecordsSpec =
  describe "Features.Layout, the labels a dashed line lets cross it" do
    it "passes the recorded conjunctions and the last words, as drawn" do
      withLaid \laid → coordinatedFaults metrics textGap laid `shouldEqual` []
    it "stands every line at the second depth, 1783, whatever the words" do
      withLaidOf yetGroups \descending → withLaidOf plainGroups \plain →
        map depthOf (descending.crossings <> plain.crossings)
          `shouldEqual` Array.replicate 4 (Just 1783)
    it "reports each conjunction once the records are taken away" do
      withLaid \laid →
        named "\"yet\""
          (dashedIn laid { crossings = map unlabeled laid.crossings })
          `shouldEqual` 2
    it
      ( "reports each conjunction across its line once the records are "
          <> "taken away, in the general clearance oracle too"
      )
      do
        withLaid \laid →
          map (acrossLines laid "\"yet\"")
            [ clearanceIn laid
            , clearanceIn laid { crossings = map unlabeled laid.crossings }
            ]
            `shouldEqual` [ 0, 2 ]
    it "reports a second yet planted in its exact place, or a unit lower"
      do
        withLaid \laid → withFirst "yet" laid \yet →
          map (named "\"yet\"" <<< dashedIn <<< plantedIn laid)
            [ yet, moved still aUnit yet ]
            `shouldEqual` [ 1, 1 ]
    it
      ( "reports a second yet planted in its exact place across its line, "
          <> "in the general clearance oracle too"
      )
      do
        withLaid \laid → withFirst "yet" laid \yet →
          acrossLines laid "\"yet\"" (clearanceIn (plantedIn laid yet))
            `shouldEqual` 1
    it
      ( "reports a slant hanging from a recorded line a unit inside a hair "
          <> "of yet's descender, and not one a hair away"
      )
      do
        withLaid \laid → withFirst "yet" laid \yet →
          map (\nearness → nearY (clearanceIn (slantBeside nearness yet laid)))
            [ 0, 1 ]
            `shouldEqual` [ 0, 1 ]
    it
      ( "reports a word's descender past its box overlapping yet's ink, "
          <> "and not one touching it"
      )
      do
        withLaid \laid → withFirst "yet" laid \yet →
          map (overG <<< clearanceIn <<< plantedIn laid <<< gOver yet)
            [ 0, 1 ]
            `shouldEqual` [ 0, 1 ]
    it "reports yet across an exact copy of its line, in both oracles" do
      withLaid \laid →
        [ named "\"yet\"" (dashedIn (dashCopied laid))
        , acrossLines laid "\"yet\"" (clearanceIn (dashCopied laid))
        ]
          `shouldEqual` [ 1, 1 ]
    it "reports another word drawn in a conjunction's place, not it" do
      withLaid \laid → withFirst "yet" laid \yet →
        named "\"nor\"" (dashedIn (replacedIn laid yet yet { text = "nor" }))
          `shouldEqual` 1
    it "reports another group's conjunction across this group's line" do
      withLaid \laid → withFirst "yet" laid \yet →
        named "\"yet\""
          (dashedIn (recordedOnSecond (moved aUnit still yet) laid))
          `shouldEqual` 1
    it "reports a stroke planted across a dashed line" do
      withLaid \laid → withFirst "yet" laid \yet →
        Array.length (dashedIn (strokeAcross yet laid)) `shouldEqual` 1
    it "passes the last word's descent over its line's end, by its body" do
      withLaid \laid →
        map (named lastWord)
          [ dashedIn laid
          , clearanceIn laid
          , dashedIn laid { crossings = map unslanted laid.crossings }
          ]
          `shouldEqual` [ 0, 0, 1 ]
    it "reports the last word's body on its line run on past its slant" do
      withLaid \laid →
        map (named lastWord) (bothIn (ranOn laid)) `shouldEqual` [ 1, 1 ]
    it "reports the last word across its line as another group's" do
      withLaid \laid →
        map (named lastWord) (bothIn (handedOver laid)) `shouldEqual` [ 1, 1 ]
    it "reports both words where a second is planted on the last slant" do
      withLaid \laid → withFirst "presumptuously" laid \word →
        named lastWord (dashedIn (plantedIn laid word)) `shouldEqual` 2

-- | The fixed metric at 1600, its font descending 600, "y" and "g" inked
-- | 700 down across their whole advance.
metrics ∷ TextMetrics
metrics = (descendingMetrics inks) { descent = deep }
  where
  inks =
    [ Tuple "y" { left: 0, right: 960, depth: 700 }
    , Tuple "g" { left: 0, right: 960, depth: 700 }
    ]
  deep = fromMaybe noLength (mkLength (fromInt 600))

textGap ∷ Units
textGap = fixtureSettings.textGap

-- | The verb's group's last word, as faults name it. Its slant hangs from
-- | the predicate's line, beside no divider, so the word spans its
-- | dashed line's height.
lastWord ∷ String
lastWord = "\"presumptuously\""

-- | How far below the line the recorded dashed line's center stands.
depthOf ∷ Crossing → Maybe Int
depthOf crossing = BigInt.toInt (toBigInt from.y)
  where
  Point from = crossing.line.from

-- | The one drawing of the two groups with its records, laid out when the
-- | test runs.
withLaid ∷ (Crossed → Aff Unit) → Aff Unit
withLaid = withLaidOf yetGroups

-- | The one drawing of the analysis with its records, laid out when the
-- | test runs.
withLaidOf ∷ Analysis → (Crossed → Aff Unit) → Aff Unit
withLaidOf analysis check = deferred \_ → either fail check (laidOut unit)
  where
  styled _ =
    mkStyle metrics fixtureSettings ∷ Either (Variant (StyleErrors ())) Style
  laidOut _ = do
    style ← lmap show (styled unit)
    drawings ← checkedAll style analysis
    case drawings of
      [ laid ] → Right laid
      _ → Left "not one drawing"

-- | The first label with the text given, or the test failed.
withFirst ∷ String → Crossed → (Label → Aff Unit) → Aff Unit
withFirst text laid check = either fail check
  (note ("no " <> text) (Array.find hasText labels))
  where
  labels = Array.mapMaybe labelOf laid.drawing.primitives
  hasText label = label.text == text

-- | How many faults name the shape given.
named ∷ String → Array String → Int
named shape faults =
  Array.length (Array.filter (contains (Pattern shape)) faults)

-- | How many faults name a stroke within a hair of "yet"'s "y".
nearY ∷ Array String → Int
nearY = named "comes within 100 of the descender of \"y\" in label \"yet\""

-- | A word "g" whose descender reaches the overlap given into the label.
gOver ∷ Label → Int → Label
gOver label overlap = descenderOver overlap label

-- | How many faults name "yet"'s ink overlapping a planted "g"'s
-- | descender.
overG ∷ Array String → Int
overG = named
  "label \"yet\" overlaps the descender of \"g\" in label \"g\""

-- | How many faults name a recorded dashed line crossing the shape given.
acrossLines ∷ Crossed → String → Array String → Int
acrossLines laid shape faults = Array.length (Array.filter across faults)
  where
  lines = map (_.name <<< placedStroke <<< _.line) laid.crossings
  across fault = contains (Pattern shape) fault
    && Array.any (\line → contains (Pattern (line <> " crosses ")) fault)
      lines

dashedIn ∷ Crossed → Array String
dashedIn laid = dashedFaults metrics textGap laid.crossings laid.drawing

clearanceIn ∷ Crossed → Array String
clearanceIn laid = clearanceFaultsWith laid.crossings metrics textGap
  laid.drawing

bothIn ∷ Crossed → Array (Array String)
bothIn laid = [ dashedIn laid, clearanceIn laid ]
