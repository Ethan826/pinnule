-- | Each clause dropped the least (P3-T02b's table; the correction's F2),
-- | on every row and every clause of it: the drop rule
-- | (`Domain.ReserveDrop`, an em / 16 in sheared columns a band wide),
-- | given the shapes read from the clause as drawn and from its level as
-- | drawn before it (`Test.RelativeRuns`), lets the clause stand where it
-- | is drawn and not a lattice step, 4 units, higher; a clause one step
-- | down, the least drop there is, has no higher place to try.
-- |
-- | G2e1 ruling 14 checks a closing conjunct's least drop at its initial
-- | placement, and clearance after the stretch has been recentered.
-- | The columns are bands on a grid fixed at u = 0, so the drop is found
-- | where layout found it, in its level's own frame, the level's line
-- | from the origin: the sentence's, as drawn; a relative clause's, its
-- | own line's left end the origin (DS07's inner clause); a fork
-- | conjunct's, the line its anchor lies on from the origin, that line
-- | held among the level's shapes as layout holds it while it places the
-- | conjunct's clauses, though the fork draws it later (DS05). There the
-- | level read is what was drawn before the clause, the sentence's line
-- | to the fork's right among it, which stands nowhere near the clause.
module Test.RelativeDrops (droppedLeast, polygonsOf, closingRuns) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (maybe)
import Domain.Extent (noExtent)
import Domain.Geometry (Units)
import Domain.Primitive (Drawing, Primitive, Segment)
import Domain.ReserveDrop (dropRange)
import Domain.Shear (toShearedParts)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes (labelOf, placedStroke, placedText, segmentsOf)
import Test.ForkReading (joinersOf)
import Test.Overlap (Polygon)
import Test.RelativeDrawn (x, y)
import Test.RelativeRuns (Relatives, Run, holds, runsOf)

-- | Where a level's frame stands in the drawing, and the line it holds
-- | that the drawing draws only later.
type Frame = { x ∷ BigInt, y ∷ BigInt, held ∷ Array Segment, closing ∷ Boolean }

-- | Every clause of the row drawn as low as the drop rule needs, and no
-- | lower; each fault named by the clause's verb.
droppedLeast ∷ TextMetrics → Style → Relatives → Drawing → Array String
droppedLeast metrics style relatives drawing = either pure
  (Array.concatMap (leastFaults metrics style drawing))
  (runsOf drawing relatives.clauses)

-- | Every run whose final drawing is exempt from the least-depth check
-- | must be accounted for by the initial-placement check.
closingRuns ∷ Drawing → Array Run → Array Run
closingRuns drawing = Array.filter (_.closing <<< frameOf drawing)

-- | The faults of one clause's drop.
leastFaults ∷ TextMetrics → Style → Drawing → Run → Array String
leastFaults metrics style drawing run = maybe [ named "no drop clears it" ]
  rangeFaults
  (dropRange (droppingOf style) (sideOf levelShapes) (sideOf clauseShapes))
  where
  rangeFaults range
    | toShearedParts range.least > zero = [ named "drawn too high" ]
    | toShearedParts range.least <= step && not oneStep && not frame.closing =
        [ named "a step higher still clears" ]
    | otherwise = []
  frame = frameOf drawing run
  level = Array.slice run.levelStart run.start drawing.primitives
  clause = Array.slice run.start run.end drawing.primitives
  levelShapes = map (inFrame frame)
    ( polygonsOf metrics level
        <> Array.mapMaybe (_.polygon <<< placedStroke) frame.held
    )
  clauseShapes = map (inFrame frame) (polygonsOf metrics clause)
  sideOf shapes = { shapes, rays: [], shelf: [], extent: noExtent }
  named text = run.clause.verb <> ": " <> text
  oneStep = y run.connector.to - y run.connector.from == BigInt.fromInt 56
  step = BigInt.fromInt (-863058560)

-- | The frame of the level the clause was placed at.
frameOf ∷ Drawing → Run → Frame
frameOf drawing run = framed unit
  where
  framed _
    | run.levelStart > 0 = enclosing
    | drawnBefore = sentence
    | otherwise = heldConjunct
  enclosing = maybe sentence fromLine
    (Array.head (levelStrokes (Array.slice run.levelStart run.start all)))
  heldConjunct = maybe sentence conjunct
    (Array.find (holds run.connector.from) (levelStrokes all))
  all = drawing.primitives
  sentence = { x: zero, y: zero, held: [], closing: false }
  drawnBefore = Array.any (holds run.connector.from)
    (levelStrokes (Array.slice 0 run.start all))
  fromLine line = { x: leftOf line, y: y line.from, held: [], closing: false }
  conjunct line = (fromLine line)
    { held = [ line ], closing = closingLine drawing line }
  leftOf line = min (x line.from) (x line.to)

-- | A closing conjunct is either an outer corner's horizontal or an
-- | inner line ending at that fork's joiner. The classification uses
-- | the drawn frame, independently of the layout's fork representation.
closingLine ∷ Drawing → Segment → Boolean
closingLine drawing line = Array.any within closingPairs
  where
  arms = Array.filter rightArm (Array.concatMap segmentsOf drawing.primitives)
  closingPairs = do
    upper ← arms
    lower ← arms
    Array.filter
      ( const
          ( upper.to == lower.to && y upper.from < y upper.to
              && y lower.from > y lower.to
          )
      )
      [ { upper, lower } ]
  joiners = joinersOf drawing
  within { upper, lower } = line.to == upper.from || line.to == lower.from
    ||
      ( y upper.from < y line.from && y lower.from > y line.from
          &&
            ( x line.to == x upper.from || Array.any
                (matchingJoiner upper lower)
                joiners
            )
      )
  matchingJoiner upper lower joiner = x joiner.from == x line.to
    && y joiner.from == y upper.from
    && y joiner.to == y lower.from
  rightArm segment = across > zero && down /= zero
    && BigInt.fromInt 4 * across == BigInt.fromInt 3 * max down (negate down)
    where
    across = x segment.to - x segment.from
    down = y segment.to - y segment.from

-- | Every level stroke the primitives draw, in their order.
levelStrokes ∷ Array Primitive → Array Segment
levelStrokes primitives = Array.filter level
  (Array.concatMap segmentsOf primitives)
  where
  level segment = y segment.from == y segment.to

-- | The polygon, in corner parts, moved into the frame.
inFrame ∷ Frame → Polygon → Polygon
inFrame frame = map moved
  where
  -- Twice LCM(5, 65, 73, 29) = 275210 corner parts (G4a R12).
  ten = BigInt.fromInt 275210
  moved vertex = { x: vertex.x - ten * frame.x, y: vertex.y - ten * frame.y }

-- | What the drop keeps between a clause and its level: an em / 16, in
-- | sheared columns a band wide, as layout keeps it.
droppingOf ∷ Style → { gap ∷ Units, column ∷ Units }
droppingOf style = { gap: sixteenthOfEm settings, column: settings.bandHeight }
  where
  settings = settingsOf style

-- | Every stroke's and label's polygon.
polygonsOf ∷ TextMetrics → Array Primitive → Array Polygon
polygonsOf metrics primitives = Array.mapMaybe _.polygon
  ( map placedStroke (Array.concatMap segmentsOf primitives)
      <> map (placedText metrics) (Array.mapMaybe labelOf primitives)
  )
