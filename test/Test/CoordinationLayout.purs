-- | Drawings of an analysis paired with the crossings layout records as it
-- | draws them, each dashed line with its own conjuncts' slants, the only
-- | strokes that line may cross (`Features.Layout.layoutCrossings`,
-- | `Test.CoordinationChecks`, P2-T04b review rounds 2 and 3, F3 and F4),
-- | each diagram laid out once (review round 3, F1).
module Test.CoordinationLayout
  ( Checked
  , checkedAll
  , checkedFixed
  , checkedOf
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Diagram (Diagram)
import Domain.Grammar (Analysis)
import Domain.TextMetrics (MeasureErrors)
import Features.Layout (Crossed, layoutCrossings)
import Features.Layout.Failure (PlacementErrors)
import Features.Layout.Style (Settings, Style)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.LayoutFixtures (checkedStyle)

-- | A drawing and the crossings its layout records.
type Checked = Crossed

-- | Each alternative of the analysis drawn with the style, with its
-- | crossings.
checkedAll ∷ Style → Analysis → Either String (Array Checked)
checkedAll style analysis = do
  valid ← lmap show (validated analysis)
  traverse (checkedOf style) (NonEmptyArray.toArray (diagrams valid))

-- | Each alternative drawn with the settings and the fixed metric.
checkedFixed ∷ Settings → Analysis → Either String (Array Checked)
checkedFixed settings analysis = checkedStyle settings >>= checkedWith
  where
  checkedWith style = checkedAll style analysis

-- | The diagram laid out once, with its crossings, or why it could not
-- | be.
checkedOf ∷ Style → Diagram → Either String Checked
checkedOf style diagram = lmap show closed
  where
  closed = layoutCrossings style diagram ∷ Either (Variant LayoutErrors) Crossed

type LayoutErrors = MeasureErrors (PlacementErrors ())
