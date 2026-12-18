-- | The whole command (T04 ruling 6) as a function of the arguments and a
-- | record of capabilities: read a file's text or bytes, write a file,
-- | and where the fonts are. It returns what to print and the exit
-- | status, so a test runs it with files in memory and `Facade.Main` with
-- | the real ones.
-- |
-- | The analysis is a file or standard input, JSON v2 or CoNLL-U through
-- | the bridge (P2-T06 ruling 4); standard input is read only once the
-- | arguments have parsed.
-- |
-- | Exit 0 on success; 1 for an analysis that fails to decode, map onto
-- | the grammar, validate, measure or lay out (an adverb of a phrase that
-- | no depth can hang clear), or that holds a word the embedded font does not
-- | cover (P2-T04c ruling 2); 2 for a usage error (an unknown command,
-- | flag, format or font, a missing argument, `-` without `--from`,
-- | several alternatives without `--out-dir`, a file or standard input
-- | that cannot be read, a file that cannot be written) and for a
-- | configured font that cannot be used (`Program.Fonts`).
-- |
-- | Each failure is one stderr line: any character in it that could break
-- | the line, from a file name or a file system's message, is escaped.
module Program.Command
  ( module Program.Outcome
  , run
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap, lmap)
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Features.Notation (diagrams)
import Features.Validate (ValidAnalysis)
import Node.Path (concat)
import Program.Arguments
  ( Command(..)
  , Input(..)
  , RenderOptions
  , Source
  , parseArguments
  )
import Program.Fonts (loadedDrawer)
import Program.Outcome (Capabilities, Outcome)
import Program.Outcome as Outcome
import Program.Render (Drawer, documentsFor)
import Program.Source (checkedSource)

-- | Where the documents go: the one to stdout, several to numbered files
-- | in a directory.
data Destination = Printed | Numbered String

-- | The documents of an analysis and where they go.
type Drawn = { destination ∷ Destination, documents ∷ NonEmptyArray String }

-- | An input's format and text.
type Read = { source ∷ Source, text ∷ String }

svgExtension ∷ String
svgExtension = ".svg"

run ∷ ∀ m. Monad m ⇒ Capabilities m → Array String → m Outcome
run capabilities arguments = case parseArguments arguments of
  Left problem → pure (Outcome.usageError problem)
  Right (Check input) → checked capabilities input
  Right (Render options) → rendered capabilities options

checked ∷ ∀ m. Monad m ⇒ Capabilities m → Input → m Outcome
checked capabilities input =
  Outcome.settled <$> Outcome.andThen (readInput capabilities input) check
  where
  check read = pure (Right (checkOutcome read))

rendered ∷ ∀ m. Monad m ⇒ Capabilities m → RenderOptions → m Outcome
rendered capabilities options = Outcome.settled <$> Outcome.andThen
  (loadedDrawer capabilities options.font options.embedFont)
  drawWith
  where
  drawWith drawer = Outcome.andThen (readInput capabilities options.input)
    (drawText drawer)
  drawText drawer read = Outcome.andThen
    (pure (drawnWith drawer options.outputDirectory read))
    (emitted capabilities)

-- | The one document to stdout, whatever the directory; several to
-- | numbered files in it.
emitted
  ∷ ∀ m. Monad m ⇒ Capabilities m → Drawn → Outcome.Step m Outcome
emitted capabilities drawn = case drawn.destination of
  Printed → printedFirst drawn.documents
  Numbered directory → writtenTo capabilities directory drawn.documents

writtenTo
  ∷ ∀ m
  . Monad m
  ⇒ Capabilities m
  → String
  → NonEmptyArray String
  → Outcome.Step m Outcome
writtenTo capabilities directory documents =
  writeOutcome <$> traverse write (numberedIn directory documents)
  where
  write (Tuple path document) =
    cannotWrite path <$> capabilities.writeFile path document

-- | The input's text, from its file or standard input, and its format.
readInput
  ∷ ∀ m. Monad m ⇒ Capabilities m → Input → Outcome.Step m Read
readInput capabilities input = case input of
  FileInput file source → fileRead capabilities source file
  StandardInput source → standardInputRead capabilities source

fileRead
  ∷ ∀ m. Monad m ⇒ Capabilities m → Source → String → Outcome.Step m Read
fileRead capabilities source file =
  map (readAs source) <$> readText capabilities file

standardInputRead
  ∷ ∀ m. Monad m ⇒ Capabilities m → Source → Outcome.Step m Read
standardInputRead capabilities source =
  bimap unreadableInput (readAs source) <$> capabilities.readStdin
  where
  unreadableInput reason =
    Outcome.refused ("cannot read standard input: " <> reason)

readAs ∷ Source → String → Read
readAs source text = { source, text }

readText
  ∷ ∀ m. Monad m ⇒ Capabilities m → String → Outcome.Step m String
readText capabilities file = lmap unreadable
  <$> capabilities.readFile file
  where
  unreadable failure = Outcome.refused (Outcome.cannotRead file failure)

checkOutcome ∷ Read → Outcome
checkOutcome read = either (Outcome.failed Outcome.analysisFailure)
  (const Outcome.success)
  (checkedSource read.source read.text)

-- | The analysis checked, then where its documents go, decided from the
-- | number of alternatives before any is measured or drawn, then the
-- | documents.
drawnWith ∷ Drawer → Maybe String → Read → Either Outcome Drawn
drawnWith drawer outputDirectory read = do
  valid ← analysisOutcome (checkedSource read.source read.text)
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
printedFirst
  ∷ ∀ m. Monad m ⇒ NonEmptyArray String → Outcome.Step m Outcome
printedFirst documents =
  pure (Right (printedOutcome (NonEmptyArray.head documents)))

analysisOutcome ∷ ∀ a. Either (Array String) a → Either Outcome a
analysisOutcome = lmap (Outcome.failed Outcome.analysisFailure)

alternativeCount ∷ ValidAnalysis → Int
alternativeCount valid = NonEmptyArray.length (diagrams valid)

-- | Each document with its file in the directory, numbered from 1.
numberedIn
  ∷ String → NonEmptyArray String → Array (Tuple String String)
numberedIn directory documents = NonEmptyArray.toArray
  (NonEmptyArray.mapWithIndex numbered documents)
  where
  numbered index document = Tuple (fileIn directory (index + 1)) document

writeOutcome ∷ Array (Maybe String) → Either Outcome Outcome
writeOutcome results = case Array.catMaybes results of
  [] → Right Outcome.success
  problems → Left (Outcome.failed Outcome.usageFailure problems)

fileIn ∷ String → Int → String
fileIn directory number = concat [ directory, show number <> svgExtension ]

cannotWrite ∷ String → Either String Unit → Maybe String
cannotWrite path result = either (Just <<< problem) (const Nothing) result
  where
  problem reason = "cannot write " <> show path <> ": " <> reason

printedOutcome ∷ String → Outcome
printedOutcome document = Outcome.success { stdout = document }

needsDirectory ∷ Int → Outcome
needsDirectory count =
  Outcome.usageError (show count <> " alternatives need --out-dir")
