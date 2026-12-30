-- | Where G4d's raise stands (`Features.Layout.UnderRaise`): each part's
-- | branches where they stand on the line, a fork as one; what each
-- | slot's own fragment reserves beside them; the dividers; and the
-- | steps chosen so far.
-- |
-- | A slot stands as its branches, its words left out: they stand above
-- | the line, where no phrase hung below it can reach them. What its
-- | fragment reserves stands beside them: the ray and shelf of a
-- | relative clause pending on it reach below the line
-- | (`Domain.Reserve`, `fitClear`; ruling R37, gate 3's F1). What
-- | the phrase's own slot reserves is left out: that slot holds no clause
-- | (`Features.Layout.UnderLow`), and when it is measured again with the
-- | steps chosen, a port's ray, if it is a port, still runs up from its
-- | line. A reservation draws no shape and occupies no band, so the
-- | blocked tests (`Features.Layout.UnderBlocked`), which are rules on
-- | shapes, and `furtherAtLeast`, which fits extents, see nothing of it.
module Features.Layout.UnderRaising
  ( Raising
  , raisingOf
  , rightOf
  , recordedAt
  , atPlace
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Extent (noExtent)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units)
import Features.Layout.LineMeasure (Lowered, Measured)
import Features.Layout.Lowering (Lowering(..))
import Features.Layout.UnderLow (Place, setAt)

-- | Where the raising stands: every part's branches where they stand on
-- | the line, a fork as one; what each slot's own fragment reserves; the
-- | dividers there; and the steps chosen.
type Raising =
  { branches ∷ Array (Array Fragment)
  , reserved ∷ Array (Array Fragment)
  , dividers ∷ Array Fragment
  , lowered ∷ Array Lowered
  }

-- | Where the raising starts, from the parts and dividers where they
-- | stand and the steps chosen so far. A slot stands as its branches and
-- | what its fragment reserves; a fork whole.
raisingOf ∷ Array Measured → Array Fragment → Array Lowered → Raising
raisingOf placed dividers lowered =
  { branches: map standing placed
  , reserved: map reservedBy placed
  , dividers
  , lowered
  }
  where
  standing part = maybe [ part.fragment ] (const part.branches) part.words
  reservedBy part = maybe [] (const (reservations part.fragment)) part.words

-- | Everything standing to the right of the place: the later branches of
-- | its slot, every part after it with what its slot reserves, and the
-- | dividers after its part.
rightOf ∷ Raising → Place → Array Fragment
rightOf raising place = ownLater <> later <> reserved <> dividers
  where
  own = fromMaybe [] (Array.index raising.branches place.part)
  ownLater = Array.drop (place.branch + 1) own
  later = Array.concat (Array.drop (place.part + 1) raising.branches)
  reserved = Array.concat (Array.drop (place.part + 1) raising.reserved)
  dividers = Array.drop place.part raising.dividers

-- | The raising with the phrase at the place where it now stands, and
-- | its step recorded.
recordedAt ∷ Raising → Place → Fragment → Raising
recordedAt raising place phrase = raising
  { branches = setAt place phrase raising.branches
  , lowered = setAt place (Just (FromStep (stepOf phrase))) raising.lowered
  }

-- | The branch at the place, where it stands.
atPlace ∷ Raising → Place → Maybe Fragment
atPlace raising place =
  Array.index raising.branches place.part >>= flip Array.index place.branch

-- | The rays and shelf a fragment reserves, a pending relative clause's;
-- | none if it reserves nothing.
reservations ∷ Fragment → Array Fragment
reservations fragment
  | Array.null fragment.rays && Array.null fragment.shelf = []
  | otherwise = [ reservingOnly fragment ]

-- | The fragment drawing and occupying nothing, its rays and shelf kept.
reservingOnly ∷ Fragment → Fragment
reservingOnly fragment = fragment
  { primitives = []
  , shapes = []
  , extent = noExtent
  , junctions = []
  , crossings = []
  }

-- | The step a phrase's junction takes, the first its fragment records.
stepOf ∷ Fragment → Units
stepOf fragment = fromMaybe mempty (Array.head fragment.junctions)
