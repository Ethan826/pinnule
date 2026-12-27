-- | A measured part before its line is solved. The words of a plain
-- | stretch retain their advance bounds, apart from a compound
-- | appositive's fork or a raised relative adverb.
module Features.Layout.LineMeasure
  ( Measured
  , Gap
  , MeasurePart
  , WordStart(..)
  ) where

import Prelude

import Data.Either (Either)
import Data.Maybe (Maybe)
import Domain.Diagram (Part)
import Domain.Fragment (Fragment)
import Domain.Geometry (Box, Units)
import Features.Layout.Failure (LayoutFailure)

type Measured =
  { fragment ∷ Fragment, gaps ∷ Array Gap, words ∷ Maybe Box }

type Gap = { from ∷ Units, to ∷ Units }

-- | Where the word of a slot's last branch starts along its slant: as
-- | usual, or no nearer the line than the start beside the subject
-- | divider (G4c, `Features.Layout.DividerStart`), so that the divider
-- | can stand close beside the slant.
data WordStart = OrdinaryStart | LoweredStart

derive instance Eq WordStart

instance Show WordStart where
  show start = case start of
    OrdinaryStart → "OrdinaryStart"
    LoweredStart → "LoweredStart"

-- | How a line measures its part at the index given, its last branch's
-- | word starting as told.
type MeasurePart = WordStart → Int → Part → Either LayoutFailure Measured
