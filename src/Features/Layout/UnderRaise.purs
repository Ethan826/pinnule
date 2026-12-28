-- | G4d step 4: each phrase hung low brought up again. The line solved
-- | with the phrases hung low keeps its positions. In the order they
-- | were hung low, from the last part to the first and in each from its
-- | last branch to its first, each phrase is hung at the first step of
-- | its junction, from its own step on, that is not blocked
-- | (`Features.Layout.UnderBlocked`) and at which Kennedy's fit of it
-- | against everything to its right, as raised so far, dividers
-- | included, an em / 16 apart, needs no further distance: the scan of
-- | `Features.Layout.CoordinationDepth` with a least gap of nothing,
-- | bounded by the depth it was hung low beneath. If no step does, it
-- | takes the step that scan settles on. Later parts' words are not
-- | checked here: they stand above the line, where no phrase hung below
-- | it can reach them. The steps chosen here decide nothing about
-- | clearance: the line is measured and solved again with them, and that
-- | solve checks every pair of parts (`Features.Layout.UnderLine`).
module Features.Layout.UnderRaise (raisedSteps) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Foldable (foldM, foldl)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Offset(..), Point(..), Units, fromBigInt)
import Domain.Reserve (fitClear)
import Domain.Translation (translateCornerPoint)
import Features.Layout.CoordinationDepth (clearestPhrase)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure (Lowered, Ready, Rigid)
import Features.Layout.LinePlacement (Solved, placedParts)
import Features.Layout.LineStretch (DividerContent)
import Features.Layout.Lowering (Lowerable, Lowering(..))
import Features.Layout.ObjectCache (noObjects)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)
import Features.Layout.UnderBlocked (blockedBy, isBlocked)
import Features.Layout.UnderLow (Low, Pending, Place, setAt)

-- | Where the raising stands: every part's branches where they stand on
-- | the line, a fork as one, the dividers there, and the steps chosen.
type Raising =
  { branches ∷ Array (Array Fragment)
  , dividers ∷ Array Fragment
  , lowered ∷ Array Lowered
  }

-- | The steps each phrase hung low is raised to on the line solved with
-- | them hung low, or the first failure to hang one.
raisedSteps
  ∷ Style
  → Array DividerContent
  → Solved
  → Low
  → Either LayoutFailure (Array Lowered)
raisedSteps style dividers solved low =
  _.lowered <$> foldM (raisedNext style) started low.pending
  where
  started = { branches, dividers: placedDividers, lowered: low.lowered }
  placed = placedParts solved.solution solved.prepared.contents ends
  ends = Array.scanl (+) zero (map _.width solved.solution)
  branches = map standing placed
  standing part = maybe [ part.fragment ] (const part.branches) part.words
  placedDividers = Array.zipWith movedTo ends dividers
  movedTo end divider = shift (fromBigInt end) divider.fragment

-- | The next phrase raised, and recorded where it then stands.
raisedNext
  ∷ Style → Raising → Pending → Either LayoutFailure Raising
raisedNext style raising pending = maybe (pure raising) raisedFrom
  (atPlace raising.branches pending.place)
  where
  raisedFrom low = recordedAt raising pending.place <$>
    raisedPhrase style (rightOf raising pending.place) pending
      (xOf low.anchors.left)

-- | The phrase raised where it attaches, clear of the shapes given.
raisedPhrase
  ∷ Style
  → Array Fragment
  → Pending
  → Units
  → Either LayoutFailure Fragment
raisedPhrase style right pending along = do
  rigid ← pending.ready.rigid noObjects
  let blocked = blockedBy (movedRigid along rigid.value) (shapesOf right)
  _.value <$> clearestPhrase
    { gapOf: furtherNeeded style right
    , atLeast: const mempty
    , blocked: isBlocked blocked
    }
    mempty
    pending.depth
    (movedAlong along pending.ready)

-- | How much further Kennedy's fit, an em / 16 apart, would move what
-- | stands to the right of the phrase as hung: nothing if it fits.
furtherNeeded ∷ Style → Array Fragment → Fragment → Units
furtherNeeded style right phrase = foldl max mempty
  (Array.mapMaybe fitted right)
  where
  fitted standing = fitClear (sixteenthOfEm (settingsOf style)) phrase standing

-- | The phrase made ready at x = 0, hung moved along the line to where it
-- | attaches; nothing known of it without hanging it.
movedAlong ∷ Units → Ready → Lowerable
movedAlong along ready = { hang: hungThere, within: unknown }
  where
  hungThere lowering objects = moved <$> ready.lowerable.hang lowering objects
  moved kept = kept { value = shift along kept.value }
  unknown _ _ objects = pure { value: Nothing, objects }

-- | The rigid shapes moved along the line to where the phrase attaches.
movedRigid ∷ Units → Rigid → Rigid
movedRigid along rigid = rigid { shapes = map (map moved) rigid.shapes }
  where
  moved = translateCornerPoint (Offset { x: along, y: mempty })

-- | Everything standing to the right of the place: the later branches of
-- | its slot, every part after it, and the dividers after its part.
rightOf ∷ Raising → Place → Array Fragment
rightOf raising place = ownLater <> later <> dividers
  where
  own = fromMaybe [] (Array.index raising.branches place.part)
  ownLater = Array.drop (place.branch + 1) own
  later = Array.concat (Array.drop (place.part + 1) raising.branches)
  dividers = Array.drop place.part raising.dividers

-- | Every shape the fragments draw.
shapesOf ∷ Array Fragment → Array (Array CornerPoint)
shapesOf fragments = Array.concatMap _.shapes fragments

-- | The raising with the phrase at the place where it now stands, and
-- | its step recorded.
recordedAt ∷ Raising → Place → Fragment → Raising
recordedAt raising place phrase = raising
  { branches = setAt place phrase raising.branches
  , lowered = setAt place (Just (FromStep (stepOf phrase))) raising.lowered
  }

-- | The branch at the place, where it stands.
atPlace ∷ Array (Array Fragment) → Place → Maybe Fragment
atPlace branches place =
  Array.index branches place.part >>= flip Array.index place.branch

-- | The step a phrase's junction takes, the first its fragment records.
stepOf ∷ Fragment → Units
stepOf fragment = fromMaybe mempty (Array.head fragment.junctions)

xOf ∷ Point → Units
xOf (Point point) = point.x
