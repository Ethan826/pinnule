-- | The real capabilities (T04 ruling 6): files on disk, the process's
-- | standard input (P2-T06 ruling 4), and the fonts under the package's
-- | `assets/fonts`, wherever the command is run from.
module Program.Live
  ( liveCapabilities
  , writeStdout
  , writeStderr
  ) where

import Prelude

import Effect (Effect)
import Node.Path (concat)
import Program.Command (Capabilities)
import Runtime.Files (readBytes, readText, writeText)
import Runtime.Process (packageRoot)
import Runtime.Process as Process

liveCapabilities ∷ Effect (Capabilities Effect)
liveCapabilities = capabilitiesAt <$> packageRoot
  where
  capabilitiesAt root =
    { readFile: readText
    , readBytes
    , writeFile: writeText
    , readStdin: Process.readStdin
    , fontsRoot: concat [ root, "assets", "fonts" ]
    }

writeStdout ∷ String → Effect Unit
writeStdout = Process.writeStdout

writeStderr ∷ String → Effect Unit
writeStderr = Process.writeStderr
