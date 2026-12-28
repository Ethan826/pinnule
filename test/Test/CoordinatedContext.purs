-- | What the brute force over a coordination's depths works with
-- | (`Test.CoordinatedScan`): the coordination hung where it is told, as
-- | layout hangs it (`Features.Layout.Branch.conjunctPrepared`), its
-- | objects reused by band shift, the steps and gaps it draws, and each
-- | conjunct hung afresh (`conjunctHang`), nothing reused, at its own
-- | step, at the step chosen for it, or at any step asked.
module Test.CoordinatedContext
  ( Context
  , Laid
  , contextOf
  , hangingOf
  , forcedHang
  , replacing
  , hungAt
  , drawnWith
  , chosenAt
  , gapsOf
  , wholeSteps
  ) where

import Prelude

import Domain.Diagram as LayoutRole

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), note)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (sequence, traverse)
import Domain.Diagram (Branch(..), CoordinationBranch)
import Domain.Fragment (Fragment)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , fromInt
  , negateUnits
  , times
  , toBigInt
  )
import Features.Layout.Branch (conjunctHang, conjunctPrepared)
import Features.Layout.Coordination (DepthRule(..), hungCoordination)
import Features.Layout.CoordinationSpacing
  ( Margins
  , edgeSteps
  , hangingSteps
  , lineDepth
  , marginsOf
  )
import Features.Layout.Hanging (Hanging, branchRole)
import Features.Layout.Leg (Support(..))
import Features.Layout.Lowering
  ( HangConjunct
  , Lowering(..)
  , PrepareConjunct
  )
import Features.Layout.Precision (Precision(..))
import Features.Layout.Style (Style)
import Domain.Slope (modifierDimensions)
import JS.BigInt as BigInt

-- | What the layout draws of a coordination: the step of each conjunct's
-- | junction, if it is a phrase, and the width of each gap.
type Laid = { steps ∷ Array (Maybe Units), gaps ∷ Array Units }

-- | The coordination's conjuncts, how they are hung afresh, where the
-- | coordination and they hang from, what layout drew, and each conjunct
-- | hung afresh at its chosen step.
type Context =
  { style ∷ Style
  , coordination ∷ CoordinationBranch
  , conjuncts ∷ Array Branch
  , real ∷ HangConjunct
  , hanging ∷ Hanging
  , below ∷ Hanging
  , last ∷ Int
  , lastFromLine ∷ Boolean
  , laid ∷ Laid
  , drawn ∷ Fragment
  , forced ∷ Array Fragment
  }

-- | The coordination hung as given, as layout hangs it.
contextOf ∷ Style → Hanging → CoordinationBranch → Either String Context
contextOf style hanging coordination = do
  drawn ← lmap show
    (hungCoordination LeastClear prepared style hanging coordination)
  owns ← traverse ownOf items
  let
    starts = Array.scanl (+) 0 (map (Array.length <<< _.junctions) owns)
    steps = Array.zipWith (stepAt drawn) conjuncts (Array.cons 0 starts)
  forced ← sequence (Array.zipWith forcedOf items steps)
  pure
    { style
    , coordination
    , conjuncts
    , real
    , hanging
    , below
    , last: context.last
    , lastFromLine: context.lastFromLine
    , laid: { steps, gaps: gapsOf drawn }
    , drawn
    , forced
    }
  where
  items = Array.mapWithIndex indexed conjuncts
  prepared = conjunctPrepared (Exact []) style
  hungFor item lowering = lmap show
    (real item.index lowering (hangingFor context item.index) item.branch)
  context =
    { hanging
    , below
    , last: Array.length conjuncts - 1
    , lastFromLine: maybe true unmodified (Array.last conjuncts)
    }
  forcedOf item step = hungFor item (forcedLowering item step)
  forcedLowering item step
    | fromLine context item.index = lastLowering style hanging coordination
        item.branch
        step
    | otherwise = map FromStep step
  ownOf item = hungFor item Nothing
  below = belowOf style coordination hanging
  real = conjunctHang (Exact []) style
  conjuncts = NonEmptyArray.toArray
    ( NonEmptyArray.cons coordination.first
        (map _.branch coordination.rest)
    )
  indexed index branch = { index, branch }
  stepAt drawn branch start = case branch of
    Phrase _ → Array.index drawn.junctions start
    _ → Nothing

-- | Each conjunct hung from the step chosen for it, whatever is asked:
-- | the fragment hung there once, afresh.
forcedHang ∷ Context → HangConjunct
forcedHang context index lowering _ branch =
  case Array.index context.forced index of
    Just fragment → Right fragment
    Nothing → context.real index lowering (hangingFor context index) branch

-- | As `forcedHang`, but the conjunct given hung as the fragment given.
replacing ∷ Context → Int → Fragment → HangConjunct
replacing context replaced fragment index lowering hanging branch
  | index == replaced = Right fragment
  | otherwise = forcedHang context index lowering hanging branch

-- | The conjunct at the index hung afresh, lowered as given.
hungAt ∷ Context → Int → Maybe Lowering → Either String Fragment
hungAt context index lowering = do
  branch ← note missing (Array.index context.conjuncts index)
  lmap show (context.real index lowering (hangingFor context index) branch)
  where
  missing = "no conjunct " <> show index

-- | The coordination drawn where it hangs with its conjuncts made ready
-- | as given.
drawnWith ∷ Context → PrepareConjunct → Either String Fragment
drawnWith context prepare = lmap show
  ( hungCoordination LeastClear prepare context.style context.hanging
      context.coordination
  )

-- | The step chosen for the conjunct, if it is a phrase.
chosenAt ∷ Context → Int → Maybe Units
chosenAt context index = join (Array.index context.laid.steps index)

-- | The width of each gap: from each slant's attachment to the next's.
gapsOf ∷ Fragment → Array Units
gapsOf fragment = Array.zipWith widthOf points (Array.drop 1 points)
  where
  points = fragment.anchors.attachments
  widthOf (Point left) (Point right) = right.x <> negateUnits left.x

-- | Where the conjunct at the index hangs from: the last from the line,
-- | as it would unjoined, unless its own word has a modifier (owner's
-- | ruling R13); any other below the dashed line (G4b).
hangingFor ∷ ∀ r. FromLine (below ∷ Hanging | r) → Int → Hanging
hangingFor context index
  | fromLine context index = context.hanging
  | otherwise = context.below

type FromLine r =
  { hanging ∷ Hanging, last ∷ Int, lastFromLine ∷ Boolean | r }

-- | Whether the conjunct at the index hangs from the line itself.
fromLine ∷ ∀ r. FromLine r → Int → Boolean
fromLine context index = context.lastFromLine && index == context.last

-- | Whether a slant's word, or a phrase's preposition, has no modifier.
-- | Those of the whole phrase, below its junction, do not count.
unmodified ∷ Branch → Boolean
unmodified branch = case branch of
  Slant slant → Array.null slant.dependents
  Phrase phrase → Array.null phrase.dependents
  Coordination _ → true

-- | How the last conjunct is hung afresh: a phrase at the step layout
-- | chose for it, any other slant asked to reach the first step at or
-- | below the dashed line's lower edge, as layout asks it.
lastLowering
  ∷ Style
  → Hanging
  → CoordinationBranch
  → Branch
  → Maybe Units
  → Maybe Lowering
lastLowering style hanging coordination branch step = case branch of
  Phrase _ → map FromStep step
  _ → Just (FromStep edge)
  where
  edge = edgeSteps (marginsAt style hanging coordination)

-- | Where layout hangs each conjunct before the last from: the
-- | attachment moved down the slant to the dashed line's lattice point.
belowOf ∷ Style → CoordinationBranch → Hanging → Hanging
belowOf style coordination hanging = hanging
  { attachment = moved, support = UnderDash edge }
  where
  moved = displace hanging.attachment down
  down = Offset
    { x: times modifierDimensions.run steps
    , y: times modifierDimensions.fall steps
    }
  margins = marginsAt style hanging coordination
  steps = hangingSteps margins
  edge = lineDepth margins <> margins.halfConnector
    <> negateUnits (times modifierDimensions.fall steps)

-- | The margins of the coordination hanging as given.
marginsAt ∷ Style → Hanging → CoordinationBranch → Margins
marginsAt style hanging coordination = marginsOf style hanging.support
  hanging.role
  coordination.joinerRole

-- | The coordination hung from the origin, under words, in its own role.
hangingOf ∷ CoordinationBranch → Hanging
hangingOf coordination =
  { attachment: Point { x: fromInt 0, y: fromInt 0 }
  , role: branchRole (Coordination coordination)
  , support: UnderWords LayoutRole.Primary
  }

-- | The step as an `Int`, if it is one.
wholeSteps ∷ Units → Maybe Int
wholeSteps = BigInt.toInt <<< toBigInt
