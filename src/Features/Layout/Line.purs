-- | Solve a clause or conjunct line as a whole (G2d rulings 1 to 7).
-- | The stretches and dividers are measured first, then their occupied
-- | bands and reservations give the rows of the exact integer program.
-- | The line itself is drawn by whoever holds it, less its fork gaps.
module Features.Layout.Line
  ( module Measure
  , lineOf
  , lineAt
  , LinePlan
  , linePlanAt
  , linePieces
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (foldl, sum)
import Data.Maybe (Maybe, maybe)
import Data.TraversableWithIndex (traverseWithIndex)
import Domain.Diagram (Continuation, Part, Role)
import Domain.Geometry (Units, fromBigInt, fromInt)
import Domain.Optimization.LineWidths (Clearance, shortest)
import Features.Layout.Dividers (dividerFragment)
import Features.Layout.Failure (LayoutFailure, reservedCrossed)
import Features.Layout.LineMeasure (Gap, MeasurePart, Measured) as Measure
import Features.Layout.LineMeasure (Gap, MeasurePart, Measured)
import Features.Layout.LinePlacement
  ( Prepared
  , extendedSolution
  , renderedLine
  , withClauses
  )
import Features.Layout.LineClauses (prepareClauses)
import Features.Layout.LineStretch
  ( StretchContent
  , DividerContent
  , contentOf
  , clearances
  )
import Features.Layout.Style (Style)

-- | A solved line and its placement when the final stretch takes any
-- | surplus width (G2e1 ruling 1).
type LinePlan = { width ∷ Units, atWidth ∷ Units → Measured }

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
lineAt style lineRole height measure first rest = ownWidth <$> plan
  where
  plan = linePlanAt style lineRole height false (const []) measure first rest
  ownWidth found = found.atWidth found.width

-- | Solve with additional rows supplied by the enclosing frame.
linePlanAt
  ∷ Style
  → Role
  → Units
  → Boolean
  → (Array StretchContent → Array Clearance)
  → MeasurePart
  → Part
  → Array Continuation
  → Either LayoutFailure LinePlan
linePlanAt style lineRole height holdClauses rows measure first rest = do
  measured ← traverseWithIndex measure allParts
  contents ← traverseWithIndex (contentOf style lineRole height)
    (terminalMarks measured)
  prepared ←
    if holdClauses then prepareClauses style lineRole height contents dividers
    else unheld contents
  maybe (Left impossible) Right (solvedLine style rows prepared dividers)
  where
  allParts = Array.cons first (map _.slot rest)
  dividers = map standing rest
  standing continuation =
    { divider: continuation.divider
    , fragment: dividerFragment style
        { divider: continuation.divider, height, lineRole }
    }
  impossible = reservedCrossed { placement: "a centered line" }
  unheld contents = pure { contents, clauses: [] }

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
  ∷ Style
  → (Array StretchContent → Array Clearance)
  → Prepared
  → Array DividerContent
  → Maybe LinePlan
solvedLine style rows prepared dividers = do
  let contents = withClauses prepared
  solution ← shortest (map _.stretch contents)
    (clearances style contents dividers <> rows contents)
  let width = fromBigInt (sum (map _.width solution))
  own ← renderedLine prepared dividers solution
  pure { width, atWidth: extended width own solution }
  where
  extended width own solution requested
    | requested <= width = own
    | otherwise = atExtendedWidth width own solution requested
  atExtendedWidth width own solution requested = maybe own identity
    ( renderedLine prepared dividers
        (extendedSolution prepared.contents solution requested width)
    )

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
