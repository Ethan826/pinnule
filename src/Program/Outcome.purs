-- | What the command line runs with and what it returns (T04 ruling 6):
-- | the capabilities, the outcome, and a step that either goes on with a
-- | value or ends with an outcome. Exit 1 is for an analysis that fails;
-- | 2 for a usage error and for a configured font that cannot be used.
module Program.Outcome
  ( Capabilities
  , Outcome
  , Step
  , analysisFailure
  , usageFailure
  , success
  , andThen
  , settled
  , failed
  , refused
  , usageError
  , cannotRead
  , unreadableFont
  ) where

import Prelude

import Data.Either (Either(..), either)
import Data.String (joinWith)
import Program.Arguments (usage)
import Program.Messages (oneLine)
import Runtime.Files (ReadFailure, failureReason)

-- | Read a file's text or bytes, write a file, read standard input's
-- | text, which is read only when the arguments name it, and where the
-- | fonts are.
type Capabilities m =
  { readFile ∷ String → m (Either ReadFailure String)
  , readBytes ∷ String → m (Either ReadFailure (Array Int))
  , writeFile ∷ String → String → m (Either String Unit)
  , readStdin ∷ m (Either String String)
  , fontsRoot ∷ String
  }

type Outcome = { stdout ∷ String, stderr ∷ String, exit ∷ Int }

-- | A step that either goes on with a value or ends with an outcome.
type Step ∷ (Type → Type) → Type → Type
type Step m a = m (Either Outcome a)

analysisFailure ∷ Int
analysisFailure = 1

usageFailure ∷ Int
usageFailure = 2

success ∷ Outcome
success = { stdout: "", stderr: "", exit: 0 }

andThen ∷ ∀ m a b. Monad m ⇒ Step m a → (a → Step m b) → Step m b
andThen step continue = step >>= either (pure <<< Left) continue

settled ∷ Either Outcome Outcome → Outcome
settled = either identity identity

-- | Each line on its own line of stderr, escaped so that nothing in it
-- | can break the line.
failed ∷ Int → Array String → Outcome
failed exit lines = { stdout: "", stderr: joinWith "" (map line lines), exit }
  where
  line text = oneLine text <> "\n"

refused ∷ String → Outcome
refused problem = failed usageFailure [ problem ]

usageError ∷ String → Outcome
usageError problem =
  (refused problem) { stderr = oneLine problem <> "\n" <> usage }

-- | `cannot read`, the file, and the system's message.
cannotRead ∷ String → ReadFailure → String
cannotRead file failure =
  "cannot read " <> show file <> ": " <> failureReason failure

-- | `font`, its id, then `cannot read`, the font's file and the error.
unreadableFont ∷ String → String → ReadFailure → Outcome
unreadableFont font path failure =
  refused ("font " <> font <> ": " <> cannotRead path failure)
