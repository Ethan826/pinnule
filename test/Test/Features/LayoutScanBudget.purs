-- | The depth scan's measurement budget (owner ruling R2, P2-T04b
-- | continuation ruling 3, review round 1, F4), counted through the
-- | production scan (`Features.Layout.CoordinationDepth`) with a phrase
-- | made ready as layout makes it (`Features.Layout.Branch`,
-- | `conjunctPrepared`): "in shade of trees", among coordinated phrases,
-- | its object holding a phrase, so that each step's rough search hands
-- | the exact measuring steps of its own for "of trees"; and "for
-- | apples", "apples" holding the coordination "for apples and by me",
-- | whose placement depends on the bands. Its gap is never taken as the
-- | least, so the scan runs every step from the phrase's own to a bound
-- | 1245 steps below it, past a band period at a band height
-- | of 400 (50 steps) and of 401 (401 steps). At each precision the
-- | times an object is measured in place, which the cache counts as it
-- | measures, are exactly the period: each residue measured once, none
-- | again. A cache that never reused an object measures 1246 times.
-- |
-- | What the budget counts (`Features.Layout.ObjectCache`): an exact
-- | measuring is kept under its residue and the steps given for the
-- | phrases in the object. Where none are given, those are the steps the
-- | rough object measured at the same step records
-- | (`Features.Layout.PhraseFound`), a function of the residue, so the
-- | exact measurings are at most the period; the compound case checks
-- | that every exact measuring's steps are those (continuation round 3,
-- | F2).
module Test.Features.LayoutScanBudget
  ( layoutScanBudgetSpec
  ) where

import Prelude

import Domain.Diagram as LayoutRole

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Diagram (Branch(..), PhraseBranch)
import Domain.Geometry (Point(..), fromInt, times)
import Domain.Grammar (Analysis)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Branch (conjunctPrepared)
import Features.Layout.CoordinationDepth (clearestPhrase)
import Features.Layout.Hanging (Hanging, branchRole)
import Features.Layout.Leg (Support(..))
import Features.Layout.Lowering (Lowerable, Lowering(..))
import Features.Layout.ObjectCache (measurings, noObjects)
import Features.Layout.Phrase (preparedPhrase)
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)
import Test.Analyses (analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction)
import Test.CoordinatedAnalyses (verbsCoordinated)
import Test.CoordinatedContext (wholeSteps)
import Test.CoordinatedNested (nestedInCompound)
import Test.CoordinatedTimingCases (applesTo)
import Test.CoordinationsIn (allCoordinations)
import Test.Deferred (deferred)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.MeasuringRecords (hintsAgree, periodAt, recordingMeasures)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | What the scan shows: how many steps it runs past the phrase's own, to
-- | the step the phrase takes hung at the bound, how many times it
-- | measured an object in place at each precision, and how many times
-- | the caches counted a measuring in all, those of the phrase hung at
-- | its own step and at the bound, which this test hangs apart, included.
type Budget = { scanned ∷ Int, rough ∷ Int, exact ∷ Int, measured ∷ Int }

layoutScanBudgetSpec ∷ Spec Unit
layoutScanBudgetSpec =
  describe "Features.Layout, the depth scan's measurements" do
    it "measures each precision 50 times at a band height of 400" do
      within 400 50 inShade
    it "measures each precision 401 times at a band height of 401" do
      within 401 401 inShade
    it "measures 50 times with a coordination nested, band height 400" do
      within 400 50 applesTwice
    it "measures 401 times with a coordination nested, band height 401" do
      within 401 401 applesTwice
    it "measures a compound object 50 times, its rise among them, at 400"
      do
        compoundWithin 400 50
    it "measures a compound object 401 times, its rise among them, at 401"
      do
        compoundWithin 401 401
  where
  within height period analysis = deferred \_ →
    either fail (inBudget period) (budgetAt height (analysis unit))
  inBudget period found =
    { pastPeriod: found.scanned > period
    , rough: found.rough
    , exact: found.exact
    }
      `shouldEqual` { pastPeriod: true, rough: period, exact: period }

-- | The scan of "to the hero ... and the heroine", a compound object
-- | holding C14's coordination (`Test.CoordinatedNested`), counted twice
-- | (continuation round 2, F1): by the cache, and by the measuring the
-- | phrase is given for its object (`Features.Layout.Phrase`,
-- | `preparedPhrase`), layout's own with every call recorded, which sees
-- | every measuring of the object, the cache's or not. They must agree: a
-- | measuring outside the cache, such as one at the origin for the
-- | object's rise, makes the second exceed the first.
-- |
-- | The exact measurings are kept under the steps given for the phrases
-- | in the object as well as the residue (`Features.Layout.ObjectCache`),
-- | so the budget holds only if those steps are a function of the
-- | residue (continuation round 3, F2). They are: at every exact
-- | measuring, at whatever step the junction took, they are the steps
-- | the rough object measured at the same residue records
-- | (`Features.Layout.PhraseFound`), which the records show.
compoundWithin ∷ Int → Int → Aff Unit
compoundWithin height period = deferred \_ → do
  recorded ← liftEffect (recordedImpl (compoundScan height))
  { outcome: recorded.outcome, hintsOfTheResidue: hintsAgree recorded.records }
    `shouldEqual`
      { outcome: show
          { pastPeriod: true
          , rough: period
          , exact: period
          , measured: Array.length recorded.records
          }
      , hintsOfTheResidue: true
      }

foreign import recordedImpl
  ∷ ((String → String) → String)
  → Effect { outcome ∷ String, records ∷ Array String }

-- | The compound object's scan at the band height, each measuring of its
-- | object recorded: whether it ran past the period, and the cache's
-- | counts, as text.
compoundScan ∷ Int → (String → String) → String
compoundScan height record = either identity shown do
  style ← checkedStyle (fixtureSettings { bandHeight = fromInt height })
  coordinations ← allCoordinations nestedInCompound
  coordination ← note "no coordination" (Array.head coordinations)
  phrase ← note "not a phrase" (phraseOf coordination.first)
  ready ← lmap show
    ( preparedPhrase (recordingMeasures height style record) style
        (hangingOf coordination.first)
        phrase
    )
  scannedWith ready
  where
  shown found = show
    { pastPeriod: found.scanned > periodAt height
    , rough: found.rough
    , exact: found.exact
    , measured: found.measured
    }

phraseOf ∷ Branch → Maybe PhraseBranch
phraseOf branch = case branch of
  Phrase phrase → Just phrase
  _ → Nothing

-- | "I sat for apples and by me." with the coordination nested once
-- | under "apples" (`Test.CoordinatedTimingCases`).
applesTwice ∷ Unit → Analysis
applesTwice _ = applesTo 2

-- | The scan's budget at the fixtures' settings with the band height
-- | given.
budgetAt ∷ Int → Analysis → Either String Budget
budgetAt height analysis = do
  style ← checkedStyle (fixtureSettings { bandHeight = fromInt height })
  scan style analysis

-- | The first phrase of the analysis's first coordination scanned from
-- | its own step to the bound.
scan ∷ Style → Analysis → Either String Budget
scan style analysis = do
  coordinations ← allCoordinations analysis
  coordination ← note "no coordination" (Array.head coordinations)
  let
    branch = coordination.first
    prepared = conjunctPrepared (Exact []) style 0 (hangingOf branch) branch
  ready ← lmap show prepared
  scannedWith ready

-- | The phrase made ready scanned from its own step to the bound.
scannedWith ∷ Lowerable → Either String Budget
scannedWith ready = do
  own ← lmap show (ready.hang Nothing noObjects)
  let ownStep = fromMaybe (fromInt 0) (Array.head own.value.junctions)
  deepest ← lmap show
    (ready.hang (Just (Beneath (boundBelow ownStep))) noObjects)
  last ← note "no junction" (Array.head deepest.value.junctions)
  kept ← lmap show
    ( clearestPhrase
        { gapOf: neverLeast, atLeast: ruleNothingOut, blocked: const false }
        least
        (boundBelow ownStep)
        ready
    )
  let counted = measurings kept.objects
  pure
    { scanned: stepsBetween ownStep last
    , rough: counted.rough
    , exact: counted.exact
    , measured: allOf kept.objects + allOf own.objects
        + allOf deepest.objects
    }
  where
  allOf objects = (measurings objects).rough + (measurings objects).exact
  least = fromInt 0
  neverLeast _ = fromInt 1
  ruleNothingOut _ = least
  boundBelow step = times 56 (step <> fromInt 1245)
  stepsBetween from to = wholeOf to - wholeOf from
  wholeOf steps = fromMaybe 0 (wholeSteps steps)

hangingOf ∷ Branch → Hanging
hangingOf branch =
  { attachment: Point { x: fromInt 0, y: fromInt 0 }
  , role: branchRole branch
  , support: UnderWords LayoutRole.Primary
  }

-- | "I sat in shade of trees and by me."
inShade ∷ Unit → Analysis
inShade _ = analysisOf "I sat in shade of trees and by me." [] clause
  where
  clause = clauseOf (phrase "I" []) (verb "sat" []) Nothing
    [ verbsCoordinated (onVerb (prepPhrase "in" shade))
        (NonEmptyArray.singleton (conjunction "and" (onVerb byMe)))
    ]
  shade = phrase "shade" [ onNoun (prepPhrase "of" (phrase "trees" [])) ]
  byMe = prepPhrase "by" (phrase "me" [])
