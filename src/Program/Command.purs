-- | The whole command (T04 ruling 6) as a function of the arguments and a
-- | record of capabilities: read a file, write a file, and where the fonts
-- | are. It returns what to print and the exit status, so a test runs it
-- | with files in memory and `Facade.Main` with the real ones.
-- |
-- | Exit 0 on success; 1 for an analysis that fails to decode, validate,
-- | measure or lay out (an adverb of a phrase that no offset can hang);
-- | 2 for a usage error (an unknown command, flag or font, a
-- | missing argument, several alternatives without `--out-dir`, a file
-- | that cannot be read or written) and for a configured font that cannot
-- | be used.
-- |
-- | Each failure is one stderr line: any character in it that could break
-- | the line, from a file name or a file system's message, is escaped.
module Program.Command
  ( Capabilities
  , Outcome
  , run
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), maybe)
import Data.String (joinWith)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Features.Notation (diagrams)
import Features.Validate (ValidAnalysis)
import Node.Path (concat)
import Program.Arguments (Command(..), RenderOptions, parseArguments, usage)
import Program.FontId (isDirectoryName)
import Program.Messages (oneLine)
import Program.Render (Drawer, checkedAnalysis, documentsFor, drawerFor)
import Runtime.Files (ReadFailure(..), failureReason)

type Capabilities m =
  { readFile ∷ String → m (Either ReadFailure String)
  , writeFile ∷ String → String → m (Either String Unit)
  , fontsRoot ∷ String
  }

type Outcome = { stdout ∷ String, stderr ∷ String, exit ∷ Int }

-- | A step that either goes on with a value or ends with an outcome.
type Step ∷ (Type → Type) → Type → Type
type Step m a = m (Either Outcome a)

-- | Where the documents go: the one to stdout, several to numbered files
-- | in a directory.
data Destination = Printed | Numbered String

-- | The documents of an analysis and where they go.
type Drawn = { destination ∷ Destination, documents ∷ NonEmptyArray String }

analysisFailure ∷ Int
analysisFailure = 1

usageFailure ∷ Int
usageFailure = 2

metricsFile ∷ String
metricsFile = "metrics.json"

svgExtension ∷ String
svgExtension = ".svg"

success ∷ Outcome
success = { stdout: "", stderr: "", exit: 0 }

run ∷ ∀ m. Monad m ⇒ Capabilities m → Array String → m Outcome
run capabilities arguments = case parseArguments arguments of
  Left problem → pure (usageError problem)
  Right (Check file) → checked capabilities file
  Right (Render options) → rendered capabilities options

checked ∷ ∀ m. Monad m ⇒ Capabilities m → String → m Outcome
checked capabilities file =
  settled <$> andThen (readText capabilities file) check
  where
  check text = pure (Right (checkOutcome text))

rendered ∷ ∀ m. Monad m ⇒ Capabilities m → RenderOptions → m Outcome
rendered capabilities options =
  settled <$> andThen (loadedDrawer capabilities options.font) drawWith
  where
  drawWith drawer = andThen (readText capabilities options.file)
    (drawText drawer)
  drawText drawer text = andThen
    (pure (drawnWith drawer options.outputDirectory text))
    (emitted capabilities)

-- | The checked style of the font with this id, or why there is none.
loadedDrawer ∷ ∀ m. Monad m ⇒ Capabilities m → String → Step m Drawer
loadedDrawer capabilities font =
  if isDirectoryName font then metrics else unknown
  where
  path = concat [ capabilities.fontsRoot, font, metricsFile ]
  metrics = fromMetrics <$> capabilities.readFile path
  unknown = pure (Left (unknownFont font))
  fromMetrics read =
    lmap (unloadable font path) read >>= drawerOf font

-- | A font with no metrics file is unknown; one whose metrics file is there
-- | but cannot be read is named with the file and the error (T04 round 4,
-- | F16).
unloadable ∷ String → String → ReadFailure → Outcome
unloadable font path failure = case failure of
  Missing _ → unknownFont font
  Unreadable _ → unreadableFont font path failure

-- | The one document to stdout, whatever the directory; several to
-- | numbered files in it.
emitted ∷ ∀ m. Monad m ⇒ Capabilities m → Drawn → Step m Outcome
emitted capabilities drawn = case drawn.destination of
  Printed → printedFirst drawn.documents
  Numbered directory → writtenTo capabilities directory drawn.documents

writtenTo
  ∷ ∀ m
  . Monad m
  ⇒ Capabilities m
  → String
  → NonEmptyArray String
  → Step m Outcome
writtenTo capabilities directory documents =
  writeOutcome <$> traverse write (numberedIn directory documents)
  where
  write (Tuple path document) =
    cannotWrite path <$> capabilities.writeFile path document

readText ∷ ∀ m. Monad m ⇒ Capabilities m → String → Step m String
readText capabilities file = lmap unreadable
  <$> capabilities.readFile file
  where
  unreadable failure = refused (cannotRead file failure)

andThen ∷ ∀ m a b. Monad m ⇒ Step m a → (a → Step m b) → Step m b
andThen step continue = step >>= either (pure <<< Left) continue

checkOutcome ∷ String → Outcome
checkOutcome text =
  either (failed analysisFailure) (const success) (checkedAnalysis text)

-- | The analysis checked, then where its documents go, decided from the
-- | number of alternatives before any is measured or drawn, then the
-- | documents.
drawnWith ∷ Drawer → Maybe String → String → Either Outcome Drawn
drawnWith drawer outputDirectory text = do
  valid ← analysisOutcome (checkedAnalysis text)
  destination ← destinationFor outputDirectory (alternativeCount valid)
  documents ← analysisOutcome (documentsFor drawer valid)
  pure { destination, documents }

-- | One alternative is printed; several need a directory.
destinationFor ∷ Maybe String → Int → Either Outcome Destination
destinationFor outputDirectory count
  | count == 1 = Right Printed
  | otherwise = directoryDestination outputDirectory count

-- | Several documents go to the directory, if one was given.
directoryDestination ∷ Maybe String → Int → Either Outcome Destination
directoryDestination outputDirectory count =
  maybe (Left (needsDirectory count)) (Right <<< Numbered) outputDirectory

-- | The one document as stdout.
printedFirst ∷ ∀ m. Monad m ⇒ NonEmptyArray String → Step m Outcome
printedFirst documents =
  pure (Right (printedOutcome (NonEmptyArray.head documents)))

analysisOutcome ∷ ∀ a. Either (Array String) a → Either Outcome a
analysisOutcome = lmap (failed analysisFailure)

alternativeCount ∷ ValidAnalysis → Int
alternativeCount valid = NonEmptyArray.length (diagrams valid)

drawerOf ∷ String → String → Either Outcome Drawer
drawerOf font text =
  lmap (failed usageFailure) (drawerFor font text)

-- | Each document with its file in the directory, numbered from 1.
numberedIn
  ∷ String → NonEmptyArray String → Array (Tuple String String)
numberedIn directory documents = NonEmptyArray.toArray
  (NonEmptyArray.mapWithIndex numbered documents)
  where
  numbered index document = Tuple (fileIn directory (index + 1)) document

writeOutcome ∷ Array (Maybe String) → Either Outcome Outcome
writeOutcome results = case Array.catMaybes results of
  [] → Right success
  problems → Left (failed usageFailure problems)

settled ∷ Either Outcome Outcome → Outcome
settled = either identity identity

fileIn ∷ String → Int → String
fileIn directory number = concat [ directory, show number <> svgExtension ]

-- | `cannot read`, the file, and the system's message.
cannotRead ∷ String → ReadFailure → String
cannotRead file failure =
  "cannot read " <> show file <> ": " <> failureReason failure

cannotWrite ∷ String → Either String Unit → Maybe String
cannotWrite path result = either (Just <<< problem) (const Nothing) result
  where
  problem reason = "cannot write " <> show path <> ": " <> reason

unknownFont ∷ String → Outcome
unknownFont font = refused ("unknown font " <> show font)

-- | `font`, its id, then `cannot read`, the metrics file and the error.
unreadableFont ∷ String → String → ReadFailure → Outcome
unreadableFont font path failure =
  refused ("font " <> font <> ": " <> cannotRead path failure)

printedOutcome ∷ String → Outcome
printedOutcome document = success { stdout = document }

needsDirectory ∷ Int → Outcome
needsDirectory count =
  usageError (show count <> " alternatives need --out-dir")

failed ∷ Int → Array String → Outcome
failed exit lines = { stdout: "", stderr: joinWith "" (map line lines), exit }
  where
  line text = oneLine text <> "\n"

refused ∷ String → Outcome
refused problem = failed usageFailure [ problem ]

usageError ∷ String → Outcome
usageError problem =
  (refused problem) { stderr = oneLine problem <> "\n" <> usage }
