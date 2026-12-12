-- | The comparison of two analyses (`Features.Compare`) tells a relative
-- | possessive and a relative adverb from an article and an adverb of the
-- | same word, and finds none between an analysis and itself (P3-T02c
-- | ruling 2: the spelling the format gives them, `relative`).
module Test.Features.ComparePossessiveAdverbs
  ( comparePossessiveAdverbsSpec
  ) where

import Prelude

import Data.Array as Array
import Domain.Grammar.Modifier (NounModifier(..), plainAdverb)
import Domain.Grammar.VerbModifier as VerbModifier
import Features.Compare (differences)
import Test.Deferred (deferred)
import Test.PossessiveAdverbClauses (menSleep, whoseOwner)
import Test.RelativeBuilders (analysisOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

comparePossessiveAdverbsSpec ∷ Spec Unit
comparePossessiveAdverbsSpec =
  describe "Features.Compare, \"whose\", \"where\" and \"when\"" do
    it "finds none between each and itself" $ deferred \_ → do
      differences { reference: whose, candidate: whose } `shouldEqual` []
      differences { reference: where_, candidate: where_ } `shouldEqual` []
    it "tells each from an article or an adverb of its word"
      $ deferred \_ → do
          Array.null (differences { reference: whose, candidate: article })
            `shouldEqual` false
          Array.null (differences { reference: where_, candidate: adverb })
            `shouldEqual` false
  where
  whose = analysisOf "Whose owner called." (whoseOwner [] [])
  article = analysisOf "Whose owner called."
    (whoseOwner [ Article "whose" ] [])
  where_ = analysisOf "Men sleep where."
    (menSleep [ VerbModifier.RelativeAdverb "where" ])
  adverb = analysisOf "Men sleep where."
    (menSleep [ VerbModifier.Adverb (plainAdverb "where") ])
