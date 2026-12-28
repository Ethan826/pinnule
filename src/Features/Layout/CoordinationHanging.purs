-- | Where joined modifiers' conjuncts hang from (G4b steps 3 and 5;
-- | `Features.Layout.Coordination`). The last hangs from the line itself,
-- | exactly as it would if it were not joined, with the support it is
-- | given; its slant runs on through the dashed line. Should it not reach
-- | the dashed line's lower edge, it is hung again reaching the first
-- | lattice step at or below that edge: a slant drawn that long, a phrase
-- | with its junction no higher (`Features.Layout.Lowering`, `FromStep`).
-- | A phrase's reach is its slant's drawn end, the tail past its junction
-- | included (ruling R19). In EB Garamond no phrase needs it: its junction
-- | lies more than three tall letters along its slant, and the dashed
-- | line crosses at about 1.74. A font whose descent reaches far below
-- | the line can need it (`Test.Features.LayoutCoordinatedDeep`). Every
-- | other conjunct hangs from the point where its slant meets
-- | the lattice at or below the dashed line's center, with that line's
-- | lower edge as its support.
-- |
-- | A last conjunct whose own word has a modifier hangs below the dashed
-- | line as every other conjunct does, its slant above that line a stroke
-- | of its own (owner's ruling R13, 2026-12-27; no original in the *Key*
-- | shows one). A lowered start beside a divider then does nothing, since
-- | its word starts lower still. A modifier of a whole phrase hangs below
-- | its junction and does not count.
module Features.Layout.CoordinationHanging
  ( Prepared
  , hungBelow
  , hungLast
  , hungUnlowered
  , preparedUnlowered
  , lastHangsBelow
  , splitRows
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Diagram (Branch(..))
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Offset(..)
  , Units
  , displace
  , fromInt
  , negateUnits
  , times
  )
import Features.Layout.CoordinationSpacing
  ( Margins
  , edgeSteps
  , hangingSteps
  , lineDepth
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging)
import Features.Layout.Lowering
  ( Lowerable
  , Lowering(..)
  , PrepareConjunct
  )
import Features.Layout.ObjectCache (Kept, noObjects)
import Features.Layout.PhraseLine (tailSteps)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Style (Style)

-- | A conjunct made ready, and hung once where it hangs, lowered nowhere,
-- | with the objects that hanging measured.
type Prepared = { ready ∷ Lowerable, kept ∷ Kept Fragment }

-- | Where each conjunct before the last hangs from: the coordination's
-- | attachment moved down the slant to the dashed line's lattice point,
-- | the dashed line's lower edge its support.
hungBelow ∷ Margins → Hanging → Hanging
hungBelow margins hanging =
  hanging
    { attachment = displace hanging.attachment offset
    , support = UnderDash edge
    }
  where
  offset@(Offset point) = stepsDown (hangingSteps margins)
  edge = lineDepth margins <> margins.halfConnector <> negateUnits point.y

-- | Whether the last conjunct hangs below the dashed line, as the others
-- | do: its own word, a slant's or a preposition's, has a modifier.
lastHangsBelow ∷ Branch → Boolean
lastHangsBelow branch = case branch of
  Slant slant → not (Array.null slant.dependents)
  Phrase phrase → not (Array.null phrase.dependents)
  Coordination _ → false

-- | The conjuncts hung below the dashed line, each drawn with its slant
-- | from the line, and the one hung from the line itself, if any: the
-- | last, unless it hangs below as the others do.
splitRows
  ∷ ∀ a. Boolean → NonEmptyArray a → { below ∷ Array a, fromLine ∷ Array a }
splitRows lastBelow rows
  | lastBelow = allBelow rows
  | otherwise = lastFromLine rows

-- | The last conjunct hung: below the dashed line, as the others are, if
-- | its own word has a modifier, and else from the line itself.
hungLast
  ∷ PrepareConjunct
  → Style
  → Margins
  → Hanging
  → Int
  → Branch
  → Either LayoutFailure Fragment
hungLast prepare style margins hanging index branch
  | lastHangsBelow branch =
      hungUnlowered prepare (hungBelow margins hanging) index branch
  | otherwise = hungFromLine prepare style margins hanging index branch

-- | A conjunct made ready where it hangs and hung there, lowered nowhere.
hungUnlowered
  ∷ PrepareConjunct
  → Hanging
  → Int
  → Branch
  → Either LayoutFailure Fragment
hungUnlowered prepare hanging index branch =
  _.kept.value <$> preparedUnlowered prepare hanging index branch

-- | A conjunct made ready where it hangs and hung there once, lowered
-- | nowhere, with what that hanging measured: what its placement starts
-- | from, so that nothing is prepared or measured twice (coordinator's
-- | ruling R24, 2026-12-27).
preparedUnlowered
  ∷ PrepareConjunct
  → Hanging
  → Int
  → Branch
  → Either LayoutFailure Prepared
preparedUnlowered prepare hanging index branch = do
  ready ← prepare index hanging branch
  kept ← ready.hang Nothing noObjects
  pure { ready, kept }

-- | Every row hung below the dashed line.
allBelow ∷ ∀ a. NonEmptyArray a → { below ∷ Array a, fromLine ∷ Array a }
allBelow rows = { below: NonEmptyArray.toArray rows, fromLine: [] }

-- | The rows before the last hung below the dashed line, the last from the
-- | line itself.
lastFromLine ∷ ∀ a. NonEmptyArray a → { below ∷ Array a, fromLine ∷ Array a }
lastFromLine rows =
  { below: NonEmptyArray.init rows, fromLine: [ NonEmptyArray.last rows ] }

-- | The last conjunct, hung from the line as it would hang unjoined, its
-- | slant reaching at least the dashed line's lower edge: a slant asked
-- | to reach it once, a phrase hung again only if its slant, tail
-- | included, ends higher (coordinator's ruling R19, 2026-12-27).
hungFromLine
  ∷ PrepareConjunct
  → Style
  → Margins
  → Hanging
  → Int
  → Branch
  → Either LayoutFailure Fragment
hungFromLine prepare style margins hanging index branch = do
  ready ← prepare index hanging branch
  case branch of
    Phrase _ → phraseReaching steps (tailSteps style) ready
    _ → reaching steps ready
  where
  steps = edgeSteps margins

-- | A conjunct hung so that its slant reaches the step given.
reaching ∷ Units → Lowerable → Either LayoutFailure Fragment
reaching steps ready = _.value <$> ready.hang (Just (FromStep steps))
  noObjects

-- | A phrase hung as it hangs, and again with its junction at the step
-- | given if its slant, which runs the tail given past its junction,
-- | ends higher, the objects it measured kept.
phraseReaching ∷ Units → Units → Lowerable → Either LayoutFailure Fragment
phraseReaching steps tail ready = ready.hang Nothing noObjects >>= lowered
  where
  lowered ∷ Kept Fragment → Either LayoutFailure Fragment
  lowered first
    | junctionOf first.value <> tail >= steps = pure first.value
    | otherwise = hungAgain first
  hungAgain first = _.value <$> ready.hang (Just (FromStep steps))
    first.objects

-- | How many steps down its slant a phrase turns into its horizontal:
-- | the first junction it records (`Domain.Fragment`, `junctions`).
junctionOf ∷ Fragment → Units
junctionOf fragment = fromMaybe (fromInt 0) (Array.head fragment.junctions)

-- | `steps` steps along the slant.
stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }
