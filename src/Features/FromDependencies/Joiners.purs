-- | What joins a coordination's conjuncts (P2-T06b ruling 1). A later
-- | conjunct's `cc` child is the conjunction written in the gap before it;
-- | a second one is refused. A gap with none has an understood joiner
-- | (owner, 2026-12-05), the first conjunction the list writes elsewhere,
-- | or "and" when it writes none. The correlative is the first
-- | conjunct's `cc:preconj` child; failing that, a `det` child standing
-- | before it that reads "both", "either" or "neither" in any case, when
-- | every written joiner is the matching "and", "or" or "nor" (owner,
-- | 2026-12-05: Stanza tags "Both" in "Both friend and foe" `det`). No
-- | published rule fills a gap or reads a determiner as a correlative;
-- | these are the owner's.
module Features.FromDependencies.Joiners
  ( Joined
  , joinedBy
  , correlativeAmong
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String (toLower)
import Domain.Grammar.Coordination (Joiner(..))
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Relations
  ( coordinator
  , correlatives
  , determiner
  , preconjunct
  )
import Features.FromDependencies.Rules (hasRelation)
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | Each later conjunct's joiner, the conjunctions written, the `cc`
-- | children read as joiners, and each `cc` child beyond a conjunct's
-- | first.
type Joined =
  { joiners ∷ NonEmptyArray Joiner
  , written ∷ Array String
  , chosen ∷ Array Node
  , extra ∷ Array Node
  }

-- | The word an understood joiner names when the list writes none.
usualJoiner ∷ String
usualJoiner = "and"

-- | The joiners before the later conjuncts given, in sentence order.
joinedBy ∷ Tree → NonEmptyArray Node → Joined
joinedBy tree later =
  { joiners: map joinerOf later
  , written
  , chosen
  , extra: Array.concatMap (Array.drop 1) conjunctions
  }
  where
  conjunctions = Array.fromFoldable (map conjunctionsOf later)
  conjunctionsOf node =
    Array.filter (hasRelation coordinator) (childrenOf tree node)
  chosen = Array.mapMaybe Array.head conjunctions
  written = map _.label chosen
  understood = Understood (fromMaybe usualJoiner (Array.head written))
  joinerOf node =
    maybe understood (Conjunction <<< _.label)
      (Array.head (conjunctionsOf node))

-- | The correlative among the first conjunct's children, given the
-- | conjunctions the list writes.
correlativeAmong ∷ Node → Array String → Array Node → Maybe Node
correlativeAmong first written children =
  case Array.find (hasRelation preconjunct) children of
    Just preconjunction → Just preconjunction
    Nothing → Array.find (isOpening first written) children

-- | Whether the child is a determiner before the first conjunct that
-- | opens a pair every written conjunction closes.
isOpening ∷ Node → Array String → Node → Boolean
isOpening first written child = hasRelation determiner child
  && child.id < first.id
  && Array.any closesAll correlatives
  where
  closesAll pair = toLower child.label == pair.opening
    && Array.all (eq pair.closing <<< toLower) written
