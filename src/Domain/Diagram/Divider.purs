-- | The divider between two slots of a line, re-exported by
-- | `Domain.Diagram`. `SubjectPredicate` crosses the baseline (notation
-- | reference 2.2); `DirectObject` stands on it (reference 2.3);
-- | `Complement` stands on it leaning back (reference 2.4 and 2.5).
module Domain.Diagram.Divider (Divider(..)) where

import Prelude

import Domain.Diagram.Role (Role)

data Divider
  -- | The subject–predicate divider, which crosses the baseline: between
  -- | "Love" and "conquers" in "Love conquers." (notation reference,
  -- | section 2.2).
  = SubjectPredicate Role
  -- | The direct-object divider, which stands on the baseline: between
  -- | "makes" and "writing" in "Clear thinking makes clear writing."
  -- | (section 2.3).
  | DirectObject Role
  -- | The complement divider, which stands on the line and leans back,
  -- | up and to the left, toward what the complement belongs to (P3-T01
  -- | ruling 3). Before a subjective complement it leans toward the
  -- | subject: between "is" and "vulgar" in "Slang is vulgar." (section
  -- | 2.4, HL p. 51). Before an objective complement it leans toward the
  -- | object: between "Victoria" and "queen" in "They made Victoria
  -- | queen." (section 2.5, decision 0002).
  | Complement Role

derive instance Eq Divider

instance Show Divider where
  show divider = case divider of
    SubjectPredicate role → shownWith "SubjectPredicate" (show role)
    DirectObject role → shownWith "DirectObject" (show role)
    Complement role → shownWith "Complement" (show role)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
