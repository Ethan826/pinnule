-- | The rules of ruling 3 applied below every word the mapping stopped at
-- | (P2-T06 review F9), so the refusals reported do not depend on how far
-- | the mapping read. A word it refused where it stands is read in the
-- | part its relation gives it (an object on a subject as a noun phrase);
-- | a word nested deeper than JSON v2 reads, in the part it stood in.
-- | Each reading is the mapping's own, from level 0, so it stops again
-- | within a bounded depth, and the words it stops at are read in turn: a
-- | worklist, each word read at most once in each part, so a tree of any
-- | depth is surveyed in constant stack. Below a relation the mapping
-- | reads nowhere (`xcomp`), each dependent is read in the part its own
-- | relation gives it, so the earliest fault is found even there (P2-T06
-- | review 3 F13).
-- |
-- | Every refusal but the depth is kept: the depth that stops each
-- | reading is not a fault of the words below it, and the mapping itself
-- | reports the depth, which `Refusal` orders after every other kind of
-- | the words', so it is reported only when none of those is. A compound
-- | below that cannot be drawn keeps `no-reading` in its place in that
-- | order (P2-T06b review 1 F6). Each dependent a coordination below may
-- | share is kept too, so the cap on readings does not depend on the
-- | depth the mapping reads to (review 1 F5).
module Features.FromDependencies.Survey
  ( Surveyed
  , surveyed
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Set (Set)
import Data.Set as Set
import Data.Tuple (Tuple(..))
import Domain.Dependencies (WordId)
import Domain.Grammar.Modifier (Nominal)
import Features.FromDependencies.Adverbs (adverbOf)
import Features.FromDependencies.Candidate (Candidate)
import Features.FromDependencies.Mapped
  ( Mapped
  , candidatesOf
  , leftToRead
  , mappedEither
  , pendingOf
  )
import Features.FromDependencies.ModifierCoordinations (verbAdverbOf)
import Features.FromDependencies.NounPhrases
  ( appositiveAt
  , nominalOf
  , nounModifierOf
  , phrasesOf
  )
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Possessives (possessiveModifierOf)
import Features.FromDependencies.Refusal (Refusal, RefusalKind(..))
import Features.FromDependencies.Role
  ( AdverbOf(..)
  , Pending
  , Role(..)
  , roleOf
  )
import Features.FromDependencies.Rules (childless, unreadNode)
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | The refusals found, and the dependents met that a coordination's
-- | conjuncts may share.
type Surveyed = { refusals ∷ Array Refusal, candidates ∷ Array Candidate }

-- | The words read so far, by part, and what was found.
type Survey =
  { read ∷ Set (Tuple Role WordId)
  , refusals ∷ Array Refusal
  , candidates ∷ Array Candidate
  }

-- | A reading's refusals, its candidates and the words it stopped at.
type Reading =
  { refusals ∷ Array Refusal
  , candidates ∷ Array Candidate
  , pending ∷ Array Pending
  }

-- | The level each reading starts at.
startLevel ∷ Int
startLevel = 0

-- | Every refusal of ruling 3 and every candidate below the words given,
-- | and below each word a reading of them stops at.
surveyed ∷ Tree → Array Pending → Surveyed
surveyed tree pending = { refusals: done.refusals, candidates: done.candidates }
  where
  done = survey tree { read: Set.empty, refusals: [], candidates: [] } pending

-- | The survey with the batch read, then the words it stopped at.
survey ∷ Tree → Survey → Array Pending → Survey
survey tree done batch =
  if Array.null fresh then done
  else survey tree next stoppedAt
  where
  stoppedAt = Array.concatMap _.pending readings
  fresh = Array.nubBy (comparing keyOf)
    (Array.filter (not <<< wasRead done) batch)
  readings = map (readingOf tree) fresh
  next =
    { read: Set.union done.read (Set.fromFoldable (map keyOf fresh))
    , refusals: done.refusals <> Array.concatMap _.refusals readings
    , candidates: done.candidates <> Array.concatMap _.candidates readings
    }

keyOf ∷ Pending → Tuple Role WordId
keyOf pending = Tuple pending.role pending.node.id

wasRead ∷ Survey → Pending → Boolean
wasRead done pending = Set.member (keyOf pending) done.read

-- | The word read in its part: the refusals it gives but the depth, the
-- | candidates it meets, and the words it stops at.
readingOf ∷ Tree → Pending → Reading
readingOf tree pending =
  { refusals: Array.filter structural (refusalsOf read)
  , candidates: candidatesOf read
  , pending: pendingOf read
  }
  where
  read = readAs tree pending

-- | The mapping of the word in its part, its value set aside.
readAs ∷ Tree → Pending → Mapped Unit
readAs tree pending@{ role, node } = case role of
  NominalRole → void (wholeNominalOf tree node)
  PhraseRole → void (phrasesOf tree startLevel node)
  AdverbRole modified → adverbAs tree modified node
  AppositiveRole host → void (appositiveAt tree startLevel host node)
  NounModifierRole → void (nounModifierOf tree startLevel node)
  PossessiveModifierRole → void (possessiveModifierOf tree startLevel node)
  _ → unpartedAs tree pending

-- | A word read in no part of the grammar: one that takes no children,
-- | one refused where it stands, and one below which each dependent is
-- | read in its own part.
unpartedAs ∷ Tree → Pending → Mapped Unit
unpartedAs tree { role, node } = case role of
  LeafRole → childless tree node
  UnreadRole → unreadNode node
  _ → belowRead tree node

-- | The adverb the node heads, read as the mapping reads an adverb of
-- | what it modifies: a verb's perhaps coordinated (review 1 F4).
adverbAs ∷ Tree → AdverbOf → Node → Mapped Unit
adverbAs tree modified node = case modified of
  OfVerb → void (verbAdverbOf tree startLevel node)
  OfModifier → void (adverbOf tree startLevel node)

-- | The nominal the node heads, read with all its children.
wholeNominalOf ∷ Tree → Node → Mapped Nominal
wholeNominalOf tree node =
  nominalOf tree startLevel node (childrenOf tree node)

-- | Each of the node's children left to read in its own part.
belowRead ∷ Tree → Node → Mapped Unit
belowRead tree node = leftToRead (map pendingIn (childrenOf tree node))

-- | The node to read in the part its relation gives it.
pendingIn ∷ Node → Pending
pendingIn node = { role: roleOf node, node }

-- | Every refusal the mapping gave, none if it gave a value.
refusalsOf ∷ Mapped Unit → Array Refusal
refusalsOf read = either NonEmptyArray.toArray (const []) (mappedEither read)

-- | Whether the refusal is one of the words', not the depth.
structural ∷ Refusal → Boolean
structural refusal = refusal.kind /= TooDeep
