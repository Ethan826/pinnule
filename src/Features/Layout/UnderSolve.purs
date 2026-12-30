-- | G4d's solves of a candidate line (`Features.Layout.UnderLine`): the
-- | line solved with its parts' branches hung as given, every part none
-- | of whose branches moves taken as it was measured, under the same rows
-- | as any other line. A part some of whose branches move is measured
-- | again. Measuring is a function of the part's index and its branches'
-- | lowering alone, so, by the shortcuts (`Features.Layout.LineMeasure`,
-- | `Way`), a part asked for alike before, by the attempt within
-- | stretches, is taken as it was measured then: joined modifiers in it
-- | are not laid out again.
module Features.Layout.UnderSolve
  ( Under
  , Remeasured
  , Tried
  , solvedAt
  , untried
  , shortcut
  , lineRows
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Foldable (any)
import Data.FoldableWithIndex (foldWithIndexM)
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe')
import Domain.Diagram (Part)
import Domain.Optimization.LineWidths (Clearance)
import Features.Layout.CloseLine (Line)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure
  ( Lowered
  , Measured
  , Way(..)
  , WordStart(..)
  )
import Features.Layout.LinePlacement (Solved, solvedWith)
import Features.Layout.LineStretch (StretchContent, clearances)

-- | What the line is solved from (`Features.Layout.CloseLine`), its
-- | parts, each as measured as usual, the line solved from them, and
-- | how a part measured again becomes content of the line.
type Under =
  { line ∷ Line
  , parts ∷ Array Part
  , measured ∷ Array Measured
  , ordinary ∷ Solved
  , contentAt ∷ Int → Measured → Either LayoutFailure StretchContent
  }

-- | Each part measured again as a candidate asked, its index and its
-- | branches' lowering, as the line's content.
type Remeasured =
  Array { index ∷ Int, lowered ∷ Lowered, content ∷ StretchContent }

-- | A candidate's line, if it has one, and the parts measured again.
type Tried = { solved ∷ Maybe Solved, remeasured ∷ Remeasured }

-- | The line's contents measured so far, and its parts measured again.
type Measuring =
  { contents ∷ Array StretchContent, remeasured ∷ Remeasured }

-- | The line solved with its parts' branches hung as given, and the
-- | parts measured again so far; no line if a part fails to measure or
-- | no placement meets the rows.
solvedAt ∷ Under → Remeasured → Array Lowered → Tried
solvedAt under remeasured steps = either (const (untried remeasured))
  (solvedFrom under)
  ( foldWithIndexM (contentFor under steps) { contents: [], remeasured }
      under.parts
  )

-- | No line, and the parts measured again so far.
untried ∷ Remeasured → Tried
untried remeasured = { solved: Nothing, remeasured }

-- | What the shortcuts reuse, or nothing on the plain way.
shortcut ∷ ∀ a. Under → Array a → Array a
shortcut under reused
  | under.line.measure.way == Shortcuts = reused
  | otherwise = []

-- | The rows of the line for the contents given: every pair's, and those
-- | its frame adds.
lineRows ∷ Under → Array StretchContent → Array Clearance
lineRows under contents = clearances line.style contents line.dividers
  <> line.rows contents
  where
  line = under.line

-- | The line solved from the contents measured, under the same rows as
-- | any other, with the parts measured again.
solvedFrom ∷ Under → Measuring → Tried
solvedFrom under found =
  { solved: solvedWith (lineRows under)
      { contents: found.contents, clauses: [] }
  , remeasured: found.remeasured
  }

-- | The contents with the part at the index added, its branches hung as
-- | the steps say.
contentFor
  ∷ Under
  → Array Lowered
  → Int
  → Measuring
  → Part
  → Either LayoutFailure Measuring
contentFor under steps index =
  contentLowered under index (fromMaybe [] (Array.index steps index))

-- | The contents with the part at the index added, its branches hung as
-- | given.
contentLowered
  ∷ Under
  → Int
  → Lowered
  → Measuring
  → Part
  → Either LayoutFailure Measuring
contentLowered under index lowered so part
  | any isJust lowered = remeasuredFor under index lowered so part
  | otherwise = ordinaryFor under index lowered so part

-- | A part none of whose branches moves added as it was measured.
ordinaryFor
  ∷ Under
  → Int
  → Lowered
  → Measuring
  → Part
  → Either LayoutFailure Measuring
ordinaryFor under index lowered so part = added so <$> maybe'
  (const (contentAgain under index lowered part))
  pure
  (Array.index under.ordinary.prepared.contents index)

-- | A part some of whose branches move added: as it was measured when
-- | asked alike before, otherwise measured again and kept.
remeasuredFor
  ∷ Under
  → Int
  → Lowered
  → Measuring
  → Part
  → Either LayoutFailure Measuring
remeasuredFor under index lowered so part = maybe' measuredNow
  (pure <<< added so)
  (askedBefore under index lowered so.remeasured)
  where
  measuredNow _ = keptAgain <$> contentAgain under index lowered part
  keptAgain content = (added so content)
    { remeasured = Array.snoc so.remeasured { index, lowered, content } }

-- | The part at the index as measured before with the same lowering, if
-- | the shortcuts are taken and it was.
askedBefore
  ∷ Under → Int → Lowered → Remeasured → Maybe StretchContent
askedBefore under index lowered remeasured = _.content <$> Array.find
  sameAsk
  (shortcut under remeasured)
  where
  sameAsk found = found.index == index && found.lowered == lowered

-- | The part at the index measured again, its branches hung as given.
contentAgain
  ∷ Under → Int → Lowered → Part → Either LayoutFailure StretchContent
contentAgain under index lowered part =
  under.line.measure.part { start: OrdinaryStart, lowered } index part
    >>= under.contentAt index

-- | The contents so far with one more.
added ∷ Measuring → StretchContent → Measuring
added so content = so { contents = Array.snoc so.contents content }
