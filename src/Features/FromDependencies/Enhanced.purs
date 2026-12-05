-- | The enhanced edges of the DEPS column (Universal Dependencies,
-- | "CoNLL-U Format" and "Enhanced Universal Dependencies"), read to
-- | settle what a coordination shares (P2-T06b ruling 2). If any word
-- | row's DEPS is not `_`, every word row's must be not `_`, and each
-- | entry must be `head:relation`, its head a number (an empty node's
-- | `n.k` among them) and its relation not empty. Only such a column can
-- | settle anything: when one is malformed or incomplete, the readings
-- | come from the basic tree as if it were not written, and its refusal
-- | is reported in its place in ruling 3's order (review 2 F3).
-- |
-- | The edges are trusted when some word has edges to two or more
-- | conjuncts of one coordination, or some later conjunct has an edge to
-- | its first conjunct's basic head: then they propagate what the
-- | coordination shares, as the enhanced guidelines have them do. Heads
-- | are compared by ID and relations ignored. A dependent with edges to
-- | every conjunct is shared; one whose edges among the conjuncts are
-- | exactly its basic head is its conjunct's own; any other set is
-- | partial. The trust test and the settling are the owner's rules
-- | (2026-12-05); no published source gives them.
module Features.FromDependencies.Enhanced
  ( Enhanced
  , Sharing(..)
  , enhancedOf
  , isTrusted
  , sharingOf
  ) where

import Prelude

import Data.Array as Array
import Data.Int as Int
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Data.String (Pattern(..), indexOf, split)
import Data.String.CodeUnits as CodeUnits
import Data.Tuple (Tuple(..))
import Domain.Dependencies
  ( Dependencies
  , SyntacticWord
  , WordId
  , headNumber
  , headWord
  , mkWordId
  , wordIdNumber
  )
import Features.FromDependencies.Candidate (Candidate)
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )
import Features.FromDependencies.Relations (conjunct)

-- | What the DEPS column says: its refusals, and, when it is written,
-- | complete and well formed, each word's enhanced heads that name a word
-- | or the root.
type Enhanced =
  { refusals ∷ Array Refusal, heads ∷ Maybe (Map WordId (Array Int)) }

-- | What the edges say of a candidate.
data Sharing = Shared | Own | Partial

derive instance Eq Sharing

-- | A coordination as the basic tree has it: its conjuncts' IDs, the
-- | first first, and the first conjunct's head.
type Conjuncts = { ids ∷ Array Int, firstHead ∷ Int }

-- | What an absent DEPS is written as, what separates its entries, and
-- | what separates an entry's head from its relation and an empty node's
-- | number from its index.
blank ∷ String
blank = "_"

entrySeparator ∷ Pattern
entrySeparator = Pattern "|"

headSeparator ∷ Pattern
headSeparator = Pattern ":"

indexSeparator ∷ Pattern
indexSeparator = Pattern "."

-- | A DEPS column that is `_` on every row: no edges, nothing refused.
unwritten ∷ Enhanced
unwritten = { refusals: [], heads: Nothing }

-- | What DEPS says of the sentence.
enhancedOf ∷ Dependencies → Enhanced
enhancedOf sentence
  | Array.all isBlank sentence.words = unwritten
  | otherwise = writtenIn sentence

-- | Whether the edges propagate any coordination of the sentence.
isTrusted ∷ Dependencies → Map WordId (Array Int) → Boolean
isTrusted sentence heads = Array.any spansTwo sentence.words
  || Array.any laterToHead coordinations
  where
  coordinations = coordinationsIn sentence.words
  headsAt id = fromMaybe [] (Map.lookup id heads)
  headsAtNumber number = maybe [] headsAt (mkWordId number)
  spansTwo word = Array.any (twoOf (headsAt word.id)) coordinations
  twoOf edges coordination =
    Array.length (Array.filter (flip Array.elem edges) coordination.ids) >= 2
  laterToHead coordination =
    Array.any (reaches coordination.firstHead) (Array.drop 1 coordination.ids)
  reaches head id = Array.elem head (headsAtNumber id)

-- | What the edges say of the candidate.
sharingOf ∷ Map WordId (Array Int) → Candidate → Sharing
sharingOf heads candidate =
  sharingAmong conjunctIds edges (headNumber candidate.node.head)
  where
  conjunctIds = map wordIdNumber candidate.conjuncts
  edges = Array.filter (flip Array.elem conjunctIds)
    (fromMaybe [] (Map.lookup candidate.node.id heads))

-- | What the edges among the conjuncts say, given the conjuncts and the
-- | basic head.
sharingAmong ∷ Array Int → Array Int → Int → Sharing
sharingAmong conjunctIds edges basicHead
  | Array.all (flip Array.elem edges) conjunctIds = Shared
  | Array.nub edges == [ basicHead ] = Own
  | otherwise = Partial

-- | The refusals and the heads of a DEPS column written on some row: no
-- | heads unless the column is complete and well formed, so a defective
-- | graph settles nothing (P2-T06b review 2 F3).
writtenIn ∷ Dependencies → Enhanced
writtenIn sentence =
  { refusals, heads: headsUnless refusals sentence.words }
  where
  refusals = Array.mapMaybe malformed sentence.words
    <> map incomplete (Array.filter isBlank sentence.words)

-- | Each word's heads, unless the column was refused.
headsUnless
  ∷ Array Refusal → Array SyntacticWord → Maybe (Map WordId (Array Int))
headsUnless refusals words
  | Array.null refusals = Just (headsIn words)
  | otherwise = Nothing

-- | Each word's heads, by its ID.
headsIn ∷ Array SyntacticWord → Map WordId (Array Int)
headsIn words = Map.fromFoldable (map headsOf words)

-- | The word's heads that name a word or the root.
headsOf ∷ SyntacticWord → Tuple WordId (Array Int)
headsOf word = Tuple word.id (Array.mapMaybe wordHeadOf (entriesOf word))

-- | Each coordination: a first conjunct and the words with the relation
-- | `conj` on it.
coordinationsIn ∷ Array SyntacticWord → Array Conjuncts
coordinationsIn words = Array.mapMaybe coordinationAt firsts
  where
  laterWords = Array.filter (eq conjunct <<< _.relation) words
  firsts = Array.nub (Array.mapMaybe (headWord <<< _.head) laterWords)
  coordinationAt first = map (conjunctsOf first)
    (Array.find (hasId first) words)
  hasId id word = word.id == id
  conjunctsOf first word =
    { ids: Array.cons (wordIdNumber first)
        (map (wordIdNumber <<< _.id) (Array.filter (headedBy first) laterWords))
    , firstHead: headNumber word.head
    }
  headedBy first word = headWord word.head == Just first

isBlank ∷ SyntacticWord → Boolean
isBlank word = word.opaque.deps == blank

-- | Each entry of the word's DEPS as written.
entriesOf ∷ SyntacticWord → Array String
entriesOf word
  | isBlank word = []
  | otherwise = split entrySeparator word.opaque.deps

-- | The entry's head and relation, if it is `head:relation`.
entryParts ∷ String → Maybe { head ∷ String, relation ∷ String }
entryParts entry = indexOf headSeparator entry >>= partsAt
  where
  partsAt index = wellFormed
    { head: CodeUnits.take index entry
    , relation: CodeUnits.drop (index + 1) entry
    }

-- | The parts, if the head is a number and the relation not empty.
wellFormed
  ∷ { head ∷ String, relation ∷ String }
  → Maybe { head ∷ String, relation ∷ String }
wellFormed parts
  | isNumeric parts.head && parts.relation /= "" = Just parts
  | otherwise = Nothing

-- | The entry's head if it names a word or the root, not an empty node.
wordHeadOf ∷ String → Maybe Int
wordHeadOf entry = entryParts entry >>= Int.fromString <<< _.head

-- | Digits, or digits, a period and digits, as an empty node's ID.
isNumeric ∷ String → Boolean
isNumeric text = Array.length pieces <= 2 && Array.all isDigits pieces
  where
  pieces = split indexSeparator text
  isDigits piece = piece /= ""
    && Array.all isDigit (CodeUnits.toCharArray piece)
  isDigit character = character >= '0' && character <= '9'

malformed ∷ SyntacticWord → Maybe Refusal
malformed word
  | isBlank word = Nothing
  | Array.all (isJust <<< entryParts) (entriesOf word) = Nothing
  | otherwise = Just (malformedAt word)

malformedAt ∷ SyntacticWord → Refusal
malformedAt word =
  { kind: MalformedDeps
  , culprit: WordAt word.id
  , says: show word.form <> " has the DEPS " <> word.opaque.deps
      <> ", whose entries are not each head:relation"
  }

incomplete ∷ SyntacticWord → Refusal
incomplete word =
  { kind: IncompleteEnhanced
  , culprit: WordAt word.id
  , says: show word.form <> " has no DEPS: DEPS missing on a row of an "
      <> "enhanced sentence"
  }
