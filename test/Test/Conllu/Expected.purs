-- | The expected outcome of a CoNLL-U fixture, as written beside it before
-- | the code (P2-T06 rulings 3 and 5): a JSON v2 analysis document, a
-- | refusal with its code, culprit and message, the decoder's failures
-- | with their lines and fields, or the name of a clean fixture that the
-- | fixture decodes the same as. The decoders are built when a test reads
-- | a file, not when the module loads (P2-T04e ruling 6).
module Test.Conllu.Expected
  ( Expected(..)
  , Located
  , RefusalExpected
  , expectedOf
  ) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (either)
import Domain.Grammar (Analysis)
import Format.Analysis (decodeAnalysis)
import Format.Json
  ( Decoder
  , arrayOf
  , decodeText
  , field
  , objectOf
  , string
  , wholeNumber
  )

type RefusalExpected = { code ∷ String, culprit ∷ String, says ∷ String }

-- | A decoder failure's physical line and field.
type Located = { line ∷ Int, field ∷ String }

data Expected
  = AnalysisExpected Analysis
  | RefusalExpected RefusalExpected
  | Undecodable (Array Located)
  | DecodesAs String
  | Unread String

instance Show Expected where
  show expected = case expected of
    AnalysisExpected analysis → shownWith "AnalysisExpected" (show analysis)
    RefusalExpected refusal → shownWith "RefusalExpected" (show refusal)
    Undecodable located → shownWith "Undecodable" (show located)
    DecodesAs name → shownWith "DecodesAs" (show name)
    Unread reason → shownWith "Unread" (show reason)

-- | The expected outcome the file's text states, or why it states none.
expectedOf ∷ String → Expected
expectedOf text = either (const otherForms) RefusalExpected
  (decodeText (refusalDocument unit) text)
  where
  otherForms = either (const (decodesAsOr text)) Undecodable
    (decodeText (undecodableDocument unit) text)

decodesAsOr ∷ String → Expected
decodesAsOr text = either (const (analysisOr text)) DecodesAs
  (decodeText (decodesAsDocument unit) text)

analysisOr ∷ String → Expected
analysisOr text = either Unread AnalysisExpected
  (lmap (const ("no expected outcome in " <> text)) (decodeAnalysis text))

refusalDocument ∷ Unit → Decoder RefusalExpected
refusalDocument _ = objectOf [ "refusal" ] (field "refusal" refusal)
  where
  refusal = objectOf [ "code", "culprit", "says" ] fieldsOf
  fieldsOf fields = ado
    code ← field "code" string fields
    culprit ← field "culprit" string fields
    says ← field "says" string fields
    in { code, culprit, says }

undecodableDocument ∷ Unit → Decoder (Array Located)
undecodableDocument _ = objectOf [ "undecodable" ]
  (field "undecodable" (arrayOf located))
  where
  located = objectOf [ "line", "field" ] fieldsOf
  fieldsOf fields = ado
    line ← field "line" wholeNumber fields
    name ← field "field" string fields
    in { line, field: name }

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"

decodesAsDocument ∷ Unit → Decoder String
decodesAsDocument _ = objectOf [ "decodesAs" ] (field "decodesAs" string)
