-- | `Features.Layout.Branch.slotFragment` measures a slot with a compound
-- | appositive as a part on the baseline is measured: its noun, its fork
-- | and both parentheses (P2-T05b review, F1). The reviewer's probe,
-- | "Tree, oak and elm, grew.", once gave only the label "Tree".
module Test.Features.LayoutSlotFragment
  ( layoutSlotFragmentSpec
  ) where

import Prelude

import Domain.Diagram as LayoutRole

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, note)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Diagram(..), Part(..), Slot)
import Domain.Fragment (Fragment)
import Domain.Grammar (Analysis)
import Domain.Primitive (Primitive(..))
import Features.Layout.Branch (partFragment, slotFragment)
import Features.Notation (diagrams)
import Test.Analyses (analysisOf, clauseOf, phrase, validated, verb)
import Test.AppositiveAnalyses (bare, compoundOf, withCompound)
import Test.Compounds (conjunction)
import Test.Deferred (deferred)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutSlotFragmentSpec ∷ Spec Unit
layoutSlotFragmentSpec =
  describe "Features.Layout.Branch.slotFragment, a compound appositive" do
    it "draws \"Tree, oak and elm,\" with its fork and two curves"
      $ deferred \_ →
          (contentsOf <$> slotDrawn unit) `shouldEqual` pure
            { labels: [ "Tree", "and", "elm", "oak" ], curves: 2 }
    it "draws the slot as the part on the baseline draws it"
      $ deferred \_ →
          slotDrawn unit `shouldEqual` partDrawn unit

-- | The subject's slot measured by `slotFragment`.
slotDrawn ∷ Unit → Either String Fragment
slotDrawn _ = do
  style ← force referenceStyle
  slot ← subjectSlot unit
  lmap show (slotFragment style slot)

-- | The same slot measured as a part by `partFragment`.
partDrawn ∷ Unit → Either String Fragment
partDrawn _ = do
  style ← force referenceStyle
  slot ← subjectSlot unit
  lmap show (_.fragment <$> partFragment style LayoutRole.Primary (Plain slot))

-- | "Tree, oak and elm, grew.": the subject's slot of its diagram.
subjectSlot ∷ Unit → Either String Slot
subjectSlot _ = do
  valid ← lmap show (validated (treeGrew unit))
  firstSlot (NonEmptyArray.head (diagrams valid))
  where
  firstSlot (ClauseDiagram baseline) = case baseline.first of
    Plain slot → pure slot
    Forked _ → note "the subject is a fork" Nothing

treeGrew ∷ Unit → Analysis
treeGrew _ = analysisOf "Tree, oak and elm, grew." []
  ( clauseOf (withCompound oakAndElm (phrase "Tree" [])) (verb "grew" [])
      Nothing
      []
  )
  where
  oakAndElm = compoundOf (bare "oak")
    (NonEmptyArray.singleton (conjunction "and" (bare "elm")))
    []

-- | The fragment's label texts in order, and how many curves it draws.
contentsOf ∷ Fragment → { labels ∷ Array String, curves ∷ Int }
contentsOf fragment =
  { labels: Array.sort (Array.mapMaybe labelText fragment.primitives)
  , curves: Array.length (Array.filter isCurve fragment.primitives)
  }
  where
  labelText primitive = case primitive of
    LabelPrimitive label → Just label.text
    _ → Nothing
  isCurve primitive = case primitive of
    CurvePrimitive _ → true
    _ → false
