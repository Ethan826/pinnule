-- | Oracle for the reviewed G2d line program. Three or four stretches,
-- | with three bands of short, long, or absent shapes, fork stubs and
-- | leaning dividers. Enumerate widths at a total in lexicographic
-- | order, and then enumerate the fork offsets in order. Compare the
-- | actually translated intervals, independently of the solver's rows.
module Test.Domain.LineBrute (lineBrute) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl, sum)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple(..))
import Domain.Extent (Extent, bandExtent, fit, merge, noExtent)
import Domain.Geometry (fromInt, toBigInt)
import Domain.Optimization.LineWidths
  ( Stretch(..)
  , Placement
  , Clearance
  , Location(..)
  , shortest
  )
import JS.BigInt as BigInt
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (Gen, chooseInt, vectorOf)
import Test.Sampled (SampledGroup, property, defaultSizes)

type Interval = { left ∷ Int, right ∷ Int }
type Bands = Array (Maybe Interval)
type Shape = { least ∷ Int, span ∷ Int, fork ∷ Boolean, bands ∷ Bands }
type Line = { shapes ∷ Array Shape, dividers ∷ Array Bands }
type Side = { location ∷ Location, bands ∷ Bands }
type Position = { width ∷ Int, offset ∷ Int }

lineBrute ∷ SampledGroup
lineBrute =
  { path: [ "Shortest line, generated" ]
  , checks:
      [ property defaultSizes "matches exhaustive widths and offsets"
          (agrees <$> lineOf)
      , property defaultSizes
          "matches exhaustive widths with an empty middle band"
          (agrees <$> farLineOf)
      ]
  }

agrees ∷ Line → Result
agrees line = case shortest (map stretchOf line.shapes) (rowsOf line) of
  Nothing → false === true
  Just answer → compared line answer

compared ∷ Line → Array Placement → Result
compared line answer = { below, atTotal } ===
  { below: Nothing, atTotal: Just answer }
  where
  total = fromMaybe 0 (BigInt.toInt (sum (map _.width answer)))
  below = map (map bigPosition) (brute line (total - 1))
  atTotal = map (map bigPosition) (brute line total)

bigPosition ∷ Position → Placement
bigPosition position =
  { width: BigInt.fromInt position.width
  , offset: BigInt.fromInt position.offset
  }

stretchOf ∷ Shape → Stretch
stretchOf shape = if shape.fork then fork else centered
  where
  least = BigInt.fromInt shape.least
  fork = Forked { stub: one, right: BigInt.fromInt 2, least }
  centered = Centered { span: BigInt.fromInt shape.span, least }

sidesOf ∷ Line → Array Side
sidesOf line = Array.concat (Array.mapWithIndex fromShape line.shapes)
  where
  fromShape index shape = Array.cons
    { location: Content index, bands: shape.bands }
    (Array.fromFoldable (divider index <$> Array.index line.dividers index))
  divider index bands = { location: Boundary (index + 1), bands }

rowsOf ∷ Line → Array Clearance
rowsOf line = Array.concatMap fromSide (Array.mapWithIndex Tuple sides)
  where
  sides = sidesOf line
  fromSide (Tuple index first) = Array.mapMaybe (gap first)
    (Array.drop (index + 1) sides)
  gap first last = makeRow first last <$> fit (fromInt 1) (extent first.bands)
    (extent last.bands)
  makeRow first last bound =
    { first: first.location, last: last.location, bound: toBigInt bound }

extent ∷ Bands → Extent
extent bands = foldl merge noExtent
  (Array.catMaybes (Array.mapWithIndex bandAt bands))
  where
  bandAt index = map (placed index)
  placed index interval = bandExtent (BigInt.fromInt index)
    (fromInt interval.left)
    (fromInt interval.right)

brute ∷ Line → Int → Maybe (Array Position)
brute line total = Array.findMap findOffsets (widthsAt line.shapes total)
  where
  findOffsets widths = Array.find (fits line)
    (offsetsAt (Array.zip line.shapes widths))

widthsAt ∷ Array Shape → Int → Array (Array Int)
widthsAt shapes total = case Array.uncons shapes of
  Nothing | total == 0 → [ [] ]
  Nothing → []
  Just next → do
    width ← ascending (leastWidth next.head) (total - minimumTotal next.tail)
    rest ← widthsAt next.tail (total - width)
    pure (Array.cons width rest)

minimumTotal ∷ Array Shape → Int
minimumTotal = sum <<< map leastWidth

leastWidth ∷ Shape → Int
leastWidth shape = max shape.least (if shape.fork then 3 else shape.span)

ascending ∷ Int → Int → Array Int
ascending first last
  | first > last = []
  | otherwise = Array.mapWithIndex counted entries
      where
      entries = Array.replicate (last - first + 1) unit
      counted index _ = first + index

offsetsAt ∷ Array (Tuple Shape Int) → Array (Array Position)
offsetsAt shapes = case Array.uncons shapes of
  Nothing → [ [] ]
  Just next → do
    position ← placements next.head
    rest ← offsetsAt next.tail
    pure (Array.cons position rest)

placements ∷ Tuple Shape Int → Array Position
placements (Tuple shape width) = map withOffset offsets
  where
  offsets = if shape.fork then forkOffsets else centeredOffset
  forkOffsets = ascending 1 (width - 2)
  centeredOffset = [ (width - shape.span) / 2 ]
  withOffset offset = { width, offset }

fits ∷ Line → Array Position → Boolean
fits line positions = Array.all clearOfEarlier (Array.mapWithIndex Tuple sides)
  where
  starts = Array.cons 0 (Array.scanl (+) 0 (map _.width positions))
  offset location = case location of
    Boundary index → fromMaybe 0 (Array.index starts index)
    Content index → contentOffset index
  contentOffset index = fromMaybe 0
    ( add <$> Array.index starts index <*> map _.offset
        (Array.index positions index)
    )
  placed side = { bands: side.bands, x: offset side.location }
  sides = map placed (sidesOf line)
  clearOfEarlier (Tuple index last) = Array.all (clears last)
    (Array.take index sides)
  clears last first = Array.all identity
    (Array.zipWith (clearBand first.x last.x) first.bands last.bands)

clearBand ∷ Int → Int → Maybe Interval → Maybe Interval → Boolean
clearBand first last (Just before) (Just after) =
  last + after.left >= first + before.right + 1
clearBand _ _ _ _ = true

lineOf ∷ Gen Line
lineOf = do
  count ← chooseInt 3 4
  shapes ← vectorOf count shapeOf
  dividers ← vectorOf (count - 1) dividerOf
  pure { shapes, dividers }

-- | A long occupied band across a gap in the middle stretch, while
-- | nearby bands have only short shapes. The far pair needs more
-- | clearance than any of the neighboring pairs can supply.
farLineOf ∷ Gen Line
farLineOf = do
  count ← chooseInt 3 4
  reach ← chooseInt 18 20
  shapes ← vectorOf count shortShape
  dividers ← vectorOf (count - 1) dividerOf
  pure { shapes: Array.mapWithIndex (addFarBand reach) shapes, dividers }

shortShape ∷ Gen Shape
shortShape = do
  span ← chooseInt 0 2
  least ← chooseInt (span + 2) (span + 4)
  kind ← chooseInt 0 3
  pure
    { span
    , least
    , fork: kind == 0
    , bands: [ Just { left: 0, right: 1 }, Nothing ]
    }

addFarBand ∷ Int → Int → Shape → Shape
addFarBand reach index shape = shape { bands = Array.snoc shape.bands deep }
  where
  deep = case index of
    0 → long
    2 → point
    _ → Nothing
  long = Just { left: 0, right: reach }
  point = Just { left: 0, right: 0 }

shapeOf ∷ Gen Shape
shapeOf = do
  span ← chooseInt 0 3
  least ← chooseInt (span + 2) (span + 5)
  kind ← chooseInt 0 3
  bands ← vectorOf 3 bandOf
  pure { span, least, fork: kind == 0, bands }

bandOf ∷ Gen (Maybe Interval)
bandOf = do
  kind ← chooseInt 0 3
  left ← chooseInt (-2) 2
  width ← chooseInt 0 (if kind == 3 then 10 else 3)
  let interval = { left, right: left + width }
  pure (if kind == 0 then Nothing else Just interval)

dividerOf ∷ Gen Bands
dividerOf = do
  lean ← chooseInt (-2) 0
  pure [ Just { left: lean, right: lean }, Just { left: 0, right: 0 }, Nothing ]
