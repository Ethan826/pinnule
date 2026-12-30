-- | G4d ruling R35 on a fork past the subject divider (gate 3's F2): a
-- | phrase on a fork's conjunct line counts among the phrases after a
-- | subject's phrase
-- | (`Features.Layout.UnderLayers`). With "on y" on the verb and "at z"
-- | on the first conjunct of a compound object, a phrase on its second
-- | conjunct is the third, and the line keeps what it had; a plain
-- | modifier there is not, and the line crosses. Both lines would cross
-- | by 3:2 alone. The fixed metric at 1600.
module Test.Features.LayoutUnderLayerForks (layoutUnderLayerForksSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.Monoid (power)
import Domain.Diagram (Branch, Diagram, Fork, Part(..), Role(..), Sides(..))
import Domain.Geometry (toBigInt)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Style (Style)
import Features.Layout.UnderLine (Widths, crossesAt)
import JS.BigInt (BigInt)
import Test.Deferred (deferred)
import Test.Features.LayoutUnderBound (widthsIn)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.UnderFixtures
  ( fixedStyle
  , phrase
  , plannedStyled
  , slant
  , slotWith
  , subjectLine
  )

-- | Of a line: whether its crossing line passes 3:2 against the line
-- | kept before crossing, and which of the two is drawn: "crossing",
-- | "kept" or "neither".
type Layered = { passes ∷ Boolean, drawn ∷ String }

layoutUnderLayerForksSpec ∷ Spec Unit
layoutUnderLayerForksSpec =
  describe "G4d three layers for a subject's phrase, past a fork" do
    it "counts a third phrase on a fork's conjunct line, not a modifier"
      $ deferred \_ →
          map
            ( \style →
                { phrase: layeredIn style (forkedLine (phrase "by" "w"))
                , modifier: layeredIn style (forkedLine (slant "by"))
                }
            )
            (fixedStyle unit)
            `shouldEqual` Right
              { phrase: Right { passes: true, drawn: "kept" }
              , modifier: Right { passes: true, drawn: "crossing" }
              }

-- | Of the line, as `Layered` says, in the style given.
layeredIn ∷ Style → Diagram → Either String Layered
layeredIn style diagram = do
  widths ← widthsIn style diagram
  plan ← plannedStyled style lineMeasure (const []) diagram
  pure
    { passes: maybe false (crossesAt widths.kept) widths.crossing
    , drawn: drawnAs widths plan.width
    }

-- | Which line a plan of the width given draws: the crossing line, the
-- | line kept, or neither.
drawnAs ∷ Widths → BigInt → String
drawnAs widths width
  | map toBigInt widths.crossing == pure width = "crossing"
  | toBigInt widths.kept == width = "kept"
  | otherwise = "neither"

-- | "s" with "in" on sixteen x's, before "v" with "on y" and a compound
-- | object, "o" with "at z" and "p" with the branch given.
forkedLine ∷ Branch → Diagram
forkedLine branch = subjectLine
  (Plain (slotWith "s" [ phrase "in" (power "x" 16) ]))
  [ Plain (slotWith "v" [ phrase "on" (power "y" 4) ])
  , Forked (objects branch)
  ]

-- | "o" with "at z" and "p" with the branch given.
objects ∷ Branch → Fork
objects branch =
  { role: Primary
  , joinerRole: Connector
  , sides: Opening
  , first: { first: slotWith "o" [ phrase "at" "z" ], rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: slotWith "p" [ branch ], rest: [] } }
  , correlative: Nothing
  , shared: []
  }
