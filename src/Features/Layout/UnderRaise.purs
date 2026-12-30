-- | G4d step 4: each phrase hung low brought up again. The line solved
-- | with the phrases hung low keeps its positions. In the order they
-- | were hung low, from the last part to the first and in each from its
-- | last branch to its first, each phrase is hung at the first step of
-- | its junction, from its own step on, that is not blocked and at
-- | which Kennedy's fit of it against everything to its right, as raised
-- | so far, dividers included, an em / 16 apart, needs no further
-- | distance: the scan of `Features.Layout.CoordinationDepth` with a
-- | least gap of nothing, bounded by the depth it was hung low beneath.
-- | A step is blocked (`Features.Layout.UnderBlocked`) where the
-- | phrase's rigid shapes, moved down the slant to it, meet a shape to
-- | its right as exact shapes with no margin, or, measured in bands, do
-- | not fit the extent of something to its right by the hair (ruling
-- | R32). Both hold the plain way as by the shortcuts, so both choose
-- | the same steps. A blocked step is passed over by rule even where the
-- | phrase hung there would fit. If
-- | no step serves, it takes the step that scan settles on: the earliest
-- | unblocked step no wider than at the bound, or else the bound,
-- | blocked or not (ruling R26). Later parts' words are not checked
-- | here: they stand above the line, where no phrase hung below it can
-- | reach them. The steps chosen here decide nothing about clearance:
-- | the line is measured and solved again with them, and that solve
-- | checks every pair of parts (`Features.Layout.UnderLine`).
-- |
-- | Two shortcuts choose the same steps as the plain way, which the
-- | tests keep beside them (`Features.Layout.LineMeasure`, `Way`). The
-- | objects the phrase measured hung low, and hung at its own step for
-- | its rigid shapes, are reused by band shift
-- | (`Features.Layout.ObjectCache`). And a step is passed unhung where
-- | what the phrase surely draws there (`Features.Layout.PhraseBound`),
-- | moved along the line, already needs some further distance against
-- | what stands to its right: Kennedy's fit of the whole phrase takes in
-- | every band at least what that part needs there, so the part's fit
-- | is never more than the phrase's (`furtherAtLeast`).
module Features.Layout.UnderRaise
  ( raisedSteps
  , furtherNeeded
  , furtherAtLeast
  , movedAlong
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Foldable (foldM, foldl, maximum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Extent (CornerPoint, fit, fitMoved, shiftExtent)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Offset(..), Point(..), Units, fromBigInt)
import Domain.Reserve (fitClear)
import Domain.Translation (translateCornerPoint)
import Features.Layout.CoordinationDepth (clearestPhraseFrom)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure (Lowered, Ready, Rigid, Way(..))
import Features.Layout.LinePlacement (Solved, placedParts)
import Features.Layout.LineStretch (DividerContent)
import Features.Layout.Lowering (Contained, Lowerable, Lowering(..))
import Features.Layout.ObjectCache (noObjects)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)
import Features.Layout.UnderBlocked (bandsBlock, blockedBy, isBlocked)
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
  → Way
  → Array DividerContent
  → Solved
  → Low
  → Either LayoutFailure (Array Lowered)
raisedSteps style way dividers solved low =
  _.lowered <$> foldM (raisedNext style way) started low.pending
  where
  started = { branches, dividers: placedDividers, lowered: low.lowered }
  placed = placedParts solved.solution solved.prepared.contents ends
  ends = Array.scanl (+) zero (map _.width solved.solution)
  branches = map standing placed
  standing part = maybe [ part.fragment ] (const part.branches) part.words
  placedDividers = Array.zipWith movedTo ends dividers
  movedTo end divider = shift (fromBigInt end) divider.fragment

-- | How much further Kennedy's fit, an em / 16 apart, would move what
-- | stands to the right of the phrase as hung: nothing if it fits.
furtherNeeded ∷ Style → Array Fragment → Fragment → Units
furtherNeeded style right phrase = foldl max mempty
  (Array.mapMaybe fitted right)
  where
  fitted standing = fitClear (sixteenthOfEm (settingsOf style)) phrase standing

-- | No more than `furtherNeeded` for a phrase that draws the part given:
-- | Kennedy's fit of the part's extents alone, which `fitClear` of the
-- | phrase's never falls below (`Domain.Extent`), since in each band of
-- | the part the phrase reaches at least as far right.
furtherAtLeast ∷ Style → Array Fragment → Contained → Units
furtherAtLeast style right part = foldl max mempty
  (Array.mapMaybe fitted right)
  where
  hair = sixteenthOfEm (settingsOf style)
  fitted standing = maximum
    ( Array.catMaybes
        [ fitMoved hair part.bands part.along part.extent standing.extent
        , fit hair part.fixed standing.extent
        ]
    )

-- | The phrase made ready at x = 0, hung moved along the line to where it
-- | attaches; and what it surely draws hung from a step, moved alike, if
-- | that is known and the shortcuts are taken.
movedAlong ∷ Way → Units → Ready → Lowerable
movedAlong way along ready = { hang: hungThere, within }
  where
  hungThere lowering objects = moved <$> ready.lowerable.hang lowering objects
  moved kept = kept { value = shift along kept.value }
  within = case way of
    Shortcuts → withinThere
    Plainly → unknown
  withinThere rulesOut steps objects = movedKept
    <$> ready.lowerable.within (rulesOut <<< movedPart) steps objects
  movedKept kept = kept { value = map movedPart kept.value }
  movedPart part = part
    { along = part.along <> along, fixed = shiftExtent along part.fixed }
  unknown _ _ objects = pure { value: Nothing, objects }

-- | The next phrase raised, and recorded where it then stands.
raisedNext
  ∷ Style → Way → Raising → Pending → Either LayoutFailure Raising
raisedNext style way raising pending = maybe (pure raising) raisedFrom
  (atPlace raising.branches pending.place)
  where
  raisedFrom low = recordedAt raising pending.place <$>
    raisedPhrase style way (rightOf raising pending.place) pending
      (xOf low.anchors.left)

-- | The phrase raised where it attaches, clear of the shapes given, from
-- | the objects it measured hung low and hung for its rigid shapes, if
-- | the shortcuts are taken.
raisedPhrase
  ∷ Style
  → Way
  → Array Fragment
  → Pending
  → Units
  → Either LayoutFailure Fragment
raisedPhrase style way right pending along = do
  rigid ← pending.ready.rigid (keptFor pending.objects)
  let
    moved = movedRigid along rigid.value
    exactly = blockedBy moved (shapesOf right)
    banded =
      { hair: sixteenthOfEm settings
      , bandHeight: settings.bandHeight
      , rigid: moved
      , right: map _.extent right
      }
    passedOver step = isBlocked exactly step || bandsBlock banded step
  _.value <$> clearestPhraseFrom (keptFor rigid.objects)
    { gapOf: furtherNeeded style right
    , atLeast: furtherAtLeast style right
    , blocked: passedOver
    }
    mempty
    pending.depth
    (movedAlong way along pending.ready)
  where
  settings = settingsOf style
  keptFor objects
    | way == Shortcuts = objects
    | otherwise = noObjects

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
