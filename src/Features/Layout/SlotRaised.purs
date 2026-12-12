-- | A relative adverb's slant (P3-T02c ruling 5; HL 60.12, p. 106, owner
-- | ruling 2026-12-09): "The line representing where is made up of two
-- | parts", a solid slant standing above its clause's line, its foot on
-- | the verb's line, and the dotted connector continuing it straight on
-- | to the antecedent. The slant leans along (-3, -4) from its foot, in
-- | the modifier stroke, its word on its upper-right side the text gap
-- | off it, starting at the slant's top; it is as long as the least the
-- | style sets (the slant extension, until the owner fixes it from the
-- | previews) or as its word needs to stand the text gap above the line,
-- | whichever is more, in whole steps of (3, 4). The verb's words start
-- | the text gap after the slant and its word. The line places the foot
-- | (`Features.Layout.Line`) no nearer than `Features.Layout.RaisedFloor`
-- | allows; once
-- | the clause is measured, the port's ray sits on the slant and the
-- | slant and word count in the extent (`raisedPorted`). These are the
-- | design's port rule adapted, with no published source of their own.
module Features.Layout.SlotRaised
  ( raisedFor
  , raisedPorted
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (maximum)
import Data.Maybe (fromMaybe)
import Domain.Diagram (Port(..), Role(..))
import Domain.Extent (merge, noExtent)
import Domain.Fragment (Fragment, extentOfShapes, overlayAll, shift)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , divideRoundingUp
  , fromBigInt
  , fromInt
  , negateUnits
  , times
  , toBigInt
  )
import Domain.Primitive (Primitive(..), Segment)
import Domain.Shear (Heading(..), rayOn)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.RaisedFloor (ceilingOf)
import Features.Layout.Slant (lineFragment, offSlant, wordFragment)
import Features.Layout.Style (Style, settingsOf, sizeOf, strokeFor)
import Features.Layout.StrokePolygon (slantPolygon)
import Features.Layout.TextBox
  ( TextSize
  , slantedTextPolygon
  , slopeFall
  , slopeLength
  , slopeRun
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | A slot's parts as `Features.Layout.Slot` measures them.
type Parts =
  { fragment ∷ Fragment, words ∷ Fragment, branches ∷ Array Fragment }

-- | How many tenths a unit holds.
tenthsPerUnit ∷ Int
tenthsPerUnit = 10

ten ∷ BigInt
ten = BigInt.fromInt tenthsPerUnit

-- | The slot's parts with its relative adverb's slant before its words,
-- | if its port is one; as measured otherwise.
raisedFor ∷ Style → Units → Port → Parts → Either LayoutFailure Parts
raisedFor style line port parts = case port of
  RaisedSlant word → raised style line word parts
  _ → pure parts

-- | The clause with its raised port's ray from the slant's top, sitting
-- | on the slant, and the slant and its word counted in its extent; any
-- | other clause as it is.
raisedPorted ∷ Style → Fragment → Fragment
raisedPorted style level = case level.ports of
  [ top ] → portedAtTop style top level
  _ → level

-- | The parts after the slant, the slant and its word standing at the
-- | slot's left end.
raised ∷ Style → Units → String → Parts → Either LayoutFailure Parts
raised style line word parts = joined style parts <<< groupOf style line word
  <$> measured (sizeOf style word)

-- | The slant from its top to its foot at the slot's left end on the
-- | line, its word and the port at its top; neither occupies a band
-- | while the line is fitted, which `Features.Layout.RaisedFloor` places
-- | by its column and its word.
groupOf ∷ Style → Units → String → TextSize → Fragment
groupOf style line word size = group
  { ports = [ top ], extent = noExtent }
  where
  foot = Point { x: fromInt 0, y: line }
  steps = slantSteps style size
  top = displace foot
    ( Offset
        { x: times (negate slopeRun) steps, y: times (negate slopeFall) steps }
    )
  stroke = strokeFor style Secondary
  anchors =
    { left: foot
    , right: foot
    , attachments: []
    , marked: { first: foot, last: foot }
    }
  slant = lineFragment style anchors { from: top, to: foot, stroke }
  group = overlayAll anchors
    ( NonEmptyArray.cons' slant
        [ wordFragment style anchors (wordStartAt style top) size word ]
    )

-- | The parts moved on until their words start the text gap after the
-- | group, joined with it; the slot's left end and first mark the foot.
joined ∷ Style → Parts → Fragment → Parts
joined style parts group =
  { fragment: overlayAll anchors (NonEmptyArray.cons' group [ moved ])
  , words: shift distance parts.words
  , branches: map (shift distance) parts.branches
  }
  where
  settings = settingsOf style
  distance = max (fromInt 0)
    ( rightOf group <> settings.textGap
        <> negateUnits settings.wordPadding
    )
  moved = shift distance parts.fragment
  foot = group.anchors.left
  anchors = moved.anchors
    { left = foot, marked = moved.anchors.marked { first = foot } }

-- | How many steps of (3, 4) the slant runs: its least length, or as many
-- | as stand its word, from the slant's top, the text gap above the line.
slantSteps ∷ Style → TextSize → Units
slantSteps style size = max least (fromBigInt (ceilingOf needed (four * ten)))
  where
  settings = settingsOf style
  least = divideRoundingUp settings.slantExtension slopeLength
  origin = Point { x: fromInt 0, y: fromInt 0 }
  lowest = fromMaybe zero
    (maximum (map _.y (slantedTextPolygon size (wordStartAt style origin))))
  needed = lowest + ten * toBigInt settings.textGap
  four = BigInt.fromInt slopeFall

-- | Where the word of the slant whose top is given starts: at the top,
-- | the text gap, in whole fifths, off it toward the upper right.
wordStartAt ∷ Style → Point → Point
wordStartAt style top = displace top
  (Offset { x: times slopeFall off, y: times (negate slopeRun) off })
  where
  off = divideRoundingUp (offSlant style) slopeLength

-- | The level with the port's ray, sitting on the slant, and every shape
-- | it draws counted in its extent, the slant and its word among them.
portedOn ∷ Style → Point → Fragment → Segment → Fragment
portedOn style top level slant = level
  { rays = Array.snoc level.rays
      (rayOn Upward (connectorWidth style) top [ slantPolygon slant ])
  , extent = merge level.extent
      (extentOfShapes (settingsOf style).bandHeight level.shapes)
  }

-- | The rightmost x of the fragment's shapes, rounded up to whole units.
rightOf ∷ Fragment → Units
rightOf fragment = fromBigInt (ceilingOf rightmost ten)
  where
  rightmost = fromMaybe zero
    (maximum (map _.x (Array.concat fragment.shapes)))

-- | The level with the port's ray at its top, sitting on the slant that
-- | leaves the top.
portedAtTop ∷ Style → Point → Fragment → Fragment
portedAtTop style top level = Array.foldl (portedOn style top) level
  (Array.filter (startsAt top) (Array.concatMap segmentOf level.primitives))

segmentOf ∷ Primitive → Array Segment
segmentOf primitive = case primitive of
  SegmentPrimitive segment → [ segment ]
  _ → []

startsAt ∷ Point → Segment → Boolean
startsAt point segment = segment.from == point
