-- | The whole-phrase figure in Key p. 43 s. 8 and p. 49 s. 12,
-- | and Higher Lessons p. 33 (G4a rulings 1–4, 7 and 11).
module Features.Layout.AdverbPlacing
  ( Figure
  , figureAt
  , measuredFigure
  , firstDepth
  , figureLeftSteps
  , receivingInset
  , depthStep
  ) where

import Prelude

import Domain.Diagram (Role)
import Data.Array as Array
import Data.Maybe (maybe')
import Domain.Extent (CornerPoint, noExtent, rectangleExtent)
import Domain.Fragment (Fragment, extentOfShapes, unconnected)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , negateUnits
  , times
  )
import Domain.Primitive (Primitive(..), Segment, segmentBounds)
import Domain.Slope (cornerScale, dimensions, modifierDimensions, phraseFigure)
import Features.Layout.StrokePolygon (risingPolygonWith, uprightPolygon)
import Features.Layout.Style
  ( Style
  , hundredths
  , settingsOf
  , strokeFor
  , tallLetterOf
  )

type Figure =
  { meeting ∷ Point
  , landing ∷ Point
  , upright ∷ Fragment
  , rising ∷ Fragment
  }

-- | G4a ruling 1: 0.30 T to the left and 1.85 T down, rounded
-- | independently to the nearest lattice step, a tie upward.
horizontalHundredths ∷ Int
horizontalHundredths = 30

depthHundredths ∷ Int
depthHundredths = 185

receivingHundredths ∷ Int
receivingHundredths = 70

depthStep ∷ Int
depthStep = (dimensions phraseFigure).fall

-- | G4a rulings 8 and 10: the receiving line continues 0.7 T past
-- | the landing, and the first object modifier leaves after that inset.
receivingInset ∷ Style → Units
receivingInset style = divideRoundingUp
  (times receivingHundredths (tallLetterOf style))
  hundredths

firstDepth ∷ Style → Units
firstDepth style = times depthStep
  (nearestSteps style depthHundredths depthStep)

figureAt ∷ Style → Role → Point → Units → Figure
figureAt style role junction depth =
  { meeting, landing, upright, rising }
  where
  { meeting, start, landing } = figurePoints style junction depth
  stroke = strokeFor style role
  first = { from: start, to: meeting, stroke }
  second = { from: meeting, to: landing, stroke }
  upright = sideFragment first (uprightPolygon first)
  rising = sideFragment second
    (risingPolygonWith cornerScale phraseFigure second)

-- | The upright meets the preposition this many modifier steps above
-- | the corner, so the preposition's own adverbs must finish above it.
figureLeftSteps ∷ Style → Units
figureLeftSteps style = nearestSteps style horizontalHundredths
  modifierDimensions.run

-- | Only the figure that the depth search chooses needs band extents.
measuredFigure ∷ Style → Figure → Figure
measuredFigure style figure = figure
  { upright = measuredUpright figure.upright, rising = measured figure.rising }
  where
  height = (settingsOf style).bandHeight
  measured fragment = fragment
    { extent = extentOfShapes height fragment.shapes }
  measuredUpright fragment = maybe' (\_ → measured fragment) withExtent extent
    where
    withExtent found = fragment { extent = found }
    extent = do
      polygon ← Array.head fragment.shapes
      first ← Array.head polygon
      opposite ← Array.index polygon 2
      pure (rectangleExtent height first opposite)

figurePoints
  ∷ Style
  → Point
  → Units
  → { meeting ∷ Point, start ∷ Point, landing ∷ Point }
figurePoints style junction depth = { meeting, start, landing }
  where
  leftSteps = figureLeftSteps style
  left = negateUnits (times modifierDimensions.run leftSteps)
  above = negateUnits (times modifierDimensions.fall leftSteps)
  meeting = displace junction (Offset { x: left, y: depth })
  start = displace junction (Offset { x: left, y: above })
  reach = times (dimensions phraseFigure).run
    (divideRoundingDown depth depthStep)
  landing = displace junction (Offset { x: left <> reach, y: mempty })

nearestSteps ∷ Style → Int → Int → Units
nearestSteps style proportion lattice = divideRoundingDown numerator denominator
  where
  denominator = hundredths * lattice
  numerator = times proportion (tallLetterOf style) <> fromInt (denominator / 2)

sideFragment ∷ Segment → Array CornerPoint → Fragment
sideFragment segment polygon = unconnected
  { bounds: segmentBounds segment
  , anchors:
      { left: segment.from
      , right: segment.to
      , attachments: []
      , marked: { first: segment.from, last: segment.to }
      }
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: noExtent
  , junctions: []
  , crossings: []
  }
