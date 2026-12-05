-- | Why the bridge refuses a parse (P2-T06 rulings 2 and 3, P2-T06b ruling
-- | 3): the kind of refusal, the word it concerns, and a message naming
-- | that word. When several apply, the first kind in `RefusalKind`'s order
-- | is reported, and within one kind the first in sentence order, so the
-- | report never depends on the order in which the tree was read.
module Features.FromDependencies.Refusal
  ( Refusal
  , RefusalKind(..)
  , Culprit(..)
  , DependencyErrors
  , refusalCode
  , culpritText
  , firstRefusal
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Tuple (Tuple(..))
import Domain.Dependencies
  ( EmptyPosition
  , WordId
  , emptyAfter
  , emptyIndex
  , wordIdNumber
  )

-- | A refusal: its kind, the word it concerns, and what it says.
type Refusal = { kind ∷ RefusalKind, culprit ∷ Culprit, says ∷ String }

type DependencyErrors r = (refusedDependencies ∷ Refusal | r)

-- | The kinds, in the order P2-T06b ruling 3 reports them: what the
-- | sentence holds that the bridge does not read, then its enhanced
-- | edges, then its readings, a modifier nested deeper than JSON v2
-- | reads, the alignment's, and a word no head reaches last.
data RefusalKind
  = EmptyNode
  | FusedClitic
  | SeveralRoots
  | ClearNlpLabels
  | CompoundSentence
  | UnsupportedRelation
  | MalformedDeps
  | IncompleteEnhanced
  | PartialSharing
  | TooManyReadings
  | NoReading
  | TooDeep
  | TextMismatch
  | Punctuation
  | SplitWord
  | UnplacedWord

derive instance Eq RefusalKind
derive instance Ord RefusalKind

instance Show RefusalKind where
  show = refusalCode

-- | The word a refusal concerns: a syntactic word, a range row, an empty
-- | node, or the whole sentence.
data Culprit
  = WordAt WordId
  | RangeAt WordId WordId
  | EmptyNodeAt EmptyPosition
  | WholeSentence

derive instance Eq Culprit

instance Show Culprit where
  show = culpritText

-- | The refusal's code, as an expected outcome writes it.
refusalCode ∷ RefusalKind → String
refusalCode kind = case kind of
  EmptyNode → "empty-node"
  FusedClitic → "fused-clitic"
  SeveralRoots → "several-roots"
  ClearNlpLabels → "clearnlp-labels"
  CompoundSentence → "compound-sentence"
  UnsupportedRelation → "unsupported-relation"
  MalformedDeps → "malformed-deps"
  IncompleteEnhanced → "incomplete-enhanced"
  PartialSharing → "partial-sharing"
  TooManyReadings → "too-many-readings"
  NoReading → "no-reading"
  TooDeep → "too-deep"
  TextMismatch → "text-mismatch"
  Punctuation → "punctuation"
  SplitWord → "split-word"
  UnplacedWord → "unplaced-word"

-- | The culprit as the CoNLL-U ID column writes it: "3", "3-4" or "5.1";
-- | the whole sentence is "0".
culpritText ∷ Culprit → String
culpritText culprit = case culprit of
  WordAt id → show (wordIdNumber id)
  RangeAt first last → rangeText first last
  EmptyNodeAt position → emptyText position
  WholeSentence → "0"

-- | The refusal reported first: the earliest kind, then the earliest
-- | culprit in sentence order.
firstRefusal ∷ NonEmptyArray Refusal → Refusal
firstRefusal refusals =
  NonEmptyArray.head (NonEmptyArray.sortBy (comparing rankOf) refusals)

-- | A refusal's kind, then its place in the sentence: a range or an empty
-- | node by the word it starts at or follows.
rankOf ∷ Refusal → Tuple RefusalKind (Tuple Int Int)
rankOf refusal = Tuple refusal.kind (placeOf refusal.culprit)

placeOf ∷ Culprit → Tuple Int Int
placeOf culprit = case culprit of
  WordAt id → Tuple (wordIdNumber id) 0
  RangeAt first _ → Tuple (wordIdNumber first) 0
  EmptyNodeAt position → emptyPlace position
  WholeSentence → Tuple 0 0

-- | A range as its ID is written: "3-4".
rangeText ∷ WordId → WordId → String
rangeText first last = joinedBy "-" (wordIdNumber first) (wordIdNumber last)

-- | An empty node's place as its ID is written: "5.1".
emptyText ∷ EmptyPosition → String
emptyText position = joinedBy "." (emptyAfter position) (emptyIndex position)

-- | An empty node's place: the word it follows, then its index.
emptyPlace ∷ EmptyPosition → Tuple Int Int
emptyPlace position = Tuple (emptyAfter position) (emptyIndex position)

-- | Two numbers with the mark between them.
joinedBy ∷ String → Int → Int → String
joinedBy mark first second = show first <> mark <> show second
