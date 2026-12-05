-- | The command line's arguments (T04 ruling 6), read into a command or
-- | refused with the first problem found. A word that starts with `--` is
-- | a flag. A switch, such as `--embed-font` (P2-T04c ruling 1), takes no
-- | value; after any other flag, the next word is its value.
-- |
-- | The input is a file or `-`, standard input (P2-T06 ruling 4). It is
-- | read as `--from` says, `json` or `conllu`; without `--from`, a file
-- | whose name ends in `.conllu` is CoNLL-U and any other JSON, and `-`
-- | is refused, since nothing names its format.
module Program.Arguments
  ( Command(..)
  , RenderOptions
  , Input(..)
  , Source(..)
  , defaultFont
  , usage
  , parseArguments
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), note)
import Data.Foldable (lookup)
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Data.String (Pattern(..), joinWith, stripSuffix)
import Data.String.CodeUnits as CodeUnits
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..), fst)

data Command = Render RenderOptions | Check Input

-- | The analysis to read, the font's id, the directory for several
-- | drawings, and whether to embed the font in each drawing.
type RenderOptions =
  { input ∷ Input
  , font ∷ String
  , outputDirectory ∷ Maybe String
  , embedFont ∷ Boolean
  }

-- | Where the analysis comes from, and how it is written.
data Input = FileInput String Source | StandardInput Source

-- | How an analysis is written: JSON v2, or a CoNLL-U parse.
data Source = JsonSource | ConlluSource

-- | A flag and its value; a switch's value is empty.
type Flag = Tuple String String

-- | The flags a command takes: those with a value, and switches.
type Known = { valued ∷ Array String, switches ∷ Array String }

-- | A word and where it stands among the arguments after the command.
type Placed = { index ∷ Int, word ∷ String }

defaultFont ∷ String
defaultFont = "eb-garamond"

usage ∷ String
usage =
  "usage: pinnule render <analysis.json> [--font <id>] [--out-dir <dir>]\n"
    <> "                      [--embed-font] [--from json|conllu]\n"
    <> "       pinnule check <analysis.json> [--from json|conllu]\n"
    <> "A .conllu file is read as CoNLL-U; - reads standard input.\n"

flagPrefix ∷ String
flagPrefix = "--"

fontFlag ∷ String
fontFlag = "--font"

outputDirectoryFlag ∷ String
outputDirectoryFlag = "--out-dir"

embedFontSwitch ∷ String
embedFontSwitch = "--embed-font"

fromFlag ∷ String
fromFlag = "--from"

-- | The name that stands for standard input.
standardInputName ∷ String
standardInputName = "-"

needsFrom ∷ String
needsFrom = standardInputName <> " needs --from conllu or --from json"

conlluSuffix ∷ String
conlluSuffix = ".conllu"

-- | Each format `--from` names.
sources ∷ Array (Tuple String Source)
sources = [ Tuple "json" JsonSource, Tuple "conllu" ConlluSource ]

renderFlags ∷ Known
renderFlags =
  { valued: [ fontFlag, outputDirectoryFlag, fromFlag ]
  , switches: [ embedFontSwitch ]
  }

checkFlags ∷ Known
checkFlags = { valued: [ fromFlag ], switches: [] }

parseArguments ∷ Array String → Either String Command
parseArguments arguments = case Array.uncons arguments of
  Nothing → Left "missing command"
  Just { head: "render", tail } → renderCommand tail
  Just { head: "check", tail } → checkCommand tail
  Just { head } → Left (unknownCommand head)

renderCommand ∷ Array String → Either String Command
renderCommand words = do
  flags ← flagsOf renderFlags words
  file ← fileOf renderFlags words
  input ← inputOf file flags
  pure (Render (optionsOf input flags))

checkCommand ∷ Array String → Either String Command
checkCommand words = do
  flags ← flagsOf checkFlags words
  file ← fileOf checkFlags words
  Check <$> inputOf file flags

optionsOf ∷ Input → Array Flag → RenderOptions
optionsOf input flags =
  { input
  , font: fromMaybe defaultFont (lookup fontFlag flags)
  , outputDirectory: lookup outputDirectoryFlag flags
  , embedFont: isJust (lookup embedFontSwitch flags)
  }

-- | The file or standard input, in the format `--from` names or the
-- | file's name implies.
inputOf ∷ String → Array Flag → Either String Input
inputOf file flags =
  traverse sourceNamed (lookup fromFlag flags) >>= inputFor file

-- | Standard input, which needs a format named; or the file.
inputFor ∷ String → Maybe Source → Either String Input
inputFor file named
  | file == standardInputName = map StandardInput (note needsFrom named)
  | otherwise = Right (fileInput file named)

-- | The file, in the format named or the one its name implies.
fileInput ∷ String → Maybe Source → Input
fileInput file named = FileInput file (fromMaybe (sourceOfName file) named)

sourceNamed ∷ String → Either String Source
sourceNamed name = note unknownFormat (lookup name sources)
  where
  unknownFormat = "unknown format " <> show name <> " for " <> fromFlag

-- | CoNLL-U for a name that ends in `.conllu`, JSON for any other.
sourceOfName ∷ String → Source
sourceOfName file =
  maybe JsonSource (const ConlluSource)
    (stripSuffix (Pattern conlluSuffix) file)

-- | The one argument that is neither a flag nor a flag's value.
fileOf ∷ Known → Array String → Either String String
fileOf known words = case positional known words of
  [] → Left "missing argument <analysis.json>"
  [ file ] → Right file
  more → Left (unexpected more)

-- | Each flag with its value, refusing an unknown flag, a flag with no
-- | value and a flag given twice.
flagsOf ∷ Known → Array String → Either String (Array Flag)
flagsOf known words =
  traverse (flagValue known words) (flagsIn words) >>= onceEach

flagValue ∷ Known → Array String → Placed → Either String Flag
flagValue known words flag
  | Array.elem flag.word known.switches = Right (Tuple flag.word "")
  | Array.elem flag.word known.valued = withValue words flag
  | otherwise = Left (unknownFlag flag.word)

withValue ∷ Array String → Placed → Either String Flag
withValue words flag = Tuple flag.word <$> note missing (valueAfter words flag)
  where
  missing = "missing value for " <> flag.word

onceEach ∷ Array Flag → Either String (Array Flag)
onceEach flags = case Array.find (givenTwice flags) flags of
  Just (Tuple name _) → Left (twice name)
  Nothing → Right flags

givenTwice ∷ Array Flag → Flag → Boolean
givenTwice flags (Tuple name _) =
  Array.length (Array.filter (eq name <<< fst) flags) > 1

flagsIn ∷ Array String → Array Placed
flagsIn words = Array.filter (isFlag <<< _.word) (placed words)

-- | The words that are neither flags nor the value after a flag that
-- | takes one.
positional ∷ Known → Array String → Array String
positional known words = map _.word (Array.filter free (placed words))
  where
  free word = not (isFlag word.word || afterValued word.index)
  afterValued index =
    maybe false (takesValue known) (Array.index words (index - 1))

-- | A flag that is not a switch: a known flag with a value, or an
-- | unknown flag, refused before its value matters.
takesValue ∷ Known → String → Boolean
takesValue known word = isFlag word && not (Array.elem word known.switches)

valueAfter ∷ Array String → Placed → Maybe String
valueAfter words flag = case Array.index words (flag.index + 1) of
  Just word | not (isFlag word) → Just word
  _ → Nothing

placed ∷ Array String → Array Placed
placed words = Array.mapWithIndex placedAt words
  where
  placedAt index word = { index, word }

isFlag ∷ String → Boolean
isFlag word = CodeUnits.take (CodeUnits.length flagPrefix) word == flagPrefix

unknownCommand ∷ String → String
unknownCommand command = "unknown command " <> show command

unknownFlag ∷ String → String
unknownFlag flag = "unknown flag " <> show flag

twice ∷ String → String
twice flag = flag <> " given twice"

-- | Every positional argument after the first.
unexpected ∷ Array String → String
unexpected words =
  "unexpected argument " <> joinWith ", " (map show (Array.drop 1 words))
