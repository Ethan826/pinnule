-- | The Phase 2 corpus's files, read, decoded and checked once per run by
-- | the first test that needs them and shared (P2-T04e ruling 5): the
-- | table's rows, each reference file's text, its decoding and its
-- | analysis checked as `pinnule render` checks it, and the EB Garamond
-- | drawer `pinnule render` prepares from the committed metrics.
module Test.CorpusFiles
  ( CorpusFile
  , corpusTable
  , corpusDirectory
  , fileOf
  , sharedRows
  , sharedCorpus
  , decodedOf
  , documentsOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe, maybe)
import Data.String (Pattern(..), joinWith, stripSuffix)
import Data.Traversable (traverse)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Validate (ValidAnalysis)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile, readdir)
import Program.Render (Drawer, checkedAnalysis, documentsFor, drawerFor)
import Test.CorpusTable (TableRow, tableRows)
import Test.Format.AnalysisOutcome (Outcome, decodedAnalysis)
import Test.Shared (once)

-- | A reference file's ID, text, decoding, and analysis checked for
-- | drawing.
type CorpusFile =
  { id ∷ String
  , text ∷ String
  , decoded ∷ Outcome
  , checked ∷ Either (Array String) ValidAnalysis
  }

corpusTable ∷ String
corpusTable = "docs/corpus/phase-2.md"

corpusDirectory ∷ String
corpusDirectory = "docs/corpus/phase-2"

metricsPath ∷ String
metricsPath = "assets/fonts/eb-garamond/metrics.json"

fileOf ∷ String → String
fileOf id = corpusDirectory <> "/" <> id <> ".json"

-- | The table's rows.
sharedRows ∷ Effect (Array TableRow)
sharedRows = once (tableRows <$> readTextFile UTF8 corpusTable)

-- | Every JSON file in the corpus directory, read, decoded and checked.
sharedCorpus ∷ Effect (Array CorpusFile)
sharedCorpus = once (readdir corpusDirectory >>= traverse corpusFile <<< ids)
  where
  ids files = Array.mapMaybe (stripSuffix (Pattern ".json")) files
  corpusFile id = fileWith id <$> readTextFile UTF8 (fileOf id)
  fileWith id text =
    { id, text, decoded: decodedAnalysis text, checked: checkedAnalysis text }

-- | The EB Garamond drawer, prepared from the committed metrics as
-- | `pinnule render` prepares it.
sharedDrawer ∷ Effect (Either (Array String) Drawer)
sharedDrawer =
  once (garamondDrawer <$> readTextFile UTF8 metricsPath)
  where
  garamondDrawer metrics = drawerFor "eb-garamond" metrics

-- | The decoding of the file with the ID, if there is one.
decodedOf ∷ Array CorpusFile → String → Maybe Outcome
decodedOf corpus id = _.decoded <$> Array.find (hasId id) corpus

-- | Each alternative's SVG document for the file with the ID, as `pinnule
-- | render` writes it in EB Garamond, from the shared drawer and the
-- | file's shared checked analysis; or why there is none.
documentsOf ∷ String → Aff (Either String (Array String))
documentsOf id = do
  drawer ← liftEffect sharedDrawer
  corpus ← liftEffect sharedCorpus
  pure (lmap (joinWith "; ") (drawnWith drawer (checkedOf corpus)))
  where
  checkedOf corpus = maybe (Left [ "no file " <> fileOf id ]) _.checked
    (Array.find (hasId id) corpus)
  drawnWith drawer checked = do
    prepared ← drawer
    valid ← checked
    NonEmptyArray.toArray <$> documentsFor prepared valid

hasId ∷ String → CorpusFile → Boolean
hasId id file = file.id == id
