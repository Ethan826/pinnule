-- | `validate` over compounds (P2-T04 ruling 2): an understood joiner's
-- | word is not a written word, so it is not counted; a correlative is
-- | written, so it is, and a sentence without it fails.
module Test.Features.ValidateCompounds (validateCompoundsSpec) where

import Prelude

import Data.Either (isRight)
import Test.Analyses (invalid, mismatchAt, validated)
import Test.CompoundAnalyses (anxiousWives, bothFriendAndFoe)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

validateCompoundsSpec ∷ Spec Unit
validateCompoundsSpec = describe "Features.Validate, compounds" do
  it "does not count an understood joiner's word" $ deferred \_ → do
    isRight (validated anxiousWives) `shouldEqual` true
  it "reports an understood joiner's word written in the sentence as missing"
    $ deferred \_ → do
        validated anxiousWives
          { sentence =
              "Anxious wives and sisters, and mothers wait for the news."
          }
          `shouldEqual` invalid (mismatchAt 0 [ "and" ] []) []
  it "counts a correlative as written" $ deferred \_ → do
    isRight (validated bothFriendAndFoe) `shouldEqual` true
  it "refuses a sentence that lacks the correlative" $ deferred \_ → do
    validated bothFriendAndFoe { sentence = "friend and foe applauded." }
      `shouldEqual` invalid (mismatchAt 0 [] [ "Both" ]) []
