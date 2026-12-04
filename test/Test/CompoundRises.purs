-- | A compound object's rise measured at the origin and in place, for
-- | the regression of owner ruling R3 of the P2-T04b continuation
-- | (`Test.Features.LayoutRiseInPlace`): generated analyses with
-- | coordinations nested in forks (`Test.CompoundCoordinatedGenerators`)
-- | paired with a point, the phrases in them whose object is a fork that
-- | holds coordinations, and where such an object rises differently
-- | measured with its line at the origin and at the point, at each
-- | precision, or roughly and exactly in place.
module Test.CompoundRises
  ( Case
  , Difference
  , genCase
  , differences
  , holdsCompound
  , phrasesInDiagram
  , riseOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram
  ( Branch(..)
  , Diagram(..)
  , Fork
  , Part(..)
  , PhraseBranch
  )
import Domain.Geometry (Point(..), Units, fromInt, minCorner, negateUnits)
import Domain.Grammar (Analysis)
import Features.Layout.Branch (measuresOf)
import Features.Layout.InPlace (forkHolds)
import Features.Layout.Precision (Precision(..), coordinationConjuncts)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style)
import Features.Layout.Within (topOf)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.CompoundCoordinatedGenerators (genNestedCompounds)
import Test.QuickCheck.Gen (Gen, chooseInt)

-- | How far from the origin a point is drawn, in units.
farthest ∷ Int
farthest = 20000

-- | An analysis and a point to measure in place at.
type Case = { analysis ∷ Analysis, point ∷ Point }

-- | A phrase's object rising differently in place than at the origin:
-- | which phrase, at which precision, and both rises.
type Difference =
  { phrase ∷ String, precision ∷ String, origin ∷ Units, inPlace ∷ Units }

genCase ∷ Gen Case
genCase = caseOf <$> genNestedCompounds <*> genCoordinate <*> genCoordinate
  where
  genCoordinate = chooseInt (negate farthest) farthest
  caseOf analysis x y =
    { analysis, point: Point { x: fromInt x, y: fromInt y } }

-- | How many phrases with a compound object holding coordinations the
-- | analysis has, and every difference between their rises.
differences
  ∷ Style → Case → Either String { count ∷ Int, found ∷ Array Difference }
differences style found = do
  valid ← lmap show (validated found.analysis)
  let
    drawn = NonEmptyArray.toArray (diagrams valid)
    phrases = Array.filter holdsCompound
      (Array.concatMap phrasesInDiagram drawn)
  perPhrase ← traverse (differencesOf style found.point) phrases
  pure { count: Array.length phrases, found: Array.concat perPhrase }

-- | Whether the phrase's object is a fork that holds coordinations.
holdsCompound ∷ PhraseBranch → Boolean
holdsCompound phrase = case phrase.object of
  Forked fork → forkHolds fork
  Plain _ → false

-- | The phrase's object's rises at the origin and at the point, at each
-- | precision, where they differ.
differencesOf
  ∷ Style → Point → PhraseBranch → Either String (Array Difference)
differencesOf style point phrase = do
  rough ← measured Rough origin
  let hinted = rough.fragment.junctions
  found ← Array.catMaybes <$> traverse differenceAt
    [ { name: "rough", precision: Rough }
    , { name: "exact", precision: Exact [] }
    , { name: "exact at the rough steps", precision: Exact hinted }
    ]
  exactThere ← measured (Exact hinted) point
  roughThere ← measured Rough point
  let
    precisions = differenceOf "rough against exact in place"
      (riseOf point roughThere)
      (riseOf point exactThere)
  pure (found <> Array.catMaybes [ precisions ])
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }
  measures = measuresOf (topOf style) Nothing
  measured precision at =
    lmap show (measures.slotAt precision phrase.role at phrase.object)
  differenceAt item = do
    atOrigin ← measured item.precision origin
    there ← measured item.precision point
    pure (differenceOf item.name (riseOf origin atOrigin) (riseOf point there))
  differenceOf name originRise inPlace
    | originRise == inPlace = Nothing
    | otherwise = Just (difference name originRise inPlace)
  difference name originRise inPlace =
    { phrase: phrase.preposition
    , precision: name
    , origin: originRise
    , inPlace
    }

-- | How far the object rises above its line, which starts at the point.
riseOf ∷ Point → SlotParts → Units
riseOf (Point point) parts =
  point.y <> negateUnits (yOf (minCorner parts.fragment.bounds))

yOf ∷ Point → Units
yOf (Point point) = point.y

-- | Every phrase the diagram draws, at any depth.
phrasesInDiagram ∷ Diagram → Array PhraseBranch
phrasesInDiagram (ClauseDiagram baseline) = Array.concatMap phrasesInPart
  (Array.cons baseline.first (map _.slot baseline.rest))

phrasesInPart ∷ Part → Array PhraseBranch
phrasesInPart part = case part of
  Plain slot → Array.concatMap phrasesIn slot.branches
  Forked fork → phrasesInFork fork

phrasesInFork ∷ Fork → Array PhraseBranch
phrasesInFork fork = Array.concatMap phrasesInPart parts
  <> Array.concatMap phrasesIn fork.shared
  where
  conjuncts = Array.cons fork.first
    (map _.conjunct (NonEmptyArray.toArray fork.rest))
  parts = Array.concatMap partsOf conjuncts
  partsOf conjunct = Array.cons (Plain conjunct.first)
    (map _.slot conjunct.rest)

phrasesIn ∷ Branch → Array PhraseBranch
phrasesIn branch = case branch of
  Slant slant → Array.concatMap phrasesIn slant.dependents
  Phrase phrase → Array.cons phrase (phrasesInPhrase phrase)
  Coordination coordination →
    Array.concatMap phrasesIn (coordinationConjuncts coordination)

phrasesInPhrase ∷ PhraseBranch → Array PhraseBranch
phrasesInPhrase phrase = phrasesInPart phrase.object
  <> Array.concatMap phrasesIn (phrase.dependents <> phrase.phraseDependents)
