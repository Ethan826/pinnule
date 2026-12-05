-- | The sentence's written tokens and the words the mapping places
-- | (P2-T06 ruling 2). A token is a word row, or a range row standing for
-- | its members. A range of two members whose second is the possessive
-- | marker `'s`, `'` or `’s` with the relation `case` is one possessive
-- | word: a node labeled with the range's FORM, which takes the first
-- | member's head and relation; the marker's own head is ignored. Any
-- | other range joins words with different roles, a fused clitic, and is
-- | refused. Punctuation is a word with the relation `punct`, whatever its
-- | part of speech; it is dropped here and judged by the alignment. Every
-- | other word that is not a range's member is a node labeled with its
-- | FORM.
module Features.FromDependencies.Nodes
  ( Node
  , Token
  , tokensOf
  , nodesOf
  , fusedClitics
  ) where

import Prelude

import Data.Array as Array
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Domain.Dependencies
  ( Dependencies
  , Head
  , MultiwordToken
  , SyntacticWord
  , WordId
  , wordIdNumber
  )
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , Refusal
  , RefusalKind(..)
  )
import Features.FromDependencies.Relations (caseMarker, punctuationRelation)

-- | A word the mapping places: its ID (a range's first member's), its
-- | label as written, and its part of speech, head and relation.
type Node =
  { id ∷ WordId
  , label ∷ String
  , upos ∷ String
  , head ∷ Head
  , relation ∷ String
  }

-- | A written token: its form, whether a space follows it, whether it is
-- | a word to place rather than punctuation, and the row it comes from.
type Token =
  { form ∷ String
  , spaceAfter ∷ Boolean
  , content ∷ Boolean
  , culprit ∷ Culprit
  }

-- | The forms a possessive marker is written in.
markers ∷ Array String
markers = [ "'s", "'", "’s" ]

-- | The tokens in sentence order: each range row in place of its members.
tokensOf ∷ Dependencies → Array Token
tokensOf sentence = Array.concatMap tokenAt sentence.words
  where
  starting = rangesByFirst sentence
  tokenAt word = case Map.lookup word.id starting of
    Just range → [ rangeToken range ]
    Nothing
      | covered sentence word.id → []
      | otherwise → [ wordToken word ]

-- | The nodes in sentence order.
nodesOf ∷ Dependencies → Array Node
nodesOf sentence = Array.concatMap nodeAt sentence.words
  where
  starting = rangesByFirst sentence
  nodeAt word = case Map.lookup word.id starting of
    Just range → [ rangeNode word range ]
    Nothing
      | covered sentence word.id || isPunctuation word → []
      | otherwise → [ nodeOf word ]

-- | Each range row that is not one possessive word, refused at its ID.
fusedClitics ∷ Dependencies → Array Refusal
fusedClitics sentence =
  Array.mapMaybe (fusedClitic sentence.words) sentence.multiwordTokens

fusedClitic ∷ Array SyntacticWord → MultiwordToken → Maybe Refusal
fusedClitic words range
  | isPossessive words range = Nothing
  | otherwise = Just (fusedCliticAt range)

fusedCliticAt ∷ MultiwordToken → Refusal
fusedCliticAt range =
  { kind: FusedClitic
  , culprit: RangeAt range.first range.last
  , says: show range.form <> " joins words with different roles; "
      <> "contractions are not read"
  }

-- | Two members, the second a possessive marker with the relation `case`.
isPossessive ∷ Array SyntacticWord → MultiwordToken → Boolean
isPossessive words range =
  wordIdNumber range.last == wordIdNumber range.first + 1
    && maybe false isMarker (Array.find (hasId range.last) words)
    && Array.any (hasId range.first) words
  where
  isMarker word =
    Array.elem word.form markers && word.relation == caseMarker

rangeToken ∷ MultiwordToken → Token
rangeToken range =
  { form: range.form
  , spaceAfter: range.spaceAfter
  , content: true
  , culprit: RangeAt range.first range.last
  }

wordToken ∷ SyntacticWord → Token
wordToken word =
  { form: word.form
  , spaceAfter: word.spaceAfter
  , content: not (isPunctuation word)
  , culprit: WordAt word.id
  }

-- | The node of a range's first member, labeled with the range's form.
rangeNode ∷ SyntacticWord → MultiwordToken → Node
rangeNode word range = (nodeOf word) { label = range.form }

nodeOf ∷ SyntacticWord → Node
nodeOf word =
  { id: word.id
  , label: word.form
  , upos: word.upos
  , head: word.head
  , relation: word.relation
  }

-- | The range rows by their first member; of two with one first member,
-- | the first written.
rangesByFirst ∷ Dependencies → Map WordId MultiwordToken
rangesByFirst sentence = Map.fromFoldable
  (map keyed (Array.nubBy (comparing _.first) sentence.multiwordTokens))
  where
  keyed range = Tuple range.first range

-- | Whether a range row covers the ID.
covered ∷ Dependencies → WordId → Boolean
covered sentence id = Array.any covers sentence.multiwordTokens
  where
  covers range = id >= range.first && id <= range.last

-- | Whether the word is punctuation: its relation is `punct`.
isPunctuation ∷ SyntacticWord → Boolean
isPunctuation word = word.relation == punctuationRelation

hasId ∷ WordId → SyntacticWord → Boolean
hasId id word = word.id == id
