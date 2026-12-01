-- | The `pinnule` command (T04 ruling 6): runs `Program.Command` with the
-- | real capabilities on the process's arguments, prints what it returns
-- | and sets the exit status. It decides nothing.
module Facade.Main (main) where

import Prelude

import Data.Array as Array
import Effect (Effect)
import Node.Process (argv, setExitCode)
import Program.Command (run)
import Program.Live (liveCapabilities, writeStderr, writeStdout)

-- | Node's own path and the script's come before the arguments.
leadingArguments ∷ Int
leadingArguments = 2

main ∷ Effect Unit
main = do
  arguments ← Array.drop leadingArguments <$> argv
  capabilities ← liveCapabilities
  outcome ← run capabilities arguments
  writeStdout outcome.stdout
  writeStderr outcome.stderr
  setExitCode outcome.exit
