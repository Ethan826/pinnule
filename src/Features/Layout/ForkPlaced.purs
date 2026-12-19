-- | A fork measured for the caller (`Features.Layout.Branch`), which
-- | passes in how it measures a part and hangs a branch, so that a fork
-- | inside a conjunct, or a phrase inside a fork, to any depth, is
-- | measured by the same rules. Each conjunct's line is measured as a
-- | line of parts at its share of the precision's steps, each shared
-- | modifier hung from the merged segment at its own share, in the order
-- | the fork records them (`Features.Layout.Precision`).
-- |
-- | A fork that holds coordinated modifiers (`Features.Layout.InPlace`)
-- | is measured where it is drawn (P2-T04b review round 4, F2): its apex
-- | at the height given, each conjunct's line, its dividers and parts,
-- | at the height its stacking gives it below that
-- | (`Features.Layout.ForkHeights`), each shared modifier hung from the
-- | merged segment there, and each then given back with the apex at
-- | y = 0, its extent built anew there, to be lowered again to where it
-- | is drawn. Any other fork is measured with its apex and every line at
-- | y = 0, as before, the height given unused.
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
import Domain.Diagram (Branch, Conjunct, Fork, Part(..), Role)
import Domain.Fragment (Fragment, lower)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , fromInt
  , negateUnits
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Fork (ForkParts, forkParts)
import Features.Layout.InPlace (forkHolds)
import Features.Layout.Line (Measured, lineAt)
import Features.Layout.Precision
  ( ForkPrecisions
  , Precision
  , forkPrecisions
  , precisionAt
  )
import Features.Layout.ClauseLevel (conjunctLevel)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, settingsOf)

-- | How the caller measures a part on a line at y = 0, and at the height
-- | given, and hangs a branch from a point, each at a precision, and the
-- | role each branch is drawn in.
type Recursion =
  { part ∷ Precision → Part → Either LayoutFailure Measured
  , partAt ∷ Precision → Units → Part → Either LayoutFailure Measured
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

-- | A conjunct's line at its share of the steps: measured where it is
-- | drawn, at the apex's height and the height given from it, if the
-- | fork is measured in place, otherwise with its line at y = 0; the
-- | stopping level of the clauses pending on it (P3-T02b ruling 5).
conjunctLine
  ∷ Placing → Int → Units → Conjunct → Either LayoutFailure Measured
conjunctLine placing index height conjunct =
  measuredLine >>= conjunctLevel placing.style placing.role
  where
  measuredLine
    | placing.inPlace = drawnLine placing index height conjunct
    | otherwise = levelLine placing index conjunct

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

-- | The conjunct's line measured with its line at the apex's height and
-- | the height given from it, given back with its line at y = 0.
drawnLine
  ∷ Placing → Int → Units → Conjunct → Either LayoutFailure Measured
drawnLine placing index height = lineWhereDrawn placing.recursion
  placing.style
  placing.role
  (placing.base <> height)
  (lineShares placing index)

-- | The conjunct's line measured with its line at y = 0.
levelLine ∷ Placing → Int → Conjunct → Either LayoutFailure Measured
levelLine placing index conjunct = lineAt placing.style placing.role (fromInt 0)
  partAtShare
  (Plain conjunct.first)
  conjunct.rest
  where
  line = lineShares placing index
  partAtShare at = placing.recursion.part (precisionAt line at)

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

-- | A conjunct's line measured with its line at the height given, then
-- | given back with its line at y = 0.
lineWhereDrawn
  ∷ Recursion
  → Style
  → Role
  → Units
  → Array Precision
  → Conjunct
  → Either LayoutFailure Measured
lineWhereDrawn recursion style role height line conjunct =
  raised <$> lineAt style role height partAtShare (Plain conjunct.first)
    conjunct.rest
  where
  partAtShare index = recursion.partAt (precisionAt line index) height
  raised measured =
    measured { fragment = lowered style (negateUnits height) measured.fragment }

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
