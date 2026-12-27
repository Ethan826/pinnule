-- | The caller measures each conjunct and shared modifier at its share
-- | of the precision's steps. A fork holding coordinated modifiers is
-- | measured where drawn, then returned to the apex's axes (P2-T04b
-- | review 4, F2). Closing conjuncts place pending clauses before their
-- | span solve, and extend the final stretch to the common width
-- | (G2e1 rulings 1 to 3).
module Features.Layout.ForkPlaced
  ( Recursion
  , forkAt
  , plainLine
  , forkLine
  , forkLowered
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Array.NonEmpty as NonEmptyArray
import Domain.Diagram (Branch, Conjunct, Fork, Part(..), Role, closes)
import Domain.Fragment (Fragment, lower)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , fromInt
  , negateUnits
  )
import Domain.Optimization.LineWidths (Clearance)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Fork (ConjunctPlan, ForkParts, forkParts)
import Features.Layout.ForkArm (ArmLayout, printArms)
import Features.Layout.ForkRows (Wall, printedWallRows, wallRows)
import Features.Layout.InPlace (forkHolds)
import Features.Layout.Line (LinePlan, Measured, WordStart, linePlanAt)
import Features.Layout.LineStretch (StretchContent)
import Features.Layout.Precision
  ( ForkPrecisions
  , Precision
  , forkPrecisions
  , precisionAt
  )
import Features.Layout.ClauseLevel (conjunctLevel)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, halfStroke, settingsOf, sixteenthOfEm)

-- | How the caller measures a part on a line at y = 0, and at the height
-- | given, and hangs a branch from a point, each at a precision, and the
-- | role each branch is drawn in.
type Recursion =
  { part ∷ WordStart → Precision → Part → Either LayoutFailure Measured
  , partAt ∷
      WordStart → Precision → Units → Part → Either LayoutFailure Measured
  , branch ∷ Precision → Point → Branch → Either LayoutFailure Fragment
  , roleOf ∷ Branch → Role
  }

-- | What a fork's parts are measured with: the caller's measuring, the
-- | style, the height of its apex as drawn, each part's share of the
-- | steps, whether it is measured where it is drawn, and the role its
-- | lines are drawn in.
type Placing =
  { recursion ∷ Recursion
  , style ∷ Style
  , base ∷ Units
  , shares ∷ ForkPrecisions
  , inPlace ∷ Boolean
  , role ∷ Role
  , fork ∷ Fork
  }

-- | The fork at its precision, its apex at the origin, measured where it
-- | is drawn, with its apex at the height given, if it holds coordinated
-- | modifiers.
forkAt
  ∷ Recursion
  → Precision
  → Style
  → Units
  → Fork
  → Either LayoutFailure ForkParts
forkAt recursion precision style base fork = forkParts measures style fork
  where
  placing =
    { recursion
    , style
    , base
    , shares: forkPrecisions precision fork
    , inPlace: forkHolds fork
    , role: fork.role
    , fork
    }
  measures =
    { conjunct: conjunctLine placing
    , shared: sharedAt placing
    , roleOf: recursion.roleOf
    , inPlace: placing.inPlace
    }

-- | A slot's measuring as a line's: its fragment, nothing undrawn.
plainLine
  ∷ Either LayoutFailure SlotParts → Either LayoutFailure Measured
plainLine found = plainMeasured <$> found

-- | A fork's measuring as a line's.
forkLine ∷ Either LayoutFailure ForkParts → Either LayoutFailure Measured
forkLine found = forkMeasured <$> found

-- | A fork's measuring as a line's, lowered to the height given, its
-- | extent built anew there.
forkLowered
  ∷ Style
  → Units
  → Either LayoutFailure ForkParts
  → Either LayoutFailure Measured
forkLowered style height found = loweredLine <<< forkMeasured <$> found
  where
  loweredLine measured =
    measured { fragment = lowered style height measured.fragment }

-- | A conjunct's line at its share of the steps, with its pending
-- | clauses placed at this stopping level (P3-T02b ruling 5).
conjunctLine
  ∷ Placing
  → ArmLayout
  → Int
  → Units
  → Conjunct
  → Either LayoutFailure ConjunctPlan
conjunctLine placing arms index height conjunct =
  finished <$> linePlanAt style placing.role base closing rows
    partAtShare
    (Plain conjunct.first)
    conjunct.rest
  where
  style = placing.style
  base = if placing.inPlace then placing.base <> height else mempty
  closing = closes placing.fork.sides
  rows = rowsAt placing arms index base
  partAtShare start at =
    measure start (precisionAt (lineShares placing index) at)
  measure start =
    if placing.inPlace then atHeight start else placing.recursion.part start
  atHeight start share = placing.recursion.partAt start share base
  finished = planFor placing base

rowsAt
  ∷ Placing
  → ArmLayout
  → Int
  → Units
  → Array StretchContent
  → Array Clearance
rowsAt placing arms index base =
  if printArms arms then printedWallRows wall else kept
  where
  wall = wallAt placing index base
  kept = if closes wall.sides then wallRows wall else const []

wallAt ∷ Placing → Int → Units → Wall
wallAt placing index base =
  { sides: placing.fork.sides
  , first: index == 0
  , last: index == NonEmptyArray.length placing.fork.rest
  , hair: sixteenthOfEm (settingsOf style)
  , halfJoiner: halfStroke style placing.fork.joinerRole
  , bandHeight: (settingsOf style).bandHeight
  , height: base
  }
  where
  style = placing.style

planFor ∷ Placing → Units → LinePlan → ConjunctPlan
planFor placing base plan = { width: plan.width, atWidth }
  where
  atWidth width = finish (raised (plan.atWidth width))
  finish measured
    | closes placing.fork.sides = pure measured
    | otherwise = conjunctLevel placing.style placing.role measured
  raised measured
    | placing.inPlace = onOwnAxes measured
    | otherwise = measured
  onOwnAxes measured = measured
    { fragment = lowered placing.style (negateUnits base) measured.fragment }

-- | A shared modifier at its share of the steps, hung from the merged
-- | segment where it is drawn if the fork is measured in place.
sharedAt
  ∷ Placing → Point → Int → Branch → Either LayoutFailure Fragment
sharedAt placing attachment index
  | placing.inPlace = drawnShared placing attachment index
  | otherwise = levelShared placing attachment index

-- | The precision of each part of the conjunct's line.
lineShares ∷ Placing → Int → Array Precision
lineShares placing index =
  fromMaybe [] (Array.index placing.shares.lines index)

-- | The shared modifier hung from the merged segment with the apex at its
-- | height, given back with the apex at y = 0.
drawnShared
  ∷ Placing → Point → Int → Branch → Either LayoutFailure Fragment
drawnShared placing attachment index = sharedWhereDrawn placing.recursion
  placing.style
  placing.base
  (precisionAt placing.shares.shared index)
  attachment

-- | The shared modifier hung from the merged segment at y = 0.
levelShared
  ∷ Placing → Point → Int → Branch → Either LayoutFailure Fragment
levelShared placing attachment index =
  placing.recursion.branch (precisionAt placing.shares.shared index)
    attachment

-- | A shared modifier hung from the merged segment with the apex at the
-- | height given, then given back with the apex at y = 0.
sharedWhereDrawn
  ∷ Recursion
  → Style
  → Units
  → Precision
  → Point
  → Branch
  → Either LayoutFailure Fragment
sharedWhereDrawn recursion style base precision attachment branch =
  lowered style (negateUnits base)
    <$> recursion.branch precision (displace attachment down) branch
  where
  down = Offset { x: fromInt 0, y: base }

plainMeasured ∷ SlotParts → Measured
plainMeasured parts =
  { fragment: parts.fragment, gaps: [], words: Just parts.words.bounds }

forkMeasured ∷ ForkParts → Measured
forkMeasured found =
  { fragment: found.parts.fragment, gaps: found.gaps, words: Nothing }

-- | The fragment lowered by the distance, its extent built anew there.
lowered ∷ Style → Units → Fragment → Fragment
lowered style = lower (settingsOf style).bandHeight
