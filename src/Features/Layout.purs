-- | Layout: from a diagram to a drawing (T03, with R1 and R3). A
-- | bottom-up fold measures each slot as a fragment with its own origin
-- | (`Features.Layout.Slot`, `Features.Layout.Slant`): its bounds, its
-- | anchors, its primitives and its extent, the x-interval it occupies in
-- | each horizontal band of the style's band height, above and below the
-- | baseline (`Domain.Extent`). A fork is measured as one fragment with
-- | its whole extent and placed like any slot (P2-T04 ruling 6,
-- | `Features.Layout.Fork`).
-- |
-- | The clause joins the slots on one baseline by Kennedy's algorithm for
-- | extents ("Drawing Trees", Journal of Functional Programming 6(3),
-- | 1996): each divider, then each slot, is placed at the least offset at
-- | which it starts the slot gap after everything before it ends, in
-- | every band both occupy (Kennedy's fit), and the extents are then
-- | joined band by band (Kennedy's merge; `Features.Layout.Line`). So a
-- | subject's slants may run under the predicate's line when nothing of
-- | the predicate's is below there, and a divider stands as close after
-- | the previous slot's words as its own extent allows. Within a band the
-- | occupancy is a rectangle, as in Knuth's boxes and glue (The TeXbook,
-- | 1984, chapters 11 and 12): fixed glue that neither stretches nor
-- | shrinks.
module Features.Layout (Crossed, layout, layoutCrossings) where

import Prelude

import Data.Bifunctor (bimap)
import Data.Either (Either)
import Data.Variant (Variant, expand)
import Domain.Diagram (Baseline, Diagram(..))
import Domain.Fragment (Crossing, Fragment)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (MeasureErrors)
import Features.Layout.Branch (partFragment)
import Features.Layout.ClauseLevel (clauseLevel)
import Features.Layout.Failure (LayoutFailure, PlacementErrors)
import Features.Layout.Line (lineOf)
import Features.Layout.Style (Style)

-- | A drawing and the crossings its dashed lines may make.
type Crossed = { drawing ∷ Drawing, crossings ∷ Array Crossing }

-- | The clause's slots side by side, the dividers in the gaps between
-- | them, and one baseline from the first slot's left end to the last
-- | slot's right end, drawn first, broken only between the apexes of a
-- | fork that opens and closes again; or the first failure in the
-- | clause's order: a word holding a character the font cannot measure,
-- | or a phrase whose adverb cannot be hung (`Features.Layout.Failure`).
layout
  ∷ ∀ r
  . Style
  → Diagram
  → Either (Variant (MeasureErrors (PlacementErrors r))) Drawing
layout style (ClauseDiagram baseline) =
  bimap expand drawingOf (clauseOf style baseline)

-- | What `layout` draws, laid out once, with each dashed line a
-- | coordination of modifiers draws and the stretches of its own
-- | conjuncts' slants, the only strokes a check of that line lets it
-- | cross (P2-T04b ruling 2, review rounds 2 and 3, F3 and F4); or the
-- | failure `layout` gives.
layoutCrossings
  ∷ ∀ r
  . Style
  → Diagram
  → Either (Variant (MeasureErrors (PlacementErrors r))) Crossed
layoutCrossings style (ClauseDiagram baseline) =
  bimap expand crossedOf (clauseOf style baseline)
  where
  crossedOf level =
    { drawing: drawingOf level, crossings: level.crossings }

-- | The clause's slots measured on one baseline, drawn under them in its
-- | role, the stopping level of every clause pending on it
-- | (`Features.Layout.ClauseLevel`, P3-T02b).
clauseOf ∷ Style → Baseline → Either LayoutFailure Fragment
clauseOf style baseline =
  lineOf style baseline.role (const (partFragment style baseline.role))
    baseline.first
    baseline.rest >>= clauseLevel style baseline.role

-- | What the clause's level draws: its baseline first, in pieces, then
-- | its parts, then each clause hung under it with its connector.
drawingOf ∷ Fragment → Drawing
drawingOf level = { bounds: level.bounds, primitives: level.primitives }
