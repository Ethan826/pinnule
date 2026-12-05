-- | The rows of a sentence that decoded, as `Domain.Dependencies` holds
-- | them (P2-T06 ruling 1): each word's ID, FORM, UPOS, HEAD and DEPREL,
-- | whether MISC holds `SpaceAfter=No`, and its other fields as written;
-- | each range row's span, FORM and space after, and each empty node's
-- | place and FORM, each with its other fields as written (review F11).
module Format.Conllu.Sentence (sentenceOf) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String (Pattern(..), split)
import Domain.Dependencies
  ( Dependencies
  , EmptyNode
  , EmptyPosition
  , MultiwordToken
  , Opaque
  , SyntacticWord
  , WordId
  , rootHead
  )
import Format.Conllu.Failure (Field(..))
import Format.Conllu.Order (headOf)
import Format.Conllu.Rows (ConlluRow, RowId(..), field)

-- | The MISC entry that says no space follows the token.
noSpaceAfter ∷ String
noSpaceAfter = "SpaceAfter=No"

-- | The sentence with the text and the rows, in order.
sentenceOf ∷ String → Array ConlluRow → Dependencies
sentenceOf text rows =
  { text
  , words: Array.mapMaybe wordOf rows
  , multiwordTokens: Array.mapMaybe multiwordOf rows
  , emptyNodes: Array.mapMaybe emptyOf rows
  }

wordOf ∷ ConlluRow → Maybe SyntacticWord
wordOf row = case row.id of
  WordRow id → Just (wordAt id row)
  _ → Nothing

multiwordOf ∷ ConlluRow → Maybe MultiwordToken
multiwordOf row = case row.id of
  RangeRow first last → Just (multiwordAt first last row)
  _ → Nothing

emptyOf ∷ ConlluRow → Maybe EmptyNode
emptyOf row = case row.id of
  EmptyRow position → Just (emptyAt position row)
  _ → Nothing

-- | The word row; its HEAD has decoded, as `Format.Conllu` maps a
-- | sentence only once every HEAD names a word or the root.
wordAt ∷ WordId → ConlluRow → SyntacticWord
wordAt id row =
  { id
  , form: field FormField row
  , upos: field UposField row
  , head: fromMaybe rootHead (headOf row)
  , relation: field DeprelField row
  , spaceAfter: spaceAfter row
  , opaque: opaqueOf row
  }

multiwordAt ∷ WordId → WordId → ConlluRow → MultiwordToken
multiwordAt first last row =
  { first
  , last
  , form: field FormField row
  , upos: field UposField row
  , basic: basicOf row
  , spaceAfter: spaceAfter row
  , opaque: opaqueOf row
  }

emptyAt ∷ EmptyPosition → ConlluRow → EmptyNode
emptyAt position row =
  { position
  , form: field FormField row
  , upos: field UposField row
  , basic: basicOf row
  , opaque: opaqueOf row
  }

-- | HEAD and DEPREL as written, of a row that has no place in the basic
-- | tree.
basicOf ∷ ConlluRow → { head ∷ String, relation ∷ String }
basicOf row = { head: field HeadField row, relation: field DeprelField row }

-- | The fields the bridge does not read, as written.
opaqueOf ∷ ConlluRow → Opaque
opaqueOf row =
  { lemma: field LemmaField row
  , xpos: field XposField row
  , feats: field FeatsField row
  , deps: field DepsField row
  , misc: field MiscField row
  }

-- | False when MISC holds `SpaceAfter=No` among its entries.
spaceAfter ∷ ConlluRow → Boolean
spaceAfter row =
  not (Array.elem noSpaceAfter (split (Pattern "|") (field MiscField row)))
