-- | A measured part before its line is solved. The words of a plain
-- | stretch retain their advance bounds, apart from a compound
-- | appositive's fork or a raised relative adverb.
module Features.Layout.LineMeasure (Measured, Gap, MeasurePart) where

import Data.Either (Either)
import Data.Maybe (Maybe)
import Domain.Diagram (Part)
import Domain.Fragment (Fragment)
import Domain.Geometry (Box, Units)
import Features.Layout.Failure (LayoutFailure)

type Measured =
  { fragment ∷ Fragment, gaps ∷ Array Gap, words ∷ Maybe Box }

type Gap = { from ∷ Units, to ∷ Units }

type MeasurePart = Int → Part → Either LayoutFailure Measured
