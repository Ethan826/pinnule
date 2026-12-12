-- | The Phase 3 acceptance corpus (`docs/corpus/phase-3.md`), drawn so far
-- | for P3-T01's, P3-T02b's and P3-T02c's rows and DS03 to DS07, P3-T02c's
-- | also with the fixed metric; DS11 must have its file, which
-- | `Test.Format.AnalysisPossessiveAdverbs` refuses at its path. Each reference
-- | analysis is `docs/corpus/phase-3/<ID>.json`, in format 2. Every file
-- | must be listed in the table, and every row drawn so far must have its
-- | file. Each decodes to the analysis built by hand
-- | (`Test.ComplementAnalyses`, `Test.RelativeAnalyses`) for the sentence
-- | the table gives, validates, and is drawn in EB Garamond with no
-- | bounds, clearance or connector fault and its expected connectors,
-- | every row and metric the sweep completes pinned (`Test.CorpusSweep`); its
-- | drawing is written to `.build/corpus/` for the owner, as `pinnule
-- | render` writes it.
module Test.CorpusPhaseThree (corpusPhaseThreeSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Traversable (for)
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), joinWith, stripSuffix)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, readdir, writeTextFile)
import Program.Render (checkedAnalysis, documentsFor, drawerFor)
import Test.ComplementAnalyses
  ( bluntAndCallous
  , brightAndHot
  , fascinatingAndTreacherous
  , lifeOfTheSentence
  , slangIsVulgar
  , tastesAndSmells
  , victoriaQueen
  )
import Test.CorpusTable (TableRow, tableRows)
import Test.PossessiveAdverbAnalyses
  ( depotIsAPlace
  , unhappyIsTheMan
  , youthIsTheTime
  )
import Test.RelativeAnalyses
  ( dogThatBitTheMan
  , heDidWhatWasRight
  , heWhoHesitates
  , manWhoKnowsAndWoman
  , manWhomISaw
  , measuresAdamsFramed
  , menWhoWroteLetters
  , placeToWhichYouReferred
  , sagesTheWorldSaw
  , sheThatISpokeTo
  , theyThatTouchPitch
  )
import Test.CorpusSweep (Reference, fixedRows, swept, sweptPairs)
import Test.Deferred (deferred)
import Test.FontDisk (garamondDrawerFiles)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

corpusTable ∷ String
corpusTable = "docs/corpus/phase-3.md"

corpusDirectory ∷ String
corpusDirectory = "docs/corpus/phase-3"

drawingDirectory ∷ String
drawingDirectory = ".build/corpus"

-- | The tranches whose rows must have a reference file.
trancheDrawn ∷ Array String
trancheDrawn = [ "P3-T01", "P3-T02b", "P3-T02c" ]

-- | The supplemental fixtures that must have a reference file which is
-- | refused, not drawn: DS11 (P3-T02c, "whose" on a phrase's object).
refusedFixtures ∷ Array String
refusedFixtures = [ "DS11" ]

-- | The supplemental fixtures that must have a reference file, which
-- | name no tranche: DS03 to DS07 (P3-T02b); DS08 to DS10 wait for theirs.
supplementalDrawn ∷ Array String
supplementalDrawn = [ "DS03", "DS04", "DS05", "DS06", "DS07" ]

-- | Each reference analysis drawn so far, in the table's order.
references ∷ Array Reference
references =
  [ { id: "D01", analysis: slangIsVulgar }
  , { id: "D02", analysis: lifeOfTheSentence }
  , { id: "D03", analysis: fascinatingAndTreacherous }
  , { id: "D04", analysis: brightAndHot }
  , { id: "D05", analysis: tastesAndSmells }
  , { id: "D06", analysis: victoriaQueen }
  , { id: "D07", analysis: bluntAndCallous }
  , { id: "D08", analysis: theyThatTouchPitch }
  , { id: "D09", analysis: measuresAdamsFramed }
  , { id: "D10", analysis: sheThatISpokeTo }
  , { id: "D11", analysis: placeToWhichYouReferred }
  , { id: "D12", analysis: unhappyIsTheMan }
  , { id: "D13", analysis: depotIsAPlace }
  , { id: "D14", analysis: youthIsTheTime }
  , { id: "D15", analysis: sagesTheWorldSaw }
  , { id: "D16", analysis: heDidWhatWasRight }
  , { id: "DS03", analysis: manWhomISaw }
  , { id: "DS04", analysis: heWhoHesitates }
  , { id: "DS05", analysis: manWhoKnowsAndWoman }
  , { id: "DS06", analysis: menWhoWroteLetters }
  , { id: "DS07", analysis: dogThatBitTheMan }
  ]

corpusPhaseThreeSpec ∷ Spec Unit
corpusPhaseThreeSpec = describe "the Phase 3 corpus" do
  it "lists every reference file, and has one for every row drawn"
    $ deferred \_ → do
        rows ← tableOf unit
        files ← liftEffect (readdir corpusDirectory)
        map _.id (Array.filter drawnSoFar rows)
          `shouldEqual` map _.id references
        inventoryOf rows files `shouldEqual` { unlisted: [], missing: [] }
  it "names a stray file, and a row drawn so far that has no file"
    $ deferred \_ → do
        rows ← tableOf unit
        files ← liftEffect (readdir corpusDirectory)
        inventoryOf rows (Array.delete "D03.json" files <> [ "D99.json" ])
          `shouldEqual` { unlisted: [ "D99.json" ], missing: [ "D03" ] }
  it "decodes each to the analysis built by hand, for the listed sentence"
    $ deferred \_ → do
        rows ← tableOf unit
        for_ references \reference → do
          text ← readText (fileOf reference.id)
          { id: reference.id, decoded: decodedAnalysis text }
            `shouldEqual`
              { id: reference.id, decoded: Right reference.analysis }
          map _.sentence (Array.find (hasId reference.id) rows)
            `shouldEqual` Just reference.analysis.sentence
  it "draws each row in each of its metrics with no fault, every pair swept"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style → do
          garamond ← for references
            ( swept "EB Garamond" metrics (garamondSettings unit).textGap
                (drawnAll style)
            )
          fixed ← for (Array.filter fixedToo references)
            ( swept "fixed" referenceMetrics fixtureSettings.textGap
                (drawn fixtureSettings)
            )
          (garamond <> fixed) `shouldEqual` sweptPairs
  it "writes each drawing to .build/corpus as pinnule render draws it"
    $ deferred \_ → do
        liftEffect (mkdir' drawingDirectory { recursive: true, mode: perms })
        for_ references writeDrawing
  where
  perms = mkPerms all all all
  fixedToo reference = Array.elem reference.id fixedRows

tableOf ∷ Unit → Aff (Array TableRow)
tableOf _ = tableRows <$> readText corpusTable

fileOf ∷ String → String
fileOf id = corpusDirectory <> "/" <> id <> ".json"

readText ∷ String → Aff String
readText path = liftEffect (readTextFile UTF8 path)

drawnSoFar ∷ TableRow → Boolean
drawnSoFar row = Array.elem row.tranche trancheDrawn
  || Array.elem row.id supplementalDrawn

-- | Whether the row must have a reference file: drawn so far, or a
-- | refusal fixture.
needsFile ∷ TableRow → Boolean
needsFile row = drawnSoFar row || Array.elem row.id refusedFixtures

hasId ∷ String → TableRow → Boolean
hasId id row = row.id == id

-- | The files in the corpus directory that no row lists, and the IDs of
-- | the rows of the tranches drawn so far that have no file.
inventoryOf
  ∷ Array TableRow
  → Array String
  → { unlisted ∷ Array String, missing ∷ Array String }
inventoryOf rows files =
  { unlisted: Array.filter unlisted files
  , missing: map _.id (Array.filter missing (Array.filter needsFile rows))
  }
  where
  unlisted file = maybe true (not <<< listed)
    (stripSuffix (Pattern ".json") file)
  listed id = Array.any (hasId id) rows
  missing row = not (Array.elem (row.id <> ".json") files)

-- | Writes the reference's one drawing, `<ID>.svg`, as `pinnule render`
-- | draws it in EB Garamond, and reads it back.
writeDrawing ∷ Reference → Aff Unit
writeDrawing reference = do
  text ← readText (fileOf reference.id)
  files ← liftEffect garamondDrawerFiles
  either refuse writeOne (documentsOf files text)
  where
  path = drawingDirectory <> "/" <> reference.id <> ".svg"
  refuse reasons = fail (reference.id <> ": " <> joinWith "; " reasons)
  documentsOf files text = do
    drawer ← drawerFor "eb-garamond" files
    valid ← checkedAnalysis text
    NonEmptyArray.toArray <$> documentsFor drawer valid
  writeOne documents = for_ (Array.head documents) \document → do
    liftEffect (writeTextFile UTF8 path document)
    written ← readText path
    written `shouldEqual` document
