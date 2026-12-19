-- | Solve a clause or conjunct line as a whole (G2d rulings 1 to 7).
-- | The stretches and dividers are measured first, then their occupied
-- | bands and reservations give the rows of the exact integer program.
-- | The line itself is drawn by whoever holds it, less its fork gaps.
module Features.Layout.Line
  ( module Measure
  , lineOf
  , lineAt
  , linePieces
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), maybe)
import Data.TraversableWithIndex (traverseWithIndex)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Continuation, Part, Role)
import Domain.Fragment (Fragment, overlayAll, shift)
import Domain.Geometry (Units, fromBigInt, fromInt)
import Domain.Optimization.LineWidths (Placement, shortest)
import Features.Layout.Dividers (dividerFragment)
import Features.Layout.Failure (LayoutFailure, reservedCrossed)
import Features.Layout.LineMeasure (Gap, MeasurePart, Measured) as Measure
import Features.Layout.LineMeasure (Gap, MeasurePart, Measured)
import Features.Layout.LineStretch
  ( StretchContent
  , DividerContent
  , contentOf
  , clearances
  , placedContent
  )
import Features.Layout.Style (Style)
import JS.BigInt (BigInt)

-- | The line's parts side by side and the dividers between them, the
-- | line at y = 0, or the first failure in the line's order.
lineOf
  ∷ Style
  → Role
  → MeasurePart
  → Part
  → Array Continuation
  → Either LayoutFailure Measured
lineOf style role = lineAt style role (fromInt 0)

-- | The line's parts side by side and the dividers between them, the
-- | line at the height given, where a fork that holds coordinated
-- | modifiers measures its conjuncts' lines (`Features.Layout.ForkPlaced`,
-- | P2-T04b review round 4, F2), or the first failure in the line's
-- | order.
lineAt
  ∷ Style
  → Role
  → Units
  → MeasurePart
  → Part
  → Array Continuation
  → Either LayoutFailure Measured
lineAt style lineRole height measure first rest = do
  measured ← traverseWithIndex measure allParts
  contents ← traverseWithIndex (contentOf style lineRole height)
    (terminalMarks measured)
  maybe (Left impossible) Right (solvedLine style contents dividers)
  where
  allParts = Array.cons first (map _.slot rest)
  dividers = map standing rest
  standing continuation =
    { divider: continuation.divider
    , fragment: dividerFragment style
        { divider: continuation.divider, height, lineRole }
    }
  impossible = reservedCrossed { placement: "a centered line" }

-- | The line from the left end to the right, less its gaps, in order,
-- | each gap clipped to the line's ends; a piece of no length is not
-- | drawn, unless the line is one point.
linePieces ∷ Units → Units → Array Gap → Array Gap
linePieces left right gaps =
  if Array.null pieces then whole else pieces
  where
  whole = [ { from: left, to: right } ]
  cut = foldl cutAt { from: left, pieces: [] } (Array.sortWith _.from gaps)
  cutAt so gap =
    { from: max so.from (min right gap.to)
    , pieces: Array.snoc so.pieces
        { from: so.from, to: max so.from (min right gap.from) }
    }
  pieces = Array.filter hasLength
    (Array.snoc cut.pieces { from: cut.from, to: right })
  hasLength piece = piece.from < piece.to

solvedLine
  ∷ Style → Array StretchContent → Array DividerContent → Maybe Measured
solvedLine style contents dividers = do
  solution ← shortest (map _.stretch contents)
    (clearances style contents dividers)
  let ends = Array.scanl (+) zero (map _.width solution)
  let parts = placedParts solution contents ends
  let pieces = Array.concat (Array.mapWithIndex (withDivider ends) parts)
  assemble parts <$> NonEmptyArray.fromArray pieces
  where
  withDivider ends index part = Array.cons part.fragment
    (Array.fromFoldable (movedDivider ends index dividers))

placedParts
  ∷ Array Placement → Array StretchContent → Array BigInt → Array Measured
placedParts solution contents ends = Array.zipWith placed positioned contents
  where
  positioned = Array.zip (Array.cons zero ends) solution
  placed (Tuple start placement) = placedContent start placement

-- | SlotClauses marks beyond a line-end port for the ray's clearance
-- | from a following divider. The terminal stretch has no such
-- | divider: its own right floor is the port itself, as it was before
-- | G2d. The solve moves that port with the content (ruling 12).
terminalMarks ∷ Array Measured → Array Measured
terminalMarks parts = maybe parts identity
  (Array.modifyAt (Array.length parts - 1) trim parts)
  where
  trim part
    | Array.elem part.fragment.anchors.right part.fragment.ports = atEnd part
    | otherwise = part
  atEnd part = part { fragment = part.fragment { anchors = anchors } }
    where
    original = part.fragment.anchors
    anchors = original { marked = original.marked { last = original.right } }

movedDivider ∷ Array BigInt → Int → Array DividerContent → Maybe Fragment
movedDivider ends index dividers = ado
  end ← Array.index ends index
  divider ← Array.index dividers index
  in shift (fromBigInt end) divider.fragment

assemble ∷ Array Measured → NonEmptyArray.NonEmptyArray Fragment → Measured
assemble parts pieces =
  { fragment: overlayAll anchors pieces
  , gaps: Array.concatMap _.gaps parts
  , words: Nothing
  }
  where
  first = (NonEmptyArray.head pieces).anchors
  last = (NonEmptyArray.last pieces).anchors
  anchors =
    { left: first.left
    , right: last.right
    , attachments: Array.concatMap (_.attachments <<< _.anchors <<< _.fragment)
        parts
    , marked: { first: first.marked.first, last: last.marked.last }
    }
