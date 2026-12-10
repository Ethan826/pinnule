-- | The port rule (P3-T02a ruling 8, R2-1): a synthetic line holding the
-- | word "ab" with a divider just after it (`Test.ConnectorClauses`),
-- | its port lengthened with no margin; the connector up from the port
-- | found crosses neither, and from a unit short of it crosses one, by
-- | the polygons of `Test.Overlap`, apart from layout's code.
module Test.Features.LayoutConnectorPort (layoutConnectorPortSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Lazy (force)
import Domain.Diagram (Role(..))
import Domain.Geometry (Offset(..), Point, boxOf, displace, fromInt)
import Domain.Primitive (rightward, strokeWidth)
import Features.Layout.Connector (lengthenToClearRay)
import Features.Layout.Style (sizeOf, strokeFor)
import Features.Layout.StrokePolygon (levelPolygon, uprightPolygon)
import Features.Layout.TextBox (boxPolygon, levelTextPolygon)
import Test.Generators (at)
import Test.ConnectorClauses (portLine)
import Test.Deferred (deferred)
import Test.DrawingShapes (meetFault, placedStroke, placedText)
import Test.LayoutFixtures (referenceStyle)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutConnectorPortSpec ∷ Spec Unit
layoutConnectorPortSpec = describe "Features.Layout.Connector, the port" do
  it "lengthens the port's line until its ray clears; a unit less crosses"
    $ deferred \_ → portRule unit
        `shouldEqual` Right { atPort: [], shorter: true, moved: true }
  it "lets only the port's own line touch its ray, not a box beside it"
    $ deferred \_ → ownLineOnly unit
        `shouldEqual` Right { ownLine: at 1000 0, beside: at 1253 0 }

-- | A port at (1000, 0) on a line from (0, 0), the line among the shapes
-- | it clears, and then with a box from (1000, -8) to (1200, 8) too,
-- | centered on the line's height and starting at the port, as a label
-- | or a stroke might stand there (review 4, F1): the port, unmoved past
-- | its own line, and moved past the box, to 1253: the box's greatest u
-- | above the line, 1200 + 3/4 of 8, and the connector's reach, 5/8 of
-- | its width of 75, rounded up to a whole unit.
ownLineOnly ∷ Unit → Either String { ownLine ∷ Point, beside ∷ Point }
ownLineOnly _ = do
  style ← force referenceStyle
  let
    line =
      { from: at 0 0, to: at 1000 0, stroke: strokeFor style Primary }
    box = boxPolygon (boxOf (at 1000 (-8)) (at 1200 8))
    width = strokeWidth (strokeFor style Connector)
    lengthened shapes = lengthenToClearRay { margin: fromInt 0, width }
      { port: line.to, lines: [ levelPolygon line ] }
      shapes
  pure
    { ownLine: lengthened [ levelPolygon line ]
    , beside: lengthened [ levelPolygon line, box ]
    }

portRule
  ∷ Unit
  → Either String { atPort ∷ Array String, shorter ∷ Boolean, moved ∷ Boolean }
portRule _ = do
  style ← force referenceStyle
  size ← lmap show (sizeOf style "ab")
  let
    beforeRule = portLine style
      { word: "ab", width: 2000, right: 0, depth: 0 }
      size
    width = strokeWidth (strokeFor style Connector)
    port = lengthenToClearRay { margin: fromInt 0, width }
      { port: beforeRule.line.to, lines: [ levelPolygon beforeRule.line ] }
      [ levelTextPolygon size beforeRule.start
      , uprightPolygon beforeRule.divider
      ]
    obstacles =
      [ placedText referenceMetrics
          { text: "ab"
          , start: beforeRule.start
          , fontSize: fromInt 1600
          , direction: rightward
          }
      , placedStroke beforeRule.divider
      ]
    upFrom point = placedStroke
      { from: point
      , to: displace point (Offset { x: fromInt (-30000), y: fromInt (-40000) })
      , stroke: strokeFor style Connector
      }
    crossings point = do
      obstacle ← obstacles
      meetFault " crosses " (upFrom point) obstacle
  pure
    { atPort: crossings port
    , shorter: not (Array.null (crossings (unitLeft port)))
    , moved: port /= beforeRule.line.to
    }

unitLeft ∷ Point → Point
unitLeft point = displace point (Offset { x: fromInt (-1), y: fromInt 0 })
