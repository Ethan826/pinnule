-- | The package's root directory, found from the compiled module's own
-- | location and not from the working directory (T04 ruling 6), and
-- | writing to the process's standard output and error.
module Runtime.Process
  ( packageRoot
  , writeStdout
  , writeStderr
  ) where

import Prelude

import Effect (Effect)

foreign import packageRoot ∷ Effect String

foreign import writeStdout ∷ String → Effect Unit

foreign import writeStderr ∷ String → Effect Unit
