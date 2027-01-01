-- | What a step further down its slant moves rigidly in a phrase (G4d,
-- | `Features.Layout.UnderBlocked`): its object, as drawn at the
-- | junction, and the horizontal the object stands on, the phrase hung at
-- | its own step. The slant above the junction stays where it is, and
-- | grows. The preposition's word is not among these shapes: it moves
-- | down with the junction on a longer slant, by no more than half as
-- | many steps (G4e, `Features.Layout.PrepositionPlace`), so it is not
-- | rigid with the object, and the line's last solve, with the phrase
-- | hung where it is drawn, alone decides whether it clears.
module Features.Layout.PhraseRigid (rigidWith) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Foldable (foldMap)
import Data.Maybe (Maybe(..))
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure (Rigid)
import Features.Layout.ObjectCache (Kept, Objects)
import Features.Layout.PhraseFound (Search)
import Features.Layout.PhraseLine (lineFragments)
import Features.Layout.PhraseParts (Parts, connectedObject, lineOf)
import Features.Layout.PhraseSearch (searchedParts)
import Features.Layout.Precision (Precision)
import Features.Layout.Style (Style)

-- | The phrase's own step and the shapes of its object and horizontal,
-- | hung there from its search at the precision, its object rising the
-- | height given if that is known, with the objects measured so far.
rigidWith
  ∷ Style
  → Precision
  → Maybe Units
  → Search
  → Objects
  → Either LayoutFailure (Kept Rigid)
rigidWith style precision rise search objects = do
  kept ← searchedParts style precision rise Nothing search objects
  object ← connectedObject style kept.value
  pure
    { value:
        { step: kept.value.steps
        , shapes: object.shapes <> horizontalOf style kept.value object
        }
    , objects: kept.objects
    }

-- | The shapes of the horizontal the object stands on: the second of
-- | the phrase's lines, none where the slant turns into it at a corner.
horizontalOf ∷ Style → Parts → Fragment → Array (Array CornerPoint)
horizontalOf style parts object = foldMap _.shapes
  ( Array.drop 1
      ( lineFragments style parts.hanging.role
          (lineOf style parts object.anchors.right)
      )
  )
