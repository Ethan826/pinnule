-- | G4d steps 2 and 3: which phrases on a line may pass under what
-- | follows them, and each hung low beneath it. A phrase may move if it
-- | hangs from a plain slot with no appositive of its own and no
-- | relative clause at any depth (`Domain.Diagram.Clauses`); an
-- | appositive inside its object does not matter. Joined modifiers never
-- | move, nor does anything on a fork, nor a phrase whose object holds
-- | its relative clause's port (`Features.Layout.PortFloor`): raising it
-- | could set it above its port's floor, and no original shows one
-- | moving. Each stands in the way like any branch. No phrase on any line
-- | of a phrase's object moves either: there none is made ready
-- | (`Features.Layout.Within`, `Passing`).
-- |
-- | From the last part to the first, and in each from its last branch to
-- | its first, a phrase with something in the way to its right is hung
-- | with its object an em / 16 below a depth one band below the lowest
-- | point of all that stands in its way as now hung
-- | (`Features.Layout.Lowering`, `Beneath`). Within a stretch, only the
-- | later branches of the phrase's own slot stand in its way; across
-- | dividers, every branch and fork after it on the line does. A divider
-- | or a bare word is no reason to move.
module Features.Layout.UnderLow
  ( Reach(..)
  , Place
  , Pending
  , Low
  , lowHung
  , placesOf
  , setAt
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Foldable (foldM, maximum)
import Data.Maybe (Maybe(..), fromMaybe, isNothing, maybe, maybe')
import Data.Traversable (sequence)
import Domain.Diagram (Branch(..), Part(..), Slot)
import Domain.Diagram.Clauses (slotHoldsClause)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, fromInt)
import Features.Layout.CoordinationRow (bandBelow, bottomOf)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure (Lowered, Measured, Ready, ReadyPhrase)
import Features.Layout.Lowering (Lowering(..))
import Features.Layout.ObjectCache (Kept, Objects, noObjects)
import Features.Layout.PortFloor (holdsPort)
import Features.Layout.Style (Style)

-- | What stands in a phrase's way: the later branches of its own slot,
-- | or everything after it on the line.
data Reach = InStretch | AcrossDividers

derive instance Eq Reach

-- | A branch's place: its part's index on the line, and its index among
-- | the slot's branches.
type Place = { part ∷ Int, branch ∷ Int }

-- | A phrase hung low: where it hangs, made ready, the depth its object
-- | lies below, and the objects measured in hanging it.
type Pending =
  { place ∷ Place, ready ∷ Ready, depth ∷ Units, objects ∷ Objects }

-- | How far down each part's branches hang, and each phrase hung low, in
-- | the order they were hung.
type Low = { lowered ∷ Array Lowered, pending ∷ Array Pending }

-- | Where the hanging stands: the lowest point of each branch of each
-- | part as now hung, a fork's as one, and what is hung low so far.
type Hanging = { bottoms ∷ Array (Array Units), low ∷ Low }

-- | What step 3 reads: the style, the reach, how phrases are made ready,
-- | the line's parts, each as measured on the line, and the phrases an
-- | earlier attempt on the line hung low, made ready alike, whose
-- | readiness and objects are reused.
type Line =
  { style ∷ Style
  , reach ∷ Reach
  , ready ∷ ReadyPhrase
  , parts ∷ Array Part
  , measured ∷ Array Measured
  , earlier ∷ Array Pending
  }

-- | Each phrase that may move and has something in its way hung low, or
-- | the first failure to hang one.
lowHung ∷ Line → Either LayoutFailure Low
lowHung line = _.low <$> foldM (hungAt line) started (placesOf line.parts)
  where
  started =
    { bottoms: Array.zipWith bottomsOf line.parts line.measured
    , low: { lowered: map unlowered line.measured, pending: [] }
    }
  unlowered measured = map (const Nothing) measured.branches

-- | The array of arrays with the value at the place.
setAt ∷ ∀ a. Place → a → Array (Array a) → Array (Array a)
setAt place value outer = fromMaybe outer
  (Array.modifyAt place.part setInner outer)
  where
  setInner inner = fromMaybe inner (Array.updateAt place.branch value inner)

-- | Every branch that may move, from the last part to the first, and in
-- | each from its last branch to its first.
placesOf ∷ Array Part → Array Place
placesOf parts = Array.reverse (Array.concat (Array.mapWithIndex inPart parts))
  where
  inPart part slotPart = case slotPart of
    Plain slot | movesIn slot → phrasesOf part slot
    _ → []
  phrasesOf part slot =
    Array.catMaybes (Array.mapWithIndex (phraseAt part) slot.branches)
  phraseAt part branch slotBranch = case slotBranch of
    Phrase phrase | not (holdsPort phrase.object) → Just (placeAt part branch)
    _ → Nothing
  placeAt part branch = { part, branch }

-- | Whether a slot's phrases may move: no appositive of its own, and no
-- | relative clause at any depth.
movesIn ∷ Slot → Boolean
movesIn slot = isNothing slot.appositive && not (slotHoldsClause slot)

-- | The lowest point of each branch of the part as measured: a fork's
-- | whole fragment as one, and nothing for a bare word.
bottomsOf ∷ Part → Measured → Array Units
bottomsOf part measured = case part of
  Plain _ → map bottomOf measured.branches
  Forked _ → [ bottomOf measured.fragment ]

-- | The phrase at the place hung low beneath what stands in its way, if
-- | anything does.
hungAt ∷ Line → Hanging → Place → Either LayoutFailure Hanging
hungAt line hanging place = maybe (pure hanging)
  (hungBeneath line hanging place)
  (bandBelow line.style <$> lowestInWay line.reach hanging.bottoms place)

-- | The phrase made ready where the part's measuring attached it and hung
-- | with its object below the depth.
hungBeneath
  ∷ Line → Hanging → Place → Units → Either LayoutFailure Hanging
hungBeneath line hanging place depth =
  maybe' readiedNow (pure <<< Just) (readiedBefore line place) >>= hungOr
  where
  hungOr = maybe (pure hanging) hungWith
  readiedNow _ = map (map fresh) (sequence readied)
  readied = do
    part ← Array.index line.parts place.part
    measured ← Array.index line.measured place.part
    branch ← Array.index measured.branches place.branch
    line.ready place.part part place.branch (levelOf branch)
  fresh ready = { value: ready, objects: noObjects }
  hungWith found = recorded hanging place depth found.value <$>
    found.value.lowerable.hang (Just (Beneath depth)) found.objects

-- | The phrase at the place as an earlier attempt made it ready, with
-- | the objects it measured, if it did.
readiedBefore ∷ Line → Place → Maybe (Kept Ready)
readiedBefore line place = keptOf <$>
  Array.find (samePlace place <<< _.place) line.earlier
  where
  keptOf pending = { value: pending.ready, objects: pending.objects }

-- | Whether two places are one.
samePlace ∷ Place → Place → Boolean
samePlace place other =
  place.part == other.part && place.branch == other.branch

-- | The hanging with the phrase hung low recorded.
recorded ∷ Hanging → Place → Units → Ready → Kept Fragment → Hanging
recorded hanging place depth ready hung =
  { bottoms: setAt place (bottomOf hung.value) hanging.bottoms
  , low:
      { lowered: setAt place (Just (Beneath depth)) hanging.low.lowered
      , pending: Array.snoc hanging.low.pending
          { place, ready, depth, objects: hung.objects }
      }
  }

-- | The lowest point of everything in the phrase's way, if anything is.
lowestInWay ∷ Reach → Array (Array Units) → Place → Maybe Units
lowestInWay reach bottoms place = maximum (ownLater <> beyond)
  where
  own = fromMaybe [] (Array.index bottoms place.part)
  ownLater = Array.drop (place.branch + 1) own
  beyond = case reach of
    InStretch → []
    AcrossDividers → later
  later = Array.concat (Array.drop (place.part + 1) bottoms)

-- | The point at the attachment's height and x = 0, where a phrase is
-- | made ready before it is moved to where it stands.
levelOf ∷ Fragment → Point
levelOf branch = Point { x: fromInt 0, y: yOf branch.anchors.left }
  where
  yOf (Point point) = point.y
