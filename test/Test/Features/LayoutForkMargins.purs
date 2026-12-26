-- | Two margins a fork keeps whatever the style (review round 1, F2 and
-- | F11):
-- |
-- | - both outer lines have an arm (ruling 4), even in a style whose
-- |   words and strokes are so small that its two conjuncts stack one
-- |   lattice step apart: the apex, halfway between them rounded down
-- |   onto the lattice, would then stand on the first line, which has no
-- |   arm to draw;
-- | - a compound object of a phrase lies an em / 16 below half the
-- |   heaviest stroke the style has below the line the phrase hangs from
-- |   (owner ruling R2 (a)), in a style whose secondary stroke, which
-- |   draws a phrase's horizontal, is four times as wide as its primary.
module Test.Features.LayoutForkMargins (layoutForkMarginsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Foldable (all)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Conjunct
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Geometry (fromInt, halfRoundedUp, toBigInt)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics, lengthUnits, noLength)
import Effect.Aff (Aff)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , mkStyle
  , settingsAt
  , sixteenthOfEm
  )
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.ForkReading (closingArms, labelNamed, xOf, yOf)
import Test.LayoutFixtures (laidOut)
import JS.BigInt as BigInt
import Test.Metrics (noDescenders, referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutForkMarginsSpec ∷ Spec Unit
layoutForkMarginsSpec = describe "Features.Layout, a fork's margins" do
  it "gives both outer lines an arm when the conjuncts stack closest"
    (deferred armOnEachLine)
  it "keeps a phrase's compound object clear of the heaviest stroke"
    (deferred clearOfHeaviest)
  where
  armOnEachLine _ =
    withDrawn tinyMetrics (tinySettings unit) twoSubjects \drawing →
      { arms: Array.length (closingArms drawing)
      , gentle: all drawnArm (closingArms drawing)
      }
        `shouldEqual` { arms: 2, gentle: true }
  clearOfHeaviest _ =
    withDrawn referenceMetrics settings townsOfEgypt \drawing →
      { margin: marginBelowTowns drawing
      , faults: clearanceFaults referenceMetrics settings.textGap drawing
      }
        `shouldEqual` { margin: Just true, faults: [] }
    where
    settings = wideSecondary unit
  drawnArm arm = BigInt.fromInt 21 * (xOf arm.to - xOf arm.from)
    == BigInt.fromInt 20 * max fall (negate fall)
    where
    fall = yOf arm.to - yOf arm.from

-- | The diagram drawn with the metrics and settings, or the test failed.
withDrawn
  ∷ TextMetrics → Settings → Diagram → (Drawing → Aff Unit) → Aff Unit
withDrawn metrics settings diagram use =
  either fail use (styled >>= drawnWith)
  where
  styled = lmap show (mkStyle metrics settings ∷ Either Refusal Style)
  drawnWith style = laidOut style diagram

type Refusal = Variant (StyleErrors ())

-- | Words of no advance, ascent or descent.
tinyMetrics ∷ TextMetrics
tinyMetrics =
  { advance: const (Right noLength)
  , ascent: noLength
  , tallLetter: referenceMetrics.tallLetter
  , descent: noLength
  , descenders: noDescenders
  }

-- | The settings at a font size of 16 with strokes one unit wide and
-- | gaps of one unit: an em / 16 is one unit. Built when a test runs.
tinySettings ∷ Unit → Settings
tinySettings _ = (settingsAt (fromInt 16))
  { textGap = fromInt 1
  , hangGap = fromInt 1
  , lines
      { primary { width = fromInt 1 }
      , secondary { width = fromInt 1 }
      , connector { width = fromInt 1 }
      }
  }

-- | The reference settings with a secondary stroke of 600, and gaps wide
-- | enough to keep words off it. Built when a test runs.
wideSecondary ∷ Unit → Settings
wideSecondary _ = (settingsAt (fromInt 1600))
  { textGap = fromInt 400
  , lines { secondary { width = fromInt secondaryWidth } }
  }

secondaryWidth ∷ Int
secondaryWidth = 600

-- | "a & b | v": a closing subject fork of two one-word conjuncts.
twoSubjects ∷ Diagram
twoSubjects = clauseWith
  ( Forked
      { role: Primary
      , joinerRole: Connector
      , sides: Closing
      , first: line (word "a" [])
      , rest: NonEmptyArray.singleton
          { joiner: "&", conjunct: line (word "b" []) }
      , correlative: Nothing
      , shared: []
      }
  )
  (Plain (word "v" []))

-- | "Men | live in towns of Egypt and India": the phrase "of" hangs from
-- | the horizontal of "towns", drawn in the secondary role.
townsOfEgypt ∷ Diagram
townsOfEgypt = clauseWith (Plain (word "Men" []))
  (Plain (word "live" [ phraseOn "in" (Plain (word "towns" [ ofEgypt ])) ]))
  where
  ofEgypt = phraseOn "of"
    ( Forked
        { role: Secondary
        , joinerRole: Connector
        , sides: Opening
        , first: line (word "Egypt" [])
        , rest: NonEmptyArray.singleton
            { joiner: "and", conjunct: line (word "India" []) }
        , correlative: Nothing
        , shared: []
        }
    )

-- | Whether the top of "Egypt"'s box lies at least half the secondary
-- | stroke and an em / 16 below the center of the line "towns" stands on.
marginBelowTowns ∷ Drawing → Maybe Boolean
marginBelowTowns drawing = do
  towns ← labelNamed "towns" drawing
  egypt ← labelNamed "Egypt" drawing
  let
    townsLine = yOf towns.start + units settings.textGap
    egyptTop = yOf egypt.start - units (lengthUnits referenceMetrics.ascent)
  pure (egyptTop - townsLine >= margin)
  where
  settings = wideSecondary unit
  margin = units (halfRoundedUp (fromInt secondaryWidth))
    + units (sixteenthOfEm settings)
  units = toBigInt

clauseWith ∷ Part → Part → Diagram
clauseWith subject predicate = ClauseDiagram
  { role: Primary
  , first: subject
  , rest: [ { divider: SubjectPredicate Primary, slot: predicate } ]
  }

phraseOn ∷ String → Part → Branch
phraseOn preposition object = Phrase
  { role: Secondary
  , preposition
  , dependents: []
  , object
  , phraseDependents: []
  }

line ∷ Slot → Conjunct
line first = { first, rest: [] }

word ∷ String → Array Branch → Slot
word text branches =
  { words: NonEmptyArray.singleton text
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }
