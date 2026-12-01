-- | A modifier's slant (T03 rulings 1, 4 and 6). The slant runs from its
-- | attachment point on the line above along (3, 4); its word reads along
-- | it on its upper-right side, the text gap off it, so its descenders
-- | cross the slant as a level word's cross its line (T04b ruling 1). The
-- | word starts far enough along that its text box lies the hang gap
-- | below the centre of the line it hangs from, and an em / 16 below the
-- | descenders of the words on that line (ruling 2); the slant runs on
-- | past the word by the slant extension.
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
import Data.Either (Either)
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
  , negateUnits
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
import Domain.TextMetrics (Unmeasurable)
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  , strokeFor
  )
import Features.Layout.TextBox
  ( TextSize
  , slantedTextBox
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

-- | A slant and its word, with the attachment point at the origin, or the
-- | character of the word the font cannot measure.
slantFragment
  ∷ Style → { role ∷ Role, word ∷ String } → Either Unmeasurable Fragment
slantFragment style slant = slantWith <$> sizeOf style slant.word
  where
  slantWith size = overlayAll slantAnchors
    ( NonEmptyArray.cons' (lineFragment style (segmentFor size))
        [ wordFragment style steps size slant.word ]
    )
  steps = wordSteps style
  extension = (settingsOf style).slantExtension
  segmentFor size =
    { from: origin
    , to: displace origin
        (slantDisplacement (steps.along <> size.advance <> extension))
    , stroke: strokeFor style slant.role
    }

-- | How far after the previous slant's attachment a slant of this role
-- | attaches: at least the attachment gap; far enough that the two text
-- | boxes do not overlap, 4d/5 ≥ ascent + descent, since each word's box
-- | runs from descent below to ascent above the text gap off its own
-- | slant; and far enough that its stroke clears the whole of the
-- | previous word's text box, whose top lies the text gap (rounded to a
-- | fifth) plus the ascent off the previous slant,
-- | 4d/5 ≥ text gap + ascent + width / 2, that is
-- | 8d ≥ 10 (text gap + ascent) + 5 width, with no half unit rounded.
-- | The hang gap plays no part: both words hang the same drop below the
-- | line.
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
wordFragment ∷ Style → WordSteps → TextSize → String → Fragment
wordFragment style steps size word =
  { bounds: slantedTextBox size start
  , anchors: slantAnchors
  , primitives: [ LabelPrimitive label ]
  , extent: extentOf settings.bandHeight (slantedTextPolygon size start)
  }
  where
  settings = settingsOf style
  start = displace origin (Offset { x: steps.x, y: steps.y })
  label =
    { text: word, start, fontSize: settings.fontSize, direction: threeFour }

-- | The text gap, rounded up to a whole number of fifths so that the
-- | label's start is a whole point.
offSlant ∷ Style → Units
offSlant style =
  times slopeLength (divideRoundingUp (settingsOf style).textGap slopeLength)

-- | Where a slant's word starts: `along` the slant by s = 5a, and off it
-- | by the text gap g = 5b, toward the upper right; the start is
-- | a (3, 4) + b (4, -3). The text box's highest corner lies
-- | (4s - 3 (g + ascent)) / 5 below the centre of the line the slant
-- | hangs from, which must be at least the drop t:
-- | a = ceil((5 t + 3 (g + ascent)) / 20). `mkStyle` ensures the hang
-- | gap clears half the line's width (T04b ruling 4), so the line's
-- | width plays no part here.
wordSteps ∷ Style → WordSteps
wordSteps style =
  { along: times slopeLength alongSteps
  , x: times slopeRun alongSteps <> times slopeFall offSteps
  , y: times slopeFall alongSteps <> times (negate slopeRun) offSteps
  }
  where
  gap = offSlant style
  offSteps = divideRoundingUp gap slopeLength
  rise = times slopeLength (dropBelowLine style)
    <> times slopeRun (gap <> (fontOf style).ascent)
  alongSteps = divideRoundingUp rise (slopeLength * slopeFall)

-- | How far below the centre of the line a slant hangs from its word's
-- | text box must begin (T04b ruling 2): at least the hang gap, and at
-- | least an em / 16 below the descenders of the words on that line,
-- | which stand the text gap above its centre and reach
-- | descent - text gap below it.
dropBelowLine ∷ Style → Units
dropBelowLine style = max settings.hangGap
  (descent <> negateUnits settings.textGap <> sixteenthOfEm settings)
  where
  settings = settingsOf style
  descent = (fontOf style).descent
