-- | Well-formedness of an analysis: every word in each alternative's tree
-- | is a word, and the tree uses the sentence's words, each as many times
-- | as the sentence has it. This says nothing about whether the analysis
-- | is grammatically right; only that it is complete and drawable.
module Features.Validate
  ( ValidAnalysis
  , ValidationFailure(..)
  , ValidationErrors
  , validate
  , analysisOf
  , writtenWords
  ) where

import Prelude

import Data.Array ((\\))
import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (maybe)
import Data.String as String
import Data.String.CodeUnits (fromCharArray, toCharArray)
import Data.Variant (Variant, inj)
import Domain.Grammar (Analysis, NounPhrase, Sentence(..), Verb)
import Domain.Grammar.Head (headWord)
import Domain.Grammar.Modifier (nounModifierWords, verbModifierWords)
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

-- | Space, tab, line feed, carriage return and no-break space. They split
-- | the sentence into words, and no tree word may hold one.
whitespace ∷ Array Char
whitespace = [ ' ', '\t', '\n', '\r', '\x00A0' ]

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
writtenWords sentence = Array.filter (not <<< String.null)
  (stripPunctuation <$> String.split (String.Pattern " ") spaced)
  where
  spaced = fromCharArray (asSpace <$> toCharArray sentence)
  asSpace character
    | Array.elem character (whitespace <> dashes) = ' '
    | otherwise = character

failuresOf ∷ Analysis → Array ValidationFailure
failuresOf analysis = emptiness <> Array.concat
  (Array.mapWithIndex alternativeFailures alternatives)
  where
  written = writtenWords analysis.sentence
  alternatives = NonEmptyArray.toArray analysis.alternatives
  emptiness = if Array.null written then [ EmptySentence ] else []
  alternativeFailures alternative tree =
    treeFailures written alternative (treeWords tree)

-- | An alternative's malformed words, then any mismatch among the rest.
-- | With no written words there is nothing to compare against.
treeFailures ∷ Array String → Int → Array String → Array ValidationFailure
treeFailures written alternative tree = (malformedAt <$> sorted.yes)
  <> if Array.null written then [] else mismatch sorted.no
  where
  sorted = Array.partition isMalformed tree
  malformedAt word = MalformedWord { alternative, word }
  mismatch wellFormed =
    mismatchOf alternative (written \\ wellFormed) (wellFormed \\ written)

-- | `\\` removes one occurrence per element, so these are multiset
-- | differences.
mismatchOf ∷ Int → Array String → Array String → Array ValidationFailure
mismatchOf alternative missing surplus
  | Array.null missing && Array.null surplus = []
  | otherwise = Array.singleton (wordsMismatch alternative missing surplus)

wordsMismatch ∷ Int → Array String → Array String → ValidationFailure
wordsMismatch alternative missing surplus =
  WordsMismatch { alternative, missing, surplus }

isMalformed ∷ String → Boolean
isMalformed word = String.null word
  || Array.any (flip Array.elem whitespace) (toCharArray word)

stripPunctuation ∷ String → String
stripPunctuation piece = fromCharArray
  (Array.reverse (dropPunctuation (Array.reverse (dropPunctuation chars))))
  where
  chars = toCharArray piece
  dropPunctuation = Array.dropWhile (flip Array.elem punctuation)

-- | Every word of a tree, in tree order.
treeWords ∷ Sentence → Array String
treeWords (SimpleSentence clause) = phraseWords clause.subject
  <> verbWords clause.predicate.verb
  <> maybe [] phraseWords clause.predicate.directObject

phraseWords ∷ NounPhrase → Array String
phraseWords phrase = [ headWord phrase.head ]
  <> (nounModifierWords =<< phrase.modifiers)

-- | The verb's own words, then its modifiers', each with the words that
-- | modify it.
verbWords ∷ Verb → Array String
verbWords verb = NonEmptyArray.toArray verb.words
  <> (verbModifierWords =<< verb.modifiers)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
