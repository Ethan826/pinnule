-- | A measured part before its line is solved. The words of a plain
-- | stretch retain their advance bounds, apart from a compound
-- | appositive's fork or a raised relative adverb.
module Features.Layout.LineMeasure
  ( Measured
  , Gap
  , MeasurePart
  , MeasureAsked
  , Asked
  , Lowered
  , Ready
  , ReadyPhrase
  , Rigid
  , WordStart(..)
  , ordinarily
  ) where

import Prelude

import Data.Either (Either)
import Data.Maybe (Maybe)
import Domain.Diagram (Part)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry (Box, Point, Units)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Lowering (Lowerable, Lowering)
import Features.Layout.ObjectCache (Kept, Objects)

-- | A part's fragment, the stretches of its line left undrawn, its
-- | words' box, if it has words, and the branches a slot hangs from its
-- | own words, each where it stands in the fragment: none for a fork.
type Measured =
  { fragment ∷ Fragment
  , gaps ∷ Array Gap
  , words ∷ Maybe Box
  , branches ∷ Array Fragment
  }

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

-- | How far down each branch of a slot, in order, is asked to hang, if
-- | it is: a phrase passing under the next (G4d).
type Lowered = Array (Maybe Lowering)

-- | How a part is asked to be measured: where its last branch's word
-- | starts, and how far down its branches hang.
type Asked = { start ∷ WordStart, lowered ∷ Lowered }

-- | A phrase made ready to hang again and again, and, hung at its own
-- | step, that step and the shapes of its object and its horizontal,
-- | which a step further down the slant moves rigidly (G4d).
type Ready =
  { lowerable ∷ Lowerable
  , rigid ∷ Objects → Either LayoutFailure (Kept Rigid)
  }

-- | A phrase's own step, and the shapes a step down the slant moves.
type Rigid = { step ∷ Units, shapes ∷ Array (Array CornerPoint) }

-- | How a line makes the branch at the index of its part at the index
-- | ready, attached at the point, if it is a phrase.
type ReadyPhrase =
  Int → Part → Int → Point → Maybe (Either LayoutFailure Ready)

-- | How a line measures its part at the index given, as asked.
type MeasureAsked = Asked → Int → Part → Either LayoutFailure Measured

-- | How a line measures its parts, and makes their phrases ready.
type MeasurePart = { part ∷ MeasureAsked, ready ∷ ReadyPhrase }

-- | Measured as usual: the word where it starts, nothing lowered.
ordinarily ∷ Asked
ordinarily = { start: OrdinaryStart, lowered: [] }
