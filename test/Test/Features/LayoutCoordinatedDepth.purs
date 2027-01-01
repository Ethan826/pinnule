-- | How deep a coordinated phrase hangs its object (owner ruling R1,
-- | review round 1, F1): at the least step of its junction at which its
-- | line, words and dependents clear what is placed to its right by
-- | their actual extents, so that its conjunct stands at its gap's least
-- | width from the next. Tested through the coordination's own layout
-- | (`Features.Layout.Coordination`) with each conjunct made ready as
-- | layout makes it (`Features.Layout.Branch.conjunctPrepared`), and the
-- | variants hung afresh (`conjunctHang`), in both metrics:
-- |
-- | - "She spoke beneath Oz and softly": nothing to the right
-- |   crosses "Oz"'s object, so the phrase hangs at its own step, exactly
-- |   as when no lowering is ever asked;
-- | - the corridor and "I sat for apples and beside me." with the fixed
-- |   metric, and "I sat into pineapples and alongside me." and "I sat
-- |   upon pineapples and underneath us." in EB Garamond, where G4e's
-- |   trade (`Features.Layout.CoordinationTrade`) leaves the other two
-- |   at their own step (`Test.CoordinatedScanAnalyses`): the first
-- |   phrase is lowered, and
-- |   its conjunct drawn with its junction forced to the step chosen is
-- |   the same drawing, while one step higher the stated margin fails:
-- |   its extent no longer ends an em / 16 before the next conjunct's in
-- |   every band at the gap's least width, so Kennedy's fit moves it left
-- |   and the dashed line grows. C14's and C15's first phrases, which
-- |   these cases stood for before G4b, now clear at their own step: the
-- |   last phrase hangs from the line, above their objects.
module Test.Features.LayoutCoordinatedDepth
  ( layoutCoordinatedDepthSpec
  ) where

import Prelude

import Domain.Diagram as LayoutRole

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Foldable (for_, sum)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Branch(..)
  , CoordinationBranch
  , Diagram(..)
  , Part(..)
  )
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Pattern(..), strokePattern)
import Effect.Aff (Aff)
import Features.Layout.Branch (conjunctHang, conjunctPrepared)
import Features.Layout.Coordination (DepthRule(..), hungCoordination)
import Features.Layout.Hanging (Hanging, branchRole)
import Features.Layout.Leg (Support(..))
import Features.Layout.Lowering
  ( HangConjunct
  , Lowering(..)
  , PrepareConjunct
  , afresh
  )
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)
import Features.Notation (diagrams)
import JS.BigInt (BigInt)
import Test.Analyses (adverb, analysisOf, clauseOf, phrase, validated, verb)
import Test.Compounds (conjunction)
import Test.CoordinatedAnalyses (verbsCoordinated)
import Test.CoordinatedScanAnalyses (corridor, pastPeriodCases)
import Test.Deferred (deferred)
import Test.DrawingShapes (segmentsOf)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (referenceStyle)
import Test.PhraseAnalyses (onVerb, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | What a coordination's layout shows of its first conjunct's depth: the
-- | step its phrase's junction takes, and how long its dashed line runs.
type Depth = { step ∷ Units, dashed ∷ BigInt }

layoutCoordinatedDepthSpec ∷ Spec Unit
layoutCoordinatedDepthSpec =
  describe "Features.Layout, coordinated phrases' depth" do
    it "hangs \"beneath Oz\" at its own step, the fixed metric" do
      withFixed \style → unlowered style inOz
    it "hangs \"beneath Oz\" at its own step in EB Garamond" $ deferred \_ →
      withGaramond (garamondSettings unit) \_ style → unlowered style inOz
    it "lowers the corridor's and a small case's first phrase no further"
      do
        withFixed \style → for_ lowered (least style)
    it "lowers them no further than they must in EB Garamond" $ deferred \_ →
      withGaramond (garamondSettings unit) \_ style →
        for_ loweredInGaramond (least style)
  where
  lowered = [ corridor ] <> Array.take 1 pastPeriodCases
  -- G4e: in EB Garamond the corridor and the small cases with "apples"
  -- now hang at their own step, a wider gap costing less than the fall
  -- they saved; the two with "pineapples" are still lowered.
  loweredInGaramond = Array.drop 2 pastPeriodCases

-- | The fixed metric's style, or a failure, the check run when the test
-- | runs.
withFixed ∷ (Style → Aff Unit) → Aff Unit
withFixed check = deferred \_ → either fail check (force referenceStyle)

-- | The coordination laid out as layout lays it out is the one laid out
-- | with no lowering ever asked.
unlowered ∷ Style → Analysis → Aff Unit
unlowered style analysis = either fail compared do
  coordination ← coordinationIn analysis
  let real = conjunctHang (Exact []) style
  laid ← depthWith style coordination (conjunctPrepared (Exact []) style)
  alone ← depthWith style coordination (afresh (ignoringLowering real))
  pure { laid, alone }
  where
  compared found = found.laid `shouldEqual` found.alone

-- | The first phrase lowered past its own step, the drawing the same with
-- | its junction forced to the step chosen, and one step higher the
-- | dashed line longer: the margin fails there.
least ∷ Style → Analysis → Aff Unit
least style analysis = either fail compared do
  coordination ← coordinationIn analysis
  let real = conjunctHang (Exact []) style
  laid ← depthWith style coordination (conjunctPrepared (Exact []) style)
  alone ← depthWith style coordination (afresh (ignoringLowering real))
  forced ← depthWith style coordination (afresh (forcedTo laid.step real))
  higher ← depthWith style coordination
    (afresh (forcedTo (laid.step <> fromInt (-1)) real))
  pure { laid, alone, forced, higher }
  where
  compared found =
    { lowered: found.laid.step > found.alone.step
    , forcedSame: found.forced == found.laid
    , higherWider: found.higher.dashed > found.laid.dashed
    }
      `shouldEqual` { lowered: true, forcedSame: true, higherWider: true }

-- | Each conjunct hung as given, but with no lowering ever asked.
ignoringLowering ∷ HangConjunct → HangConjunct
ignoringLowering hang index _ = hang index Nothing

-- | The first conjunct hung with its junction from the step given,
-- | whatever lowering is asked; the others as given.
forcedTo ∷ Units → HangConjunct → HangConjunct
forcedTo step hang index lowering = hang index (forcedAt index)
  where
  forced = Just (FromStep step)
  forcedAt first
    | first == 0 = forced
    | otherwise = lowering

-- | The coordination hung from the origin, under words, in its own role,
-- | with its conjuncts hung as given: its first junction's step and its
-- | dashed line's length.
depthWith
  ∷ Style → CoordinationBranch → PrepareConjunct → Either String Depth
depthWith style coordination prepare = do
  fragment ← lmap show
    (hungCoordination LeastClear prepare style hanging coordination)
  step ← note "no junction" (Array.head fragment.junctions)
  pure { step, dashed: dashedLength fragment }
  where
  hanging = hangingOf coordination

hangingOf ∷ CoordinationBranch → Hanging
hangingOf coordination =
  { attachment: Point { x: fromInt 0, y: fromInt 0 }
  , role: branchRole (Coordination coordination)
  , support: UnderWords LayoutRole.Primary
  }

-- | How far the fragment's dashed strokes run, together.
dashedLength ∷ Fragment → BigInt
dashedLength fragment = sum (map lengthOf dashed)
  where
  dashed = Array.filter isDashed
    (Array.concatMap segmentsOf fragment.primitives)
  isDashed segment = strokePattern segment.stroke /= Solid
  lengthOf segment = xOf segment.to - xOf segment.from

-- | The first coordination among the verb's modifiers in the analysis's
-- | first diagram.
coordinationIn ∷ Analysis → Either String CoordinationBranch
coordinationIn analysis = do
  valid ← lmap show (validated analysis)
  let ClauseDiagram baseline = NonEmptyArray.head (diagrams valid)
  note "no coordination"
    (Array.findMap coordinationOf (Array.concatMap branchesOf baseline.rest))
  where
  branchesOf item = case item.slot of
    Plain slot → slot.branches
    Forked _ → []
  coordinationOf branch = case branch of
    Coordination coordination → Just coordination
    _ → Nothing

-- | The reviewer's case (review round 1, F1): a phrase coordinated with an
-- | adverb, nothing to its right reaching down to its object.
inOz ∷ Analysis
inOz = analysisOf "She spoke beneath Oz and softly." [] clause
  where
  clause = clauseOf (phrase "She" []) (verb "spoke" []) Nothing
    [ coordinated ]
  coordinated = verbsCoordinated
    (onVerb (prepPhrase "beneath" (phrase "Oz" [])))
    (NonEmptyArray.singleton (conjunction "and" softly))
  softly = adverb "softly"

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x
