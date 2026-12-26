-- | Read an opening frame from its dashed stroke and the arm centers.
module Test.OpeningForkReading
  ( openingTriangle
  , openingArms
  , openingApexes
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.Ord (abs)
import Domain.Geometry (Point, toBigInt)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , Segment
  , strokePattern
  , strokeWidth
  )
import Test.ForkReading (isPrintArm, upperOpeningCorners, xOf, yOf)
import Test.LayoutDiagrams (isLevel, segmentsOf)

-- | The opening triangle, only when its two arms meet the dashed stroke
-- | at its ends. The tine establishes the actual corner of a tucked arm.
openingTriangle ∷ Drawing → Segment → Maybe Point
openingTriangle drawing joiner = do
  upper ← Array.find ((_ == joiner.from) <<< _.to) arms
  lower ← Array.find ((_ == joiner.to) <<< _.to) arms
  if upper.from == lower.from then Just upper.from else Nothing
  where
  arms = openingArms drawing

openingArms ∷ Drawing → Array Segment
openingArms drawing = Array.mapMaybe atTine candidates
  where
  segments = segmentsOf drawing
  tines = Array.filter solidLevel segments
  candidates = Array.mapMaybe withCorner (Array.filter isPrintArm segments)
  withCorner arm = setCorner arm <$> Array.find (joinsTine arm) tines
  setCorner arm tine = arm { to = tine.from }
  atTine arm
    | Array.any (reflected arm) candidates = Just arm
    | otherwise = Nothing
  solidLevel segment = isLevel segment && strokePattern segment.stroke == Solid

-- | The opening apexes, including kept frames represented by heavy corners.
openingApexes ∷ Drawing → Array Point
openingApexes drawing = Array.nubByEq eq
  (map _.from (openingArms drawing) <> map _.from (upperOpeningCorners drawing))

joinsTine ∷ Segment → Segment → Boolean
joinsTine arm line = xOf arm.from < xOf line.from
  && xOf arm.to >= xOf line.from
  && xOf arm.to <= xOf line.to
  && run * dropToCorner == fall * runToCorner
  && abs dropPast + abs dropPast <= toBigInt (strokeWidth line.stroke)
  where
  run = xOf arm.to - xOf arm.from
  fall = yOf arm.to - yOf arm.from
  runToCorner = xOf line.from - xOf arm.from
  dropToCorner = yOf line.from - yOf arm.from
  dropPast = yOf arm.to - yOf line.from

reflected ∷ Segment → Segment → Boolean
reflected first second = first.from == second.from
  && first.stroke == second.stroke
  && xOf first.to == xOf second.to
  && yOf first.to /= yOf second.to
  && yOf first.to + yOf second.to == yOf first.from + yOf first.from
