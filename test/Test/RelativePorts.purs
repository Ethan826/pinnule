-- | Where each port stands, read from the drawing's primitives alone
-- | (P3-T02b ruling 4; R2-1; the correction's F1). The relative word's
-- | label is the first with its text in its clause's run
-- | (`Test.RelativeRuns`), and the line holding it is the level stroke it
-- | stands on: a phrase's horizontal (D10, D11), the object's stretch at
-- | the line's end (DS03) or the subject's stretch (D08). The port lies
-- | on that stroke, and:
-- |
-- | - at the line's end, it is the stroke's right end;
-- | - before the divider, the line running on through it, it stands at
-- |   or past the label's right end, and the first upright stroke across
-- |   the line right of the label, the clause's subject divider, stands
-- |   right of it.
-- |
-- | That the stretch is no longer than its ray needs is `portFaults`'s
-- | check, a unit left (`Test.RelativeGeometry`).
module Test.RelativePorts (portFactsOf) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (snd)
import Domain.Geometry (Point)
import Domain.Primitive (Drawing, Label, Primitive, Segment)
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import Test.DrawingShapes (labelOf, segmentsOf)
import Test.Metrics (advanceIn)
import Test.RelativeDrawn (x, y)
import Test.RelativeRuns
  ( PortAt(..)
  , Relatives
  , Run
  , holds
  , runsOf
  , standsOn
  )

-- | Every fault of the row's ports, each named by its clause's verb.
portFactsOf ∷ TextMetrics → Relatives → Drawing → Array String
portFactsOf metrics row drawing = either pure
  (Array.concatMap (portFacts metrics row.port drawing))
  (runsOf drawing row.clauses)

-- | The faults of one clause's port.
portFacts ∷ TextMetrics → PortAt → Drawing → Run → Array String
portFacts metrics at drawing run = maybe
  [ named "no line under the relative" ]
  onLine
  (relativeLabel >>= lineOf)
  where
  primitives = Array.slice run.start run.end drawing.primitives
  port = run.connector.to
  named text = run.clause.verb <> ": " <> text
  relativeLabel = Array.find ((_ == run.clause.relative) <<< _.text)
    (Array.mapMaybe labelOf primitives)
  lineOf label = { label, line: _ } <<< snd <$> standsOn primitives label
  onLine found
    | not (holds port found.line) =
        [ named "the port is off the line the relative stands on" ]
    | otherwise = map named (placed metrics at primitives found port)

-- | The relative's label and the line it stands on.
type Found = { label ∷ Label, line ∷ Segment }

-- | Where on the relative's line the port stands, for the place given.
placed
  ∷ TextMetrics → PortAt → Array Primitive → Found → Point → Array String
placed metrics at primitives found port = case at of
  AtLineEnd
    | x port /= rightEnd found.line →
        [ "the port is not the right end of the relative's line" ]
    | otherwise → []
  BeforeDivider → beforeDivider metrics primitives found port

-- | The port at or past the label's end, the subject divider right of
-- | it.
beforeDivider
  ∷ TextMetrics → Array Primitive → Found → Point → Array String
beforeDivider metrics primitives found port =
  underLabel <> maybe [ "no subject divider after the relative" ] leftOf
    divider
  where
  underLabel = case advanceIn metrics found.label.text of
    Just advance
      | x port < x found.label.start + advance →
          [ "the port stands under the relative's label" ]
      | otherwise → []
    Nothing → [ "the relative's label has no width" ]
  divider = Array.head
    ( Array.sortWith (x <<< _.from)
        ( Array.filter across
            (Array.concatMap segmentsOf primitives)
        )
    )
  across segment = x segment.from == x segment.to
    && x segment.from > x found.label.start
    && spans (y found.line.from) segment
  leftOf segment
    | x segment.from <= x port =
        [ "the port is not left of the subject divider" ]
    | otherwise = []

-- | Whether the upright segment runs across the height, its ends apart.
spans ∷ BigInt → Segment → Boolean
spans height segment = min (y segment.from) (y segment.to) < height
  && height < max (y segment.from) (y segment.to)

rightEnd ∷ Segment → BigInt
rightEnd segment = max (x segment.from) (x segment.to)
