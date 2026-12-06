-- | The nodes of the canonical spelling of JSON v2 (P2-T08 ruling 2;
-- | `Features.Compare.Spelling` writes an analysis in them): a word, a
-- | single-valued optional part that is absent, an object of a kind with
-- | its fields in a fixed order, and a list. The spelling is the owner's
-- | ruling; it has no published source.
module Features.Compare.Node
  ( Spelling(..)
  , Node
  , node
  , keyed
  , optional
  ) where

import Data.Maybe (Maybe, maybe)
import Data.Tuple (Tuple(..))

-- | A node of the canonical spelling.
data Spelling
  -- | A word or a string.
  = Text String
  -- | A single-valued optional part that is not there.
  | Absent
  -- | An object of the named kind, its fields in a fixed order.
  | Fields Node
  -- | A list.
  | Items (Array Spelling)

-- | An object node's kind and its fields, in a fixed order.
type Node = { kind ∷ String, fields ∷ Array (Tuple String Spelling) }

-- | An object of the kind with the fields.
node ∷ String → Array (Tuple String Spelling) → Spelling
node kind fields = Fields { kind, fields }

-- | An object of one key, whose key is its kind.
keyed ∷ String → Spelling → Spelling
keyed key inner = node key [ Tuple key inner ]

-- | The part's spelling, or absent.
optional ∷ ∀ a. (a → Spelling) → Maybe a → Spelling
optional spelling = maybe Absent spelling
