-- | The relative clauses' levels before the sentence's own level places
-- | anything (P3-T02b's table; the correction's F3), laid by layout's own
-- | callers: notation, then the sentence's line measured
-- | (`Features.Layout.Line.lineOf` over `Features.Layout.Branch`), its
-- | baseline drawn under it, as `Features.Layout` does before
-- | `Features.Layout.ClauseLevel` places its clauses.
-- |
-- | - With the shelf as the only guard (`Test.ConnectorShelfOnly`, rays
-- |   held back), DS06's clauses and two clauses side by side, the left
-- |   one wide, hang uncrossed: the line's fit made room for each clause
-- |   in sheared u, so a fit without the shelf, or with it in real x,
-- |   shows as a crossing the independent check (`Test.ConnectorChecks`)
-- |   sees, where `placePending` would refuse.
-- | - DS05's clause is placed at its fork conjunct: the line the fork
-- |   gives the sentence holds the clause's connector and leaves no clause
-- |   pending for the sentence's level to place.
module Test.RelativeShelfOnly (relativeShelfOnlySpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Domain.Diagram (Baseline, Diagram(..))
import Domain.Fragment (Fragment, Pending(..), overlayAll)
import Domain.Geometry (Point)
import Domain.Grammar (Analysis)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Branch (partFragment)
import Features.Layout.Line (lineOf)
import Features.Layout.PortRun (segmentFragment)
import Features.Layout.Style (Style, strokeFor)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.ConnectorPlaced (faultsOf)
import Test.ConnectorShelfOnly (hungByShelf)
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.RelativeAnalyses (manWhoKnowsAndWoman, menWhoWroteLetters)
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeRows (lettersAndDogs)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

relativeShelfOnlySpec ∷ Spec Unit
relativeShelfOnlySpec =
  describe "Features.Layout, relative clauses before the sentence's level"
    do
      it "hangs DS06's clauses uncrossed, the shelf the only guard"
        $ deferred \_ → shelfOnly menWhoWroteLetters
      it "hangs two clauses side by side uncrossed, the shelf the only guard"
        $ deferred \_ → shelfOnly lettersAndDogs
      it "places DS05's clause at its conjunct, none left for the sentence"
        $ deferred \_ → withGaramond (garamondSettings unit) \_ style →
            conjunctPlaced style manWhoKnowsAndWoman
              `shouldEqual` pure { pending: 0, connectors: 1 }
  where
  shelfOnly analysis = withGaramond (garamondSettings unit) \metrics style →
    hungAlone metrics style analysis
      `shouldEqual` pure { faults: [], connectors: 2 }

-- | The sentence's level, its clauses hung with the shelf as their only
-- | guard, checked.
hungAlone
  ∷ TextMetrics
  → Style
  → Analysis
  → Either String { faults ∷ Array String, connectors ∷ Int }
hungAlone metrics style analysis = do
  baseline ← baselineOf analysis
  level ← levelOf style baseline
  placed ← hungByShelf style { level, anchors: map anchorOf level.pending }
  pure (faultsOf metrics placed)

-- | How many clauses the sentence's line leaves pending, and how many
-- | connectors it draws, before the sentence's level places any.
conjunctPlaced
  ∷ Style → Analysis → Either String { pending ∷ Int, connectors ∷ Int }
conjunctPlaced style analysis = do
  baseline ← baselineOf analysis
  level ← levelOf style baseline
  pure
    { pending: Array.length level.pending
    , connectors: Array.length
        (connectorsOf { bounds: level.bounds, primitives: level.primitives })
    }

-- | The analysis's one diagram's baseline.
baselineOf ∷ Analysis → Either String Baseline
baselineOf analysis = do
  valid ← lmap show (validated analysis)
  case NonEmptyArray.head (diagrams valid) of
    ClauseDiagram baseline → pure baseline

-- | The sentence's line measured, its baseline drawn under it in one
-- | piece, its clauses still pending.
levelOf ∷ Style → Baseline → Either String Fragment
levelOf style baseline = do
  measured ← lmap show
    ( lineOf style baseline.role (const (partFragment style baseline.role))
        baseline.first
        baseline.rest
    )
  let
    fragment = measured.fragment
    line = segmentFragment style
      { from: fragment.anchors.left
      , to: fragment.anchors.right
      , stroke: strokeFor style baseline.role
      }
  pure (overlayAll fragment.anchors (NonEmptyArray.cons' line [ fragment ]))

anchorOf ∷ Pending → Point
anchorOf (Pending pending) = pending.anchor
