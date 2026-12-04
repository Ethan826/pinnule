-- | Generated analyses of every shape of the Phase 1 slice, with words
-- | from a small vocabulary so that repeats are common.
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
import Domain.Grammar (Analysis, NounPhrase, Sentence)
import Domain.Grammar.Head (headLabel)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (NounModifier, nounModifierWord)
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier, verbModifierWord)
import Test.Analyses (adjective, adverb, phrase)
import Test.PlainClause (PlainClause, plainOf, plainSentence)
import Test.QuickCheck.Gen (Gen, chooseInt, elements, oneOf, shuffle, vectorOf)

genWord ∷ Gen String
genWord = elements
  (NonEmptyArray.cons' "the" [ "clear", "rain", "is", "Love", "November" ])

genSentence ∷ Gen Sentence
genSentence = sentenceOf <$> genPhrase <*> genVerb <*> genObject
  <*> genVerbModifiers
  where
  sentenceOf subject words directObject modifiers = plainSentence
    { subject, predicate: { verb: { words, modifiers }, directObject } }
  genVerb = NonEmptyArray.cons' <$> genWord <*> genWords
  genWords = chooseInt 0 2 >>= flip vectorOf genWord
  genObject = oneOf
    (NonEmptyArray.cons' (pure Nothing) [ Just <$> genPhrase ])

genPhrase ∷ Gen NounPhrase
genPhrase = phraseOf <$> genHead <*> genNounModifiers
  where
  phraseOf head modifiers = { head, modifiers, appositive: Nothing }
  genHead = oneOf
    (NonEmptyArray.cons' (Head.Noun <$> genWord) [ Head.Pronoun <$> genWord ])

genNounModifiers ∷ Gen (Array NounModifier)
genNounModifiers = chooseInt 0 3 >>= flip vectorOf genModifier
  where
  genModifier = oneOf
    ( NonEmptyArray.cons' (Modifier.Article <$> genWord)
        [ adjective <$> genWord, Modifier.AttributiveNoun <$> genWord ]
    )

genVerbModifiers ∷ Gen (Array VerbModifier)
genVerbModifiers = chooseInt 0 3 >>= flip vectorOf (adverb <$> genWord)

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
-- | object swapped, the subject's modifiers moved to the object.
rearrangements ∷ Sentence → NonEmptyArray Sentence
rearrangements sentence =
  maybe (NonEmptyArray.singleton sentence) rearrangedPlain (plainOf sentence)

rearrangedPlain ∷ PlainClause → NonEmptyArray Sentence
rearrangedPlain clause = plainSentence
  <$> NonEmptyArray.cons' reversed [ swapped, moved ]
  where
  predicate = clause.predicate
  reversed =
    { subject: reversePhrase clause.subject
    , predicate:
        { verb:
            { words: NonEmptyArray.reverse predicate.verb.words
            , modifiers: Array.reverse predicate.verb.modifiers
            }
        , directObject: reversePhrase <$> predicate.directObject
        }
    }
  reversePhrase phrase = phrase { modifiers = Array.reverse phrase.modifiers }
  swapped = maybe clause swapWith predicate.directObject
  swapWith object = clause
    { subject = object, predicate { directObject = Just clause.subject } }
  moved = maybe clause moveTo predicate.directObject
  moveTo object = clause
    { subject { modifiers = [] }
    , predicate
        { directObject = Just object
            { modifiers = object.modifiers <> clause.subject.modifiers }
        }
    }

-- | The words of a tree, in tree order.
treeWords ∷ Sentence → Array String
treeWords sentence = maybe [] plainWords (plainOf sentence)

plainWords ∷ PlainClause → Array String
plainWords clause = phraseWords clause.subject
  <> NonEmptyArray.toArray clause.predicate.verb.words
  <> map verbModifierWord clause.predicate.verb.modifiers
  <> maybe [] phraseWords clause.predicate.directObject
  where
  phraseWords phrase = [ headLabel phrase.head ]
    <> map nounModifierWord phrase.modifiers

-- | A sentence's text: its tree's words with spaces, then a full stop.
writtenSentence ∷ Sentence → String
writtenSentence sentence = joinWith " " (treeWords sentence) <> "."

-- | A tree one word away from another, and that word.
type Edit = { word ∷ String, sentence ∷ Sentence }

-- | Every tree that lacks exactly one word of the given one: a word that
-- | fills no required slot goes (`freeRemovals`); one that does goes by a
-- | freely removable word moving into its place (`refilled`).
removals ∷ Sentence → Array Edit
removals sentence = maybe [] plainRemovals (plainOf sentence)

plainRemovals ∷ PlainClause → Array Edit
plainRemovals clause = map toEdit (free <> Array.concatMap refilled free)
  where
  free = freeRemovals clause
  toEdit removal =
    { word: removal.word, sentence: plainSentence removal.clause }

-- | A clause one word short, and the word it lacks.
type Removal = { word ∷ String, clause ∷ PlainClause }

-- | Each removal that leaves every required slot as it was: each modifier
-- | of any slot, each verb word while another remains, and the object
-- | when its head is its only word.
freeRemovals ∷ PlainClause → Array Removal
freeRemovals clause =
  (withSubject <$> removalsBy nounModifierWord clause.subject.modifiers)
    <> Array.catMaybes (Array.mapWithIndex verbRemoval verbWords)
    <> (withModifiers <$> removalsBy verbModifierWord verb.modifiers)
    <> maybe [] objectRemovals predicate.directObject
  where
  predicate = clause.predicate
  verb = predicate.verb
  verbWords = NonEmptyArray.toArray verb.words
  withSubject { word, rest } =
    { word, clause: clause { subject { modifiers = rest } } }
  withModifiers { word, rest } =
    { word, clause: clause { predicate { verb { modifiers = rest } } } }
  verbRemoval index word = withVerb word
    <$> NonEmptyArray.fromArray (withoutIndex index verbWords)
  withVerb word rest =
    { word, clause: clause { predicate { verb { words = rest } } } }
  objectRemovals object = loneHeadRemoval object
    <> (withObjectModifiers object <$> objectModifierRemovals object)
  objectModifierRemovals object =
    removalsBy nounModifierWord object.modifiers
  loneHeadRemoval object
    | Array.null object.modifiers = [ objectRemoved object ]
    | otherwise = []
  objectRemoved object =
    { word: headLabel object.head, clause: withObject Nothing }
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
    { word: headLabel clause.subject.head
    , clause: clause { subject { head = Head.Noun donor } }
    }
  verbRefilled
    | NonEmptyArray.length predicate.verb.words == 1 = [ soleVerbRefilled ]
    | otherwise = []
  soleVerbRefilled =
    { word: NonEmptyArray.head predicate.verb.words
    , clause: clause
        { predicate { verb { words = NonEmptyArray.singleton donor } } }
    }
  objectRefilled = maybe [] (Array.singleton <<< objectHeadRefilled)
    predicate.directObject
  objectHeadRefilled object =
    { word: headLabel object.head
    , clause: clause
        { predicate
            { directObject = Just (object { head = Head.Noun donor }) }
        }
    }

-- | Every tree with one more word than the given one: the word appended
-- | to the verb, as an adjective to each phrase, as an adverb to the verb,
-- | or, in a clause with no object, as a one-word object.
additions ∷ String → Sentence → Array Sentence
additions word sentence = maybe [] (plainAdditions word) (plainOf sentence)

plainAdditions ∷ String → PlainClause → Array Sentence
plainAdditions word clause = plainSentence
  <$> (grown <> maybe [ newObject ] objectAddition predicate.directObject)
  where
  newObject = objectWith (phrase word [])
  predicate = clause.predicate
  verb = predicate.verb
  grown =
    [ clause { subject { modifiers = withWord clause.subject.modifiers } }
    , clause
        { predicate { verb { words = NonEmptyArray.snoc verb.words word } } }
    , clause { predicate { verb { modifiers = withAdverb verb.modifiers } } }
    ]
  withWord modifiers = Array.snoc modifiers (adjective word)
  withAdverb modifiers = Array.snoc modifiers (adverb word)
  objectAddition object =
    [ objectWith (object { modifiers = withWord object.modifiers }) ]
  objectWith object = clause { predicate { directObject = Just object } }

-- | Each modifier removed in turn, with its word and the others.
removalsBy
  ∷ ∀ modifier
  . (modifier → String)
  → Array modifier
  → Array { word ∷ String, rest ∷ Array modifier }
removalsBy wordOf modifiers = Array.mapWithIndex removedAt modifiers
  where
  removedAt index modifier =
    { word: wordOf modifier, rest: withoutIndex index modifiers }

withoutIndex ∷ ∀ a. Int → Array a → Array a
withoutIndex index items = Array.take index items
  <> Array.drop (index + 1) items
