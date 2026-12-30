-- | The scan of `clearestPhrase` with a least gap of nothing, as G4d
-- | raises a phrase (`Features.Layout.UnderRaise`), run on fragments that
-- | draw nothing but the step their junction takes: a phrase whose own
-- | step is 2, hung at the bound at step 10, whose gap is the least at
-- | the steps given alone, the steps inside an interval blocked; and a
-- | rigid shape's steps blocked by the exact shapes and by the bands.
module Test.UnderScans
  ( scannedTo
  , scannedSettling
  , scannedIn
  , settlesPastThree
  , blockedBothWays
  ) where

import Prelude

import Domain.Slope (cornerPartsPerUnit, modifierDimensions)

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Extent (CornerPoint, extentOf, noExtent)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry (Point(..), Units, boxOf, fromInt)
import Features.Layout.CoordinationDepth (clearestPhrase)
import Features.Layout.Descenders (Forbidden)
import Features.Layout.Lowering (Lowering(..))
import Features.Layout.UnderBlocked (bandsBlock, blockedBy, isBlocked)
import JS.BigInt as BigInt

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

-- | At the steps given, whether the exact shapes block a rigid shape
-- | and whether the bands do, its own step 2, the bands 10 falls of the
-- | slant high and the hair 100 units. The shape, a unit square, stands
-- | at its own step a fall and a unit above the foot of band 0; one
-- | step down it is still in band 0, two steps down in band 1. Beside
-- | it in band 0, 2 units past where one step takes it, a unit square
-- | stands near the band's top, so the exact shapes never meet.
blockedBothWays ∷ Array Int → { exact ∷ Array Boolean, bands ∷ Array Boolean }
blockedBothWays steps =
  { exact: map (isBlocked (blockedBy rigid [ standing ]) <<< fromInt) steps
  , bands: map (bandsBlock banded <<< fromInt) steps
  }
  where
  run = modifierDimensions.run
  fall = modifierDimensions.fall
  height = 10 * fall
  rigid = { step: fromInt 2, shapes: [ square 0 (height - fall - 1) ] }
  standing = square (run + 2) 1
  banded =
    { hair: fromInt 100
    , bandHeight: fromInt height
    , rigid
    , right: [ extentOf (fromInt height) standing ]
    }

-- | The unit square whose least corner is at the point given in units,
-- | in corner parts, its corners in order around it.
square ∷ Int → Int → Array CornerPoint
square x y = map corner
  [ { x, y }, { x: x + 1, y }, { x: x + 1, y: y + 1 }, { x, y: y + 1 } ]
  where
  corner point =
    { x: BigInt.fromInt point.x * cornerPartsPerUnit
    , y: BigInt.fromInt point.y * cornerPartsPerUnit
    }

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
