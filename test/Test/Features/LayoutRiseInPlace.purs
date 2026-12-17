-- | A compound object's rise is checked where the object is finally
-- | measured (P2-T04b continuation, owner ruling R3). The original
-- | generated fixture exposed a four-unit change in rise on 2026-12-03.
-- | With G2b's marks that fixture no longer rises further in place.
-- |
-- | Keep its generated compound objects, number of placements, and
-- | band height. To exercise a deeper rise independently of the shapes,
-- | the test's measurement capability reports an extra two steps of
-- | rise for exact measurements. Check the resulting junction against
-- | the exact rise at the point drawn. A probe without the rise recheck
-- | must leave a shallow junction.
module Test.Features.LayoutRiseInPlace
  ( layoutRiseInPlaceSpec
  ) where

import Prelude

import Domain.Diagram as LayoutRole

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram (PhraseBranch)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , boxOf
  , displace
  , fromInt
  , maxCorner
  , minCorner
  , times
  )
import Features.Layout.Branch (measuresOf)
import Features.Layout.Leg (Support(..))
import Features.Layout.Phrase (Measures, hungPhrase)
import Features.Layout.PhraseLine (stepsFrom)
import Features.Layout.PhraseObject (stepsBelowLine)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style)
import Domain.Slope (modifierDimensions)
import Features.Layout.Within (topOf)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.CompoundRises
  ( Case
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
import Test.Spec.Assertions (fail, shouldEqual)

-- | The seed QuickCheck reported for the case that broke the property on
-- | 2026-12-03, from which `genCase` makes that case again, at the size
-- | QuickCheck generates at.
counterSeed ∷ Int
counterSeed = 903685793

generationSize ∷ Int
generationSize = 10

-- | How many attachments, one modifier step apart, the phrase hangs from.
attachments ∷ Int
attachments = 4

-- | The historical witness used this band height.
bandHeight ∷ Int
bandHeight = 405

-- | Two extra lattice steps ensure the observed exact rise can change
-- | the junction even when the first estimate left up to a step to spare.
addedSteps ∷ Int
addedSteps = 2

-- | A phrase hung with its junction above the least step its object's
-- | rise where drawn allows: the band height, the phrase, the step, and
-- | that least step.
type Shallow =
  { height ∷ Int, phrase ∷ String, steps ∷ Units, least ∷ Units }

layoutRiseInPlaceSpec ∷ Spec Unit
layoutRiseInPlaceSpec =
  describe "Features.Layout, a compound object's rise in place" do
    it "measures a greater exact rise for the generated compound objects"
      $ deferred \_ → either fail (_ `shouldEqual` true)
          (risesDiffer (counterCase unit))
    it "hangs its junction deep enough for its rise where it is drawn"
      $ deferred \_ → either fail (_ `shouldEqual` [])
          (shallowJunctions (counterCase unit))

-- | The case that broke the property.
counterCase ∷ Unit → Case
counterCase _ =
  evalGen genCase { newSeed: mkSeed counterSeed, size: generationSize }

-- | Confirm the witness makes the selected compound objects rise more at
-- | their final measurement. At least one compound must be exercised.
risesDiffer ∷ Case → Either String Boolean
risesDiffer found = do
  style ← styleAt bandHeight
  phrases ← compoundPhrases found
  changes ← traverse (largerAt style found.point) phrases
  pure (not (Array.null changes) && Array.all identity changes)

largerAt ∷ Style → Point → PhraseBranch → Either String Boolean
largerAt style point phrase = do
  rough ← lmap show (measure Rough phrase.role point phrase.object)
  exact ← lmap show (measure (Exact []) phrase.role point phrase.object)
  pure (riseOf point exact > riseOf point rough)
  where
  measure = (probeMeasures style).slotAt

compoundPhrases ∷ Case → Either String (Array PhraseBranch)
compoundPhrases found = do
  valid ← lmap show (validated found.analysis)
  let drawn = NonEmptyArray.toArray (diagrams valid)
  pure (Array.filter holdsCompound (Array.concatMap phrasesInDiagram drawn))

-- | Find every junction that fails the margin with the object's exact
-- | rise at the point drawn.
shallowJunctions ∷ Case → Either String (Array Shallow)
shallowJunctions found = do
  style ← styleAt bandHeight
  phrases ← compoundPhrases found
  Array.concat <$> traverse (shallowPhrase style bandHeight found.point) phrases

-- | The phrase hung so that its object's line starts at the point, and
-- | from attachments a modifier step apart above it, where its junction is
-- | too shallow.
shallowPhrase
  ∷ Style → Int → Point → PhraseBranch → Either String (Array Shallow)
shallowPhrase style height point phrase = do
  first ← junctionFrom point
  let start = displace point (stepsUp first)
  Array.catMaybes <$> traverse shallowFrom
    (map (raisedBy start) (Array.range 0 (attachments - 1)))
  where
  measures = probeMeasures style
  hangingAt attachment =
    { attachment, role: phrase.role, support: UnderWords LayoutRole.Primary }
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
  measures = probeMeasures style
  measured = measures.slotAt (Exact inner) phrase.role point phrase.object

-- | `count` steps of (33, 56) back up the slant.
stepsUp ∷ Units → Offset
stepsUp count = Offset
  { x: times (negate modifierDimensions.run) count
  , y: times (negate modifierDimensions.fall) count
  }

-- | Deliberately vary the reported ink bounds between the rough and
-- | exact object measurements. The layout and all other measurements
-- | follow the generated analysis.
probeMeasures ∷ Style → Measures
probeMeasures style = real { slotAt = withRise }
  where
  real = measuresOf (topOf style) Nothing
  withRise precision role point part = changed precision <$>
    real.slotAt precision role point part
  changed Rough parts = parts
  changed (Exact _) parts = higher parts

higher ∷ SlotParts → SlotParts
higher parts = parts { fragment { bounds = boxOf raised (maxCorner bounds) } }
  where
  bounds = parts.fragment.bounds
  raised = displace (minCorner bounds) (Offset { x: mempty, y: rise })
  rise = fromInt (negate (addedSteps * modifierDimensions.fall))

styleAt ∷ Int → Either String Style
styleAt height = checkedStyle (fixtureSettings { bandHeight = fromInt height })
