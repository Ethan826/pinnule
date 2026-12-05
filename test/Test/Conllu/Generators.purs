-- | Sentences for the bridge's totality properties (P2-T06, Tests). A
-- | generated tree follows the clause the mapping reads (a verb with a
-- | subject, auxiliaries, an object, adverbs and phrases; nouns with
-- | articles, adjectives, possessives, attributive nouns and phrases), so
-- | many map; one relation in four is drawn from every relation instead,
-- | so many are refused. Its CoNLL-U text may then be damaged one way
-- | (`Test.Conllu.Damages`).
module Test.Conllu.Generators
  ( genDependencies
  , genMalformed
  , genConllu
  , conlluOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldl, sum)
import Data.String (joinWith)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Data.Maybe (maybe)
import Domain.Dependencies
  ( Dependencies
  , SyntacticWord
  , headNumber
  , mkHead
  , mkWordId
  , wordIdNumber
  )
import Test.Conllu.Damages (damages)
import Test.QuickCheck.Gen
  ( Gen
  , arrayOf
  , chooseInt
  , elements
  , frequency
  , oneOf
  , vectorOf
  )

-- | A word with its dependents before and after it, in sentence order.
newtype Node = Node NodeFields

type NodeFields =
  { form ∷ String
  , upos ∷ String
  , relation ∷ String
  , before ∷ Array Node
  , after ∷ Array Node
  }

-- | Every relation the properties draw from: those the mapping reads,
-- | coordination, ClearNLP's, and some it refuses.
relations ∷ NonEmptyArray String
relations =
  NonEmptyArray.cons' "nsubj"
    [ "nsubj:pass", "aux", "aux:pass", "obj", "advmod", "compound:prt" ]
    <> NonEmptyArray.cons' "obl"
      [ "obl:agent", "flat", "flat:name", "compound" ]
    <> NonEmptyArray.cons' "nmod:desc" [ "det", "amod", "nummod", "det:predet" ]
    <> NonEmptyArray.cons' "nmod:poss" [ "det:poss", "nmod", "appos", "case" ]
    <> NonEmptyArray.cons' "punct" [ "conj", "cc", "dobj", "xcomp", "obl:tmod" ]

-- | A tree's words with their heads, and its text.
genDependencies ∷ Gen Dependencies
genDependencies = dependenciesOf <$> genClause

-- | A generated tree whose heads are redrawn at random, some on the word
-- | itself, past the last word, or in a cycle.
genMalformed ∷ Gen Dependencies
genMalformed = do
  sentence ← genDependencies
  words ← traverse (redrawn (Array.length sentence.words)) sentence.words
  pure sentence { words = words }
  where
  redrawn count word = headed word <$> chooseInt 0 (count + 2)
  headed word number = maybe word (word { head = _ }) (mkHead number)

-- | The CoNLL-U text of a generated tree, damaged one way or not at all.
genConllu ∷ Gen String
genConllu = do
  sentence ← genDependencies
  damage ← elements damages
  damage (conlluOf sentence)

-- | The sentence as CoNLL-U text, one row a word.
conlluOf ∷ Dependencies → String
conlluOf sentence =
  joinWith "\n"
    ([ "# text = " <> sentence.text ] <> map rowOf sentence.words) <> "\n"

rowOf ∷ SyntacticWord → String
rowOf word = joinWith "\t"
  [ show (wordIdNumber word.id)
  , word.form
  , "_"
  , word.upos
  , "_"
  , "_"
  , show (headNumber word.head)
  , word.relation
  , "_"
  , "_"
  ]

genClause ∷ Gen Node
genClause = do
  subject ← genNoun "nsubj"
  auxiliaries ← arrayOf (simpleWith "can" "AUX" <$> relation "aux")
  objects ← chooseInt 0 1 >>= flip vectorOf (genNoun "obj")
  adverbs ← chooseInt 0 2 >>= flip vectorOf genVerbModifier
  root ← relation "root"
  pure $ Node
    { form: "sing"
    , upos: "VERB"
    , relation: root
    , before: [ subject ] <> Array.take 1 auxiliaries
    , after: objects <> adverbs
    }

genVerbModifier ∷ Gen Node
genVerbModifier = oneOf (NonEmptyArray.cons' adverb [ genPhrase "obl" ])
  where
  adverb = simpleWith "softly" "ADV" <$> relation "advmod"

genNoun ∷ String → Gen Node
genNoun usual = do
  role ← relation usual
  upos ← elements (NonEmptyArray.cons' "NOUN" [ "PRON", "PROPN" ])
  before ← chooseInt 0 2 >>= flip vectorOf genNounModifier
  after ← chooseInt 0 1 >>= flip vectorOf (genPhrase "nmod")
  pure $ Node { form: formOf upos, upos, relation: role, before, after }

genNounModifier ∷ Gen Node
genNounModifier = frequency
  ( NonEmptyArray.cons' (Tuple 2.0 (simpleWith "the" "DET" <$> relation "det"))
      [ Tuple 2.0 (simpleWith "green" "ADJ" <$> relation "amod")
      , Tuple 1.0 (simpleWith "stone" "NOUN" <$> relation "compound")
      , Tuple 1.0 (simpleWith "their" "PRON" <$> relation "nmod:poss")
      ]
  )

-- | A noun with a preposition before it, in the given role.
genPhrase ∷ String → Gen Node
genPhrase usual = do
  role ← relation usual
  preposition ← simpleWith "in" "ADP" <$> relation "case"
  article ← arrayOf (simpleWith "the" "DET" <$> relation "det")
  pure $ Node
    { form: "garden"
    , upos: "NOUN"
    , relation: role
    , before: [ preposition ] <> Array.take 1 article
    , after: []
    }

-- | The usual relation three times in four, any relation otherwise.
relation ∷ String → Gen String
relation usual = frequency
  ( NonEmptyArray.cons' (Tuple 3.0 (pure usual))
      [ Tuple 1.0 (elements relations) ]
  )

simpleWith ∷ String → String → String → Node
simpleWith form upos role =
  Node { form, upos, relation: role, before: [], after: [] }

formOf ∷ String → String
formOf upos = case upos of
  "PRON" → "they"
  "PROPN" → "Paris"
  _ → "birds"

-- | The tree's words numbered in sentence order, each with its head.
dependenciesOf ∷ Node → Dependencies
dependenciesOf root =
  { text: joinWith " " (map _.form words)
  , words
  , multiwordTokens: []
  , emptyNodes: []
  }
  where
  words = Array.sortWith _.id (placed 0 1 root).words

-- | The node's words numbered from `first`, the node's head given; and
-- | the next free number.
placed
  ∷ Int → Int → Node → { words ∷ Array SyntacticWord, next ∷ Int }
placed head first (Node node) = foldl (place self) withSelf node.after
  where
  self = first + sum (map size node.before)
  beforeDone = foldl (place self) { words: [], next: first } node.before
  withSelf =
    { words: beforeDone.words <> wordAt self head node, next: self + 1 }

-- | The words so far, then the child's, numbered after them.
place
  ∷ Int
  → { words ∷ Array SyntacticWord, next ∷ Int }
  → Node
  → { words ∷ Array SyntacticWord, next ∷ Int }
place parent done child =
  { words: done.words <> childPlaced.words, next: childPlaced.next }
  where
  childPlaced = placed parent done.next child

-- | How many words the node and its dependents hold.
size ∷ Node → Int
size (Node node) = 1 + sum (map size node.before) + sum (map size node.after)

-- | The word numbered so, with the HEAD numbered so; none if either
-- | number names no ID or HEAD, which the numbering never gives.
wordAt ∷ Int → Int → NodeFields → Array SyntacticWord
wordAt id head node =
  Array.fromFoldable (wordWith <$> mkWordId id <*> mkHead head)
  where
  wordWith wordId headId =
    { id: wordId
    , form: node.form
    , upos: node.upos
    , head: headId
    , relation: node.relation
    , spaceAfter: true
    , opaque: { lemma: "_", xpos: "_", feats: "_", deps: "_", misc: "_" }
    }

