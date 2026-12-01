-- | How a decoding failure words a list: the choices it expected and the
-- | keys it found.
module Format.Json.Wording
  ( listed
  , keysFound
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Data.String (joinWith)

-- | Choices written as `a`, `a or b`, or `a, b or c`.
listed ∷ NonEmptyArray String → String
listed = joinedBy "or"

-- | An object's keys as a failure names what was found: `no key`, `the
-- | key "a"`, or `the keys "a" and "b"`.
keysFound ∷ Array String → String
keysFound names =
  maybe "no key" keysNamed (NonEmptyArray.fromArray (show <$> names))

keysNamed ∷ NonEmptyArray String → String
keysNamed quoted
  | NonEmptyArray.length quoted == 1 = oneKey (NonEmptyArray.head quoted)
  | otherwise = severalKeys quoted

oneKey ∷ String → String
oneKey quoted = "the key " <> quoted

severalKeys ∷ NonEmptyArray String → String
severalKeys quoted = "the keys " <> joinedBy "and" quoted

-- | Items written as `a`, `a <word> b`, or `a, b <word> c`.
joinedBy ∷ String → NonEmptyArray String → String
joinedBy word items = case NonEmptyArray.init items of
  [] → NonEmptyArray.last items
  earlier → lastJoined word earlier (NonEmptyArray.last items)

lastJoined ∷ String → Array String → String → String
lastJoined word earlier last =
  joinWith ", " earlier <> " " <> word <> " " <> last
