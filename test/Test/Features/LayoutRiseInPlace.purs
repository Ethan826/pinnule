-- | Whether a compound object's rise is the same measured at the origin
-- | and measured in place (owner ruling R3 of the P2-T04b continuation),
-- | and the rise re-check that its failure keeps.
-- |
-- | A phrase's compound object that holds coordinated modifiers is
-- | measured in place at each step its junction tries
-- | (`Features.Layout.ObjectMeasure`), and its rise above the phrase's
-- | horizontal decides the junction's least step. The property tried, on
-- | 2026-12-03: for every phrase with such an object in the generated
-- | analyses (`Test.CompoundCoordinatedGenerators`, coordinations nested
-- | in forks inside coordinations), measured as a phrase measures its
-- | object (`Features.Layout.Branch`, `measuresOf`), roughly, exactly and
-- | exactly at the rough steps, the object rises as far with its line at
-- | the origin as at a generated point, and as far roughly as exactly,
-- | at band heights 390 to 413 (`Test.CompoundRises`). It failed on its
-- | first sample: an object rose 22804 units at the point and 22800 at
-- | the origin, and 22800 roughly and 22804 exactly in place. So the rise
-- | re-check stays (`Features.Layout.PhraseSearch`, `checkedInPlace`),
-- | and that case, made again from its seed, is its regression test at
-- | band height 405: the rise must still differ there, and each phrase
-- | with a compound object, hung through layout with its object's line at
-- | the case's point or a unit of 4 above it, must hang its junction at
-- | or below the least step that its object's rise as drawn allows:
-- | measured exactly in place at the junction, the phrases in it at the
-- | steps the drawing records. With the re-check bypassed, the phrase
-- | hangs at step 5744 where its object needs 5745 or 5746.
module Test.Features.LayoutRiseInPlace
  ( layoutRiseInPlaceSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram (PhraseBranch)
import Domain.Geometry (Offset(..), Point, Units, displace, fromInt, times)
import Features.Layout.Branch (measuresOf)
import Features.Layout.Leg (Support(..))
import Features.Layout.Phrase (hungPhrase)
import Features.Layout.PhraseLine (stepsFrom)
import Features.Layout.PhraseObject (stepsBelowLine)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)
import Domain.Slope (modifierDimensions)
import Features.Layout.Within (topOf)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.CompoundRises
  ( Case
  , differences
  , genCase
  , holdsCompound
  , phrasesInDiagram
  , riseOf
  )
import Test.Deferred (deferred)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.QuickCheck (mkSeed)
import Test.QuickCheck.Gen (evalGen)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual, shouldNotEqual)

-- | The seed QuickCheck reported for the case that broke the property on
-- | 2026-12-03, from which `genCase` makes that case again, at the size
-- | QuickCheck generates at.
counterSeed ∷ Int
counterSeed = 903685793

generationSize ∷ Int
generationSize = 10

-- | How many attachments, a unit of 4 apart, the phrase is hung from.
attachments ∷ Int
attachments = 4

-- | A band height, of 390 to 413, at which the case's object rises
-- | differently in place than at the origin (found 2026-12-03, as at
-- | 407); checking one keeps the test to seconds.
brokenHeights ∷ Array Int
brokenHeights = [ 405 ]

-- | A phrase hung with its junction above the least step its object's
-- | rise where drawn allows: the band height, the phrase, the step, and
-- | that least step.
type Shallow =
  { height ∷ Int, phrase ∷ String, steps ∷ Units, least ∷ Units }

layoutRiseInPlaceSpec ∷ Spec Unit
layoutRiseInPlaceSpec =
  describe "Features.Layout, a compound object's rise in place" do
    it "rises further in place than at the origin in a generated case"
      $ deferred \_ → either fail (_ `shouldNotEqual` [])
          (heightsDiffering (counterCase unit))
    it "hangs its junction deep enough for its rise where it is drawn"
      $ deferred \_ → either fail (_ `shouldEqual` [])
          (shallowJunctions (counterCase unit))

-- | The case that broke the property.
counterCase ∷ Unit → Case
counterCase _ =
  evalGen genCase { newSeed: mkSeed counterSeed, size: generationSize }

-- | Of the band heights checked, those at which a compound object of the
-- | case still rises differently at the case's point than at the origin.
heightsDiffering ∷ Case → Either String (Array Int)
heightsDiffering found = Array.catMaybes <$> traverse differingAt
  brokenHeights
  where
  differingAt height = do
    style ← styleAt height
    checked ← differences style found
    pure (if Array.null checked.found then Nothing else Just height)

-- | At each band height where the rise differs, every phrase with a
-- | compound object hung through layout so that its object's line lies
-- | at or near the case's point, wherever its junction is above the least
-- | step that the object's rise, measured where it is drawn, allows.
shallowJunctions ∷ Case → Either String (Array Shallow)
shallowJunctions found = do
  heights ← heightsDiffering found
  Array.concat <$> traverse shallowAt heights
  where
  shallowAt height = do
    style ← styleAt height
    valid ← lmap show (validated found.analysis)
    let
      drawn = NonEmptyArray.toArray (diagrams valid)
      phrases = Array.filter holdsCompound
        (Array.concatMap phrasesInDiagram drawn)
    Array.concat <$> traverse (shallowPhrase style height found.point) phrases

-- | The phrase hung so that its object's line starts at the point, and
-- | from the attachments a unit of 4 above that, where its junction is
-- | too shallow.
shallowPhrase
  ∷ Style → Int → Point → PhraseBranch → Either String (Array Shallow)
shallowPhrase style height point phrase = do
  first ← junctionFrom point
  let start = displace point (stepsUp first)
  Array.catMaybes <$> traverse shallowFrom
    (map (raisedBy start) (Array.range 0 (attachments - 1)))
  where
  measures = measuresOf (topOf style) Nothing
  hangingAt attachment =
    { attachment, role: phrase.role, support: UnderWords }
  junctionFrom attachment = do
    hung ← lmap show (hungPhrase measures style (hangingAt attachment) phrase)
    note "no junction" (Array.head hung.junctions)
  raisedBy start count = displace start
    ( Offset
        { x: fromInt 0
        , y: times (negate modifierDimensions.fall) (fromInt count)
        }
    )
  shallowFrom attachment = do
    hung ← lmap show (hungPhrase measures style (hangingAt attachment) phrase)
    split ← note "no junction" (Array.uncons hung.junctions)
    rise ← riseWhereDrawn style phrase (stepsFrom attachment split.head)
      split.tail
    pure (shallowAt split.head (stepsBelowLine style rise))
  shallowAt steps least
    | steps >= least = Nothing
    | otherwise = Just (shallow steps least)
  shallow steps least = { height, phrase: phrase.preposition, steps, least }

-- | The object's rise as drawn: measured exactly in place, its line
-- | starting at the point, the phrases in it at the steps the drawing
-- | records for them.
riseWhereDrawn
  ∷ Style → PhraseBranch → Point → Array Units → Either String Units
riseWhereDrawn style phrase point inner = riseOf point <$> lmap show measured
  where
  measures = measuresOf (topOf style) Nothing
  measured = measures.slotAt (Exact inner) phrase.role point phrase.object

-- | `count` steps of (3, 4) back up the slant.
stepsUp ∷ Units → Offset
stepsUp count = Offset
  { x: times (negate modifierDimensions.run) count
  , y: times (negate modifierDimensions.fall) count
  }

styleAt ∷ Int → Either String Style
styleAt height = checkedStyle (fixtureSettings { bandHeight = fromInt height })
