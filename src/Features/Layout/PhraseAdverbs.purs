-- | The single adverb of a whole phrase (G4a ruling 6), placed below
-- | the phrase's corner on the two-sided figure.
module Features.Layout.PhraseAdverbs (phraseAdverbs) where

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Branch(..))
import Features.Layout.AdverbOffset (placedAdverb)
import Features.Layout.Failure (LayoutFailure, unplaceable)
import Features.Layout.Hanging (HangBranch)
import Features.Layout.PhraseObject (phraseName)
import Features.Layout.PhraseParts (Parts)
import Features.Layout.Style (Style)

phraseAdverbs ∷ HangBranch → Style → Parts → Either LayoutFailure Parts
phraseAdverbs hang style parts = maybe (Right parts) firstOf
  (Array.uncons parts.phrase.phraseDependents)
  where
  firstOf split = case Array.head split.tail of
    Nothing → place split.head
    Just adverb → refuse adverb
  place adverb = placedAdverb hang style parts (names adverb) adverb
  refuse adverb = Left (unplaceable (names adverb))
  names adverb = { phrase: phraseName parts.phrase, adverb: wordOf adverb }

wordOf ∷ Branch → String
wordOf branch = case branch of
  Slant slant → slant.word
  Phrase phrase → phrase.preposition
  Coordination coordination → wordOf coordination.first
