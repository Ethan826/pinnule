-- | `Program.Command.run` on an in-memory disk, called when a test runs
-- | the command, not while a spec module loads (P2-T04e ruling 6). The
-- | compiler applies a constrained function to a dictionary it knows, such
-- | as `run` to `Memory`'s `Monad`, once, where the module that uses it
-- | loads. `runWith` takes the dictionary after the capabilities, and
-- | `runOnDisk` passes it the capabilities it is given, so `run` is called
-- | only when `runOnDisk` is.
module Test.Program.Running (runOnDisk) where

import Prelude

import Data.Tuple (Tuple)
import Program.Command (Capabilities, Outcome, run)
import Test.Program.Memory (Disk, Memory, runMemory)

-- | The outcome of the command on the arguments, and the disk after it.
runOnDisk
  ∷ Capabilities Memory → Disk → Array String → Tuple Outcome Disk
runOnDisk capabilities disk arguments =
  runMemory (runWith capabilities arguments) disk

-- | The command run with the capabilities on the arguments.
runWith ∷ ∀ m. Capabilities m → (Monad m ⇒ Array String → m Outcome)
runWith capabilities = run capabilities
