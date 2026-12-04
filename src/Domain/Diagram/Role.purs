-- | What a line stands for (notation reference, section 2, "Line
-- | weight"), re-exported by `Domain.Diagram`.
module Domain.Diagram.Role (Role(..)) where

import Prelude

-- | What a line stands for: the baseline of an independent clause and its
-- | dividers are `Primary`, a modifier's slant is `Secondary`, a
-- | connecting word's line is `Connector`. A notation policy maps roles
-- | to strokes.
data Role
  -- | The heavy line of an independent clause: the baseline under "Love"
  -- | and "conquers" in "Love conquers.", and its dividers (notation
  -- | reference, section 2, "Line weight").
  = Primary
  -- | A light line for everything else: the slant under "cold" in "The
  -- | cold November rain is falling." (section 2, "Line weight").
  | Secondary
  -- | A dotted line for a connecting word: "and" in "Birds sing and
  -- | fly." (section 2, "Line weight").
  | Connector

derive instance Eq Role

instance Show Role where
  show role = case role of
    Primary → "Primary"
    Secondary → "Secondary"
    Connector → "Connector"
