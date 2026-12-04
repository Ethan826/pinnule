-- | Names and abbreviation periods in validation (P2-T05 rulings 1 and
-- | 2): each word of a name is compared with the sentence on its own, and
-- | a word may end in one period, compared without it with a sentence
-- | word the sentence writes with that period and drawn with it. A word
-- | ending in any other listed mark, or in two periods, is malformed
-- | (review F3); an unmatched single period is a mismatch, as before.
module Test.Features.ValidateNames (validateNamesSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Domain.Grammar (Analysis)
import Domain.Grammar.Word (mkNameWord, nameWordText)
import Features.Validate (ValidationFailure(..), analysisOf)
import Test.Analyses (clauseOf, invalid, mismatchAt, validated, verb)
import Test.Analyses as Analyses
import Test.Deferred (deferred)
import Test.NameAnalyses (bodyOfNapoleon, name, stPaulTheApostle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

validateNamesSpec ∷ Spec Unit
validateNamesSpec = describe "validate, names and abbreviations" do
  it "accepts C10 and C21, each with \"St.\" as written" $ deferred \_ → do
    accepted bodyOfNapoleon `shouldEqual` Right bodyOfNapoleon
    accepted stPaulTheApostle `shouldEqual` Right stPaulTheApostle
  it "accepts a name whose words match the sentence's" $ deferred \_ →
    accepted (stPaul [ "St.", "Paul" ]) `shouldEqual`
      Right (stPaul [ "St.", "Paul" ])
  it "reports a word ending in a comma as malformed" $ deferred \_ →
    validated (stPaul [ "St.", "Paul," ])
      `shouldEqual` invalid (malformed "Paul,") [ mismatchAt 0 [ "Paul" ] [] ]
  it "reports a word ending in two periods as malformed" $ deferred \_ →
    validated (stPaul [ "St..", "Paul" ])
      `shouldEqual` invalid (malformed "St..") [ mismatchAt 0 [ "St" ] [] ]
  it "reports a word ending in a comma and a period as malformed"
    $ deferred \_ →
        validated (stPaul [ "St.", "Paul,." ])
          `shouldEqual` invalid (malformed "Paul,.")
            [ mismatchAt 0 [ "Paul" ] [] ]
  it "reports each other listed mark at a word's end as malformed"
    $ deferred \_ →
        map (validated <<< stPaulEnding) endings
          `shouldEqual` map malformedEnding endings
  it "reports a period the sentence does not write as a mismatch"
    $ deferred \_ → do
        validated (stPaul [ "St.", "Paul." ])
          `shouldEqual` invalid (mismatchAt 0 [ "Paul" ] [ "Paul." ]) []
        validated ((stPaul [ "St.", "Paul" ]) { sentence = "St Paul wept." })
          `shouldEqual` invalid (mismatchAt 0 [ "St" ] [ "St." ]) []
  it "reports a word of a name the tree lacks" $ deferred \_ →
    validated (stPaul [ "St." ])
      `shouldEqual` invalid (mismatchAt 0 [ "Paul" ] []) []
  it "reports a word of a name the tree repeats" $ deferred \_ →
    validated (stPaul [ "St.", "Paul", "Paul" ])
      `shouldEqual` invalid (mismatchAt 0 [] [ "Paul" ]) []
  it "compares a lone period as a word, as before" $ deferred \_ →
    validated (stPaul [ "St.", "Paul", "." ])
      `shouldEqual` invalid (mismatchAt 0 [] [ "." ]) []
  it "builds no name word holding a thin space, by hand or decoded"
    $ deferred \_ →
        map (map nameWordText <<< mkNameWord) [ "St.", thinSpaced, "" ]
          `shouldEqual` [ Just "St.", Nothing, Nothing ]
  it "accepts a noun holding a thin space as before" $ deferred \_ →
    accepted thinNoun `shouldEqual` Right thinNoun
  where
  thinSpaced = "Bird\x2009Song"
  thinNoun = Analyses.analysisOf (thinSpaced <> " wept.") []
    (clauseOf (Analyses.phrase thinSpaced []) (verb "wept" []) Nothing [])
  accepted analysis = analysisOf <$> validated analysis
  malformed word = MalformedWord { alternative: 0, word }
  stPaulEnding ending = stPaul [ "St.", "Paul" <> ending ]
  malformedEnding ending = invalid (malformed ("Paul" <> ending))
    [ mismatchAt 0 [ "Paul" ] [] ]
  -- Every listed mark but the period, which may end an abbreviation.
  endings =
    [ ",", ";", ":", "!", "?", "\"", "“", "”", "(", ")", "[", "]", "…" ]

-- | "St. Paul wept." with the name's words given.
stPaul ∷ Array String → Analysis
stPaul words = Analyses.analysisOf "St. Paul wept." []
  (clauseOf subject (verb "wept" []) Nothing [])
  where
  subject = maybe (Analyses.phrase "" []) nameOf
    (NonEmptyArray.fromArray words)
  nameOf nonEmpty =
    name (NonEmptyArray.head nonEmpty) (NonEmptyArray.tail nonEmpty) []
