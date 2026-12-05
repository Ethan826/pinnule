-- | Coordination's faults on sentences built in the test (P2-T06b, review
-- | 1): a word below a joiner or a correlative is refused at itself, never
-- | dropped; a reading that cannot be built is dropped on its own when
-- | another can; a verb cannot be a later conjunct of a noun's or a
-- | modifier's role; the survey below an unread relation reads a
-- | coordination as the mapping does; the cap on readings does not wait
-- | for the depth; and `no-reading` keeps its place in ruling 3's order.
module Test.Features.FromDependenciesCoordinationFaults
  ( coordinationFaultsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), isRight)
import Domain.Dependencies (Dependencies, SyntacticWord)
import Test.Conllu.Built (codeAndCulprit, mapped, sentenceOf, word)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

coordinationFaultsSpec ∷ Spec Unit
coordinationFaultsSpec =
  describe "Features.FromDependencies, coordination's faults" do
    it "refuses a word below a written joiner at itself" $ deferred \_ →
      codeAndCulprit (mapped alsoBelowJoiner) `shouldEqual`
        Left "unsupported-relation at 3"
    it "refuses a word below a cc:preconj correlative at itself" $ deferred
      \_ →
        codeAndCulprit (mapped (belowCorrelative "cc:preconj")) `shouldEqual`
          Left "unsupported-relation at 2"
    it "refuses a word below a determiner correlative at itself" $ deferred
      \_ →
        codeAndCulprit (mapped (belowCorrelative "det")) `shouldEqual`
          Left "unsupported-relation at 2"
    it "draws the one reading that can be built, the other dropped"
      $ deferred \_ → do
          isRight (mapped (airlines "_")) `shouldEqual` true
          codeAndCulprit (mapped (airlines "_")) `shouldEqual`
            codeAndCulprit (mapped (airlines "edges"))
    it "refuses an auxiliary as a later conjunct of adverbs" $ deferred \_ →
      codeAndCulprit (mapped auxiliaryAdverb) `shouldEqual`
        Left "unsupported-relation at 5"
    it "reads coordinated adverbs below an unread relation as adverbs"
      $ deferred \_ →
          codeAndCulprit (mapped clearlyAndSlowly) `shouldEqual`
            Left "unsupported-relation at 4"
    it "reads coordinated attributive nouns below an unread relation"
      $ deferred \_ →
          codeAndCulprit (mapped stoneAndGarden) `shouldEqual`
            Left "unsupported-relation at 4"
    it "caps the readings before the depth stops the mapping" $ deferred \_ →
      codeAndCulprit (mapped deepCandidates) `shouldEqual`
        Left "too-many-readings at 71"
    it "reports no-reading before a text that does not match" $ deferred \_ →
      codeAndCulprit (mapped mismatchedUndrawable) `shouldEqual`
        Left "no-reading at 0"

-- | "Cats and also dogs wait": "also" stands on the joiner.
alsoBelowJoiner ∷ Dependencies
alsoBelowJoiner = sentenceOf
  [ word 1 "Cats" "NOUN" 5 "nsubj"
  , word 2 "and" "CCONJ" 4 "cc"
  , word 3 "also" "ADV" 2 "advmod"
  , word 4 "dogs" "NOUN" 1 "conj"
  , word 5 "wait" "VERB" 0 "root"
  ]

-- | "Both truly cats and dogs wait": "truly" stands on the correlative,
-- | whose relation is given.
belowCorrelative ∷ String → Dependencies
belowCorrelative relation = sentenceOf
  [ word 1 "Both" "CCONJ" 3 relation
  , word 2 "truly" "ADV" 1 "advmod"
  , word 3 "cats" "NOUN" 6 "nsubj"
  , word 4 "and" "CCONJ" 5 "cc"
  , word 5 "dogs" "NOUN" 3 "conj"
  , word 6 "wait" "VERB" 0 "root"
  ]

-- | "Canadian and American Airlines and Airways expanded": the
-- | coordinated `compound` on "Airlines" is a name's word when it is the
-- | first conjunct's own, which takes no `conj`, so only the reading that
-- | shares it can be built. With edges, the enhanced graph settles that
-- | reading; with "_", the basic tree is read both ways.
airlines ∷ String → Dependencies
airlines deps = sentenceOf
  [ edged "4:compound|6:compound" (word 1 "Canadian" "PROPN" 4 "compound")
  , edged "3:cc" (word 2 "and" "CCONJ" 3 "cc")
  , edged "1:conj" (word 3 "American" "PROPN" 1 "conj")
  , edged "7:nsubj" (word 4 "Airlines" "PROPN" 7 "nsubj")
  , edged "6:cc" (word 5 "and" "CCONJ" 6 "cc")
  , edged "4:conj|7:nsubj" (word 6 "Airways" "PROPN" 4 "conj")
  , edged "0:root" (word 7 "expanded" "VERB" 0 "root")
  ]
  where
  edged written = if deps == "_" then identity else withDeps written

-- | "Birds sing slowly and can": an auxiliary is no adverb.
auxiliaryAdverb ∷ Dependencies
auxiliaryAdverb = sentenceOf
  [ word 1 "Birds" "NOUN" 2 "nsubj"
  , word 2 "sing" "VERB" 0 "root"
  , word 3 "slowly" "ADV" 2 "advmod"
  , word 4 "and" "CCONJ" 5 "cc"
  , word 5 "can" "AUX" 3 "conj"
  ]

-- | "Clearly and slowly speak we want": "speak" is an `xcomp`, which the
-- | mapping never reads; below it the coordinated adverbs are no fault.
clearlyAndSlowly ∷ Dependencies
clearlyAndSlowly = sentenceOf
  [ word 1 "Clearly" "ADV" 4 "advmod"
  , word 2 "and" "CCONJ" 3 "cc"
  , word 3 "slowly" "ADV" 1 "conj"
  , word 4 "speak" "VERB" 6 "xcomp"
  , word 5 "we" "PRON" 6 "nsubj"
  , word 6 "want" "VERB" 0 "root"
  ]

-- | "stone and garden walls we want": "walls" is an `xcomp`; below it the
-- | coordinated attributive nouns are no fault.
stoneAndGarden ∷ Dependencies
stoneAndGarden = sentenceOf
  [ word 1 "stone" "NOUN" 4 "compound"
  , word 2 "and" "CCONJ" 3 "cc"
  , word 3 "garden" "NOUN" 1 "conj"
  , word 4 "walls" "NOUN" 6 "xcomp"
  , word 5 "we" "PRON" 6 "nsubj"
  , word 6 "want" "VERB" 0 "root"
  ]

-- | "Birds of birds of … of red old small birds and cats sing": 33
-- | phrases, each on the noun before it, then a 34th, too deep to read,
-- | whose compound object has three candidate adjectives (71 the third).
deepCandidates ∷ Dependencies
deepCandidates = sentenceOf
  ( [ word 1 "Birds" "NOUN" 75 "nsubj" ]
      <> Array.concat (map phraseAt (Array.range 0 32))
      <>
        [ word 68 "of" "ADP" 72 "case"
        , word 69 "red" "ADJ" 72 "amod"
        , word 70 "old" "ADJ" 72 "amod"
        , word 71 "small" "ADJ" 72 "amod"
        , word 72 "birds" "NOUN" 67 "nmod"
        , word 73 "and" "CCONJ" 74 "cc"
        , word 74 "cats" "NOUN" 72 "conj"
        , word 75 "sing" "VERB" 0 "root"
        ]
  )
  where
  phraseAt index =
    [ word (2 * index + 2) "of" "ADP" (2 * index + 3) "case"
    , word (2 * index + 3) "birds" "NOUN" (nounBefore index) "nmod"
    ]
  nounBefore index = if index == 0 then 1 else 2 * index + 1

-- | "She studies and recites poems grammar", its edges sharing "grammar"
-- | and leaving "poems" "recites"'s own: a shared object beside an own
-- | one, which cannot be drawn; and a `# text` its words do not give.
mismatchedUndrawable ∷ Dependencies
mismatchedUndrawable = sentence { text = sentence.text <> " today" }
  where
  sentence = sentenceOf
    [ withDeps "2:nsubj" (word 1 "She" "PRON" 2 "nsubj")
    , withDeps "0:root" (word 2 "studies" "VERB" 0 "root")
    , withDeps "4:cc" (word 3 "and" "CCONJ" 4 "cc")
    , withDeps "0:root|2:conj" (word 4 "recites" "VERB" 2 "conj")
    , withDeps "4:obj" (word 5 "poems" "NOUN" 4 "obj")
    , withDeps "2:obj|4:obj" (word 6 "grammar" "NOUN" 4 "obj")
    ]

-- | The words with the DEPS given.
withDeps ∷ String → Array SyntacticWord → Array SyntacticWord
withDeps deps = map written
  where
  written item = item { opaque = item.opaque { deps = deps } }
