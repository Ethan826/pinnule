-- | The scan of `clearestPhrase` with a least gap of nothing, as G4d
-- | raises a phrase (`Features.Layout.UnderRaise`), run on fragments that
-- | draw nothing but the step their junction takes: a phrase whose own
-- | step is 2, hung at the bound at step 10, whose gap is the least at
-- | the steps given alone, the steps inside an interval blocked.
module Test.UnderScans
  ( scannedTo
  , scannedSettling
  , scannedIn
  , settlesPastThree
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Extent (noExtent)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry (Point(..), Units, boxOf, fromInt)
import Features.Layout.CoordinationDepth (clearestPhrase)
import Features.Layout.Descenders (Forbidden)
import Features.Layout.Lowering (Lowering(..))
import Features.Layout.UnderBlocked (isBlocked)

-- | The step the scan takes, steps 4 and 5 blocked.
scannedTo ∷ Array Int → Maybe Units
scannedTo = scannedSettling identity

-- | A hanging asked for step 3 that settles at step 4.
settlesPastThree ∷ Units → Units
settlesPastThree step
  | step == fromInt 3 = fromInt 4
  | otherwise = step

-- | As `scannedTo`, the phrase asked for a step from it on hung at the
-- | step the function gives.
scannedSettling ∷ (Units → Units) → Array Int → Maybe Units
scannedSettling = scannedIn { after: fromInt 1, before: fromInt 4 }

-- | As `scannedSettling`, the steps inside the interval given from the
-- | phrase's own step blocked.
scannedIn ∷ Forbidden → (Units → Units) → Array Int → Maybe Units
scannedIn interval settle clear = case scanned of
  Right kept → Array.head kept.value.junctions
  Left _ → Nothing
  where
  scanned = clearestPhrase
    { gapOf, atLeast: const mempty, blocked: isBlocked blocked }
    mempty
    mempty
    { hang: hungAt, within: unknown }
  blocked = { own: fromInt 2, forbidden: [ interval ] }
  gapOf fragment
    | Array.any (atClear fragment) clear = mempty
    | otherwise = fromInt 1
  atClear fragment step = Array.head fragment.junctions == Just (fromInt step)
  hungAt lowering objects = pure { value: atStep (stepFor lowering), objects }
  unknown _ _ objects = pure { value: Nothing, objects }
  stepFor lowering = case lowering of
    Nothing → fromInt 2
    Just (FromStep steps) → settle steps
    Just (Beneath _) → fromInt 10

-- | A fragment that draws nothing, its one junction at the step.
atStep ∷ Units → Fragment
atStep step = unconnected
  { bounds: boxOf origin origin
  , anchors:
      { left: origin
      , right: origin
      , attachments: []
      , marked: { first: origin, last: origin }
      }
  , primitives: []
  , shapes: []
  , extent: noExtent
  , junctions: [ step ]
  , crossings: []
  }
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }
