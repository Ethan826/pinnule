-- | The Phase 2 acceptance corpus (owner decision 5; P2-T02 ruling 6).
-- | Each reference analysis is `docs/corpus/phase-2/<ID>.json`, in format
-- | 2; its source and scan page stay in `docs/corpus/phase-2.md`. Every
-- | file must be listed there, and every row of the tranches drawn so far
-- | must have its file. Each decodes to the analysis built here by hand,
-- | for the sentence the table gives, validates, and is drawn in EB
-- | Garamond with no bounds or clearance fault; its drawing is written to
-- | `.build/corpus/` for the owner, as `pinnule render` writes it. P2-T02's
-- | rows are drawn byte for byte as that tranche drew them (P2-T03
-- | ruling 5), kept in `test/fixtures/p2-t02-corpus/`.
module Test.Corpus (corpusSpec, drawnAsKept) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.FoldableWithIndex (forWithIndex_)
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), stripSuffix)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, readdir, writeTextFile)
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
import Test.CorpusFiles
  ( corpusDirectory
  , decodedOf
  , documentsOf
  , sharedCorpus
  , sharedRows
  )
import Test.CorpusTable (TableRow)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.PhraseAnalyses
  ( diedIntoNoon
  , justBelowTheFalls
  , observatoryInEurope
  , onlyInTheAtmosphere
  , pitchOfTheNote
  )
import Test.Deferred (deferred)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Reference = { id ∷ String, analysis ∷ Analysis }

drawingDirectory ∷ String
drawingDirectory = ".build/corpus"

-- | The tranches whose rows must have a reference file.
trancheDrawn ∷ Array String
trancheDrawn = [ "P2-T02", "P2-T03", "P2-T04" ]

-- | The supplemental rows drawn so far, which the table gives no tranche
-- | (P2-T04 ruling 7).
supplementalDrawn ∷ Array String
supplementalDrawn = [ "S01", "S02", "S03", "S04" ]

-- | Where P2-T02's drawings of its rows are kept, byte for byte, so that
-- | later tranches can show they leave them as they were.
earlierDrawings ∷ String
earlierDrawings = "test/fixtures/p2-t02-corpus"

-- | Where P2-T03's drawings of its rows are kept, byte for byte, taken
-- | before P2-T04 changed layout (P2-T04 ruling 6).
phraseDrawings ∷ String
phraseDrawings = "test/fixtures/p2-t03-corpus"

-- | Each reference analysis drawn so far, built by hand.
references ∷ Array Reference
references =
  [ { id: "C01", analysis: veryQuietly }
  , { id: "C02", analysis: highlyEnjoyable }
  , { id: "C03", analysis: stillMoreRapidly }
  , { id: "C04", analysis: veryKindly }
  , { id: "C05", analysis: pitchOfTheNote }
  , { id: "C06", analysis: diedIntoNoon }
  , { id: "C07", analysis: onlyInTheAtmosphere }
  , { id: "C08", analysis: justBelowTheFalls }
  , { id: "C09", analysis: observatoryInEurope }
  , { id: "C11", analysis: bothFriendAndFoe }
  , { id: "C16", analysis: formsAndKinds }
  , { id: "C17", analysis: jamesAndJohn }
  , { id: "C18", analysis: moonRevolves }
  , { id: "C19", analysis: everyStalk }
  , { id: "S01", analysis: anxiousWives }
  , { id: "S02", analysis: cottonGrows }
  , { id: "S03", analysis: onSundays }
  , { id: "S04", analysis: jamesStudies }
  ]

corpusSpec ∷ Spec Unit
corpusSpec = describe "the Phase 2 corpus" do
  it "lists every reference file, and has one for every row drawn" do
    rows ← liftEffect sharedRows
    files ← liftEffect (readdir corpusDirectory)
    Array.length rows `shouldEqual` 30
    map _.id (Array.filter drawnSoFar rows)
      `shouldEqual` map _.id references
    inventoryOf rows files `shouldEqual` { unlisted: [], missing: [] }
  it "names a file the table does not list" do
    rows ← liftEffect sharedRows
    files ← liftEffect (readdir corpusDirectory)
    inventoryOf rows (files <> [ "C99.json", "notes.txt" ])
      `shouldEqual` { unlisted: [ "C99.json", "notes.txt" ], missing: [] }
  it "names a row of a tranche drawn so far that has no file" do
    rows ← liftEffect sharedRows
    files ← liftEffect (readdir corpusDirectory)
    inventoryOf rows (Array.delete "C03.json" files)
      `shouldEqual` { unlisted: [], missing: [ "C03" ] }
  it "decodes each to the analysis built by hand, for the listed sentence" do
    rows ← liftEffect sharedRows
    corpus ← liftEffect sharedCorpus
    for_ references \reference → do
      { id: reference.id, decoded: decodedOf corpus reference.id }
        `shouldEqual`
          { id: reference.id, decoded: Just (Right reference.analysis) }
      map _.sentence (Array.find (hasId reference.id) rows)
        `shouldEqual` Just reference.analysis.sentence
  it "draws each in EB Garamond with no bounds or clearance fault"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          for_ references \reference →
            either (failedFor reference) (faultless metrics reference)
              (drawnAll style reference.analysis)
  it "writes each drawing to .build/corpus as pinnule render draws it" do
    liftEffect (mkdir' drawingDirectory { recursive: true, mode: perms })
    for_ references writeDrawings
  it "draws C01 to C04 byte for byte as P2-T02 drew them" do
    for_ [ "C01", "C02", "C03", "C04" ] (drawnAsKept earlierDrawings)
  it "draws C05 to C09 byte for byte as P2-T03 drew them" do
    for_ [ "C05", "C06", "C07", "C08", "C09" ] (drawnAsKept phraseDrawings)
  where
  perms = mkPerms all all all

-- | The row's drawing is the one kept in the directory, byte for byte.
drawnAsKept ∷ String → String → Aff Unit
drawnAsKept directory id = do
  drawn ← documentsOf id
  kept ← readText (directory <> "/" <> id <> ".svg")
  { id, drawn } `shouldEqual` { id, drawn: Right [ kept ] }

-- | Every drawing of the reference has no bounds or clearance fault.
faultless ∷ TextMetrics → Reference → Array Drawing → Aff Unit
faultless metrics reference drawings =
  { id: reference.id, faults: Array.concatMap faultsOf drawings }
    `shouldEqual` { id: reference.id, faults: [] }
  where
  faultsOf drawing = boundsFaults metrics drawing
    <> clearanceFaults metrics (garamondSettings unit).textGap drawing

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
  { unlisted: Array.filter (unlistedIn rows) files
  , missing: map _.id
      (Array.filter (missingFrom files) (Array.filter drawnSoFar rows))
  }

-- | Whether a file in the corpus directory is anything but the JSON of a
-- | listed row.
unlistedIn ∷ Array TableRow → String → Boolean
unlistedIn rows file =
  maybe true unlisted (stripSuffix (Pattern ".json") file)
  where
  unlisted id = not (Array.any (hasId id) rows)

missingFrom ∷ Array String → TableRow → Boolean
missingFrom files row = not (Array.elem (row.id <> ".json") files)

-- | Writes each alternative's drawing, `<ID>.svg` for one and
-- | `<ID>-<n>.svg` from 1 for several, and reads each back.
writeDrawings ∷ Reference → Aff Unit
writeDrawings reference =
  documentsOf reference.id >>= either refuse writeAll
  where
  refuse reason = fail (reference.id <> ": " <> reason)
  writeAll drawings = forWithIndex_ drawings (writeOne (Array.length drawings))
  writeOne count index document = do
    liftEffect (writeTextFile UTF8 (pathOf count index) document)
    written ← readText (pathOf count index)
    written `shouldEqual` document
  pathOf count index
    | count == 1 = single
    | otherwise = numbered index
  single = drawingDirectory <> "/" <> reference.id <> ".svg"
  numbered index = drawingDirectory <> "/" <> reference.id <> "-"
    <> show (index + 1)
    <> ".svg"
