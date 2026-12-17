-- | Regression tests of the connector oracle (`Test.RelativeConnectors`,
-- | over `Test.ConnectorChecks`) at a raised port (P3-T02c ruling 5): a
-- | relative adverb's solid slant continuing the connector in a straight
-- | line from the port, butt cap to butt cap, shares an edge and passes;
-- | a stroke leaving the port at an angle, and a collinear slant that
-- | runs on past the port into the connector, each fail.
module Test.ConnectorJoints (connectorJointsSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Domain.Diagram (Role(..))
import Domain.Geometry (Point, boxOf)
import Domain.Primitive (Drawing, Primitive(..), Stroke)
import Features.Layout.Style (strokeFor)
import Test.Deferred (deferred)
import Test.Generators (at)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.RelativeConnectors (connectorFaultsOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

connectorJointsSpec ∷ Spec Unit
connectorJointsSpec = describe "the connector oracle at a raised port" do
  it "passes a slant continuing the connector in a straight line"
    $ deferred \_ → faultsWith \strokes →
        faultsOf (joint strokes port (at 3970 6040)) `shouldEqual` []
  it "fails a stroke leaving the port at an angle" $ deferred \_ →
    faultsWith \strokes →
      Array.null (faultsOf (joint strokes port (at 4330 2810)))
        `shouldEqual` false
  it "fails a slant running on past the port into the connector"
    $ deferred \_ → faultsWith \strokes →
        Array.null (faultsOf (joint strokes (at 2485 3520) (at 3970 6040)))
          `shouldEqual` false
  where
  port = at 2650 3800
  faultsOf = connectorFaultsOf referenceMetrics
  faultsWith check = either fail check
    (strokesOf <$> checkedStyle fixtureSettings)
  strokesOf style =
    { connector: strokeFor style Connector, slant: strokeFor style Secondary }

-- | A connector along (33, 56) from (1000, 1000) to the port at (2650,
-- | 3800), and a solid stroke from the point given to the end given,
-- | along a direction of whole length, so that its polygon is exact.
joint
  ∷ { connector ∷ Stroke, slant ∷ Stroke } → Point → Point → Drawing
joint strokes from to =
  { bounds: boxOf (at 0 0) (at 8000 8000)
  , primitives:
      [ SegmentPrimitive
          { from: at 1000 1000, to: at 2650 3800, stroke: strokes.connector }
      , SegmentPrimitive { from, to, stroke: strokes.slant }
      ]
  }
