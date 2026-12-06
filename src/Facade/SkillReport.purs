-- | `npm run skill-report` (P2-T08 ruling 5): runs `Program.SkillReport`'s
-- | writer on the working directory, prints each line it returns and sets
-- | the exit status. It decides nothing.
module Facade.SkillReport (main) where

import Prelude

import Data.Foldable (foldMap)
import Effect (Effect)
import Node.Process (setExitCode)
import Program.Live (writeStderr, writeStdout)
import Program.SkillReport (writeReports)
import Program.SkillReport.Disk (liveDisk)

-- | The repository's root, where npm runs its scripts.
workingDirectory ∷ String
workingDirectory = "."

main ∷ Effect Unit
main = do
  written ← writeReports liveDisk workingDirectory
  writeStdout (foldMap ended written.stdout)
  writeStderr (foldMap ended written.stderr)
  setExitCode written.exit
  where
  ended line = line <> "\n"
