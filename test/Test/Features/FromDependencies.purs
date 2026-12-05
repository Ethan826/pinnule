-- | The bridge on every CoNLL-U fixture (P2-T06, P2-T06b): each of the 41
-- | Stanza captures, the 7 with enhanced edges and each hand-written
-- | fixture gives exactly the outcome written for it before the code,
-- | readings in order, and the fixtures and their expected files match
-- | one to one. The plan's pins are checked by count as well.
module Test.Features.FromDependencies (fromDependenciesSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (hush, isRight)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), Replacement(..), replaceAll)
import Format.Analysis (decodeAnalysis)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Test.Conllu.Expected (Expected(..), expectedOf)
import Test.Conllu.Files
  ( captureExpected
  , captureFile
  , captureIds
  , capturesDirectory
  , enhancedDirectory
  , enhancedExpected
  , enhancedFile
  , enhancedIds
  , idsWithSuffix
  , writtenDirectory
  , writtenExpected
  , writtenFile
  , writtenIds
  )
import Test.Conllu.Verdict (bridged, decoded, mismatches)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | The number of captures (P2-T06, "Before the session").
captureCount ∷ Int
captureCount = 41

fromDependenciesSpec ∷ Spec Unit
fromDependenciesSpec = describe "Features.FromDependencies, the fixtures" do
  it "has one expected file for each capture and no other" do
    captures ← liftEffect (idsWithSuffix ".conllu" capturesDirectory)
    expected ← liftEffect
      (idsWithSuffix ".json" (capturesDirectory <> "/expected"))
    captures `shouldEqual` Array.sort captureIds
    expected `shouldEqual` Array.sort captureIds
    Array.length captures `shouldEqual` captureCount
  it "has one expected file for each written fixture and no other" do
    written ← liftEffect (idsWithSuffix ".conllu" writtenDirectory)
    expected ← liftEffect (idsWithSuffix ".json" writtenDirectory)
    written `shouldEqual` writtenIds
    expected `shouldEqual` writtenIds
  it "has one expected file for each enhanced capture and no other" do
    enhanced ← liftEffect (idsWithSuffix ".conllu" enhancedDirectory)
    expected ← liftEffect
      (idsWithSuffix ".json" (enhancedDirectory <> "/expected"))
    enhanced `shouldEqual` enhancedIds
    expected `shouldEqual` enhancedIds
  describe "each capture gives its expected outcome" do
    for_ captureIds captureMatches
  describe "each enhanced capture gives its expected outcome" do
    for_ enhancedIds enhancedMatches
  describe "gives the plan's number of readings" do
    for_ readingCounts readingCountMatches
  describe "each written fixture gives its expected outcome" do
    for_ writtenIds writtenMatches
  it "decodes Windows line endings, alone and with the rest, as clean" do
    clean ← readText (writtenFile "normal-clean")
    isRight (decoded clean) `shouldEqual` true
    decoded (windows clean) `shouldEqual` decoded clean
    decoded (byteOrderMark <> windows clean <> "\r\n\r\n")
      `shouldEqual` decoded clean
  describe "gives the corpus reference itself" do
    for_ referenceIds givesReference

captureMatches ∷ String → Spec Unit
captureMatches id = it id (fixtureMatches (captureFile id) (captureExpected id))

writtenMatches ∷ String → Spec Unit
writtenMatches id = it id (fixtureMatches (writtenFile id) (writtenExpected id))

enhancedMatches ∷ String → Spec Unit
enhancedMatches id =
  it id (fixtureMatches (enhancedFile id) (enhancedExpected id))

-- | The readings the plan pins (Review Focus): "grammar" shared or
-- | "recite"'s own in N08; one reading where it lies between the
-- | conjuncts (N09) or another part has an object (S04); one where
-- | complete enhanced edges keep it "recite"'s own (E05).
readingCounts ∷ Array { file ∷ String, readings ∷ Int }
readingCounts =
  [ { file: captureFile "N08", readings: 2 }
  , { file: captureFile "N09", readings: 1 }
  , { file: captureFile "S04", readings: 1 }
  , { file: enhancedFile "E05", readings: 1 }
  ]

readingCountMatches ∷ { file ∷ String, readings ∷ Int } → Spec Unit
readingCountMatches pin = it pin.file do
  text ← readText pin.file
  map readingCount (hush (bridged text)) `shouldEqual` Just pin.readings
  where
  readingCount analysis = NonEmptyArray.length analysis.alternatives

-- | The capture maps to its row's reference analysis in the corpus.
givesReference ∷ String → Spec Unit
givesReference id = it id do
  text ← readText (captureFile id)
  reference ← decodeAnalysis <$> readText (corpusFile id)
  isRight reference `shouldEqual` true
  hush (bridged text) `shouldEqual` hush reference

-- | Captures whose expected outcome is the corpus reference: range-row
-- | possessives, "James I" and "King James's" as names, and "was
-- | beheaded" as the verb's words (P2-T06, Tests).
referenceIds ∷ Array String
referenceIds = [ "C20", "C22", "C24", "C25" ]

corpusFile ∷ String → String
corpusFile id = "docs/corpus/phase-2/" <> id <> ".json"

byteOrderMark ∷ String
byteOrderMark = "\xFEFF"

-- | The text with each line feed after a carriage return.
windows ∷ String → String
windows = replaceAll (Pattern "\n") (Replacement "\r\n")

-- | The fixture's outcome against its expected file; a fixture that
-- | decodes as another does is compared with that one's decoding.
fixtureMatches ∷ String → String → Aff Unit
fixtureMatches file expectedFile = do
  text ← readText file
  expected ← expectedOf <$> readText expectedFile
  case expected of
    DecodesAs other → decodesAs other text
    _ → matches expected text

-- | The text decodes as the clean fixture does, and that decodes.
decodesAs ∷ String → String → Aff Unit
decodesAs other text = do
  clean ← readText (writtenFile other)
  isRight (decoded clean) `shouldEqual` true
  decoded text `shouldEqual` decoded clean

matches ∷ Expected → String → Aff Unit
matches expected text = mismatches expected (bridged text) `shouldEqual` []

readText ∷ String → Aff String
readText file = liftEffect (readTextFile UTF8 file)
