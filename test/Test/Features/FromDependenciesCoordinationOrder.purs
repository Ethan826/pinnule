-- | Ruling 3's order where coordination meets the depth and the enhanced
-- | graph (P2-T06b, review 2): an appositive keeps its host's kind below
-- | the deepest level, so a compound one on a conjunct is refused there
-- | as above it (F1); a shared object beside an own one is `no-reading`
-- | however deep a part's modifiers run (F2); and a malformed or
-- | incomplete DEPS column settles nothing, its refusal reported in its
-- | place (F3).
module Test.Features.FromDependenciesCoordinationOrder
  ( coordinationOrderSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Domain.Dependencies (Dependencies, SyntacticWord)
import Test.Conllu.Built (codeAndCulprit, mapped, sentenceOf, word)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | How many adverbs the chain on the first verb holds: one more than
-- | JSON v2 nests (`Format.Analysis.Modifier.deepestNesting`).
tooDeepChain ∷ Int
tooDeepChain = 34

-- | The IDs of the chain's first and last adverbs, after "She studies".
firstVery ∷ Int
firstVery = 3

lastVery ∷ Int
lastVery = firstVery + tooDeepChain - 1

-- | How many phrases stand above the compound object whose first
-- | conjunct has the compound appositive, which then stands at level 33.
phrasesAbove ∷ Int
phrasesAbove = 31

coordinationOrderSpec ∷ Spec Unit
coordinationOrderSpec =
  describe "Features.FromDependencies, coordination's refusal order" do
    it "refuses a compound appositive on a conjunct below the deepest level"
      $ deferred \_ →
          codeAndCulprit (mapped deepAppositive) `shouldEqual`
            Left "unsupported-relation at 66"
    it "reports a shared object beside an own one before a deep chain"
      $ deferred \_ →
          codeAndCulprit (mapped deepObjectConflict) `shouldEqual`
            Left "no-reading at 0"
    it "settles nothing with a malformed DEPS, and reports it" $ deferred \_ →
      codeAndCulprit (mapped (localAirlines "0root")) `shouldEqual`
        Left "malformed-deps at 7"
    it "settles nothing with an incomplete DEPS, and reports it" $ deferred
      \_ →
        codeAndCulprit (mapped (localAirlines "_")) `shouldEqual`
          Left "incomplete-enhanced at 7"

-- | "Birds of birds … of birds friends and allies and cats sing": 31
-- | phrases, each on the noun before it, then a 32nd whose compound
-- | object's first conjunct, at level 32, has the compound appositive
-- | "friends and allies" (66), at level 33.
deepAppositive ∷ Dependencies
deepAppositive = sentenceOf
  ( [ word 1 "Birds" "NOUN" 71 "nsubj" ]
      <> Array.concat (map phraseAt (Array.range 0 (phrasesAbove - 1)))
      <>
        [ word 64 "of" "ADP" 65 "case"
        , word 65 "birds" "NOUN" 63 "nmod"
        , word 66 "friends" "NOUN" 65 "appos"
        , word 67 "and" "CCONJ" 68 "cc"
        , word 68 "allies" "NOUN" 66 "conj"
        , word 69 "and" "CCONJ" 70 "cc"
        , word 70 "cats" "NOUN" 65 "conj"
        , word 71 "sing" "VERB" 0 "root"
        ]
  )
  where
  phraseAt index =
    [ word (2 * index + 2) "of" "ADP" (2 * index + 3) "case"
    , word (2 * index + 3) "birds" "NOUN" (nounBefore index) "nmod"
    ]
  nounBefore index = if index == 0 then 1 else 2 * index + 1

-- | "She studies very very … and recites poems grammar", its edges
-- | sharing "grammar" and leaving "poems" "recites"'s own, a shared
-- | object beside an own one; "studies" has a chain of adverbs one
-- | deeper than JSON v2 nests.
deepObjectConflict ∷ Dependencies
deepObjectConflict = sentenceOf
  ( [ withDeps "2:nsubj" (word 1 "She" "PRON" 2 "nsubj")
    , withDeps "0:root" (word 2 "studies" "VERB" 0 "root")
    ]
      <> map very (Array.range firstVery lastVery)
      <>
        [ withDeps (show recites <> ":cc")
            (word (lastVery + 1) "and" "CCONJ" recites "cc")
        , withDeps "0:root|2:conj" (word recites "recites" "VERB" 2 "conj")
        , withDeps (show recites <> ":obj")
            (word (recites + 1) "poems" "NOUN" recites "obj")
        , withDeps ("2:obj|" <> show recites <> ":obj")
            (word (recites + 2) "grammar" "NOUN" recites "obj")
        ]
  )
  where
  recites = lastVery + 2
  very id = withDeps (show (id - 1) <> ":advmod")
    (word id "very" "ADV" (id - 1) "advmod")

-- | "Canadian and American Airlines and Airways expanded", the edges
-- | keeping "Canadian" "Airlines"'s own, a reading that cannot be built,
-- | and the root's DEPS as given.
localAirlines ∷ String → Dependencies
localAirlines rootDeps = sentenceOf
  [ withDeps "4:compound" (word 1 "Canadian" "PROPN" 4 "compound")
  , withDeps "3:cc" (word 2 "and" "CCONJ" 3 "cc")
  , withDeps "1:conj" (word 3 "American" "PROPN" 1 "conj")
  , withDeps "7:nsubj" (word 4 "Airlines" "PROPN" 7 "nsubj")
  , withDeps "6:cc" (word 5 "and" "CCONJ" 6 "cc")
  , withDeps "4:conj|7:nsubj" (word 6 "Airways" "PROPN" 4 "conj")
  , withDeps rootDeps (word 7 "expanded" "VERB" 0 "root")
  ]

-- | The words with the DEPS given.
withDeps ∷ String → Array SyntacticWord → Array SyntacticWord
withDeps deps = map written
  where
  written item = item { opaque = item.opaque { deps = deps } }
