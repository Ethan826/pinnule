-- | The Phase 3 acceptance corpus (`docs/corpus/phase-3.md`), drawn so far
-- | for P3-T01's and P3-T02b's rows and DS03 to DS07. Each reference
-- | analysis is `docs/corpus/phase-3/<ID>.json`, in format 2. Every file
-- | must be listed in the table, and every row drawn so far must have its
-- | file. Each decodes to the analysis built by hand
-- | (`Test.ComplementAnalyses`, `Test.RelativeAnalyses`) for the sentence
-- | the table gives, validates, and is drawn in EB Garamond with no
-- | bounds, clearance or connector fault and its expected connectors; its
-- | drawing is written to `.build/corpus/` for the owner, as `pinnule
-- | render` writes it.
module Test.CorpusPhaseThree (corpusPhaseThreeSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), joinWith, stripSuffix)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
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
import Test.RelativeConnectors (connectorFaultsOf, connectorsOf)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.FontDisk (garamondDrawerFiles)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Reference = { id ∷ String, analysis ∷ Analysis }

corpusTable ∷ String
corpusTable = "docs/corpus/phase-3.md"

corpusDirectory ∷ String
corpusDirectory = "docs/corpus/phase-3"

drawingDirectory ∷ String
drawingDirectory = ".build/corpus"

-- | The tranches whose rows must have a reference file.
trancheDrawn ∷ Array String
trancheDrawn = [ "P3-T01", "P3-T02b" ]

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
  it "draws each in EB Garamond with no bounds or clearance fault"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          for_ references \reference →
            either (failedFor reference) (faultless metrics reference)
              (drawnAll style reference.analysis)
  it "writes each drawing to .build/corpus as pinnule render draws it"
    $ deferred \_ → do
        liftEffect (mkdir' drawingDirectory { recursive: true, mode: perms })
        for_ references writeDrawing
  where
  perms = mkPerms all all all

tableOf ∷ Unit → Aff (Array TableRow)
tableOf _ = tableRows <$> readText corpusTable

fileOf ∷ String → String
fileOf id = corpusDirectory <> "/" <> id <> ".json"

-- | Every drawing of the reference has no bounds or clearance fault, and
-- | no connector crossing anything (`Test.RelativeConnectors`); it draws
-- | one connector for each relative clause (P3-T02b).
faultless ∷ TextMetrics → Reference → Array Drawing → Aff Unit
faultless metrics reference drawings =
  { id: reference.id
  , faults: Array.concatMap faultsOf drawings
  , connectors: Array.length (Array.concatMap connectorsOf drawings)
  }
    `shouldEqual`
      { id: reference.id, faults: [], connectors: connectorCount reference.id }
  where
  faultsOf drawing = boundsFaults metrics drawing
    <> clearanceFaults metrics (garamondSettings unit).textGap drawing
    <> connectorFaultsOf metrics drawing

-- | How many relative clauses the row's analysis holds.
connectorCount ∷ String → Int
connectorCount id
  | Array.elem id [ "DS06", "DS07" ] = 2
  | Array.elem id [ "D01", "D02", "D03", "D04", "D05", "D06", "D07" ] = 0
  | otherwise = 1

failedFor ∷ Reference → String → Aff Unit
failedFor reference reason = fail (reference.id <> ": " <> reason)

readText ∷ String → Aff String
readText path = liftEffect (readTextFile UTF8 path)

drawnSoFar ∷ TableRow → Boolean
drawnSoFar row = Array.elem row.tranche trancheDrawn
  || Array.elem row.id supplementalDrawn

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
  , missing: map _.id (Array.filter missing (Array.filter drawnSoFar rows))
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
