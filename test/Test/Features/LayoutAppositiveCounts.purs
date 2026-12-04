-- | An appositive's branches counted among their slot's (P2-T05 ruling
-- | 4): a phrase among them takes its share of the junction steps a slot
-- | hands down (`Features.Layout.Precision`), and coordinated modifiers
-- | among them make the slot one that holds them
-- | (`Features.Layout.InPlace`).
module Test.Features.LayoutAppositiveCounts
  ( layoutAppositiveCountsSpec
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Diagram (Apposition(..), Branch(..), Part(..), Role(..), Slot)
import Domain.Geometry (Units, fromInt)
import Features.Layout.InPlace (partHolds)
import Features.Layout.Precision (Precision(..), branchPrecisions)
import Test.Deferred (deferred)
import Test.LayoutDiagrams (slotOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutAppositiveCountsSpec ∷ Spec Unit
layoutAppositiveCountsSpec =
  describe "Features.Layout, an appositive's branches among the slot's" do
    it "gives the precision of a phrase in an object's appositive its share"
      $ deferred \_ →
          map stepsOf
            (branchPrecisions (Exact (map fromInt [ 1, 2, 3 ])) twoPhrases)
            `shouldEqual`
              [ Just (map fromInt [ 1, 2 ]), Just (map fromInt [ 3 ]) ]
    it "finds coordinated modifiers under an appositive" $ deferred \_ →
      partHolds (Plain (withAppositive [ coordinated ])) `shouldEqual` true
  where
  twoPhrases =
    [ phraseOn (withAppositive [ phraseOn (slotOf "c" []) ])
    , phraseOn (slotOf "d" [])
    ]

-- | The steps a precision gives, none for rough.
stepsOf ∷ Precision → Maybe (Array Units)
stepsOf precision = case precision of
  Rough → Nothing
  Exact steps → Just steps

-- | "a" with an appositive "b" whose branches are given.
withAppositive ∷ Array Branch → Slot
withAppositive branches = (slotOf "a" [])
  { appositive = Just
      (SimpleApposition { words: NonEmptyArray.singleton "b", branches })
  }

-- | A phrase "in" whose object is the slot given.
phraseOn ∷ Slot → Branch
phraseOn object = Phrase
  { role: Secondary
  , preposition: "in"
  , dependents: []
  , object: Plain object
  , phraseDependents: []
  }

-- | "m" and "n" coordinated.
coordinated ∷ Branch
coordinated = Coordination
  { role: Secondary
  , joinerRole: Connector
  , first: slant "m"
  , rest: NonEmptyArray.singleton { joiner: "and", branch: slant "n" }
  }
  where
  slant word = Slant { role: Secondary, word, dependents: [] }
