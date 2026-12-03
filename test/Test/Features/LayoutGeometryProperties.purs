-- | The generated properties of the slant's displacement and of slanted
-- | text boxes, with their sample sizes (P2-T04e ruling 4).
module Test.Features.LayoutGeometryProperties
  ( slantProperties
  , textBoxProperties
  ) where

import Prelude

import Data.Array as Array
import Data.Number (cos, pi, sin)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point(..)
  , Units
  , fromInt
  , maxCorner
  , minCorner
  , toBigInt
  )
import Features.Layout.Slant (slantDisplacement)
import Features.Layout.TextBox (TextSize, slantedTextBox)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Generators (at)
import Test.QuickCheck (Result, (<?>))
import Test.QuickCheck.Gen (Gen, chooseInt)
import Test.Sampled (SampledGroup, defaultSizes, property)

slantProperties ∷ SampledGroup
slantProperties =
  { path: [ "Features.Layout geometry", "slantDisplacement" ]
  , checks:
      [ property defaultSizes
          "is always (3k, 4k) with 5k the least multiple of 5 covering the span"
          (coversSpan <$> chooseInt 0 1000000)
      ]
  }

textBoxProperties ∷ SampledGroup
textBoxProperties =
  { path: [ "Features.Layout geometry", "text boxes" ]
  , checks:
      [ property defaultSizes
          "a slanted box holds the exact corners, for any advance and start"
          (holdsCorners <$> genLabel)
      , property defaultSizes
          "a slanted box holds the corners rotated by the printed angle"
          (holdsPrintedCorners <$> genLabel)
      ]
  }

-- | The displacement is (3k, 4k) with 5(k − 1) < span ≤ 5k.
coversSpan ∷ Int → Result
coversSpan span = (onSlope && covering && leastCovering)
  <?> show { span, displacement }
  where
  displacement = slantDisplacement (fromInt span)
  Offset components = displacement
  dx = toBigInt components.x
  dy = toBigInt components.y
  onSlope = dx * four == dy * three
  covering = five * dx >= three * required
  leastCovering = five * dx < three * (required + five)
  required = BigInt.fromInt span
  three = BigInt.fromInt 3
  four = BigInt.fromInt 4
  five = BigInt.fromInt 5

type GeneratedLabel = { extent ∷ TextSize, start ∷ Point }

genLabel ∷ Gen GeneratedLabel
genLabel = labelOf <$> chooseInt 0 1000000 <*> chooseInt 0 10000000
  <*> chooseInt 0 10000000
  <*> chooseInt (-1000000) 1000000
  <*> chooseInt (-1000000) 1000000
  where
  labelOf advance ascent descent x y =
    { extent:
        { advance: fromInt advance
        , ascent: fromInt ascent
        , descent: fromInt descent
        }
    , start: at x y
    }

holdsCorners ∷ GeneratedLabel → Result
holdsCorners label = Array.all (inFifths box) corners
  <?> show { label: show label.start, box, corners: map show corners }
  where
  box = slantedTextBox label.extent label.start
  corners = exactCorners label

-- | The box holds every corner as the SVG writer draws it, rotated about
-- | the start by the printed angle.
holdsPrintedCorners ∷ GeneratedLabel → Result
holdsPrintedCorners label = Array.all inside corners
  <?> show { label: show label.start, box, corners }
  where
  box = slantedTextBox label.extent label.start
  Point least = minCorner box
  Point greatest = maxCorner box
  corners = printedCorners label
  inside corner = asNumber least.x <= corner.x
    && corner.x <= asNumber greatest.x
    && asNumber least.y <= corner.y
    && corner.y <= asNumber greatest.y

-- | Start + p (cos θ, sin θ) + q (-sin θ, cos θ) for θ the printed angle,
-- | p in {0, advance} and q in {-ascent, descent}.
printedCorners ∷ GeneratedLabel → Array { x ∷ Number, y ∷ Number }
printedCorners { extent: size, start: Point start } = do
  along ← [ 0.0, asNumber size.advance ]
  across ← [ negate (asNumber size.ascent), asNumber size.descent ]
  pure
    { x: asNumber start.x + along * cosine - across * sine
    , y: asNumber start.y + along * sine + across * cosine
    }
  where
  radians = printedDegrees * pi / halfTurnDegrees
  cosine = cos radians
  sine = sin radians

-- | The angle `Format.Svg` prints for (3, 4), and degrees in half a turn.
printedDegrees ∷ Number
printedDegrees = 53.13

halfTurnDegrees ∷ Number
halfTurnDegrees = 180.0

asNumber ∷ Units → Number
asNumber = BigInt.toNumber <<< toBigInt

-- | The corners of a label along (3, 4), in fifths of a unit:
-- | 5 × start + p (3, 4) + q (-4, 3).
exactCorners ∷ GeneratedLabel → Array { x ∷ BigInt, y ∷ BigInt }
exactCorners { extent: size, start: Point start } = do
  along ← [ zero, toBigInt size.advance ]
  across ← [ negate (toBigInt size.ascent), toBigInt size.descent ]
  pure
    { x: five * toBigInt start.x + three * along - four * across
    , y: five * toBigInt start.y + four * along + three * across
    }
  where
  three = BigInt.fromInt 3
  four = BigInt.fromInt 4
  five = BigInt.fromInt 5

inFifths ∷ Box → { x ∷ BigInt, y ∷ BigInt } → Boolean
inFifths box corner = least.x <= corner.x && corner.x <= greatest.x
  && least.y <= corner.y
  && corner.y <= greatest.y
  where
  least = fifths (minCorner box)
  greatest = fifths (maxCorner box)
  fifths (Point point) =
    { x: BigInt.fromInt 5 * toBigInt point.x
    , y: BigInt.fromInt 5 * toBigInt point.y
    }
