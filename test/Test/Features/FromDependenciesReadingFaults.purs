-- | Sentence faults and reading faults (P2-T06b, session ruling R2, review
-- | 3 F3 and F4): only where each candidate attaches varies between
-- | readings. A fault of the basic tree with the candidates detached, or
-- | of a candidate's own subtree read in its own role, keeps its place in
-- | ruling 3's order; a fault that arises only once the candidates are
-- | attached is that reading's, `no-reading` under a trusted settlement,
-- | and no bar to `too-many-readings` over the cap. The cap and the
-- | settlement are chosen before any reading is built, so forty
-- | candidates finish (F1).
module Test.Features.FromDependenciesReadingFaults
  ( readingFaultsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Domain.Dependencies
  ( Dependencies
  , SyntacticWord
  , headNumber
  , wordIdNumber
  )
import Test.Conllu.Built (codeAndCulprit, mapped, sentenceOf, word)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | How many adverbs follow the last verb: far more candidates than
-- | every reading of them could be built for.
manyAdverbs ∷ Int
manyAdverbs = 40

-- | The ID of the first adverb, after "Birds sing and dance".
firstAdverb ∷ Int
firstAdverb = 5

lastAdverb ∷ Int
lastAdverb = firstAdverb + manyAdverbs - 1

readingFaultsSpec ∷ Spec Unit
readingFaultsSpec =
  describe "Features.FromDependencies, sentence and reading faults" do
    it "gives no-reading where a trusted settlement cannot be drawn"
      $ deferred \_ →
          codeAndCulprit (mapped (airlines (localDeps shortRoot) []))
            `shouldEqual` Left "no-reading at 0"
    it "caps three candidates whatever the all-own reading refuses"
      $ deferred \_ →
          codeAndCulprit (mapped (airlinesWithPhrases blankDeps []))
            `shouldEqual` Left "too-many-readings at 10"
    it "draws the phrases' sentence when trusted edges share Canadian"
      $ deferred \_ →
          readingCount (airlinesWithPhrases (sharedDeps longRoot) [])
            `shouldEqual` Right 1
    it "reports a sentence fault before no-reading" $ deferred \_ →
      codeAndCulprit
        (mapped (airlines (localDeps shortRoot) (unread 8 "7:dep")))
        `shouldEqual` Left "unsupported-relation at 8"
    it "reports a sentence fault before too-many-readings" $ deferred \_ →
      codeAndCulprit
        (mapped (airlinesWithPhrases blankDeps (unread 12 "_")))
        `shouldEqual` Left "unsupported-relation at 12"
    it "refuses the third of forty candidates" $ deferred \_ →
      codeAndCulprit (mapped (manyCandidates false)) `shouldEqual`
        Left ("too-many-readings at " <> show (firstAdverb + 2))
    it "settles forty candidates by trusted edges" $ deferred \_ →
      readingCount (manyCandidates true) `shouldEqual` Right 1

-- | How many readings the bridge gives, or its refusal.
readingCount ∷ Dependencies → Either String Int
readingCount sentence =
  map (NonEmptyArray.length <<< _.alternatives)
    (codeAndCulprit (mapped sentence))

-- | Each row's DEPS by its ID, for one way of writing the column.
type DepsOf = Int → String → String

-- | No DEPS on any row.
blankDeps ∷ DepsOf
blankDeps _ _ = "_"

-- | Trusted edges keeping "Canadian" "Airlines"'s own, the root, "expanded",
-- | at the ID given: "Airways" has an edge to it.
localDeps ∷ Int → DepsOf
localDeps expanded id basic
  | id == airways = airwaysDeps expanded
  | otherwise = basic

-- | "Airways"'s edges: to its first conjunct, and to the root at the ID
-- | given, its first conjunct's head.
airwaysDeps ∷ Int → String
airwaysDeps expanded = "4:conj|" <> show expanded <> ":nsubj"

-- | Trusted edges sharing "Canadian" across "Airlines and Airways".
sharedDeps ∷ Int → DepsOf
sharedDeps expanded id basic
  | id == canadian = "4:compound|6:compound"
  | otherwise = localDeps expanded id basic

canadian ∷ Int
canadian = 1

airways ∷ Int
airways = 6

-- | The IDs of "expanded" in the two sentences.
shortRoot ∷ Int
shortRoot = 7

longRoot ∷ Int
longRoot = 11

-- | "Canadian and American Airlines and Airways expanded", with the
-- | words given after it; "expanded" numbered 7.
airlines ∷ DepsOf → Array (Array SyntacticWord) → Dependencies
airlines deps after = sentenceOf
  ( map (withDeps deps)
      [ word 1 "Canadian" "PROPN" 4 "compound"
      , word 2 "and" "CCONJ" 3 "cc"
      , word 3 "American" "PROPN" 1 "conj"
      , word 4 "Airlines" "PROPN" 7 "nsubj"
      , word 5 "and" "CCONJ" 6 "cc"
      , word 6 "Airways" "PROPN" 4 "conj"
      , word 7 "expanded" "VERB" 0 "root"
      ]
      <> after
  )

-- | "Canadian and American Airlines and Airways of Canada with routes
-- | expanded", with the words given after it: candidates at 1, 8 and 10.
airlinesWithPhrases ∷ DepsOf → Array (Array SyntacticWord) → Dependencies
airlinesWithPhrases deps after = sentenceOf
  ( map (withDeps deps)
      [ word 1 "Canadian" "PROPN" 4 "compound"
      , word 2 "and" "CCONJ" 3 "cc"
      , word 3 "American" "PROPN" 1 "conj"
      , word 4 "Airlines" "PROPN" 11 "nsubj"
      , word 5 "and" "CCONJ" 6 "cc"
      , word 6 "Airways" "PROPN" 4 "conj"
      , word 7 "of" "ADP" 8 "case"
      , word 8 "Canada" "PROPN" 6 "nmod"
      , word 9 "with" "ADP" 10 "case"
      , word 10 "routes" "NOUN" 6 "nmod"
      , word 11 "expanded" "VERB" 0 "root"
      ]
      <> after
  )

-- | A word on "expanded" with a relation the bridge reads nowhere, at
-- | the ID given, with the DEPS given.
unread ∷ Int → String → Array (Array SyntacticWord)
unread id deps =
  [ map (written deps) (word id "now" "ADV" (id - 1) "dep") ]

-- | "Birds sing and dance loudly loudly …", forty adverbs on "dance";
-- | with trusted edges, each its own.
manyCandidates ∷ Boolean → Dependencies
manyCandidates trusted = sentenceOf
  ( map (withDeps depsOf)
      ( [ word 1 "Birds" "NOUN" 2 "nsubj"
        , word 2 "sing" "VERB" 0 "root"
        , word 3 "and" "CCONJ" 4 "cc"
        , word 4 "dance" "VERB" 2 "conj"
        ]
          <> map loudly (Array.range firstAdverb lastAdverb)
      )
  )
  where
  loudly id = word id "loudly" "ADV" 4 "advmod"
  depsOf id basic
    | not trusted = "_"
    | id == 4 = "0:root|2:conj"
    | otherwise = basic

-- | The words with the DEPS the function gives from each one's ID and
-- | its basic edge.
withDeps ∷ DepsOf → Array SyntacticWord → Array SyntacticWord
withDeps deps = map rewritten
  where
  rewritten item = written (deps (wordIdNumber item.id) (basicOf item)) item
  basicOf item = show (headNumber item.head) <> ":" <> item.relation

written ∷ String → SyntacticWord → SyntacticWord
written deps item = item { opaque = item.opaque { deps = deps } }
