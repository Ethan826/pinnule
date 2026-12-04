module Test.Features.Validate (validateSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Grammar (Analysis)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Features.Validate
  ( ValidationErrors
  , ValidationFailure(..)
  , analysisOf
  , writtenWords
  )
import Test.Analyses as Analyses
import Test.Analyses
  ( adjective
  , adverb
  , clauseOf
  , clearThinking
  , clearThinkingWith
  , coldRain
  , fallingIs
  , invalid
  , loveConquers
  , mismatchAt
  , phrase
  , validated
  , verb
  )
import Test.CorpusAnalyses (highlyEnjoyable, stillMoreRapidly, veryQuietly)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

validateSpec ∷ Spec Unit
validateSpec = describe "Features.Validate" do
  writtenWordsSpec
  acceptsSpec
  repeatedWordsSpec
  failuresSpec

writtenWordsSpec ∷ Spec Unit
writtenWordsSpec = describe "writtenWords" do
  it "drops the full stop" $ deferred \_ → do
    writtenWords "Love conquers." `shouldEqual` [ "Love", "conquers" ]
  it "strips quotation marks and the exclamation mark" $ deferred \_ → do
    writtenWords "He said “Stop!” twice."
      `shouldEqual` [ "He", "said", "Stop", "twice" ]
  it "strips the other listed punctuation from both ends" $ deferred \_ → do
    writtenWords "(Love) [conquers], all; \"slowly\": yes? well…"
      `shouldEqual`
        [ "Love", "conquers", "all", "slowly", "yes", "well" ]
  it "keeps apostrophes and hyphens" $ deferred \_ → do
    writtenWords "Elizabeth's girls' well-known ’tis"
      `shouldEqual` [ "Elizabeth's", "girls'", "well-known", "’tis" ]
  it "splits on an em dash and an en dash with no space around them"
    $ deferred \_ → do
        writtenWords "Love—conquers." `shouldEqual` [ "Love", "conquers" ]
        writtenWords "Mount Blanc–a feat"
          `shouldEqual` [ "Mount", "Blanc", "a", "feat" ]
  it "splits on each of the five whitespace characters" $ deferred \_ → do
    writtenWords "a\tb\nc\rd\x00A0g h"
      `shouldEqual` [ "a", "b", "c", "d", "g", "h" ]
  it "drops a piece that is only punctuation" $ deferred \_ → do
    writtenWords "Love , conquers — ." `shouldEqual` [ "Love", "conquers" ]
  it "keeps case" $ deferred \_ → do
    writtenWords "The the" `shouldEqual` [ "The", "the" ]

acceptsSpec ∷ Spec Unit
acceptsSpec = describe "validate accepts" do
  it "\"Love conquers.\"" $ deferred \_ → do
    accepted loveConquers `shouldEqual` Right loveConquers
  it "\"Clear thinking makes clear writing.\"" $ deferred \_ → do
    accepted clearThinking `shouldEqual` Right clearThinking
  it "\"The cold November rain is falling.\"" $ deferred \_ → do
    accepted coldRain `shouldEqual` Right coldRain
  it "a verb and modifiers written in another order than the sentence's"
    $ deferred \_ → do
        accepted fallingIs `shouldEqual` Right fallingIs
  it "the words of adverbs of adjectives and of adverbs, at every depth"
    $ deferred \_ → do
        accepted highlyEnjoyable `shouldEqual` Right highlyEnjoyable
        accepted stillMoreRapidly `shouldEqual` Right stillMoreRapidly

-- | The analysis back from a successful `validate`, or the failures.
accepted ∷ Analysis → Either (Variant (ValidationErrors ())) Analysis
accepted analysis = analysisOf <$> validated analysis

repeatedWordsSpec ∷ Spec Unit
repeatedWordsSpec = describe "validate counts repeated words" do
  it "reports one missing \"clear\" when the tree uses it once"
    $ deferred \_ → do
        validated (clearThinkingWith [])
          `shouldEqual` invalid (mismatchAt 0 [ "clear" ] []) []
  it "reports one surplus \"clear\" when the tree uses it three times"
    $ deferred \_ → do
        validated (clearThinkingWith (clearTimes 2))
          `shouldEqual` invalid (mismatchAt 0 [] [ "clear" ]) []
  it "accepts a word repeated exactly, used as often as written"
    $ deferred \_ → do
        accepted (tallMan 1 1) `shouldEqual` Right (tallMan 1 1)
  it "reports one missing \"tall\" when the tree uses it once"
    $ deferred \_ → do
        validated (tallMan 1 0)
          `shouldEqual` invalid (mismatchAt 0 [ "tall" ] []) []
  it "reports one surplus \"tall\" when the tree uses it three times"
    $ deferred \_ → do
        validated (tallMan 1 2)
          `shouldEqual` invalid (mismatchAt 0 [] [ "tall" ]) []
  where
  clearTimes count = Array.replicate count (adjective "clear")

-- | "The tall man saw the tall tree.", with "tall" on "man" and on "tree"
-- | as many times as given. "tall" is the same word both times, so a check
-- | on distinct words cannot tell one use from two. (In "Clear thinking
-- | makes clear writing." the two are "Clear" and "clear", which differ.)
tallMan ∷ Int → Int → Analysis
tallMan onMan onTree =
  Analyses.analysisOf "The tall man saw the tall tree." []
    ( clauseOf (phrase "man" ([ Modifier.Article "The" ] <> tall onMan))
        (verb "saw" [])
        (Just (phrase "tree" ([ Modifier.Article "the" ] <> tall onTree)))
        []
    )
  where
  tall count = Array.replicate count (adjective "tall")

failuresSpec ∷ Spec Unit
failuresSpec = describe "validate rejects" do
  it "a word in another case than the sentence's" $ deferred \_ → do
    validated (loveAs "love")
      `shouldEqual` invalid (mismatchAt 0 [ "Love" ] [ "love" ]) []
  it "a word holding a space" $ deferred \_ → do
    validated (loveAs "Lo ve") `shouldEqual` invalid
      (MalformedWord { alternative: 0, word: "Lo ve" })
      [ mismatchAt 0 [ "Love" ] [] ]
  it "an empty word" $ deferred \_ → do
    validated (loveAs "") `shouldEqual` invalid
      (MalformedWord { alternative: 0, word: "" })
      [ mismatchAt 0 [ "Love" ] [] ]
  it "a word holding a no-break space" $ deferred \_ → do
    validated (loveAs "Lo\x00A0ve") `shouldEqual` invalid
      (MalformedWord { alternative: 0, word: "Lo\x00A0ve" })
      [ mismatchAt 0 [ "Love" ] [] ]
  it "an empty sentence" $ deferred \_ → do
    validated (loveConquers { sentence = "" })
      `shouldEqual` invalid EmptySentence []
  it "a sentence of punctuation alone" $ deferred \_ → do
    validated (loveConquers { sentence = "?! — … “”" })
      `shouldEqual` invalid EmptySentence []
  it "an empty sentence and a malformed word, and compares nothing"
    $ deferred \_ → do
        validated ((loveAs "Lo\tve") { sentence = ". . ." })
          `shouldEqual` invalid EmptySentence
            [ MalformedWord { alternative: 0, word: "Lo\tve" } ]
  it "every failure of every alternative" $ deferred \_ → do
    validated twoAlternatives `shouldEqual` invalid
      (MalformedWord { alternative: 0, word: "at last" })
      [ mismatchAt 0 [] [ "true" ], mismatchAt 1 [ "all" ] [] ]
  it "every malformed word of one alternative, and its other mismatch"
    $ deferred \_ → do
        validated twoMalformed `shouldEqual` invalid
          (MalformedWord { alternative: 0, word: "old dog" })
          [ MalformedWord { alternative: 0, word: "" }
          , mismatchAt 0 [ "old", "dog" ] [ "away" ]
          ]
  it "a word under an adverb that the sentence lacks, at any depth"
    $ deferred \_ → do
        validated (veryQuietly { sentence = "The leaves fall quietly." })
          `shouldEqual` invalid (mismatchAt 0 [] [ "very" ]) []
        validated
          (stillMoreRapidly { sentence = "We now travel more rapidly." })
          `shouldEqual` invalid (mismatchAt 0 [] [ "still" ]) []
  where
  loveAs word = Analyses.analysisOf "Love conquers." []
    (clauseOf (phrase word []) (verb "conquers" []) Nothing [])

-- | "Love conquers all." Alternative 0 holds a malformed word ("at last")
-- | and a surplus word ("true"); alternative 1 lacks "all".
twoAlternatives ∷ Analysis
twoAlternatives = Analyses.analysisOf "Love conquers all."
  [ clauseOf (phrase "Love" []) (verb "conquers" []) Nothing [] ]
  ( clauseOf (phrase "Love" [ adjective "true" ])
      (verb "conquers" [])
      (Just { head: Head.Pronoun "all", modifiers: [], appositive: Nothing })
      [ adverb "at last" ]
  )

-- | "The old dog chased the cat." Its one alternative holds two malformed
-- | words ("old dog" and an empty one) and a surplus word ("away").
twoMalformed ∷ Analysis
twoMalformed = Analyses.analysisOf "The old dog chased the cat." []
  ( clauseOf (phrase "old dog" [ Modifier.Article "The" ])
      (verb "chased" [])
      (Just (phrase "cat" [ Modifier.Article "the", adjective "" ]))
      [ adverb "away" ]
  )
