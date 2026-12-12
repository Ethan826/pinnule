-- | Where a stretch of line holds its clause's port, the point its
-- | connector meets (notation reference 2.19; P3-T02b ruling 4, P3-T02c
-- | rulings 4 and 5).
module Domain.Diagram.Port (Port(..)) where

import Prelude

-- | Where a stretch holds its clause's port.
data Port
  -- | Nowhere: the stretch holds no relative word.
  = NoPort
  -- | At the stretch's right end, the relative word being its word: "that"
  -- | in "that touch pitch".
  | LineEnd
  -- | By a level leg to the middle of the slant of the stretch's first
  -- | branch, which carries the relative possessive: "whose" under
  -- | "mother".
  | SlantMiddle
  -- | At the top of a slant standing above the stretch before its words,
  -- | carrying the relative adverb given: "where" before "are deposited".
  | RaisedSlant String

derive instance Eq Port

instance Show Port where
  show port = case port of
    NoPort → "NoPort"
    LineEnd → "LineEnd"
    SlantMiddle → "SlantMiddle"
    RaisedSlant word → shownWith "RaisedSlant" (show word)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
