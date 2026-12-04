-- | A configured font loaded from its entry under the fonts root (T04
-- | ruling 6): its metrics and descenders checked into a drawer and,
-- | when asked for, its
-- | `embed.json` and `embed.woff` added as the font to embed (P2-T04c
-- | ruling 1). An id that is not one directory name, or names no entry,
-- | is an unknown font; a file of the entry that cannot be read or
-- | decoded is a font that cannot be used. Each is exit 2.
module Program.Fonts (loadedDrawer) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Node.Path (concat)
import Program.FontId (isDirectoryName)
import Program.Outcome
  ( Capabilities
  , Outcome
  , Step
  , andThen
  , failed
  , refused
  , unreadableFont
  , usageFailure
  )
import Program.Render (Drawer, FontFiles, drawerFor, withEmbeddedFont)
import Runtime.Files (ReadFailure(..))

metricsFile ∷ String
metricsFile = "metrics.json"

-- | The boxes of the font's ink below the baseline, which a missing or
-- | unreadable file never leaves out: it is a failure naming its path.
descendersFile ∷ String
descendersFile = "descenders.json"

-- | The code points `embed.woff` covers, and where it was built from.
descriptionFile ∷ String
descriptionFile = "embed.json"

woffFile ∷ String
woffFile = "embed.woff"

-- | The checked style of the font with this id, with the font to embed
-- | if `embed` is true, or why there is none.
loadedDrawer
  ∷ ∀ m. Monad m ⇒ Capabilities m → String → Boolean → Step m Drawer
loadedDrawer capabilities font embed =
  andThen (measuredDrawer capabilities font) embedded
  where
  embedded drawer =
    if embed then embeddingIn capabilities drawer else pure (Right drawer)

-- | The checked style of the font with this id, from its metrics and its
-- | descenders (P2-T04d ruling 2), or why there is none.
measuredDrawer ∷ ∀ m. Monad m ⇒ Capabilities m → String → Step m Drawer
measuredDrawer capabilities font =
  if isDirectoryName font then andThen metrics withMetrics else unknown
  where
  root = capabilities.fontsRoot
  path = concat [ root, font, metricsFile ]
  descendersPath = concat [ root, font, descendersFile ]
  metrics = lmap (unloadable font path) <$> capabilities.readFile path
  unknown = pure (Left (unknownFont font))
  withMetrics text = map (_ >>= drawerOf font <<< filesWith text)
    (fontFile capabilities.readFile root font descendersFile)
  filesWith text descenders =
    { metrics: text, descenders, descendersPath }

-- | The drawer with its font's `embed.json` and `embed.woff`, read and
-- | decoded, as the font to embed.
embeddingIn ∷ ∀ m. Monad m ⇒ Capabilities m → Drawer → Step m Drawer
embeddingIn capabilities drawer = andThen
  (fontFile capabilities.readFile root drawer.font descriptionFile)
  withDescription
  where
  root = capabilities.fontsRoot
  withDescription description = andThen
    (fontFile capabilities.readBytes root drawer.font woffFile)
    (embedWith description)
  embedWith description bytes = pure
    (lmap (failed usageFailure) (withEmbeddedFont description bytes drawer))

-- | A file of the font's entry, read, or the font named with the file and
-- | the error.
fontFile
  ∷ ∀ m a
  . Functor m
  ⇒ (String → m (Either ReadFailure a))
  → String
  → String
  → String
  → Step m a
fontFile read root font name = lmap (unreadableFont font path) <$> read path
  where
  path = concat [ root, font, name ]

-- | A font with no metrics file is unknown; one whose metrics file is there
-- | but cannot be read is named with the file and the error (T04 round 4,
-- | F16).
unloadable ∷ String → String → ReadFailure → Outcome
unloadable font path failure = case failure of
  Missing _ → unknownFont font
  Unreadable _ → unreadableFont font path failure

drawerOf ∷ String → FontFiles → Either Outcome Drawer
drawerOf font files =
  lmap (failed usageFailure) (drawerFor font files)

unknownFont ∷ String → Outcome
unknownFont font = refused ("unknown font " <> show font)
