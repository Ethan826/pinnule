-- | The descender boxes of a fragment's slanted words, by the per-glyph
-- | descender data (`descenders.json`), as polygons in corner parts. A
-- | glyph's box may reach below the word's own box, which takes the
-- | font's descent. A word whose descenders cannot be measured has none:
-- | every word drawn was measured to place it.
module Features.Layout.SlantedInk (slantedInkOf) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment)
import Domain.Primitive (Label, Primitive(..), slantDirection)
import Features.Layout.Style (Style, descendersOf)
import Features.Layout.TextBox (slantedDescenderPolygon)

-- | The descender boxes of the fragment's slanted words.
slantedInkOf ∷ Style → Fragment → Array (Array CornerPoint)
slantedInkOf style fragment =
  Array.concatMap glyphsOf (Array.mapMaybe slantedLabel fragment.primitives)
  where
  glyphsOf label = either (const [])
    (map (slantedDescenderPolygon label.start))
    (descendersOf style label.text)

slantedLabel ∷ Primitive → Maybe Label
slantedLabel primitive = case primitive of
  LabelPrimitive label | label.direction == slantDirection →
    Just label
  _ → Nothing
