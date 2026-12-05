-- | One sentence of a dependency parse, as the CoNLL-U format writes it
-- | (Universal Dependencies, "CoNLL-U Format"), decoded by
-- | `Format.Conllu` and mapped onto the grammar by
-- | `Features.FromDependencies` (P2-T06 ruling 1). It records what the
-- | parser wrote and nothing more: the decoder checks the rows' order and
-- | the tree's shape, and the mapping still refuses, by name, what it
-- | cannot read, so a value built by hand is safe to map.
-- |
-- | A word's ID, a HEAD and an empty node's place are three meanings, so
-- | three types whose constructors are private (P2-T06 review F7): each
-- | is built only by its smart constructor, from the number the decoder
-- | read, and one cannot stand where another is meant.
module Domain.Dependencies
  ( Dependencies
  , SyntacticWord
  , MultiwordToken
  , EmptyNode
  , Opaque
  , WordId
  , Head
  , EmptyPosition
  , mkWordId
  , wordIdNumber
  , mkHead
  , rootHead
  , wordHead
  , headNumber
  , headWord
  , mkEmptyPosition
  , emptyAfter
  , emptyIndex
  ) where

import Prelude

import Data.Maybe (Maybe(..))

-- | The sentence: the written text, its syntactic words in order, the
-- | range rows that join several of them into one written token, and the
-- | empty nodes of an enhanced graph.
-- |
-- | - `text`: the value of the one `# text` comment, the sentence as
-- |   written: "Marie's cat sang."
-- | - `words`: the word rows, numbered 1, 2, … in order.
-- | - `multiwordTokens`: the range rows (`1-2`), in order.
-- | - `emptyNodes`: the rows numbered `n.k`, in order.
type Dependencies =
  { text ∷ String
  , words ∷ Array SyntacticWord
  , multiwordTokens ∷ Array MultiwordToken
  , emptyNodes ∷ Array EmptyNode
  }

-- | A word row: the fields the bridge reads, and the rest kept as
-- | written.
-- |
-- | - `id`: ID, its number in the sentence, from 1.
-- | - `form`: FORM, the word as written: "Marie".
-- | - `upos`: UPOS, its universal part of speech: "PROPN".
-- | - `head`: HEAD, the word it depends on, or the root.
-- | - `relation`: DEPREL, its relation to that word, with any subtype:
-- |   "nmod:poss".
-- | - `spaceAfter`: false when MISC holds `SpaceAfter=No`.
-- | - `opaque`: LEMMA, XPOS, FEATS, DEPS and MISC as written.
type SyntacticWord =
  { id ∷ WordId
  , form ∷ String
  , upos ∷ String
  , head ∷ Head
  , relation ∷ String
  , spaceAfter ∷ Boolean
  , opaque ∷ Opaque
  }

-- | The fields of a row the bridge does not read, each as written.
type Opaque =
  { lemma ∷ String
  , xpos ∷ String
  , feats ∷ String
  , deps ∷ String
  , misc ∷ String
  }

-- | A range row: the written token that the syntactic words `first` to
-- | `last` make up, with its other fields as written (P2-T06 review F11).
-- |
-- | - `form`: FORM, the token as written: "Marie's" for `Marie` and `'s`.
-- | - `upos`: UPOS as written, `_` in the specification.
-- | - `basic`: HEAD and DEPREL as written, `_` in the specification, as a
-- |   range row has no place in the basic tree.
-- | - `spaceAfter`: false when MISC holds `SpaceAfter=No`.
-- | - `opaque`: LEMMA, XPOS, FEATS, DEPS and MISC as written.
type MultiwordToken =
  { first ∷ WordId
  , last ∷ WordId
  , form ∷ String
  , upos ∷ String
  , basic ∷ { head ∷ String, relation ∷ String }
  , spaceAfter ∷ Boolean
  , opaque ∷ Opaque
  }

-- | An empty node (`3.1`): an understood word of the enhanced graph.
-- |
-- | - `position`: its place among the words.
-- | - `form`: FORM, `_` if none.
-- | - `upos`: UPOS as written.
-- | - `basic`: HEAD and DEPREL as written, `_` in the specification, as
-- |   an empty node has no place in the basic tree.
-- | - `opaque`: LEMMA, XPOS, FEATS, DEPS and MISC as written.
type EmptyNode =
  { position ∷ EmptyPosition
  , form ∷ String
  , upos ∷ String
  , basic ∷ { head ∷ String, relation ∷ String }
  , opaque ∷ Opaque
  }

-- | A word's ID, from 1.
newtype WordId = WordId Int

derive instance Eq WordId
derive instance Ord WordId

instance Show WordId where
  show (WordId number) = show number

-- | HEAD: 0 for the root, or a word's ID.
newtype Head = Head Int

derive instance Eq Head
derive instance Ord Head

instance Show Head where
  show (Head number) = show number

-- | An empty node's place, `after.index`: after the word `after` (0 for
-- | before the first), the `index`th from 1.
newtype EmptyPosition = EmptyPosition { after ∷ Int, index ∷ Int }

derive instance Eq EmptyPosition
derive instance Ord EmptyPosition

instance Show EmptyPosition where
  show (EmptyPosition place) = show place.after <> "." <> show place.index

-- | The root's HEAD, 0.
rootHead ∷ Head
rootHead = Head 0

-- | The ID numbered so, if the number is 1 or more.
mkWordId ∷ Int → Maybe WordId
mkWordId number
  | number >= 1 = Just (WordId number)
  | otherwise = Nothing

wordIdNumber ∷ WordId → Int
wordIdNumber (WordId number) = number

-- | The HEAD written so, if the number is 0 or more.
mkHead ∷ Int → Maybe Head
mkHead number
  | number >= 0 = Just (Head number)
  | otherwise = Nothing

-- | The HEAD that names the word.
wordHead ∷ WordId → Head
wordHead (WordId number) = Head number

headNumber ∷ Head → Int
headNumber (Head number) = number

-- | The word the HEAD names; nothing for the root.
headWord ∷ Head → Maybe WordId
headWord (Head number) = mkWordId number

-- | The place `after.index`, if `after` is 0 or more and `index` 1 or
-- | more.
mkEmptyPosition ∷ Int → Int → Maybe EmptyPosition
mkEmptyPosition after index
  | after >= 0 && index >= 1 = Just (positionAt after index)
  | otherwise = Nothing

-- | The word the empty node follows, 0 for none.
emptyAfter ∷ EmptyPosition → Int
emptyAfter (EmptyPosition place) = place.after

-- | The empty node's index after that word, from 1.
emptyIndex ∷ EmptyPosition → Int
emptyIndex (EmptyPosition place) = place.index

positionAt ∷ Int → Int → EmptyPosition
positionAt after index = EmptyPosition { after, index }
