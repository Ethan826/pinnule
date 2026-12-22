-- | G2e1 R14: check the held placement at the conjunct's own G2d widths,
-- | before the joiner rows or the common span can move its stretches.
module Test.RelativeInitial (initialFaults) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (isJust)
import Data.Traversable (traverse)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Conjunct, Diagram(..), Part(..), Role, closes)
import Domain.Geometry (Offset, offsetBetween)
import Domain.Optimization.LineWidths (shortest)
import Domain.Primitive (Drawing, Primitive(..))
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Branch (partFragment)
import Features.Layout.Dividers (dividerFragment)
import Features.Layout.LineClauses (prepareClauses)
import Features.Layout.LinePlacement (renderedLine)
import Features.Layout.LineStretch (clearances, contentOf)
import Features.Layout.Style (Style, strokeFor)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.LayoutFixtures (laidOut)
import Test.RelativeDrawn (labelNamed)
import Test.RelativeDrops (closingRuns, droppedLeast)
import Test.RelativeRows (DrawnRow)
import Test.RelativeRuns (Run, runsOf)

initialFaults ∷ TextMetrics → Style → DrawnRow → Array String
initialFaults metrics style row = either pure Array.concat checked
  where
  checked = do
    valid ← lmap show (validated row.analysis)
    traverse (diagramFaults metrics style row)
      (NonEmptyArray.toArray (diagrams valid))

diagramFaults
  ∷ TextMetrics → Style → DrawnRow → Diagram → Either String (Array String)
diagramFaults metrics style row diagram@(ClauseDiagram baseline) = do
  final ← laidOut style diagram
  runs ← runsOf final row.relatives.clauses
  let closing = closingRuns final runs
  initial ← traverse (ownDrawing style) conjuncts
  checked ← traverse (checkInitial metrics style row closing) initial
  pure (Array.concatMap _.faults checked <> coverage closing checked)
  where
  conjuncts = Array.concatMap closingConjuncts
    (Array.cons baseline.first (map _.slot baseline.rest))
  closingConjuncts (Forked fork) | closes fork.sides = allConjuncts fork
  closingConjuncts _ = []
  allConjuncts fork =
    map ({ role: fork.role, conjunct: _ })
      (Array.cons fork.first (map _.conjunct (NonEmptyArray.toArray fork.rest)))
  coverage closing checked
    | Array.sortWith _.verb (map dropFact closing) ==
        Array.sortWith _.verb (Array.concatMap _.drops checked) = []
    | otherwise = [ "initial and final closing-clause drops differ" ]

type DropFact = { verb ∷ String, displacement ∷ Offset }

dropFact ∷ Run → DropFact
dropFact run =
  { verb: run.clause.verb
  , displacement: offsetBetween run.connector.from run.connector.to
  }

checkInitial
  ∷ TextMetrics
  → Style
  → DrawnRow
  → Array Run
  → Drawing
  → Either String { faults ∷ Array String, drops ∷ Array DropFact }
checkInitial metrics style row closing drawing = do
  runs ← runsOf drawing clauses
  pure
    { faults: droppedLeast metrics style (row.relatives { clauses = clauses })
        drawing
    , drops: map dropFact runs
    }
  where
  clauses = Array.filter present (map _.clause closing)
  present clause = isJust (labelNamed clause.verb drawing)

-- | Reuse the actual pre-wall placement, then put the prepared clause
-- | pieces back at the original solution's offsets. The own-span line
-- | is made visible for the polygon drop oracle. HeldLine may extend
-- | this line, adding constraints to the drop. A drop already least
-- | under the own-span line and clearing the held line is least there
-- | as well. prepareClauses supplies the placement that clears it.
ownDrawing
  ∷ Style → { role ∷ Role, conjunct ∷ Conjunct } → Either String Drawing
ownDrawing style { role, conjunct } = do
  measured ← lmap show (traverse (partFragment style role) parts)
  contents ← lmap show
    (traverseWithIndex (contentOf style role mempty) measured)
  solution ← note "no initial conjunct solution"
    (shortest (map _.stretch contents) (clearances style contents dividers))
  prepared ← lmap show (prepareClauses style role mempty contents dividers)
  line ← note "no initial conjunct drawing"
    (renderedLine prepared dividers solution)
  let fragment = line.fragment
  let
    held = SegmentPrimitive
      { from: fragment.anchors.left
      , to: fragment.anchors.right
      , stroke: strokeFor style role
      }
  pure
    { bounds: fragment.bounds, primitives: Array.cons held fragment.primitives }
  where
  parts = Array.cons (Plain conjunct.first) (map _.slot conjunct.rest)
  dividers = map standing conjunct.rest
  standing continuation =
    { divider: continuation.divider
    , fragment: dividerFragment style
        { divider: continuation.divider, height: mempty, lineRole: role }
    }
