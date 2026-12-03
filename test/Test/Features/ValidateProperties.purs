module Test.Features.ValidateProperties (validateProperties) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), isJust, isNothing, maybe)
import Domain.Grammar (Analysis, Sentence)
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
import Test.PlainClause (PlainClause, plainOf)
import Test.QuickCheck (Result(..), (===))
import Test.QuickCheck.Gen (randomSample')
import Test.Sampled
  ( SampledGroup
  , Sizes
  , defaultSizes
  , property
  , sampled
  )
import Test.Spec.Assertions (shouldEqual)

-- | How many sentences the reach of the generator is judged on, in both
-- | tiers: a smaller sample could miss a shape it must reach.
reachSizes ∷ Sizes
reachSizes = { small: 400, full: 400 }

-- | Validation's generated properties, with their sample sizes (P2-T04e
-- | ruling 4).
validateProperties ∷ SampledGroup
validateProperties =
  { path: [ "Features.Validate, generated" ]
  , checks:
      [ sampled reachSizes "the generator reaches every shape of the slice"
          reachesShapes
      , sampled reachSizes "the one-word edits reach every kind"
          reachesEdits
      , property defaultSizes
          "removes each word of a tree that has three words or more"
          (everyWordRemoved <$> genSentence)
      , property defaultSizes "accepts every generated analysis and keeps it"
          (keeps <$> genAnalysis)
      , property defaultSizes
          "reports the missing word when any one word leaves the tree"
          (missingReported <$> genSentence)
      , property defaultSizes
          "reports the surplus word when the tree gains any one word"
          (surplusReported <$> genWord <*> genSentence)
      ]
  }
  where
  reachesShapes size = do
    sample ← liftEffect (randomSample' size genSentence)
    map (reachedIn sample) shapes `shouldEqual` map (const true) shapes
  reachesEdits size = do
    sample ← liftEffect (randomSample' size genSentence)
    map (flip Array.any (Array.concatMap editsOf sample)) editKinds
      `shouldEqual` map (const true) editKinds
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
  subjectHeadFromElsewhere change = onBoth subjectFromElsewhere change
    && subjectHeadReplaced change
  subjectFromElsewhere before after =
    after.subject.modifiers == before.subject.modifiers
  objectHeadFromElsewhere change = onBoth objectFromElsewhere change
    && objectHeadReplaced change
  objectFromElsewhere before after =
    objectModifiers after == objectModifiers before
  verbFromElsewhere change = onBoth verbModifiersKept change
    && verbReplaced change
  verbModifiersKept before after =
    after.predicate.verb.modifiers == before.predicate.verb.modifiers
  subjectHeadFromVerb change =
    subjectHeadReplaced change && verbShortened change
  subjectHeadFromObject change =
    subjectHeadReplaced change && objectRemoved change
  verbShortened = onBoth \before after → verbLength after < verbLength before
  verbLength clause = NonEmptyArray.length clause.predicate.verb.words
  objectRemoved = onBoth \before after →
    isJust before.predicate.directObject
      && isNothing after.predicate.directObject
  objectModifiers clause = map _.modifiers clause.predicate.directObject
  subjectHeadReplaced = onBoth \before after →
    before.subject.head /= after.subject.head
  objectHeadReplaced = onBoth \before after →
    isJust (objectHead before) && isJust (objectHead after)
      && objectHead before /= objectHead after
  verbReplaced = onBoth \before after →
    NonEmptyArray.length before.predicate.verb.words == 1
      && NonEmptyArray.length after.predicate.verb.words == 1
      && before.predicate.verb.words /= after.predicate.verb.words
  objectAdded = onBoth \before after →
    isNothing before.predicate.directObject
      && isJust after.predicate.directObject
  objectHead clause = map _.head clause.predicate.directObject

-- | The test on the change's two plain clauses; false where either is not
-- | plain, which the generators never make.
onBoth ∷ (PlainClause → PlainClause → Boolean) → Change → Boolean
onBoth test change =
  maybe false identity
    (test <$> plainOf change.original <*> plainOf change.edited)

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
  onPlain test sentence = maybe false test (plainOf sentence)
  hasObject = onPlain \clause → isJust clause.predicate.directObject
  subjectModified = onPlain \clause →
    not (Array.null clause.subject.modifiers)
  predicateModified = onPlain \clause →
    not (Array.null clause.predicate.verb.modifiers)
  severalVerbWords = onPlain \clause →
    NonEmptyArray.length clause.predicate.verb.words > 1
  objectHeadAlone = onPlain \clause →
    map unmodified clause.predicate.directObject == Just true
  unmodified phrase = Array.null phrase.modifiers
  repeatsAWord sentence =
    Array.length (Array.nub (treeWords sentence))
      < Array.length (treeWords sentence)
