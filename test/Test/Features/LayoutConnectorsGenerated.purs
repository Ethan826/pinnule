-- | The generated property of placing pending clauses (P3-T02a ruling
-- | 7), the check of the supervising session's oracles (`connectors.py`,
-- | `depths.py`, `ports.py`) ported, not their procedure: random levels
-- | (`Test.ConnectorPlans`), each clause's port moved by the port rule
-- | beside its word and divider; the clauses placed by `placePending`;
-- | and the result checked apart from layout's code: no two bodies
-- | sharing area, no connector crossing a stroke or label, every
-- | connector on the lattice from its anchor to its port, every clause
-- | planned drawn, and no clause refused.
-- |
-- | A level a planned clause of which finds no anchor is discarded and
-- | drawn again, never checked without its clause (review 4, F5). A
-- | check of the generator, on levels as built, shows it reaching anchors
-- | at two depths or more, three clauses or more, an anchor deeper than
-- | one to its left, and, in at least `slantFloor` levels of 200, a slant
-- | leaning under an anchor right of its top; and that no more than
-- | `discardCeiling` of 200 are discarded.
module Test.Features.LayoutConnectorsGenerated
  ( layoutConnectorsGenerated
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either, note)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Domain.Geometry (Point(..), Units, toBigInt)
import Domain.Primitive (Primitive(..))
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Test.ConnectorLevels (Level, SlotPlan, anchoredLevel)
import Test.ConnectorPlaced (checkedPlacing, faultsOf, latticeFaults)
import Test.ConnectorPlans (genPlans)
import Test.LayoutFixtures (referenceStyle)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck (Result, (<?>))
import Test.QuickCheck.Gen (Gen, randomSample')
import Test.Sampled (SampledGroup, Sizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | 20 arrangements in the fast tier, 1000 in the slow (ruling 7).
arrangementSizes ∷ Sizes
arrangementSizes = { small: 20, full: 1000 }

-- | How many arrangements the generator's reach is judged on.
reachSizes ∷ Sizes
reachSizes = { small: 200, full: 200 }

layoutConnectorsGenerated ∷ SampledGroup
layoutConnectorsGenerated =
  { path: [ "Features.Layout.Connector, generated" ]
  , checks:
      [ sampled reachSizes
          "the generator reaches two depths, three clauses, a slant under"
          reaches
      , property arrangementSizes
          "places every clause uncrossed, on the lattice, anchor to port"
          (placedClear <$> genAccepted)
      ]
  }

-- | A level drawn and the plans it was built from: built only if every
-- | planned clause found its anchor.
type Sample = { plans ∷ Array SlotPlan, level ∷ Either String Level }

-- | How many levels in a row may be discarded before the sample fails:
-- | at the rate measured, under 3 in 5, 60 in a row come once in 10^13.
retries ∷ Int
retries = 60

-- | How many levels of the 200 sampled must have a slant leaning under
-- | an anchor right of its top: 42 did when measured (review 4, F5), and
-- | 15 lies over four standard deviations below that.
slantFloor ∷ Int
slantFloor = 15

-- | How many levels of the 200 sampled may be discarded: 112 were when
-- | measured, and 150 lies over five standard deviations above that.
discardCeiling ∷ Int
discardCeiling = 150

-- | A level every planned clause of which reaches `placePending`: plans
-- | whose clause finds no anchor are discarded and drawn again, never
-- | built without it (review 4, F5); after `retries` in a row, a failure.
genAccepted ∷ Gen Sample
genAccepted = tried retries
  where
  tried left = genPlans >>= accepted left
  accepted left plans
    | discarded (built plans) = again left plans
    | otherwise = pure (sampleOf plans)
  again left plans
    | left > 0 = tried (fewer left)
    | otherwise = pure (exhausted plans)
  fewer left = left - 1
  exhausted plans = { plans, level: Left "no level found its anchors" }

-- | The plans and the level built from them, or why none was.
sampleOf ∷ Array SlotPlan → Sample
sampleOf plans =
  { plans, level: built plans >>= note "a planned clause found no anchor" }

-- | Whether the level was discarded: a planned clause found no anchor.
discarded ∷ Either String (Maybe Level) → Boolean
discarded outcome = case outcome of
  Right Nothing → true
  _ → false

-- | The level, `Nothing` when a planned clause finds no anchor.
built ∷ Array SlotPlan → Either String (Maybe Level)
built plans = do
  style ← force referenceStyle
  anchoredLevel style referenceMetrics plans

-- | How many clauses the plans hang.
plannedCount ∷ Array SlotPlan → Int
plannedCount plans = Array.length (Array.mapMaybe _.clause plans)

-- | The level built, its clauses placed and checked: every clause
-- | planned drawn, with its connector, and none crossing.
placedClear ∷ Sample → Result
placedClear sample = either failed passed checked
  where
  checked = do
    style ← force referenceStyle
    level ← sample.level
    checkedPlacing style level
  failed reason = false <?> reason
  passed result = Array.null (faultsIn result) <?> joinWith "; "
    (faultsIn result)
  faultsIn result = (faultsOf referenceMetrics result.placed).faults
    <> (latticeFaults result).faults
    <> countFault result
  countFault result =
    countFaults (plannedCount sample.plans)
      (Array.length result.placed.connectors)

-- | None, or the fault of fewer or more clauses drawn than planned.
countFaults ∷ Int → Int → Array String
countFaults planned drawn
  | planned == drawn = []
  | otherwise = [ countMismatch planned drawn ]

countMismatch ∷ Int → Int → String
countMismatch planned drawn =
  show planned <> " clauses planned, " <> show drawn <> " drawn"

-- | Over a sample of plans and the levels built from them: whether some
-- | level has anchors at two depths or more, three clauses or more, and
-- | an anchor deeper than one to its left; whether at least `slantFloor`
-- | have a slant under an anchor; and whether no more than
-- | `discardCeiling` plans were discarded.
reaches ∷ Int → Aff Unit
reaches size = do
  sample ← liftEffect (randomSample' size genPlans)
  let
    outcomes = map built sample
    levels = Array.mapMaybe (either (const Nothing) identity) outcomes
    discards = Array.length (Array.filter discarded outcomes)
  reachOf levels discards
    `shouldEqual`
      { twoDepths: true
      , threeClauses: true
      , deeperRight: true
      , slantsUnder: true
      , discardsWithin: true
      }
  where
  reachOf levels discards =
    { twoDepths: Array.any ((_ >= 2) <<< depthCount) levels
    , threeClauses: Array.any ((_ >= 3) <<< Array.length <<< _.anchors) levels
    , deeperRight: Array.any deeperToTheRight levels
    , slantsUnder:
        Array.length (Array.filter slantUnderAnchor levels) >= slantFloor
    , discardsWithin: discards <= discardCeiling
    }

-- | Whether a slant of the level, a stroke drawn neither level nor
-- | upright, or the slant of a corner, passes under an anchor right of
-- | its top: the oracle's case of a slant leaning under a later word
-- | (`ports.py`), counted on the level as built. The level keeps no
-- | slot's bounds, so a slot's own slant under a later point of its own
-- | word counts too.
slantUnderAnchor ∷ Level → Boolean
slantUnderAnchor level = Array.any under
  (Array.mapMaybe slantOf level.level.primitives)
  where
  under slant = Array.any (passesUnder slant) level.anchors
  slantOf primitive = case primitive of
    SegmentPrimitive segment → leaning segment.from segment.to
    CornerPrimitive corner → leaning corner.from corner.corner
    _ → Nothing
  leaning (Point from) (Point to)
    | from.x /= to.x && from.y /= to.y = Just (downward from to)
    | otherwise = Nothing
  downward a b
    | a.y < b.y = { top: a, bottom: b }
    | otherwise = { top: b, bottom: a }

-- | Whether the slant, its top left of the anchor and its bottom right of
-- | it, passes below the anchor there.
passesUnder
  ∷ { top ∷ { x ∷ Units, y ∷ Units }, bottom ∷ { x ∷ Units, y ∷ Units } }
  → Point
  → Boolean
passesUnder { top, bottom } (Point anchor) = big top.x < x
  && x < big bottom.x
  && (y - big top.y) * (big bottom.x - big top.x)
    < (x - big top.x) * (big bottom.y - big top.y)
  where
  big = toBigInt
  x = big anchor.x
  y = big anchor.y

depthCount ∷ Level → Int
depthCount level = Array.length (Array.nub (map yOf level.anchors))
  where
  yOf (Point point) = point.y

-- | Whether some anchor lies right of another and deeper.
deeperToTheRight ∷ Level → Boolean
deeperToTheRight level = Array.any deeperThanAny level.anchors
  where
  deeperThanAny (Point anchor) = Array.any (beneath anchor) level.anchors
  beneath anchor (Point other) = anchor.x > other.x && anchor.y > other.y
