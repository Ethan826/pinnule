-- | A phrase's object measured as layout measures it, each measuring
-- | recorded as a line of text, and those lines read back
-- | (`Test.Features.LayoutScanBudget`, continuation round 3, F2).
-- |
-- | A line holds the measuring's precision, the residue of the step of its
-- | line modulo the band period, and steps: those the object measured
-- | roughly records for the phrases in it, or those an exact measuring is
-- | given for them. The exact measurings are kept under the residue and
-- | those steps (`Features.Layout.ObjectCache`), so they are at most the
-- | period only if every exact measuring's steps are the ones a rough
-- | measuring at its residue records.
module Test.MeasuringRecords
  ( periodAt
  , recordingMeasures
  , hintsAgree
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), joinWith, split)
import Domain.Geometry (Point(..), toBigInt)
import Features.Layout.Branch (measuresOf)
import Features.Layout.Phrase (Measures)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)
import Features.Layout.Within (topOf)
import JS.BigInt as BigInt

-- | How far one step of the junction lowers a line, in units.
stepFall ∷ Int
stepFall = 4

-- | The band period in steps at the heights the tests use: 100 at 400,
-- | 401 at 401.
periodAt ∷ Int → Int
periodAt height = if height == 400 then 100 else height

-- | Layout's measures for a phrase among coordinated phrases at the top
-- | of a clause, at the band height given, each measuring of its object
-- | passed to the recording function as a line.
recordingMeasures ∷ Int → Style → (String → String) → Measures
recordingMeasures height style record = measures { slotAt = recordedSlotAt }
  where
  measures = measuresOf (topOf style) Nothing
  recordedSlotAt precision role at part =
    map (recordedWith precision at) (measures.slotAt precision role at part)
  recordedWith precision at parts =
    const parts (record (recordOf precision at parts))
  recordOf precision at parts = case precision of
    Rough → line "rough" at parts.fragment.junctions
    Exact steps → line "exact" at steps
  line name (Point point) steps = joinWith "|"
    [ name, show (residueOf point.y), show steps ]
  residueOf y = mod (toBigInt y / BigInt.fromInt stepFall)
    (BigInt.fromInt (periodAt height))

-- | Whether there is an exact measuring and each was given, for the
-- | phrases in the object, the steps that a rough measuring at the same
-- | residue records.
hintsAgree ∷ Array String → Boolean
hintsAgree records = Array.all roughAgrees exact && not (Array.null exact)
  where
  entries = Array.mapMaybe entryOf records
  exact = Array.filter (hasPrecision "exact") entries
  rough = Array.filter (hasPrecision "rough") entries
  hasPrecision name entry = entry.precision == name
  roughAgrees entry = Array.any (sameAs entry) rough
  sameAs entry other = other.residue == entry.residue
    && other.steps == entry.steps

-- | A line read back: its precision, residue and steps.
entryOf
  ∷ String
  → Maybe { precision ∷ String, residue ∷ String, steps ∷ String }
entryOf record = case split (Pattern "|") record of
  [ precision, residue, steps ] → Just (entry precision residue steps)
  _ → Nothing
  where
  entry precision residue steps = { precision, residue, steps }
