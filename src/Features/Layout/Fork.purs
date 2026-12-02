-- | A fork measured as one fragment with its whole extent (P2-T04 rulings
-- | 4 to 6; the design's "Fork", notation reference 2.13 and 2.14). Its
-- | conjuncts are measured as lines (`Features.Layout.Line`) by the
-- | caller, which knows every kind of part (`Features.Layout.Branch`),
-- | each with its line at y = 0 from x = 0, then stacked
-- | (`Features.Layout.ForkStack`) with their lines reserved as strips to
-- | the fork's edges (`Features.Layout.ForkFrame`), and drawn with their
-- | arms, joiner and labels (`Features.Layout.ForkDraw`).
-- |
-- | The merged segment that stands for the whole compound lies between
-- | the apex and the line it meets: before an opening apex, after a
-- | closing one. It is as long as a slot's stretch with no words, the
-- | padding at each end and every attachment point between (T03 ruling
-- | 6), and the shared modifiers hang from it as from a slot
-- | (`Features.Layout.Attachments`); the body is then placed by Kennedy's
-- | fit ("Drawing Trees", 1996) after their extent, or they after the
-- | body's, an em / 16 apart, so that the segment is long enough for
-- | what hangs from it. A fork leaves the line it meets undrawn across its
-- | body: between its apexes when it has both sides, and from its opening
-- | apex to its body's far end when it only opens, which matters only
-- | where something would run the line on past it, as a closing fork's
-- | conjunct line runs on to its arm. It records its phrases' junction
-- | steps in tree order, conjuncts' then shared modifiers', for the exact
-- | pass (`Features.Layout.Precision`, review round 1, F1).
module Features.Layout.Fork
  ( ForkMeasures
  , ForkParts
  , forkParts
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl, maximum, minimum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Traversable (traverse)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Branch, Conjunct, Fork, Role)
import Domain.Extent (Extent, bandsOf, columnsOf, fit, merge, noExtent)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry
  ( Point(..)
  , Units
  , fromInt
  , halfRoundedUp
  , negateUnits
  , times
  )
import Domain.Primitive (strokeWidth)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.ForkDraw (bodyOf)
import Features.Layout.ForkMerged
  ( Merged
  , anchorsOf
  , firstMarked
  , mergedOf
  , partsOf
  )
import Features.Layout.ForkFrame
  ( Edges
  , Frame
  , Span
  , edgesOf
  , frameOf
  , gapRooms
  , stripOf
  )
import Features.Layout.ForkLabels (Label, Spacing)
import Features.Layout.ForkStack (stackedOffsets)
import Features.Layout.Line (Gap, Measured)
import Features.Layout.Slot (SlotParts)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style
  ( Style
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  , strokeFor
  )

-- | How the caller measures a conjunct's line, given its place from 0,
-- | and a shared modifier, and the role each shared modifier is drawn in.
type ForkMeasures =
  { conjunct ∷ Int → Conjunct → Either LayoutFailure Measured
  , shared ∷ Point → Int → Branch → Either LayoutFailure Fragment
  , roleOf ∷ Branch → Role
  }

-- | The fork as a slot's parts, its shared modifiers and its body as its
-- | branches, and the stretches of its line not drawn.
type ForkParts = { parts ∷ SlotParts, gaps ∷ Array Gap }

-- | What the gaps are labelled with.
type Written = { joiners ∷ Array Label, correlative ∷ Maybe Label }

-- | A correlative's dotted line in sixteenths of an em: half an em, a
-- | line of several dots (owner ruling R2 (b); HL p. 39).
linkSixteenths ∷ Int
linkSixteenths = 8

-- | The fork, its merged segment's left end at the origin on y = 0, or
-- | the first failure in tree order to measure it.
forkParts
  ∷ ForkMeasures → Style → Fork → Either LayoutFailure ForkParts
forkParts measures style fork = ado
  conjuncts ← traverseWithIndex measures.conjunct (conjunctsOf fork)
  hung ← traverseWithIndex (measures.shared origin) fork.shared
  joiners ← traverse (labelOf style) (map _.joiner fork.rest)
  correlative ← traverse (labelOf style) fork.correlative
  in
    assembled style fork conjuncts
      { joiners: NonEmptyArray.toArray joiners, correlative }
      (mergedOf style measures.roleOf fork.shared hung)
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }

-- | The body built and placed beside the merged segment.
assembled
  ∷ Style → Fork → NonEmptyArray Measured → Written → Merged → ForkParts
assembled style fork measured written shared =
  case frame.opening, frame.closing of
    Just opening, closing → openingParts style shared body opening closing
    Nothing, Just closing → closingParts style shared body closing
    Nothing, Nothing → openingParts style shared body (fromInt 0) Nothing
  where
  spacing = spacingOf style fork
  conjuncts = map _.fragment measured
  spans = map spanOf measured
  edges = edgesOf spacing fork.sides spans
  frame = stackedFrame style spacing fork edges measured written
  body = bodyOf style { role: fork.role, joinerRole: fork.joinerRole } frame
    (NonEmptyArray.toArray conjuncts)

-- | The frame with each conjunct stacked below those before it.
stackedFrame
  ∷ Style
  → Spacing
  → Fork
  → Edges
  → NonEmptyArray Measured
  → Written
  → Frame
stackedFrame style spacing fork edges conjuncts written =
  frameOf spacing fork.sides edges spans offsets written
  where
  spans = map spanOf conjuncts
  rooms = gapRooms spacing written.joiners written.correlative
  stackable index conjunct =
    { columns: columnsWith style fork edges conjunct
    , room: fromMaybe (fromInt 0) (Array.index rooms index)
    }
  offsets = stackedOffsets spacing.hair
    (Array.mapWithIndex stackable (NonEmptyArray.toArray conjuncts))

-- | A conjunct's extent in columns, its line reserved as a strip.
columnsWith ∷ Style → Fork → Edges → Measured → Extent
columnsWith style fork edges conjunct =
  foldl merge noExtent (map (columnsOf height) shapes)
  where
  height = (settingsOf style).bandHeight
  reserved = stripOf fork.sides edges (spanOf conjunct)
  shapes = Array.snoc conjunct.fragment.shapes
    ( levelPolygon
        { from: Point { x: reserved.from, y: fromInt 0 }
        , to: Point { x: reserved.to, y: fromInt 0 }
        , stroke: strokeFor style fork.role
        }
    )

-- | An opening fork: the merged segment, then the body, its apex at the
-- | least x past the segment that its fit after the shared modifiers
-- | allows; a closing apex, if any, ends the part, the line undrawn
-- | between the two.
openingParts
  ∷ Style → Merged → Fragment → Units → Maybe Units → ForkParts
openingParts style shared body apex closing =
  { parts: partsOf (Array.snoc shared.fragments placed) anchors
      (body.junctions <> sharedJunctions shared)
  , gaps: [ { from: placedApex, to: fromMaybe bodyEnd placedClosing } ]
  }
  where
  atZero = shift (negateUnits apex) body
  placedApex = maybe shared.length (max shared.length)
    (fit (sixteenthOfEm (settingsOf style)) shared.extent atZero.extent)
  placed = shift placedApex atZero
  placedClosing = map (_ <> placedApex <> negateUnits apex) closing
  right = fromMaybe placedApex placedClosing
  anchors = anchorsOf (fromInt 0) right (firstMarked style shared) right
  bodyEnd = fromMaybe placedApex
    (maximum (map _.interval.right (bandsOf placed.extent)))

-- | A closing fork: the body, then the merged segment from its apex, its
-- | shared modifiers fitted after the body.
closingParts ∷ Style → Merged → Fragment → Units → ForkParts
closingParts style shared body apex =
  { parts: partsOf (Array.cons body moved) anchors
      (body.junctions <> sharedJunctions shared)
  , gaps: []
  }
  where
  start = maybe apex (max apex)
    (fit (sixteenthOfEm (settingsOf style)) body.extent shared.extent)
  moved = map (shift start) shared.fragments
  lastAttached = foldl max apex (map (_ <> start) shared.positions)
  anchors = anchorsOf apex (start <> shared.length) apex lastAttached

-- | The junction steps the shared modifiers' phrases record, in order.
sharedJunctions ∷ Merged → Array Units
sharedJunctions shared = Array.concatMap _.junctions shared.fragments

-- | The margins the fork keeps (`Features.Layout.ForkLabels`).
spacingOf ∷ Style → Fork → Spacing
spacingOf style fork =
  { hair: sixteenthOfEm settings
  , halfLine: halfRoundedUp lineWidth
  , halfJoiner: halfRoundedUp (strokeWidth (strokeFor style fork.joinerRole))
  , lineWidth
  , link: times linkSixteenths (sixteenthOfEm settings)
  }
  where
  settings = settingsOf style
  lineWidth = strokeWidth (strokeFor style fork.role)

-- | A conjunct across: its line's end, the least and greatest x its
-- | extent occupies, its line's ends where it occupies nothing, and the
-- | stretches of its line it leaves undrawn.
spanOf ∷ Measured → Span
spanOf conjunct =
  { end
  , low: fromMaybe (fromInt 0) (minimum lefts)
  , high: fromMaybe end (maximum rights)
  , gaps: conjunct.gaps
  }
  where
  Point right = conjunct.fragment.anchors.right
  end = right.x
  bands = bandsOf conjunct.fragment.extent
  lefts = map _.interval.left bands
  rights = map _.interval.right bands

-- | Each conjunct in source order.
conjunctsOf ∷ Fork → NonEmptyArray Conjunct
conjunctsOf fork = NonEmptyArray.cons fork.first (map _.conjunct fork.rest)

-- | A label's text and size, or the character the font cannot measure.
labelOf ∷ Style → String → Either LayoutFailure Label
labelOf style text = { text, size: _ } <$> measured (sizeOf style text)
