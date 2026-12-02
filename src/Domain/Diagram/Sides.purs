-- | Which way a fork meets the line it stands for (notation reference,
-- | section 2.13; P2-T04 ruling 4), re-exported by `Domain.Diagram`.
module Domain.Diagram.Sides
  ( Sides(..)
  , opens
  , closes
  ) where

import Prelude

-- | Where a fork's apex stands relative to its conjuncts.
data Sides
  -- | The apex after them, the line running on from it: a compound
  -- | subject (notation reference, section 2.13).
  = Closing
  -- | The apex before them, after a short merged segment: a compound
  -- | predicate, direct object or object of a preposition (2.13).
  | Opening
  -- | An apex on each side: a compound predicate whose parts share an
  -- | object, which stands after the closing apex (2.13).
  | OpeningAndClosing

derive instance Eq Sides

instance Show Sides where
  show sides = case sides of
    Closing → "Closing"
    Opening → "Opening"
    OpeningAndClosing → "OpeningAndClosing"

-- | Whether the fork has an apex before its conjuncts.
opens ∷ Sides → Boolean
opens sides = sides /= Closing

-- | Whether the fork has an apex after its conjuncts.
closes ∷ Sides → Boolean
closes sides = sides /= Opening
