-- | How much the close line measures for subjects nested in relative
-- | clauses (G4c ruling R7): a subject holding a relative clause whose
-- | subject holds one, three deep, each subject with an article, drawn
-- | with the fixed metric, each word whose advance is asked for counted
-- | (`Test.Counted`). A slot that holds a clause never takes the close
-- | line, so only the innermost subject is measured a second time. Were
-- | the outer ones measured again, everything nested in each would be
-- | measured again with it, and the count would double at each level.
-- |
-- | The count is exact: the fixed metric and the layout are
-- | deterministic, so any change to how often layout measures shows here.
module Test.Features.LayoutCloseCount (layoutCloseCountSpec) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Variant (Variant)
import Domain.Diagram
  ( Baseline
  , Continuation
  , Diagram
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Slot
  )
import Domain.Geometry (fromInt)
import Effect (Effect)
import Effect.Class (liftEffect)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.Line (linePlanAt)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Test.Counted (countedCalls, countingWith)
import Test.CloseLineFixtures
  ( crowdedSlot
  , forkedSubject
  , objectRest
  , refusing
  , subjectRest
  , withAppositive
  , withClause
  )
import Test.LayoutDiagrams (clause, slotOf)
import Test.LayoutFixtures (laidOut)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCloseCountSpec ∷ Spec Unit
layoutCloseCountSpec =
  describe "Features.Layout, the close line's measuring" do
    it "measures a fixed number of words for subjects nested three deep" do
      counted ← liftEffect (countedCalls drawnCounting)
      counted `shouldEqual` { outcome: "drawn", calls: 17 }
    -- A line the close line does not apply to never asks for its first
    -- part lowered, so it measures as many words as when every lowered
    -- measuring is refused; a crowded subject measures more.
    it "measures a crowded subject again for the close line" do
      counts ← liftEffect (requests (Plain crowdedSlot) subjectRest)
      (counts.usual > counts.refused) `shouldEqual` true
    it "never measures a forked subject again" do
      counts ← liftEffect (requests (Forked forkedSubject) subjectRest)
      counts.usual `shouldEqual` counts.refused
    it "never measures a subject with an appositive again" do
      counts ← liftEffect (requests (Plain withAppositive) subjectRest)
      counts.usual `shouldEqual` counts.refused
    it "never measures a subject that holds a clause again" do
      counts ← liftEffect (requests (Plain withClause) subjectRest)
      counts.usual `shouldEqual` counts.refused
    it "never measures a first part before another divider again" do
      counts ← liftEffect (requests (Plain crowdedSlot) objectRest)
      counts.usual `shouldEqual` counts.refused

-- | How many words the line measures as usual, and with every lowered
-- | measuring refused.
requests ∷ Part → Array Continuation → Effect { usual ∷ Int, refused ∷ Int }
requests first rest = do
  usual ← countedCalls (lineCounting lineMeasure)
  refused ← countedCalls (lineCounting refusingAt)
  pure { usual: usual.calls, refused: refused.calls }
  where
  refusingAt style _ = refusing style
  lineCounting measureWith count = either identity (const "drawn")
    (styleCounting count >>= solvedWith measureWith)
  solvedWith measureWith style =
    lmap show
      ( linePlanAt style Primary mempty false (const [])
          (measureWith style Primary)
          first
          rest
      ) $> unit

-- | The nested sentence drawn, each word measured counted.
drawnCounting ∷ (String → String) → String
drawnCounting count = either identity (const "drawn")
  (styleCounting count >>= drawnBy)
  where
  drawnBy style = laidOut style nested

styleCounting ∷ (String → String) → Either String Style
styleCounting count = lmap show
  ( mkStyle (countingWith count referenceMetrics) (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )

-- | "a" with "the" and a clause whose subject "b" has "the" and a clause
-- | whose subject "c" has "the" and a clause whose subject is "d" with
-- | "the"; each clause "v" and "w", its relative word.
nested ∷ Diagram
nested = clause (holding "a" (holding "b" (holding "c" (slotOf "d" [ "the" ]))))
  (slotOf "v" [])
  []
  where
  holding word inner = (slotOf word [ "the" ]) { clauses = [ relative inner ] }

relative ∷ Slot → Baseline
relative subject =
  { role: Secondary
  , first: Plain subject
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotOf "v" []) }
      , { divider: DirectObject Secondary
        , slot: Plain ((slotOf "w" []) { port = LineEnd })
        }
      ]
  }
