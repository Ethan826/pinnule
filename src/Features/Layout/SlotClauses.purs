-- | A slot's part in connectors (P3-T02b ruling 4; the design's "Ports
-- | and anchors"). A slot that holds its clause's relative word is that
-- | clause's port: its stretch runs on from its words' end until the
-- | port's upward ray clears the slot's own words and branches (R2-1),
-- | and what follows on the line stands after it; the clause's level
-- | clears the rest (`Features.Layout.ClauseLevel`). A slot that holds
-- | relative clauses leaves each pending at its anchor
-- | (`Features.Layout.Connector.withPending`): the leftmost point on its
-- | line, from the start of its words, whose downward ray clears the
-- | slot's own branches and its words' descenders (R2-21); a divider
-- | after the slot is placed clear
-- | of that ray by the line's fit, which keeps every shape out of a ray
-- | (`Domain.Reserve`), so the line is lengthened where the ray needs it.
-- | These are the design's rules, with no published source of their own.
module Features.Layout.SlotClauses
  ( connectedSlot
  , connectPending
  , portedAtEnd
  , portedAtMiddle
  ) where

import Prelude

import Data.Either (Either)
import Data.Foldable (foldM)
import Data.Array as Array
import Domain.Diagram (Baseline, Port(..), Slot)
import Features.Layout.PortFoot (slantMiddleOf)
import Domain.Fragment (Fragment)
import Domain.Geometry (Offset(..), Point(..), Units, displace)
import Domain.Primitive (strokeWidth)
import Domain.Shear (connectorReach, unitsAtLeast)
import Features.Layout.Connector
  ( anchorToClearRay
  , lengthenToClearRay
  , withPending
  )
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Failure (LayoutFailure, connected)
import Features.Layout.Style
  ( Style
  , heaviestStroke
  , settingsOf
  , sixteenthOfEm
  )

-- | What the slot's parts are, as `Features.Layout.Slot` measures them.
type Parts =
  { fragment ∷ Fragment, words ∷ Fragment, branches ∷ Array Fragment }

-- | The slot's parts, its line at the height given, with its port, if it
-- | holds its clause's relative word, and each of its clauses pending,
-- | measured by the function given; or the first failure.
connectedSlot
  ∷ (Baseline → Either LayoutFailure Fragment)
  → Style
  → Units
  → Slot
  → Parts
  → Either LayoutFailure Parts
connectedSlot clauseOf style line slot parts =
  foldM (pendingOn clauseOf style line) ported slot.clauses
  where
  ported = case slot.port of
    LineEnd → portedAtEnd style parts
    SlantMiddle → portedAtMiddle style parts
    _ → parts

-- | The parts with the port at the middle of the first branch's slant,
-- | the relative possessive's, which the clause moves left once measured
-- | (`Features.Layout.PortFoot`, P3-T02c ruling 4, R4 and R7).
portedAtMiddle ∷ Style → Parts → Parts
portedAtMiddle style parts = parts
  { fragment = parts.fragment
      { ports = Array.fromFoldable (slantMiddleOf style parts.branches) }
  }

-- | The parts with the port at the stretch's end, run on as far as its
-- | ray needs; what follows on the line, a divider, stands after the
-- | ray's reach, its margin and the heaviest stroke's width, so that the
-- | ray clears it too.
portedAtEnd ∷ Style → Parts → Parts
portedAtEnd style parts = parts
  { fragment = marking (displace port (Offset { x: beyond, y: mempty }))
      (reaching port (parts.fragment { ports = [ port ] }))
  }
  where
  port = lengthenToClearRay (clearing style)
    { port: parts.fragment.anchors.right, lines: [] }
    parts.fragment.shapes
  beyond = unitsAtLeast (connectorReach (clearing style).width)
    <> (clearing style).margin
    <> strokeWidth (heaviestStroke style)

-- | A previously measured clause pending at the least clear anchor from
-- | the start of the antecedent's words.
connectPending
  ∷ Style → Point → Fragment → Fragment → Either LayoutFailure Fragment
connectPending style start level clause =
  connected (withPending style anchor clause (reaching anchor level))
  where
  anchor = anchorToClearRay (clearing style) { port: start, lines: [] }
    level.shapes

-- | The fragment with the point the last of what stands on its line.
marking ∷ Point → Fragment → Fragment
marking last fragment = fragment
  { anchors = fragment.anchors
      { marked = fragment.anchors.marked { last = last } }
  }

-- | The parts with the clause pending at its anchor under the words.
pendingOn
  ∷ (Baseline → Either LayoutFailure Fragment)
  → Style
  → Units
  → Parts
  → Baseline
  → Either LayoutFailure Parts
pendingOn clauseOf style line parts baseline = do
  clause ← clauseOf baseline
  fragment ← connectPending style start parts.fragment clause
  pure parts { fragment = fragment }
  where
  start = Point { x: (settingsOf style).wordPadding, y: line }

-- | The fragment's stretch reaching the point on its line, which then
-- | stands on the line as its words do.
reaching ∷ Point → Fragment → Fragment
reaching (Point point) fragment = fragment
  { anchors = anchors
      { right = furthest anchors.right
      , marked = anchors.marked { last = furthest anchors.marked.last }
      }
  }
  where
  anchors = fragment.anchors
  furthest (Point other)
    | point.x > other.x = Point point
    | otherwise = Point other

-- | The margin a connector's ray keeps, and its width.
clearing ∷ Style → { margin ∷ Units, width ∷ Units }
clearing style =
  { margin: sixteenthOfEm (settingsOf style), width: connectorWidth style }
