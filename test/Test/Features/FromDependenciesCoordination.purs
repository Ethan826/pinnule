-- | The mapping of coordination on sentences built in the test (P2-T06b,
-- | Tests): the cap counts true candidates only, so an object another
-- | part's object keeps from sharing leaves two candidates and four
-- | readings, and a third true candidate is refused at itself; a "both"
-- | is a correlative only on the first conjunct, before it, with "and"
-- | written; an understood joiner copies the conjunction the list writes;
-- | an adverb before a lifted preposition stays on the phrase; and below
-- | a relation the mapping never reads the earliest fault is still found
-- | (P2-T06 review 3 F13).
module Test.Features.FromDependenciesCoordination
  ( fromDependenciesCoordinationSpec
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), hush, isRight)
import Data.Maybe (Maybe(..))
import Domain.Dependencies (Dependencies)
import Domain.Grammar (Analysis)
import Effect.Aff (Aff)
import Format.Analysis (decodeAnalysis)
import Test.Conllu.Built (codeAndCulprit, mapped, sentenceOf, word)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

fromDependenciesCoordinationSpec ∷ Spec Unit
fromDependenciesCoordinationSpec =
  describe "Features.FromDependencies, coordination" do
    it "reads two true candidates four ways, an object kept own aside"
      $ deferred \_ →
          map readingCount (hush (mapped aloudToday)) `shouldEqual` Just 4
    it "refuses a third true candidate at itself" $ deferred \_ →
      codeAndCulprit (mapped threeCandidates) `shouldEqual`
        Left "too-many-readings at 7"
    it "keeps both a determiner on a later conjunct" $ deferred \_ →
      mapsTo bothLater bothLaterJson
    it "keeps both a determiner when or is written" $ deferred \_ →
      mapsTo bothOr bothOrJson
    it "copies or into an understood joiner" $ deferred \_ →
      mapsTo understoodOr understoodOrJson
    it "keeps an adverb before a lifted preposition on the phrase"
      $ deferred \_ → mapsTo onlyInPark onlyInParkJson
    it "reports a fault below an unread relation at its word" $ deferred
      \_ →
        codeAndCulprit (mapped (belowUnread "the" "DET" "det"))
          `shouldEqual` Left "unsupported-relation at 1"
    it "reports the unread relation when nothing below it is at fault"
      $ deferred \_ →
          codeAndCulprit (mapped (belowUnread "very" "ADV" "advmod"))
            `shouldEqual` Left "unsupported-relation at 5"

-- | The sentence maps to the analysis the JSON v2 document gives.
mapsTo ∷ Dependencies → String → Aff Unit
mapsTo sentence json = do
  isRight (decodeAnalysis json) `shouldEqual` true
  hush (mapped sentence) `shouldEqual` hush (decodeAnalysis json)

readingCount ∷ Analysis → Int
readingCount analysis = NonEmptyArray.length analysis.alternatives

-- | "She studies grammar and recites poems aloud today": "poems" may not
-- | be shared, as "studies" has its own object, so "aloud" and "today"
-- | are the only candidates.
aloudToday ∷ Dependencies
aloudToday = sentenceOf
  [ word 1 "She" "PRON" 2 "nsubj"
  , word 2 "studies" "VERB" 0 "root"
  , word 3 "grammar" "NOUN" 2 "obj"
  , word 4 "and" "CCONJ" 5 "cc"
  , word 5 "recites" "VERB" 2 "conj"
  , word 6 "poems" "NOUN" 5 "obj"
  , word 7 "aloud" "ADV" 5 "advmod"
  , word 8 "today" "ADV" 5 "advmod"
  ]

-- | "She studies and recites poems aloud today": "poems", "aloud" and
-- | "today" are all candidates.
threeCandidates ∷ Dependencies
threeCandidates = sentenceOf
  [ word 1 "She" "PRON" 2 "nsubj"
  , word 2 "studies" "VERB" 0 "root"
  , word 3 "and" "CCONJ" 4 "cc"
  , word 4 "recites" "VERB" 2 "conj"
  , word 5 "poems" "NOUN" 4 "obj"
  , word 6 "aloud" "ADV" 4 "advmod"
  , word 7 "today" "ADV" 4 "advmod"
  ]

bothLater ∷ Dependencies
bothLater = sentenceOf
  [ word 1 "Cats" "NOUN" 5 "nsubj"
  , word 2 "and" "CCONJ" 4 "cc"
  , word 3 "both" "DET" 4 "det"
  , word 4 "dogs" "NOUN" 1 "conj"
  , word 5 "sing" "VERB" 0 "root"
  ]

bothLaterJson ∷ String
bothLaterJson = document "Cats and both dogs sing"
  ( "{ \"conjuncts\": [ { \"head\": { \"noun\": \"Cats\" } }, "
      <> "{ \"head\": { \"noun\": \"dogs\" }, \"modifiers\": "
      <> "[ { \"adjective\": \"both\" } ] } ], "
      <> "\"joiners\": [ { \"conjunction\": \"and\" } ] }"
  )

bothOr ∷ Dependencies
bothOr = sentenceOf
  [ word 1 "Both" "DET" 2 "det"
  , word 2 "cats" "NOUN" 5 "nsubj"
  , word 3 "or" "CCONJ" 4 "cc"
  , word 4 "dogs" "NOUN" 2 "conj"
  , word 5 "sing" "VERB" 0 "root"
  ]

bothOrJson ∷ String
bothOrJson = document "Both cats or dogs sing"
  ( "{ \"conjuncts\": [ { \"head\": { \"noun\": \"cats\" }, \"modifiers\": "
      <> "[ { \"adjective\": \"Both\" } ] }, "
      <> "{ \"head\": { \"noun\": \"dogs\" } } ], "
      <> "\"joiners\": [ { \"conjunction\": \"or\" } ] }"
  )

-- | "Cats dogs or mice sing": the first gap writes no conjunction.
understoodOr ∷ Dependencies
understoodOr = sentenceOf
  [ word 1 "Cats" "NOUN" 5 "nsubj"
  , word 2 "dogs" "NOUN" 1 "conj"
  , word 3 "or" "CCONJ" 4 "cc"
  , word 4 "mice" "NOUN" 1 "conj"
  , word 5 "sing" "VERB" 0 "root"
  ]

understoodOrJson ∷ String
understoodOrJson = document "Cats dogs or mice sing"
  ( "{ \"conjuncts\": [ { \"head\": { \"noun\": \"Cats\" } }, "
      <> "{ \"head\": { \"noun\": \"dogs\" } }, "
      <> "{ \"head\": { \"noun\": \"mice\" } } ], "
      <> "\"joiners\": [ { \"understood\": \"or\" }, "
      <> "{ \"conjunction\": \"or\" } ] }"
  )

onlyInPark ∷ Dependencies
onlyInPark = sentenceOf
  [ word 1 "Birds" "NOUN" 2 "nsubj"
  , word 2 "sing" "VERB" 0 "root"
  , word 3 "only" "ADV" 6 "advmod"
  , word 4 "in" "ADP" 6 "case"
  , word 5 "the" "DET" 6 "det"
  , word 6 "park" "NOUN" 2 "obl"
  , word 7 "and" "CCONJ" 8 "cc"
  , word 8 "garden" "NOUN" 6 "conj"
  ]

onlyInParkJson ∷ String
onlyInParkJson = "{ \"format\": 2, \"sentence\": "
  <> "\"Birds sing only in the park and garden\", \"alternatives\": [ { "
  <> "\"subject\": { \"head\": { \"noun\": \"Birds\" } }, \"predicate\": "
  <> "{ \"verb\": { \"words\": [ \"sing\" ], \"modifiers\": [ "
  <> "{ \"phrase\": { \"preposition\": \"in\", \"object\": "
  <> "{ \"conjuncts\": [ { \"head\": { \"noun\": \"park\" }, "
  <> "\"modifiers\": [ { \"article\": \"the\" } ] }, "
  <> "{ \"head\": { \"noun\": \"garden\" } } ], "
  <> "\"joiners\": [ { \"conjunction\": \"and\" } ] }, "
  <> "\"modifiers\": [ { \"adverb\": \"only\" } ] } } ] } } } ] }"

-- | "<first> quickly Birds seem happy": "happy" is an `xcomp`, which the
-- | mapping never reads, and below it "quickly" has the first word as a
-- | dependent, an adverb's only when it is one.
belowUnread ∷ String → String → String → Dependencies
belowUnread form upos relation = sentenceOf
  [ word 1 form upos 2 relation
  , word 2 "quickly" "ADV" 5 "advmod"
  , word 3 "Birds" "NOUN" 4 "nsubj"
  , word 4 "seem" "VERB" 0 "root"
  , word 5 "happy" "ADJ" 4 "xcomp"
  ]

-- | A document of one reading: the subject given, the verb "sing".
document ∷ String → String → String
document sentence subject = "{ \"format\": 2, \"sentence\": "
  <> show sentence
  <> ", \"alternatives\": [ { \"subject\": "
  <> subject
  <> ", \"predicate\": { \"verb\": { \"words\": [ \"sing\" ] } } } ] }"
