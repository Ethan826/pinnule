-- | A modifier's slant (T03 rulings 1, 4 and 6). The slant runs from its
-- | attachment point on the line above along the slant; its word reads along
-- | it on its upper-right side, the text gap off it, so its descenders
-- | cross the slant as a level word's cross its line (T04b ruling 1). The
-- | word starts far enough along that its text box lies the hang gap
-- | below the center of the line it hangs from, and an em / 16 below the
-- | descenders of the words on that line (ruling 2); the slant runs on
-- | past the word by the slant extension, and at least as far as the
-- | caller asks (past its legs, `Features.Layout.Branch`).
module Features.Layout.Slant
  ( SlantPlacement
  , slantDisplacement
  , slantAt
  , slantWord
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
  ( attachmentSpacing
  , dropBelowLine
  , offSlant
  , wordSteps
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

-- | Where a slant hangs and what it makes room for: the point it attaches
-- | at, and the least length it runs, from the attachment.
type SlantPlacement = { attachment ∷ Point, reach ∷ Units }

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
  ∷ ∀ r
  . Style
  → SlantPlacement
  → { role ∷ Role, word ∷ String | r }
  → TextSize
  → Fragment
slantAt style placement slant size =
  slantTo style placement.attachment end slant size
  where
  extension = (settingsOf style).slantExtension
  wordEnd = times modifierDimensions.length (wordSteps style) <> size.advance
  span = max (wordEnd <> extension) placement.reach
  end = displace placement.attachment (slantDisplacement span)

-- | The word of a slant attached at the point, without the slant: a
-- | phrase's preposition, whose slant is drawn as one line with its
-- | horizontal (`Features.Layout.Phrase`).
slantWord ∷ Style → Point → String → TextSize → Fragment
slantWord style attachment word size =
  wordFragment style (anchorsAt attachment) (wordStart style attachment) size
    word

-- | The box `slantAt` gives the word of a slant attached at the point.
wordBoxAt ∷ Style → Point → TextSize → Box
wordBoxAt style attachment size =
  slantedTextBox size (wordStart style attachment)

-- | The exact rectangle, in corner parts, of the word of a slant attached at
-- | the point, before rounding and the angle allowance.
wordPolygonAt ∷ Style → Point → TextSize → Array CornerPoint
wordPolygonAt style attachment size =
  slantedTextPolygon size (wordStart style attachment)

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
slantTo
  ∷ ∀ r
  . Style
  → Point
  → Point
  → { role ∷ Role, word ∷ String | r }
  → TextSize
  → Fragment
slantTo style attachment end slant size = overlayAll anchors
  ( NonEmptyArray.cons' (lineFragment style anchors segment)
      [ wordFragment style anchors start size slant.word ]
  )
  where
  anchors = anchorsAt attachment
  start = wordStart style attachment
  segment = { from: attachment, to: end, stroke: strokeFor style slant.role }

-- | Every anchor of a slant at the point it attaches.
anchorsAt ∷ Point → Anchors
anchorsAt point =
  { left: point
  , right: point
  , attachments: [ point ]
  , marked: { first: point, last: point }
  }

-- | Where the word of a slant attached at the point starts: its steps
-- | along the slant, and the text gap, in whole normal steps, off it toward the
-- | upper right, b (4, -3).
wordStart ∷ Style → Point → Point
wordStart style attachment = displace attachment
  ( Offset
      { x: times modifierDimensions.run along <> times modifierDimensions.fall
          off
      , y: times modifierDimensions.fall along <> times
          (negate modifierDimensions.run)
          off
      }
  )
  where
  along = wordSteps style
  off = divideRoundingUp (offSlant style) modifierDimensions.length
