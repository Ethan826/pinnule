-- | Two decoded analyses compared, a reference and a candidate, each
-- | difference named by its path in the canonical spelling of JSON v2
-- | (`Features.Compare.Spelling`; P2-T08 ruling 2). Spellings the decoder
-- | takes as equal compare equal, since both sides are trees; whether an
-- | analysis validates does not matter.
-- |
-- | From the top: a different `sentence` gives `sentence`. Two nodes of
-- | different kinds give their path and nothing below it, their siblings
-- | still compared; two lists of different lengths give the list's path,
-- | and lists of one length are compared item by item, in order; two
-- | words that differ give their path. With one alternative on each side
-- | the paths run under `alternatives[0]`; otherwise the alternatives are
-- | matched as a multiset: each candidate alternative, in order, takes the
-- | first equal reference alternative not yet taken, and one that takes
-- | none is `alternatives[i]`, a reference alternative none took
-- | `reference alternatives[j]`. Each difference is listed once, in
-- | code-point order of its path. These rules are the owner's; they have
-- | no published source beyond the structural comparison of two trees.
module Features.Compare
  ( differences
  , inCodePointOrder
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.FoldableWithIndex (foldlWithIndex)
import Data.Maybe (maybe)
import Data.Set (Set)
import Data.Set as Set
import Data.String (toCodePointArray)
import Data.Tuple (Tuple(..), fst)
import Domain.Grammar (Analysis, Sentence)
import Features.Compare.Node (Node, Spelling(..))
import Features.Compare.Spelling (sentenceSpelling)

-- | The candidate's alternatives matched so far: the reference
-- | alternatives taken, and the paths of the candidate's unmatched ones.
type Matching = { taken ∷ Set Int, unmatched ∷ Array String }

-- | Every difference of the candidate from the reference, once each, in
-- | code-point order of its path.
differences ∷ { reference ∷ Analysis, candidate ∷ Analysis } → Array String
differences { reference, candidate } =
  inCodePointOrder (sentenceDifference <> alternativeDifferences)
  where
  sentenceDifference =
    textDifference "sentence" reference.sentence candidate.sentence
  alternativeDifferences = alternativesCompared
    (NonEmptyArray.toArray reference.alternatives)
    (NonEmptyArray.toArray candidate.alternatives)

-- | The texts sorted by their code points, each once.
inCodePointOrder ∷ Array String → Array String
inCodePointOrder texts = Array.nub (Array.sortWith toCodePointArray texts)

-- | One alternative against one, path by path; otherwise as multisets.
alternativesCompared ∷ Array Sentence → Array Sentence → Array String
alternativesCompared references candidates = case references, candidates of
  [ reference ], [ candidate ] → onlyAlternatives reference candidate
  _, _ → unmatchedAlternatives references candidates

-- | The one alternative against the other, under `alternatives[0]`.
onlyAlternatives ∷ Sentence → Sentence → Array String
onlyAlternatives reference candidate = spellingDifferences "alternatives[0]"
  (sentenceSpelling reference)
  (sentenceSpelling candidate)

-- | The candidate alternatives no reference alternative matched, then the
-- | reference alternatives no candidate took.
unmatchedAlternatives ∷ Array Sentence → Array Sentence → Array String
unmatchedAlternatives references candidates =
  matched.unmatched <> map (indexedPath "reference alternatives") untaken
  where
  matched = foldlWithIndex (takeFirst references) start candidates
  start = { taken: Set.empty, unmatched: [] }
  untaken = Array.filter isUntaken (Array.mapWithIndex const references)
  isUntaken index = not (Set.member index matched.taken)

-- | The candidate alternative at the index takes the first equal
-- | reference alternative not yet taken, or is unmatched.
takeFirst ∷ Array Sentence → Int → Matching → Sentence → Matching
takeFirst references index matching candidate =
  maybe unmatched taking (Array.findIndex identity availability)
  where
  availability = Array.mapWithIndex available references
  available at reference =
    reference == candidate && not (Set.member at matching.taken)
  taking at = matching { taken = Set.insert at matching.taken }
  unmatched = matching
    { unmatched = Array.snoc matching.unmatched
        (indexedPath "alternatives" index)
    }

-- | The paths where two spellings differ, at and below the path given.
spellingDifferences ∷ String → Spelling → Spelling → Array String
spellingDifferences path reference candidate = case reference, candidate of
  Text referenceText, Text candidateText →
    textDifference path referenceText candidateText
  Absent, Absent → []
  Fields referenceNode, Fields candidateNode →
    nodeDifferences path referenceNode candidateNode
  Items referenceItems, Items candidateItems →
    itemDifferences path referenceItems candidateItems
  _, _ → [ path ]

-- | The path, if the two texts differ.
textDifference ∷ String → String → String → Array String
textDifference path reference candidate
  | reference == candidate = []
  | otherwise = [ path ]

-- | Two nodes of one kind compared field by field; of different kinds,
-- | the node's path alone.
nodeDifferences ∷ String → Node → Node → Array String
nodeDifferences path reference candidate
  | sameShape reference candidate = fieldwise path reference candidate
  | otherwise = [ path ]

-- | Two nodes of one shape compared field by field.
fieldwise ∷ String → Node → Node → Array String
fieldwise path reference candidate = Array.concat
  (Array.zipWith (fieldDifferences path) reference.fields candidate.fields)

-- | Whether two nodes have one kind and the same fields, which one kind
-- | always has.
sameShape ∷ Node → Node → Boolean
sameShape reference candidate = reference.kind == candidate.kind
  && map fst reference.fields == map fst candidate.fields

fieldDifferences
  ∷ String
  → Tuple String Spelling
  → Tuple String Spelling
  → Array String
fieldDifferences path (Tuple name reference) (Tuple _ candidate) =
  spellingDifferences (path <> "." <> name) reference candidate

-- | Two lists of one length compared item by item; of different lengths,
-- | the list's path alone.
itemDifferences ∷ String → Array Spelling → Array Spelling → Array String
itemDifferences path references candidates
  | Array.length references == Array.length candidates =
      itemwise path references candidates
  | otherwise = [ path ]

-- | Two lists of one length compared item by item.
itemwise ∷ String → Array Spelling → Array Spelling → Array String
itemwise path references candidates = Array.concat
  (Array.mapWithIndex (itemAt path) (Array.zip references candidates))

itemAt ∷ String → Int → Tuple Spelling Spelling → Array String
itemAt path index (Tuple reference candidate) =
  spellingDifferences (indexedPath path index) reference candidate

-- | The path of the item at the index.
indexedPath ∷ String → Int → String
indexedPath path index = path <> "[" <> show index <> "]"
