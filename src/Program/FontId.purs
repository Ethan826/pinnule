-- | Which font ids the command line takes (T04 ruling 6): an id names an
-- | entry of the fonts root and nothing else, so it is joined to the root
-- | only if it is a single directory name.
module Program.FontId (isDirectoryName) where

import Prelude

import Data.Array as Array
import Data.String (Pattern(..), contains)

-- | The ids that name no entry of a directory, or the directory itself
-- | or its parent.
notNames ∷ Array String
notNames = [ "", ".", ".." ]

-- | What no directory name holds: a separator (`/`, and `\` on Windows,
-- | where `Node.Path` reads it as one) or NUL.
forbiddenInName ∷ Array String
forbiddenInName = [ "/", "\\", "\x0" ]

-- | A single directory name, so that a font's id names an entry of the
-- | fonts root and nothing else: not empty, not `.` or `..`, and holding
-- | no separator (`/`, or `\` where Windows reads it as one) and no NUL.
isDirectoryName ∷ String → Boolean
isDirectoryName font = not (Array.elem font notNames)
  && not (Array.any holds forbiddenInName)
  where
  holds text = contains (Pattern text) font
