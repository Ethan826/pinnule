-- | A crowded subject's line solved whole, with rows its frame adds
-- | (G4c procedure step 5): the line drawn, the ordinary line drawn with
-- | every lowered measuring refused, and the close candidate the solve
-- | weighed, worked again from the window's published parts. Drawn with
-- | the fixed metric at 1600 and the reference settings, the tall letter
-- | given.
module Test.CloseSolveFixtures
  ( Rows
  , Drawn
  , Lines
  , Candidate
  , styleWithTall
  , linesOf
  , candidateOf
  , attachmentOf
  , dividerPast
  , widthAtLeast
  , withBox
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either, note)
import Data.Maybe (Maybe, fromMaybe)
import Data.TraversableWithIndex (traverseWithIndex)
import Data.Variant (Variant)
import Domain.Diagram (Divider(..), Part(..), Role(..))
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, boxOf, fromBigInt, fromInt, toBigInt)
import Domain.Optimization.LineWidths (Clearance, Location(..))
import Domain.Primitive (Primitive)
import Domain.TextMetrics (mkLength, noLength)
import Features.Layout.Branch (lineMeasure)
import Features.Layout.CloseWindow (Window, closeFit, windowOf)
import Features.Layout.Dividers (dividerFragment)
import Features.Layout.Line
  ( MeasurePart
  , WordStart(..)
  , linePlanAt
  , ordinarily
  )
import Features.Layout.LinePlacement (solvedWidth, solvedWith)
import Features.Layout.LineStretch (StretchContent, clearancesWith, contentOf)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Features.Layout.TextBox (boxPolygon)
import Test.CloseLineFixtures (crowdedSlot, refusing, subjectRest)
import Test.Metrics (referenceMetrics)

-- | What the frame adds to the line's rows.
type Rows = Array StretchContent → Array Clearance

-- | A line's width and what it draws at that width.
type Drawn = { width ∷ Units, primitives ∷ Array Primitive }

-- | The line drawn, and the ordinary line.
type Lines = { drawn ∷ Drawn, ordinary ∷ Drawn }

-- | Where the close candidate's solve stands the divider from the first
-- | part's origin, the candidate's width, and its window.
type Candidate = { position ∷ Units, width ∷ Units, window ∷ Window }

-- | The fixed metric at 1600 with the reference settings and the tall
-- | letter given.
styleWithTall ∷ Int → Either String Style
styleWithTall tall = lmap show
  ( mkStyle
      ( referenceMetrics
          { tallLetter = fromMaybe noLength (mkLength (fromInt tall)) }
      )
      (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )

-- | The crowded subject's line, measured as given and with every lowered
-- | measuring refused, under the frame's rows.
linesOf ∷ Style → MeasurePart → Rows → Either String Lines
linesOf style measure rows = do
  drawn ← drawnWith measure
  ordinary ← drawnWith (refusing style)
  pure { drawn, ordinary }
  where
  drawnWith measuring = lmap show
    ( drawnOf <$> linePlanAt style Primary mempty false rows measuring
        (Plain crowdedSlot)
        subjectRest
    )
  drawnOf plan =
    { width: plan.width
    , primitives: (plan.atWidth plan.width).fragment.primitives
    }

-- | The close candidate as the line weighs it: the subject measured
-- | lowered, the first pair bound by the window, every other row as
-- | measured, and the frame's rows.
candidateOf ∷ Style → MeasurePart → Rows → Either String Candidate
candidateOf style measure rows = do
  measured ← lmap show (traverseWithIndex (measure.part ordinarily) parts)
  contents ← lmap show
    (traverseWithIndex (contentOf style Primary mempty) measured)
  lowered ← loweredContent style measure
  window ← note "no window" (windowOf style lowered.part (dividerAt style))
  let replaced = fromMaybe contents (Array.updateAt 0 lowered contents)
  solved ← note "no close solve"
    (solvedWith (closeRows window) { contents: replaced, clauses: [] })
  first ← note "no placement" (Array.head solved.solution)
  pure
    { position: fromBigInt (first.width - first.offset)
    , width: solvedWidth solved
    , window
    }
  where
  parts = Array.cons (Plain crowdedSlot) (map _.slot subjectRest)
  closeRows window contents =
    clearancesWith (closeFit style window) style contents
      [ { divider: SubjectPredicate Primary, fragment: dividerAt style } ]
      <> rows contents

-- | The last attachment of the crowded subject measured lowered, from
-- | the origin the line places it by.
attachmentOf ∷ Style → MeasurePart → Either String Units
attachmentOf style measure = do
  content ← loweredContent style measure
  note "no attachment" (lastX content.part.fragment.anchors.attachments)

-- | The crowded subject measured lowered, as the line holds it.
loweredContent ∷ Style → MeasurePart → Either String StretchContent
loweredContent style measure = lmap show
  ( measure.part { start: LoweredStart, lowered: [] } 0 (Plain crowdedSlot)
      >>= contentOf style Primary mempty 0
  )

-- | The subject divider standing at x = 0.
dividerAt ∷ Style → Fragment
dividerAt style = dividerFragment style
  { divider: SubjectPredicate Primary, height: mempty, lineRole: Primary }

-- | A frame row standing the subject divider at least the position given
-- | from the subject's origin.
dividerPast ∷ Units → Rows
dividerPast position _ =
  [ { first: Content 0, last: Boundary 1, bound: toBigInt position } ]

-- | A frame row making the whole line of two parts at least the width
-- | given.
widthAtLeast ∷ Units → Rows
widthAtLeast width _ =
  [ { first: Boundary 0, last: Boundary 2, bound: toBigInt width } ]

-- | The line's measuring, a box added to the lowered measurement's
-- | shapes from the distances given past its last attachment, from 300
-- | to 400 below the line.
withBox ∷ Style → { from ∷ Int, to ∷ Int } → MeasurePart
withBox style past = usual { part = boxedPart }
  where
  usual = lineMeasure style Primary
  boxedPart asked index part = case asked.start of
    LoweredStart → map boxed (usual.part asked index part)
    OrdinaryStart → usual.part asked index part
  boxed found = found
    { fragment = found.fragment
        { shapes = found.fragment.shapes
            <> Array.fromFoldable
              (box <$> lastX found.fragment.anchors.attachments)
        }
    }
  box attachment = boxPolygon
    ( boxOf (at (attachment <> fromInt past.from) (fromInt 300))
        (at (attachment <> fromInt past.to) (fromInt 400))
    )
  at x y = Point { x, y }

lastX ∷ Array Point → Maybe Units
lastX points = (\(Point point) → point.x) <$> Array.last points
