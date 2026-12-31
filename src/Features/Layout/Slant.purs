-- | A modifier's slant (T03 rulings 1, 4 and 6). The slant runs from its
-- | attachment point on the line above along the slant; its word reads along
-- | it on its upper-right side. G2b rulings 4–10 set the gap, the word's
-- | start, the boxes it must clear, and the slant after the word. The
-- | slant also reaches as far as its legs require.
module Features.Layout.Slant
  ( SlantAnchor
  , slantDisplacement
  , slantAt
  , slantWordDown
  , wordPolygonDown
  , lineFragment
  , wordFragment
  , wordBoxAt
  , wordPolygonAt
  , module Features.Layout.SlantSpacing
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array.NonEmpty as NonEmptyArray
import Domain.Diagram (Role)
import Domain.Extent (CornerPoint, extentOf)
import Domain.Fragment (Anchors, Fragment, overlayAll, unconnected)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point
  , Units
  , displace
  , divideRoundingUp
  , times
  )
import Domain.Primitive
  ( Primitive(..)
  , Segment
  , segmentBounds
  , slantDirection
  )
import Features.Layout.SlantSpacing
  ( SlantWord(..)
  , Support
  , attachmentSpacing
  , dropBelowLine
  , modifierEnd
  , normalOffset
  , prepositionEnd
  , projection
  , spacingBetween
  , wordOffset
  )
import Features.Layout.StrokePolygon (slantPolygon)
import Features.Layout.Style
  ( Style
  , settingsOf
  , strokeFor
  )
import Features.Layout.TextBox
  ( TextSize
  , slantedTextBox
  , slantedTextPolygon
  )

-- | Where a slant hangs, the support it clears, and its own stroke role.
type SlantAnchor = { attachment ∷ Point, role ∷ Role, support ∷ Support }

-- | Enough whole steps along the modifier slant to cover a span.
slantDisplacement ∷ Units → Offset
slantDisplacement span = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }
  where
  steps = divideRoundingUp span modifierDimensions.length

-- | A slant and its word, measured at the size given, placed as given.
slantAt
  ∷ Style
  → SlantAnchor
  → Units
  → String
  → TextSize
  → Fragment
slantAt style anchor reach word size =
  slantTo style anchor end start word size
  where
  offset = wordOffset style anchor.role anchor.support ModifierWord
  span = max (modifierEnd style offset size.advance) reach
  start = displace anchor.attachment offset
  end = displace anchor.attachment (slantDisplacement span)

-- | The word of a slant attached at the point, without the slant: a
-- | phrase's preposition, whose slant is drawn as one line with its
-- | horizontal (`Features.Layout.Phrase`).
slantWordDown ∷ Style → SlantAnchor → Units → String → TextSize → Fragment
slantWordDown style anchor down word size =
  wordFragment style anchors start size word
  where
  anchors = anchorsAt anchor.attachment
  start = displace (wordStart style PrepositionWord anchor) (stepsDown down)

-- | The box `slantAt` gives the word of a slant attached at the point.
wordBoxAt ∷ Style → SlantWord → SlantAnchor → TextSize → Box
wordBoxAt style kind anchor size = slantedTextBox size
  (wordStart style kind anchor)

-- | The exact rectangle, in corner parts, of the word of a slant attached at
-- | the point, before rounding and the angle allowance.
wordPolygonAt ∷ Style → SlantWord → SlantAnchor → TextSize → Array CornerPoint
wordPolygonAt style kind anchor size = slantedTextPolygon size
  (wordStart style kind anchor)

-- | The exact rectangle of a preposition moved the steps given down.
wordPolygonDown ∷ Style → SlantAnchor → Units → TextSize → Array CornerPoint
wordPolygonDown style anchor down size = slantedTextPolygon size
  (displace (wordStart style PrepositionWord anchor) (stepsDown down))

stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }

-- | A slanted stroke alone, with the anchors given.
lineFragment ∷ Style → Anchors → Segment → Fragment
lineFragment style anchors segment = unconnected
  { bounds: segmentBounds segment
  , anchors
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  polygon = slantPolygon segment

-- | The word along the slant, starting at `start`.
wordFragment ∷ Style → Anchors → Point → TextSize → String → Fragment
wordFragment style anchors start size word = unconnected
  { bounds: slantedTextBox size start
  , anchors
  , primitives: [ LabelPrimitive label ]
  , shapes: [ polygon ]
  , extent: extentOf settings.bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  polygon = slantedTextPolygon size start
  settings = settingsOf style
  label =
    { text: word
    , start
    , fontSize: settings.fontSize
    , direction: slantDirection
    }

-- | A slant from its attachment to the end given, and its word.
slantTo ∷ Style → SlantAnchor → Point → Point → String → TextSize → Fragment
slantTo style anchor end start word size = overlayAll anchors
  ( NonEmptyArray.cons' (lineFragment style anchors segment)
      [ wordFragment style anchors start size word ]
  )
  where
  anchors = anchorsAt anchor.attachment
  segment =
    { from: anchor.attachment, to: end, stroke: strokeFor style anchor.role }

-- | Every anchor of a slant at the point it attaches.
anchorsAt ∷ Point → Anchors
anchorsAt point =
  { left: point
  , right: point
  , attachments: [ point ]
  , marked: { first: point, last: point }
  }

-- | The word's baseline origin, at its measured offset from the attachment.
wordStart ∷ Style → SlantWord → SlantAnchor → Point
wordStart style kind anchor = displace anchor.attachment
  (wordOffset style anchor.role anchor.support kind)
