-- | Place the clauses of a closing conjunct under its own G2d line,
-- | before adding the joiner's rows. Each placed clause and connector
-- | becomes content of the stretch holding its anchor (G2e1 ruling 2).
module Features.Layout.LineClauses (prepareClauses) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, note)
import Data.Foldable (foldM, foldl, sum)
import Data.Traversable (traverse)
import Domain.Diagram (Role)
import Domain.Fragment (Fragment, Pending(..), lower, overlayAll, shift)
import Domain.Geometry (Point, Units, fromBigInt, negateUnits)
import Domain.Optimization.LineWidths (Placement, shortest)
import Features.Layout.Connector (placedClauseParts)
import Features.Layout.ConnectorPending
  ( anchoredAt
  , oneEachColumn
  , pendingRemoved
  , uOfPending
  )
import Features.Layout.Failure (LayoutFailure, connected, reservedCrossed)
import Features.Layout.HeldLine (heldPlacementWith)
import Features.Layout.LinePlacement
  ( ClausePiece
  , Prepared
  , placedParts
  , renderedLine
  )
import Features.Layout.LineStretch (StretchContent, DividerContent, clearances)
import Features.Layout.Style (Style, settingsOf)

type Addition = { anchor ∷ Point, fragment ∷ Fragment }
type Placing = { level ∷ Fragment, additions ∷ Array Addition }

prepareClauses
  ∷ Style
  → Role
  → Units
  → Array StretchContent
  → Array DividerContent
  → Either LayoutFailure Prepared
prepareClauses style role height contents dividers =
  if Array.any hasPending contents then
    preparedWith style role height contents dividers
  else pure unheld
  where
  hasPending content = not (Array.null content.part.fragment.pending)
  unheld = { contents, clauses: [] }

preparedWith
  ∷ Style
  → Role
  → Units
  → Array StretchContent
  → Array DividerContent
  → Either LayoutFailure Prepared
preparedWith style role height contents dividers = do
  solution ← note impossible
    ( shortest (map _.stretch contents)
        (clearances style contents dividers)
    )
  line ← note impossible
    (renderedLine { contents, clauses: [] } dividers solution)
  placed ← heldPlacementWith style role _.level (placedClauses style)
    (atZero line.fragment)
  clauses ← assignedPieces style height contents solution placed.additions
  pure { contents: map consumed contents, clauses }
  where
  atZero = lower (settingsOf style).bandHeight (negateUnits height)
  impossible = reservedCrossed { placement: "a conjunct's own line" }

-- | Place all pending clauses in their usual anchor order. The held
-- | line is present during the drop search but absent from additions.
placedClauses ∷ Style → Fragment → Either LayoutFailure Placing
placedClauses style level = do
  _ ← connected (oneEachColumn sorted)
  foldM (placedNext style) { level, additions: [] } sorted
  where
  sorted = Array.sortWith uOfPending level.pending

placedNext ∷ Style → Placing → Pending → Either LayoutFailure Placing
placedNext style so pending@(Pending found) = do
  parts ← connected (placedClauseParts style so.level pending)
  let
    addition = overlayAll parts.clause.anchors
      (NonEmptyArray.cons' parts.clause [ parts.connector ])
  pure
    { level: overlayAll so.level.anchors
        (NonEmptyArray.cons' parts.without [ addition ])
    , additions: Array.snoc so.additions
        { anchor: found.anchor, fragment: addition }
    }

-- | The owner is found in the stretches at the first placement. Store
-- | the addition at its content origin, to move with that stretch.
assignedPieces
  ∷ Style
  → Units
  → Array StretchContent
  → Array Placement
  → Array Addition
  → Either LayoutFailure (Array ClausePiece)
assignedPieces style height contents solution = traverse assigned
  where
  ends = Array.scanl (+) zero (map _.width solution)
  parts = placedParts solution contents ends
  band = (settingsOf style).bandHeight
  pendingAt part = (lower band (negateUnits height) part.fragment).pending
  owns anchor part = Array.any (anchoredAt anchor) (pendingAt part)
  assigned addition = do
    index ← note impossible (Array.findIndex (owns addition.anchor) parts)
    placement ← note impossible (Array.index solution index)
    pure { index, fragment: local index placement addition.fragment }
  local = atContentOrigin band height solution
  impossible = reservedCrossed { placement: "a conjunct's clause anchor" }

atContentOrigin
  ∷ Units → Units → Array Placement → Int → Placement → Fragment → Fragment
atContentOrigin band height solution index placement fragment = lower band
  height
  (shift distance fragment)
  where
  origin = sum (map _.width (Array.take index solution)) + placement.offset
  distance = negateUnits (fromBigInt origin)

-- | The placed clause consumes its own pending entry, ray and shelf.
consumed ∷ StretchContent → StretchContent
consumed content = content { part = content.part { fragment = cleared } }
  where
  fragment = content.part.fragment
  cleared = foldl remove fragment fragment.pending
  remove level (Pending pending) = pendingRemoved pending.anchor level
