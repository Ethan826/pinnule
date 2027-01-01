-- | G4e: 7/4 holds at an object's divider and at a complement's as at a
-- | subject's (owner's ruling 3: at every divider). A verb's phrase, "in"
-- | with an object of x's, may pass under "on y" on the object or the
-- | complement after the divider, in the fixed metric at 1600. Each
-- | divider has a line whose widths lie between 3/2 and 7/4, which stays
-- | level, and one past 7/4, which crosses; each states its widths, so
-- | that 3/2 would cross the first.
-- |
-- | - Object: 3 x's keep 10919 against 6467 crossing, 1.69; 4 keep 12839
-- |   against 6467, 1.99.
-- | - Complement: 4 x's keep 12839 against 8195, 1.57; 5 keep 14759
-- |   against 8195, 1.80.
module Test.Features.LayoutUnderDividers
  ( layoutUnderDividersSpec
  ) where

import Prelude

import Data.Either (Either, either)
import Data.Maybe (Maybe(..), maybe)
import Data.Monoid (power)
import Domain.Diagram
  ( Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  )
import Domain.Geometry (Units, times, toBigInt)
import Effect.Aff (Aff)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Style (Style)
import Test.Deferred (deferred)
import Test.Features.LayoutUnderBound (widthsIn)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)
import Test.UnderFixtures (fixedStyle, phrase, plannedStyled, slotWith)

-- | Of a line: whether its widths lie past 3/2 and past 7/4, the line
-- | kept against the crossing line, and whether the line drawn crosses.
type Choice =
  { pastHalf ∷ Boolean, pastSevenFourths ∷ Boolean, crossed ∷ Boolean }

layoutUnderDividersSpec ∷ Spec Unit
layoutUnderDividersSpec = describe "G4e crossing at seven fourths, dividers" do
  it "keeps a line level at an object's divider short of 7/4, past 3/2"
    $ withFixed \style → choiceIn style (lineWith DirectObject 3)
        `shouldEqual` pure level
  it "crosses an object's divider past 7/4" $ withFixed \style →
    choiceIn style (lineWith DirectObject 4) `shouldEqual` pure crossing
  it "keeps a line level at a complement's divider short of 7/4, past 3/2"
    $ withFixed \style → choiceIn style (lineWith Complement 4)
        `shouldEqual` pure level
  it "crosses a complement's divider past 7/4" $ withFixed \style →
    choiceIn style (lineWith Complement 5) `shouldEqual` pure crossing
  where
  level = { pastHalf: true, pastSevenFourths: false, crossed: false }
  crossing = { pastHalf: true, pastSevenFourths: true, crossed: true }

-- | Of the line, as `Choice` says.
choiceIn ∷ Style → Diagram → Either String Choice
choiceIn style diagram = do
  widths ← widthsIn style diagram
  plan ← plannedStyled style lineMeasure (const []) diagram
  pure
    { pastHalf: past 3 2 widths.kept widths.crossing
    , pastSevenFourths: past 7 4 widths.kept widths.crossing
    , crossed: map toBigInt widths.crossing == Just plan.width
        && toBigInt widths.kept /= plan.width
    }

-- | Whether the line kept is more than the ratio given as long as the
-- | crossing line.
past ∷ Int → Int → Units → Maybe Units → Boolean
past over under kept = maybe false longer
  where
  longer crossing = times under kept > times over crossing

-- | "s", then "v" with "in" and the given number of x's, then the divider
-- | given and "o" with "on y".
lineWith ∷ (Role → Divider) → Int → Diagram
lineWith divider count = ClauseDiagram
  { role: Primary
  , first: Plain (slotWith "s" [])
  , rest:
      [ { divider: SubjectPredicate Primary
        , slot: Plain (slotWith "v" [ phrase "in" (power "x" count) ])
        }
      , { divider: divider Primary
        , slot: Plain (slotWith "o" [ phrase "on" "y" ])
        }
      ]
  }

-- | The check run with the fixed metric's style when the test runs.
withFixed ∷ (Style → Aff Unit) → Aff Unit
withFixed check = deferred \_ → either fail check (fixedStyle unit)
