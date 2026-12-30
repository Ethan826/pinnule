-- | Apply the exact G2d placement to a line's parts and dividers. A
-- | closing conjunct's clauses keep the same origin as their stretch
-- | and follow the line's other primitives in placement order (G2e1 R2).
module Features.Layout.LinePlacement
  ( Prepared
  , Solved
  , ClausePiece
  , solvedWith
  , solvedWidth
  , renderedLine
  , placedParts
  , withClauses
  , extendedSolution
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (sum)
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Domain.Fragment (Fragment, overlayAll, shift)
import Domain.Geometry (Units, fromBigInt, negateUnits, toBigInt)
import Domain.Optimization.LineWidths
  ( Clearance
  , Placement
  , Stretch(..)
  , shortest
  )
import Features.Layout.LineMeasure (Measured)
import Features.Layout.LineStretch
  ( StretchContent
  , DividerContent
  , placedContent
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type ClausePiece = { index ∷ Int, fragment ∷ Fragment }

type Prepared = { contents ∷ Array StretchContent, clauses ∷ Array ClausePiece }

-- | A line's prepared contents and the solve's placement of each.
type Solved = { prepared ∷ Prepared, solution ∷ Array Placement }

-- | The shortest placement of the prepared contents, with their placed
-- | clauses, under the rows the function gives for them; `Nothing` when
-- | no placement meets the rows.
solvedWith
  ∷ (Array StretchContent → Array Clearance) → Prepared → Maybe Solved
solvedWith rowsOf prepared =
  { prepared, solution: _ } <$> shortest (map _.stretch contents)
    (rowsOf contents)
  where
  contents = withClauses prepared

-- | The solved line's whole width.
solvedWidth ∷ Solved → Units
solvedWidth solved = fromBigInt (sum (map _.width solved.solution))

-- | Content for the solver includes each placed clause, but the held
-- | baseline never becomes part of it (G2e1 ruling 2).
withClauses ∷ Prepared → Array StretchContent
withClauses prepared = Array.mapWithIndex combined prepared.contents
  where
  combined index content = content
    { part = withPieces content.part (pieces index) }
  pieces index = map _.fragment
    (Array.filter ((_ == index) <<< _.index) prepared.clauses)

renderedLine
  ∷ Prepared → Array DividerContent → Array Placement → Maybe Measured
renderedLine prepared dividers solution = do
  let ends = Array.scanl (+) zero (map _.width solution)
  let parts = placedParts solution prepared.contents ends
  let pieces = Array.concat (Array.mapWithIndex (withDivider ends) parts)
  line ← assemble parts <$> NonEmptyArray.fromArray pieces
  pure
    (withPieces line (Array.mapMaybe (movedClause solution) prepared.clauses))
  where
  withDivider ends index part = Array.cons part.fragment
    (Array.fromFoldable (movedDivider ends index dividers))

-- | Extra width is assigned to the last stretch (G2e1 ruling 1).
-- | Centered content takes its new midpoint, a fork keeps its offset.
extendedSolution
  ∷ Array StretchContent → Array Placement → Units → Units → Array Placement
extendedSolution contents solution requested width = maybe solution identity
  changed
  where
  extra = toBigInt (max mempty (requested <> negateUnits width))
  changed = do
    content ← Array.last contents
    Array.modifyAt (Array.length solution - 1) (extend content.stretch) solution
  extend stretch placement =
    { width: placement.width + extra, offset: offset stretch placement }
  offset stretch placement = case stretch of
    Centered shape → centered shape.span placement
    Forked _ → placement.offset
  centered span placement = (placement.width + extra - span) / BigInt.fromInt 2

placedParts
  ∷ Array Placement → Array StretchContent → Array BigInt → Array Measured
placedParts solution contents ends = Array.zipWith placed positioned contents
  where
  positioned = Array.zip (Array.cons zero ends) solution
  placed (Tuple start placement) = placedContent start placement

withPieces ∷ Measured → Array Fragment → Measured
withPieces part pieces = part
  { fragment = overlayAll part.fragment.anchors
      (NonEmptyArray.cons' part.fragment pieces)
  }

movedClause ∷ Array Placement → ClausePiece → Maybe Fragment
movedClause solution piece = moved <$> Array.index solution piece.index
  where
  start = sum (map _.width (Array.take piece.index solution))
  moved placement = shift (fromBigInt (start + placement.offset)) piece.fragment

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
  , branches: []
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
