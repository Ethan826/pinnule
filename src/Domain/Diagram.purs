-- | Reed–Kellogg notation as structure, with no coordinates (notation
-- | reference, sections 2.1 to 2.3 and 2.6). Layout turns it into
-- | primitives; nothing here knows grammar.
module Domain.Diagram
  ( Role(..)
  , Diagram(..)
  , Baseline
  , Continuation
  , Divider(..)
  , Slot
  , Branch(..)
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)

-- | What a line stands for (notation reference, section 2, "Line
-- | weight"): the baseline of an independent clause and its dividers are
-- | `Primary`, a modifier's slant is `Secondary`, a connecting word's line
-- | is `Connector`. A notation policy maps roles to strokes.
data Role = Primary | Secondary | Connector

derive instance Eq Role

instance Show Role where
  show role = case role of
    Primary → "Primary"
    Secondary → "Secondary"
    Connector → "Connector"

-- | A whole diagram. In this slice it is one clause on its baseline;
-- | later constructs add constructors.
data Diagram = ClauseDiagram Baseline

derive instance Eq Diagram

instance Show Diagram where
  show (ClauseDiagram baseline) = "(ClauseDiagram " <> show baseline <> ")"

-- | A horizontal line: a first slot, then each further slot behind its
-- | divider, so dividers and slots alternate by construction.
type Baseline = { role ∷ Role, first ∷ Slot, rest ∷ Array Continuation }

type Continuation = { divider ∷ Divider, slot ∷ Slot }

-- | The divider between two slots. `SubjectPredicate` crosses the baseline
-- | (reference 2.2); `DirectObject` stands on it (reference 2.3).
data Divider = SubjectPredicate Role | DirectObject Role

derive instance Eq Divider

instance Show Divider where
  show divider = case divider of
    SubjectPredicate role → shownWith "SubjectPredicate" (show role)
    DirectObject role → shownWith "DirectObject" (show role)

-- | The words written on one stretch of baseline and the branches hanging
-- | from it, each in the order the analysis's author gave. That order may
-- | differ from the sentence's: validation compares words as multisets
-- | and does not check order, and the notation rules keep the author's
-- | (T02 rulings 6 and 8). Layout draws them in this order.
type Slot = { words ∷ NonEmptyArray String, branches ∷ Array Branch }

-- | What hangs below a line. In this slice, a modifier's word on a slanted
-- | line with nothing below it (reference 2.6).
data Branch = Slant { role ∷ Role, word ∷ String }

derive instance Eq Branch

instance Show Branch where
  show (Slant slant) = "(Slant " <> show slant <> ")"

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
