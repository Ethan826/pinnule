-- | A modifier's slant (T03 rulings 1, 4 and 6). The slant runs from its
-- | attachment point on the line above along (3, 4); its word reads along
-- | it on its upper-right side, the text gap off it. The word starts far
-- | enough along that its text box clears the line it hangs from by the
-- | text gap, and the slant runs on past the word by the slant extension.
-- |
-- | Successive slants are parallel, so the distance between two of them
-- | at right angles is 4/5 of the distance between their attachments.
-- | Each word lies between its own slant and the next, so the next slant
-- | attaches far enough along that its stroke clears the word's text box
-- | and the two text boxes do not overlap.
module Features.Layout.Slant
  ( slantDisplacement
  , slantFragment
  , attachmentSpacing
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Domain.Diagram (Role)
import Domain.Extent (extentOf)
import Domain.Fragment (Anchors, Fragment, overlayAll)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , divideRoundingUp
  , fromInt
  , times
  )
import Domain.Primitive
  ( Primitive(..)
  , Segment
  , segmentBounds
  , strokeWidth
  , threeFour
  )
import Features.Layout.StrokePolygon (slantPolygon)
import Features.Layout.Style (Style, settingsOf, sizeOf, strokeFor)
import Features.Layout.TextBox
  ( slantedTextBox
  , slantedTextPolygon
  , slopeFall
  , slopeLength
  , slopeRun
  )

-- | How far along the slant its word starts, and that start as an offset
-- | from the attachment point.
type WordSteps = { along ∷ Units, x ∷ Units, y ∷ Units }

-- | Where a slant attaches, in its own coordinates.
origin ∷ Point
origin = Point { x: fromInt 0, y: fromInt 0 }

slantAnchors ∷ Anchors
slantAnchors =
  { left: origin
  , right: origin
  , attachments: [ origin ]
  , marked: { first: origin, last: origin }
  }

-- | For a span of L units along the slant, k = ceil(L / 5) steps of
-- | (3, 4): a displacement of (3k, 4k), whose length 5k is at least L.
slantDisplacement ∷ Units → Offset
slantDisplacement span = Offset
  { x: times slopeRun steps, y: times slopeFall steps }
  where
  steps = divideRoundingUp span slopeLength

-- | A slant and its word, with the attachment point at the origin.
slantFragment ∷ Style → { role ∷ Role, word ∷ String } → Fragment
slantFragment style slant = overlayAll slantAnchors
  ( NonEmptyArray.cons' (lineFragment style segment)
      [ wordFragment style steps slant.word ]
  )
  where
  steps = wordSteps style
  advance = (sizeOf style slant.word).advance
  extension = (settingsOf style).slantExtension
  span = steps.along <> advance <> extension
  segment =
    { from: origin
    , to: displace origin (slantDisplacement span)
    , stroke: strokeFor style slant.role
    }

-- | How far after the previous slant's attachment a slant of this role
-- | attaches: at least the attachment gap; far enough that the two text
-- | boxes do not overlap, 4d/5 ≥ ascent + descent; and far enough that
-- | its stroke clears the previous word's text box,
-- | 4d/5 ≥ text gap + ascent + width / 2, that is
-- | 8d ≥ 10 (text gap + ascent) + 5 width, with no half unit rounded.
attachmentSpacing ∷ Style → Role → Units
attachmentSpacing style role = max settings.attachmentGap
  (max textSpacing strokeSpacing)
  where
  settings = settingsOf style
  font = fontOf style
  width = strokeWidth (strokeFor style role)
  textSpacing = divideRoundingUp
    (times slopeLength (font.ascent <> font.descent))
    slopeFall
  reach = offSlant style <> font.ascent
  strokeSpacing = divideRoundingUp
    (times (2 * slopeLength) reach <> times slopeLength width)
    (2 * slopeFall)

lineFragment ∷ Style → Segment → Fragment
lineFragment style segment =
  { bounds: segmentBounds segment
  , anchors: slantAnchors
  , primitives: [ SegmentPrimitive segment ]
  , extent: extentOf (settingsOf style).bandHeight (slantPolygon segment)
  }

-- | The word along the slant, starting where `wordSteps` puts it.
wordFragment ∷ Style → WordSteps → String → Fragment
wordFragment style steps word =
  { bounds: slantedTextBox size start
  , anchors: slantAnchors
  , primitives: [ LabelPrimitive label ]
  , extent: extentOf settings.bandHeight (slantedTextPolygon size start)
  }
  where
  settings = settingsOf style
  start = displace origin (Offset { x: steps.x, y: steps.y })
  size = sizeOf style word
  label =
    { text: word, start, fontSize: settings.fontSize, direction: threeFour }

-- | The font's rise above and fall below a baseline, whatever the text.
fontOf ∷ Style → { ascent ∷ Units, descent ∷ Units }
fontOf style = { ascent: size.ascent, descent: size.descent }
  where
  size = sizeOf style ""

-- | The text gap, rounded up to a whole number of fifths so that the
-- | label's start is a whole point.
offSlant ∷ Style → Units
offSlant style =
  times slopeLength (divideRoundingUp (settingsOf style).textGap slopeLength)

-- | Where a slant's word starts: `along` the slant by s = 5a, and off it
-- | by the text gap g = 5b, toward the upper right; the start is
-- | a (3, 4) + b (4, -3). The text box's highest corner lies
-- | (4s - 3 (g + ascent)) / 5 below the line, which must be at least the
-- | text gap t: a = ceil((5 t + 3 (g + ascent)) / 20). `mkStyle` ensures
-- | t clears half the line's width (R1), so the line's width plays no
-- | part here.
wordSteps ∷ Style → WordSteps
wordSteps style =
  { along: times slopeLength alongSteps
  , x: times slopeRun alongSteps <> times slopeFall offSteps
  , y: times slopeFall alongSteps <> times (negate slopeRun) offSteps
  }
  where
  gap = offSlant style
  offSteps = divideRoundingUp gap slopeLength
  rise = times slopeLength (settingsOf style).textGap
    <> times slopeRun (gap <> (fontOf style).ascent)
  alongSteps = divideRoundingUp rise (slopeLength * slopeFall)
