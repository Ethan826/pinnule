-- | The dividers between the slots of a line, each a fragment standing at
-- | x = 0 on the line at the height given, its polygon its extent, so
-- | that what is fitted beside it clears its stroke in every band
-- | (`Features.Layout.Line`). The subject–predicate divider crosses the
-- | line, rising and descending; the direct-object divider rises from it
-- | and does not descend (notation reference 2.2, 2.3).
-- |
-- | The complement divider stands on the line and leans back, up and to
-- | the left, toward what the complement belongs to (reference 2.4, HL p.
-- | 51: it "slants toward the subject"). G2b rulings 1 and 2 set the
-- | slope and the heights. Heights start at the adjoining edge, and the
-- | complement tick rounds to the nearest whole step.
module Features.Layout.Dividers
  ( Standing
  , dividerFragment
  ) where

import Prelude

import Domain.Slope (tickDimensions, cornerScale, complementTick)

import Domain.Diagram (Divider(..), Role)
import Domain.Extent (CornerPoint, extentOf)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry
  ( Point(..)
  , Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , negateUnits
  , times
  )
import Domain.Primitive (Segment, segmentBounds)
import Domain.Primitive (Primitive(..)) as Primitive
import Features.Layout.DividerStart (subjectDividerDepth)
import Features.Layout.StrokePolygon (slantPolygonWith, uprightPolygon)
import Features.Layout.Settings (hundredths, markLength, tickRise)
import Features.Layout.Style
  ( Style
  , halfStroke
  , settingsOf
  , strokeFor
  , tallLetterOf
  )

-- | A divider and the height of the line it stands on.
type Standing = { divider ∷ Divider, height ∷ Units, lineRole ∷ Role }

-- | The divider standing on its line at x = 0.
dividerFragment ∷ Style → Standing → Fragment
dividerFragment style standing = case standing.divider of
  SubjectPredicate role → upright role subjectTop subjectBottom
  DirectObject role → upright role (fromInt 0) objectTop
  Complement role → leaningFragment style role standing.height
    (tickRise tallLetter edge settings.complementDividerRise)
  where
  settings = settingsOf style
  tallLetter = tallLetterOf style
  edge = halfStroke style standing.lineRole
  fromEdge length = edge <> divideRoundingUp (markLength tallLetter length)
    hundredths
  subjectTop = negateUnits (fromEdge settings.subjectDividerRise)
  subjectBottom = subjectDividerDepth style standing.lineRole
  objectTop = negateUnits (fromEdge settings.objectDividerRise)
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
-- | left along its slope, rising the whole lattice steps given.
leaningFragment ∷ Style → Role → Units → Units → Fragment
leaningFragment style role height rise =
  strokeFragment style height (slantPolygonWith cornerScale complementTick)
    segment
  where
  steps = divideRoundingDown rise tickDimensions.fall
  segment =
    { from: Point { x: fromInt 0, y: height }
    , to: Point
        { x: negateUnits (times tickDimensions.run steps)
        , y: height <> negateUnits (times tickDimensions.fall steps)
        }
    , stroke: strokeFor style role
    }

-- | The stroke as a fragment anchored at x = 0 on the line, its polygon
-- | the one given for its direction.
strokeFragment
  ∷ Style → Units → (Segment → Array CornerPoint) → Segment → Fragment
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
