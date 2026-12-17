-- | Read the three divider shapes from a drawing. G2b measures each
-- | upright end from its baseline edge and rounds the tick to its lattice.
module Test.Features.LayoutDividerMarks (dividers, heights) where

import Prelude

import Data.Array as Array
import Domain.Diagram (Diagram(..), Divider(..), Part(..), Role)
import Domain.Primitive (Drawing)
import Effect.Aff (Aff)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.ForkReading (xOf, yOf)
import Test.LayoutDiagrams (segmentsOf, slotOf)
import Test.Spec.Assertions (shouldEqual)

dividers ∷ Role → Diagram
dividers role = ClauseDiagram
  { role
  , first: word "They"
  , rest:
      [ { divider: SubjectPredicate role, slot: word "call" }
      , { divider: DirectObject role, slot: word "Mars" }
      , { divider: Complement role, slot: word "red" }
      ]
  }
  where
  word name = Plain (slotOf name [])

heights ∷ Int → Int → Int → Int → Drawing → Aff Unit
heights edge subject object tick drawing = do
  map ends vertical `shouldEqual`
    [ { top: whole (subject + edge), bottom: whole (subject + edge) }
    , { top: whole (object + edge), bottom: zero }
    ]
  map offset ticks `shouldEqual`
    [ { x: whole (tick * 48 / 55), y: whole tick } ]
  where
  strokes = segmentsOf drawing
  vertical = Array.filter (\one → xOf one.from == xOf one.to) strokes
  ticks = Array.filter
    (\one → xOf one.to < xOf one.from && yOf one.to < yOf one.from)
    strokes
  ends line =
    { top: negate (min (yOf line.from) (yOf line.to))
    , bottom: max (yOf line.from) (yOf line.to)
    }
  offset one = { x: xOf one.from - xOf one.to, y: yOf one.from - yOf one.to }

whole ∷ Int → BigInt
whole = BigInt.fromInt
