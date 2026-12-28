-- | The Phase 2 acceptance corpus (owner decision 5; P2-T02 ruling 6).
-- | Each reference analysis is `docs/corpus/phase-2/<ID>.json`, in format
-- | 2; its source and scan page stay in `docs/corpus/phase-2.md`. Every
-- | file must be listed there, and every row of the tranches drawn so far
-- | must have its file. Each decodes to the analysis built by hand
-- | (`Test.CorpusReferences`),
-- | for the sentence the table gives, validates, and is drawn in EB
-- | Garamond with no bounds or clearance fault; its drawing is written to
-- | `.build/corpus/` for the owner, as `pinnule render` writes it. The
-- | kept drawings of P2-T02 and P2-T03 pin the bytes after G2d.
module Test.Corpus (corpusSpec, drawnAsKept, supersededRows) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.FoldableWithIndex (forWithIndex_)
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), stripSuffix)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, readdir, writeTextFile)
import Test.CorpusFiles
  ( corpusDirectory
  , decodedOf
  , documentsOf
  , sharedCorpus
  , sharedRows
  )
import Test.CorpusReferences (Reference, references)
import Test.CorpusTable (TableRow)
import Test.Deferred (deferred)
import Test.CoordinationChecks (drawingFaults)
import Test.CoordinationLayout (Checked, checkedAll)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

drawingDirectory ∷ String
drawingDirectory = ".build/corpus"

-- | The tranches whose rows must have a reference file.
trancheDrawn ∷ Array String
trancheDrawn =
  [ "P2-T02", "P2-T03", "P2-T04", "P2-T04b", "P2-T05", "P2-T05b" ]

-- | The supplemental rows drawn so far, which the table gives no tranche
-- | (P2-T04 ruling 7; S05, P2-T05b ruling 7).
supplementalDrawn ∷ Array String
supplementalDrawn = [ "S01", "S02", "S03", "S04", "S05" ]

-- | Where P2-T02's drawings are kept.
earlierDrawings ∷ String
earlierDrawings = "test/fixtures/p2-t02-corpus"

-- | Where P2-T03's drawings are kept.
phraseDrawings ∷ String
phraseDrawings = "test/fixtures/p2-t03-corpus"

earlierRows ∷ Array String
earlierRows = [ "C01", "C02", "C03" ]

phraseRows ∷ Array String
phraseRows = [ "C06", "C07", "C09" ]

descenderRows ∷ Array { row ∷ String, directory ∷ String }
descenderRows =
  [ { row: "C04", directory: earlierDrawings }
  , { row: "C05", directory: phraseDrawings }
  , { row: "C08", directory: phraseDrawings }
  ]

-- | The drawings `npm run gallery` writes back to the kept directories.
-- | P2-T04d redrew C04, C05 and C08 to clear descenders. For an approved
-- | redraw of another kept row, run `npm run test` to generate its SVG in
-- | `.build/corpus/`. Review it and copy it into its kept directory by
-- | hand as a one-time update. Keep this list limited to the P2-T04d rows.
supersededRows ∷ Array { row ∷ String, directory ∷ String }
supersededRows = descenderRows

corpusSpec ∷ Spec Unit
corpusSpec = describe "the Phase 2 corpus" do
  it "lists every reference file, and has one for every row drawn" do
    rows ← liftEffect sharedRows
    files ← liftEffect (readdir corpusDirectory)
    Array.length rows `shouldEqual` 31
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
              (checkedAll style reference.analysis)
  it "writes each drawing to .build/corpus as pinnule render draws it" do
    liftEffect (mkdir' drawingDirectory { recursive: true, mode: perms })
    for_ references writeDrawings
  it "matches C01 to C03 byte for byte on the G2d grid" do
    for_ earlierRows (drawnAsKept earlierDrawings)
  it "matches C06, C07 and C09 byte for byte on the G2d grid" do
    for_ phraseRows (drawnAsKept phraseDrawings)
  it "matches C04, C05 and C08 byte for byte on the G2d grid" do
    for_ descenderRows \kept → drawnAsKept kept.directory kept.row
  where
  perms = mkPerms all all all

-- | The row's drawing is the one kept in the directory, byte for byte.
drawnAsKept ∷ String → String → Aff Unit
drawnAsKept directory id = do
  drawn ← documentsOf id
  kept ← readText (directory <> "/" <> id <> ".svg")
  { id, drawn } `shouldEqual` { id, drawn: Right [ kept ] }

-- | Every drawing of the reference has no bounds, clearance or dashed-line
-- | fault, each oracle told the crossings layout recorded.
faultless ∷ TextMetrics → Reference → Array Checked → Aff Unit
faultless metrics reference drawings =
  { id: reference.id, faults: Array.concatMap faultsOf drawings }
    `shouldEqual` { id: reference.id, faults: [] }
  where
  faultsOf = drawingFaults metrics (garamondSettings unit).textGap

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
