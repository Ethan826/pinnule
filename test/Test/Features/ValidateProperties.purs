module Test.Features.ValidateProperties (validatePropertiesSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), isJust, isNothing)
import Domain.Grammar (Analysis, Sentence(..))
import Effect.Class (liftEffect)
import Features.Validate (analysisOf)
import Test.Analyses (invalid, mismatchAt, validated)
import Test.GrammarGenerators
  ( additions
  , genAnalysis
  , genSentence
  , genWord
  , removals
  , treeWords
  , writtenSentence
  )
import Test.QuickCheck (Result(..), quickCheckGen, (===))
import Test.QuickCheck.Gen (randomSample')
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

validatePropertiesSpec ∷ Spec Unit
validatePropertiesSpec = describe "Features.Validate, generated" do
  it "the generator reaches every shape of the slice" do
    sample ← liftEffect (randomSample' 400 genSentence)
    map (reachedIn sample) shapes `shouldEqual` map (const true) shapes
  it "the one-word edits reach every kind" do
    sample ← liftEffect (randomSample' 400 genSentence)
    map (flip Array.any (Array.concatMap editsOf sample)) editKinds
      `shouldEqual` map (const true) editKinds
  it "removes each word of a tree that has three words or more" do
    liftEffect (quickCheckGen (everyWordRemoved <$> genSentence))
  it "accepts every generated analysis and keeps it" do
    liftEffect (quickCheckGen (keeps <$> genAnalysis))
  it "reports the missing word when any one word leaves the tree" do
    liftEffect (quickCheckGen (missingReported <$> genSentence))
  it "reports the surplus word when the tree gains any one word" do
    liftEffect (quickCheckGen (surplusReported <$> genWord <*> genSentence))
  where
  reachedIn sample shape = Array.any shape sample
  keeps analysis = (analysisOf <$> validated analysis) === Right analysis
  missingReported sentence =
    map (validated <<< analysisWith sentence <<< _.sentence) edits
      === map missingWord edits
    where
    edits = removals sentence
  missingWord edit = invalid (mismatchAt 0 [ edit.word ] []) []
  surplusReported word sentence =
    map (validated <<< analysisWith sentence) grown
      === map (const (invalid (mismatchAt 0 [] [ word ]) [])) grown
    where
    grown = additions word sentence

-- | A tree of three words or more keeps two after losing any one, enough
-- | for a subject's head and a verb, so every word it holds has a removal.
everyWordRemoved ∷ Sentence → Result
everyWordRemoved sentence =
  removedWords (treeWords sentence) (map _.word (removals sentence))

-- | The distinct words a tree holds against the distinct words its
-- | removals take, for a tree with enough words.
removedWords ∷ Array String → Array String → Result
removedWords words removed
  | Array.length words < minimumForRemoval = Success
  | otherwise = sameDistinct removed words

sameDistinct ∷ Array String → Array String → Result
sameDistinct removed words = distinct removed === distinct words
  where
  distinct = Array.sort <<< Array.nub

-- | The fewest words a tree needs before any one of them can go: a
-- | subject's head and a verb word must remain.
minimumForRemoval ∷ Int
minimumForRemoval = 3

-- | The original sentence's text with another tree as its one analysis.
analysisWith ∷ Sentence → Sentence → Analysis
analysisWith original tree =
  { sentence: writtenSentence original
  , alternatives: NonEmptyArray.singleton tree
  }

-- | A tree and each tree one word away from it, removed or added.
type Change = { original ∷ Sentence, edited ∷ Sentence }

editsOf ∷ Sentence → Array Change
editsOf original = map changeTo
  (map _.sentence (removals original) <> additions "rain" original)
  where
  changeTo edited = { original, edited }

-- | Edits that move a word into a slot the types require or create, so
-- | the removal and addition properties cover them: a subject's or an
-- | object's head replaced, a one-word verb replaced, each also by a word
-- | from another slot (its own modifiers left as they were, or a verb
-- | word or the object given up), and an object added to a clause that
-- | had none.
editKinds ∷ Array (Change → Boolean)
editKinds =
  [ subjectHeadReplaced
  , objectHeadReplaced
  , verbReplaced
  , objectAdded
  , subjectHeadFromElsewhere
  , objectHeadFromElsewhere
  , verbFromElsewhere
  , subjectHeadFromVerb
  , subjectHeadFromObject
  ]
  where
  subjectHeadFromElsewhere change@{ original: SimpleSentence before } =
    subjectHeadReplaced change
      && subjectModifiersOf change.edited == before.subject.modifiers
  objectHeadFromElsewhere change@{ original: SimpleSentence before } =
    objectHeadReplaced change
      && objectModifiersOf change.edited == objectModifiers before
  verbFromElsewhere change@{ original: SimpleSentence before } =
    verbReplaced change
      && verbModifiersOf change.edited == before.predicate.verb.modifiers
  subjectHeadFromVerb change =
    subjectHeadReplaced change && verbShortened change
  subjectHeadFromObject change =
    subjectHeadReplaced change && objectRemoved change
  verbShortened
    { original: SimpleSentence before, edited: SimpleSentence after } =
    verbLength after < verbLength before
  verbLength clause = NonEmptyArray.length clause.predicate.verb.words
  objectRemoved
    { original: SimpleSentence before, edited: SimpleSentence after } =
    isJust before.predicate.directObject
      && isNothing after.predicate.directObject
  subjectModifiersOf (SimpleSentence clause) = clause.subject.modifiers
  verbModifiersOf (SimpleSentence clause) = clause.predicate.verb.modifiers
  objectModifiersOf (SimpleSentence clause) = objectModifiers clause
  objectModifiers clause = map _.modifiers clause.predicate.directObject
  subjectHeadReplaced
    { original: SimpleSentence before, edited: SimpleSentence after } =
    before.subject.head /= after.subject.head
  objectHeadReplaced
    { original: SimpleSentence before, edited: SimpleSentence after } =
    isJust (objectHead before) && isJust (objectHead after)
      && objectHead before /= objectHead after
  verbReplaced
    { original: SimpleSentence before, edited: SimpleSentence after } =
    NonEmptyArray.length before.predicate.verb.words == 1
      && NonEmptyArray.length after.predicate.verb.words == 1
      && before.predicate.verb.words /= after.predicate.verb.words
  objectAdded
    { original: SimpleSentence before, edited: SimpleSentence after } =
    isNothing before.predicate.directObject
      && isJust after.predicate.directObject
  objectHead clause = map _.head clause.predicate.directObject

-- | Shapes the generator must reach, so the properties are not vacuous.
shapes ∷ Array (Sentence → Boolean)
shapes =
  [ hasObject
  , not <<< hasObject
  , subjectModified
  , predicateModified
  , severalVerbWords
  , objectHeadAlone
  , repeatsAWord
  ]
  where
  hasObject (SimpleSentence clause) = isJust clause.predicate.directObject
  subjectModified (SimpleSentence clause) =
    not (Array.null clause.subject.modifiers)
  predicateModified (SimpleSentence clause) =
    not (Array.null clause.predicate.verb.modifiers)
  severalVerbWords (SimpleSentence clause) =
    NonEmptyArray.length clause.predicate.verb.words > 1
  objectHeadAlone (SimpleSentence clause) =
    map unmodified clause.predicate.directObject == Just true
  unmodified phrase = Array.null phrase.modifiers
  repeatsAWord sentence =
    Array.length (Array.nub (treeWords sentence))
      < Array.length (treeWords sentence)
