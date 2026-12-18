-- | A prepositional phrase's line (notation reference 2.8, owner ruling
-- | R6): the preposition's slant from its attachment and the horizontal
-- | that leaves it at the junction. Where the slant ends at the junction
-- | the two are drawn as one line turning there, a mitered corner with no
-- | stub and no notch (`Domain.Primitive`, `Corner`), and its extent is
-- | that of the slant's stroke, the horizontal's and the mitered join
-- | between them (`Features.Layout.StrokePolygon`, `levelJoinPolygon`).
-- | Where the slant runs on past the junction, the horizontal leaves it
-- | as a stroke of its own, its left end inside the slant's stroke.
module Features.Layout.PhraseLine
  ( Line
  , lineFragments
  , slantExtent
  , slantShapes
  , stepsFrom
  , stepsPast
  , tailSteps
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Domain.Diagram (Role)
import Domain.Extent (CornerPoint, Extent, extentOf)
import Domain.Fragment (Anchors, Fragment, extentOfShapes, unconnected)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , divideRoundingUp
  , times
  )
import Domain.Primitive (Primitive(..), cornerBounds, segmentBounds)
import Features.Layout.Hanging (pastLeg)
import Features.Layout.StrokeJoin (levelJoinPolygon)
import Features.Layout.StrokePolygon
  ( levelPolygon
  , slantPolygon
  )
import Features.Layout.Style
  ( MarkLength(..)
  , Style
  , extensionOf
  , hundredths
  , markLength
  , settingsOf
  , strokeFor
  , tallLetterOf
  )

-- | Where the slant attaches, where the horizontal leaves it, where the
-- | slant ends, the same point unless it runs on, and where the
-- | horizontal ends.
type Line =
  { attachment ∷ Point, junction ∷ Point, slantEnd ∷ Point, end ∷ Point }

-- | Upright depth past the center of the object's line (G2c ruling 1).
tailDepth ∷ MarkLength
tailDepth = HundredthsOfTallLetter 65

-- | The slant turning into the horizontal at the junction, or, when the
-- | slant runs on, the slant and the horizontal leaving it, in the role
-- | given.
lineFragments ∷ Style → Role → Line → Array Fragment
lineFragments style role line =
  if line.slantEnd == line.junction then [ corner ] else [ slant, level ]
  where
  slant = slantFragment style role line.attachment line.slantEnd
  level = levelFragment style role line.junction line.end
  corner = cornerFragment style role line

-- | The extent of the slant's stroke, with the join at the junction when
-- | the slant turns there.
slantExtent ∷ Style → Role → Line → Extent
slantExtent style role line =
  extentOfShapes (settingsOf style).bandHeight (slantShapes style role line)

-- | The point `steps` steps along the slant down from the attachment.
stepsFrom ∷ Point → Units → Point
stepsFrom attachment steps = displace attachment offset
  where
  offset = Offset
    { x: times modifierDimensions.run steps
    , y: times modifierDimensions.fall steps
    }

-- | The least whole number of steps that run the
-- | slant extension past a leg leaving `steps` down the slant.
stepsPast ∷ Style → Units → Units
stepsPast style steps = divideRoundingUp
  (pastLeg (extensionOf style) steps)
  modifierDimensions.length

-- | The least number of whole steps reaching the specified upright depth.
tailSteps ∷ Style → Units
tailSteps style = divideRoundingUp
  (markLength (tallLetterOf style) tailDepth)
  (hundredths * modifierDimensions.fall)

-- | The slant's stroke, with the join at the junction when the slant
-- | turns there.
slantShapes ∷ Style → Role → Line → Array (Array CornerPoint)
slantShapes style role line =
  if line.slantEnd == line.junction then [ stroke, join ] else [ stroke ]
  where
  width = strokeFor style role
  stroke =
    slantPolygon { from: line.attachment, to: line.slantEnd, stroke: width }
  join = levelJoinPolygon line.junction width

-- | The slant's stroke alone, from its attachment to its end.
slantFragment ∷ Style → Role → Point → Point → Fragment
slantFragment style role attachment end = unconnected
  { bounds: segmentBounds segment
  , anchors: levelAnchors attachment attachment
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  segment = { from: attachment, to: end, stroke: strokeFor style role }
  polygon = slantPolygon segment

-- | The slant from the attachment to the junction turning into the
-- | horizontal to the end, as one line, its own extent.
cornerFragment ∷ Style → Role → Line → Fragment
cornerFragment style role line = unconnected
  { bounds: cornerBounds corner
  , anchors: levelAnchors line.junction line.end
  , primitives: [ CornerPrimitive corner ]
  , shapes
  , extent: extentOfShapes (settingsOf style).bandHeight shapes
  , junctions: []
  , crossings: []
  }
  where
  stroke = strokeFor style role
  corner =
    { from: line.attachment, corner: line.junction, to: line.end, stroke }
  level = { from: line.junction, to: line.end, stroke }
  shapes = slantShapes style role line <> [ levelPolygon level ]

-- | The horizontal from the junction to the end of the object's stretch,
-- | its own stroke and its own extent.
levelFragment ∷ Style → Role → Point → Point → Fragment
levelFragment style role junction end = unconnected
  { bounds: segmentBounds segment
  , anchors: levelAnchors junction end
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  segment = { from: junction, to: end, stroke: strokeFor style role }
  polygon = levelPolygon segment

-- | Anchors running from the first point to the second, with nothing
-- | attached.
levelAnchors ∷ Point → Point → Anchors
levelAnchors left right =
  { left, right, attachments: [], marked: { first: left, last: right } }
