-- | The dividers between the slots of a line, each a fragment standing at
-- | x = 0 on the line at the height given, its polygon its extent, so
-- | that what is fitted beside it clears its stroke in every band
-- | (`Features.Layout.Line`). The subject–predicate divider crosses the
-- | line, rising and descending; the direct-object divider rises from it
-- | and does not descend (notation reference 2.2, 2.3).
-- |
-- | The complement divider stands on the line and leans back, up and to
-- | the left, toward what the complement belongs to (reference 2.4, HL p.
-- | 51: it "slants toward the subject"). No source gives its slope or its
-- | length: it runs along (-3, -4), the slants' direction reversed, and
-- | rises the object divider's rise rounded down to the 4-unit lattice,
-- | so that its top is a whole point (P3-T01 ruling 3, the owner's, with
-- | no published source; `complementDividerRise`). The style refuses
-- | settings whose rounded rise would not show (correction 2, F1).
module Features.Layout.Dividers
  ( Standing
  , dividerFragment
  ) where

import Prelude

import Domain.Diagram (Divider(..), Role)
import Domain.Extent (TenthPoint, extentOf)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingDown
  , fromInt
  , negateUnits
  , times
  )
import Domain.Primitive (Segment, segmentBounds)
import Domain.Primitive (Primitive(..)) as Primitive
import Features.Layout.StrokePolygon (slantPolygon, uprightPolygon)
import Features.Layout.Settings (complementDividerRise)
import Features.Layout.Style (Style, settingsOf, strokeFor)
import Features.Layout.TextBox (slopeFall, slopeRun)

-- | A divider and the height of the line it stands on.
type Standing = { divider ∷ Divider, height ∷ Units }

-- | The divider standing on its line at x = 0.
dividerFragment ∷ Style → Standing → Fragment
dividerFragment style standing = case standing.divider of
  SubjectPredicate role → upright role subjectTop settings.subjectDividerDrop
  DirectObject role → upright role (fromInt 0) objectTop
  Complement role → leaningFragment style role standing.height
    (complementDividerRise settings)
  where
  settings = settingsOf style
  subjectTop = negateUnits settings.subjectDividerRise
  objectTop = negateUnits settings.objectDividerRise
  upright role fromY toY = uprightFragment style role standing.height
    { from: fromY, to: toY }

-- | An upright stroke at x = 0 on the line at the height given, from and
-- | to the heights given from the line.
uprightFragment
  ∷ Style → Role → Units → { from ∷ Units, to ∷ Units } → Fragment
uprightFragment style role height ends =
  strokeFragment style height uprightPolygon segment
  where
  segment =
    { from: Point { x: fromInt 0, y: height <> ends.from }
    , to: Point { x: fromInt 0, y: height <> ends.to }
    , stroke: strokeFor style role
    }

-- | A stroke from x = 0 on the line at the height given, up and to the
-- | left along (-3, -4), rising the rise given, a whole number of steps
-- | of (3, 4).
leaningFragment ∷ Style → Role → Units → Units → Fragment
leaningFragment style role height rise =
  strokeFragment style height slantPolygon segment
  where
  steps = divideRoundingDown rise slopeFall
  segment =
    { from: Point { x: fromInt 0, y: height }
    , to: Point
        { x: negateUnits (times slopeRun steps)
        , y: height <> negateUnits (times slopeFall steps)
        }
    , stroke: strokeFor style role
    }

-- | The stroke as a fragment anchored at x = 0 on the line, its polygon
-- | the one given for its direction.
strokeFragment
  ∷ Style → Units → (Segment → Array TenthPoint) → Segment → Fragment
strokeFragment style height polygonOf segment = unconnected
  { bounds: segmentBounds segment
  , anchors:
      { left: origin
      , right: origin
      , attachments: []
      , marked: { first: origin, last: origin }
      }
  , primitives: [ Primitive.SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  polygon = polygonOf segment
  origin = Point { x: fromInt 0, y: height }
