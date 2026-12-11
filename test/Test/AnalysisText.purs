-- | The pieces of JSON text `Test.AnalysisEncoding` writes an analysis
-- | with: objects, lists, fields, strings and an object whose one key is
-- | the category. Strings escape only the quotation mark and the
-- | backslash, which is all the generated words and sentences need; no
-- | control character is written.
module Test.AnalysisText
  ( categorized
  , object
  , list
  , field
  , quoted
  ) where

import Prelude

import Data.String (Pattern(..), Replacement(..), joinWith, replaceAll)

-- | An object whose one key is the category.
categorized ∷ String → String → String
categorized category value = object [ field category value ]

object ∷ Array String → String
object fields = "{" <> joinWith "," fields <> "}"

list ∷ Array String → String
list items = "[" <> joinWith "," items <> "]"

field ∷ String → String → String
field key value = quoted key <> ":" <> value

quoted ∷ String → String
quoted text = "\"" <> escaped <> "\""
  where
  escaped = replaceAll (Pattern "\"") (Replacement "\\\"")
    (replaceAll (Pattern "\\") (Replacement "\\\\") text)
