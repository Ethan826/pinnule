-- | In-memory capabilities for the command line (T04 ruling 6): a disk is
-- | a map from path to text, and `Memory` threads it through a run, so a
-- | test reads what the command wrote without touching the file system.
module Test.Program.Memory
  ( Disk
  , Memory
  , memoryCapabilities
  , runMemory
  , standardInput
  ) where

import Prelude

import Data.Char (toCharCode)
import Data.Either (Either(..), note)
import Data.Map (Map)
import Data.Map as Map
import Data.String.CodeUnits (toCharArray)
import Data.Tuple (Tuple(..))
import Program.Command (Capabilities)
import Runtime.Files (ReadFailure(..))

type Disk = Map String String

-- | A computation over a disk: the state monad, specialized.
newtype Memory a = Memory (Disk → Tuple a Disk)

instance Functor Memory where
  map change (Memory step) = Memory (mapped <<< step)
    where
    mapped (Tuple value disk) = Tuple (change value) disk

instance Apply Memory where
  apply = ap

instance Applicative Memory where
  pure value = Memory (Tuple value)

instance Bind Memory where
  bind (Memory step) next = Memory (continued <<< step)
    where
    continued (Tuple value disk) = runMemory (next value) disk

instance Monad Memory

-- | Reads and writes on the disk; the fonts live under `fonts`, and
-- | standard input under `standardInput`. A file's
-- | bytes are its text's UTF-16 code units, so a test writes bytes below
-- | 256 as the characters with those codes. A missing file's message
-- | holds its path as it is, as Node's does.
memoryCapabilities ∷ Capabilities Memory
memoryCapabilities =
  { readFile: \path → Memory \disk →
      Tuple (note (noSuchFile path) (Map.lookup path disk)) disk
  , readBytes: \path → Memory \disk →
      Tuple (codeUnitsOf <$> note (noSuchFile path) (Map.lookup path disk))
        disk
  , writeFile: \path text → Memory \disk →
      Tuple (Right unit) (Map.insert path text disk)
  , readStdin: Memory \disk →
      Tuple (note noStandardInput (Map.lookup standardInput disk)) disk
  , fontsRoot: "fonts"
  }

-- | Where the disk keeps what standard input holds; no file has this name.
standardInput ∷ String
standardInput = "<standard input>"

noStandardInput ∷ String
noStandardInput = "standard input is closed"

runMemory ∷ ∀ a. Memory a → Disk → Tuple a Disk
runMemory (Memory step) disk = step disk

codeUnitsOf ∷ String → Array Int
codeUnitsOf text = toCharCode <$> toCharArray text

-- | Node's message for a missing file, with the path unescaped.
noSuchFile ∷ String → ReadFailure
noSuchFile path =
  Missing ("ENOENT: no such file or directory, open '" <> path <> "'")
