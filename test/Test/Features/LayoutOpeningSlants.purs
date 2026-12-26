-- | A steep opening arm shares the modifier slope, even when a true
-- | modifier's stroke reaches the arm's start.
module Test.Features.LayoutOpeningSlants (openingSlantsSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Lazy (force)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Diagram (Branch(..), Role(..))
import Domain.Fragment (Fragment)
import Domain.Geometry (Point, boxOf, fromInt)
import Domain.Primitive (Primitive(..), rightward)
import Features.Layout.Attachments (placedBranches)
import Features.Layout.LineDescenders (clearAcross)
import Features.Layout.ObjectCenter (relativeGroupShift)
import Features.Layout.Style (Style, StyleErrors, mkStyle, strokeFor)
import Features.Layout.TextBox (boxPolygon)
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Generators (at)
import Test.LayoutFixtures (fixtureSettings, referenceStyle)
import Test.Metrics (descendingMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

openingSlantsSpec ∷ Spec Unit
openingSlantsSpec = describe "steep opening arms and descenders" do
  it "does not move a branch for its paired arm when placing attachments"
    $ deferred \_ →
        map attachmentClear (force referenceStyle) `shouldEqual` Right true
  it "does not move a paired arm when centering a phrase's attachments"
    $ deferred \_ →
        map objectClear (force referenceStyle) `shouldEqual` Right true
  it "leaves the arm alone even if another slant ends at its apex"
    $ deferred \_ → lineClear unit `shouldEqual` Right true

attachmentClear ∷ Style → Boolean
attachmentClear style = placed true == [ fromInt 400 ] &&
  Array.any (_ > fromInt 400) (placed false)
  where
  placed paired = _.positions
    ( placedBranches style (const Secondary) clearance
        [ Tuple branch
            (armFragment style paired (at 0 0) (at 330 560) (at 330 (-560)))
        ]
    )
  branch = Slant { word: "on", role: Secondary, dependents: [] }
  clearance =
    { height: mempty
    , margin: fromInt 100
    , boxes: [ boxPolygon (boxOf (at 490 150) (at 550 350)) ]
    }

objectClear ∷ Style → Boolean
objectClear style = shifted true == mempty && shifted false > mempty
  where
  shifted paired = relativeGroupShift style (object paired) boxes
  words = boxFragment style (-100) (-400) 100 0
  body = boxFragment style 0 0 500 560
  object paired =
    { words
    , fragment: body { anchors = body.anchors { attachments = [ at 0 0 ] } }
    , branches:
        [ armFragment style paired (at 0 0) (at 330 560) (at 330 (-560)) ]
    }
  boxes = [ boxPolygon (boxOf (at 90 150) (at 150 350)) ]

lineClear ∷ Unit → Either String Boolean
lineClear _ = do
  style ← lmap show
    (mkStyle metrics fixtureSettings ∷ Either (Variant (StyleErrors ())) Style)
  clean ← lmap show (clear style true)
  moved ← lmap show (clear style false)
  pure (clean == mempty && moved > mempty)
  where
  metrics = descendingMetrics [ Tuple "g" { left: 0, right: 80, depth: 1800 } ]
  clear style paired = clearAcross style Primary mempty
    { fragment: words style, gaps: [] }
    { fragment: continued style paired, gaps: [] }
    mempty
  words style = (boxFragment style 0 0 700 0)
    { primitives =
        [ LabelPrimitive
            { text: "g"
            , start: at 620 (-400)
            , fontSize: fromInt 1600
            , direction: rightward
            }
        ]
    }
  continued style paired = fragment
    { primitives = Array.cons (stroke style origin apex) fragment.primitives }
    where
    origin = at 0 0
    apex = at 330 560
    fragment = armFragment style paired apex (at 660 1120) (at 660 0)

armFragment ∷ Style → Boolean → Point → Point → Point → Fragment
armFragment style paired apex lower upper = (boxFragment style 0 0 660 1120)
  { primitives = if paired then both else single }
  where
  single = [ stroke style apex lower ]
  both = Array.snoc single (stroke style apex upper)

stroke ∷ Style → Point → Point → Primitive
stroke style from to = SegmentPrimitive
  { from, to, stroke: strokeFor style Secondary }
