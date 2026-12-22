-- | A fork measured as one fragment (P2-T04 rulings 4 to 6). Closing
-- | conjuncts are solved to a common span before stacking (G2e1 R1).
-- | The caller measures each part. ForkHeights remeasures in place when
-- | the fork holds coordinated modifiers (P2-T04b review 4, F2).
-- | The merged segment lies before an opening apex or after a closing
-- | one. Shared modifiers hang from it as from an empty slot, fitted by
-- | Kennedy's fit with the body's rays and shelf clear (P3-T02a R3).
-- | The fork records its undrawn gaps and its junction steps in tree
-- | order for the exact pass (Features.Layout.Precision, review 1 F1).
module Features.Layout.Fork
  ( ForkMeasures
  , ConjunctPlan
  , ForkParts
  , forkParts
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl, maximum)
import Data.Maybe (Maybe(..), fromMaybe, isNothing, maybe)
import Data.Traversable (traverse)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Branch, Conjunct, Fork, Role, Sides(..), closes)
import Domain.Extent (Extent, bandsOf)
import Domain.Fragment (Fragment, shift)
import Domain.Reserve (Reserving, fitClear, sideOf)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , fromInt
  , halfRoundedUp
  , negateUnits
  , times
  )
import Domain.Primitive (strokeWidth)
import Features.Layout.Failure (LayoutFailure, measured)
import Features.Layout.ForkDraw (bodyOf)
import Features.Layout.ForkFrame (Frame)
import Features.Layout.ForkOutline (Outline, movedOutline)
import Features.Layout.ForkHeights
  ( Settled
  , Stacking
  , settledConjuncts
  , stackedFrame
  )
import Features.Layout.ForkLabels (Label, Spacing)
import Features.Layout.ForkMerged
  ( Merged
  , anchorsOf
  , firstMarked
  , mergedOf
  , partsOf
  )
import Features.Layout.Line (Gap, Measured)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style
  ( Style
  , descendersOf
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  , strokeFor
  , tallLetterOf
  )

-- | How the caller measures a conjunct's line, given its place from 0
-- | and the height of its line from the apex, given its line at y = 0,
-- | and a shared modifier; the role each shared modifier is drawn in; and
-- | whether the fork is measured where it is drawn, as one that holds
-- | coordinated modifiers is (`Features.Layout.ForkHeights`, P2-T04b
-- | review round 4, F2).
type ForkMeasures =
  { conjunct ∷ Int → Units → Conjunct → Either LayoutFailure ConjunctPlan
  , shared ∷ Point → Int → Branch → Either LayoutFailure Fragment
  , roleOf ∷ Branch → Role
  , inPlace ∷ Boolean
  }

-- | A conjunct at its least width, with its final stretch extendable
-- | to the common width of a closing fork (G2e1 ruling 1).
type ConjunctPlan =
  { width ∷ Units, atWidth ∷ Units → Either LayoutFailure Measured }

-- | The fork as a slot's parts, its shared modifiers and its body as its
-- | branches, the stretches of its line not drawn, and its outline
-- | (`Features.Layout.ForkOutline`), which a compound appositive's
-- | parentheses stand by (P2-T05b ruling 3).
type ForkParts = { parts ∷ SlotParts, gaps ∷ Array Gap, outline ∷ Outline }

-- | The body drawn, and its outline on its own axes.
type Body = { fragment ∷ Fragment, outline ∷ Outline }

-- | A correlative's dashed line in sixteenths of an em: half an em
-- | (owner ruling R2 (b)). The print shows several dots (HL p. 39).
linkSixteenths ∷ Int
linkSixteenths = 8

-- | The fork, its merged segment's left end at the origin on y = 0, or
-- | the first failure in tree order to measure it.
forkParts
  ∷ ForkMeasures → Style → Fork → Either LayoutFailure ForkParts
forkParts measures style fork = do
  first ← measuredAt []
  hung ← traverseWithIndex (measures.shared origin) fork.shared
  joiners ← traverse (labelOf style ink) (map _.joiner fork.rest)
  correlative ← traverse (labelOf style false) fork.correlative
  let
    stacking =
      { style
      , spacing: spacingOf style fork
      , fork
      , written: { joiners: NonEmptyArray.toArray joiners, correlative }
      }
  settled ← settledConjuncts stacking measures.inPlace measuredAt first
  assembled stacking settled (mergedOf style measures.roleOf fork.shared hung)
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }
  ink = fork.sides == Closing && isNothing fork.correlative
  measuredAt heights = do
    plans ← traverseWithIndex (measuredLine heights) (conjunctsOf fork)
    traverse (atCommonWidth plans) plans
  atCommonWidth plans plan = plan.atWidth
    (if closes fork.sides then commonWidth plans else plan.width)
  commonWidth plans = NonEmptyArray.foldl1 max (map _.width plans)
  measuredLine heights index = measures.conjunct index
    (fromMaybe (fromInt 0) (Array.index heights index))

-- | The body built and placed beside the merged segment, or refused if
-- | what the frame draws meets a conjunct's ray (`bodyOf`).
assembled
  ∷ Stacking → Settled → Merged → Either LayoutFailure ForkParts
assembled stacking settled shared = do
  fragment ← bodyOf style { role: fork.role, joinerRole: fork.joinerRole }
    frame
    (NonEmptyArray.toArray conjuncts)
  let
    body =
      { fragment, outline: bodyOutline frame (NonEmptyArray.toArray conjuncts) }
  pure case frame.opening, frame.closing of
    Just opening, closing → openingParts style shared body opening closing
    Nothing, Just closing → closingParts style shared body closing
    Nothing, Nothing → openingParts style shared body (fromInt 0) Nothing
  where
  style = stacking.style
  fork = stacking.fork
  conjuncts = map _.fragment settled.conjuncts
  frame = stackedFrame stacking settled

-- | The body's outline on its own axes: each line's height and end, the
-- | conjuncts' attachments and the apexes; no shared attachment yet.
bodyOutline ∷ Frame → Array Fragment → Outline
bodyOutline frame conjuncts =
  { lines: map lineEnd frame.lines
  , attachments: Array.concatMap attachmentsOf conjuncts
  , opening: frame.opening
  , closing: frame.closing
  , firstShared: Nothing
  }
  where
  lineEnd line = { y: line.y, end: line.to }
  attachmentsOf conjunct = map xOf conjunct.anchors.attachments
  xOf (Point point) = point.x

-- | An opening fork: the merged segment, then the body, its apex at the
-- | least x past the segment that its fit after the shared modifiers
-- | allows; a closing apex, if any, ends the part, the line undrawn
-- | between the two.
openingParts
  ∷ Style → Merged → Body → Units → Maybe Units → ForkParts
openingParts style shared body apex closing =
  { parts: partsOf (Array.snoc shared.fragments placed) anchors
      (body.fragment.junctions <> sharedJunctions shared)
  , gaps: [ { from: placedApex, to: fromMaybe bodyEnd placedClosing } ]
  , outline: (movedOutline moved body.outline)
      { firstShared = Array.head shared.positions }
  }
  where
  moved = Offset { x: placedApex <> negateUnits apex, y: fromInt 0 }
  atZero = shift (negateUnits apex) body.fragment
  placedApex = maybe shared.length (max shared.length)
    (fitClear (sixteenthOfEm (settingsOf style)) (sharedSide shared) atZero)
  placed = shift placedApex atZero
  placedClosing = map (_ <> placedApex <> negateUnits apex) closing
  right = fromMaybe placedApex placedClosing
  anchors = anchorsOf (fromInt 0) right (firstMarked style shared) right
  bodyEnd = fromMaybe placedApex
    (maximum (map _.interval.right (bandsOf placed.extent)))

-- | A closing fork: the body, then the merged segment from its apex, its
-- | shared modifiers fitted after the body.
closingParts ∷ Style → Merged → Body → Units → ForkParts
closingParts style shared body apex =
  { parts: partsOf (Array.cons body.fragment moved) anchors
      (body.fragment.junctions <> sharedJunctions shared)
  , gaps: []
  , outline: body.outline
      { firstShared = (_ <> start) <$> Array.head shared.positions }
  }
  where
  hair = sixteenthOfEm (settingsOf style)
  start = maybe apex (max apex)
    (fitClear hair body.fragment (sharedSide shared))
  moved = map (shift start) shared.fragments
  lastAttached = foldl max apex (map (_ <> start) shared.positions)
  anchors = anchorsOf apex (start <> shared.length) apex lastAttached

-- | The shared modifiers as one side of a fit: their extent, and what
-- | each draws and reserves (`Domain.Reserve`, P3-T02a ruling 3).
sharedSide ∷ Merged → Record (Reserving (extent ∷ Extent))
sharedSide shared = sideOf shared.extent shared.fragments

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

-- | Each conjunct in source order.
conjunctsOf ∷ Fork → NonEmptyArray Conjunct
conjunctsOf fork = NonEmptyArray.cons fork.first (map _.conjunct fork.rest)

-- | A label's text and size, or the character the font cannot measure.
labelOf ∷ Style → Boolean → String → Either LayoutFailure Label
labelOf style ink text = do
  size ← measured (sizeOf style text)
  boxes ← if ink then measured (descendersOf style text) else pure []
  pure { text, size: if ink then inkSize size boxes else size }
  where
  inkSize size boxes = size
    { ascent = tallLetterOf style
    , descent = foldl max mempty (map _.depth boxes)
    }
