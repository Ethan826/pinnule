-- | Where a CoNLL-U text fails to decode (P2-T06 ruling 1): the physical
-- | line, counted from 1, or 0 for the document as a whole; the field of
-- | a row, named as the specification names its columns, the row's count
-- | of fields, or the `# text` comment; and what is wrong there.
module Format.Conllu.Failure
  ( ConlluFailure
  , Field(..)
  , fieldName
  , columns
  , failureAt
  ) where

import Prelude

type ConlluFailure = { line ∷ Int, field ∷ Field, problem ∷ String }

data Field
  = IdField
  | FormField
  | LemmaField
  | UposField
  | XposField
  | FeatsField
  | HeadField
  | DeprelField
  | DepsField
  | MiscField
  | ColumnsField
  | TextField

derive instance Eq Field

instance Show Field where
  show = fieldName

-- | The ten columns of a word row, in order.
columns ∷ Array Field
columns =
  [ IdField
  , FormField
  , LemmaField
  , UposField
  , XposField
  , FeatsField
  , HeadField
  , DeprelField
  , DepsField
  , MiscField
  ]

-- | The field as the specification names it; a row's count of fields is
-- | `columns`, and the text comment `# text`.
fieldName ∷ Field → String
fieldName field = case field of
  IdField → "ID"
  FormField → "FORM"
  LemmaField → "LEMMA"
  UposField → "UPOS"
  XposField → "XPOS"
  FeatsField → "FEATS"
  HeadField → "HEAD"
  DeprelField → "DEPREL"
  DepsField → "DEPS"
  MiscField → "MISC"
  ColumnsField → "columns"
  TextField → "# text"

failureAt ∷ Int → Field → String → ConlluFailure
failureAt line field problem = { line, field, problem }
