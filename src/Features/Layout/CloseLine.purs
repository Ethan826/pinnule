-- | G4c: a subject's last modifier beside the divider. Where the print
-- | tucks the slant close beside the subject divider and starts its word
-- | just past the divider's lower end, Pinnule may draw the line that way
-- | when it is shorter (Key pp. 42 to 47; G4c rulings 1 and 4).
-- |
-- | The close line applies when the line's first part is a plain slot
-- | with at least one modifier, no appositive and no relative clause
-- | anywhere in it, and a subject divider follows it. Its last branch's
-- | word is measured again starting at the lowered start
-- | (`Features.Layout.DividerStart`); for that slot and that divider
-- | alone, the occupied-band fit is replaced by the least distance of at
-- | least 0.95 tall letters at which every shape of the slot keeps an em
-- | / 16 from the divider's stroke (`Features.Layout.CloseWindow`), and
-- | the line is solved again with every other part as measured. A slot
-- | whose phrases pass under the next (G4d) keeps their steps. The
-- | close line is taken only if its solve succeeds, the divider stands
-- | in no forbidden interval and no more than 1.2 tall letters from the
-- | last attachment, and the line is strictly shorter; otherwise the
-- | ordinary line stands. A slot holding a clause is never measured a
-- | second time, so the work cannot multiply through nested clauses.
module Features.Layout.CloseLine (Line, closerLine, closeMayApply) where

import Prelude

import Data.Array as Array
import Data.Either (hush)
import Data.Maybe (Maybe(..), fromMaybe, isNothing, maybe)
import Domain.Diagram (Divider(..), Part(..), Role, Slot)
import Domain.Diagram.Clauses (slotHoldsClause)
import Domain.Geometry (Units, fromBigInt)
import Domain.Optimization.LineWidths (Clearance)
import Features.Layout.CloseWindow
  ( Outcome
  , Window
  , accepted
  , closeFit
  , windowOf
  )
import Features.Layout.LineMeasure (Lowered, MeasurePart, WordStart(..))
import Features.Layout.LinePlacement (Solved, solvedWidth, solvedWith)
import Features.Layout.LineStretch
  ( DividerContent
  , StretchContent
  , clearancesWith
  , contentOf
  )
import Features.Layout.Style (Style)

-- | What a line is solved from: the style, its role and height, the rows
-- | its frame adds, how it measures its parts, its first part, how far
-- | down that part's branches hang (G4d), and its dividers standing at
-- | x = 0.
type Line =
  { style ∷ Style
  , lineRole ∷ Role
  , height ∷ Units
  , rows ∷ Array StretchContent → Array Clearance
  , measure ∷ MeasurePart
  , first ∷ Part
  , lowered ∷ Lowered
  , dividers ∷ Array DividerContent
  }

-- | The close line, where it applies and is taken; otherwise the
-- | ordinary line given.
closerLine ∷ Line → Solved → Solved
closerLine line ordinary = fromMaybe ordinary (closeSolved line ordinary)

-- | Whether the close line may apply to the line, whatever its first
-- | part's branches: step 2, below.
closeMayApply ∷ Line → Boolean
closeMayApply line = maybe false (closeApplies line.first)
  (Array.head line.dividers)

-- | The close line, solved and checked, or nothing.
closeSolved ∷ Line → Solved → Maybe Solved
closeSolved line ordinary = do
  divider ← Array.head line.dividers
  guard (closeApplies line.first divider)
  measured ← hush
    ( line.measure.part { start: LoweredStart, lowered: line.lowered } 0
        line.first
    )
  content ← hush (contentOf line.style line.lineRole line.height 0 measured)
  window ← windowOf line.style content.part divider.fragment
  contents ← Array.updateAt 0 content ordinary.prepared.contents
  solved ← solvedWith (rowsFor line window)
    (ordinary.prepared { contents = contents })
  outcome ← outcomeOf solved ordinary
  guard (accepted window outcome)
  pure solved

-- | Nothing unless the condition holds, to stop a search where it fails.
guard ∷ Boolean → Maybe Unit
guard condition = if condition then Just unit else Nothing

-- | Step 2: a plain slot with a modifier, no appositive and no clause,
-- | before a subject divider.
closeApplies ∷ Part → DividerContent → Boolean
closeApplies first divider = case first, divider.divider of
  Plain slot, SubjectPredicate _ → closeSlot slot
  _, _ → false

closeSlot ∷ Slot → Boolean
closeSlot slot = not (Array.null slot.branches)
  && isNothing slot.appositive
  && not (slotHoldsClause slot)

-- | Every row of the line, the first pair's fit replaced, and the rows
-- | its frame adds.
rowsFor ∷ Line → Window → Array StretchContent → Array Clearance
rowsFor line window contents =
  clearancesWith (closeFit line.style window) line.style contents
    line.dividers
    <> line.rows contents

-- | Where the solve stands the divider from the first part's origin, the
-- | line's width, and the ordinary line's.
outcomeOf ∷ Solved → Solved → Maybe Outcome
outcomeOf solved ordinary = outcomeAt <$> Array.head solved.solution
  where
  outcomeAt placement =
    { position: fromBigInt (placement.width - placement.offset)
    , width: solvedWidth solved
    , ordinary: solvedWidth ordinary
    }
