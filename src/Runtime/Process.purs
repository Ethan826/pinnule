-- | The package's root directory, found from the compiled module's own
-- | location and not from the working directory (T04 ruling 6), writing
-- | to the process's standard output and error, and reading its standard
-- | input (P2-T06 ruling 4).
module Runtime.Process
  ( packageRoot
  , writeStdout
  , writeStderr
  , readStdin
  ) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Effect (Effect)
import Effect.Exception (message, try)

foreign import packageRoot ∷ Effect String

foreign import writeStdout ∷ String → Effect Unit

foreign import writeStderr ∷ String → Effect Unit

foreign import readStdinImpl ∷ Effect String

-- | Standard input's whole text in UTF-8, or the system's message if it
-- | cannot be read.
readStdin ∷ Effect (Either String String)
readStdin = lmap message <$> try readStdinImpl
