-- | The committed EB Garamond tables as the command line reads them: its
-- | `metrics.json` and, beside it, its `descenders.json` (P2-T04d ruling
-- | 2), for the tests that build a disk or a drawer from them.
module Test.FontDisk
  ( FontTexts
  , garamondTexts
  , garamondFiles
  , garamondDrawerFiles
  , tablesAt
  ) where

import Prelude

import Data.String (Pattern(..), Replacement(..), replace)
import Data.Tuple (Tuple(..))
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Render (FontFiles)

type FontTexts = { metrics ∷ String, descenders ∷ String }

garamondRoot ∷ String
garamondRoot = "assets/fonts/eb-garamond/"

-- | Both tables' text.
garamondTexts ∷ Aff FontTexts
garamondTexts = liftEffect readTexts

readTexts ∷ Effect FontTexts
readTexts = ado
  metrics ← readTextFile UTF8 (garamondRoot <> "metrics.json")
  descenders ← readTextFile UTF8 (garamondRoot <> "descenders.json")
  in { metrics, descenders }

-- | Both tables as files of a disk, under `fonts/` and the id given.
garamondFiles ∷ String → Aff (Array (Tuple String String))
garamondFiles font = filesOf <$> garamondTexts
  where
  directory = "fonts/" <> font <> "/"
  filesOf texts =
    [ Tuple (directory <> "metrics.json") texts.metrics
    , Tuple (directory <> "descenders.json") texts.descenders
    ]

-- | Both tables as `Program.Render.drawerFor` takes them.
garamondDrawerFiles ∷ Effect FontFiles
garamondDrawerFiles = drawerFiles <$> readTexts
  where
  drawerFiles texts =
    { metrics: texts.metrics
    , descenders: texts.descenders
    , descendersPath: garamondRoot <> "descenders.json"
    }

-- | Both tables as files of a disk: the metrics at the path given, the
-- | descenders beside them.
tablesAt ∷ FontTexts → String → Array (Tuple String String)
tablesAt texts path =
  [ Tuple path texts.metrics, Tuple (besideMetrics path) texts.descenders ]

-- | The path of the descenders beside a metrics file's path.
besideMetrics ∷ String → String
besideMetrics = replace (Pattern "metrics.json")
  (Replacement "descenders.json")
