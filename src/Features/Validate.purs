-- | Well-formedness of an analysis: every word in each alternative's tree
-- | is a word, and the tree uses the sentence's words, each as many times
-- | as the sentence has it. This says nothing about whether the analysis
-- | is grammatically right; only that it is complete and drawable.
-- |
-- | A tree word may end in one period when it is an abbreviation, "St."
-- | (P2-T05 ruling 2). It is compared without that period with a word the
-- | sentence writes with a period right after it, and drawn as written;
-- | with no such word left, it is compared as written, as every other
-- | word is. A tree word ending in any other listed punctuation, or in
-- | two periods, is malformed (review F3). A name's words are compared
-- | one by one (ruling 1).
module Features.Validate
  ( ValidAnalysis
  , ValidationFailure(..)
  , ValidationErrors
  , validate
  , analysisOf
  , writtenWords
  , dashes
  , punctuation
  ) where

import Prelude

import Data.Array ((\\))
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String as String
import Data.String.CodeUnits (fromCharArray, singleton, toCharArray)
import Data.String.CodeUnits as CodeUnits
import Data.Variant (Variant, inj)
import Domain.Grammar (Analysis, Sentence(..), predicateWords)
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.Word (isWord, whitespace)
import Type.Proxy (Proxy(..))

-- | An analysis that `validate` accepted. Only `validate` builds one.
newtype ValidAnalysis = ValidAnalysis Analysis

derive newtype instance Eq ValidAnalysis

instance Show ValidAnalysis where
  show (ValidAnalysis analysis) = "(ValidAnalysis " <> show analysis <> ")"

-- | One thing wrong with an analysis. `alternative` counts from 0.
-- | `missing` lists the sentence's words the tree lacks and `surplus` the
-- | tree's words beyond the sentence's, once per occurrence.
data ValidationFailure
  = EmptySentence
  | MalformedWord { alternative ∷ Int, word ∷ String }
  | WordsMismatch
      { alternative ∷ Int, missing ∷ Array String, surplus ∷ Array String }

derive instance Eq ValidationFailure

instance Show ValidationFailure where
  show failure = case failure of
    EmptySentence → "EmptySentence"
    MalformedWord malformed → shownWith "MalformedWord" (show malformed)
    WordsMismatch mismatch → shownWith "WordsMismatch" (show mismatch)

type ValidationErrors r =
  (invalidAnalysis ∷ NonEmptyArray ValidationFailure | r)

-- | A word of the sentence: its punctuation stripped, and whether a
-- | period follows it there, as in "St. Paul".
type Written = { token ∷ String, dotted ∷ Boolean }

-- | The sentence's words not yet claimed, and the tree's abbreviations
-- | that claimed one.
type Claimed = { written ∷ Array Written, matched ∷ Array String }

-- | The period an abbreviation ends in.
period ∷ Char
period = '.'

-- | The em dash and the en dash separate words even with no space around
-- | them ("Mount Blanc—a daring feat.").
dashes ∷ Array Char
dashes = [ '\x2014', '\x2013' ]

-- | Stripped from both ends of each piece of the sentence. Apostrophes and
-- | the hyphen are not here, so "girls'" and "well-known" stay whole.
punctuation ∷ Array Char
punctuation =
  [ '.', ',', ';', ':', '!', '?', '"', '“', '”', '(', ')', '[', ']', '…' ]

-- | The analysis, or every failure found in it, in order: the empty
-- | sentence first, then each alternative's malformed words in tree order
-- | and its mismatch.
validate ∷ ∀ r. Analysis → Either (Variant (ValidationErrors r)) ValidAnalysis
validate analysis = maybe (Right (ValidAnalysis analysis)) invalid
  (NonEmptyArray.fromArray (failuresOf analysis))
  where
  invalid failures = Left (inj (Proxy ∷ Proxy "invalidAnalysis") failures)

analysisOf ∷ ValidAnalysis → Analysis
analysisOf (ValidAnalysis analysis) = analysis

-- | The sentence's words: split on whitespace and dashes, each piece
-- | stripped of leading and trailing punctuation, empty pieces dropped.
writtenWords ∷ String → Array String
writtenWords sentence = _.token <$> writtenOf sentence

-- | The sentence's words, each with whether a period follows it.
writtenOf ∷ String → Array Written
writtenOf sentence = writtenPiece <$> Array.filter hasWord pieces
  where
  pieces = String.split (String.Pattern " ") spaced
  hasWord piece = not (String.null (stripPunctuation piece))
  spaced = fromCharArray (asSpace <$> toCharArray sentence)
  asSpace character
    | Array.elem character (whitespace <> dashes) = ' '
    | otherwise = character

failuresOf ∷ Analysis → Array ValidationFailure
failuresOf analysis = emptiness <> Array.concat
  (Array.mapWithIndex alternativeFailures alternatives)
  where
  written = writtenOf analysis.sentence
  alternatives = NonEmptyArray.toArray analysis.alternatives
  emptiness = if Array.null written then [ EmptySentence ] else []
  alternativeFailures alternative tree =
    treeFailures written alternative (treeWords tree)

-- | An alternative's malformed words, then any mismatch among the rest.
-- | With no written words there is nothing to compare against.
treeFailures ∷ Array Written → Int → Array String → Array ValidationFailure
treeFailures written alternative tree = (malformedAt <$> sorted.yes)
  <> if Array.null written then [] else mismatch sorted.no
  where
  sorted = Array.partition isMalformed tree
  malformedAt word = MalformedWord { alternative, word }
  mismatch wellFormed = mismatchAmong alternative
    (abbreviationsMatched written wellFormed)
    wellFormed

-- | Whether a tree word is malformed: not a word, or ending in listed
-- | punctuation other than one period, "Bird," or "St.." but not "St."
-- | (P2-T05 ruling 2, review F3). A lone "." ends in one period and is
-- | compared as a word, as before.
isMalformed ∷ String → Boolean
isMalformed word = not (isWord word) || maybe false isPunctuation lastKept
  where
  lastKept = Array.last (toCharArray (withoutPeriod word))
  isPunctuation character = Array.elem character punctuation
  withoutPeriod text = fromMaybe text
    (String.stripSuffix (String.Pattern (singleton period)) text)

-- | The mismatch of the words the abbreviations left: the sentence's
-- | unclaimed words against the tree's other words.
mismatchAmong
  ∷ Int → Claimed → Array String → Array ValidationFailure
mismatchAmong alternative claimed wellFormed =
  mismatchOf alternative (left \\ compared) (compared \\ left)
  where
  left = _.token <$> claimed.written
  compared = wellFormed \\ claimed.matched

-- | Each tree word ending in one period, in tree order, claims the first
-- | unclaimed sentence word that is it without the period and that the
-- | sentence writes with a period after it. Abbreviations claim first,
-- | since only they need the period; any word may take what is left.
abbreviationsMatched ∷ Array Written → Array String → Claimed
abbreviationsMatched written tree =
  foldl claim { written, matched: [] } tree
  where
  claim claimed word = maybe claimed (claimedBy claimed word)
    (abbreviationStem word >>= dottedIndex claimed.written)
  claimedBy claimed word index =
    { written: fromMaybe claimed.written
        (Array.deleteAt index claimed.written)
    , matched: Array.snoc claimed.matched word
    }

-- | The index of the first sentence word that is the stem and has a
-- | period after it.
dottedIndex ∷ Array Written → String → Maybe Int
dottedIndex written stem = Array.findIndex matches written
  where
  matches candidate = candidate.dotted && candidate.token == stem

-- | The word without its one final period, if it ends in exactly one
-- | after a part that is a word and ends in no punctuation: "St" for
-- | "St.", nothing for "St..", "Paul,." or ".".
abbreviationStem ∷ String → Maybe String
abbreviationStem word = do
  stem ← String.stripSuffix (String.Pattern (singleton period)) word
  last ← Array.last (toCharArray stem)
  if Array.elem last punctuation then Nothing else Just stem

-- | The piece stripped of its punctuation, and whether a period follows
-- | the word within it.
writtenPiece ∷ String → Written
writtenPiece piece =
  { token
  , dotted: Array.index afterLeading (CodeUnits.length token) == Just period
  }
  where
  token = stripPunctuation piece
  afterLeading = Array.dropWhile (flip Array.elem punctuation)
    (toCharArray piece)

-- | `\\` removes one occurrence per element, so these are multiset
-- | differences.
mismatchOf ∷ Int → Array String → Array String → Array ValidationFailure
mismatchOf alternative missing surplus
  | Array.null missing && Array.null surplus = []
  | otherwise = Array.singleton (wordsMismatch alternative missing surplus)

wordsMismatch ∷ Int → Array String → Array String → ValidationFailure
wordsMismatch alternative missing surplus =
  WordsMismatch { alternative, missing, surplus }

stripPunctuation ∷ String → String
stripPunctuation piece = fromCharArray
  (Array.reverse (dropPunctuation (Array.reverse (dropPunctuation chars))))
  where
  chars = toCharArray piece
  dropPunctuation = Array.dropWhile (flip Array.elem punctuation)

-- | Every written word of a tree, in tree order: an understood joiner's
-- | word is not written, and a correlative is (P2-T04 ruling 2).
treeWords ∷ Sentence → Array String
treeWords (SimpleSentence clause) = nominalWords clause.subject
  <> predicateWords clause.predicate

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
