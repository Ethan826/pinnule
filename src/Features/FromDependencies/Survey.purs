-- | The rules of ruling 3 applied below every word the mapping stopped at
-- | (P2-T06 review F9), so the refusals reported do not depend on how far
-- | the mapping read. A word it refused where it stands is read in the
-- | part its relation gives it (an object on a subject as a noun phrase);
-- | a word nested deeper than JSON v2 reads, in the part it stood in.
-- | Each reading is the mapping's own, from level 0, so it stops again
-- | within a bounded depth, and the words it stops at are read in turn: a
-- | worklist, each word read at most once in each part, so a tree of any
-- | depth is surveyed in constant stack. Below a relation the mapping
-- | reads nowhere no rule applies, and nothing is read.
-- |
-- | Every refusal but the depth is kept: the depth that stops each
-- | reading is not a fault of the words below it, and the mapping itself
-- | reports the depth, which `Refusal` orders after every kind of ruling
-- | 3, so it is reported only when nothing of ruling 3 is.
module Features.FromDependencies.Survey (surveyed) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Set (Set)
import Data.Set as Set
import Data.Tuple (Tuple(..))
import Domain.Dependencies (WordId)
import Domain.Grammar.Modifier (NounPhrase)
import Features.FromDependencies.Adverbs (adverbOf)
import Features.FromDependencies.Mapped
  ( Mapped
  , mappedEither
  , pendingOf
  )
import Features.FromDependencies.NounPhrases
  ( nounModifierOf
  , nounPhraseOf
  , phraseOf
  , simpleAppositiveOf
  )
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Possessives (possessiveModifierOf)
import Features.FromDependencies.Refusal (Refusal, RefusalKind(..))
import Features.FromDependencies.Role (Pending, Role(..))
import Features.FromDependencies.Rules (childless)
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | The words read so far, by part, and the refusals found.
type Survey = { read ∷ Set (Tuple Role WordId), refusals ∷ Array Refusal }

-- | A reading's refusals and the words it stopped at.
type Reading = { refusals ∷ Array Refusal, pending ∷ Array Pending }

-- | The level each reading starts at.
startLevel ∷ Int
startLevel = 0

-- | Every refusal of ruling 3 below the words given, and below each word
-- | a reading of them stops at.
surveyed ∷ Tree → Array Pending → Array Refusal
surveyed tree pending =
  (survey tree { read: Set.empty, refusals: [] } pending).refusals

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
    }

keyOf ∷ Pending → Tuple Role WordId
keyOf pending = Tuple pending.role pending.node.id

wasRead ∷ Survey → Pending → Boolean
wasRead done pending = Set.member (keyOf pending) done.read

-- | The word read in its part: the refusals it gives but the depth, and
-- | the words it stops at.
readingOf ∷ Tree → Pending → Reading
readingOf tree pending =
  { refusals: Array.filter structural (refusalsOf read)
  , pending: pendingOf read
  }
  where
  read = readAs tree pending

-- | The mapping of the word in its part, its value set aside.
readAs ∷ Tree → Pending → Mapped Unit
readAs tree { role, node } = case role of
  NominalRole → void (nominalOf tree node)
  PhraseRole → void (phraseOf tree startLevel node)
  AdverbRole → void (adverbOf tree startLevel node)
  AppositiveRole → void (simpleAppositiveOf tree startLevel node)
  NounModifierRole → void (nounModifierOf tree startLevel node)
  PossessiveModifierRole → void (possessiveModifierOf tree startLevel node)
  LeafRole → childless tree node

-- | The noun phrase the node heads, read with all its children.
nominalOf ∷ Tree → Node → Mapped NounPhrase
nominalOf tree node =
  nounPhraseOf tree startLevel node (childrenOf tree node)

-- | Every refusal the mapping gave, none if it gave a value.
refusalsOf ∷ Mapped Unit → Array Refusal
refusalsOf read = either NonEmptyArray.toArray (const []) (mappedEither read)

-- | Whether the refusal is one of ruling 3's, not the depth.
structural ∷ Refusal → Boolean
structural refusal = refusal.kind /= TooDeep
