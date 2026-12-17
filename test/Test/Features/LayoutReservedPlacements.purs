-- | The placements that are not band fits respect a ray passing through
-- | them (P3-T02a ruling 3; the list in `Domain.Extent`'s header), each
-- | given a ray no Phase 2 construct makes yet:
-- |
-- | - a later leg, which moves down its principal, where u stays as it
-- |   was, so it is refused by name across a ray of the dependent before;
-- | - a conjunct placed before those placed, moved left until their
-- |   shapes clear its ray;
-- | - a branch attached after another, moved right until it clears the
-- |   other's ray.
-- |
-- | Each crossing is judged by the polygons of `Test.Overlap`, apart
-- | from layout's code.
module Test.Features.LayoutReservedPlacements
  ( layoutReservedPlacementsSpec
  , boxFragment
  , probeAt
  , connectorWidth
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Lazy (force)
import Data.Maybe (fromMaybe)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Branch(..), Role(..))
import Domain.Extent (CornerPoint)
import Domain.Fragment (Fragment, extentOfShapes, lower, shift, unconnected)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , boxOf
  , displace
  , divideRoundingDown
  , fromInt
  )
import Domain.Primitive (strokeWidth)
import Domain.Shear (Heading(..), Ray, rayFrom)
import Features.Layout.Attachments (placedBranches)
import Features.Layout.Branch (branchFragment)
import Features.Layout.Coordination (DepthRule(..), hungCoordination)
import Features.Layout.CoordinationRow (placedBefore, startedWith)
import Features.Layout.Lowering (PrepareConjunct, unlowered)
import Features.Layout.Failure (LayoutFailure, reservedCrossed)
import Features.Layout.Hanging (Hanging, hungSlant)
import Features.Layout.Leg (Support(..), legLength)
import Features.Layout.Style (Style, settingsOf, strokeFor)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Generators (at)
import Test.LayoutFixtures (referenceStyle)
import Test.Overlap (Polygon, interiorsMeet, partsPerUnit, strokeRectangle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutReservedPlacementsSpec ∷ Spec Unit
layoutReservedPlacementsSpec =
  describe "Features.Layout, placements that are not band fits, a ray" do
    it "refuses a later leg across a ray of the dependent before it"
      $ deferred \_ → legsAcross unit
          `shouldEqual` Right (Left (legRefused unit))
    it "moves a conjunct placed before others until they clear its ray"
      $ deferred \_ → (rowCrossings <$> rowPlaced unit) `shouldEqual` Right []
    it "moves a branch attached after another until it clears its ray"
      $ deferred \_ → (attachedCrossings <$> attached unit)
          `shouldEqual` Right []
    it "refuses conjuncts drawn across a ray of one of them"
      $ deferred \_ → conjunctsAcross unit
          `shouldEqual` Right (Left (conjunctsRefused unit))

conjunctsRefused ∷ Unit → LayoutFailure
conjunctsRefused _ = reservedCrossed
  { placement: "a conjunct lowered among the conjuncts" }

-- | "aa and bb" hung below all, "aa" with a ray from where it hangs, at
-- | 100 above its lower slant's start and 300 right. The ray starts
-- | above the dashed line and crosses it.
conjunctsAcross ∷ Unit → Either String (Either LayoutFailure Fragment)
conjunctsAcross _ = do
  style ← force referenceStyle
  pure (hungCoordination BelowAll (prepared style) style hanging coordination)
  where
  hanging = { attachment: at 0 0, role: Secondary, support: UnderWords Primary }
  coordination =
    { role: Secondary
    , joinerRole: Connector
    , first: slant "aa"
    , rest: NonEmptyArray.singleton { joiner: "and", branch: slant "bb" }
    }

-- | Each conjunct hung once where it is told, the first with its ray.
prepared ∷ Style → PrepareConjunct
prepared style index hanging branch =
  unlowered <<< withRay <<< movedTo style hanging.attachment
    <$> branchFragment style branch
  where
  ray = rayFrom Downward (connectorWidth style)
    (displace hanging.attachment (Offset { x: fromInt 300, y: fromInt (-100) }))
  withRay fragment
    | index == 0 = rayed ray fragment
    | otherwise = fragment

-- | The fragment with the ray as its one ray.
rayed ∷ Ray → Fragment → Fragment
rayed ray fragment = fragment { rays = [ ray ] }

legRefused ∷ Unit → LayoutFailure
legRefused _ = reservedCrossed { placement: "a leg below the dependents" }

-- | "quietly" with "near" and "far" hanging from it, "near" given a ray
-- | half a leg right of where it hangs: a u the later leg, which runs a
-- | leg's length left from the principal, covers at any depth.
legsAcross ∷ Unit → Either String (Either LayoutFailure Fragment)
legsAcross _ = do
  style ← force referenceStyle
  pure
    ( hungSlant (rayedHang style) style hanging
        { role: Secondary
        , word: "quietly"
        , dependents: [ slant "near", slant "far" ]
        }
    )
  where
  hanging = { attachment: at 0 0, role: Secondary, support: UnderWords Primary }

slant ∷ String → Branch
slant word = Slant { role: Secondary, word, dependents: [] }

-- | Each branch hung where it is told, "near" with its ray.
rayedHang ∷ Style → Hanging → Branch → Either LayoutFailure Fragment
rayedHang style hanging branch = withRay <$> placedAt <$> branchFragment style
  branch
  where
  placedAt = movedTo style hanging.attachment
  half = divideRoundingDown (legLength style Secondary) 2
  ray = rayFrom Downward (connectorWidth style)
    (displace hanging.attachment (Offset { x: half, y: fromInt 0 }))
  withRay fragment
    | isNear branch = rayed ray fragment
    | otherwise = fragment
  isNear (Slant hung) = hung.word == "near"
  isNear _ = false

movedTo ∷ Style → Point → Fragment → Fragment
movedTo style (Point point) fragment =
  lower (settingsOf style).bandHeight point.y (shift point.x fragment)

connectorWidth ∷ Style → Units
connectorWidth style = strokeWidth (strokeFor style Connector)

-- | A conjunct with a ray from (-500, 500) placed before one that lies
-- | from (0, 2000) to (1000, 3000), across the ray's u at the gap's
-- | width alone: where each then stands, and the ray's start.
rowPlaced ∷ Unit → Either String { probe ∷ Polygon, others ∷ Array Polygon }
rowPlaced _ = do
  style ← force referenceStyle
  let
    left = (boxFragment style (-1000) 0 0 500)
      { rays = [ rayFrom Downward (connectorWidth style) rayStart ] }
    right = boxFragment style 0 2000 1000 3000
    placed = placedBefore style (startedWith right) (fromInt 100) left
    first = NonEmptyArray.head placed.rows
    moved = displace rayStart (Offset { x: first.offset, y: fromInt 0 })
  pure
    { probe: probeAt style moved
    , others: Array.concatMap _.fragment.shapes (NonEmptyArray.tail placed.rows)
    }
  where
  rayStart = at (-500) 500

rowCrossings ∷ { probe ∷ Polygon, others ∷ Array Polygon } → Array String
rowCrossings { probe, others } =
  map show (Array.filter (interiorsMeet probe) others)

-- | A branch with a ray from (50, 400), then one lying from (-3000,
-- | 3000) to (3000, 3500), across the ray's u where the spacing alone
-- | would attach it.
attached ∷ Unit → Either String { probe ∷ Polygon, others ∷ Array Polygon }
attached _ = do
  style ← force referenceStyle
  let
    first = (boxFragment style 0 0 100 400)
      { rays = [ rayFrom Downward (connectorWidth style) rayStart ] }
    second = boxFragment style (-3000) 3000 3000 3500
    clearance =
      { height: (settingsOf style).bandHeight
      , margin: fromInt 100
      , boxes: []
      }
    placed = placedBranches style (const Secondary) clearance
      [ Tuple (slant "a") first, Tuple (slant "b") second ]
    position = fromMaybe (fromInt 0) (Array.head placed.positions)
    moved = displace rayStart (Offset { x: position, y: fromInt 0 })
  pure
    { probe: probeAt style moved
    , others: Array.concatMap _.shapes (Array.drop 1 placed.fragments)
    }
  where
  rayStart = at 50 400

-- | A connector from the point down the slant, far past every shape.
probeAt ∷ Style → Point → Polygon
probeAt style point = fromMaybe [] (strokeRectangle segment)
  where
  segment =
    { from: point
    , to: displace point (Offset { x: fromInt 33000, y: fromInt 56000 })
    , stroke: strokeFor style Connector
    }

attachedCrossings ∷ { probe ∷ Polygon, others ∷ Array Polygon } → Array String
attachedCrossings = rowCrossings

-- | A fragment that is one box, from (x0, y0) to (x1, y1), as a shape.
boxFragment ∷ Style → Int → Int → Int → Int → Fragment
boxFragment style x0 y0 x1 y1 = unconnected
  { bounds: boxOf (at x0 y0) (at x1 y1)
  , anchors:
      { left: at x0 y0
      , right: at x1 y0
      , attachments: [ at x0 y0 ]
      , marked: { first: at x0 y0, last: at x1 y0 }
      }
  , primitives: []
  , shapes: [ polygon ]
  , extent: extentOfShapes (settingsOf style).bandHeight [ polygon ]
  , junctions: []
  , crossings: []
  }
  where
  polygon = boxPolygon x0 y0 x1 y1

boxPolygon ∷ Int → Int → Int → Int → Array CornerPoint
boxPolygon x0 y0 x1 y1 =
  [ cornerParts x0 y0, cornerParts x1 y0, cornerParts x1 y1, cornerParts x0 y1 ]
  where
  cornerParts x y =
    { x: partsPerUnit * BigInt.fromInt x, y: partsPerUnit * BigInt.fromInt y }
