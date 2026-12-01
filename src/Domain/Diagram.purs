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
data Role
  -- | The heavy line of an independent clause: the baseline under "Love"
  -- | and "conquers" in "Love conquers.", and its dividers (notation
  -- | reference, section 2, "Line weight").
  = Primary
  -- | A light line for everything else: the slant under "cold" in "The
  -- | cold November rain is falling." (section 2, "Line weight").
  | Secondary
  -- | A dotted line for a connecting word: "and" in "Birds sing and
  -- | fly." No Phase 1 construct draws one (section 2, "Line weight").
  | Connector

derive instance Eq Role

instance Show Role where
  show role = case role of
    Primary → "Primary"
    Secondary → "Secondary"
    Connector → "Connector"

-- | A whole diagram. In this slice it is one clause on its baseline;
-- | later constructs add constructors.
data Diagram
  -- | The diagram of one simple clause, on its baseline: "Love conquers."
  -- | (notation reference, section 2.1).
  = ClauseDiagram Baseline

derive instance Eq Diagram

instance Show Diagram where
  show (ClauseDiagram baseline) = "(ClauseDiagram " <> show baseline <> ")"

-- | A horizontal line: a first slot, then each further slot behind its
-- | divider, so dividers and slots alternate by construction.
type Baseline =
  { -- | How heavy the baseline is drawn: `Primary` under "Love conquers."
    -- | (notation reference, section 2, "Line weight").
    role ∷ Role
  , -- | The first stretch of the baseline, the subject's: "Love" in "Love
    -- | conquers." (section 2.1).
    first ∷ Slot
  , -- | Each later stretch behind its divider: "conquers" in "Love
    -- | conquers.", and "writing" in "Clear thinking makes clear
    -- | writing." (sections 2.2 and 2.3).
    rest ∷ Array Continuation
  }

-- | A divider and the stretch of baseline after it.
type Continuation =
  { -- | The vertical line before the stretch: the one before "conquers" in
    -- | "Love conquers." (notation reference, sections 2.2 and 2.3).
    divider ∷ Divider
  , -- | The stretch after the divider: "conquers" in the same sentence
    -- | (section 2.1).
    slot ∷ Slot
  }

-- | The divider between two slots. `SubjectPredicate` crosses the baseline
-- | (reference 2.2); `DirectObject` stands on it (reference 2.3).
data Divider
  -- | The subject–predicate divider, which crosses the baseline: between
  -- | "Love" and "conquers" in "Love conquers." (notation reference,
  -- | section 2.2).
  = SubjectPredicate Role
  -- | The direct-object divider, which stands on the baseline: between
  -- | "makes" and "writing" in "Clear thinking makes clear writing."
  -- | (section 2.3).
  | DirectObject Role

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
type Slot =
  { -- | The words written on the stretch: "is falling" in "The cold
    -- | November rain is falling." (notation reference, section 2.1).
    words ∷ NonEmptyArray String
  , -- | What hangs below the stretch: the slants for "The", "cold" and
    -- | "November" under "rain" in the same sentence (section 2.6).
    branches ∷ Array Branch
  }

-- | What hangs below a line: a modifier's word on a slanted line, and the
-- | slants of the words that modify it (reference 2.6 and 2.7).
data Branch
  -- | A diagonal modifier line with its word: "cold" under "rain" in "The
  -- | cold November rain is falling." (notation reference, section 2.6).
  = Slant
  { -- | How heavy the slant is drawn: `Secondary` (light) for "cold" in
    -- | "The cold November rain is falling." (notation reference, section
    -- | 2, "Line weight").
    role ∷ Role
  , -- | The word written along the slant: "cold" in the same sentence
    -- | (section 2.6).
    word ∷ String
  , -- | The slants of the words that modify this one, in the author's
    -- | order: "very" under "quietly" in "The leaves fall very quietly."
    -- | Each hangs parallel to this slant, on its lower left, from a short
    -- | level leg that leaves this slant partway down (section 2.7).
    dependents ∷ Array Branch
  }

derive instance Eq Branch

instance Show Branch where
  show (Slant slant) = "(Slant " <> show slant <> ")"

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
