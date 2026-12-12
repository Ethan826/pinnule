-- | A modifier's slant (T03 rulings 1, 4 and 6). The slant runs from its
-- | attachment point on the line above along (3, 4); its word reads along
-- | it on its upper-right side, the text gap off it, so its descenders
-- | cross the slant as a level word's cross its line (T04b ruling 1). The
-- | word starts far enough along that its text box lies the hang gap
-- | below the center of the line it hangs from, and an em / 16 below the
-- | descenders of the words on that line (ruling 2); the slant runs on
-- | past the word by the slant extension, and at least as far as the
-- | caller asks (past its legs, `Features.Layout.Branch`).
-- |
-- | Successive slants are parallel, so the distance between two of them
-- | at right angles is 4/5 of the distance between their attachments.
-- | Each word lies between its own slant and the next, so the next slant
-- | attaches far enough along that its stroke clears the word's text box
-- | and the two text boxes do not overlap.
module Features.Layout.Slant
  ( SlantPlacement
  , slantDisplacement
  , slantAt
  , slantWord
  , lineFragment
  , wordFragment
  , wordBoxAt
  , wordPolygonAt
  , wordSteps
  , offSlant
  , dropBelowLine
  , attachmentSpacing
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Domain.Diagram (Role)
import Domain.Extent (TenthPoint, extentOf)
import Domain.Fragment (Anchors, Fragment, overlayAll, unconnected)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point
  , Units
  , displace
  , divideRoundingUp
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
import Features.Layout.Style
  ( Style
  , fontOf
  , settingsOf
  , sixteenthOfEm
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

-- | Where a slant hangs and what it makes room for: the point it attaches
-- | at, and the least length it runs, from the attachment.
type SlantPlacement = { attachment ∷ Point, reach ∷ Units }

-- | For a span of L units along the slant, k = ceil(L / 5) steps of
-- | (3, 4): a displacement of (3k, 4k), whose length 5k is at least L.
slantDisplacement ∷ Units → Offset
slantDisplacement span = Offset
  { x: times slopeRun steps, y: times slopeFall steps }
  where
  steps = divideRoundingUp span slopeLength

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
  wordEnd = times slopeLength (wordSteps style) <> size.advance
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

-- | The exact rectangle, in tenths, of the word of a slant attached at
-- | the point, before rounding and the angle allowance.
wordPolygonAt ∷ Style → Point → TextSize → Array TenthPoint
wordPolygonAt style attachment size =
  slantedTextPolygon size (wordStart style attachment)

-- | How many steps of (3, 4) along its slant a word starts: the least at
-- | which its text box lies the drop below the line it hangs from. With
-- | s = 5a along and the text gap g = 5b off,
-- | the start is a (3, 4) + b (4, -3), and the box's highest corner lies
-- | (4s - 3 (g + ascent)) / 5 below the line's center, which must be at
-- | least the drop t: a = ceil((5 t + 3 (g + ascent)) / 20). `mkStyle`
-- | ensures the hang gap clears half the line's width (T04b ruling 4), so
-- | the line's width plays no part here.
wordSteps ∷ Style → Units
wordSteps style = divideRoundingUp rise (slopeLength * slopeFall)
  where
  rise = times slopeLength (dropBelowLine style)
    <> times slopeRun (offSlant style <> (fontOf style).ascent)

-- | The text gap, rounded up to a whole number of fifths so that the
-- | label's start is a whole point.
offSlant ∷ Style → Units
offSlant style =
  times slopeLength (divideRoundingUp (settingsOf style).textGap slopeLength)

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

-- | How far below the center of the line a slant hangs from its word's
-- | text box must begin (T04b ruling 2), and a leg from it its top
-- | (P2-T02, review round 1, F4): at least the hang gap, and at least an
-- | em / 16 below the descenders of the words on that line, which stand
-- | the text gap above its center and reach descent - text gap below it.
dropBelowLine ∷ Style → Units
dropBelowLine style = max settings.hangGap
  (descent <> negateUnits settings.textGap <> sixteenthOfEm settings)
  where
  settings = settingsOf style
  descent = (fontOf style).descent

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
    { text: word, start, fontSize: settings.fontSize, direction: threeFour }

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
-- | along the slant, and the text gap, in whole fifths, off it toward the
-- | upper right, b (4, -3).
wordStart ∷ Style → Point → Point
wordStart style attachment = displace attachment
  ( Offset
      { x: times slopeRun along <> times slopeFall off
      , y: times slopeFall along <> times (negate slopeRun) off
      }
  )
  where
  along = wordSteps style
  off = divideRoundingUp (offSlant style) slopeLength
