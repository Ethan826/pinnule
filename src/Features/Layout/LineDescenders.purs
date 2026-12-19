-- | The descenders of an apposition's words across its groups (P2-T04d
-- | ruling 4). G2d fits the descenders on lines with dividers in occupied
-- | bands instead (`Features.Layout.LineStretch`). Within an apposition,
-- | a slant hanging from the line must clear the descenders of every word
-- | on it, a neighboring part's included, whose ink may overhang that
-- | part's padding. Each part's own slants already clear its own words
-- | (`Features.Layout.Attachments`); when a part is placed after the line
-- | so far, it moves on to the least whole distance at or above where
-- | Kennedy's fit puts it at which no slant of either comes within an em
-- | / 16 of a descender of the other's words (`Features.Layout.Descenders`).
-- | The words on the line are found where they are drawn: level labels
-- | whose baseline stands the text gap above the line's center.
-- |
-- | A fork's arms are not modifier slants in this search (owner ruling
-- | R2). An opening apex is where the line stops
-- | being drawn, the start of one of its part's gaps
-- | (`Features.Layout.Fork`), and the arms that leave the line there are
-- | left out; a closing fork's arms rise into its apex and never hang.
module Features.Layout.LineDescenders
  ( Part
  , clearAcross
  , boxesOnLine
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram (Role)
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, negateUnits)
import Domain.Primitive (Label, Primitive(..), rightward)
import Features.Layout.Descenders
  ( Forbidden
  , boxPolygon
  , forbiddenShifts
  , leastClear
  )
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.LineShapes (modifierSlants)
import Features.Layout.StrokePolygon (slantPolygon)
import Features.Layout.Style
  ( Style
  , descendersOf
  , settingsOf
  , sixteenthOfEm
  , textGapFor
  )

-- | A part of the line, or the line so far: what it draws, and the
-- | stretches of the line, from one x to a greater, that it leaves
-- | undrawn.
type Part =
  { fragment ∷ Fragment, gaps ∷ Array { from ∷ Units, to ∷ Units } }

-- | The style, the line's height, the line so far, the next part, and
-- | the least distance Kennedy's fit allows the next.
type Parts =
  { style ∷ Style
  , height ∷ Units
  , before ∷ Part
  , next ∷ Part
  , floor ∷ Units
  }

-- | The least whole distance at or above the floor by which to move the
-- | next part along the line at the height given, so that no modifier's
-- | slant hanging from the line in either part comes within the margin
-- | of a descender of the other's words; or a word the font cannot
-- | measure.
clearAcross
  ∷ Style → Role → Units → Part → Part → Units → Either LayoutFailure Units
clearAcross style role height before next floor = ado
  fixedBoxes ← boxesOnLine style role height before.fragment.primitives
  movingBoxes ← boxesOnLine style role height next.fragment.primitives
  in clearedWith { style, height, before, next, floor } fixedBoxes movingBoxes

-- | The descender boxes, in corner parts, of the words on the line at the
-- | height given among the primitives.
boxesOnLine
  ∷ Style
  → Role
  → Units
  → Array Primitive
  → Either LayoutFailure (Array (Array CornerPoint))
boxesOnLine style role height primitives =
  Array.concat <$> traverse boxesOf (Array.mapMaybe onLine primitives)
  where
  baseline = height <> negateUnits (textGapFor style role)
  onLine primitive = case primitive of
    LabelPrimitive label | standsOn baseline label → Just label
    _ → Nothing
  boxesOf label =
    map (boxPolygon label.start) <$> measured (descendersOf style label.text)

-- | The least clear distance at or above the floor, the parts' slants
-- | looked for only when some word on the line descends.
clearedWith
  ∷ Parts → Array (Array CornerPoint) → Array (Array CornerPoint) → Units
clearedWith parts fixedBoxes movingBoxes
  | Array.null fixedBoxes && Array.null movingBoxes = parts.floor
  | otherwise = leastClear parts.floor
      (forbiddenAcross parts fixedBoxes movingBoxes)

-- | The intervals forbidden by each slant of the next part against the
-- | boxes of the line so far, and each box of the next part against the
-- | slants of the line so far.
forbiddenAcross
  ∷ Parts
  → Array (Array CornerPoint)
  → Array (Array CornerPoint)
  → Array Forbidden
forbiddenAcross parts fixedBoxes movingBoxes = Array.catMaybes
  ( pairs (slantsOf parts.next) fixedBoxes <> pairs movingBoxes
      (slantsOf parts.before)
  )
  where
  margin = sixteenthOfEm (settingsOf parts.style)
  slantsOf part = map slantPolygon
    ( modifierSlants (map _.from part.gaps) parts.height
        part.fragment.primitives
    )
  pairs moving fixed = do
    shape ← moving
    other ← fixed
    pure (forbiddenShifts margin shape other)

-- | Whether the label reads level with its baseline at the height given.
standsOn ∷ Units → Label → Boolean
standsOn baseline label = label.direction == rightward && yOf label.start ==
  baseline
  where
  yOf (Point point) = point.y
