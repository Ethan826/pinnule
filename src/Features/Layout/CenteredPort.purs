-- | A line-end port on a plain phrase horizontal keeps the object's
-- | words centered when the port moves (G2c rulings 2 and 8).
module Features.Layout.CenteredPort
  ( hasCenteredPort
  , requestWidth
  , blockingGrowth
  , Growth
  , WidthRequest
  , noGrowth
  , nextGrowth
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram
  ( Baseline
  , Branch(..)
  , Conjunct
  , Fork
  , Part(..)
  , PhraseBranch
  , Port(..)
  , Slot
  )
import Domain.Diagram.Appositive (compoundOf, slotBranches)
import Domain.Extent (CornerPoint, bandsOf, extentOf)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, negateUnits)
import Domain.Primitive (Segment)
import Domain.Reserve (spanPast, withinReach)
import Domain.Shear (Heading(..), fromUnits, rayOn)
import Features.Layout.ConnectorLines (levelThrough, linesThrough)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.ObjectCenter (centerableSlot)
import Features.Layout.Precision (coordinationConjuncts)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

type WidthRequest = { width ∷ Units, excess ∷ Units }

-- | A word moves half the added width, rounded down. An extra unit may
-- | take one further measuring before that half-unit move is visible.
type Growth = { previous ∷ Maybe Units, earlier ∷ Maybe Units }

noGrowth ∷ Growth
noGrowth = { previous: Nothing, earlier: Nothing }

-- | Within a fixed floor, the maximum of two positive excesses must
-- | decrease every two measurings. This bounds the widening in units.
nextGrowth ∷ Growth → Units → Maybe Growth
nextGrowth growth excess =
  if decreases growth.previous || decreases growth.earlier then
    Just advanced
  else Nothing
  where
  decreases = maybe true (_ > excess)
  advanced = { previous: Just excess, earlier: growth.previous }

hasCenteredPort ∷ Baseline → Boolean
hasCenteredPort baseline = anyPart baseline.first baseline.rest

-- | The width the phrase needs when its port moves to the right.
requestWidth ∷ Fragment → Point → Point → Maybe WidthRequest
requestWidth level port moved =
  if xOf moved > xOf port then wanted level else Nothing
  where
  wanted fragment = map wider (Array.head (levelThrough port fragment))
  wider line =
    { width: xOf moved <> negateUnits (xOf line.from)
    , excess: xOf moved <> negateUnits (xOf port)
    }

-- | A stalled width search can occur if the run pushes the next branch
-- | right by Kennedy's band fit. Lower past that branch's affected
-- | shapes as well as those blocking the port ray.
blockingGrowth
  ∷ Style → Fragment → Point → Point → Array (Array CornerPoint)
blockingGrowth style level port moved = rayBlockers <> bandBlockers
  where
  ray = rayOn Upward (connectorWidth style) port (linesThrough port level)
  margin = fromUnits (sixteenthOfEm (settingsOf style))
  obstructs shape = maybe false (withinReach margin ray) (spanPast ray shape)
  rayBlockers = Array.filter obstructs level.shapes
  bandBlockers = maybe [] (runBlockers style level port moved)
    (Array.head (levelThrough port level))

runBlockers
  ∷ Style → Fragment → Point → Point → Segment → Array (Array CornerPoint)
runBlockers style level port moved through = Array.filter conflicts level.shapes
  where
  settings = settingsOf style
  bands polygon = bandsOf (extentOf settings.bandHeight polygon)
  run = bands (levelPolygon (through { from = port, to = moved }))
  conflicts polygon = Array.any sharesRun (bands polygon)
  sharesRun band = Array.any (shares band) run
  shares other strip = other.band == strip.band
    && other.interval.right > strip.interval.left
    && other.interval.left < strip.interval.right <> sixteenthOfEm settings

anyPart ∷ ∀ r. Part → Array { slot ∷ Part | r } → Boolean
anyPart first rest = partHasPort first || Array.any (partHasPort <<< _.slot)
  rest

partHasPort ∷ Part → Boolean
partHasPort part = case part of
  Plain slot → slotHasPort slot
  Forked fork → forkHasPort fork

slotHasPort ∷ Slot → Boolean
slotHasPort slot = branchesHavePort (slotBranches slot)
  || maybe false forkHasPort (compoundOf slot)

forkHasPort ∷ Fork → Boolean
forkHasPort fork = Array.any conjunctHasPort conjuncts
  || branchesHavePort fork.shared
  where
  conjuncts = Array.cons fork.first
    (map _.conjunct (NonEmptyArray.toArray fork.rest))

conjunctHasPort ∷ Conjunct → Boolean
conjunctHasPort conjunct = anyPart (Plain conjunct.first) conjunct.rest

branchesHavePort ∷ Array Branch → Boolean
branchesHavePort branches = Array.any branchHasPort branches

branchHasPort ∷ Branch → Boolean
branchHasPort branch = case branch of
  Slant slant → branchesHavePort slant.dependents
  Phrase phrase → phraseHasPort phrase
  Coordination joined → branchesHavePort (coordinationConjuncts joined)

phraseHasPort ∷ PhraseBranch → Boolean
phraseHasPort phrase = directPort || partHasPort phrase.object
  || branchesHavePort phrase.dependents
  || branchesHavePort phrase.phraseDependents
  where
  directPort = maybe false endsAtPort (centerableSlot phrase)
  endsAtPort slot = slot.port == LineEnd

xOf ∷ Point → Units
xOf (Point point) = point.x
