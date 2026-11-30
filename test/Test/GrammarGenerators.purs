-- | Generated analyses of the Phase 1 slice: every shape the slice allows
-- | (object or none, zero to three modifiers on each phrase and on the
-- | predicate, a verb of one to three words, nouns and pronouns), with
-- | words drawn from a small vocabulary so that repeats are common.
module Test.GrammarGenerators
  ( genWord
  , genSentence
  , genAnalysis
  , treeWords
  , writtenSentence
  , Edit
  , removals
  , additions
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.String (joinWith)
import Domain.Grammar (Analysis, Clause, NounPhrase, Sentence(..))
import Domain.Grammar.Head (headWord)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (Modifier, modifierWord)
import Domain.Grammar.Modifier as Modifier
import Test.QuickCheck.Gen
  ( Gen
  , chooseInt
  , elements
  , oneOf
  , shuffle
  , vectorOf
  )

genWord ∷ Gen String
genWord = elements
  (NonEmptyArray.cons' "the" [ "clear", "rain", "is", "Love", "November" ])

genSentence ∷ Gen Sentence
genSentence = sentenceOf <$> genPhrase <*> genVerb <*> genObject
  <*> genModifiers
  where
  sentenceOf subject verb directObject modifiers = SimpleSentence
    { subject, predicate: { verb, directObject, modifiers } }
  genVerb = NonEmptyArray.cons' <$> genWord <*> genWords
  genWords = chooseInt 0 2 >>= flip vectorOf genWord
  genObject = oneOf
    (NonEmptyArray.cons' (pure Nothing) [ Just <$> genPhrase ])

genPhrase ∷ Gen NounPhrase
genPhrase = phraseOf <$> genHead <*> genModifiers
  where
  phraseOf head modifiers = { head, modifiers }
  genHead = oneOf
    (NonEmptyArray.cons' (Head.Noun <$> genWord) [ Head.Pronoun <$> genWord ])

genModifiers ∷ Gen (Array Modifier)
genModifiers = chooseInt 0 3 >>= flip vectorOf genModifier
  where
  genModifier = oneOf
    ( NonEmptyArray.cons' (Modifier.Article <$> genWord)
        [ Modifier.Adjective <$> genWord
        , Modifier.Noun <$> genWord
        , Modifier.Adverb <$> genWord
        ]
    )

-- | One to three alternatives over the same words, and the sentence they
-- | come from with its words in a shuffled order.
genAnalysis ∷ Gen Analysis
genAnalysis = do
  first ← genSentence
  count ← chooseInt 0 2
  others ← vectorOf count (elements (rearrangements first))
  shuffled ← shuffle (treeWords first)
  pure
    { sentence: joinWith " " shuffled <> "."
    , alternatives: NonEmptyArray.cons' first others
    }

-- | Other trees over the same words: every list reversed, subject and
-- | object swapped, the predicate's modifiers moved to the subject.
rearrangements ∷ Sentence → NonEmptyArray Sentence
rearrangements (SimpleSentence clause) = SimpleSentence
  <$> NonEmptyArray.cons' reversed [ swapped, moved ]
  where
  predicate = clause.predicate
  reversed =
    { subject: reversePhrase clause.subject
    , predicate:
        { verb: NonEmptyArray.reverse predicate.verb
        , directObject: reversePhrase <$> predicate.directObject
        , modifiers: Array.reverse predicate.modifiers
        }
    }
  reversePhrase phrase = phrase { modifiers = Array.reverse phrase.modifiers }
  swapped = maybe clause swapWith predicate.directObject
  swapWith object = clause
    { subject = object, predicate { directObject = Just clause.subject } }
  moved = clause
    { subject { modifiers = clause.subject.modifiers <> predicate.modifiers }
    , predicate { modifiers = [] }
    }

-- | The words of a tree, in tree order.
treeWords ∷ Sentence → Array String
treeWords (SimpleSentence clause) = phraseWords clause.subject
  <> NonEmptyArray.toArray clause.predicate.verb
  <> map modifierWord clause.predicate.modifiers
  <> maybe [] phraseWords clause.predicate.directObject
  where
  phraseWords phrase = [ headWord phrase.head ]
    <> map modifierWord phrase.modifiers

-- | A sentence's text: its tree's words with spaces, then a full stop.
writtenSentence ∷ Sentence → String
writtenSentence sentence = joinWith " " (treeWords sentence) <> "."

-- | A tree one word away from another, and that word.
type Edit = { word ∷ String, sentence ∷ Sentence }

-- | Every tree that lacks exactly one word of the given one. A word that
-- | fills no required slot simply goes (`freeRemovals`). A word that does
-- | (the subject's head, a one-word verb, the object's head) goes by
-- | having a freely removable word from any slot moved into its place
-- | (`refilled`), so the donor may be a modifier anywhere, a verb word of
-- | several, or an object's lone head. Mandatory slots stay filled, since
-- | the types require them.
removals ∷ Sentence → Array Edit
removals (SimpleSentence clause) = map toEdit
  (free <> Array.concatMap refilled free)
  where
  free = freeRemovals clause
  toEdit removal =
    { word: removal.word, sentence: SimpleSentence removal.clause }

-- | A clause one word short, and the word it lacks.
type Removal = { word ∷ String, clause ∷ Clause }

-- | Each removal that leaves every required slot as it was: each modifier
-- | of any slot, each verb word while another remains, and the object
-- | when its head is its only word.
freeRemovals ∷ Clause → Array Removal
freeRemovals clause =
  (withSubject <$> modifierRemovals clause.subject.modifiers)
    <> Array.catMaybes (Array.mapWithIndex verbRemoval verbWords)
    <> (withModifiers <$> modifierRemovals predicate.modifiers)
    <> maybe [] objectRemovals predicate.directObject
  where
  predicate = clause.predicate
  verbWords = NonEmptyArray.toArray predicate.verb
  withSubject { word, rest } =
    { word, clause: clause { subject { modifiers = rest } } }
  withModifiers { word, rest } =
    { word, clause: clause { predicate { modifiers = rest } } }
  verbRemoval index word = withVerb word
    <$> NonEmptyArray.fromArray (withoutIndex index verbWords)
  withVerb word rest = { word, clause: clause { predicate { verb = rest } } }
  objectRemovals object = loneHeadRemoval object
    <> (withObjectModifiers object <$> modifierRemovals object.modifiers)
  loneHeadRemoval object
    | Array.null object.modifiers = [ objectRemoved object ]
    | otherwise = []
  objectRemoved object =
    { word: headWord object.head, clause: withObject Nothing }
  withObjectModifiers object { word, rest } =
    { word, clause: withObject (Just object { modifiers = rest }) }
  withObject directObject =
    clause { predicate { directObject = directObject } }

-- | The removed word moved into each required slot of the clause it left,
-- | so that the slot's own word is the one missing: the subject's head, a
-- | one-word verb, the object's head.
refilled ∷ Removal → Array Removal
refilled { word: donor, clause } =
  [ subjectRefilled ] <> verbRefilled <> objectRefilled
  where
  predicate = clause.predicate
  subjectRefilled =
    { word: headWord clause.subject.head
    , clause: clause { subject { head = Head.Noun donor } }
    }
  verbRefilled
    | NonEmptyArray.length predicate.verb == 1 = [ soleVerbRefilled ]
    | otherwise = []
  soleVerbRefilled =
    { word: NonEmptyArray.head predicate.verb
    , clause: clause { predicate { verb = NonEmptyArray.singleton donor } }
    }
  objectRefilled = maybe [] (Array.singleton <<< objectHeadRefilled)
    predicate.directObject
  objectHeadRefilled object =
    { word: headWord object.head
    , clause: clause
        { predicate
            { directObject = Just (object { head = Head.Noun donor }) }
        }
    }

-- | Every tree with one more word than the given one: the word appended
-- | to the verb, as an adjective to each phrase and to the predicate, or,
-- | in a clause with no object, as a one-word object.
additions ∷ String → Sentence → Array Sentence
additions word (SimpleSentence clause) = SimpleSentence
  <$> (grown <> maybe [ newObject ] objectAddition predicate.directObject)
  where
  newObject = objectWith { head: Head.Noun word, modifiers: [] }
  predicate = clause.predicate
  grown =
    [ clause { subject { modifiers = withWord clause.subject.modifiers } }
    , clause { predicate { verb = NonEmptyArray.snoc predicate.verb word } }
    , clause { predicate { modifiers = withWord predicate.modifiers } }
    ]
  withWord modifiers = Array.snoc modifiers (Modifier.Adjective word)
  objectAddition object =
    [ objectWith (object { modifiers = withWord object.modifiers }) ]
  objectWith object = clause { predicate { directObject = Just object } }

modifierRemovals
  ∷ Array Modifier → Array { word ∷ String, rest ∷ Array Modifier }
modifierRemovals modifiers = Array.mapWithIndex removedAt modifiers
  where
  removedAt index modifier =
    { word: modifierWord modifier, rest: withoutIndex index modifiers }

withoutIndex ∷ ∀ a. Int → Array a → Array a
withoutIndex index items = Array.take index items
  <> Array.drop (index + 1) items
