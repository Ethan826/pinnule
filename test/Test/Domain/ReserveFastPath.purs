-- | The fast paths of `Domain.Reserve` and `Domain.ReserveBelow` (the
-- | P3-T02a follow-up carried by P3-T02b): each gives exactly what its
-- | general path gives on inputs with no rays, with rays on the left (the
-- | placed side, or the pieces stacked before) only, on the right (the
-- | next side, or the piece stacked) only, and with shelves but no rays.
-- | Every case with a ray is one where the ray changes the answer from
-- | the one with the ray taken away, so a fast path taken when one side
-- | has rays gives another answer there and fails.
module Test.Domain.ReserveFastPath (reserveFastPathSpec) where

import Prelude

import Data.Array as Array
import Data.Maybe (fromMaybe)
import Domain.Extent (CornerPoint, bandExtent)
import Domain.Geometry (Units, fromInt)
import Domain.Reserve (fitClear, fitClearGeneral, raysMet, raysMetGeneral)
import Domain.ReserveBelow
  ( Piece
  , Spacing
  , Stacked
  , droppedClear
  , droppedClearGeneral
  , positiveStep
  , unitStep
  )
import Test.Domain.Reserve
  ( Side
  , box
  , down
  , gap
  , raysOnly
  , shelf
  , side
  , up
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | A fit's two sides.
type FitCase = { placed ∷ Side, next ∷ Side }

-- | A stacking: the pieces before, the piece and the depth it starts at.
type StackCase = { stacked ∷ Array Stacked, piece ∷ Piece, from ∷ Units }

reserveFastPathSpec ∷ Spec Unit
reserveFastPathSpec =
  describe "Domain.Reserve, the fast path with no rays" do
    it "fits as the general path does, with and without rays" do
      map fastFit fitCases `shouldEqual` map generalFit fitCases
    it "fits otherwise in each rayed case once its ray is taken away" do
      changed (map generalFit rayedFits) (map generalFit unrayedFits)
        `shouldEqual` [ true, true, true, true ]
    it "meets rays as the general path does, with and without rays" do
      map (raysMet gap) meetCases `shouldEqual`
        map (raysMetGeneral gap) meetCases
    it "meets a ray on one piece only, which the pieces without it do not"
      do
        map (raysMetGeneral gap) [ rayedLeft, rayedRight ]
          `shouldEqual` [ true, true ]
    it "drops as the general path does, with and without rays" do
      map fastDrop stackCases `shouldEqual` map generalDrop stackCases
    it "drops further with a ray above only, or below only, than without"
      do
        map droppedFurther [ rayAbove, rayBelow ] `shouldEqual` [ true, true ]
  where
  fastFit fitting = fitClear gap fitting.placed fitting.next
  generalFit fitting = fitClearGeneral gap fitting.placed fitting.next
  fastDrop stacking = droppedClear spacing stacking.stacked stacking.piece
    stacking.from
  generalDrop stacking = droppedClearGeneral spacing stacking.stacked
    stacking.piece
    stacking.from
  droppedFurther stacking = generalDrop stacking > stacking.from
  changed = Array.zipWith (/=)

-- | Every fit compared: none with a ray, the shelves alone, and each case
-- | with a ray on one side only.
fitCases ∷ Array FitCase
fitCases = unrayedFits <> rayedFits <> shelvedFits

-- | The fits with a ray on one side only: the placed side's, then the
-- | next side's, a downward and an upward one each.
rayedFits ∷ Array FitCase
rayedFits =
  [ { placed: side [] [ down 0 0 ] [], next: side [ box 0 4 10 20 ] [] [] }
  , { placed: side [] [ up 0 0 ] [], next: side [ box 0 (-20) 10 (-4) ] [] [] }
  , { placed: side [ box (-10) 4 0 20 ] [] [], next: side [] [ down 0 0 ] [] }
  , { placed: side [ box (-10) (-20) 0 (-4) ] [] []
    , next: side [] [ up 0 0 ] []
    }
  ]

-- | The same fits with their rays taken away.
unrayedFits ∷ Array FitCase
unrayedFits = map withoutRays rayedFits
  where
  withoutRays fitting =
    { placed: fitting.placed { rays = [] }, next: fitting.next { rays = [] } }

-- | Fits with shelves and extents but no rays.
shelvedFits ∷ Array FitCase
shelvedFits =
  [ { placed: side [] [] [ shelf 0 400 ], next: side [] [] [ shelf 0 40 ] }
  , { placed: (side [ box 0 0 30 4 ] [] [ shelf 0 400 ])
        { extent = bandExtent zero (fromInt 0) (fromInt 30) }
    , next: (side [ box 0 0 10 4 ] [] [ shelf 40 80 ])
        { extent = bandExtent zero (fromInt 0) (fromInt 10) }
    }
  ]

-- | Pieces drawn together: none with a ray, shelves alone, and a ray on
-- | one piece only.
meetCases ∷ Array (Array Side)
meetCases =
  [ [ side [ box 0 4 10 20 ] [] [], side [ box 0 0 4 4 ] [] [] ]
  , [ side [] [] [ shelf 0 400 ], side [ box 0 4 10 20 ] [] [ shelf 0 40 ] ]
  , rayedLeft
  , rayedRight
  ]

rayedLeft ∷ Array Side
rayedLeft = [ side [] [ down 0 0 ] [], side [ box 0 4 10 20 ] [] [] ]

rayedRight ∷ Array Side
rayedRight = [ side [ box 0 4 10 20 ] [] [], side [] [ down 0 0 ] [] ]

-- | Stackings: none with a ray, shelves alone, a ray above only and a
-- | ray below only.
stackCases ∷ Array StackCase
stackCases =
  [ { stacked: [ placedAt (boxOnly [ box (-5) 0 5 4 ]) ]
    , piece: boxOnly [ box (-5) 0 5 4 ]
    , from: fromInt 4
    }
  , { stacked: [ placedAt (raysOnly []) { shelf = [ shelf 0 400 ] } ]
    , piece: (raysOnly []) { shelf = [ shelf 0 40 ] }
    , from: fromInt 4
    }
  , rayAbove
  , rayBelow
  ]

-- | A ray above, in the column of a box below, which clears it at a
-- | depth of 20.
rayAbove ∷ StackCase
rayAbove =
  { stacked: [ placedAt (raysOnly [ down 0 0 ]) ]
  , piece: boxOnly [ box 3 0 4 4 ]
  , from: fromInt 4
  }

-- | A ray below running up, in the column of a box above, which clears
-- | it only further down.
rayBelow ∷ StackCase
rayBelow =
  { stacked: [ placedAt (boxOnly [ box (-1) 0 0 4 ]) ]
  , piece: raysOnly [ up 3 0 ]
  , from: fromInt 4
  }

boxOnly ∷ Array (Array CornerPoint) → Piece
boxOnly shapes = { shapes, rays: [], shelf: [] }

placedAt ∷ Piece → Stacked
placedAt piece = { piece, depth: fromInt 0 }

spacing ∷ Spacing
spacing = { gap, step: fromMaybe unitStep (positiveStep (fromInt 4)) }
