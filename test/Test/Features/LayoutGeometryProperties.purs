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
          "uses the first whole step of (33, 56) covering the span"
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

-- | The displacement is (33k, 56k) with 65(k − 1) < span ≤ 65k.
coversSpan ∷ Int → Result
coversSpan span = (onSlope && covering && leastCovering)
  <?> show { span, displacement }
  where
  displacement = slantDisplacement (fromInt span)
  Offset components = displacement
  dx = toBigInt components.x
  dy = toBigInt components.y
  onSlope = dx * fall == dy * runPart
  covering = hypotenuse * dx >= runPart * required
  leastCovering = hypotenuse * dx < runPart * (required + hypotenuse)
  required = BigInt.fromInt span
  runPart = BigInt.fromInt 33
  fall = BigInt.fromInt 56
  hypotenuse = BigInt.fromInt 65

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
holdsCorners label = Array.all (inSixtyFifths box) corners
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

-- | The angle `Format.Svg` prints for (33, 56), and degrees in half a turn.
printedDegrees ∷ Number
printedDegrees = 59.49

halfTurnDegrees ∷ Number
halfTurnDegrees = 180.0

asNumber ∷ Units → Number
asNumber = BigInt.toNumber <<< toBigInt

-- | The corners of a label along (33, 56), in 65ths of a unit:
-- | 65 × start + p (33, 56) + q (-56, 33).
exactCorners ∷ GeneratedLabel → Array { x ∷ BigInt, y ∷ BigInt }
exactCorners { extent: size, start: Point start } = do
  along ← [ zero, toBigInt size.advance ]
  across ← [ negate (toBigInt size.ascent), toBigInt size.descent ]
  pure
    { x: hypotenuse * toBigInt start.x + runPart * along - fall * across
    , y: hypotenuse * toBigInt start.y + fall * along + runPart * across
    }
  where
  runPart = BigInt.fromInt 33
  fall = BigInt.fromInt 56
  hypotenuse = BigInt.fromInt 65

inSixtyFifths ∷ Box → { x ∷ BigInt, y ∷ BigInt } → Boolean
inSixtyFifths box corner = least.x <= corner.x && corner.x <= greatest.x
  && least.y <= corner.y
  && corner.y <= greatest.y
  where
  least = sixtyFifths (minCorner box)
  greatest = sixtyFifths (maxCorner box)
  sixtyFifths (Point point) =
    { x: BigInt.fromInt 65 * toBigInt point.x
    , y: BigInt.fromInt 65 * toBigInt point.y
    }
