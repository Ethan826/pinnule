-- | The first adverb of a whole phrase hung a number m of steps of
-- | across the preposition's slant at the junction, at right angles
-- | to the slants (notation reference 2.8, HL p. 33, owner rulings R1 and
-- | R6), and the shapes drawn near its word, which its offset is decided
-- | against (`Features.Layout.AdverbOffset`). At m = 0 its slant starts
-- | at the junction itself and no connector is drawn; otherwise the
-- | connector, the shortest stroke from the junction to its slant, joins
-- | them, drawn in the role of the preposition's slant.
module Features.Layout.AdverbPlacing
  ( Placing
  , hungAt
  , topAt
  , nearShapes
  , standingShapes
  , slantShapeOf
  , marginOf
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Either (Either)
import Domain.Diagram (Branch, Role)
import Domain.Extent (CornerPoint, extentOf)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , negateUnits
  , times
  )
import Domain.Primitive (Primitive(..), segmentBounds)
import Domain.Shear (ShelfInterval)
import Features.Layout.Failure (LayoutFailure, Unplaceable)
import Features.Layout.Hanging (HangBranch, Principal)
import Features.Layout.Leg (Support(..))
import Features.Layout.PhraseLine (Line)
import Features.Layout.Slant (SlantWord(..), wordPolygonAt)
import Features.Layout.StrokeJoin (levelJoinPolygon)
import Features.Layout.StrokePolygon
  ( acrossPolygon
  , levelPolygon
  , slantPolygon
  )
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import Features.Layout.TextBox
  ( TextSize
  , angleAllowance
  )

-- | What the first adverb's offset is decided from: how to hang it, the
-- | preposition's slant, the junction, the phrase's line as drawn with
-- | the fragments given hung below the junction and the adverbs after
-- | them, whether the slant runs on, the adverb and its word's size, the
-- | names a failure gives, and the descender boxes, in corner parts, of the
-- | object's words on the horizontal, standing where the object is drawn
-- | with the fragments given hung (P2-T04d ruling 4), whether the
-- | object stands still whatever hangs, so that those boxes do too, and
-- | the shelf of the preposition's own adverbs, which the adverb's shelf
-- | keeps apart from (review 4, F4).
type Placing =
  { hang ∷ HangBranch
  , style ∷ Style
  , principal ∷ Principal
  , junction ∷ Point
  , lineFor ∷ Array Fragment → Either LayoutFailure Line
  , continued ∷ Boolean
  , adverb ∷ Branch
  , size ∷ TextSize
  , names ∷ Unplaceable
  , boxesFor ∷ Array Fragment → Either LayoutFailure (Array (Array CornerPoint))
  , objectStill ∷ Boolean
  , besideShelf ∷ Array ShelfInterval
  }

-- | The adverb hung `steps` steps off, after its connector if it has one.
hungAt ∷ Placing → Units → Either LayoutFailure (Array Fragment)
hungAt placing steps = withConnector <$> placing.hang hanging placing.adverb
  where
  role = placing.principal.hanging.role
  top = topAt placing.junction steps
  hanging = { attachment: top, role, support: UnderLeg }
  connector = connectorFragment placing.style role placing.junction top
  withConnector fragment =
    if top == placing.junction then [ fragment ] else [ connector, fragment ]

-- | The top of the adverb's slant, `steps` steps across the slant from the
-- | junction.
topAt ∷ Point → Units → Point
topAt junction steps = displace junction offset
  where
  offset = Offset
    { x: negateUnits (times modifierDimensions.fall steps)
    , y: times modifierDimensions.run steps
    }

-- | The preposition's slant to where it ends, the corner when it turns at
-- | the junction, the horizontal to its end, the connector to `top` and
-- | the preposition's word.
nearShapes ∷ Placing → Point → Line → Array (Array CornerPoint)
nearShapes placing top line =
  Array.cons (slantShapeOf placing line) (standingShapes placing line)
    <> connector
  where
  at = placing.junction
  stroke = strokeFor placing.style placing.principal.hanging.role
  connector = if top == at then [] else [ connectorPolygon ]
  connectorPolygon = acrossPolygon { from: at, to: top, stroke }

-- | The horizontal, the preposition's word and the corner when the slant
-- | turns at the junction: shapes whose heights no offset changes.
standingShapes ∷ Placing → Line → Array (Array CornerPoint)
standingShapes placing line =
  [ levelPolygon { from: at, to: line.end, stroke }
  , wordPolygonAt placing.style PrepositionWord hanging placing.principal.size
  ] <> corner
  where
  hanging = placing.principal.hanging
  at = placing.junction
  stroke = strokeFor placing.style hanging.role
  turns = line.slantEnd == at
  corner = if turns then [ levelJoinPolygon at stroke ] else []

-- | The preposition's slant, from its attachment to where it ends.
slantShapeOf ∷ Placing → Line → Array CornerPoint
slantShapeOf placing line =
  slantPolygon { from: hanging.attachment, to: line.slantEnd, stroke }
  where
  hanging = placing.principal.hanging
  stroke = strokeFor placing.style hanging.role

-- | An em / 16 plus the adverb's word's angle allowance.
marginOf ∷ Placing → Units
marginOf placing =
  sixteenthOfEm (settingsOf placing.style) <> angleAllowance placing.size

-- | The connector from the junction to the top of the adverb's slant,
-- | across the slant, drawn in the preposition's role.
connectorFragment ∷ Style → Role → Point → Point → Fragment
connectorFragment style role junction top = unconnected
  { bounds: segmentBounds segment
  , anchors:
      { left: top
      , right: junction
      , attachments: [ top ]
      , marked: { first: top, last: junction }
      }
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  segment = { from: junction, to: top, stroke: strokeFor style role }
  polygon = acrossPolygon segment
